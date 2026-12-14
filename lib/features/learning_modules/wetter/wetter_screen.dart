// ════════════════════════════════════════════════════════════════════════
// WETTER — Klasse 2 Sachkunde (mit Live-Bildern)
// ════════════════════════════════════════════════════════════════════════
// Aufgabentypen:
//   - 'Welches Wetter siehst du?' (Bild -> Wetter)
//   - 'Was zieht man bei X an?' (Wetter -> Kleidung)
//   - 'Welches Wetter passt zu diesem Satz?' (Hinweis -> Wetter)
// 10 Aufgaben pro Session.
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
import '../learning_module_rounds.dart';
import '../../learning/nextgen/module_task_scope.dart';
import '../lumo_phrases.dart';

class _Wetter {
  const _Wetter({
    required this.name,
    required this.icon,
    required this.color,
    required this.imagePrompt,
    required this.kleidung,
  });
  final String name;
  final String icon;
  final Color color;
  final String imagePrompt;
  final String kleidung;
}

enum _WetterFrageTyp { bildErraten, kleidungWaehlen, hinweisErraten }

class WetterScreen extends StatefulWidget {
  const WetterScreen({super.key, required this.appState});
  final LumoAppState appState;

  @override
  State<WetterScreen> createState() => _WetterScreenState();
}

class _WetterScreenState extends State<WetterScreen>
    with TickerProviderStateMixin {
  static const int _totalTasks = 30;
  static const List<Color> _gradient = [
    Color(0xFF06B6D4),
    Color(0xFF0284C7),
  ];

  static const List<_Wetter> _wetterArten = [
    _Wetter(
      name: 'Sonne',
      icon: '☀️',
      color: Color(0xFFFCD34D),
      imagePrompt: 'wetter',
      kleidung: 'Sonnenhut und T-Shirt',
    ),
    _Wetter(
      name: 'Regen',
      icon: '🌧',
      color: Color(0xFF3B82F6),
      imagePrompt: 'regen',
      kleidung: 'Regenjacke und Gummistiefel',
    ),
    _Wetter(
      name: 'Wolken',
      icon: '☁️',
      color: Color(0xFF94A3B8),
      imagePrompt: 'wolke',
      // Zu Wolken allein gibt es keine eindeutig richtige Kleidung: keine
      // Kleidungsfrage (Fachprüfung 2026-11, S-M16).
      kleidung: '',
    ),
    _Wetter(
      name: 'Schnee',
      icon: '❄️',
      color: Color(0xFF60A5FA),
      imagePrompt: 'schnee',
      kleidung: 'Winterjacke und Mütze',
    ),
    _Wetter(
      name: 'Gewitter',
      icon: '⛈',
      color: Color(0xFF7C3AED),
      imagePrompt: 'gewitter',
      kleidung: 'In einem Gebäude Schutz suchen',
    ),
    _Wetter(
      name: 'Nebel',
      icon: '🌫',
      color: Color(0xFFA1A1AA),
      imagePrompt: 'nebel',
      kleidung: 'helle Kleidung',
    ),
  ];

  static const List<MapEntry<String, String>> _hinweise = [
    MapEntry('Es ist heiß und hell draußen', 'Sonne'),
    MapEntry('Tropfen fallen vom Himmel', 'Regen'),
    MapEntry('Eine geschlossene Wolkendecke liegt am Himmel', 'Wolken'),
    MapEntry('Schneeflocken bedecken den Boden', 'Schnee'),
    MapEntry('Es blitzt und donnert', 'Gewitter'),
    MapEntry('Dichter Bodennebel verdeckt die Sicht', 'Nebel'),
    MapEntry('Ein Schneemann steht im Garten', 'Schnee'),
    MapEntry('Die Sonne scheint stark', 'Sonne'),
    MapEntry('Man braucht einen Regenschirm', 'Regen'),
    MapEntry('Der Donner ist sehr laut', 'Gewitter'),
    MapEntry('Der Himmel ist grau, aber es bleibt trocken', 'Wolken'),
    MapEntry('Ein Regenguss macht die Straße nass', 'Regen'),
    MapEntry('Schnee fällt in großen Flocken vom Himmel', 'Schnee'),
    MapEntry('Blitze zucken am dunklen Himmel', 'Gewitter'),
    MapEntry('Sonnenstrahlen werfen deutliche Schatten', 'Sonne'),
    MapEntry('Ein Nebelschleier liegt über dem Feld', 'Nebel'),
    MapEntry('Dicke Wolken verdecken die Sonne', 'Wolken'),
    MapEntry('Die Wolkendecke zeigt keine blauen Lücken', 'Wolken'),
    MapEntry('Regentropfen prasseln an die Fensterscheibe', 'Regen'),
  ];

  final _taskScopeKey = GlobalKey();
  late final LearningModuleProgress _progress;
  late final LearningModuleRounds _rounds =
      LearningModuleRounds(progress: _progress, totalTasks: _totalTasks);

  late final AnimationController _bounceCtrl;
  late final AnimationController _shakeCtrl;
  late final AnimationController _entryCtrl;
  final _rng = math.Random();
  late final List<({int kind, int weather, int hint})> _round;

  int _taskIdx = 0;
  int _correctCount = 0;
  bool _answered = false;
  int? _selectedIdx;
  // Kleidungs-Antworten werden einmal pro Aufgabe gemischt. Vorher passierte
  // das in build(): nach dem Antippen markierte die App eine andere Zeile.
  List<String> _kleidungOptions = const [];

  late _WetterFrageTyp _typ;
  late _Wetter _correctWetter;
  late MapEntry<String, String> _aktuellerHinweis;
  late List<_Wetter> _options;

  @override
  void initState() {
    super.initState();
    _round = [
      for (var weather = 0; weather < _wetterArten.length; weather++) ...[
        (kind: _WetterFrageTyp.bildErraten.index, weather: weather, hint: -1),
        if (_wetterArten[weather].kleidung.isNotEmpty)
          (
            kind: _WetterFrageTyp.kleidungWaehlen.index,
            weather: weather,
            hint: -1
          ),
      ],
      for (var i = 0; i < _hinweise.length; i++)
        (
          kind: _WetterFrageTyp.hinweisErraten.index,
          weather: _wetterArten.indexWhere((w) => w.name == _hinweise[i].value),
          hint: i
        ),
    ]..shuffle(_rng);
    assert(_round.length == _totalTasks);
    _progress = LearningModuleProgress(
      appState: widget.appState,
      subject: 'Sachunterricht',
      unit: 'Wetter',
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
    final plan = _round[_taskIdx];
    _typ = _WetterFrageTyp.values[plan.kind];
    _correctWetter = _wetterArten[plan.weather];
    if (plan.hint >= 0) _aktuellerHinweis = _hinweise[plan.hint];
    final shuffled = List.of(_wetterArten)..shuffle(_rng);
    _options = [
      _correctWetter,
      ...shuffled.where((w) => w != _correctWetter).take(3)
    ]..shuffle(_rng);
    if (_typ == _WetterFrageTyp.kleidungWaehlen) {
      final richtigeKleidung = _correctWetter.kleidung;
      final wrong = _wetterArten
          .map((w) => w.kleidung)
          .toSet()
          .where((k) => k.isNotEmpty && k != richtigeKleidung)
          .toList()
        ..shuffle(_rng);
      _kleidungOptions = [richtigeKleidung, ...wrong.take(3)]..shuffle(_rng);
    }
    _answered = false;
    _selectedIdx = null;
  }

  void _speakTask() {
    if (!widget.appState.state.settings.voiceEnabled) return;
    String text;
    switch (_typ) {
      case _WetterFrageTyp.bildErraten:
        text = 'Welches Wetter siehst du?';
        break;
      case _WetterFrageTyp.kleidungWaehlen:
        text = 'Was ist bei ${_correctWetter.name} sinnvoll?';
        break;
      case _WetterFrageTyp.hinweisErraten:
        text = 'Welches Wetter passt: ${_aktuellerHinweis.key}?';
        break;
    }
    try {
      LumoVoice.instance.speak(text);
    } catch (_) {}
  }

  void _onAnswer(int idx, bool isCorrect) async {
    if (_answered || _progress.hasPending) return;
    HapticFeedback.lightImpact();
    setState(() {
      _selectedIdx = idx;
      _answered = true;
    });
    final saved = await _progress.saveAnswer(
      problemKey:
          '${_round[_taskIdx].kind}:${_round[_taskIdx].weather}:${_round[_taskIdx].hint}',
      cosmosSubjectId: 's1_wetter',
      cosmosIsMath: false,
      correct: isCorrect,
      stars: isCorrect ? 1 : 0,
      xp: isCorrect ? 7 : 0,
    );
    if (!saved || !mounted) return;
    if (isCorrect) {
      _bounceCtrl.forward(from: 0);
      setState(() => _correctCount++);
      try {
        LumoVoice.instance.speak('Richtig! Das ist ${_correctWetter.name}!');
      } catch (_) {}
    } else {
      HapticFeedback.mediumImpact();
      _shakeCtrl.forward(from: 0);
      try {
        LumoVoice.instance
            .speak('Schau nochmal - das ist ${_correctWetter.name}!');
      } catch (_) {}
    }
    final canAdvance =
        await _progress.feedbackDelay(const Duration(milliseconds: 1400));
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
        title: const Text('🌤 Wetter-Quiz fertig!',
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
    final clothing = _typ == _WetterFrageTyp.kleidungWaehlen;
    final choices = clothing
        ? _kleidungOptions
        : _options.map((weather) => weather.name).toList();
    final selected = _selectedIdx;
    return ModuleTaskScope(
      key: _taskScopeKey,
      appState: widget.appState,
      progress: _progress,
      moduleId: 's2_wetter',
      taskKey: _taskIdx,
      prompt: switch (_typ) {
        _WetterFrageTyp.bildErraten => 'Welches Wetter zeigt das Bild?',
        _WetterFrageTyp.kleidungWaehlen =>
          'Was ist bei ${_correctWetter.name} sinnvoll?',
        _WetterFrageTyp.hinweisErraten =>
          'Welches Wetter passt: ${_aktuellerHinweis.key}?',
      },
      objective: clothing
          ? 'Du findest einen passenden Schutz für die beschriebene Wettersituation.'
          : 'Du erkennst Wetter an sichtbaren Merkmalen oder einer Beschreibung.',
      answerChoices: choices,
      onConfirmChoice: (index) => _onAnswer(
          index,
          clothing
              ? choices[index] == _correctWetter.kleidung
              : _options[index] == _correctWetter),
      helpSteps: [
        switch (_typ) {
          _WetterFrageTyp.bildErraten =>
            'Schau nach Sonne, Wolken, Tropfen, Flocken oder Blitzen. Welche Merkmale zeigt dieses Bild?',
          _WetterFrageTyp.kleidungWaehlen =>
            'Denke an ${_correctWetter.name}. Wovor brauchst du in dieser Situation Schutz?',
          _WetterFrageTyp.hinweisErraten =>
            'Lies nur den Hinweis: „${_aktuellerHinweis.key}“. Welches Merkmal des Wetters wird beschrieben?',
        },
        clothing
            ? 'Prüfe jede Möglichkeit: Hilft sie gegen Nässe, Kälte, starke Sonne oder die Gefahr eines Gewitters?'
            : 'Vergleiche die angebotenen Wetterwörter einzeln mit dem Bild oder Hinweis. Suche ein Merkmal, das wirklich dazu passt.',
        clothing
            ? 'Für die gezeigte Situation ist hier vorgesehen: ${_correctWetter.kleidung}. Überlege, wie dieser Schutz hilft, und wähle dann selbst.'
            : 'Das beschriebene Wetter heißt ${_correctWetter.name}. Verbinde den Namen noch einmal mit seinem Merkmal.',
      ],
      answering: !_answered,
      lastAnswer: selected == null ? null : choices[selected],
      lastCorrect: selected == null
          ? null
          : clothing
              ? choices[selected] == _correctWetter.kleidung
              : _options[selected] == _correctWetter,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LearningModuleProgressScope(
      progress: _progress,
      child: LumoLearningModuleFrame(
        appState: widget.appState,
        title: 'Welt-Abenteuer',
        moduleTitle: 'Wetter lernen',
        icon: Icons.cloud_rounded,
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
            const SizedBox(height: 20),
            _buildVisualization(),
            const SizedBox(height: 12),
            _buildOptions(),
          ]),
        )),
      ),
    );
  }

  Widget _buildTaskHeader() {
    String text;
    switch (_typ) {
      case _WetterFrageTyp.bildErraten:
        text = 'Welches Wetter ist das?';
        break;
      case _WetterFrageTyp.kleidungWaehlen:
        text = 'Was ist bei ${_correctWetter.name} sinnvoll?';
        break;
      case _WetterFrageTyp.hinweisErraten:
        text = 'Welches Wetter passt?';
        break;
    }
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
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: LumoVisualTokens.white)),
      ),
    );
  }

  Widget _buildVisualization() {
    switch (_typ) {
      case _WetterFrageTyp.bildErraten:
        // Pollinations raus (kam im Cloud-Setup nie zuverlaessig durch).
        // Stattdessen: grosser Wetter-Emoji auf himmelartigem RadialGradient,
        // pro Wetter eigene Stimmung.
        return _WetterBubble(
          name: _correctWetter.name,
          icon: _correctWetter.icon,
          colors: _himmelGradient(_correctWetter.name),
          size: 220,
          bouncing: true,
          bounceCtrl: _bounceCtrl,
        );
      case _WetterFrageTyp.kleidungWaehlen:
        return _WetterBubble(
          name: _correctWetter.name,
          icon: _correctWetter.icon,
          colors: _himmelGradient(_correctWetter.name),
          size: 180,
          bouncing: false,
          bounceCtrl: _bounceCtrl,
        );
      case _WetterFrageTyp.hinweisErraten:
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: LumoVisualTokens.lessonPanel.withValues(alpha: .65),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
                color: LumoVisualTokens.cyan.withValues(alpha: .55), width: 3),
          ),
          child: Text('"${_aktuellerHinweis.key}"',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: LumoVisualTokens.white)),
        );
    }
  }

  Widget _buildOptions() {
    if (_typ == _WetterFrageTyp.kleidungWaehlen) {
      // 4 Kleidungs-Optionen
      final richtigeKleidung = _correctWetter.kleidung;
      final options = _kleidungOptions;
      return Column(
        children: List.generate(options.length, (idx) {
          final opt = options[idx];
          final isCorrect = opt == richtigeKleidung;
          final isSelected = _selectedIdx == idx;
          Color bgColor = LumoVisualTokens.lessonAnswer;
          Color borderColor = LumoVisualTokens.cyan.withValues(alpha: .8);
          Color textColor = LumoVisualTokens.white;
          if (_answered && isSelected) {
            bgColor =
                isCorrect ? const Color(0xFFD1FAE5) : const Color(0xFFFEE2E2);
            textColor =
                isCorrect ? const Color(0xFF065F46) : const Color(0xFF991B1B);
            borderColor =
                isCorrect ? const Color(0xFF10B981) : const Color(0xFFEF4444);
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
                duration:
                    LumoLessonStyle.reducedMotion(context, widget.appState)
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
                decoration: LumoLessonStyle.answer(
                    background: bgColor, border: borderColor),
                child: Text(opt,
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
    return LumoLessonAnswerGrid(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 2.0,
      children: _options.asMap().entries.map((entry) {
        final idx = entry.key;
        final w = entry.value;
        final isCorrect = w == _correctWetter;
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
        return AnimatedBuilder(
          animation: _bounceCtrl,
          builder: (_, child) {
            final scale = isSelected &&
                    isCorrect &&
                    !LumoLessonStyle.reducedMotion(context, widget.appState)
                ? 1 + math.sin(_bounceCtrl.value * math.pi) * 0.08
                : 1.0;
            return Transform.scale(scale: scale, child: child);
          },
          child: LumoLessonAnswerTap(
            correct: _answered && isSelected ? isCorrect : null,
            onTap: _answered ? null : () => _onAnswer(idx, isCorrect),
            child: AnimatedContainer(
              duration: LumoLessonStyle.reducedMotion(context, widget.appState)
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              decoration: LumoLessonStyle.answer(
                  background: bgColor, border: borderColor),
              child: Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(w.icon, style: const TextStyle(fontSize: 28)),
                    const SizedBox(width: 8),
                    Flexible(
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(w.name,
                                style: TextStyle(
                                    fontFamily: 'Nunito',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: textColor)))),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  /// Stimmungs-Gradient pro Wetterlage (oben=Himmel, unten=Boden/Tieferes).
  List<Color> _himmelGradient(String name) {
    switch (name) {
      case 'Sonne':
        return const [Color(0xFFFFF6B7), Color(0xFFFFC04D)];
      case 'Regen':
        return const [Color(0xFFCBD9E8), Color(0xFF4A7A9A)];
      case 'Wolken':
        return const [Color(0xFFE5EBF0), Color(0xFF9AA7B5)];
      case 'Schnee':
        return const [Color(0xFFEAF4FF), Color(0xFFA7C8E8)];
      case 'Gewitter':
        return const [Color(0xFF6E5B85), Color(0xFF2C2347)];
      case 'Nebel':
      default:
        return const [Color(0xFFE8EAEC), Color(0xFFB8BCBF)];
    }
  }
}

/// Visualisierung fuer Wetter: grosser Icon-Emoji auf passendem
/// RadialGradient, mit optionaler Atem-Animation.
class _WetterBubble extends StatelessWidget {
  const _WetterBubble({
    this.name,
    required this.icon,
    required this.colors,
    required this.size,
    required this.bouncing,
    required this.bounceCtrl,
  });
  final String? name;
  final String icon;
  final List<Color> colors;
  final double size;
  final bool bouncing;
  final AnimationController bounceCtrl;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          colors: [colors[0], colors[1]],
          radius: 0.9,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 6),
        boxShadow: [
          BoxShadow(
            color: colors[1].withOpacity(.45),
            blurRadius: 22,
            offset: const Offset(0, 8),
            spreadRadius: -2,
          ),
        ],
      ),
      child: LumoTaskObjectArt(name: name, emoji: icon, size: size * 0.68),
    );
    if (!bouncing) return card;
    return AnimatedBuilder(
      animation: bounceCtrl,
      builder: (_, child) {
        final s = 1.0 + math.sin(bounceCtrl.value * math.pi * 2) * 0.02;
        return Transform.scale(scale: s, child: child);
      },
      child: card,
    );
  }
}
