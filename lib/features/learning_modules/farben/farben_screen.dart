// ════════════════════════════════════════════════════════════════════════
// FARBEN LERNEN — Klasse 1 Sachkunde (mit Live-Bildern)
// ════════════════════════════════════════════════════════════════════════
// Aufgabentypen:
//   - 'Welche Farbe hat dieses [Tier/Objekt]?' (Bild -> Farbe waehlen)
//   - 'Tippe das rote Tier!' (4 Bilder, eines mit der gefragten Farbe)
// 10 Aufgaben, gemischte Typen, Pollinations.ai liefert die Bilder.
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

class _Farbe {
  const _Farbe({required this.name, required this.color, required this.prompt});
  final String name;
  final Color color;

  /// Was im Pollinations-Prompt steht (englisch fuer bessere Ergebnisse)
  final String prompt;
}

class _Objekt {
  const _Objekt({
    required this.name,
    required this.artikel,
    required this.emoji,
    required this.prompt,
  });
  final String name;
  final String artikel; // 'der', 'die', 'das'
  final String emoji; // lokales Fallback-Symbol fuer offline / Image-Fail
  final String prompt; // englisch fuer evtl. spaetere Bildquelle
}

enum _FarbFrageTyp { farbeZuObjekt, objektZuFarbe }

class FarbenScreen extends StatefulWidget {
  const FarbenScreen({super.key, required this.appState});
  final LumoAppState appState;

  @override
  State<FarbenScreen> createState() => _FarbenScreenState();
}

class _FarbenScreenState extends State<FarbenScreen>
    with TickerProviderStateMixin {
  static const int _totalTasks = 30;
  static const List<Color> _gradient = [
    Color(0xFFEF4444),
    Color(0xFFF97316),
  ];

  static const List<_Farbe> _farben = [
    _Farbe(name: 'Rot', color: Color(0xFFEF4444), prompt: 'red'),
    _Farbe(name: 'Blau', color: Color(0xFF3B82F6), prompt: 'blue'),
    _Farbe(name: 'Gelb', color: Color(0xFFFCD34D), prompt: 'yellow'),
    _Farbe(name: 'Grün', color: Color(0xFF10B981), prompt: 'green'),
    _Farbe(name: 'Orange', color: Color(0xFFF97316), prompt: 'orange'),
    _Farbe(name: 'Rosa', color: Color(0xFFEC4899), prompt: 'pink'),
    _Farbe(name: 'Lila', color: Color(0xFF8B5CF6), prompt: 'purple'),
    _Farbe(name: 'Braun', color: Color(0xFFA16207), prompt: 'brown'),
  ];

  // Objekte die in einer bestimmten Farbe gerendert werden.
  // Jedes Objekt hat: Artikel (der/die/das) + Emoji-Symbol.
  // Heinz Screenshot 2026-05-21: 'das Vogel/Hut/Luftballon' war
  // grammatikalisch falsch und alle Bilder zeigten 🎨 (Pollinations
  // war nicht erreichbar). Lokale Emojis + korrekte Artikel.
  static const List<_Objekt> _objekte = [
    _Objekt(name: 'Apfel', artikel: 'der', emoji: '🍎', prompt: 'apple'),
    _Objekt(name: 'Ball', artikel: 'der', emoji: '⚽', prompt: 'ball'),
    _Objekt(name: 'Auto', artikel: 'das', emoji: '🚗', prompt: 'car'),
    _Objekt(name: 'Blume', artikel: 'die', emoji: '🌸', prompt: 'flower'),
    _Objekt(name: 'Vogel', artikel: 'der', emoji: '🐦', prompt: 'bird'),
    _Objekt(name: 'Fisch', artikel: 'der', emoji: '🐟', prompt: 'fish'),
    _Objekt(name: 'Hut', artikel: 'der', emoji: '🎩', prompt: 'hat'),
    _Objekt(
        name: 'Schmetterling',
        artikel: 'der',
        emoji: '🦋',
        prompt: 'butterfly'),
    _Objekt(name: 'Luftballon', artikel: 'der', emoji: '🎈', prompt: 'balloon'),
    _Objekt(name: 'Stern', artikel: 'der', emoji: '⭐', prompt: 'star'),
    _Objekt(name: 'Herz', artikel: 'das', emoji: '❤️', prompt: 'heart'),
    _Objekt(name: 'Drache', artikel: 'der', emoji: '🐉', prompt: 'dragon'),
  ];

  final _taskScopeKey = GlobalKey();
  late final LearningModuleProgress _progress;
  late final LearningModuleRounds _rounds =
      LearningModuleRounds(progress: _progress, totalTasks: _totalTasks);

  late final AnimationController _bounceCtrl;
  late final AnimationController _shakeCtrl;
  late final AnimationController _entryCtrl;
  final _rng = math.Random();
  late final List<({int kind, int object, int color})> _round;

  int _taskIdx = 0;
  int _correctCount = 0;
  bool _answered = false;
  int? _selectedIdx;

  late _FarbFrageTyp _typ;
  late _Farbe _correctFarbe;
  late _Objekt _objekt;
  // Bei objektZuFarbe: 4 Bilder, eines hat die richtige Farbe
  late List<_Farbe> _bildFarben; // Welche Farbe jedes Bild hat
  late int _correctImageIdx;
  // Bei farbeZuObjekt: 4 Antwortfarben, einmal pro Aufgabe gemischt.
  // Vorher wurden sie in build() neu gemischt, sodass nach dem Antippen
  // die Markierung auf einer anderen Farbe landete.
  List<_Farbe> _colorOptions = const [];

  @override
  void initState() {
    super.initState();
    _round = [
      for (var kind = 0; kind < _FarbFrageTyp.values.length; kind++)
        for (var object = 0; object < _objekte.length; object++)
          for (var color = 0; color < _farben.length; color++)
            (kind: kind, object: object, color: color),
    ]..shuffle(_rng);
    _progress = LearningModuleProgress(
      appState: widget.appState,
      subject: 'Sachunterricht',
      unit: 'Farben',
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
    // Exact type/object/color triples are consumed once per session.
    // Do not treat the emoji's fixed natural colour as the selected answer;
    // the task asks for the actually rendered coloured background.
    final plan = _round[_taskIdx];
    _typ = _FarbFrageTyp.values[plan.kind];
    _objekt = _objekte[plan.object];
    _correctFarbe = _farben[plan.color];
    final shuffled = List.of(_farben.where((f) => f != _correctFarbe))
      ..shuffle(_rng);
    // Drei andere Farben plus die richtige. Vorher stand die richtige Farbe
    // schon an Index 0 und wurde zusaetzlich an _correctImageIdx gesetzt -
    // in 3 von 4 Faellen gab es sie doppelt, und einer der beiden richtigen
    // Kacheln wurde als falsch gewertet.
    final others = shuffled.take(3).toList();
    _correctImageIdx = _rng.nextInt(4);
    final withCorrect = [...others]..insert(_correctImageIdx, _correctFarbe);
    if (_typ == _FarbFrageTyp.objektZuFarbe) {
      _bildFarben = withCorrect;
    } else {
      _colorOptions = withCorrect;
    }
    _answered = false;
    _selectedIdx = null;
  }

  void _speakTask() {
    if (!widget.appState.state.settings.voiceEnabled) return;
    String text;
    switch (_typ) {
      case _FarbFrageTyp.farbeZuObjekt:
        text = 'Welche Hintergrundfarbe siehst du beim Bild „${_objekt.name}“?';
        break;
      case _FarbFrageTyp.objektZuFarbe:
        text = 'Tippe das Feld mit der Farbe ${_correctFarbe.name}!';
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
          '${_round[_taskIdx].kind}:${_round[_taskIdx].object}:${_round[_taskIdx].color}',
      cosmosSubjectId: 's1_farben',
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
        LumoVoice.instance.speak('Richtig! Das ist ${_correctFarbe.name}!');
      } catch (_) {}
    } else {
      HapticFeedback.mediumImpact();
      _shakeCtrl.forward(from: 0);
      try {
        LumoVoice.instance.speak(
            'Schau nochmal - die richtige Farbe ist ${_correctFarbe.name}!');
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
        title: const Text('🎨 Farben-Quiz fertig!',
            textAlign: TextAlign.center,
            style:
                TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$_correctCount / $_totalTasks Farben erkannt!',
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
    final chooseName = _typ == _FarbFrageTyp.farbeZuObjekt;
    final choices = chooseName
        ? _colorOptions.map((color) => color.name).toList()
        : const [
            'Feld oben links',
            'Feld oben rechts',
            'Feld unten links',
            'Feld unten rechts'
          ];
    final selected = _selectedIdx;
    return ModuleTaskScope(
      key: _taskScopeKey,
      appState: widget.appState,
      progress: _progress,
      moduleId: 's1_farben',
      taskKey: _taskIdx,
      prompt: chooseName
          ? 'Welche Hintergrundfarbe siehst du beim Bild „${_objekt.name}“?'
          : 'Tippe das Feld mit der Farbe ${_correctFarbe.name}!',
      objective: 'Du verbindest eine sichtbare Farbe mit ihrem Namen.',
      answerChoices: choices,
      onConfirmChoice: (index) => _onAnswer(
          index,
          chooseName
              ? _colorOptions[index] == _correctFarbe
              : index == _correctImageIdx),
      helpSteps: [
        'Schau auf die große farbige Fläche hinter dem Bild „${_objekt.name}“. Die Farben des Bildes selbst sind hier nicht gefragt.',
        chooseName
            ? 'Vergleiche die Hintergrundfläche mit den Farbfeldern der Antwortkarten. Die dunkleren Ränder gehören zur selben Farbe.'
            : 'Gesucht ist ${_correctFarbe.name}. Betrachte die vier Hintergrundflächen nacheinander: oben links, oben rechts, unten links, unten rechts.',
        chooseName
            ? 'Die Hintergrundfarbe heißt ${_correctFarbe.name}. Suche nun den passenden Farbnamen bei den Antworten.'
            : 'Das gesuchte Feld liegt ${const [
                'oben links',
                'oben rechts',
                'unten links',
                'unten rechts'
              ][_correctImageIdx]}. Schau noch einmal auf seine Hintergrundfarbe und wähle selbst.',
      ],
      answering: !_answered,
      lastAnswer: selected == null ? null : choices[selected],
      lastCorrect: selected == null
          ? null
          : chooseName
              ? _colorOptions[selected] == _correctFarbe
              : selected == _correctImageIdx,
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
        moduleTitle: 'Farben lernen',
        icon: Icons.palette_rounded,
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
            if (_typ == _FarbFrageTyp.farbeZuObjekt) ...[
              _buildSingleImage(_correctFarbe),
              const SizedBox(height: 20),
              _buildColorOptions(),
            ] else ...[
              _buildImageGrid(),
            ],
          ]),
        )),
      ),
    );
  }

  Widget _buildTaskHeader() {
    String text;
    switch (_typ) {
      case _FarbFrageTyp.farbeZuObjekt:
        text = 'Welche Hintergrundfarbe siehst du beim Bild „${_objekt.name}“?';
        break;
      case _FarbFrageTyp.objektZuFarbe:
        text = 'Tippe das Feld mit der Farbe ${_correctFarbe.name}!';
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

  Widget _buildSingleImage(_Farbe farbe) {
    // Heinz Screenshot 2026-05-21: Pollinations-Bilder kamen NIE durch,
    // Kind sah immer nur 🎨-Palette als Fallback. Jetzt verlaesslich:
    // farbiger Hintergrund + echtes Emoji des Objekts.
    return _EmojiBubble(
      name: _objekt.name,
      emoji: _objekt.emoji,
      color: farbe.color,
      size: 220,
    );
  }

  Widget _buildImageGrid() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 14,
      crossAxisSpacing: 14,
      childAspectRatio: 1.0,
      children: List.generate(4, (i) {
        final farbe = _bildFarben[i];
        final isCorrect = i == _correctImageIdx;
        final isSelected = _selectedIdx == i;
        return _ColoredEmojiOption(
          name: _objekt.name,
          emoji: _objekt.emoji,
          color: farbe.color,
          isSelected: isSelected,
          isCorrect: isCorrect,
          answered: _answered,
          bounceCtrl: _bounceCtrl,
          onTap: () => _onAnswer(i, isCorrect),
        );
      }),
    );
  }

  Widget _buildColorOptions() {
    final options = _colorOptions;
    return LumoLessonAnswerGrid(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 2.4,
      children: options.map((f) {
        final isSelected = _selectedIdx == options.indexOf(f);
        final isCorrect = f == _correctFarbe;
        Color borderColor = LumoVisualTokens.cyan.withValues(alpha: .8);
        if (_answered && isSelected) {
          borderColor =
              isCorrect ? const Color(0xFF10B981) : const Color(0xFFEF4444);
        } else if (_answered && isCorrect) {
          borderColor = const Color(0xFFFCD34D);
        }
        return LumoLessonAnswerTap(
          correct: _answered && isSelected ? isCorrect : null,
          onTap:
              _answered ? null : () => _onAnswer(options.indexOf(f), isCorrect),
          child: AnimatedContainer(
            duration: LumoLessonStyle.reducedMotion(context, widget.appState)
                ? Duration.zero
                : const Duration(milliseconds: 200),
            decoration: LumoLessonStyle.answer(
                background: LumoVisualTokens.lessonAnswer, border: borderColor),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: f.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.black12, width: 1),
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                    child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(f.name,
                            style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: LumoVisualTokens.white)))),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Grosse Anzeige eines farbigen Objekts: gefuellter Farb-Hintergrund
/// mit dem Objekt-Emoji als grosse Mitte. Verlaesslich offline, kein
/// Internet-Bild noetig.
class _EmojiBubble extends StatelessWidget {
  const _EmojiBubble({
    required this.name,
    required this.emoji,
    required this.color,
    required this.size,
  });
  final String name;
  final String emoji;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, _shadeOf(color, .78)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 6),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(.35),
            blurRadius: 22,
            offset: const Offset(0, 8),
            spreadRadius: -2,
          ),
        ],
      ),
      child: LumoTaskObjectArt(name: name, emoji: emoji, size: size * 0.62),
    );
  }
}

/// Eine etwas hellere/dunklere Variante der gleichen Farbe -
/// fuer den Gradient innerhalb einer 'Tippe Farbe!'-Box.
Color _shadeOf(Color base, double factor) {
  final hsl = HSLColor.fromColor(base);
  final l = (hsl.lightness * factor).clamp(0.0, 1.0);
  return hsl.withLightness(l).toColor();
}

/// 'Tippe rot!'-Modus: 4 farbige Felder mit dem gleichen Objekt-Emoji,
/// jedes Feld in EINER der 4 Antwort-Farben. Kind erkennt die Farbe
/// und tippt das richtige Feld. Heinz Screenshot 2026-05-21: vorher
/// wurden alle 4 Felder gleich gerendert weil Bilder-API failte. Jetzt
/// reine lokale Render-Logik mit garantiert unterschiedlichen Farben.
class _ColoredEmojiOption extends StatelessWidget {
  const _ColoredEmojiOption({
    required this.name,
    required this.emoji,
    required this.color,
    required this.isSelected,
    required this.isCorrect,
    required this.answered,
    required this.bounceCtrl,
    required this.onTap,
  });
  final String name;
  final String emoji;
  final Color color;
  final bool isSelected;
  final bool isCorrect;
  final bool answered;
  final AnimationController bounceCtrl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Color borderColor = Colors.white;
    if (answered && isSelected) {
      borderColor =
          isCorrect ? const Color(0xFF10B981) : const Color(0xFFEF4444);
    } else if (answered && isCorrect) {
      borderColor = const Color(0xFFFCD34D);
    }
    return AnimatedBuilder(
      animation: bounceCtrl,
      builder: (_, child) {
        final scale = isSelected && isCorrect
            ? 1 + math.sin(bounceCtrl.value * math.pi) * 0.08
            : 1.0;
        return Transform.scale(scale: scale, child: child);
      },
      child: GestureDetector(
        onTap: answered ? null : onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color, _shadeOf(color, .78)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: borderColor, width: 5),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(.35),
                blurRadius: 14,
                offset: const Offset(0, 6),
                spreadRadius: -2,
              ),
            ],
          ),
          alignment: Alignment.center,
          child: LumoTaskObjectArt(name: name, emoji: emoji, size: 78),
        ),
      ),
    );
  }
}
