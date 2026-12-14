import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/app_theme.dart';
import '../../core/lumo_speech_listener.dart';
import '../../core/lumo_voice.dart';
import '../../core/reading_text_cleaner.dart';
import '../../core/reading_progress_repository.dart';
import '../../core/reading_v2_pronunciation_analyzer.dart';
import '../../core/reading_story_memory_repository.dart';
import '../../domain/agent/lumo_agent_domain.dart';
import '../../domain/reading/reading_attempt_history.dart';
import '../../domain/reading/reading_domain.dart';
import '../../domain/reading/reading_live_follow.dart';
import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/design/lumo_design_system.dart';
import '../../widgets/fox/lumo_character.dart';
import '../../widgets/fox/lumo_companion_requests.dart';
import 'widgets/reading_active_sentence_view.dart';
import 'reading_lesson_companion.dart';
import '../story/lumo_story_library_screen.dart';

class ReadingContent extends StatefulWidget {
  const ReadingContent(
      {super.key,
      required this.appState,
      required this.onBack,
      this.speechListener,
      this.voice});

  final LumoAppState appState;
  final VoidCallback onBack;
  final LumoSpeechListener? speechListener;
  final LumoVoice? voice;

  /// Nach dem letzten gehörten Wort fragt Lumo das Endergebnis ab, statt die
  /// lange Stillepause der Erkennung abzuwarten. Bewertet wird nur das Ende.
  @visibleForTesting
  static const Duration sentenceHeardGrace = Duration(milliseconds: 700);

  /// Eine selbst gemeldete Unsicherheit der Erkennung darunter macht aus
  /// einem nicht passenden Satz keinen Lesefehler.
  @visibleForTesting
  static const double uncertainRecognition = .5;

  @override
  State<ReadingContent> createState() => _ReadingContentState();
}

class _ReadingContentState extends State<ReadingContent>
    with WidgetsBindingObserver {
  final _storyEngine = const StoryEngine();
  final _textCleaner = const ReadingTextCleaner();
  final _monitor = ReadingMonitor(
    analyzer: const ReadingV2PronunciationAnalyzer(),
  );
  late final LumoSpeechListener _speech;
  final _readingRepo = ReadingProgressRepository();
  DateTime? _listenStartedAt;
  final _storyMemoryRepo = ReadingStoryMemoryRepository();
  final _attemptLedger = ReadingAttemptLedger();

  static const String _unclearReadingMessage =
      'Ich habe dich nicht gut verstanden. Das war kein Fehler. Lies bitte nochmal langsam.';

  final _follower = const ReadingLiveFollower();
  Timer? _sentenceHeardTimer;
  int _readCount = 0;

  ReadingSessionProgress? _progress;
  late String _readingSessionId;
  String _processedTranscript = '';
  String _lumoLine = 'Bereit? Lumo hört dir Satz für Satz zu.';
  int _interventionCount = 0;
  int _activeWordIndex = 0;
  String? _liveProblemWord;
  bool _finished = false;
  bool _showNotHeardHint = false;
  bool _processing = false;
  bool _loadingStory = true;
  bool _openingLibrary = false;
  Timer? _listenTimer;
  late final int _scopeGeneration = widget.appState.profileGeneration;
  int _readingEpoch = 0;
  int? _voiceRequest;
  bool _foreground = true;
  bool _readingHelpUsed = false;

  LumoVoice get _voice => widget.voice ?? LumoVoice.instance;

  bool get _currentOwner =>
      mounted &&
      !widget.appState.resetting &&
      widget.appState.profileGeneration == _scopeGeneration;

  @override
  void initState() {
    super.initState();
    _speech = widget.speechListener ?? LumoSpeechListener();
    WidgetsBinding.instance.addObserver(this);
    _prepareStorySession();
  }

  Future<void> _prepareStorySession() async {
    final grade = widget.appState.state.grade;
    final childId = _childId;
    final recentSignatures =
        await _storyMemoryRepo.loadRecent(childId: childId, grade: grade);
    final rawStory = _storyEngine.pickStory(
      grade: grade,
      weakWords: const <String>[],
      avoidSignatures: recentSignatures.toSet(),
    );
    final story = _textCleaner.cleanStory(rawStory);
    await _storyMemoryRepo.remember(
        childId: childId, grade: grade, signature: story.signature);
    if (!_currentOwner) return;

    _readingSessionId =
        'reading_${story.id}_${DateTime.now().millisecondsSinceEpoch}';
    setState(() {
      _progress = ReadingSessionProgress(
        story: story,
        currentSentenceIndex: 0,
        attemptNumber: 1,
        problemWords: const <String>[],
        completedSentenceIds: const <String>[],
      );
      _activeWordIndex = 0;
      _readCount = 0;
      _liveProblemWord = null;
      _loadingStory = false;
    });

    await _speakOnly(
        'Wir lesen jetzt ${story.title}. Wenn du bereit bist, drück auf das Mikrofon und lies den Satz vor.');
    await _persistReadingProgress(latestScore: 0);
  }

  @override
  void dispose() {
    ++_readingEpoch;
    _listenTimer?.cancel();
    _sentenceHeardTimer?.cancel();
    _speech.cancel();
    _speech.dispose();
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_stopOwnedSpeech());
    super.dispose();
  }

  Future<void> _prepareCompanionInteraction() async {
    ++_readingEpoch;
    _listenTimer?.cancel();
    _sentenceHeardTimer?.cancel();
    _sentenceHeardTimer = null;
    _processing = false;
    await Future.wait([_speech.cancel(), _stopOwnedSpeech()]);
  }

  Future<void> _stopOwnedSpeech() async {
    final request = _voiceRequest;
    _voiceRequest = null;
    if (request != null && _voice.requestRevision == request) {
      await _voice.stop();
    }
  }

  Future<void> _playOwnedSpeech(String text) async {
    final before = _voice.requestRevision;
    final playing = _voice.speakAndWait(text);
    final request =
        _voice.requestRevision == before ? null : _voice.requestRevision;
    _voiceRequest = request;
    try {
      await playing;
    } finally {
      // A completed older sentence cannot clear the next sentence's owner.
      if (_voiceRequest == request) _voiceRequest = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) unawaited(_prepareCompanionInteraction());
  }

  String get _childId {
    final st = widget.appState.state;
    final safeName = st.childName.trim().isEmpty
        ? 'kind'
        : st.childName
            .trim()
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    return 'local_${safeName}_${st.grade}';
  }

  ReadingSessionProgress get _safeProgress {
    final progress = _progress;
    if (progress == null) {
      const story = Story(
        id: 'loading',
        title: 'Lade Lesetext',
        grade: 1,
        level: 1,
        targetSkills: <String>['reading.loading'],
        sentences: <StorySentence>[
          StorySentence(
              id: 'loading.s1',
              index: 0,
              text: 'Lumo sucht eine neue Geschichte',
              words: <WordToken>[]),
        ],
      );
      return ReadingSessionProgress(
        story: story,
        currentSentenceIndex: 0,
        attemptNumber: 1,
        problemWords: const <String>[],
        completedSentenceIds: const <String>[],
      );
    }
    return progress;
  }

  Future<void> _speakOnly(String message) async {
    if (_loadingStory || !_currentOwner || !_foreground) return;
    _listenTimer?.cancel();
    setState(() => _lumoLine = message);
    widget.appState.update(widget.appState.state.copyWith(
      mood: LumoMood.point,
      lumoMessage: message,
    ));
    await _playOwnedSpeech(message);
  }

  Future<void> _openStoryLibrary() async {
    if (_openingLibrary ||
        _speech.starting ||
        _speech.awaitingFinalResult ||
        ModalRoute.of(context)?.isCurrent != true) return;
    final profileGeneration = widget.appState.profileGeneration;
    setState(() => _openingLibrary = true);
    try {
      // Cancellation discards late transcripts instead of grading them.
      await _prepareCompanionInteraction();
      if (!mounted || profileGeneration != widget.appState.profileGeneration) {
        return;
      }
      await Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => LumoStoryLibraryScreen(appState: widget.appState),
      ));
    } finally {
      if (mounted) {
        setState(() => _openingLibrary = false);
      }
    }
  }

  Future<void> _toggleListening() async {
    if (_openingLibrary || ModalRoute.of(context)?.isCurrent != true) return;
    if (_speech.listening) {
      _sentenceHeardTimer?.cancel();
      _sentenceHeardTimer = null;
      await _speech.stopListening();
      return;
    }
    setState(() => _showNotHeardHint = false);
    await _startListening();
  }

  Future<void> _startListening() async {
    final profileGeneration = widget.appState.profileGeneration;
    final epoch = ++_readingEpoch;
    final sentenceId = _progress?.currentSentence.id;
    bool currentCapture() =>
        _currentOwner &&
        _foreground &&
        epoch == _readingEpoch &&
        !_openingLibrary &&
        sentenceId == _progress?.currentSentence.id &&
        ModalRoute.of(context)?.isCurrent == true;
    if (!currentCapture() ||
        _progress == null ||
        _openingLibrary ||
        ModalRoute.of(context)?.isCurrent != true) return;
    await widget.appState.ensureSettingsLoaded();
    if (!currentCapture() ||
        profileGeneration != widget.appState.profileGeneration) return;
    if (!widget.appState.state.settings.microphoneEnabled) {
      setState(
          () => _lumoLine = 'Das Mikrofon ist im Elternbereich ausgeschaltet.');
      return;
    }
    if (_finished || _processing || _speech.listening) return;

    _listenTimer?.cancel();
    await _stopOwnedSpeech();
    if (!currentCapture() ||
        profileGeneration != widget.appState.profileGeneration) return;

    _sentenceHeardTimer?.cancel();
    _sentenceHeardTimer = null;
    setState(() {
      _processedTranscript = '';
      _activeWordIndex = 0;
      _readCount = 0;
      _liveProblemWord = null;
      _lumoLine = 'Ich höre zu. Lies den Satz ruhig bis zum Ende.';
    });

    _listenStartedAt ??= DateTime.now();
    LumoCompanionRequests.instance
        .recordInteraction(LumoInteractionKind.readingStarted);
    await _speech.startListening(
      onResult: (words) {
        if (!currentCapture() ||
            profileGeneration != widget.appState.profileGeneration) return;
        final sentence = _safeProgress.currentSentence;
        final live = _followLive(sentence: sentence, transcript: words);
        // Mutable speech previews only move the reading trail, word by word.
        // They never label a mistake or confirm a sentence. Within one capture
        // the trail does not jump back when the recognizer revises a preview.
        final read = math.max(_readCount, live.readCount);
        final active = math.max(_activeWordIndex, live.activeIndex);
        if (read != _readCount || active != _activeWordIndex) {
          setState(() {
            _readCount = read;
            _activeWordIndex = active;
          });
        }
        _armSentenceHeard(live.complete, currentCapture);
      },
      onFinalResult: (words) {
        _sentenceHeardTimer?.cancel();
        _sentenceHeardTimer = null;
        if (!currentCapture() ||
            profileGeneration != widget.appState.profileGeneration) return;
        final evidence = _speech.lastRecognition;
        if (evidence == null || evidence.text.trim() != words.trim()) {
          _handleNoMatch();
        } else {
          // Android's on-device recognizer usually reports no confidence.
          // The known sentence is checked word by word instead; reported low
          // confidence only keeps a mismatch from counting as a mistake.
          _processTranscript(words,
              alternatives: evidence.alternatives,
              confidence: evidence.confidence);
        }
      },
      onNoMatch: () {
        _sentenceHeardTimer?.cancel();
        _sentenceHeardTimer = null;
        if (!currentCapture() ||
            profileGeneration != widget.appState.profileGeneration) return;
        _handleNoMatch();
      },
    );
  }

  ReadingLivePosition _followLive(
      {required StorySentence sentence, required String transcript}) {
    final words = sentence.words.isNotEmpty
        ? sentence.words.map((word) => word.text).toList(growable: false)
        : sentence.text.trim().split(RegExp(r'\s+'));
    return _follower.follow(words: words, transcript: transcript);
  }

  /// When every word of the sentence was heard, Lumo asks for the final
  /// result after a short grace instead of waiting for the platform's long
  /// silence timeout. A revised preview that loses the sentence cancels it.
  void _armSentenceHeard(bool complete, bool Function() currentCapture) {
    if (!complete) {
      _sentenceHeardTimer?.cancel();
      _sentenceHeardTimer = null;
      return;
    }
    if (_sentenceHeardTimer != null) return;
    _sentenceHeardTimer = Timer(ReadingContent.sentenceHeardGrace, () {
      _sentenceHeardTimer = null;
      if (!currentCapture() || !_speech.listening) return;
      unawaited(_speech.stopListening());
    });
  }

  Future<void> _advanceWithoutMicrophone() async {
    final current = _progress;
    if (current == null ||
        _finished ||
        !_currentOwner ||
        !_foreground ||
        _speech.starting ||
        _speech.listening ||
        _speech.awaitingFinalResult ||
        ModalRoute.of(context)?.isCurrent != true) return;
    await _prepareCompanionInteraction();
    if (!_currentOwner ||
        !_foreground ||
        !identical(current, _progress) ||
        ModalRoute.of(context)?.isCurrent != true) return;
    final next = current.currentSentenceIndex + 1;
    final done = next >= current.story.sentences.length;
    setState(() {
      _listenStartedAt = null;
      _activeWordIndex = 0;
      _readCount = 0;
      _liveProblemWord = null;
      _showNotHeardHint = false;
      _readingHelpUsed = false;
      _finished = done;
      _progress = current.copyWith(
        currentSentenceIndex: done ? current.currentSentenceIndex : next,
        completedSentenceIds: <String>{
          ...current.completedSentenceIds,
          current.currentSentence.id,
        }.toList(growable: false),
        attemptNumber: 1,
        isComplete: done,
      );
      _lumoLine = done
          ? 'Geschafft! Du hast selbst gelesen.'
          : 'Jetzt kommt der nächste Satz. Lies in deinem Tempo.';
    });
    // This is self-guided practice, not a scored reading attempt.
  }

  void _handleNoMatch() {
    // A partial recognition followed by no-match is not a final reading answer.
    const calm = _unclearReadingMessage;
    setState(() {
      _activeWordIndex = 0;
      _readCount = 0;
      _liveProblemWord = null;
      _lumoLine = calm;
      _showNotHeardHint = true;
    });
    widget.appState.update(widget.appState.state.copyWith(
      mood: LumoMood.comfort,
      lumoMessage: calm,
    ));
  }

  /// The recognizer's top result is used unless it is close to the sentence
  /// and one of its own alternatives matches the sentence: then the child
  /// read it and the top guess only misheard a word.
  String _bestHeardSentence({
    required StorySentence sentence,
    required String transcript,
    required List<String> alternatives,
  }) {
    final analyzer = _monitor.analyzer;
    final top = analyzer.analyze(
        expectedSentence: sentence.text, spokenTranscript: transcript);
    if (top.correctEnough || top.alignmentScore < .5) return transcript;
    for (final alternative in alternatives) {
      final text = alternative.trim();
      if (text.isEmpty || text == transcript) continue;
      final candidate = analyzer.analyze(
          expectedSentence: sentence.text, spokenTranscript: text);
      if (candidate.correctEnough) return text;
    }
    return transcript;
  }

  void _processTranscript(String transcript,
      {List<String> alternatives = const <String>[], double? confidence}) {
    final progress = _progress;
    if (progress == null || !_currentOwner || !_foreground) return;
    final text = transcript.trim();
    if (text.isEmpty) {
      _handleNoMatch();
      return;
    }
    if (_processedTranscript == text || _processing) return;
    _processedTranscript = text;
    _processing = true;

    final heard = _bestHeardSentence(
        sentence: progress.currentSentence,
        transcript: text,
        alternatives: alternatives);
    final uncertain = confidence != null &&
        confidence > 0 &&
        confidence < ReadingContent.uncertainRecognition;
    final result = _monitor.processSentence(
        childId: _childId, progress: progress, transcript: heard);
    final attemptDecision = _attemptLedger.recordAnalysis(
      sentence: progress.currentSentence,
      attemptNumber: progress.attemptNumber,
      analysis: result.analysis,
      recognitionUncertain: uncertain,
    );
    final adjustedProgress = _progressAfterDecision(
      previous: progress,
      monitorProgress: result.nextProgress,
      decision: attemptDecision,
    );
    final childMessage = attemptDecision.outcome ==
            ReadingAttemptOutcome.retryBecauseRecognitionWasUnclear
        ? _unclearReadingMessage
        : attemptDecision.childMessage;

    if (attemptDecision.shouldCountAsIntervention) {
      _interventionCount++;
    }
    _logReadingAttempt(
      progress: progress,
      decision: attemptDecision,
      correct: result.analysis.correctEnough,
      score: result.analysis.alignmentScore,
    );

    setState(() {
      _showNotHeardHint = false;
      _progress = adjustedProgress;
      if (adjustedProgress.currentSentenceIndex !=
              progress.currentSentenceIndex ||
          adjustedProgress.isComplete) {
        _activeWordIndex = 0;
        _readCount = 0;
        _liveProblemWord = null;
        _readingHelpUsed = false;
      } else {
        final live =
            _followLive(sentence: progress.currentSentence, transcript: heard);
        _activeWordIndex = live.activeIndex;
        _readCount = 0;
        _liveProblemWord = attemptDecision.outcome ==
                ReadingAttemptOutcome.retryBecauseRecognitionWasUnclear
            ? null
            : result.analysis.problemWord;
      }
      _lumoLine = adjustedProgress.isComplete
          ? 'Geschafft! Du hast die Geschichte gelesen. Lumo merkt sich deine starken Sätze und Übungswörter.'
          : childMessage;
      _finished = adjustedProgress.isComplete;
    });

    // A recognition retry is not evidence for the saved reading average.
    if (!attemptDecision.shouldKeepSameAttempt) {
      unawaited(
          _persistReadingProgress(latestScore: result.analysis.alignmentScore));
    }

    widget.appState.update(widget.appState.state.copyWith(
      mood: adjustedProgress.isComplete
          ? LumoMood.celebrate
          : attemptDecision.outcome ==
                  ReadingAttemptOutcome.retryBecauseRecognitionWasUnclear
              ? LumoMood.comfort
              : _moodFor(result.decision.primary.tone),
      lumoMessage: _lumoLine,
    ));

    final nextMessage = adjustedProgress.isComplete ? _lumoLine : childMessage;
    final feedbackEpoch = _readingEpoch;
    _playOwnedSpeech(nextMessage).whenComplete(() {
      if (_currentOwner && feedbackEpoch == _readingEpoch) _processing = false;
    });
  }

  /// Successful recognition may acknowledge reading practice. A mismatch is
  /// only a tentative practice hint, never a measured reading deficit: even
  /// repeated confident ASR output can be wrong. No transcript is stored here.
  void _logReadingAttempt({
    required ReadingSessionProgress progress,
    required ReadingAttemptDecision decision,
    required bool correct,
    required double score,
  }) {
    if (!_currentOwner ||
        !correct ||
        decision.outcome != ReadingAttemptOutcome.accepted) {
      return;
    }
    final started = _listenStartedAt;
    _listenStartedAt = null;
    unawaited(widget.appState.recordLearningAnswer(
      subject: 'Lesen',
      unit: 'Sätze vorlesen',
      correct: correct,
      hintUsed: progress.attemptNumber > 1 || _readingHelpUsed,
      prompt: progress.currentSentence.text,
      given: '',
      durationMs: started == null
          ? null
          : DateTime.now()
              .difference(started)
              .inMilliseconds
              .clamp(0, 120000)
              .toInt(),
      score: score,
    ));
  }

  ReadingSessionProgress _progressAfterDecision({
    required ReadingSessionProgress previous,
    required ReadingSessionProgress monitorProgress,
    required ReadingAttemptDecision decision,
  }) {
    if (decision.shouldKeepSameAttempt) {
      return previous.copyWith(
          problemWords: _attemptLedger.persistentProblemWords);
    }
    if (!decision.shouldAdvanceControlled) {
      return monitorProgress.copyWith(
          problemWords: _attemptLedger.persistentProblemWords);
    }

    final completed = <String>{
      ...previous.completedSentenceIds,
      previous.currentSentence.id
    };
    final isComplete = completed.length >= previous.story.sentences.length;
    final nextIndex = isComplete
        ? previous.currentSentenceIndex
        : (previous.currentSentenceIndex + 1)
            .clamp(0, previous.story.sentences.length - 1)
            .toInt();
    final words = <String>{..._attemptLedger.persistentProblemWords};
    final confirmed = decision.confirmedProblemWord;
    if (confirmed != null && confirmed.trim().isNotEmpty)
      words.add(confirmed.trim().toLowerCase());

    return previous.copyWith(
      currentSentenceIndex: nextIndex,
      attemptNumber: 1,
      completedSentenceIds: completed.toList(growable: false),
      problemWords: words.toList(growable: false),
      isComplete: isComplete,
    );
  }

  Future<void> _persistReadingProgress({required double latestScore}) async {
    final progress = _progress;
    if (progress == null || !_currentOwner) return;
    await _readingRepo.updateLatest(
      id: _readingSessionId,
      childId: _childId,
      storyTitle: progress.story.title,
      completedSentences: progress.completedSentenceIds.length,
      totalSentences: progress.story.sentences.length,
      latestAlignmentScore: latestScore,
      interventionCount: _interventionCount,
      problemWords: progress.problemWords,
    );
  }

  LumoMood _moodFor(AgentTone tone) {
    return switch (tone) {
      AgentTone.celebrating => LumoMood.celebrate,
      AgentTone.calming => LumoMood.comfort,
      AgentTone.coaching => LumoMood.think,
      AgentTone.focused => LumoMood.point,
      AgentTone.parentNeutral => LumoMood.idle,
      AgentTone.warm => LumoMood.greet,
    };
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _speech,
      builder: (context, _) {
        if (_loadingStory) {
          return const LumoSceneBackground(
            scene: LumoScene.library,
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(color: LumoVisualTokens.cyan),
              ),
            ),
          );
        }
        final progress = _safeProgress;
        final story = progress.story;
        final sentence = progress.currentSentence;
        return LumoSceneBackground(
          scene: LumoScene.library,
          dimmed: true,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ReadingHeader(title: story.title, onBack: widget.onBack),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const ValueKey('reading-stories'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(56),
                          foregroundColor: LumoVisualTokens.cyanBright,
                          side: const BorderSide(color: LumoVisualTokens.cyan),
                        ),
                        onPressed: _openingLibrary ? null : _openStoryLibrary,
                        icon: const Icon(Icons.auto_stories_rounded),
                        label: const Text('Meine Geschichtenbibliothek'),
                      ),
                      const SizedBox(height: 12),
                      _StoryProgressBar(
                        current: progress.completedSentenceIds.length,
                        total: story.sentences.length,
                      ),
                      const SizedBox(height: 14),
                      ReadingLessonCompanion(
                        appState: widget.appState,
                        voice: widget.voice,
                        taskId: '$_readingSessionId:${sentence.id}',
                        unit: story.title,
                        prompt: sentence.text,
                        answering: !_finished,
                        attempts: progress.attemptNumber - 1,
                        beforeInteraction: _prepareCompanionInteraction,
                        onHelpUsed: () => _readingHelpUsed = true,
                        helpSteps: const [
                          'Lies den sichtbaren Satz ruhig, Wort für Wort. Am Satzende machst du eine kurze Pause.',
                          'Suche das nächste Wort. Sprich es langsam und lies dann den ganzen Satz noch einmal.',
                        ],
                        child: _ActiveSentenceCard(
                          sentence: sentence,
                          reduceMotion:
                              widget.appState.state.settings.reduceAnimations,
                          awaiting: _speech.awaitingFinalResult,
                          finished: _finished,
                          lumoLine: _lumoLine,
                          activeWordIndex: _activeWordIndex,
                          readCount: _readCount,
                          liveProblemWord: _liveProblemWord,
                          listening: _speech.listening,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _MicrophonePanel(
                        listening: _speech.listening,
                        enabled:
                            widget.appState.state.settings.microphoneEnabled,
                        waiting:
                            _speech.starting || _speech.awaitingFinalResult,
                        error: _speech.error,
                        showNotHeardHint: _showNotHeardHint,
                        onTap: _finished || _openingLibrary
                            ? null
                            : _toggleListening,
                      ),
                      if (!_finished &&
                          !_speech.listening &&
                          !_speech.starting &&
                          !_speech.awaitingFinalResult) ...[
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            minimumSize: const Size(48, 48),
                            side: const BorderSide(color: Color(0xFF6D9FC6)),
                          ),
                          onPressed: _advanceWithoutMicrophone,
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: const Text('Ohne Mikro weiter'),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Theme(
                        data: Theme.of(context)
                            .copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          key: const PageStorageKey('reading-full-story'),
                          title: const Text('Ganze Geschichte',
                              style: TextStyle(
                                  color: LumoVisualTokens.white,
                                  fontWeight: FontWeight.w900)),
                          collapsedIconColor: LumoVisualTokens.cyanBright,
                          iconColor: LumoVisualTokens.cyanBright,
                          tilePadding:
                              const EdgeInsets.symmetric(horizontal: 14),
                          children: [
                            _StoryTextCard(
                              story: story,
                              currentIndex: progress.currentSentenceIndex,
                            ),
                          ],
                        ),
                      ),
                      if (progress.problemWords.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _ProblemWordsCard(words: progress.problemWords),
                      ],
                      if (_finished) ...[
                        const SizedBox(height: 16),
                        _FinishedReadingCard(onBack: widget.onBack),
                      ],
                    ]),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ReadingHeader extends StatelessWidget {
  const _ReadingHeader({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return LumoGlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          const LumoFoxPose(
            pose: LumoDesignFoxPose.pointSide,
            size: 76,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'DEUTSCH · AKTIV LESEN',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .6,
                    color: LumoVisualTokens.cyanBright,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: LumoVisualTokens.white,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Lumo hört Satz für Satz zu und hilft freundlich.',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: LumoVisualTokens.muted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onBack,
            icon:
                const Icon(Icons.close_rounded, color: LumoVisualTokens.white),
          ),
        ],
      ),
    );
  }
}

class _StoryProgressBar extends StatelessWidget {
  const _StoryProgressBar({required this.current, required this.total});

  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final safeTotal = total <= 0 ? 1 : total;
    final safeCurrent = current.clamp(0, safeTotal).toInt();
    return LumoGlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Satz $safeCurrent von $total gelesen',
            style: const TextStyle(
              fontFamily: 'Nunito',
              color: LumoVisualTokens.white,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(LumoRadius.pill),
            child: LinearProgressIndicator(
              value: safeCurrent / safeTotal,
              minHeight: 8,
              color: LumoVisualTokens.cyanBright,
              backgroundColor: LumoVisualTokens.navigation,
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryTextCard extends StatelessWidget {
  const _StoryTextCard({required this.story, required this.currentIndex});
  final Story story;
  final int currentIndex;

  @override
  Widget build(BuildContext context) => LumoGlassCard(
        padding: const EdgeInsets.all(14),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final sentence in story.sentences)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: sentence.index == currentIndex
                    ? const Color(0xFF1E4973)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(sentence.text,
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 17,
                    height: 1.4,
                    color: Colors.white,
                    fontWeight: sentence.index == currentIndex
                        ? FontWeight.w900
                        : FontWeight.w700,
                  )),
            ),
        ]),
      );
}

class _ActiveSentenceCard extends StatelessWidget {
  const _ActiveSentenceCard({
    required this.sentence,
    required this.reduceMotion,
    required this.lumoLine,
    required this.activeWordIndex,
    this.readCount = 0,
    required this.liveProblemWord,
    required this.listening,
    required this.awaiting,
    required this.finished,
  });

  final StorySentence sentence;
  final bool reduceMotion, awaiting, finished;
  final String lumoLine;
  final int activeWordIndex;
  final int readCount;
  final String? liveProblemWord;
  final bool listening;

  @override
  Widget build(BuildContext context) => LumoGlassCard(
        padding: const EdgeInsets.all(14),
        child: LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= 500 &&
              MediaQuery.textScalerOf(context).scale(1) <= 1.3;
          final partner = _ReadingPartner(
            listening: listening,
            awaiting: awaiting,
            finished: finished,
            reduceMotion: reduceMotion,
            size: wide ? 115 : 68,
          );
          final page = Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF2F9FF),
              border: Border.all(color: const Color(0xFF3179AA)),
              borderRadius: BorderRadius.circular(20),
            ),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('DEIN LESESATZ',
                  style: TextStyle(
                    color: const Color(0xFF155176),
                    fontSize: 12,
                    letterSpacing: 1.45,
                    fontWeight: FontWeight.w900,
                  )),
              const SizedBox(height: 10),
              ReadingActiveSentenceView(
                sentence: sentence,
                activeWordIndex: activeWordIndex,
                readCount: listening ? readCount : 0,
                problemWord: liveProblemWord,
                listening: listening,
                paper: true,
              ),
              const SizedBox(height: 14),
              if (!listening && liveProblemWord != null) ...[
                const Text('Übungswort',
                    style: TextStyle(
                      color: const Color(0xFF825014),
                      fontWeight: FontWeight.w900,
                    )),
                const SizedBox(height: 5),
              ],
              Semantics(
                  liveRegion: !listening,
                  child: Text(
                    lumoLine,
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      color: const Color(0xFF14365A),
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  )),
            ]),
          );
          return wide
              ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                  SizedBox(width: 156, child: partner),
                  const SizedBox(width: 14),
                  Expanded(child: page),
                ])
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                      partner,
                      const SizedBox(height: 8),
                      page,
                    ]);
        }),
      );
}

class _ReadingPartner extends StatelessWidget {
  const _ReadingPartner({
    required this.listening,
    required this.awaiting,
    required this.finished,
    required this.reduceMotion,
    required this.size,
  });

  final bool listening, awaiting, finished, reduceMotion;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (label, icon, pose) = switch ((listening, awaiting, finished)) {
      (true, _, _) => (
          'Lumo hört zu',
          Icons.hearing_rounded,
          LumoDesignFoxPose.bookPoint
        ),
      (_, true, _) => (
          'Lumo denkt nach',
          Icons.more_horiz_rounded,
          LumoDesignFoxPose.bookPoint
        ),
      (_, _, true) => (
          'Geschichte gelesen',
          Icons.auto_awesome_rounded,
          LumoDesignFoxPose.thumbWink
        ),
      _ => (
          'Dein Lesepartner',
          Icons.menu_book_rounded,
          LumoDesignFoxPose.bookWelcome
        ),
    };
    return Semantics(
      liveRegion: true,
      label: label,
      excludeSemantics: true,
      key: listening ? const ValueKey('reading-lumo-listening') : null,
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 4,
        spacing: 8,
        children: [
          LumoCharacter(
            pose: pose,
            size: size,
            reduceMotion: reduceMotion,
            intro: false,
            idleHops: false,
          ),
          Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                Icon(icon, size: 18, color: LumoVisualTokens.cyanBright),
                Text(label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w900)),
              ]),
        ],
      ),
    );
  }
}

class _MicrophonePanel extends StatelessWidget {
  const _MicrophonePanel({
    required this.listening,
    required this.enabled,
    required this.waiting,
    required this.error,
    required this.showNotHeardHint,
    required this.onTap,
  });

  final bool listening;
  final bool enabled;
  final bool waiting;
  final String? error;
  final bool showNotHeardHint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final String headline;
    final String subline;
    if (!enabled) {
      headline = 'Mikrofon ausgeschaltet';
      subline = 'Im Elternbereich kann das Mikrofon eingeschaltet werden.';
    } else if (listening) {
      headline = 'Ich höre zu …';
      subline = 'Lies bis zum Punkt. Wenn du fertig bist, tippe auf Stopp.';
    } else if (waiting) {
      headline = 'Einen Moment …';
      subline = 'Das Mikrofon verarbeitet gerade die Aufnahme.';
    } else if (showNotHeardHint) {
      headline = 'Ich habe dich nicht gut gehört.';
      subline =
          'Das war kein Fehler. Drück nochmal auf das Mikrofon, wenn du bereit bist.';
    } else {
      headline = 'Bereit zum Lesen';
      subline = 'Drück auf das Mikrofon, wenn du bereit bist.';
    }

    return LumoGlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      headline,
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        color: LumoVisualTokens.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subline,
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        color: LumoVisualTokens.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              IconButton.filled(
                key: const ValueKey('reading-microphone'),
                tooltip: listening ? 'Lesen beenden' : 'Lumo zuhören lassen',
                onPressed: enabled && !waiting ? onTap : null,
                style: IconButton.styleFrom(
                  minimumSize: const Size(58, 58),
                  backgroundColor: listening
                      ? const Color(0xFF12745C)
                      : LumoVisualTokens.cyan,
                  foregroundColor:
                      listening ? Colors.white : LumoVisualTokens.night,
                ),
                icon: Icon(listening ? Icons.stop_rounded : Icons.mic_rounded,
                    size: 28),
              ),
            ],
          ),
          if (error != null && error != 'error_no_match') ...[
            const SizedBox(height: 8),
            Text(
              'Mikrofon-Hinweis: $error',
              style: const TextStyle(
                fontFamily: 'Nunito',
                color: LumoVisualTokens.cyanBright,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProblemWordsCard extends StatelessWidget {
  const _ProblemWordsCard({required this.words});

  final List<String> words;

  @override
  Widget build(BuildContext context) {
    return LumoGlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Übungswörter für später',
            style: TextStyle(
              fontFamily: 'Nunito',
              color: LumoVisualTokens.white,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: words.map((word) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: LumoVisualTokens.glassRow,
                  borderRadius: BorderRadius.circular(LumoRadius.pill),
                  border: Border.all(
                    color: LumoVisualTokens.gold.withOpacity(.55),
                  ),
                ),
                child: Text(
                  word,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: LumoVisualTokens.white,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _FinishedReadingCard extends StatelessWidget {
  const _FinishedReadingCard({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return LumoGlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Leserunde geschafft!',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: LumoVisualTokens.white,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Lumo hat deine Sätze und Übungswörter gespeichert. Morgen kann daraus eine neue Empfehlung entstehen.',
            style: TextStyle(
              fontFamily: 'Nunito',
              color: LumoVisualTokens.muted,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onBack,
            icon: const Icon(Icons.home_rounded),
            label: const Text('Zurück'),
          ),
        ],
      ),
    );
  }
}
