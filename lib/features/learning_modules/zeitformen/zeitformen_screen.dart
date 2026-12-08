// ════════════════════════════════════════════════════════════════════════
// ZEITFORMEN — Klasse 3 Deutsch (Vergangenheit / Gegenwart / Zukunft)
// ════════════════════════════════════════════════════════════════════════
// Aufgabentypen:
//   - 'In welcher Zeit steht der Satz?' (Satz -> Zeitform)
//   - 'Welcher Satz steht in der Zukunft?' (3 Saetze, einer richtig)
// 10 Aufgaben pro Session.
// ════════════════════════════════════════════════════════════════════════

import '../../../widgets/design/lumo_learning_module_frame.dart';
import '../../../theme/lumo_visual_tokens.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_state.dart';
import '../../../core/lumo_voice.dart';
import '../learning_module_progress.dart';
import '../learning_module_rounds.dart';
import '../../learning/nextgen/module_task_scope.dart';
import '../lumo_phrases.dart';

enum _Zeitform { vergangenheit, gegenwart, zukunft }

extension _ZeitformName on _Zeitform {
  String get label {
    switch (this) {
      case _Zeitform.vergangenheit:
        return 'Vergangenheit';
      case _Zeitform.gegenwart:
        return 'Gegenwart';
      case _Zeitform.zukunft:
        return 'Zukunft';
    }
  }

  String get hint {
    switch (this) {
      case _Zeitform.vergangenheit:
        return 'Was schon passiert ist (gestern)';
      case _Zeitform.gegenwart:
        return 'Was gerade passiert (jetzt)';
      case _Zeitform.zukunft:
        return 'Was noch passieren wird (morgen)';
    }
  }

  String get icon {
    switch (this) {
      case _Zeitform.vergangenheit:
        return '⏮';
      case _Zeitform.gegenwart:
        return '▶';
      case _Zeitform.zukunft:
        return '⏭';
    }
  }
}

class _SatzItem {
  const _SatzItem(this.satz, this.zeit);
  final String satz;
  final _Zeitform zeit;
}

enum _ZeitformFrageTyp { satzKategorisieren, satzAuswaehlen }

class ZeitformenScreen extends StatefulWidget {
  const ZeitformenScreen({
    super.key,
    required this.appState,
    this.narratePrompt,
  });
  final LumoAppState appState;

  /// Overrides only the local output for deterministic widget testing.
  final ValueChanged<String>? narratePrompt;

  @override
  State<ZeitformenScreen> createState() => _ZeitformenScreenState();
}

class _ZeitformenScreenState extends State<ZeitformenScreen>
    with TickerProviderStateMixin {
  static const int _totalTasks = 30;
  static const List<Color> _gradient = [
    Color(0xFF0EA5E9),
    Color(0xFF0369A1),
  ];

  static const List<_SatzItem> _saetze = [
    // Vergangenheit
    _SatzItem('Ich habe Eis gegessen.', _Zeitform.vergangenheit),
    _SatzItem('Wir spielten im Garten.', _Zeitform.vergangenheit),
    _SatzItem('Der Hund ist gelaufen.', _Zeitform.vergangenheit),
    _SatzItem('Sie sang ein Lied.', _Zeitform.vergangenheit),
    _SatzItem('Mama hat gekocht.', _Zeitform.vergangenheit),
    _SatzItem('Papa schwamm im See.', _Zeitform.vergangenheit),
    // Gegenwart
    _SatzItem('Ich spiele Fußball.', _Zeitform.gegenwart),
    _SatzItem('Der Vogel singt.', _Zeitform.gegenwart),
    _SatzItem('Mama kocht das Essen.', _Zeitform.gegenwart),
    _SatzItem('Wir lernen Mathe.', _Zeitform.gegenwart),
    _SatzItem('Die Sonne scheint.', _Zeitform.gegenwart),
    _SatzItem('Lumo lacht.', _Zeitform.gegenwart),
    // Zukunft
    _SatzItem('Ich werde morgen schwimmen.', _Zeitform.zukunft),
    _SatzItem('Wir werden Pizza essen.', _Zeitform.zukunft),
    _SatzItem('Der Hund wird bellen.', _Zeitform.zukunft),
    _SatzItem('Mama wird einkaufen gehen.', _Zeitform.zukunft),
    _SatzItem('Wir werden in die Schule fahren.', _Zeitform.zukunft),
    _SatzItem('Papa wird auch da sein.', _Zeitform.zukunft),
  ];

  final _taskScopeKey = GlobalKey();
  late final LearningModuleProgress _progress;
  late final LearningModuleRounds _rounds =
      LearningModuleRounds(progress: _progress, totalTasks: _totalTasks);

  late final AnimationController _bounceCtrl;
  late final AnimationController _shakeCtrl;
  late final AnimationController _entryCtrl;
  final _rng = math.Random();
  late final List<({int kind, _SatzItem sentence})> _round;

  int _taskIdx = 0;
  int _correctCount = 0;
  bool _answered = false;
  int? _selectedIdx;

  late _ZeitformFrageTyp _typ;
  late _SatzItem _korrektSatz;
  late _Zeitform _gefragteZeit;
  late List<_Zeitform> _zeitOptions;
  late List<_SatzItem> _satzOptions;

  @override
  void initState() {
    super.initState();
    _round = [
      for (var kind = 0; kind < _ZeitformFrageTyp.values.length; kind++)
        for (final sentence in _saetze) (kind: kind, sentence: sentence),
    ]..shuffle(_rng);
    _progress = LearningModuleProgress(
      appState: widget.appState,
      subject: 'Deutsch',
      unit: 'Zeitformen',
    );
    _bounceCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _shakeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _generateTask();
    _restoreRound();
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
    // The same sentence in the same type is never asked twice in one round.
    final plan = _round[_taskIdx];
    _typ = _ZeitformFrageTyp.values[plan.kind];
    _korrektSatz = plan.sentence;
    if (_typ == _ZeitformFrageTyp.satzKategorisieren) {
      _zeitOptions = List.of(_Zeitform.values)..shuffle(_rng);
    } else {
      _gefragteZeit = _korrektSatz.zeit;
      final andere = _saetze.where((s) => s.zeit != _gefragteZeit).toList()
        ..shuffle(_rng);
      _satzOptions = [_korrektSatz, ...andere.take(3)]..shuffle(_rng);
    }
    _answered = false;
    _selectedIdx = null;
  }

  bool get _categorize => _typ == _ZeitformFrageTyp.satzKategorisieren;

  String get _taskPrompt => _categorize
      ? 'In welcher Zeit steht der Satz „${_korrektSatz.satz}“?'
      : 'Welcher Satz steht in der ${_gefragteZeit.label}?';

  void _speakTask() {
    if (!mounted) return;
    final settings = widget.appState.state.settings;
    if (!settings.voiceEnabled ||
        !settings.autoReadEnabled ||
        settings.calmMode ||
        !(ModalRoute.isCurrentOf(context) ?? true)) {
      return;
    }
    final prompt = _categorize
        ? 'Lies oder höre den Satz: ${_korrektSatz.satz} '
            'In welcher Zeit steht der Satz?'
        : '$_taskPrompt Höre dir die Sätze an: '
            '${_satzOptions.map((option) => option.satz).join(' ')}';
    final output = widget.narratePrompt;
    if (output != null) {
      output(prompt);
    } else {
      LumoVoice.instance.speakAndWait(prompt);
    }
  }

  void _onAnswer(int idx, bool isCorrect) async {
    if (_answered || _progress.hasPending) return;
    HapticFeedback.lightImpact();
    setState(() {
      _selectedIdx = idx;
      _answered = true;
    });
    final saved = await _progress.saveAnswer(
      problemKey: '${_typ.name}:${_korrektSatz.satz}',
      correct: isCorrect,
      stars: isCorrect ? 1 : 0,
      xp: isCorrect ? 7 : 0,
    );
    if (!saved || !mounted) return;
    if (isCorrect) {
      _bounceCtrl.forward(from: 0);
      setState(() => _correctCount++);
      try {
        LumoVoice.instance.speak(LumoPhrases.correct());
      } catch (_) {}
    } else {
      HapticFeedback.mediumImpact();
      _shakeCtrl.forward(from: 0);
      try {
        LumoVoice.instance
            .speak('Schau nochmal - das ist ${_korrektSatz.zeit.label}!');
      } catch (_) {}
    }
    final canAdvance =
        await _progress.feedbackDelay(const Duration(milliseconds: 1500));
    if (!canAdvance || !mounted) return;
    _nextTask();
  }

  /// Continues at the round where the child stopped last time.
  Future<void> _restoreRound() async {
    final position = await _rounds.restore();
    if (position == null || !mounted || _taskIdx != 0 || _answered) return;
    setState(() {
      _taskIdx = position.completedTasks;
      _correctCount = position.correct;
      _generateTask();
    });
    _speakTask();
  }

  Future<void> _nextTask() async {
    if (_taskIdx + 1 >= _totalTasks) {
      _rounds.finished();
      _showFinish();
      return;
    }
    // After every tenth task: a real place to stop, with the place saved.
    if (!await _rounds.continueAfter(context,
        completedTasks: _taskIdx + 1, correct: _correctCount)) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    if (!mounted) return;
    setState(() {
      _taskIdx++;
      _generateTask();
    });
    _entryCtrl.forward(from: 0);
    _speakTask();
  }

  void _showFinish() async {
    final stars = ((_correctCount / _totalTasks) * 5).round().clamp(1, 5);
    final saved = await _progress.saveBonus(
      stars: stars,
      xp: _correctCount * 10,
    );
    if (!saved || !mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFFFFFBEB),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('⏰ Zeitformen-Quiz fertig!',
            textAlign: TextAlign.center,
            style:
                TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$_correctCount / $_totalTasks richtig!',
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

  Widget _withTaskContext(Widget child) {
    final categorize = _typ == _ZeitformFrageTyp.satzKategorisieren;
    final choices = categorize
        ? _zeitOptions.map((tense) => tense.label).toList()
        : _satzOptions.map((sentence) => sentence.satz).toList();
    final selected = _selectedIdx;
    return ModuleTaskScope(
      key: _taskScopeKey,
      appState: widget.appState,
      progress: _progress,
      moduleId: 'd3_zeitformen',
      taskKey: _taskIdx,
      prompt: _taskPrompt,
      objective:
          'Du erkennst Vergangenheit, Gegenwart und Zukunft an den Verbformen.',
      answerChoices: choices,
      onConfirmChoice: (index) => _onAnswer(
          index,
          categorize
              ? _zeitOptions[index] == _korrektSatz.zeit
              : _satzOptions[index].zeit == _gefragteZeit),
      helpSteps: [
        'Lies den ganzen Satz. Suche die Wörter, die sagen, was jemand tut oder was geschieht.',
        'Vergleiche: „ich spielte“ oder „ich habe gespielt“ ist Vergangenheit; „ich spiele“ ist Gegenwart; „ich werde spielen“ ist Zukunft.',
        categorize
            ? 'Untersuche jetzt nur die Verbform in „${_korrektSatz.satz}“. Vergleiche sie mit den drei Beispielen.'
            : 'Gesucht ist ${_gefragteZeit.label}: ${_gefragteZeit.hint}. Prüfe dafür die Verbform jedes angebotenen Satzes.',
      ],
      answering: !_answered,
      lastAnswer: selected == null ? null : choices[selected],
      lastCorrect: selected == null
          ? null
          : categorize
              ? _zeitOptions[selected] == _korrektSatz.zeit
              : _satzOptions[selected].zeit == _gefragteZeit,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LearningModuleProgressScope(
      progress: _progress,
      child: LumoLearningModuleFrame(
        appState: widget.appState,
        title: 'Wörter-Abenteuer',
        moduleTitle: 'Zeitformen',
        icon: Icons.history_rounded,
        taskIndex: _taskIdx,
        totalTasks: _totalTasks,
        inRounds: true,
        correctAnswers: _correctCount,
        progressLabel: 'Aufgabe',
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
          child: Column(children: [
            enterModuleQuestion(widget.appState, _taskIdx, _buildTaskHeader()),
            const SizedBox(height: 12),
            if (_typ == _ZeitformFrageTyp.satzKategorisieren) ...[
              _buildSatzAnzeige(_korrektSatz.satz),
              const SizedBox(height: 12),
              _buildZeitOptions(),
            ] else
              _buildSatzOptions(),
          ]),
        )),
      ),
    );
  }

  Widget _buildTaskHeader() {
    final text = _typ == _ZeitformFrageTyp.satzKategorisieren
        ? 'In welcher Zeit ist der Satz?'
        : 'Welcher Satz steht in der ${_gefragteZeit.label}?\n(${_gefragteZeit.hint})';
    return AnimatedBuilder(
      animation: _shakeCtrl,
      builder: (_, child) {
        final shake = LumoLessonStyle.reducedMotion(context, widget.appState)
            ? 0.0
            : math.sin(_shakeCtrl.value * math.pi * 8) * 6;
        return Transform.translate(offset: Offset(shake, 0), child: child);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: LumoVisualTokens.lessonPanel.withValues(alpha: .65),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: LumoVisualTokens.cyan.withValues(alpha: .55), width: 2),
        ),
        child: Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: LumoVisualTokens.white)),
      ),
    );
  }

  Widget _buildSatzAnzeige(String satz) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      decoration: BoxDecoration(
        color: LumoVisualTokens.lessonPanel.withValues(alpha: .65),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
            color: LumoVisualTokens.cyan.withValues(alpha: .55), width: 3),
        boxShadow: [
          BoxShadow(
              color: _gradient[0].withOpacity(0.2),
              blurRadius: 16,
              offset: const Offset(0, 6))
        ],
      ),
      child: Text('"$satz"',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: LumoVisualTokens.white)),
    );
  }

  Widget _buildZeitOptions() {
    return Column(
      children: List.generate(_zeitOptions.length, (idx) {
        final zeit = _zeitOptions[idx];
        final isCorrect = zeit == _korrektSatz.zeit;
        final isSelected = _selectedIdx == idx;
        Color bgColor = LumoVisualTokens.lessonAnswer;
        Color borderColor = LumoVisualTokens.cyan.withValues(alpha: .8);
        Color textColor = LumoVisualTokens.white;
        if (_answered && isSelected) {
          if (isCorrect) {
            bgColor = const Color(0xFFD1FAE5);
            textColor = const Color(0xFF065F46);
            borderColor = const Color(0xFF10B981);
          } else {
            bgColor = const Color(0xFFFEE2E2);
            textColor = const Color(0xFF991B1B);
            borderColor = const Color(0xFFEF4444);
          }
        } else if (_answered && isCorrect) {
          bgColor = const Color(0xFFFEF3C7);
          textColor = const Color(0xFF713F12);
          borderColor = const Color(0xFFFCD34D);
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AnimatedBuilder(
            animation: _bounceCtrl,
            builder: (_, child) {
              final scale = isSelected &&
                      isCorrect &&
                      !LumoLessonStyle.reducedMotion(context, widget.appState)
                  ? 1 + math.sin(_bounceCtrl.value * math.pi) * 0.06
                  : 1.0;
              return Transform.scale(scale: scale, child: child);
            },
            child: LumoLessonAnswerTap(
              correct: _answered && isSelected ? isCorrect : null,
              onTap: _answered ? null : () => _onAnswer(idx, isCorrect),
              child: AnimatedContainer(
                duration:
                    LumoLessonStyle.reducedMotion(context, widget.appState)
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                decoration: LumoLessonStyle.answer(
                    background: bgColor, border: borderColor),
                child: Row(children: [
                  Text(zeit.icon, style: const TextStyle(fontSize: 28)),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(zeit.label,
                            style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: textColor)),
                        Text(zeit.hint,
                            style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: textColor.withOpacity(0.7))),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildSatzOptions() {
    return Column(
      children: List.generate(_satzOptions.length, (idx) {
        final s = _satzOptions[idx];
        final isCorrect = s.zeit == _gefragteZeit;
        final isSelected = _selectedIdx == idx;
        Color bgColor = LumoVisualTokens.lessonAnswer;
        Color textColor = LumoVisualTokens.white;
        Color borderColor = LumoVisualTokens.cyan.withValues(alpha: .8);
        if (_answered && isSelected) {
          if (isCorrect) {
            bgColor = const Color(0xFFD1FAE5);
            textColor = const Color(0xFF065F46);
            borderColor = const Color(0xFF10B981);
          } else {
            bgColor = const Color(0xFFFEE2E2);
            textColor = const Color(0xFF991B1B);
            borderColor = const Color(0xFFEF4444);
          }
        } else if (_answered && isCorrect) {
          bgColor = const Color(0xFFFEF3C7);
          textColor = const Color(0xFF713F12);
          borderColor = const Color(0xFFFCD34D);
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: LumoLessonAnswerTap(
            correct: _answered && isSelected ? isCorrect : null,
            onTap: _answered ? null : () => _onAnswer(idx, isCorrect),
            child: AnimatedContainer(
              duration: LumoLessonStyle.reducedMotion(context, widget.appState)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
              decoration: LumoLessonStyle.answer(
                  background: bgColor, border: borderColor),
              child: Text(s.satz,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: textColor)),
            ),
          ),
        );
      }),
    );
  }
}
