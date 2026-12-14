// ════════════════════════════════════════════════════════════════════════
// DER / DIE / DAS — Klasse 2 Deutsch (interaktiv)
// ════════════════════════════════════════════════════════════════════════
// Wort wird gezeigt - Kind tippt richtigen Artikel (der/die/das).
// 12 Aufgaben pro Session aus einem festen Wortschatz.
// Mit Emoji-Visualisierung fuer jedes Nomen.
// ════════════════════════════════════════════════════════════════════════

import '../../../widgets/design/lumo_learning_module_frame.dart';
import '../../../widgets/design/lumo_task_object_art.dart';
import '../../../theme/lumo_visual_tokens.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_state.dart';
import '../../../core/lumo_voice.dart';
import '../learning_module_progress.dart';
import '../../learning/nextgen/module_task_scope.dart';
import '../lumo_phrases.dart';

class ArtikelLernenScreen extends StatefulWidget {
  const ArtikelLernenScreen({super.key, required this.appState});
  final LumoAppState appState;

  @override
  State<ArtikelLernenScreen> createState() => _ArtikelLernenScreenState();
}

class _ArtikelLernenScreenState extends State<ArtikelLernenScreen>
    with TickerProviderStateMixin {
  static const int _totalTasks = 12;
  static const List<Color> _gradient = [
    Color(0xFFA855F7),
    Color(0xFF7C3AED),
  ];

  // Wortschatz: (Artikel, Wort, Emoji)
  static const List<List<String>> _vocabulary = [
    // DER (maskulin)
    ['der', 'Hund', '🐕'], ['der', 'Apfel', '🍎'], ['der', 'Ball', '⚽'],
    ['der', 'Baum', '🌳'], ['der', 'Sessel', '🪑'], ['der', 'Vogel', '🐦'],
    ['der', 'Schuh', '👟'], ['der', 'Bus', '🚌'], ['der', 'Mond', '🌙'],
    // DIE (feminin)
    ['die', 'Katze', '🐈'], ['die', 'Blume', '🌸'], ['die', 'Sonne', '☀️'],
    ['die', 'Banane', '🍌'], ['die', 'Maus', '🐁'], ['die', 'Tasche', '👜'],
    ['die', 'Uhr', '🕐'], ['die', 'Lampe', '💡'], ['die', 'Tür', '🚪'],
    // DAS (neutral)
    ['das', 'Auto', '🚗'], ['das', 'Haus', '🏠'], ['das', 'Kind', '🧒'],
    ['das', 'Buch', '📖'], ['das', 'Brot', '🍞'], ['das', 'Pferd', '🐴'],
    ['das', 'Wasser', '💧'], ['das', 'Bett', '🛏️'], ['das', 'Fahrrad', '🚲'],
  ];

  final _taskScopeKey = GlobalKey();
  late final LearningModuleProgress _progress;

  late final AnimationController _bounceCtrl;
  late final AnimationController _shakeCtrl;
  late final AnimationController _entryCtrl;
  final _rng = math.Random();

  int _taskIdx = 0;
  int _correctCount = 0;
  bool _answered = false;
  String? _selectedAnswer;

  late List<String> _current; // [artikel, wort, emoji]
  late List<List<String>> _shuffledVocab;

  String get _correctArticle => _current[0];
  String get _word => _current[1];
  String get _emoji => _current[2];

  @override
  void initState() {
    super.initState();
    _progress = LearningModuleProgress(
      appState: widget.appState,
      subject: 'Deutsch',
      unit: 'Der/Die/Das',
    );
    _bounceCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _shakeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _shuffledVocab = List.of(_vocabulary)..shuffle(_rng);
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
    _current = _shuffledVocab[_taskIdx % _shuffledVocab.length];
    _answered = false;
    _selectedAnswer = null;
  }

  void _speakTask() {
    if (!widget.appState.state.settings.voiceEnabled) return;
    try {
      LumoVoice.instance.speak('Welcher Artikel passt zu $_word?');
    } catch (_) {}
  }

  void _onAnswer(String answer) async {
    if (_answered || _progress.hasPending) return;
    HapticFeedback.lightImpact();
    setState(() {
      _selectedAnswer = answer;
      _answered = true;
    });
    final isCorrect = answer == _correctArticle;
    final saved = await _progress.saveAnswer(
      problemKey: 'Artikel: $_word',
      correct: isCorrect,
      stars: isCorrect ? 1 : 0,
      xp: isCorrect ? 6 : 0,
    );
    if (!saved || !mounted) return;
    if (isCorrect) {
      _bounceCtrl.forward(from: 0);
      setState(() => _correctCount++);
      try {
        LumoVoice.instance
            .speak('${LumoPhrases.correct()} $_correctArticle $_word.');
      } catch (_) {}
      final canAdvance =
          await _progress.feedbackDelay(const Duration(milliseconds: 1300));
      if (!canAdvance || !mounted) return;
      _nextTask();
    } else {
      HapticFeedback.mediumImpact();
      _shakeCtrl.forward(from: 0);
      try {
        LumoVoice.instance.speak('Schau: $_correctArticle $_word.');
      } catch (_) {}
      final canAdvance =
          await _progress.feedbackDelay(const Duration(milliseconds: 2400));
      if (!canAdvance || !mounted) return;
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
    final saved = await _progress.saveBonus(
      stars: stars,
      xp: _correctCount * 8,
    );
    if (!saved || !mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFFFFFBEB),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('🎉 Geschafft!',
            textAlign: TextAlign.center,
            style:
                TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$_correctCount / $_totalTasks Artikel richtig!',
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
        moduleId: 'd2_artikel',
        taskKey: _taskIdx,
        prompt: 'Welcher Artikel passt zu „$_word“?',
        objective: 'Du verbindest ein Nomen mit seinem Artikel.',
        answerChoices: const ['der', 'die', 'das'],
        onConfirmChoice: (index) => _onAnswer(['der', 'die', 'das'][index]),
        helpSteps: [
          'Sprich das Wort „$_word“ einmal mit jedem Artikel: der, die, das.',
          'Setze „$_word“ in einen kleinen Satz: Hier ist … $_word. Probiere die drei Artikel einzeln.',
          'Den Artikel lernen wir zusammen mit dem Nomen: $_correctArticle $_word. Sprich beides und wähle dann selbst.',
        ],
        answering: !_answered,
        lastAnswer: _selectedAnswer,
        lastCorrect: _answered ? _selectedAnswer == _correctArticle : null,
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    return LearningModuleProgressScope(
      progress: _progress,
      child: LumoLearningModuleFrame(
        appState: widget.appState,
        title: 'Wörter-Abenteuer',
        moduleTitle: 'Der / Die / Das',
        icon: Icons.menu_book_rounded,
        taskIndex: _taskIdx,
        totalTasks: _totalTasks,
        correctAnswers: _correctCount,
        progressLabel: 'Wort',
        hasMistake: _answered && _selectedAnswer != _correctArticle,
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
            enterModuleQuestion(widget.appState, _taskIdx, _buildWordCard()),
            const SizedBox(height: 12),
            const Text('Welcher Artikel?',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: LumoVisualTokens.white)),
            const SizedBox(height: 16),
            _buildAnswerColumn(),
          ]),
        )),
      ),
    );
  }

  Widget _buildWordCard() {
    return AnimatedBuilder(
      animation: _shakeCtrl,
      builder: (_, child) {
        final shake = LumoLessonStyle.reducedMotion(context, widget.appState)
            ? 0.0
            : math.sin(_shakeCtrl.value * math.pi * 6) * 5;
        return Transform.translate(offset: Offset(shake, 0), child: child);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        decoration: BoxDecoration(
          color: LumoVisualTokens.lessonPanel.withValues(alpha: .65),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
              color: LumoVisualTokens.cyan.withValues(alpha: .55), width: 2),
          boxShadow: [
            BoxShadow(
                color: _gradient[0].withOpacity(0.18),
                blurRadius: 16,
                offset: const Offset(0, 6))
          ],
        ),
        child: Column(children: [
          LumoTaskObjectArt(name: _word, emoji: _emoji, size: 96),
          const SizedBox(height: 8),
          Text(_word,
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: LumoVisualTokens.white)),
        ]),
      ),
    );
  }

  Widget _buildAnswerColumn() {
    return Column(children: [
      for (final article in ['der', 'die', 'das']) ...[
        _buildAnswerButton(article),
        const SizedBox(height: 10),
      ],
    ]);
  }

  Widget _buildAnswerButton(String article) {
    final isSelected = _selectedAnswer == article;
    final isCorrect = article == _correctArticle;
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
            ? 1 + math.sin(_bounceCtrl.value * math.pi) * 0.08
            : 1.0;
        return Transform.scale(scale: s, child: child);
      },
      child: LumoLessonAnswerTap(
        correct: _answered && isSelected ? isCorrect : null,
        onTap: _answered ? null : () => _onAnswer(article),
        child: AnimatedContainer(
          duration: LumoLessonStyle.reducedMotion(context, widget.appState)
              ? Duration.zero
              : const Duration(milliseconds: 200),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration:
              LumoLessonStyle.answer(background: bgColor, border: borderColor),
          child: Center(
            child: Text(article,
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
