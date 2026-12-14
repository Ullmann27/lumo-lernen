// ════════════════════════════════════════════════════════════════════════
// DIE UHR — Klasse 2 Mathematik (interaktiv)
// ════════════════════════════════════════════════════════════════════════
// Visualisierung: echte Analog-Uhr mit Stunden- und Minutenzeiger.
// Kind sieht eine Uhrzeit gezeichnet und waehlt aus 4 Optionen die richtige.
// 8 Aufgaben pro Session: volle Stunden, halbe Stunden, Viertel.
// ════════════════════════════════════════════════════════════════════════

import '../../../widgets/design/lumo_learning_module_frame.dart';
import '../../../theme/lumo_visual_tokens.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_state.dart';
import '../../../core/lumo_voice.dart';
import '../lumo_phrases.dart';
import '../learning_module_progress.dart';
import '../../learning/nextgen/module_task_scope.dart';

class UhrLernenScreen extends StatefulWidget {
  const UhrLernenScreen({super.key, required this.appState, this.taskRandom});
  final LumoAppState appState;
  final math.Random? taskRandom;

  @override
  State<UhrLernenScreen> createState() => _UhrLernenScreenState();
}

class _UhrLernenScreenState extends State<UhrLernenScreen>
    with TickerProviderStateMixin {
  static const int _totalTasks = 8;
  static const List<Color> _gradient = [
    Color(0xFF8B5CF6),
    Color(0xFF6D28D9),
  ];

  late final AnimationController _bounceCtrl;
  late final AnimationController _shakeCtrl;
  late final AnimationController _entryCtrl;
  final _taskScopeKey = GlobalKey();
  late final LearningModuleProgress _progress;
  late final _rng = widget.taskRandom ?? math.Random();

  int _taskIdx = 0;
  int _correctCount = 0;
  bool _answered = false;
  String? _selectedAnswer;

  // Zifferblatt: Stunden 1–12, Minuten 0|15|30|45.
  late int _hour;
  late int _minute;
  late List<String> _answers;

  String get _correctText => _formatTime(_hour, _minute);

  String _formatTime(int h, int m) {
    final nextHour = h % 12 + 1;
    if (m == 0) return '$h Uhr';
    if (m == 30) return 'halb $nextHour';
    if (m == 15) return 'Viertel nach $h';
    if (m == 45) return 'Viertel vor $nextHour';
    return '$h:${m.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _progress = LearningModuleProgress(
      appState: widget.appState,
      subject: 'Mathematik',
      unit: 'Die Uhr',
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
    // Erste 2 Aufgaben: nur volle Stunden (leicht)
    // Dann auch halbe, dann Viertel
    final difficulty = _taskIdx < 2
        ? 0
        : _taskIdx < 5
            ? 1
            : 2;
    final minuteOptions = difficulty == 0
        ? [0]
        : difficulty == 1
            ? [0, 30]
            : [0, 15, 30, 45];
    _hour = 1 + _rng.nextInt(12); // 1..12, einschließlich des Übergangs 12 → 1
    _minute = minuteOptions[_rng.nextInt(minuteOptions.length)];

    final correctTxt = _correctText;
    final wrongOptions = <String>{};
    final possibles = <List<int>>[];
    for (int hh = 1; hh <= 12; hh++) {
      // Ablenkantworten üben dieselbe Stufe. Sonst verrät bereits die
      // einzige Antwort mit „Uhr“ die Lösung der leichten Aufgaben.
      for (final mm in minuteOptions) {
        if (hh == _hour && mm == _minute) continue;
        possibles.add([hh, mm]);
      }
    }
    possibles.shuffle(_rng);
    for (final p in possibles) {
      if (wrongOptions.length >= 3) break;
      wrongOptions.add(_formatTime(p[0], p[1]));
    }
    _answers = [correctTxt, ...wrongOptions]..shuffle(_rng);
    _answered = false;
    _selectedAnswer = null;
  }

  void _speakTask() {
    if (!widget.appState.state.settings.voiceEnabled) return;
    try {
      LumoVoice.instance.speak('Wie spät ist es?');
    } catch (_) {}
  }

  void _onAnswer(String answer) async {
    if (_answered || _progress.hasPending) return;
    HapticFeedback.lightImpact();
    setState(() {
      _selectedAnswer = answer;
      _answered = true;
    });
    final isCorrect = answer == _correctText;
    final saved = await _progress.saveAnswer(
      problemKey: 'Uhr: $_hour:$_minute',
      correct: isCorrect,
      stars: isCorrect ? 1 : 0,
      xp: isCorrect ? 8 : 0,
    );
    if (!saved || !mounted) return;
    if (isCorrect) {
      _bounceCtrl.forward(from: 0);
      setState(() => _correctCount++);
      try {
        LumoVoice.instance.speak(LumoPhrases.correct());
      } catch (_) {}
      if (!await _progress.feedbackDelay(const Duration(milliseconds: 1200)) ||
          !mounted) {
        return;
      }
      _nextTask();
    } else {
      HapticFeedback.mediumImpact();
      _shakeCtrl.forward(from: 0);
      try {
        LumoVoice.instance.speak(LumoPhrases.wrongGentle());
      } catch (_) {}
      // Bei Uhr direkt weiter (richtig wird hervorgehoben). 1500ms reichen,
      // damit das Kind die richtige Loesung sieht und die Stimme zu Ende
      // sprechen kann. Vorher waren es 3000ms (zweimal 1500) - das fuehlte
      // sich wie eingefrorene UI an.
      if (!await _progress.feedbackDelay(const Duration(milliseconds: 1500)) ||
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

  Future<void> _showFinish() async {
    final stars = ((_correctCount / _totalTasks) * 5).round().clamp(1, 5);
    final saved =
        await _progress.saveBonus(stars: stars, xp: _correctCount * 10);
    if (!saved || !mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFFFFFBEB),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('🕐 Geschafft!',
            textAlign: TextAlign.center,
            style:
                TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$_correctCount / $_totalTasks Uhrzeiten richtig!',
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

  Widget _withTaskContext(Widget child) => ModuleTaskScope(
        key: _taskScopeKey,
        appState: widget.appState,
        progress: _progress,
        moduleId: 'm2_uhr',
        taskKey: _taskIdx,
        prompt: 'Wie spät ist es auf der gezeigten Uhr?',
        objective:
            'Du liest die Uhr mit dem kurzen Stundenzeiger und dem langen Minutenzeiger.',
        answerChoices: _answers,
        onConfirmChoice: (index) => _onAnswer(_answers[index]),
        helpSteps: [
          'Finde zuerst den kurzen Zeiger für die Stunden. Der lange Zeiger zeigt die Minuten.',
          'Der lange Zeiger steht auf ${_minute == 0 ? 12 : _minute ~/ 5}. Von 12 aus zählt jeder Schritt zur nächsten Zahl fünf Minuten.',
          switch (_minute) {
            0 =>
              'Der lange Zeiger steht auf 12: Es ist eine volle Stunde. Lies jetzt die Zahl am kurzen Zeiger.',
            15 =>
              'Eine Viertelstunde ist vergangen. Wir sagen „Viertel nach“ der zuletzt erreichten vollen Stunde. ${uhrViertelSprechweise(_hour, _minute)}',
            30 =>
              'Eine halbe Stunde ist vergangen. „Halb“ nennt die kommende volle Stunde, auf die sich der kurze Zeiger zubewegt.',
            _ =>
              'Es fehlen fünfzehn Minuten zur nächsten vollen Stunde. Wir sagen „Viertel vor“ dieser kommenden Stunde. ${uhrViertelSprechweise(_hour, _minute)}',
          },
        ],
        answering: !_answered,
        lastAnswer: _selectedAnswer,
        lastCorrect: _answered ? _selectedAnswer == _correctText : null,
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    return LearningModuleProgressScope(
      progress: _progress,
      child: LumoLearningModuleFrame(
        appState: widget.appState,
        title: 'Mathe-Abenteuer',
        moduleTitle: 'Die Uhr',
        guidance: 'Kurz: Stunden. Lang: Minuten.',
        mistakeGuidance: 'Vergleiche die beiden Zeiger.',
        icon: Icons.schedule_rounded,
        taskIndex: _taskIdx,
        totalTasks: _totalTasks,
        correctAnswers: _correctCount,
        progressLabel: 'Uhrzeit',
        hasMistake: _answered && _selectedAnswer != _correctText,
        canLeave: () => !_progress.hasPending,
        companionUnit: _progress.unit,
        child: _withTaskContext(AnimatedBuilder(
          animation: _entryCtrl,
          builder: (_, child) {
            return Opacity(
                opacity: LumoLessonStyle.reducedMotion(context, widget.appState)
                    ? 1
                    : _entryCtrl.value,
                child: child);
          },
          child: LumoLessonTaskLayout(
            spacing: 8,
            task: Column(children: [
              const Text('Wie spät ist es?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: LumoVisualTokens.white)),
              const SizedBox(height: 8),
              enterModuleQuestion(widget.appState, _taskIdx, _buildClockFace()),
            ]),
            answers: _buildAnswerGrid(),
          ),
        )),
      ),
    );
  }

  Widget _buildClockFace() {
    return LayoutBuilder(builder: (context, constraints) {
      final shortWide = constraints.maxWidth >= 500 &&
          LumoLessonStyle.viewportHeight(context) < 540;
      final diameter = shortWide
          ? 160.0
          : constraints.maxWidth >= 500
              ? 224.0
              : 176.0;
      return AnimatedBuilder(
        animation: _shakeCtrl,
        builder: (_, child) {
          final shake = LumoLessonStyle.reducedMotion(context, widget.appState)
              ? 0.0
              : math.sin(_shakeCtrl.value * math.pi * 6) * 5;
          return Transform.translate(offset: Offset(shake, 0), child: child);
        },
        child: Container(
          width: diameter,
          height: diameter,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              colors: [Colors.white, Color(0xFFF3F4F6)],
              stops: [0.7, 1.0],
            ),
            border: Border.all(color: _gradient[1], width: 6),
            boxShadow: [
              BoxShadow(
                  color: _gradient[0].withOpacity(0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 6))
            ],
          ),
          child: CustomPaint(
            painter: _ClockPainter(
                hour: _hour, minute: _minute, color: _gradient[1]),
          ),
        ),
      );
    });
  }

  Widget _buildAnswerGrid() {
    final landscape = LumoLessonStyle.shortLandscape(context);
    return LumoLessonAnswerGrid(
      crossAxisCount: landscape ? 1 : 2,
      minimumHeight: landscape ? 56 : 68,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: landscape ? 8 : 12,
      crossAxisSpacing: 12,
      childAspectRatio: landscape ? 6 : 2.5,
      children: _answers.map((a) => _buildAnswerButton(a)).toList(),
    );
  }

  Widget _buildAnswerButton(String value) {
    final isSelected = _selectedAnswer == value;
    final isCorrect = value == _correctText;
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
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(value,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: textColor)),
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// CUSTOM PAINTER für die Analog-Uhr
// ════════════════════════════════════════════════════════════════════════

class _ClockPainter extends CustomPainter {
  _ClockPainter(
      {required this.hour, required this.minute, required this.color});
  final int hour;
  final int minute;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * .44;

    // Stundenmarkierungen (1-12)
    final markPaint = Paint()
      ..color = color.withOpacity(0.6)
      ..strokeWidth = (size.width * .012).clamp(2.0, 3.0)
      ..strokeCap = StrokeCap.round;
    final textStyle = TextStyle(
      fontFamily: 'Nunito',
      fontSize: (size.width * .085).clamp(14.0, 18.0),
      fontWeight: FontWeight.w900,
      color: color,
    );
    for (int i = 1; i <= 12; i++) {
      final angle = (i / 12) * 2 * math.pi - math.pi / 2;
      // Markierung
      final markOuter =
          center + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
      final markInner = center +
          Offset(
              math.cos(angle) * radius * .90, math.sin(angle) * radius * .90);
      canvas.drawLine(markInner, markOuter, markPaint);
      // Zahl
      final tp = TextPainter(
        text: TextSpan(text: '$i', style: textStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      final textPos = center +
          Offset(math.cos(angle) * radius * .78 - tp.width / 2,
              math.sin(angle) * radius * .78 - tp.height / 2);
      tp.paint(canvas, textPos);
      tp.dispose();
    }

    // Stundenzeiger (kürzer, dicker)
    final hourAngle =
        ((hour % 12) + minute / 60) / 12 * 2 * math.pi - math.pi / 2;
    final hourEnd = center +
        Offset(math.cos(hourAngle) * radius * .42,
            math.sin(hourAngle) * radius * .42);
    final hourPaint = Paint()
      ..color = color
      ..strokeWidth = (size.width * .03).clamp(4.5, 8.0)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, hourEnd, hourPaint);

    // Minutenzeiger (länger, dünner)
    final minuteAngle = (minute / 60) * 2 * math.pi - math.pi / 2;
    final minuteEnd = center +
        Offset(math.cos(minuteAngle) * radius * .65,
            math.sin(minuteAngle) * radius * .65);
    final minutePaint = Paint()
      ..color = const Color(0xFF00758A)
      ..strokeWidth = (size.width * .018).clamp(2.8, 5.0)
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, minuteEnd, minutePaint);

    // Mittelpunkt
    final hub = (size.width * .03).clamp(5.0, 8.0);
    canvas.drawCircle(center, hub, Paint()..color = color);
    canvas.drawCircle(center, hub / 2, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_ClockPainter old) =>
      old.hour != hour || old.minute != minute || old.color != color;
}

/// Befund L11: In Ostösterreich sagt man auch „viertel 4“ (3:15) und
/// „dreiviertel 4“ (3:45). Die Hilfe nennt beide Sprechweisen.
@visibleForTesting
String uhrViertelSprechweise(int hour, int minute) {
  final next = hour % 12 + 1;
  if (minute == 15) return 'Manche sagen auch „viertel $next“.';
  if (minute == 45) return 'Manche sagen auch „dreiviertel $next“.';
  return '';
}
