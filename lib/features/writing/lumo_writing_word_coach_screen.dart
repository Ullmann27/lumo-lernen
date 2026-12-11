// ════════════════════════════════════════════════════════════════════════
// LUMO SCHREIBCOACH — Wortmodus (Phase 5)
// ════════════════════════════════════════════════════════════════════════
// Diktat ohne Abschreiben:
//   1. Lumo sagt 'Schreib Sonne!' (Wort wird NICHT als Text angezeigt).
//   2. Oben sieht das Kind leere Buchstabenfelder.
//   3. Das aktuelle Feld blinkt sanft.
//   4. Auf dem grossen Canvas schreibt das Kind den naechsten Buchstaben.
//   5. Bei 'Fertig' wird genau dieser Buchstabe geprueft.
//   6. Richtig -> Feld faerbt sich gruen + Buchstabe wird sichtbar -> Cursor wandert weiter.
//   7. Falsch -> Feld blinkt rot sanft, Kind schreibt nochmal nur diesen Buchstaben.
//
// Phase 6: Jeder Versuch fliesst in WritingProgressRepository.
// ════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_state.dart';
import '../../core/lumo_voice.dart';
import '../../core/writing_progress_repository.dart';
import '../../domain/writing/writing_progress.dart';
import '../../domain/writing/writing_word_bank.dart';
import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/design/lumo_design_system.dart';
import '../../widgets/fox/lumo_idle_fox.dart';
import '../../widgets/fox/lumo_reaction_companion.dart';
import '../../widgets/lumo/lumo.dart';
import '../learning_modules/learning_module_progress.dart';
import '../learning_modules/lumo_phrases.dart';
import 'widgets/lumo_ink_surface.dart';
import 'writing_engine.dart';
import 'writing_feature_flags.dart';

class LumoWritingWordCoachScreen extends StatefulWidget {
  const LumoWritingWordCoachScreen({
    super.key,
    required this.appState,
    this.sessionTasks,
    this.progressRepository,
  });
  final LumoAppState appState;

  @visibleForTesting
  final List<WritingWordTask>? sessionTasks;

  @visibleForTesting
  final WritingProgressRepository? progressRepository;

  @override
  State<LumoWritingWordCoachScreen> createState() =>
      _LumoWritingWordCoachScreenState();
}

class _LumoWritingWordCoachScreenState extends State<LumoWritingWordCoachScreen>
    with TickerProviderStateMixin {
  static const int _wordsPerSession = 4;
  // Dieselben Farben wie im Schreibcoach: blaue Leiste auf der Lernszene.
  static const List<Color> _gradient = [
    LumoVisualTokens.lessonPanel,
    LumoVisualTokens.night,
  ];
  static const Color _paper = Color(0xFFF3FAFF);
  static const Color _ink = Color(0xFF143254);

  late final AnimationController _demoCtrl;
  late final AnimationController _pulseCtrl;
  late final AnimationController _entryCtrl;
  late final AnimationController _wrongShakeCtrl;
  final _rng = math.Random();
  late final WritingProgressRepository _progressRepo;
  late final LearningModuleProgress _learningProgress;

  late List<WritingWordTask> _sessionTasks;
  int _taskIdx = 0;

  WritingWordTask get _currentTask => _sessionTasks[_taskIdx];

  /// Index des aktuellen Buchstabens im Wort (0-basiert).
  int _letterCursor = 0;

  /// Welche Buchstabenfelder das Kind schon richtig hat.
  final Set<int> _completedSlots = {};

  final List<WritingStroke> _strokes = [];
  List<Offset> _currentPoints = [];
  WritingFeedback? _lastFeedback;
  bool _showDemo = false;
  int _wrongSlot = -1;
  int _correctWords = 0;

  /// Anzahl Buchstaben, die das Kind ohne Retry richtig hatte.
  /// Basis fuer die finale Sterne-Vergabe - sonst gibt es immer 5/5.
  int _firstTryLetters = 0;

  /// Wurde der aktuelle Buchstabe schon einmal falsch geprueft?
  /// Damit zaehlt nur die erste richtige Antwort als 'first try'.
  bool _currentLetterHadMistake = false;
  bool _currentLetterHintUsed = false;
  bool _wordHintUsed = false;
  bool _showCurrentLetterHint = false;
  bool _finishShown = false;
  bool _finishDismissed = false;

  /// Verhindert doppelte _checkLetter-Aufrufe bei schnellen Doppel-Taps.
  bool _checkInFlight = false;

  /// Stimmung des Lumo-Reaction-Companions im Wortdiktat.
  LumoReactionMood _companionMood = LumoReactionMood.idle;
  Timer? _moodResetTimer;

  void _setMood(LumoReactionMood next) {
    _moodResetTimer?.cancel();
    if (!mounted) return;
    setState(() => _companionMood = next);
    if (next != LumoReactionMood.idle) {
      _moodResetTimer = Timer(const Duration(seconds: 2), () {
        if (!mounted) return;
        setState(() => _companionMood = LumoReactionMood.idle);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _progressRepo = widget.progressRepository ?? WritingProgressRepository();
    _learningProgress = LearningModuleProgress(
      appState: widget.appState,
      subject: 'Deutsch',
      unit: 'Wörter schreiben',
    );
    _demoCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2200));
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100))
      ..repeat(reverse: true);
    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _wrongShakeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    // Heinz-Crash-Bug: Wenn _pickSessionTasks fehlt, soll der Screen
    // nicht crashen sondern Fallback-Tasks bekommen.
    try {
      _sessionTasks = widget.sessionTasks ?? _pickSessionTasks();
    } catch (e, st) {
      debugPrint('WordCoach picking failed: $e\n$st');
      _sessionTasks = WritingWordBank.all.take(_wordsPerSession).toList();
    }
    // SAFETY: wenn pool wirklich leer ist (sollte nie passieren, aber
    // sicherer als Crash), zumindest 1 Dummy-Task damit _currentTask
    // nicht in IndexOutOfBounds laeuft.
    if (_sessionTasks.isEmpty) {
      _sessionTasks = const [
        WritingWordTask(
          id: 'fallback',
          word: 'Mama',
          spokenPrompt: 'Schreib das Wort Mama!',
        ),
      ];
    }
    _progressRepo.load().then((p) {
      if (!mounted) return;
      final hasStarted = _taskIdx > 0 ||
          _completedSlots.isNotEmpty ||
          _strokes.isNotEmpty ||
          _currentPoints.isNotEmpty ||
          _letterCursor > 0 ||
          _wrongSlot >= 0 ||
          _lastFeedback != null;
      setState(() {
        _progress = p;
        if (!hasStarted &&
            widget.sessionTasks == null &&
            p.weakLetters.isNotEmpty) {
          try {
            _sessionTasks = _pickSessionTasks();
            if (_sessionTasks.isEmpty) {
              _sessionTasks =
                  WritingWordBank.all.take(_wordsPerSession).toList();
            }
          } catch (_) {
            // Pool-Pick failed - behalte bisherigen Stand.
          }
        }
      });
    }).catchError((_) {});
    _entryCtrl.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _speakPrompt();
    });
  }

  @override
  void dispose() {
    _learningProgress.dispose();
    _moodResetTimer?.cancel();
    _demoCtrl.dispose();
    _pulseCtrl.dispose();
    _entryCtrl.dispose();
    _wrongShakeCtrl.dispose();
    super.dispose();
  }

  /// Schreibstatistik fuer adaptive Wort-Auswahl. Wird einmalig in
  /// initState geladen, Best-effort.
  WritingProgress _progress = WritingProgress.empty;

  List<WritingWordTask> _pickSessionTasks() {
    final pool = [...WritingWordBank.forGrade(widget.appState.state.grade)];
    if (pool.isEmpty) pool.addAll(WritingWordBank.all);

    // Phase 3 (E) adaptive Auswahl:
    // Wenn das Kind bestimmte Buchstaben schwach hat, sortiere Woerter
    // die diese Buchstaben enthalten nach oben. Pool bleibt komplett -
    // aber die ersten _wordsPerSession werden bevorzugt aus 'starken
    // Kandidaten' gezogen.
    final weak = _progress.weakLetters.toSet();
    if (weak.isNotEmpty) {
      int weakCount(WritingWordTask t) => t.letters.where(weak.contains).length;
      pool.sort((a, b) {
        final delta = weakCount(b) - weakCount(a);
        if (delta != 0) return delta;
        // Sekundaer-Random: gleicher Score -> zufaellig
        return _rng.nextBool() ? 1 : -1;
      });
    } else {
      pool.shuffle(_rng);
    }
    return pool.take(_wordsPerSession).toList(growable: false);
  }

  String get _currentLetter {
    final letters = _currentTask.letters;
    if (letters.isEmpty || _letterCursor >= letters.length) return 'A';
    return letters[_letterCursor];
  }

  LetterTemplate? get _currentTemplate => LetterTemplates.all[_currentLetter];

  void _speakPrompt() {
    if (!widget.appState.state.settings.voiceEnabled) return;
    try {
      LumoVoice.instance.speak(_currentTask.spokenPrompt);
    } catch (_) {}
  }

  void _speak(String msg) {
    if (!widget.appState.state.settings.voiceEnabled) return;
    try {
      LumoVoice.instance.speak(msg);
    } catch (_) {}
  }

  /// Heinz 2026-05-21: 'Schreiben funktioniert nicht, der Bildschirm
  /// bewegt sich mit'. Ursache: SingleChildScrollView (Z. 495) und
  /// das Canvas teilen sich die Pan-Geste -> der Scroll gewinnt.
  /// Loesung: solange das Kind einen Strich zeichnet, friert der
  /// Scroll ein. Sobald der Strich endet, ist Scrollen wieder
  /// erlaubt (damit das Kind weiter unten zum Lumo-Companion oder
  /// Fertig-Button kommt).
  bool _drawing = false;

  void _onPanStart(Offset localPosition) {
    if (_checkInFlight || _learningProgress.hasPending) return;
    setState(() {
      _drawing = true;
      _currentPoints = [localPosition];
    });
    // Phase 3: Lumo guckt aktiv mit waehrend das Kind schreibt.
    if (_companionMood != LumoReactionMood.cheer) {
      _setMood(LumoReactionMood.think);
    }
  }

  void _onPanUpdate(Offset localPosition) {
    if (_checkInFlight || _learningProgress.hasPending || !_drawing) return;
    setState(() => _currentPoints = [..._currentPoints, localPosition]);
  }

  void _onPanEnd() {
    _drawing = false;
    if (_currentPoints.length > 1) {
      final pts = List<Offset>.of(_currentPoints);
      setState(() {
        _strokes.add(WritingStroke(pts));
        _currentPoints = [];
      });
      // Phase 3 Live-Stroke-Analyse: zu kurzer Strich -> Hint.
      double length = 0;
      for (int i = 1; i < pts.length; i++) {
        length += (pts[i] - pts[i - 1]).distance;
      }
      if (length < 24) {
        _setMood(LumoReactionMood.think);
        if (widget.appState.state.settings.voiceEnabled) {
          try {
            LumoVoice.instance.speak('Mach den Strich ein bisschen länger!');
          } catch (_) {}
        }
      }
    } else if (_currentPoints.isNotEmpty) {
      setState(() => _currentPoints = []);
    }
  }

  void _onPanCancel() {
    _drawing = false;
    if (_currentPoints.isNotEmpty) setState(() => _currentPoints = []);
  }

  void _clearCanvas() {
    if (_checkInFlight || _learningProgress.hasPending) return;
    HapticFeedback.lightImpact();
    setState(() {
      _strokes.clear();
      _currentPoints = [];
      _lastFeedback = null;
      _showDemo = false;
      _wrongSlot = -1;
    });
  }

  Future<void> _checkLetter() async {
    // Re-Entry-Guard: schnelle Doppel-Taps duerfen _checkLetter nicht
    // zweimal parallel laufen lassen. Sonst doppelte XP/Sterne und
    // moegliches Ueberspringen von Buchstaben.
    if (_checkInFlight || _learningProgress.hasPending) return;
    if (_strokes.isEmpty) return;
    if (_lastFeedback != null && _lastFeedback!.matched) return;

    setState(() => _checkInFlight = true);
    try {
      final template = _currentTemplate;
      if (template == null) {
        // An ungraded letter cannot complete a scored word or a daily task.
        setState(() => _lastFeedback = const WritingFeedback(
              type: FeedbackType.retry,
              message:
                  'Für diesen Buchstaben ist noch keine Prüfung verfügbar.',
              showDemo: false,
              matched: false,
            ));
        return;
      }
      HapticFeedback.lightImpact();
      final feedback = WritingFeedbackEngine.generate(
        template: template,
        userStrokes: _strokes,
      );
      final hintUsed = _currentLetterHintUsed;
      setState(() {
        _lastFeedback = feedback;
        _showDemo = feedback.showDemo;
      });
      _speak(feedback.message);

      if (feedback.matched) {
        _setMood(LumoReactionMood.cheer);
        await _onLetterCorrect();
      } else {
        _currentLetterHadMistake = true;
        final saved = await _learningProgress.saveAnswer(
          correct: false,
          hintUsed: hintUsed,
        );
        if (!saved || !mounted) return;
        await _recordWritingAttempt(correct: false);
        if (!mounted) return;
        // The correction/demo is help for the following attempt and word.
        if (feedback.showDemo) _markHintUsed();
        _setMood(LumoReactionMood.think);
        setState(() => _wrongSlot = _letterCursor);
        _wrongShakeCtrl.forward(from: 0);
        if (_showDemo) _demoCtrl.forward(from: 0);
      }
    } finally {
      if (mounted) {
        setState(() => _checkInFlight = false);
      } else {
        _checkInFlight = false;
      }
    }
  }

  Future<void> _recordWritingAttempt({required bool correct}) async {
    if (!WritingFeatureFlags.enableProgressTracking) return;
    // Await its serialized mutation, but this legacy repository still swallows
    // storage errors. Confirmed durability comes from _learningProgress.
    try {
      final updated = await _progressRepo.recordAttempt(
        letter: _currentLetter,
        correct: correct,
      );
      if (mounted) _progress = updated;
    } catch (_) {}
  }

  void _markHintUsed() {
    _currentLetterHintUsed = true;
    _wordHintUsed = true;
  }

  Future<void> _onLetterCorrect() async {
    final isLastLetter = _letterCursor + 1 >= _currentTask.letters.length;
    // The final letter includes its 4 XP and the existing 15 XP word bonus.
    // Only a complete word is a correct profile answer / daily task.
    final saved = isLastLetter
        ? await _learningProgress.saveAnswer(
            correct: true,
            hintUsed: _wordHintUsed,
            stars: 3,
            xp: 19,
          )
        : await _learningProgress.saveReward(stars: 0, xp: 4);
    if (!saved || !mounted) return;
    await _recordWritingAttempt(correct: true);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    // setState noetig, damit der gerade akzeptierte Slot SOFORT gruen
    // wird. Bei nicht-letzten Buchstaben maskierte das nachfolgende
    // setState(_letterCursor++) den Bug, beim letzten Buchstaben aber
    // raeumt _nextTask die _completedSlots wieder weg, bevor je ein
    // Rebuild passiert - der finale Slot blieb leer (Codex P2).
    setState(() {
      _completedSlots.add(_letterCursor);
      // A shown letter is a valid help, not a first-try-independent success.
      // Without this guard a child could reveal every letter and still earn
      // full no-hint accuracy stars.
      if (!_currentLetterHadMistake && !_currentLetterHintUsed) {
        _firstTryLetters++;
      }
    });
    if (isLastLetter) {
      _correctWords++;
      if (WritingFeatureFlags.enableProgressTracking) {
        try {
          _progress =
              await _progressRepo.recordCompletedWord(_currentTask.word);
        } catch (_) {}
        if (!mounted) return;
      }
      _speak('Super! Du hast ${_currentTask.word} geschrieben!');
      final continueFeedback = await _learningProgress
          .feedbackDelay(const Duration(milliseconds: 1400));
      if (!continueFeedback || !mounted) return;
      await _nextTask();
    } else {
      final continueFeedback = await _learningProgress
          .feedbackDelay(const Duration(milliseconds: 700));
      if (!continueFeedback || !mounted) return;
      setState(() {
        _letterCursor++;
        _currentLetterHadMistake = false;
        _currentLetterHintUsed = false;
        _showCurrentLetterHint = false;
        _strokes.clear();
        _currentPoints = [];
        _lastFeedback = null;
        _showDemo = false;
        _wrongSlot = -1;
      });
    }
  }

  Future<void> _nextTask() async {
    if (_taskIdx + 1 >= _sessionTasks.length) {
      await _showFinish();
      return;
    }
    setState(() {
      _taskIdx++;
      _letterCursor = 0;
      _currentLetterHadMistake = false;
      _currentLetterHintUsed = false;
      _wordHintUsed = false;
      _showCurrentLetterHint = false;
      _completedSlots.clear();
      _strokes.clear();
      _currentPoints = [];
      _lastFeedback = null;
      _showDemo = false;
      _wrongSlot = -1;
    });
    _entryCtrl.forward(from: 0);
    _speakPrompt();
  }

  void _retry() {
    if (_checkInFlight || _learningProgress.hasPending) return;
    HapticFeedback.lightImpact();
    setState(() {
      _strokes.clear();
      _currentPoints = [];
      _lastFeedback = null;
      _showDemo = false;
      _wrongSlot = -1;
    });
  }

  void _replayDemo() {
    if (_checkInFlight || _learningProgress.hasPending) return;
    final template = _currentTemplate;
    if (template == null) return;
    _markHintUsed();
    setState(() => _showDemo = true);
    _demoCtrl.forward(from: 0);
    _speak(template.description);
  }

  void _showHint() {
    if (_checkInFlight || _learningProgress.hasPending) return;
    final hint = _currentTask.hint;
    if (hint == null || hint.isEmpty) return;
    _markHintUsed();
    _speak(hint);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(hint,
            style: const TextStyle(
                fontFamily: 'Nunito', fontWeight: FontWeight.w800)),
        backgroundColor: LumoVisualTokens.lessonPanel,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _showFinish() async {
    if (_finishShown) return;
    _finishShown = true;
    final total = _sessionTasks.length;
    // Sterne basieren auf _firstTryLetters / Gesamtbuchstaben, nicht auf
    // _correctWords. _correctWords ist im Normalfall immer gleich total
    // (weil jedes Wort erst beim letzten korrekten Buchstaben weiterzaehlt),
    // also waere die Sterne-Anzeige sonst immer maximal.
    final totalLetters =
        _sessionTasks.fold<int>(0, (sum, task) => sum + task.letters.length);
    final accuracy = totalLetters > 0 ? _firstTryLetters / totalLetters : 0.0;
    final stars = (accuracy * 5).round().clamp(1, 5);
    final saved = await _learningProgress.saveBonus(stars: stars, xp: 0);
    if (!saved || !mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFFFFFBEB),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Wortdiktat fertig!',
            textAlign: TextAlign.center,
            style:
                TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$_correctWords / $total Wörter geschafft!',
              style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 16,
                  fontWeight: FontWeight.w800),
              textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              5,
              (i) => Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(Icons.star_rounded,
                    size: 38,
                    color: i < stars
                        ? const Color(0xFFFCD34D)
                        : const Color(0xFFD1D5DB)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(LumoPhrases.celebrate(),
              style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 14,
                  fontStyle: FontStyle.italic),
              textAlign: TextAlign.center),
        ]),
        actions: [
          TextButton(
            onPressed: () {
              if (_finishDismissed || _learningProgress.hasPending) return;
              _finishDismissed = true;
              Navigator.of(dialogContext).pop();
              Navigator.of(context).maybePop();
            },
            child: Text('Fertig',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w900,
                    color: _gradient[0])),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LearningModuleProgressScope(
      progress: _learningProgress,
      child: Scaffold(
        backgroundColor: LumoVisualTokens.night,
        body: LumoSceneBackground(
          key: const ValueKey('writing-word-coach-blue-scene'),
          scene: LumoScene.learning,
          dimmed: true,
          child: SafeArea(
          child: Column(children: [
            _buildTopBar(),
            Expanded(
              child: SingleChildScrollView(
                // Stable physics: switching while drawing used to relocate
                // the page and its prompt. Ink pointers are reserved locally.
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                child: Center(
                  child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: AnimatedBuilder(
                  animation: _entryCtrl,
                  builder: (_, child) =>
                      Opacity(opacity: _entryCtrl.value, child: child),
                  child: Column(children: [
                    _buildPrompt(),
                    const SizedBox(height: 14),
                    _buildLetterSlots(),
                    const SizedBox(height: 16),
                    _buildStudioLabel(),
                    _buildCanvas(),
                    const SizedBox(height: 12),
                    if (_lastFeedback != null) _buildFeedback(),
                    const SizedBox(height: 12),
                    _buildControls(),
                    const SizedBox(height: 12),
                    // Lumo-Reaction-Companion - reagiert sichtbar auf jeden
                    // Buchstabencheck (cheer bei richtig, think bei falsch).
                    Align(
                      alignment: Alignment.centerRight,
                      child: LumoReactionCompanion(
                        mood: _companionMood,
                        reducedMotion:
                            widget.appState.state.settings.reduceAnimations ||
                                widget.appState.state.settings.calmMode,
                        size: 80,
                        // Phase 3: Tap auf Lumo gibt einen Tipp zum
                        // aktuellen Diktatwort.
                        onTap: () {
                          if (_checkInFlight || _learningProgress.hasPending) {
                            return;
                          }
                          _markHintUsed();
                          _setMood(LumoReactionMood.think);
                          final hint = _currentTask.hint ??
                              'Hör gut zu was ich sage und schreib Buchstabe für Buchstabe.';
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(SnackBar(
                              content: Text('🦊 $hint',
                                  style: const TextStyle(
                                      fontFamily: 'Nunito',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white)),
                              backgroundColor: LumoVisualTokens.lessonPanel,
                              duration: const Duration(seconds: 4),
                              behavior: SnackBarBehavior.floating,
                            ));
                        },
                      ),
                    ),
                  ]),
                ),
                  ),
                ),
              ),
            ),
          ]),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: _gradient),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Row(children: [
        IconButton(
          icon:
              const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: Column(children: [
            Text('Wort ${_taskIdx + 1} / ${_sessionTasks.length}',
                style: const TextStyle(
                    fontFamily: 'Nunito',
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2)),
            const Text('Wortdiktat',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.25),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(children: [
            const Icon(Icons.star_rounded, color: Color(0xFFFCD34D), size: 18),
            const SizedBox(width: 4),
            Text('$_correctWords',
                style: const TextStyle(
                    fontFamily: 'Nunito',
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w900)),
          ]),
        ),
        const SizedBox(width: 8),
      ]),
    );
  }

  Widget _buildPrompt() {
    final voiceEnabled = widget.appState.state.settings.voiceEnabled;
    final currentLetter = _currentTask.letters[_letterCursor];
    final letterPrompt = _showCurrentLetterHint
        ? 'Schreibe den Buchstaben $currentLetter '
            '(${_letterCursor + 1} von ${_currentTask.letters.length}).'
        : 'Schreibe Buchstabe ${_letterCursor + 1} von '
            '${_currentTask.letters.length} nach Gehör.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LumoPromptCard(
          label: voiceEnabled
              ? 'Hör gut zu!'
              : 'Stimme aus · Du kannst das Wort abschreiben.',
          title: voiceEnabled
              ? letterPrompt
              : 'Schreib das Wort: ${_currentTask.word}',
          accent: LumoVisualTokens.lessonAnswerDeep,
          leading: const LumoIdleFox(size: 44),
          onSpeakerTap: voiceEnabled ? _speakPrompt : null,
        ),
        if (voiceEnabled && !_showCurrentLetterHint) ...[
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _checkInFlight || _learningProgress.hasPending
                  ? null
                  : () {
                      _markHintUsed();
                      setState(() => _showCurrentLetterHint = true);
                    },
              style: TextButton.styleFrom(
                foregroundColor: LumoVisualTokens.goldLight,
                backgroundColor: LumoVisualTokens.glassDeep.withOpacity(.92),
                minimumSize: const Size(48, 48),
                textStyle: const TextStyle(
                    fontFamily: 'Nunito', fontWeight: FontWeight.w900),
              ),
              icon: const Icon(Icons.help_outline_rounded),
              label: const Text('Buchstabenhilfe anzeigen'),
            ),
          ),
        ],
        if (!voiceEnabled) ...[
          const SizedBox(height: 8),
          // Eigenes Glasfeld: Über dem hellen Szenenbild bliebe weiße Schrift
          // sonst schwer lesbar.
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: LumoVisualTokens.glassDeep.withOpacity(.92),
              borderRadius: BorderRadius.circular(12),
              border:
                  Border.all(color: LumoVisualTokens.cyan.withOpacity(.45)),
            ),
            child: Text(letterPrompt,
                style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
          ),
        ],
      ],
    );
  }

  Widget _buildLetterSlots() {
    final letters = _currentTask.letters;
    return AnimatedBuilder(
      animation: Listenable.merge([_pulseCtrl, _wrongShakeCtrl]),
      builder: (_, __) {
        final pulse = 0.85 + (_pulseCtrl.value * 0.15);
        final shake = _wrongShakeCtrl.value > 0
            ? math.sin(_wrongShakeCtrl.value * math.pi * 4) * 6
            : 0.0;
        // FittedBox + scaleDown: lange Woerter wie 'SONNE' oder 'BLUME'
        // passen auch auf 360dp-Geraeten in eine Zeile, weil die Slot-Row
        // bei Bedarf gleichmaessig runter-skaliert wird. Kein RenderFlex-
        // Overflow, Layout bleibt ruhig in einer Reihe.
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < letters.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Transform.translate(
                    offset: i == _wrongSlot ? Offset(shake, 0) : Offset.zero,
                    child: _slot(letters[i], i, pulse),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _slot(String letter, int index, double pulse) {
    final isCompleted = _completedSlots.contains(index);
    final isCurrent = index == _letterCursor && !isCompleted;
    final isWrong = index == _wrongSlot;

    Color bg = LumoVisualTokens.glassDeep;
    Color border = LumoVisualTokens.cyan.withOpacity(.55);
    Color textColor = Colors.white;
    String display = '';

    if (isCompleted) {
      bg = const Color(0xFFD1FAE5);
      border = const Color(0xFF10B981);
      textColor = const Color(0xFF047857);
      display = letter;
    } else if (isWrong) {
      bg = const Color(0xFFFEE2E2);
      border = const Color(0xFFEF4444);
    } else if (isCurrent) {
      bg = _paper;
      border = LumoVisualTokens.gold.withOpacity(pulse);
    }

    final width = isCurrent ? 56.0 : 48.0;
    final height = isCurrent ? 64.0 : 56.0;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: border, width: isCurrent ? 3 : (isWrong ? 2.5 : 2)),
        boxShadow: isCurrent
            ? [
                BoxShadow(
                  color: LumoVisualTokens.gold.withOpacity(0.45 * pulse),
                  blurRadius: 10,
                  spreadRadius: 1,
                )
              ]
            : null,
      ),
      child: Center(
        child: Text(
          display,
          style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: textColor),
        ),
      ),
    );
  }

  /// Überschrift der Schreibtafel, wie im Schreibcoach für Buchstaben.
  Widget _buildStudioLabel() {
    final (label, icon) = _showDemo
        ? ('Lumo zeichnet vor', Icons.play_circle_outline_rounded)
        : ('Deine Schreibtafel', Icons.edit_rounded);
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey('writing-word-coach-studio-label'),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [
            LumoVisualTokens.lessonPanel,
            LumoVisualTokens.glassDeep,
          ]),
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: Row(children: [
          Icon(icon, size: 19, color: LumoVisualTokens.cyan),
          const SizedBox(width: 8),
          Expanded(
              child: Text(label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'Nunito',
                  ))),
          const Icon(Icons.gesture_rounded,
              size: 18, color: LumoVisualTokens.gold),
        ]),
      ),
    );
  }

  Widget _buildCanvas() {
    return AspectRatio(
      aspectRatio: 1.4,
      child: Container(
        decoration: BoxDecoration(
          color: _paper,
          borderRadius:
              const BorderRadius.vertical(bottom: Radius.circular(20)),
          border: Border.all(color: LumoVisualTokens.cyan, width: 2),
        ),
        child: ClipRRect(
          borderRadius:
              const BorderRadius.vertical(bottom: Radius.circular(17)),
          child: LumoInkSurface(
            key: const ValueKey('lumo-word-ink-surface'),
            onStart: _onPanStart,
            onUpdate: _onPanUpdate,
            onEnd: _onPanEnd,
            onCancel: _onPanCancel,
            child: AnimatedBuilder(
              animation: _demoCtrl,
              builder: (ctx, child) {
                return CustomPaint(
                  size: const Size(double.infinity, 280),
                  painter: _WordCanvasPainter(
                    strokes: _strokes,
                    currentPoints: _currentPoints,
                    showDemo: _showDemo,
                    demoProgress: _demoCtrl.value,
                    template: _currentTemplate,
                    accent: LumoVisualTokens.lessonAnswerDeep,
                  ),
                  child: Container(),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeedback() {
    final f = _lastFeedback!;
    Color bg = const Color(0xFFD1FAE5);
    Color border = const Color(0xFF10B981);
    IconData icon = Icons.check_circle_rounded;
    if (f.type == FeedbackType.almost) {
      bg = const Color(0xFFFEF3C7);
      border = const Color(0xFFFCD34D);
      icon = Icons.auto_awesome_rounded;
    } else if (f.type == FeedbackType.missingStroke ||
        f.type == FeedbackType.demo) {
      bg = const Color(0xFFFEE2E2);
      border = const Color(0xFFEF4444);
      icon = Icons.lightbulb_rounded;
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 2),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: _ink, size: 24),
        const SizedBox(width: 10),
        Expanded(
          child: Text(f.message,
              style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _ink)),
        ),
      ]),
    );
  }

  Widget _buildControls() {
    final readyForCheck = _strokes.isNotEmpty && _lastFeedback == null;
    final canRetry = _lastFeedback != null && !_lastFeedback!.matched;
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: [
        _btn(Icons.clear_rounded, 'Löschen', LumoVisualTokens.glassDeep,
            _clearCanvas),
        _btn(Icons.visibility_rounded, 'Lumo zeigt',
            LumoVisualTokens.lessonPanel, _replayDemo),
        if (_currentTask.hint != null)
          _btn(Icons.lightbulb_outline_rounded, 'Tipp',
              LumoVisualTokens.lessonPanel, _showHint),
        if (canRetry)
          _btn(Icons.refresh_rounded, 'Nochmal', LumoVisualTokens.lessonPanel,
              _retry),
        if (readyForCheck)
          _btn(Icons.check_circle_rounded, 'Fertig', LumoVisualTokens.gold,
              _checkLetter),
      ],
    );
  }

  Widget _btn(IconData icon, String label, Color color, VoidCallback onTap) {
    final foreground =
        color == LumoVisualTokens.gold ? LumoVisualTokens.night : Colors.white;
    return ElevatedButton.icon(
      onPressed: _checkInFlight || _learningProgress.hasPending ? null : onTap,
      icon: Icon(icon, color: foreground, size: 20),
      label: Text(label,
          style: TextStyle(
              fontFamily: 'Nunito',
              fontWeight: FontWeight.w900,
              color: foreground,
              fontSize: 13)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        side: BorderSide(color: LumoVisualTokens.cyan.withOpacity(.45)),
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// CANVAS PAINTER — Wortmodus
// ════════════════════════════════════════════════════════════════════════

class _WordCanvasPainter extends CustomPainter {
  _WordCanvasPainter({
    required this.strokes,
    required this.currentPoints,
    required this.showDemo,
    required this.demoProgress,
    required this.template,
    required this.accent,
  });

  final List<WritingStroke> strokes;
  final List<Offset> currentPoints;
  final bool showDemo;
  final double demoProgress;
  final LetterTemplate? template;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final linePaint = Paint()
      ..color = accent.withOpacity(0.18)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final topY = h * 0.18;
    final midY = h * 0.5;
    final botY = h * 0.82;
    canvas.drawLine(Offset(20, topY), Offset(w - 20, topY), linePaint);
    canvas.drawLine(Offset(20, midY), Offset(w - 20, midY), linePaint);
    canvas.drawLine(Offset(20, botY), Offset(w - 20, botY), linePaint);

    if (showDemo && template != null) {
      _drawDemo(canvas, size, template!);
    }

    final userPaint = Paint()
      ..color = accent
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final s in strokes) {
      _drawStroke(canvas, s.points, userPaint);
    }
    if (currentPoints.isNotEmpty) {
      _drawStroke(canvas, currentPoints, userPaint);
    }
  }

  void _drawDemo(Canvas canvas, Size size, LetterTemplate template) {
    final w = size.width;
    final h = size.height;
    final letterSize = h * 0.7;
    final offsetX = (w - letterSize) / 2;
    final offsetY = (h - letterSize) / 2;

    final demoPaint = Paint()
      ..color = const Color(0xFFFCD34D).withOpacity(0.8)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final totalStrokes = template.demoStrokes.length;
    if (totalStrokes == 0) return;
    final currentStrokeIdx = (demoProgress * totalStrokes).floor();
    final localProgress = (demoProgress * totalStrokes) - currentStrokeIdx;

    for (int i = 0; i < totalStrokes; i++) {
      final stroke = template.demoStrokes[i];
      final scaled = stroke
          .map((p) => Offset(
                offsetX + (p.dx / 100) * letterSize,
                offsetY + (p.dy / 100) * letterSize,
              ))
          .toList();
      if (i < currentStrokeIdx) {
        _drawStroke(canvas, scaled, demoPaint);
      } else if (i == currentStrokeIdx) {
        final partLen = (scaled.length * localProgress).ceil();
        if (partLen >= 2) {
          _drawStroke(canvas, scaled.sublist(0, partLen), demoPaint);
        }
      }
    }
  }

  void _drawStroke(Canvas canvas, List<Offset> pts, Paint paint) {
    if (pts.length < 2) return;
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WordCanvasPainter old) =>
      old.strokes.length != strokes.length ||
      old.currentPoints != currentPoints ||
      old.showDemo != showDemo ||
      old.demoProgress != demoProgress ||
      old.template?.letter != template?.letter;
}
