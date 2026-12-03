import 'dart:async';
// ════════════════════════════════════════════════════════════════════════
// LUMO READING BUDDY — Mit-Lese-Coach mit Voice-Recognition
// ════════════════════════════════════════════════════════════════════════
// 2026-06-06 Iter 34: Heinz' Innovations-Wunsch. Volksschuelerin liest
// einen Text laut, Lumo hoert via Mikrofon zu (speech_to_text deutsch
// AT) und vergleicht Wort fuer Wort. Jedes Wort wird farblich markiert:
//   - Grau: noch nicht gelesen
//   - Gruen: korrekt erkannt
//   - Gelb: aehnlich erkannt (Levenshtein 1-2)
//   - Orange-Unterstrichen: aktuell zu lesen (Cursor)
//
// Erkennungsmarkierungen sind unverbindliche Lesehilfen. Nur die ausdrückliche
// Antwort auf eine zum gewählten Text gehörende Verständnisfrage wird bewertet.
// ════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_state.dart';
import '../../core/lumo_speech_listener.dart';
import '../../core/lumo_feature_permissions.dart';
import '../../widgets/design/lumo_design_system.dart';
import '../learning_modules/learning_module_progress.dart';
import 'reading_comprehension.dart';
import 'reading_text_library.dart';
import 'reading_lesson_companion.dart';
import 'voice_reading_evaluator.dart';

class LumoReadingBuddyScreen extends StatefulWidget {
  const LumoReadingBuddyScreen(
      {super.key, required this.appState, this.speechListener});
  final LumoAppState appState;
  final LumoSpeechListener? speechListener;

  @override
  State<LumoReadingBuddyScreen> createState() => _LumoReadingBuddyScreenState();
}

class _LumoReadingBuddyScreenState extends State<LumoReadingBuddyScreen>
    with WidgetsBindingObserver {
  ReadingText? _selectedText;
  late final LumoSpeechListener _speech;
  late final LearningModuleProgress _learningProgress;
  final VoiceReadingEvaluator _eval = const VoiceReadingEvaluator();
  ReadingProgress? _progress;
  String _liveText = '';
  bool _finished = false;
  int? _answer;
  int? _line;
  int? _practiceAnswer;
  late int _profileGeneration;
  late bool _microphoneEnabled;
  int _readingEpoch = 0;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    _speech = widget.speechListener ?? LumoSpeechListener();
    _learningProgress = LearningModuleProgress(
        appState: widget.appState, subject: 'Lesen', unit: 'Leseverständnis');
    _profileGeneration = widget.appState.profileGeneration;
    _microphoneEnabled = widget.appState.state.settings.microphoneEnabled;
    widget.appState.addListener(_onAppChange);
    unawaited(widget.appState.ensureSettingsLoaded());
    _speech.addListener(_onSpeechUpdate);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _speech.removeListener(_onSpeechUpdate);
    widget.appState.removeListener(_onAppChange);
    _learningProgress.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _speech.dispose();
    super.dispose();
  }

  void _onSpeechUpdate() {
    if (!mounted ||
        _selectedText == null ||
        _finished ||
        _profileGeneration != widget.appState.profileGeneration) {
      return;
    }
    setState(() {
      // Hoere auf STT-Aenderungen, recompute progress
      final p = _eval.evaluate(
        targetWords: _selectedText!.words,
        recognizedText: _liveText,
      );
      _progress = p;
      if (p.isComplete && !_finished) {
        _finished = true;
        unawaited(_speech.cancel());
        HapticFeedback.heavyImpact();
      }
    });
  }

  void _onAppChange() {
    if (!mounted) return;
    final enabled = widget.appState.state.settings.microphoneEnabled;
    if (_profileGeneration != widget.appState.profileGeneration) {
      _profileGeneration = widget.appState.profileGeneration;
      _microphoneEnabled = enabled;
      _openText(null);
    } else if (_microphoneEnabled != enabled) {
      setState(() => _microphoneEnabled = enabled);
      if (!enabled) unawaited(_stopListening());
    }
  }

  void _finishReading() {
    if (_finished) return;
    setState(() => _finished = true);
    unawaited(_speech.cancel());
  }

  Future<void> _answerQuestion(int index) async {
    final text = _selectedText;
    final question = text == null ? null : ReadingComprehension.forText(text);
    if (question == null ||
        _answer != null ||
        _learningProgress.hasPending ||
        widget.appState.resetting ||
        _profileGeneration != widget.appState.profileGeneration ||
        index < 0 ||
        index >= question.answers.length) {
      return;
    }
    setState(() => _answer = index);
    await _learningProgress.saveAnswer(
      correct: index == question.correctIndex,
      prompt: '${text!.title}: ${question.question}',
      given: question.answers[index],
      expected: question.answers[question.correctIndex],
      problemKey: 'reading:${text.id}:comprehension:v1',
    );
  }

  Future<void> _startListening() async {
    if (_selectedText == null || !_foreground || widget.appState.resetting)
      return;
    final epoch = ++_readingEpoch;
    if (!await LumoFeaturePermissions.microphone(context, widget.appState) ||
        !mounted ||
        epoch != _readingEpoch ||
        !_foreground ||
        _selectedText == null) {
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() {
      _liveText = '';
      _progress = null;
      _finished = false;
    });
    await _speech.startListening(
      onResult: (text) {
        if (!mounted ||
            _selectedText == null ||
            _finished ||
            epoch != _readingEpoch ||
            _profileGeneration != widget.appState.profileGeneration) {
          return;
        }
        setState(() {
          _liveText = text;
          _progress = _eval.evaluate(
            targetWords: _selectedText!.words,
            recognizedText: text,
          );
        });
      },
      onFinalResult: (text) {
        if (!mounted ||
            _selectedText == null ||
            _finished ||
            epoch != _readingEpoch ||
            _profileGeneration != widget.appState.profileGeneration) {
          return;
        }
        setState(() {
          _liveText = text;
          _progress = _eval.evaluate(
            targetWords: _selectedText!.words,
            recognizedText: text,
          );
        });
      },
    );
  }

  Future<void> _stopListening() async {
    ++_readingEpoch;
    await _speech.cancel();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) unawaited(_stopListening());
  }

  void _openText(ReadingText? text) {
    _readingEpoch++;
    if (_selectedText != null) unawaited(_speech.cancel());
    if (text != null) {
      _learningProgress.beginPresentedTask('reading:${text.id}:comprehension:v1');
    }
    setState(() {
      _selectedText = text;
      _progress = null;
      _liveText = '';
      _finished = false;
      _answer = null;
      _line = null;
      _practiceAnswer = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedText == null) {
      return _TextPicker(
        grade: widget.appState.state.grade,
        onPick: _openText,
      );
    }
    final text = _selectedText!;
    final question = _finished ? ReadingComprehension.forText(text) : null;
    final practice =
        question != null && _answer != null && _answer != question.correctIndex;
    final selectingLine =
        practice && (_line == null || text.lines[_line!] != question.evidenceLine);
    final choices =
        selectingLine ? text.lines : question?.answers ?? const <String>[];
    final lastChoice = selectingLine ? _line : _practiceAnswer ?? _answer;
    final solved =
        question != null && !selectingLine && lastChoice == question.correctIndex;
    final step = switch ((question, selectingLine, practice)) {
      (null, _, _) => 'passage',
      (_, true, _) => 'evidence',
      (_, _, true) => 'practice',
      _ => 'comprehension:v1',
    };

    void choose(int index) {
      if (_selectedText != text || question == null || solved) return;
      if (selectingLine) {
        setState(() => _line = index);
      } else if (practice) {
        setState(() => _practiceAnswer = index);
      } else {
        unawaited(_answerQuestion(index));
      }
    }

    return LearningModuleProgressScope(
        progress: _learningProgress,
        child: _ReadingArena(
          text: _selectedText!,
          progress: _progress,
          microphoneEnabled: _microphoneEnabled,
          isListening: _speech.listening,
          isInitialized: _speech.initialized,
          isAvailable: _speech.available,
          error: _speech.error,
          finished: _finished,
          onStart: _startListening,
          onStop: _stopListening,
          onBack: () => _openText(null),
          onFinish: _finishReading,
          comprehension: question == null ? null : _ComprehensionCard(
            question: question,
            lines: text.lines,
            firstAnswer: _answer,
            line: _line,
            practiceAnswer: _practiceAnswer,
            selectingLine: selectingLine,
            solved: solved,
            onChoose: choose,
            onNextStory: () {
              if (_selectedText != text || _learningProgress.hasPending) return;
              final stories = ReadingTextLibrary.forGrade(text.grade);
              _openText(stories[(stories.indexOf(text) + 1) % stories.length]);
            },
          ),
          decorateTask: (child) {
            return ReadingLessonCompanion(
              appState: widget.appState,
              taskId: 'reading:${text.id}:$step',
              unit: text.title,
              prompt: selectingLine
                  ? '${question.question} Welcher Satz gibt dir die Antwort?'
                  : question?.question ?? text.lines.join(' '),
              choices: choices,
              answering: question == null ? !_finished : !solved,
              lastAnswer: lastChoice == null ? null : choices[lastChoice],
              lastCorrect: lastChoice == null ? null : solved,
              beforeInteraction: _stopListening,
              onHelpUsed: question == null
                  ? null
                  : () => _learningProgress.notePresentationHelp(),
              onAnswerConfirmed: question == null
                  ? null
                  : (answer) {
                      final index = choices.indexOf(answer);
                      if (index >= 0) choose(index);
                    },
              helpSteps: question == null
                  ? const [
                      'Lies eine Zeile nach der anderen. Du kannst jederzeit anhalten und ohne Mikrofon weiterlesen.',
                      'Achte auf die Satzzeichen. Ein Punkt ist eine kurze Pause, danach beginnt ein neuer Gedanke.',
                    ]
                  : selectingLine ? [
                      'Suche den Satz, der deine Frage beantwortet. Lies jeden Satz bis zum Punkt.',
                      'In der Geschichte steht: ${question.evidenceLine}',
                    ] : [
                      'Lies die Frage genau. Welche Person oder Sache wird gesucht?',
                      'Suche die passende Stelle im Text. Vergleiche sie mit den drei Antworten.',
                      'Lies diesen Satz noch einmal: ${question.evidenceLine}',
                    ],
              child: child,
            );
          },
        ));
  }
}

// ── TEXT-AUSWAHL ──────────────────────────────────────────────────────

class _TextPicker extends StatelessWidget {
  const _TextPicker({required this.grade, required this.onPick});
  final int grade;
  final ValueChanged<ReadingText> onPick;

  @override
  Widget build(BuildContext context) {
    final byGrade = <int, List<ReadingText>>{};
    for (final t in ReadingTextLibrary.all) {
      byGrade.putIfAbsent(t.grade, () => []).add(t);
    }
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Reading Buddy',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w900,
            fontSize: 20,
            color: Colors.white,
          ),
        ),
      ),
      body: LumoSceneBackground(
        scene: LumoScene.library,
        dimmed: true,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Hero(),
                const SizedBox(height: 14),
                for (final g in [1, 2, 3, 4]) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: g == grade
                            ? const Color(0xFFFB923C)
                            : Colors.white.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        'Klasse $g',
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),
                  for (final t in (byGrade[g] ?? const <ReadingText>[])) ...[
                    _TextCard(text: t, onTap: () => onPick(t)),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 4),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFFEC4899)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withOpacity(0.45),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const ClipOval(
              child: LumoFoxPose(pose: LumoDesignFoxPose.bookWelcome, size: 64),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '📖 Reading Buddy',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Wähle eine Geschichte. Lies sie in deinem Tempo und finde die Antwort im Text.',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFEDE9FE),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TextCard extends StatelessWidget {
  const _TextCard({required this.text, required this.onTap});
  final ReadingText text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            // 2026-06-06 FIX: Single-side Border + borderRadius = unsichtbar.
            border: Border.all(
                color: const Color(0xFF6366F1).withOpacity(0.30), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6366F1).withOpacity(0.20),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Text(text.emoji, style: const TextStyle(fontSize: 32)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      text.title,
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF142747),
                      ),
                    ),
                    Text(
                      '${text.words.length} Wörter · ${text.lines.length} Sätze',
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF48617D),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.play_arrow_rounded,
                  color: Color(0xFF6366F1), size: 28),
            ],
          ),
        ),
      ),
    );
  }
}

// ── LESE-ARENA ────────────────────────────────────────────────────────

class _ReadingArena extends StatelessWidget {
  const _ReadingArena({
    required this.text,
    required this.progress,
    required this.isListening,
    required this.isInitialized,
    required this.microphoneEnabled,
    required this.isAvailable,
    required this.error,
    required this.finished,
    required this.onStart,
    required this.onStop,
    required this.onBack,
    required this.onFinish,
    required this.comprehension,
    required this.decorateTask,
  });

  final ReadingText text;
  final ReadingProgress? progress;
  final bool isListening;
  final bool isInitialized;
  final bool microphoneEnabled;
  final bool isAvailable;
  final String? error;
  final bool finished;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onBack;
  final VoidCallback onFinish;
  final Widget? comprehension;
  final Widget Function(Widget) decorateTask;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF7ED),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF6366F1)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: onBack,
        ),
        title: Text(
          text.title,
          style: const TextStyle(
            fontFamily: 'Nunito',
            fontWeight: FontWeight.w900,
            fontSize: 18,
            color: Color(0xFF1F2937),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          key: ValueKey(text.id),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (finished)
                _FinishCard(progress: progress)
              else
                _ReadingHeader(progress: progress, isListening: isListening, microphoneEnabled: microphoneEnabled),
              const SizedBox(height: 14),
              decorateTask(Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _TextDisplay(
                      text: text, progress: progress, finished: finished),
                  if (comprehension != null) ...[
                    const SizedBox(height: 16),
                    comprehension!,
                  ],
                ],
              )),
              const SizedBox(height: 16),
              if (error != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE4E6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFF43F5E)),
                  ),
                  child: Text(
                    'Mikrofon-Fehler: $error',
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF881337),
                    ),
                  ),
                ),
              if (!finished) ...[
                const SizedBox(height: 18),
                if (microphoneEnabled) ...[
                  _MicButton(
                    isListening: isListening,
                    isAvailable: isAvailable || !isInitialized,
                    onStart: onStart,
                    onStop: onStop,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isListening
                        ? 'Ich höre dir zu … Lies langsam vor.'
                        : 'Tipp das Mikro an und lies den Text vor.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF3B4D63),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                FilledButton.icon(
                  key: const ValueKey('reading-finish'),
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(160, 48)),
                  onPressed: onFinish,
                  icon: const Icon(Icons.menu_book_rounded),
                  label: const Text('Gelesen · zur Textfrage'),
                ),
                if (microphoneEnabled)
                  const Text(
                      'Du kannst auch ohne Mikrofon lesen. Die Erkennung ist keine Note.',
                      style: TextStyle(color: Color(0xFF3B4D63)),
                      textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadingHeader extends StatelessWidget {
  const _ReadingHeader({
    required this.progress,
    required this.isListening,
    required this.microphoneEnabled,
  });
  final bool microphoneEnabled;
  final ReadingProgress? progress;
  final bool isListening;

  @override
  Widget build(BuildContext context) {
    final pct = progress == null ? 0.0 : progress!.accuracy;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withOpacity(0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FF),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF6366F1), width: 1.6),
            ),
            child: ClipOval(
              child: Image.asset(
                isListening
                    ? 'assets/companion/lumo_think.png'
                    : 'assets/companion/lumo_idle.png',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Center(
                  child: Text('🦊', style: TextStyle(fontSize: 26)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isListening ? 'Lumo hört zu …' : 'Bereit zum Lesen?',
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF4338CA),
                  ),
                ),
                const SizedBox(height: 5),
                if (!microphoneEnabled)
                  const Text('Lies in deinem Tempo. Danach kommt eine Frage zum Text.',
                      style: TextStyle(color: Color(0xFF3B4D63)))
                else ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: pct,
                      minHeight: 8,
                      backgroundColor: const Color(0xFFEEF2FF),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF22C55E),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${(pct * 100).round()}% vom Mikrofon zugeordnet',
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF3B4D63),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TextDisplay extends StatelessWidget {
  const _TextDisplay(
      {required this.text, required this.progress, required this.finished});
  final ReadingText text;
  final ReadingProgress? progress;
  final bool finished;

  @override
  Widget build(BuildContext context) {
    final statuses = progress?.statuses ??
        List<ReadingWordStatus>.filled(
            text.words.length, ReadingWordStatus.pending);
    final currentIdx = progress?.currentIndex ?? 0;
    var wordCounter = 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFFEFA), Color(0xFFFFF7E5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        // 2026-06-06 FIX: non-uniform Border + borderRadius rendert nicht.
        border: Border.all(color: const Color(0xFFFB923C), width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFB923C).withOpacity(0.12),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in text.lines) ...[
            Wrap(
              spacing: 6,
              runSpacing: 8,
              children: line
                  .split(RegExp(r'\s+'))
                  .where((w) => w.isNotEmpty)
                  .map((word) {
                final idx = wordCounter++;
                final status = idx < statuses.length
                    ? statuses[idx]
                    : ReadingWordStatus.pending;
                final isCurrent = !finished && idx == currentIdx;
                return _WordChip(
                    word: word, status: status, isCurrent: isCurrent);
              }).toList(),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _WordChip extends StatelessWidget {
  const _WordChip({
    required this.word,
    required this.status,
    required this.isCurrent,
  });

  final String word;
  final ReadingWordStatus status;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    Color color;
    Color bg = Colors.transparent;
    FontWeight weight = FontWeight.w800;
    Color? decorationColor;
    TextDecoration deco = TextDecoration.none;

    switch (status) {
      case ReadingWordStatus.matched:
        color = const Color(0xFF14532D);
        bg = const Color(0xFFBBF7D0);
        break;
      case ReadingWordStatus.partial:
        color = const Color(0xFF92400E);
        bg = const Color(0xFFFEF3C7);
        break;
      case ReadingWordStatus.pending:
        color = const Color(0xFF1F2937);
        break;
    }
    if (isCurrent && status == ReadingWordStatus.pending) {
      deco = TextDecoration.underline;
      decorationColor = const Color(0xFFFB923C);
      weight = FontWeight.w900;
      color = const Color(0xFFEA580C);
    }

    return Container(
      padding: bg == Colors.transparent
          ? const EdgeInsets.symmetric(horizontal: 2, vertical: 1)
          : const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: bg == Colors.transparent
          ? null
          : BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(8),
            ),
      child: Text(
        word,
        style: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 22,
          fontWeight: weight,
          color: color,
          decoration: deco,
          decorationColor: decorationColor,
          decorationThickness: 2.5,
        ),
      ),
    );
  }
}

class _MicButton extends StatelessWidget {
  const _MicButton({
    required this.isListening,
    required this.isAvailable,
    required this.onStart,
    required this.onStop,
  });

  final bool isListening;
  final bool isAvailable;
  final VoidCallback onStart;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isListening ? onStop : (isAvailable ? onStart : null),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: isListening
              ? const LinearGradient(
                  colors: [Color(0xFFEC4899), Color(0xFFFB7185)],
                )
              : const LinearGradient(
                  colors: [Color(0xFF6366F1), Color(0xFFA855F7)],
                ),
          boxShadow: [
            BoxShadow(
              color: (isListening
                      ? const Color(0xFFEC4899)
                      : const Color(0xFF6366F1))
                  .withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Icon(
          isListening ? Icons.stop_rounded : Icons.mic_rounded,
          color: Colors.white,
          size: 48,
        ),
      ),
    );
  }
}

class _FinishCard extends StatelessWidget {
  const _FinishCard({required this.progress});
  final ReadingProgress? progress;

  @override
  Widget build(BuildContext context) {
    const asset = 'assets/companion/lumo_cheer.png';
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: const [Color(0xFFDCFCE7), Color(0xFFA7F3D0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.10),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                asset,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Center(
                  child: Text('🦊', style: TextStyle(fontSize: 32)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Danke fürs Lesen!',
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Jetzt schauen wir gemeinsam, was in der Geschichte passiert ist.',
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF28564D),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ComprehensionCard extends StatelessWidget {
  const _ComprehensionCard({
    required this.question,
    required this.lines,
    required this.onNextStory,
    required this.firstAnswer,
    required this.line,
    required this.practiceAnswer,
    required this.selectingLine,
    required this.solved,
    required this.onChoose,
  });
  final ReadingComprehension question;
  final List<String> lines;
  final VoidCallback onNextStory;
  final int? firstAnswer;
  final int? line;
  final int? practiceAnswer;
  final bool selectingLine;
  final bool solved;
  final ValueChanged<int> onChoose;

  Widget _choice(String key, String label, VoidCallback? onPressed) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: OutlinedButton(
          key: ValueKey(key),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.all(12),
          ),
          onPressed: onPressed,
          child: Text(label, textAlign: TextAlign.center),
        ),
      );

  Widget _feedback(String message) => Semantics(
        liveRegion: true,
        child: Text(message,
            key: const ValueKey('reading-answer-feedback'),
            style: const TextStyle(fontSize: 16, height: 1.4)),
      );

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(question.question,
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (firstAnswer != null && !selectingLine && !solved) ...[
              _feedback(practiceAnswer == null
                  ? 'Hier steht es: ${question.evidenceLine} Welche Antwort passt dazu?'
                  : 'Vergleiche deine Antwort mit diesem Satz: ${question.evidenceLine}'),
              const SizedBox(height: 8),
            ],
            for (var i = 0; i < question.answers.length; i++)
              if (!selectingLine || i == firstAnswer)
                _choice(
                  'reading-answer-$i',
                  selectingLine
                      ? 'Deine erste Antwort: ${question.answers[i]}'
                      : question.answers[i],
                  solved || selectingLine
                      ? null
                      : () => onChoose(i),
                ),
            if (selectingLine) ...[
              _feedback(line == null
                  ? 'Lies noch einmal nach. Mit welchem Satz kannst du die Frage beantworten?'
                  : 'Lies die Frage noch einmal. Welcher Satz gibt dir genau diese Auskunft?'),
              const SizedBox(height: 8),
              for (var i = 0; i < lines.length; i++)
                _choice('reading-line-$i', lines[i],
                    () => onChoose(i)),
              TextButton(
                onPressed: () => onChoose(lines.indexOf(question.evidenceLine)),
                child: const Text('Zeig mir den Satz'),
              ),
            ],
            if (solved) ...[
              _feedback('Genau! Im Text steht: ${question.evidenceLine}'),
              const SizedBox(height: 8),
              FilledButton.icon(
                key: const ValueKey('reading-next-story'),
                onPressed: onNextStory,
                icon: const Icon(Icons.menu_book_rounded),
                label: const Text('Nächsten Text selbst lesen'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
