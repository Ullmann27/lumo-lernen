// ════════════════════════════════════════════════════════════════════════
// LUMO SCHREIBCOACH LIVE — Screen
// ════════════════════════════════════════════════════════════════════════
// Heinz' Premium-Feature: Lumo schaut beim Schreiben zu und korrigiert.
//
// MVP 1 Flow:
//   1. Lumo sagt 'Schreib ein A!' (Buchstabe nicht sichtbar)
//   2. Kind zeichnet auf Canvas mit Finger
//   3. Kind drueckt 'Fertig' -> WritingFeedbackEngine analysiert
//   4. Wenn richtig -> Sterne + naechster Buchstabe
//   5. Wenn fast -> 'Probier nochmal'
//   6. Wenn falsch -> Lumo malt richtigen Buchstaben vor + Erklaerung
// ════════════════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_state.dart';
import '../../core/lumo_voice.dart';
import '../../core/writing_progress_repository.dart';
import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/design/lumo_design_system.dart';
import '../../widgets/lumo/lumo.dart';
import '../learning_modules/lumo_phrases.dart';
import 'widgets/lumo_ink_surface.dart';
import 'writing_engine.dart';
import 'writing_feature_flags.dart';

/// Heinz-Erweiterung: 4 Lern-Modi fuer den Schreibcoach.
/// Vorher: nur Grossbuchstaben zufaellig.
/// Jetzt: Auswahl plus Lehrplan-Reihenfolge plus Wiederholung.
enum WritingMode {
  /// Grossbuchstaben A-Z (Klasse 1 erste Haelfte)
  uppercase,

  /// Kleinbuchstaben a-z (Klasse 1 zweite Haelfte)
  lowercase,

  /// Zahlen 0-9 (Klasse 1 Mathe)
  numbers,

  /// Gemischt - aus allen Pools die ersten 10 dann fortgeschritten
  mixed,
}

class LumoWritingCoachScreen extends StatefulWidget {
  const LumoWritingCoachScreen({
    super.key,
    required this.appState,
    this.customWords,
    this.sourceTitle,
  });
  final LumoAppState appState;

  /// Optional: Wenn gesetzt werden diese Woerter als Custom-Uebung
  /// durchgegangen (z.B. neue Woerter aus einer Lumo-Story-Heft).
  /// Buchstabe fuer Buchstabe.
  final List<String>? customWords;

  /// Quelle der Custom-Words (z.B. Story-Titel) fuer Anzeige.
  final String? sourceTitle;

  @override
  State<LumoWritingCoachScreen> createState() => _LumoWritingCoachScreenState();
}

class _LumoWritingCoachScreenState extends State<LumoWritingCoachScreen>
    with TickerProviderStateMixin {
  static const int _totalTasks = 8;
  static const List<Color> _gradient = [
    LumoVisualTokens.lessonPanel,
    LumoVisualTokens.night,
  ];

  late final AnimationController _demoCtrl;
  late final AnimationController _bounceCtrl;
  late final AnimationController _entryCtrl;
  final _rng = math.Random();
  final _progressRepo = WritingProgressRepository();

  /// Verhindert doppelte _checkWriting-Aufrufe bei Doppel-Taps.
  bool _checkInFlight = false;
  bool _finishing = false;

  int _taskIdx = 0;
  int _correctCount = 0;
  late String _currentLetter;
  late LetterTemplate _currentTemplate;
  final List<WritingStroke> _strokes = [];
  List<Offset> _currentPoints = [];
  WritingFeedback? _lastFeedback;
  bool _showDemo = false;
  bool _traceMode = false;
  bool _guidedSuccess = false;
  final ChangeNotifier _inkChanged = ChangeNotifier();

  // Keep the same proportions when Android resizes the window on a fold.
  static const _paperHeight = 320.0;
  static const _paperAspect = 1.12;

  /// A failed try or a replayed demonstration on the current letter: the
  /// next success is then recorded as accompanied, not as written alone.
  bool _letterAssisted = false;

  /// Heinz-Erweiterung: vier Modi (Gross/Klein/Zahlen/Gemischt).
  WritingMode _mode = WritingMode.uppercase;

  /// Index in der Lehrplan-Reihenfolge (0 = leichtester Buchstabe).
  /// Steigt mit jeder richtigen Antwort, lernt logisch aufbauend.
  int _curriculumIdx = 0;

  @override
  void initState() {
    super.initState();
    _demoCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2200));
    _bounceCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _pickNextLetter();
    _entryCtrl.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakPrompt());
  }

  @override
  void dispose() {
    _inkChanged.dispose();
    _demoCtrl.dispose();
    _bounceCtrl.dispose();
    _entryCtrl.dispose();
    super.dispose();
  }

  void _pickNextLetter() {
    // CUSTOM-WORDS MODUS (von Lumo-Story): jedes Wort wird Buchstabe
    // fuer Buchstabe geuebt.
    if (widget.customWords != null && widget.customWords!.isNotEmpty) {
      final allChars = <String>[];
      for (final word in widget.customWords!) {
        // Zuerst jeden Buchstabe einzeln, dann das ganze Wort als Demo
        for (final c in word.split('')) {
          // Nur uebliche Buchstaben (a-Z) — Umlaute weglassen
          if (LetterTemplates.all.containsKey(c) ||
              LetterTemplates.all.containsKey(c.toUpperCase()) ||
              LetterTemplates.all.containsKey(c.toLowerCase())) {
            allChars.add(c);
          }
        }
      }
      if (allChars.isNotEmpty) {
        final idx = _taskIdx % allChars.length;
        var letter = allChars[idx];
        // Bevorzuge Grossbuchstaben-Templates (mehr abgedeckt)
        if (!LetterTemplates.all.containsKey(letter)) {
          if (LetterTemplates.all.containsKey(letter.toUpperCase())) {
            letter = letter.toUpperCase();
          } else if (LetterTemplates.all.containsKey(letter.toLowerCase())) {
            letter = letter.toLowerCase();
          }
        }
        _currentLetter = letter;
        _currentTemplate =
            LetterTemplates.all[_currentLetter] ?? LetterTemplates.all['A']!;
        _strokes.clear();
        _currentPoints = [];
        _lastFeedback = null;
        _showDemo = false;
        _traceMode = false;
        _guidedSuccess = false;
        _letterAssisted = false;
        return;
      }
    }
    // Lehrplan-basierte Auswahl: leichte Buchstaben zuerst, mit
    // gelegentlichen Wiederholungen.
    final pool = _currentPool();
    if (pool.isEmpty) {
      _currentLetter = 'A';
    } else {
      // 70% Lehrplan-Progression, 30% Wiederholung frueherer Buchstaben.
      if (_curriculumIdx > 0 && _rng.nextDouble() < 0.3) {
        // Wiederhole einen frueheren Buchstaben (Festigung).
        _currentLetter = pool[_rng.nextInt(_curriculumIdx)];
      } else {
        final idx = _curriculumIdx.clamp(0, pool.length - 1);
        _currentLetter = pool[idx];
      }
    }
    _currentTemplate =
        LetterTemplates.all[_currentLetter] ?? LetterTemplates.all['A']!;
    _strokes.clear();
    _currentPoints = [];
    _lastFeedback = null;
    _showDemo = false;
    _traceMode = false;
    _guidedSuccess = false;
    _letterAssisted = false;
  }

  /// Pool basierend auf aktuellem Modus + Lehrplan-Reihenfolge.
  List<String> _currentPool() {
    switch (_mode) {
      case WritingMode.uppercase:
        return LetterTemplates.curriculumOrderUppercase;
      case WritingMode.lowercase:
        return LetterTemplates.curriculumOrderLowercase;
      case WritingMode.numbers:
        return LetterTemplates.curriculumOrderNumbers;
      case WritingMode.mixed:
        // Mische alle drei Pools nach Schwierigkeit
        return [
          ...LetterTemplates.curriculumOrderUppercase.take(10),
          ...LetterTemplates.curriculumOrderLowercase.take(10),
          ...LetterTemplates.curriculumOrderNumbers,
          ...LetterTemplates.curriculumOrderUppercase.skip(10),
          ...LetterTemplates.curriculumOrderLowercase.skip(10),
        ];
    }
  }

  void _switchMode(WritingMode newMode) {
    setState(() {
      _mode = newMode;
      _curriculumIdx = 0;
      _correctCount = 0;
      _taskIdx = 0;
      _pickNextLetter();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakPrompt());
  }

  void _speakPrompt() {
    _speakCoachLine('Schreib ein $_currentLetter!');
  }

  void _speakCoachLine(String text) {
    if (!mounted || !widget.appState.state.settings.voiceEnabled) return;
    unawaited(LumoVoice.instance.speakBundledWebsiteRecording(text).then<void>(
          (_) {},
          onError: (Object _, StackTrace __) {},
        ));
  }

  void _onPanStart(Offset localPosition) {
    if (_checkInFlight || _lastFeedback != null || _showDemo || _guidedSuccess)
      return;
    setState(() => _currentPoints = [localPosition]);
  }

  void _onPanUpdate(Offset localPosition) {
    if (_currentPoints.isEmpty) return;
    if ((_currentPoints.last - localPosition).distanceSquared < 0.16) return;
    _currentPoints.add(localPosition);
    _inkChanged.notifyListeners();
  }

  void _onPanEnd() {
    setState(() {
      if (_currentPoints.isNotEmpty) {
        _strokes.add(WritingStroke(List.of(_currentPoints)));
      }
      _currentPoints = [];
    });
  }

  void _onPanCancel() {
    if (_currentPoints.isNotEmpty) setState(() => _currentPoints = []);
  }

  void _clearCanvas() {
    if (_lastFeedback?.matched == true || _guidedSuccess) return;
    HapticFeedback.lightImpact();
    setState(() {
      _strokes.clear();
      _currentPoints = [];
      _lastFeedback = null;
      _showDemo = false;
      _traceMode = false;
    });
  }

  void _resumeAttempt() {
    if (_lastFeedback == null || _lastFeedback!.matched) return;
    _demoCtrl.stop();
    setState(() {
      _lastFeedback = null;
      _showDemo = false;
    });
  }

  void _undoStroke() {
    if (_strokes.isEmpty ||
        _currentPoints.isNotEmpty ||
        _lastFeedback != null ||
        _guidedSuccess ||
        _showDemo) return;
    setState(() => _strokes.removeLast());
  }

  void _checkWriting() {
    // Re-Entry-Guard fuer Doppel-Taps.
    if (_checkInFlight) return;
    if (_strokes.isEmpty ||
        _currentPoints.isNotEmpty ||
        _showDemo ||
        _guidedSuccess) return;
    if (_lastFeedback != null && _lastFeedback!.matched) return;

    _checkInFlight = true;
    try {
      HapticFeedback.lightImpact();
      final feedback = WritingFeedbackEngine.generate(
        template: _currentTemplate,
        userStrokes: _strokes,
      );
      // Tracing is rehearsal. It must not earn stars or finish the task.
      if (_traceMode && feedback.matched) {
        setState(() {
          _guidedSuccess = true;
          _showDemo = false;
        });
        return;
      }
      // Phase 6: Schreibversuch in WritingProgressRepository protokollieren,
      // damit die Eltern-Karte 'Schreibcoach-Uebungsstand' echte Daten zeigt.
      if (WritingFeatureFlags.enableProgressTracking) {
        unawaited(_progressRepo.recordAttempt(
          letter: _currentLetter,
          correct: feedback.matched,
        ));
      }
      // Für Lernbericht und Lehrerbereich: jeder Schreibversuch zählt als Aufgabe.
      unawaited(widget.appState.recordLearningAnswer(
        subject: 'Schreiben',
        unit: 'Buchstaben schreiben',
        correct: feedback.matched,
        hintUsed: _letterAssisted,
        prompt: 'Buchstabe $_currentLetter schreiben',
      ));
      if (!feedback.matched) _letterAssisted = true;
      setState(() {
        _lastFeedback = feedback;
        _showDemo = !feedback.matched;
      });
      _speakCoachLine(feedback.message);
      if (feedback.type == FeedbackType.correct) {
        _bounceCtrl.forward(from: 0);
        _correctCount++;
        // Lehrplan-Progression: nach jeder richtigen Antwort kommt
        // der naechste Buchstabe in der Lehrplan-Reihenfolge.
        final pool = _currentPool();
        _curriculumIdx = (_curriculumIdx + 1).clamp(0, pool.length - 1);
        widget.appState.addStars(2);
        widget.appState.addXp(10);
        // The child reviews the successful stroke and selects Weiter.
        // No delayed duplicate advance after a fast tap.
      } else if (_showDemo) {
        _playDemoAnimation();
      }
    } finally {
      _checkInFlight = false;
    }
  }

  void _nextTask() {
    if (_lastFeedback?.matched != true) return;
    if (_taskIdx + 1 >= _totalTasks) {
      _showFinish();
      return;
    }
    setState(() {
      _taskIdx++;
      _pickNextLetter();
    });
    _entryCtrl.forward(from: 0);
    _speakPrompt();
  }

  void _retry({bool withTrace = false}) {
    HapticFeedback.lightImpact();
    setState(() {
      _strokes.clear();
      _currentPoints = [];
      _lastFeedback = null;
      _showDemo = false;
      _guidedSuccess = false;
      _traceMode = withTrace;
      if (withTrace) _letterAssisted = true;
    });
  }

  void _playDemoAnimation() {
    if (widget.appState.state.settings.reduceAnimations ||
        MediaQuery.disableAnimationsOf(context)) {
      _demoCtrl.value = 1;
    } else {
      _demoCtrl.forward(from: 0);
    }
  }

  void _replayDemo() {
    if (_lastFeedback?.matched == true ||
        _currentPoints.isNotEmpty ||
        _guidedSuccess) return;
    _letterAssisted = true;
    setState(() => _showDemo = true);
    _playDemoAnimation();
    _speakCoachLine(_currentTemplate.description);
  }

  void _showFinish() {
    if (_finishing) return;
    _finishing = true;
    final stars = ((_correctCount / _totalTasks) * 5).round().clamp(1, 5);
    widget.appState.addStars(stars);
    widget.appState.addXp(_correctCount * 12);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: LumoVisualTokens.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('✏️ Schreibcoach fertig!',
            textAlign: TextAlign.center,
            style:
                TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$_correctCount / $_totalTasks Buchstaben richtig!',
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
              Navigator.of(context).pop();
              Navigator.of(context).pop();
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
    return Scaffold(
      backgroundColor: LumoVisualTokens.night,
      body: LumoSceneBackground(
        key: const ValueKey('writing-coach-blue-scene'),
        scene: LumoScene.learning,
        dimmed: true,
        child: SafeArea(
          child: Column(children: [
            _buildTopBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: AnimatedBuilder(
                      animation: _entryCtrl,
                      builder: (_, child) =>
                          Opacity(opacity: _entryCtrl.value, child: child),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildPrompt(),
                          const SizedBox(height: 12),
                          if (widget.customWords?.isNotEmpty != true) ...[
                            _buildModePicker(),
                            const SizedBox(height: 14),
                          ],
                          _buildStudioLabel(),
                          _buildCanvas(),
                          const SizedBox(height: 12),
                          if (_lastFeedback != null) ...[
                            _buildFeedback(),
                            const SizedBox(height: 12),
                          ],
                          _buildControls(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ]),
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
          onPressed: () => Navigator.of(context).pop(),
        ),
        Expanded(
          child: Column(children: [
            Text('Aufgabe ${_taskIdx + 1} / $_totalTasks',
                style: const TextStyle(
                    fontFamily: 'Nunito',
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2)),
            const Text('Schreibcoach',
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
            Text('$_correctCount',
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
    // Polish: zentrale LumoPromptCard statt ad-hoc Container.
    // Konsistente Hierarchie mit WordCoach: Label oben (klein),
    // Title unten (gross + Akzentfarbe). Speaker-Icon rechts.
    return LumoPromptCard(
      label: 'Mit dem Finger oder Stift. Lass dir Zeit!',
      title: RegExp(r'^\d$').hasMatch(_currentLetter)
          ? 'Schreibe die Zahl $_currentLetter.'
          : 'Schreibe den Buchstaben $_currentLetter.',
      accent: LumoVisualTokens.lessonAnswerDeep,
      leading: SizedBox(
        width: 44,
        height: 44,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: LumoVisualTokens.glassDeep,
          ),
          child: ClipOval(
            child: Image.asset(LumoDesignFoxPose.avatar.assetPath,
                fit: BoxFit.cover, excludeFromSemantics: true),
          ),
        ),
      ),
      onSpeakerTap:
          widget.appState.state.settings.voiceEnabled ? _speakPrompt : null,
    );
  }

  /// Heinz-Erweiterung: 4-Modus-Picker (Gross/Klein/Zahlen/Gemischt).
  /// Premium-Pills mit aktivem Highlight.
  Widget _buildModePicker() {
    const modes = [
      (WritingMode.uppercase, 'ABC', 'Groß'),
      (WritingMode.lowercase, 'abc', 'Klein'),
      (WritingMode.numbers, '123', 'Zahlen'),
      (WritingMode.mixed, '', 'Mix'),
    ];
    return Wrap(
      key: const ValueKey('writing-coach-mode-picker'),
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (mode, symbol, label) in modes)
          Semantics(
            selected: _mode == mode,
            child: OutlinedButton(
              onPressed: () => _switchMode(mode),
              style: OutlinedButton.styleFrom(
                backgroundColor: _mode == mode
                    ? LumoVisualTokens.gold
                    : LumoVisualTokens.glassDeep,
                foregroundColor: _mode == mode
                    ? LumoVisualTokens.night
                    : LumoVisualTokens.white,
                side: BorderSide(
                    color: _mode == mode
                        ? LumoVisualTokens.goldLight
                        : LumoVisualTokens.cyan.withOpacity(.60)),
                minimumSize: const Size(54, 48),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (symbol.isEmpty) ...[
                  const Icon(Icons.shuffle_rounded, size: 18),
                  const SizedBox(width: 6),
                ],
                Text(symbol.isEmpty ? label : '$symbol $label',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
            ),
          ),
      ],
    );
  }

  Widget _buildStudioLabel() {
    final (label, icon) = switch ((_guidedSuccess, _showDemo, _traceMode)) {
      (true, _, _) => ('Jetzt ohne Spur!', Icons.auto_awesome_rounded),
      (_, true, _) => ('Lumo zeichnet vor', Icons.play_circle_outline_rounded),
      (_, _, true) => ('Folge der hellen Spur.', Icons.route_rounded),
      _ => ('Deine Schreibtafel', Icons.edit_rounded),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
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
      aspectRatio: _paperAspect,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF3FAFF),
          borderRadius:
              const BorderRadius.vertical(bottom: Radius.circular(20)),
          border: Border.all(color: LumoVisualTokens.cyan, width: 2),
        ),
        child: ClipRRect(
          borderRadius:
              const BorderRadius.vertical(bottom: Radius.circular(17)),
          child: LayoutBuilder(builder: (context, box) {
            Offset toPaper(Offset point) =>
                point * (_paperHeight / box.maxHeight);
            return LumoInkSurface(
              key: const ValueKey('lumo-letter-ink-surface'),
              onStart: (point) => _onPanStart(toPaper(point)),
              onUpdate: (point) => _onPanUpdate(toPaper(point)),
              onEnd: _onPanEnd,
              onCancel: _onPanCancel,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _WritingCanvasPainter(
                    strokes: List.of(_strokes),
                    currentPoints: _currentPoints,
                    showDemo: _showDemo,
                    traceMode: _traceMode,
                    demo: _demoCtrl,
                    inkChanged: _inkChanged,
                    template: _currentTemplate,
                    accent: LumoVisualTokens.lessonAnswerDeep,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            );
          }),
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
    return AnimatedBuilder(
      animation: _bounceCtrl,
      builder: (_, child) {
        final s = f.matched && f.type == FeedbackType.correct
            ? 1 + math.sin(_bounceCtrl.value * math.pi) * 0.05
            : 1.0;
        return Transform.scale(scale: s, child: child);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border, width: 2),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: const Color(0xFF143254), size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Text(f.message,
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF143254))),
          ),
        ]),
      ),
    );
  }

  Widget _buildControls() {
    final readyForCheck = _strokes.isNotEmpty &&
        _currentPoints.isEmpty &&
        _lastFeedback == null &&
        !_showDemo &&
        !_guidedSuccess;
    final correcting = _lastFeedback != null && !_lastFeedback!.matched;
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: [
        if (_guidedSuccess)
          _btn(Icons.edit_rounded, 'Selbst schreiben', LumoVisualTokens.gold,
              () => _retry())
        else if (correcting || _showDemo) ...[
          _btn(Icons.route_rounded, 'Mit Spur üben', LumoVisualTokens.gold,
              () => _retry(withTrace: true)),
          _btn(Icons.edit_rounded, 'Selbst schreiben', _gradient[0],
              () => _retry()),
          if (correcting)
            _btn(Icons.gesture_rounded, 'Zeichnung ergänzen', _gradient[0],
                _resumeAttempt),
          _btn(Icons.replay_rounded, 'Nochmal zeigen', _gradient[0],
              _replayDemo),
        ] else if (_lastFeedback?.matched != true) ...[
          if (_strokes.isNotEmpty)
            _btn(Icons.undo_rounded, 'Strich zurück',
                LumoVisualTokens.glassDeep, _undoStroke),
          _btn(Icons.clear_rounded, 'Löschen', LumoVisualTokens.glassDeep,
              _clearCanvas),
          _btn(Icons.visibility_rounded, 'Lumo zeigt',
              LumoVisualTokens.lessonPanel, _replayDemo),
        ],
        if (readyForCheck)
          _btn(Icons.check_circle_rounded, 'Fertig', LumoVisualTokens.gold,
              _checkWriting),
        if (_lastFeedback != null && _lastFeedback!.matched)
          _btn(Icons.arrow_forward_rounded, 'Weiter', LumoVisualTokens.gold,
              _nextTask),
      ],
    );
  }

  Widget _btn(IconData icon, String label, Color color, VoidCallback onTap) {
    final foreground =
        color == LumoVisualTokens.gold ? LumoVisualTokens.night : Colors.white;
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, color: foreground, size: 20),
      label: Text(label,
          style: TextStyle(
              fontFamily: 'Nunito',
              fontWeight: FontWeight.w900,
              color: foreground,
              fontSize: 13)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// CANVAS PAINTER — zeichnet Linien, User-Strokes und Demo-Strokes
// ════════════════════════════════════════════════════════════════════════

class _WritingCanvasPainter extends CustomPainter {
  _WritingCanvasPainter({
    required this.strokes,
    required this.currentPoints,
    required this.showDemo,
    required this.traceMode,
    required this.demo,
    required Listenable inkChanged,
    required this.template,
    required this.accent,
  }) : super(repaint: Listenable.merge([demo, inkChanged]));
  final List<WritingStroke> strokes;
  final List<Offset> currentPoints;
  final bool showDemo;
  final bool traceMode;
  final Animation<double> demo;
  final LetterTemplate template;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.height / _LumoWritingCoachScreenState._paperHeight;
    canvas.save();
    canvas.scale(scale);
    size = Size(size.width / scale, size.height / scale);
    final w = size.width;
    final h = size.height;

    // Schreiblinien: 3 horizontale Hilfslinien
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

    // Demo-Stroke: skaliere Template (100x100) auf einen Buchstaben-Bereich
    if (showDemo || traceMode) {
      _drawDemo(canvas, size);
    }

    // User-Strokes
    final userPaint = Paint()
      ..color = accent
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (!showDemo) {
      for (final s in strokes) {
        _drawStroke(canvas, s.points, userPaint);
      }
      _drawStroke(canvas, currentPoints, userPaint);
    }
    canvas.restore();
  }

  void _drawDemo(Canvas canvas, Size size) {
    // Demo wird in einem zentrierten Bereich gezeichnet
    final w = size.width;
    final h = size.height;
    final letterSize = h * 0.7;
    final offsetX = (w - letterSize) / 2;
    final offsetY = (h - letterSize) / 2;

    final signature = template.demoStrokes.where((s) => s.isNotEmpty);
    final paths = [
      for (final stroke in signature)
        [
          for (final p in stroke)
            Offset(offsetX + p.dx * letterSize / 100,
                offsetY + p.dy * letterSize / 100)
        ],
    ];
    if (paths.isEmpty) return;
    final rounds = const {'O', 'o', '0'}.contains(template.letter);
    Path mkPath(List<Offset> points) {
      final result = Path()..moveTo(points.first.dx, points.first.dy);
      if (rounds && points.length > 4) {
        final bounds = WritingStroke(points).bounds;
        final half = (template.letter == 'O' ? 1 : -1) * math.pi;
        result.arcTo(bounds, -math.pi / 2, half, true);
        result.arcTo(bounds, -math.pi / 2 + half, half, false);
      } else {
        for (final point in points.skip(1)) {
          result.lineTo(point.dx, point.dy);
        }
      }
      return result;
    }

    final visualPaths = [for (final points in paths) mkPath(points)];
    final ghostPaint =
        _pen(const Color(0xFF2C7CBC).withOpacity(traceMode ? .25 : .16), 8);
    final startDot = Paint()..color = const Color(0xFF117C94);
    for (var i = 0; i < paths.length; i++) {
      if (paths[i].length == 1) {
        canvas.drawCircle(paths[i].first, 4, Paint()..color = ghostPaint.color);
      } else {
        canvas.drawPath(visualPaths[i], ghostPaint);
      }
      if (!showDemo) canvas.drawCircle(paths[i].first, 4, startDot);
    }
    if (!showDemo) return;

    // Trace by path length, preserving the original corner shapes on
    // letters such as A, while round templates can use a real ellipse.
    final demoPaint = _pen(const Color(0xFF127B9B), 6);
    final metrics = [
      for (final path in visualPaths) path.computeMetrics().firstOrNull
    ];
    final total =
        metrics.fold<double>(0, (n, metric) => n + (metric?.length ?? 0));
    var remaining = total * demo.value;
    for (var i = 0; i < paths.length; i++) {
      final metric = metrics[i];
      if (metric == null) {
        canvas.drawCircle(paths[i].first, 3, Paint()..color = demoPaint.color);
        continue;
      }
      if (remaining >= metric.length || demo.value >= 1) {
        canvas.drawPath(visualPaths[i], demoPaint);
        remaining -= metric.length;
        continue;
      }
      canvas.drawPath(metric.extractPath(0, remaining), demoPaint);
      final tip =
          metric.getTangentForOffset(remaining)?.position ?? paths[i].first;
      canvas.drawCircle(tip, 7, Paint()..color = const Color(0xFFE2A423));
      return;
    }
  }

  Paint _pen(Color color, double width) => Paint()
    ..color = color
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;

  void _drawStroke(Canvas canvas, List<Offset> pts, Paint paint) {
    if (pts.isEmpty) return;
    if (pts.length == 1) {
      canvas.drawCircle(
          pts.first, paint.strokeWidth / 2, Paint()..color = paint.color);
      return;
    }
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_WritingCanvasPainter old) =>
      old.strokes != strokes ||
      old.currentPoints != currentPoints ||
      old.showDemo != showDemo ||
      old.traceMode != traceMode ||
      old.template.letter != template.letter;
}
