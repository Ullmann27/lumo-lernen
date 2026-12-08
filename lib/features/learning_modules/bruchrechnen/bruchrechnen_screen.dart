// ════════════════════════════════════════════════════════════════════════
// BRUCHRECHNEN — Klasse 4 Mathematik (interaktiv mit Pizza-Visualisierung)
// ════════════════════════════════════════════════════════════════════════
// Pizza wird in 2-8 Stuecke geteilt, ein Teil gegessen.
// Kind tippt richtigen Bruch (1/2, 1/3, 1/4, ...).
// 8 Aufgaben pro Session, progressive Schwierigkeit.
// ════════════════════════════════════════════════════════════════════════

import '../../../widgets/design/lumo_learning_module_frame.dart';
import '../../../theme/lumo_visual_tokens.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_state.dart';
import '../../../core/lumo_voice.dart';
import '../../../core/lumo_voice_clips.dart';
import '../learning_module_progress.dart';
import '../../learning/nextgen/module_task_scope.dart';
import '../lumo_phrases.dart';

String? _fractionValue(String answer) {
  final match =
      RegExp(r'^([+-]?\d+)\s*/\s*([+-]?\d+)$').firstMatch(answer.trim());
  if (match == null) return null;
  var numerator = int.tryParse(match[1]!);
  var denominator = int.tryParse(match[2]!);
  if (numerator == null || denominator == null || denominator == 0) return null;
  if (denominator < 0) {
    numerator = -numerator;
    denominator = -denominator;
  }
  final divisor = numerator.gcd(denominator);
  return '${numerator ~/ divisor}/${denominator ~/ divisor}';
}

/// Compare fraction values without rounding or treating 2/4 as different from 1/2.
bool areEquivalentFractionAnswers(String first, String second) {
  final value = _fractionValue(first);
  return value != null && value == _fractionValue(second);
}

class BruchrechnenScreen extends StatefulWidget {
  const BruchrechnenScreen({super.key, required this.appState});
  final LumoAppState appState;

  @override
  State<BruchrechnenScreen> createState() => _BruchrechnenScreenState();
}

class _BruchrechnenScreenState extends State<BruchrechnenScreen>
    with TickerProviderStateMixin {
  static const int _totalTasks = 8;
  static const List<Color> _gradient = [Color(0xFFF59E0B), Color(0xFFB45309)];

  late final AnimationController _bounceCtrl;
  late final AnimationController _shakeCtrl;
  late final AnimationController _entryCtrl;
  final _taskScopeKey = GlobalKey();
  late final LearningModuleProgress _progress;
  final _rng = math.Random();

  int _taskIdx = 0;
  int _correctCount = 0;
  bool _answered = false;
  String? _selectedAnswer;

  // Aktuelle Aufgabe: pizza in _nenner Stuecke, _gegessen Stuecke gegessen.
  // Frage: "Welcher Bruch wurde gegessen?" -> Antwort: gegessen/nenner
  late int _nenner;
  late int _gegessen;
  late List<String> _answers;

  static const _question = 'Welcher Bruch wurde gegessen?';
  String get _story =>
      'Von $_nenner Stücken ${_gegessen == 1 ? 'wurde' : 'wurden'} $_gegessen gegessen.';
  String get _prompt => '$_story $_question';
  String get _correctText => '$_gegessen/$_nenner';

  @override
  void initState() {
    super.initState();
    _progress = LearningModuleProgress(
      appState: widget.appState,
      subject: 'Mathematik',
      unit: 'Bruchrechnen einfach',
    );
    _bounceCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _shakeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _generateTask();
    _entryCtrl.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) => _speakTask());
  }

  @override
  void dispose() {
    _progress.dispose();
    _bounceCtrl.dispose();
    _shakeCtrl.dispose();
    _entryCtrl.dispose();
    super.dispose();
  }

  void _generateTask() {
    // Progressiver Schwierigkeitsgrad:
    // Aufgabe 1: Halbe (1/2), Aufgabe 2: Viertel
    // Aufgabe 3-4: Drittel/Viertel
    // Aufgabe 5-8: bis Achtel
    final maxNenner = _taskIdx < 2
        ? 2
        : _taskIdx < 4
            ? 4
            : 8;
    _nenner = 2 + _rng.nextInt(maxNenner - 1); // 2..maxNenner
    _gegessen = 1 + _rng.nextInt(_nenner - 1); // 1..nenner-1
    // Befund L9: Die ersten beiden Aufgaben waren immer 1/2. Die zweite
    // ist jetzt ein Viertel oder drei Viertel.
    if (_taskIdx == 1) {
      _nenner = 4;
      _gegessen = _rng.nextBool() ? 1 : 3;
    }

    // Enumerate a finite pool of distinct values. Equivalent fractions must
    // neither duplicate each other nor be offered as a wrong answer.
    final correctTxt = _correctText;
    final wrongValues = <String, String>{};
    for (var denominator = 2; denominator <= 8; denominator++) {
      for (var numerator = 1; numerator < denominator; numerator++) {
        final option = '$numerator/$denominator';
        if (!areEquivalentFractionAnswers(option, correctTxt)) {
          wrongValues.putIfAbsent(_fractionValue(option)!, () => option);
        }
      }
    }
    final wrongs = wrongValues.values.toList()..shuffle(_rng);
    _answers = [correctTxt, ...wrongs.take(3)]..shuffle(_rng);
    _answered = false;
    _selectedAnswer = null;
  }

  void _speakTask() {
    if (!mounted) return;
    final settings = widget.appState.state.settings;
    if (settings.autoReadEnabled && !settings.calmMode) _playTask();
  }

  Future<void> _playTask() async {
    if (!_canSpeakTask) return;
    final task = _taskIdx;
    final voice = LumoVoice.instance;
    if (LumoVoiceClips.website) {
      await LumoVoiceClips.ensureFreeLoaded();
      if (!_canSpeakTask || task != _taskIdx) return;
      // Do not lose the original short question while the complete story
      // still has no matching original recording. Never switch voices.
      final full = LumoVoiceClips.freeLessonSequence(_prompt);
      await voice
          .speakBundledWebsiteRecording(full.isEmpty ? _question : _prompt);
    } else {
      await voice.speakAndWait(_prompt);
    }
  }

  bool get _canSpeakTask =>
      mounted &&
      !_answered &&
      widget.appState.state.settings.voiceEnabled &&
      (ModalRoute.isCurrentOf(context) ?? true);

  void _onAnswer(String answer) async {
    if (_answered || _progress.hasPending) return;
    HapticFeedback.lightImpact();
    setState(() {
      _selectedAnswer = answer;
      _answered = true;
    });
    final isCorrect = areEquivalentFractionAnswers(answer, _correctText);
    if (!await _progress.saveAnswer(
          problemKey: 'Pizza: $_gegessen/$_nenner',
          correct: isCorrect,
          stars: isCorrect ? 1 : 0,
          xp: isCorrect ? 10 : 0,
        ) ||
        !mounted) {
      return;
    }
    if (isCorrect) {
      _bounceCtrl.forward(from: 0);
      setState(() => _correctCount++);
      try {
        LumoVoice.instance.speak(LumoPhrases.correct());
      } catch (_) {}
      if (!await _progress.feedbackDelay(const Duration(milliseconds: 1300)) ||
          !mounted) {
        return;
      }
      _nextTask();
    } else {
      HapticFeedback.mediumImpact();
      _shakeCtrl.forward(from: 0);
      try {
        LumoVoice.instance.speak(
            '${LumoPhrases.wrongGentle()} Das war $_gegessen von $_nenner Stücken.');
      } catch (_) {}
      if (!await _progress.feedbackDelay(const Duration(milliseconds: 2400)) ||
          !mounted) {
        return;
      }
      _nextTask();
    }
  }

  void _nextTask() {
    if (_taskIdx + 1 >= _totalTasks) {
      _showFinish();
      return;
    }
    setState(() {
      _taskIdx++;
      _generateTask();
    });
    _entryCtrl.forward(from: 0);
    _speakTask();
  }

  void _showFinish() async {
    final stars = ((_correctCount / _totalTasks) * 5).round().clamp(1, 5);
    if (!await _progress.saveBonus(stars: stars, xp: _correctCount * 12) ||
        !mounted) {
      return;
    }
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFFFFFBEB),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('🍕 Geschafft!',
            textAlign: TextAlign.center,
            style:
                TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$_correctCount / $_totalTasks Brüche richtig!',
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

  Widget _withTaskContext(Widget child) => ModuleTaskScope(
        key: _taskScopeKey,
        appState: widget.appState,
        progress: _progress,
        moduleId: 'm4_bruch',
        taskKey: _taskIdx,
        prompt: _prompt,
        objective: 'Du beschreibst einen Anteil mit Zähler und Nenner.',
        answerChoices: _answers,
        onConfirmChoice: (index) => _onAnswer(_answers[index]),
        helpSteps: [
          'Schau zuerst auf die ganze Pizza. Alle gleich großen Stücke zusammen bestimmen den Nenner unten.',
          'Es gibt $_nenner gleich große Stücke. Zähle jetzt nur die als gegessen markierten Stücke für den Zähler oben.',
          'Oben steht die Anzahl gegessener Stücke, unten die Anzahl aller Stücke: $_gegessen von $_nenner. Wähle den passenden Bruch; ein gleich großer gekürzter Bruch zählt ebenfalls.',
        ],
        answering: !_answered,
        lastAnswer: _selectedAnswer,
        lastCorrect: _answered && _selectedAnswer != null
            ? areEquivalentFractionAnswers(_selectedAnswer!, _correctText)
            : null,
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    return LearningModuleProgressScope(
      progress: _progress,
      child: LumoLearningModuleFrame(
        appState: widget.appState,
        title: 'Mathe-Abenteuer',
        moduleTitle: 'Brüche erkennen',
        icon: Icons.pie_chart_rounded,
        taskIndex: _taskIdx,
        totalTasks: _totalTasks,
        correctAnswers: _correctCount,
        progressLabel: 'Bruch',
        canLeave: () => !_progress.hasPending,
        companionUnit: _progress.unit,
        child: _withTaskContext(AnimatedBuilder(
          animation: _entryCtrl,
          builder: (_, child) => Opacity(
              opacity: LumoLessonStyle.reducedMotion(context, widget.appState)
                  ? 1
                  : _entryCtrl.value,
              child: child),
          child: Column(children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Flexible(
                  child: Text(_question,
                      style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: LumoVisualTokens.white)),
                ),
                IconButton(
                  tooltip: 'Bruchaufgabe anhören',
                  color: LumoVisualTokens.white,
                  onPressed: _canSpeakTask ? _playTask : null,
                  icon: const Icon(Icons.volume_up_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            enterModuleQuestion(
                widget.appState, _taskIdx, _buildPizzaVisualization()),
            const SizedBox(height: 8),
            Text(_story,
                style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: LumoVisualTokens.white)),
            const SizedBox(height: 8),
            _buildAnswerGrid(),
          ]),
        )),
      ),
    );
  }

  Widget _buildPizzaVisualization() {
    return LayoutBuilder(builder: (context, constraints) {
      final diameter = constraints.maxWidth >= 500 ? 192.0 : 156.0;
      return AnimatedBuilder(
        animation: _shakeCtrl,
        builder: (_, child) {
          final shake = LumoLessonStyle.reducedMotion(context, widget.appState)
              ? 0.0
              : math.sin(_shakeCtrl.value * math.pi * 6) * 5;
          return Transform.translate(offset: Offset(shake, 0), child: child);
        },
        child: SizedBox(
          width: diameter,
          height: diameter,
          child: CustomPaint(
            painter: _PizzaPainter(
              slices: _nenner,
              eatenSlices: _gegessen,
            ),
          ),
        ),
      );
    });
  }

  Widget _buildAnswerGrid() {
    return LumoLessonAnswerGrid(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 2.0,
      children: _answers.map((a) => _buildAnswerButton(a)).toList(),
    );
  }

  Widget _buildAnswerButton(String value) {
    final isSelected = _selectedAnswer == value;
    final isCorrect = areEquivalentFractionAnswers(value, _correctText);
    Color bgColor = LumoVisualTokens.lessonAnswer;
    Color textColor = LumoVisualTokens.white;
    Color borderColor = LumoVisualTokens.cyan.withValues(alpha: .8);
    if (_answered) {
      if (isSelected && isCorrect) {
        bgColor = const Color(0xFFD1FAE5);
        textColor = const Color(0xFF065F46);
        borderColor = const Color(0xFF10B981);
      } else if (isSelected && !isCorrect) {
        bgColor = const Color(0xFFFEE2E2);
        textColor = const Color(0xFF991B1B);
        borderColor = const Color(0xFFEF4444);
      } else if (!isSelected && isCorrect) {
        bgColor = const Color(0xFFFEF3C7);
        textColor = const Color(0xFF713F12);
        borderColor = const Color(0xFFFCD34D);
      }
    }
    return AnimatedBuilder(
      animation: _bounceCtrl,
      builder: (_, child) {
        final s = isSelected &&
                isCorrect &&
                !LumoLessonStyle.reducedMotion(context, widget.appState)
            ? 1 + math.sin(_bounceCtrl.value * math.pi) * 0.1
            : 1.0;
        return Transform.scale(scale: s, child: child);
      },
      child: LumoLessonAnswerTap(
        correct: _answered && isSelected ? isCorrect : null,
        onTap: _answered ? null : () => _onAnswer(value),
        child: AnimatedContainer(
          duration: LumoLessonStyle.reducedMotion(context, widget.appState)
              ? Duration.zero
              : const Duration(milliseconds: 200),
          decoration:
              LumoLessonStyle.answer(background: bgColor, border: borderColor),
          child: Center(
            child: Text(value,
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: textColor)),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// PIZZA-PAINTER mit Schatten + gegessenen Stuecken
// ════════════════════════════════════════════════════════════════════════

class _PizzaPainter extends CustomPainter {
  _PizzaPainter({required this.slices, required this.eatenSlices});
  final int slices;
  final int eatenSlices;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 12;
    final sliceAngle = 2 * math.pi / slices;

    // Schatten unter der Pizza
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx + 4, center.dy + 8),
        width: radius * 2.1,
        height: radius * 0.4,
      ),
      Paint()..color = Colors.black.withOpacity(0.15),
    );

    // Krustenring
    canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = const Color(0xFFCD8B43)
          ..style = PaintingStyle.fill);

    // Innerer Käse-Bereich
    canvas.drawCircle(
        center,
        radius * 0.92,
        Paint()
          ..color = const Color(0xFFFCD34D)
          ..style = PaintingStyle.fill);

    // Gegessene Stuecke abdecken (heller / weiss = gegessen)
    for (int i = 0; i < eatenSlices; i++) {
      final startAngle = -math.pi / 2 + i * sliceAngle;
      // Gegessene Stuecke: weisses Feld
      canvas.drawPath(
        Path()
          ..moveTo(center.dx, center.dy)
          ..arcTo(Rect.fromCircle(center: center, radius: radius * 0.92),
              startAngle, sliceAngle, false)
          ..close(),
        Paint()
          ..color = const Color(0xFFF3F4F6)
          ..style = PaintingStyle.fill,
      );
      // Stricheltextur damit man sieht: "weg"
      _drawHatching(canvas, center, radius * 0.92, startAngle, sliceAngle);
    }

    // Belag-Pepperoni-Dots auf den NICHT-gegessenen Stuecken
    final pepRng = math.Random(slices * 17 + eatenSlices);
    for (int i = eatenSlices; i < slices; i++) {
      final startAngle = -math.pi / 2 + i * sliceAngle;
      final midAngle = startAngle + sliceAngle / 2;
      // 2-3 Pepperoni pro Stueck
      final dotCount = 2 + (i % 2);
      for (int d = 0; d < dotCount; d++) {
        final dist = (0.35 + pepRng.nextDouble() * 0.45) * radius;
        final a = midAngle + (pepRng.nextDouble() - 0.5) * sliceAngle * 0.7;
        final cx = center.dx + math.cos(a) * dist;
        final cy = center.dy + math.sin(a) * dist;
        canvas.drawCircle(
            Offset(cx, cy), 6, Paint()..color = const Color(0xFFDC2626));
        canvas.drawCircle(
            Offset(cx, cy), 4, Paint()..color = const Color(0xFFB91C1C));
      }
    }

    // Trennlinien zwischen Stuecken
    final linePaint = Paint()
      ..color = const Color(0xFF92400E)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    for (int i = 0; i < slices; i++) {
      final a = -math.pi / 2 + i * sliceAngle;
      canvas.drawLine(
        center,
        Offset(
            center.dx + math.cos(a) * radius, center.dy + math.sin(a) * radius),
        linePaint,
      );
    }

    // Krustenring oben drauf
    canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = const Color(0xFF92400E)
          ..strokeWidth = 4
          ..style = PaintingStyle.stroke);
  }

  void _drawHatching(Canvas canvas, Offset center, double radius,
      double startAngle, double sliceAngle) {
    final hatchPaint = Paint()
      ..color = Colors.grey.shade400
      ..strokeWidth = 1.5;
    // Pfad fuer den Stueck-Bereich
    final path = Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(Rect.fromCircle(center: center, radius: radius), startAngle,
          sliceAngle, false)
      ..close();
    canvas.save();
    canvas.clipPath(path);
    // Diagonale Stricheln
    for (double offset = -radius * 2; offset < radius * 2; offset += 8) {
      canvas.drawLine(
        Offset(center.dx - radius + offset, center.dy - radius),
        Offset(center.dx + offset, center.dy + radius),
        hatchPaint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PizzaPainter old) =>
      old.slices != slices || old.eatenSlices != eatenSlices;
}
