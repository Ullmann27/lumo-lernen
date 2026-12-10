import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'workshop_entry_card.dart';

import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/design/lumo_glass_optics.dart';
import '../../../widgets/fox/living/lumo_living_character.dart';
import '../scenes/learning_scene_motion.dart';
import '../scenes/place_value/place_value_material.dart';

/// Eine Plus- oder Minusaufgabe bis 100, die sich mit Zehnerstangen und
/// Einerwürfeln legen lässt.
@immutable
class ArithmeticWorkshopProblem {
  const ArithmeticWorkshopProblem(this.a, this.b, {required this.plus});

  final int a;
  final int b;
  final bool plus;

  int get result => plus ? a + b : a - b;
  String get operatorSign => plus ? '+' : '−';
  String get label => '$a $operatorSign $b';

  /// Erkennt genau eine Rechnung „a + b“ oder „a − b“ im Aufgabentext.
  /// Ketten, Malaufgaben, Gleichungen mit Ergebnis und Zahlen über 100
  /// werden nicht angeboten. Stimmt die gespeicherte Lösung nicht mit der
  /// Rechnung überein, ist es keine reine Rechenaufgabe: dann ebenfalls nichts.
  static ArithmeticWorkshopProblem? parse(String prompt,
      {Object? correctAnswer}) {
    final text = prompt
        .replaceAll('−', '-')
        .replaceAll('–', '-')
        .replaceAll('plus', '+')
        .replaceAll('minus', '-');
    if (RegExp(r'[×·*:/÷]|\bmal\b|geteilt').hasMatch(text)) return null;
    if (RegExp(r'=\s*\d').hasMatch(text)) return null;
    final matches =
        RegExp(r'(?<![\d.,])(\d{1,3})\s*([+-])\s*(\d{1,3})(?![\d.,])')
            .allMatches(text)
            .toList();
    if (matches.length != 1) return null;
    final m = matches.single;
    // „3 + 4 + 5“: ein weiteres Rechenzeichen direkt an der Rechnung.
    final before = text.substring(0, m.start).trimRight();
    final after = text.substring(m.end).trimLeft();
    if (before.endsWith('+') || before.endsWith('-')) return null;
    if (after.startsWith('+') || after.startsWith('-')) return null;
    final a = int.parse(m.group(1)!);
    final b = int.parse(m.group(3)!);
    final problem = ArithmeticWorkshopProblem(a, b, plus: m.group(2) == '+');
    final r = problem.result;
    if (a > 100 || b > 100 || r < 0 || r > 100) return null;
    if (math.max(math.max(a, b), r) < 10) return null;
    if (correctAnswer != null) {
      final expected = int.tryParse('$correctAnswer'.trim());
      if (expected == null || expected != r) return null;
    }
    return problem;
  }

  @override
  bool operator ==(Object other) =>
      other is ArithmeticWorkshopProblem &&
      other.a == a &&
      other.b == b &&
      other.plus == plus;

  @override
  int get hashCode => Object.hash(a, b, plus);
}

enum ArithmeticWorkshopStep { buildFirst, change, regroup, count, done }

/// Herkunft eines Teils auf dem Tisch; bestimmt nur die Farbe.
enum WorkshopPiece { first, second, bundled, opened }

/// Spiellogik der Rechenwerkstatt, ohne Darstellung und ohne Wertung.
/// Das Kind legt, bündelt, bricht auf und zählt selbst; die Werkstatt
/// nennt das Ergebnis nie.
class ArithmeticWorkshopModel extends ChangeNotifier {
  ArithmeticWorkshopModel(this.problem);

  final ArithmeticWorkshopProblem problem;

  ArithmeticWorkshopStep _step = ArithmeticWorkshopStep.buildFirst;
  final List<WorkshopPiece> rods = [];
  final List<WorkshopPiece> cubes = [];
  int laidTens = 0, laidOnes = 0; // Plus: dazugelegt
  int removedTens = 0, removedOnes = 0; // Minus: weggenommen
  final List<int> countedRods = [];
  final List<int> countedCubes = [];
  int bundles = 0, openings = 0;

  ArithmeticWorkshopStep get step => _step;
  int get aTens => problem.a ~/ 10;
  int get aOnes => problem.a % 10;
  int get bTens => problem.b ~/ 10;
  int get bOnes => problem.b % 10;

  bool get firstReady => rods.length == aTens && cubes.length == aOnes;
  bool get firstTooMuch => rods.length * 10 + cubes.length > problem.a;

  bool get changeReady => problem.plus
      ? laidTens == bTens && laidOnes == bOnes
      : removedTens == bTens && removedOnes == bOnes;

  int get onesStillToRemove => bOnes - removedOnes;
  int get tensStillToRemove => bTens - removedTens;

  /// Minus: Es fehlen Einer zum Wegnehmen, also muss eine Stange auf.
  bool get needsOpening =>
      !problem.plus &&
      _step == ArithmeticWorkshopStep.change &&
      onesStillToRemove > cubes.length;

  bool get canBundle =>
      cubes.length >= 10 &&
      (_step == ArithmeticWorkshopStep.buildFirst ||
          _step == ArithmeticWorkshopStep.change ||
          _step == ArithmeticWorkshopStep.regroup);

  bool get canOpen =>
      needsOpening && rods.length > tensStillToRemove && rods.isNotEmpty;

  bool get countReady =>
      countedRods.length == rods.length && countedCubes.length == cubes.length;

  /// Laufende Zählzahl, die über einem gezählten Teil steht.
  int badgeForRod(int index) => (countedRods.indexOf(index) + 1) * 10;
  int badgeForCube(int index) =>
      countedRods.length * 10 + countedCubes.indexOf(index) + 1;

  // ---- Legen -------------------------------------------------------------

  bool get canAddRod => switch (_step) {
        ArithmeticWorkshopStep.buildFirst => rods.length < 10,
        ArithmeticWorkshopStep.change =>
          problem.plus && laidTens < bTens && rods.length < 10,
        _ => false,
      };

  bool get canAddCube => switch (_step) {
        ArithmeticWorkshopStep.buildFirst => cubes.length < 19,
        ArithmeticWorkshopStep.change =>
          problem.plus && laidOnes < bOnes && cubes.length < 19,
        _ => false,
      };

  bool get canTakeBackRod => switch (_step) {
        ArithmeticWorkshopStep.buildFirst => rods.isNotEmpty,
        ArithmeticWorkshopStep.change => problem.plus
            ? rods.contains(WorkshopPiece.second) && laidTens > 0
            : rods.isNotEmpty && removedTens < bTens,
        _ => false,
      };

  bool get canTakeBackCube => switch (_step) {
        ArithmeticWorkshopStep.buildFirst => cubes.isNotEmpty,
        ArithmeticWorkshopStep.change => problem.plus
            ? cubes.contains(WorkshopPiece.second) && laidOnes > 0
            : cubes.isNotEmpty && removedOnes < bOnes,
        _ => false,
      };

  void addRod() {
    if (!canAddRod) return;
    if (_step == ArithmeticWorkshopStep.buildFirst) {
      rods.add(WorkshopPiece.first);
    } else {
      rods.add(WorkshopPiece.second);
      laidTens++;
    }
    notifyListeners();
  }

  void addCube() {
    if (!canAddCube) return;
    if (_step == ArithmeticWorkshopStep.buildFirst) {
      cubes.add(WorkshopPiece.first);
    } else {
      cubes.add(WorkshopPiece.second);
      laidOnes++;
    }
    notifyListeners();
  }

  /// Bau-Schritt und Plus: zurücknehmen. Minus: wegnehmen.
  void takeRod() {
    if (!canTakeBackRod) return;
    if (_step == ArithmeticWorkshopStep.change && problem.plus) {
      rods.removeAt(rods.lastIndexOf(WorkshopPiece.second));
      laidTens--;
    } else if (_step == ArithmeticWorkshopStep.change) {
      rods.removeLast();
      removedTens++;
    } else {
      rods.removeLast();
    }
    notifyListeners();
  }

  void takeCube() {
    if (!canTakeBackCube) return;
    if (_step == ArithmeticWorkshopStep.change && problem.plus) {
      cubes.removeAt(cubes.lastIndexOf(WorkshopPiece.second));
      laidOnes--;
    } else if (_step == ArithmeticWorkshopStep.change) {
      cubes.removeLast();
      removedOnes++;
    } else {
      cubes.removeLast();
    }
    notifyListeners();
  }

  /// Zehn Einer werden zu einer Zehnerstange.
  void bundle() {
    if (!canBundle) return;
    cubes.removeRange(cubes.length - 10, cubes.length);
    rods.add(WorkshopPiece.bundled);
    bundles++;
    if (_step == ArithmeticWorkshopStep.regroup && cubes.length < 10) {
      _step = ArithmeticWorkshopStep.count;
    }
    notifyListeners();
  }

  /// Eine Zehnerstange wird zu zehn Einern (Minus mit Übergang).
  void open() {
    if (!canOpen) return;
    rods.removeLast();
    cubes.addAll(List.filled(10, WorkshopPiece.opened));
    openings++;
    notifyListeners();
  }

  bool get canAdvance => switch (_step) {
        ArithmeticWorkshopStep.buildFirst => firstReady,
        ArithmeticWorkshopStep.change => changeReady,
        _ => false,
      };

  void advance() {
    if (!canAdvance) return;
    if (_step == ArithmeticWorkshopStep.buildFirst) {
      _step = ArithmeticWorkshopStep.change;
    } else if (_step == ArithmeticWorkshopStep.change) {
      _step = problem.plus && cubes.length >= 10
          ? ArithmeticWorkshopStep.regroup
          : ArithmeticWorkshopStep.count;
      // 45 − 45: Es liegt nichts mehr da, das Zählen ist sofort fertig.
      if (_step == ArithmeticWorkshopStep.count) _finishCountIfReady();
    }
    notifyListeners();
  }

  // ---- Zählen ------------------------------------------------------------

  /// Zuerst die Zehnerstangen, dann die Einer – wie man es in der Schule
  /// zählt: 10, 20, 30 … und dann einzeln weiter.
  bool canCountRod(int i) =>
      _step == ArithmeticWorkshopStep.count &&
      i < rods.length &&
      !countedRods.contains(i);
  bool canCountCube(int i) =>
      _step == ArithmeticWorkshopStep.count &&
      countedRods.length == rods.length &&
      i < cubes.length &&
      !countedCubes.contains(i);

  /// Einer vor den Zehnern angetippt: Lumo erinnert an die Reihenfolge.
  bool tappedOnesTooEarly = false;

  void countRod(int i) {
    if (!canCountRod(i)) return;
    countedRods.add(i);
    tappedOnesTooEarly = false;
    _finishCountIfReady();
    notifyListeners();
  }

  void countCube(int i) {
    if (_step == ArithmeticWorkshopStep.count &&
        countedRods.length < rods.length) {
      tappedOnesTooEarly = true;
      notifyListeners();
      return;
    }
    if (!canCountCube(i)) return;
    countedCubes.add(i);
    _finishCountIfReady();
    notifyListeners();
  }

  void recount() {
    if (_step != ArithmeticWorkshopStep.count &&
        _step != ArithmeticWorkshopStep.done) {
      return;
    }
    countedRods.clear();
    countedCubes.clear();
    tappedOnesTooEarly = false;
    _step = ArithmeticWorkshopStep.count;
    notifyListeners();
  }

  void _finishCountIfReady() {
    if (countReady) _step = ArithmeticWorkshopStep.done;
  }

  void restart() {
    _step = ArithmeticWorkshopStep.buildFirst;
    rods.clear();
    cubes.clear();
    laidTens = laidOnes = removedTens = removedOnes = 0;
    countedRods.clear();
    countedCubes.clear();
    bundles = openings = 0;
    tappedOnesTooEarly = false;
    notifyListeners();
  }

  String _z(int n) => n == 1 ? '1 Zehnerstange' : '$n Zehnerstangen';
  String _e(int n) => n == 1 ? '1 Einerwürfel' : '$n Einerwürfel';

  static const _bundleHint =
      'Zehn Einer sind so viel wie ein Zehner. Tippe auf '
      '„10 Einer bündeln“!';
  String get _firstReadyText =>
      'Genau, das ist ${problem.a}! Tippe auf „Weiter“.';
  String get _firstTooMuchText =>
      'Das ist mehr als ${problem.a}. Nimm etwas zurück.';
  String get _buildText =>
      'Lege zuerst ${problem.a}: ${_z(aTens)} und ${_e(aOnes)}.';
  String get _plusReadyText =>
      'Prima, ${problem.b} liegen dazu. Tippe auf „Weiter“.';
  String get _plusText =>
      'Jetzt kommen ${problem.b} dazu. Lege ${_z(bTens)} und '
      '${_e(bOnes)} in Gold dazu.';
  String get _minusReadyText =>
      'Du hast ${problem.b} weggenommen. Tippe auf „Weiter“.';
  static const _openText = 'Es liegen zu wenig Einer da. Brich eine '
      'Zehnerstange in zehn Einer auf!';
  String get _minusText =>
      'Nimm ${problem.b} weg: ${_z(bTens)} und ${_e(bOnes)}.';
  static const _regroupText = 'Jetzt liegen mehr als neun Einer da. Immer '
      'zehn Einer kannst du zu einer Zehnerstange bündeln!';
  static const _tooEarlyText =
      'Zähle zuerst die Zehnerstangen: 10, 20, 30 … Dann die Einer.';
  static const _countText = 'Zähle jetzt, was auf dem Tisch liegt. Tippe '
      'zuerst die Zehnerstangen an, dann die Einer.';
  static const _doneText =
      'Super gezählt! Schreib dein Ergebnis jetzt oben in die Aufgabe.';

  /// Alle Sätze, die Lumo bei dieser Aufgabe sagen kann. Die Sprechblase
  /// hält Platz für den längsten, damit darunter nichts verrutscht.
  List<String> get allInstructions => [
        _bundleHint,
        _firstReadyText,
        _firstTooMuchText,
        _buildText,
        if (problem.plus) ...[_plusReadyText, _plusText, _regroupText],
        if (!problem.plus) ...[_minusReadyText, _openText, _minusText],
        _tooEarlyText,
        _countText,
        _doneText,
      ];

  /// Lumos Satz zum aktuellen Stand. Verrät nie das Ergebnis.
  String get instruction {
    switch (_step) {
      case ArithmeticWorkshopStep.buildFirst:
        if (cubes.length >= 10) return _bundleHint;
        if (firstReady) return _firstReadyText;
        if (firstTooMuch) return _firstTooMuchText;
        return _buildText;
      case ArithmeticWorkshopStep.change:
        if (problem.plus) return changeReady ? _plusReadyText : _plusText;
        if (changeReady) return _minusReadyText;
        if (needsOpening) return _openText;
        return _minusText;
      case ArithmeticWorkshopStep.regroup:
        return _regroupText;
      case ArithmeticWorkshopStep.count:
        return tappedOnesTooEarly ? _tooEarlyText : _countText;
      case ArithmeticWorkshopStep.done:
        return _doneText;
    }
  }

  LumoLivingState get lumoState => switch (_step) {
        ArithmeticWorkshopStep.done => LumoLivingState.celebrate,
        ArithmeticWorkshopStep.regroup => LumoLivingState.idea,
        ArithmeticWorkshopStep.count => tappedOnesTooEarly
            ? LumoLivingState.encourage
            : LumoLivingState.listen,
        _ when needsOpening => LumoLivingState.idea,
        _ when canAdvance => LumoLivingState.approve,
        ArithmeticWorkshopStep.buildFirst when firstTooMuch =>
          LumoLivingState.encourage,
        _ => LumoLivingState.explain,
      };
}

/// Lumos Rechenwerkstatt: Plus und Minus bis 100 mit Zehnerstangen und
/// Einerwürfeln selbst legen, bündeln, aufbrechen und zählen.
/// Keine Sterne, keine Bewertung, kein Ergebnis zum Abschreiben.
class LumoArithmeticWorkshop extends StatefulWidget {
  const LumoArithmeticWorkshop({
    super.key,
    required this.problem,
    this.onSpeak,
    this.onClose,
    this.reduceMotion = false,
  });

  final ArithmeticWorkshopProblem problem;

  /// Spricht Lumos Satz zum neuen Schritt (Stimme des Lernbildschirms).
  final ValueChanged<String>? onSpeak;
  final VoidCallback? onClose;
  final bool reduceMotion;

  @override
  State<LumoArithmeticWorkshop> createState() => _LumoArithmeticWorkshopState();
}

class _LumoArithmeticWorkshopState extends State<LumoArithmeticWorkshop> {
  late ArithmeticWorkshopModel _model = ArithmeticWorkshopModel(widget.problem);
  final LumoLivingController _lumo =
      LumoLivingController(state: LumoLivingState.greet);
  String? _spoken;

  /// Höchststand der sichtbaren Stangen und Würfel dieser Aufgabe. Die
  /// Felder behalten diese Höhe, damit die Knöpfe darunter beim Legen und
  /// Zurücknehmen nicht unter dem Finger wegrutschen.
  int _rodsHigh = 0;
  int _cubesHigh = 0;

  @override
  void initState() {
    super.initState();
    _model.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) => _changed());
  }

  @override
  void didUpdateWidget(covariant LumoArithmeticWorkshop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.problem != widget.problem) {
      _model.removeListener(_changed);
      _model.dispose();
      _model = ArithmeticWorkshopModel(widget.problem)..addListener(_changed);
      _spoken = null;
      _rodsHigh = 0;
      _cubesHigh = 0;
    }
  }

  @override
  void dispose() {
    _model.removeListener(_changed);
    _model.dispose();
    _lumo.dispose();
    super.dispose();
  }

  /// Lumo reagiert auf jede Handlung. Sein Satz enthält keine laufenden
  /// Zahlen und ändert sich nur bei einem neuen Schritt, einer nötigen
  /// Bündelung oder Öffnung; nur dann spricht er.
  void _changed() {
    if (!mounted) return;
    _lumo.perform(_model.lumoState);
    final text = _model.instruction;
    if (text != _spoken) {
      _spoken = text;
      widget.onSpeak?.call(text);
    }
    setState(() {});
  }

  bool get _calm =>
      widget.reduceMotion || MediaQuery.disableAnimationsOf(context);

  @override
  Widget build(BuildContext context) {
    final calm = _calm;
    Widget view = LayoutBuilder(builder: (context, c) {
      final width = c.maxWidth.isFinite ? c.maxWidth : 360.0;
      final narrow = width < 380;
      final cube = narrow ? 10.0 : (width >= 600 ? 14.0 : 12.0);
      final lumoSize = narrow ? 92.0 : (width >= 600 ? 132.0 : 108.0);
      return Container(
        key: const ValueKey('lumo-arithmetic-workshop'),
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xF20C3E78), Color(0xF2061B40)]),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xB04EDCFF), width: 1.4),
          boxShadow: const [
            BoxShadow(
                color: Color(0x3300D7FF), blurRadius: 26, offset: Offset(0, 8)),
          ],
        ),
        child: CustomPaint(
          foregroundPainter: const LumoGlassOptics(radius: 28),
          child: Padding(
            padding: EdgeInsets.all(narrow ? 12 : 16),
            child: DefaultTextStyle(
              style: const TextStyle(
                  color: LumoVisualTokens.white,
                  fontFamily: 'Nunito',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  height: 1.35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(calm),
                  const SizedBox(height: 10),
                  _lumoRow(lumoSize),
                  const SizedBox(height: 12),
                  _table(cube, calm),
                  const SizedBox(height: 12),
                  _controls(),
                ],
              ),
            ),
          ),
        ),
      );
    });
    view = TweenAnimationBuilder<double>(
      tween: Tween(begin: calm ? 1 : 0, end: 1),
      duration: calm ? Duration.zero : LearningSceneMotion.explanationStart,
      curve: LearningSceneMotion.settle,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child:
            Transform.translate(offset: Offset(0, 16 * (1 - t)), child: child),
      ),
      child: view,
    );
    if (widget.reduceMotion && !MediaQuery.disableAnimationsOf(context)) {
      view = MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: view);
    }
    return view;
  }

  Widget _header(bool calm) {
    final steps = widget.problem.plus ? 4 : 3;
    final index = switch (_model.step) {
      ArithmeticWorkshopStep.buildFirst => 0,
      ArithmeticWorkshopStep.change => 1,
      ArithmeticWorkshopStep.regroup => 2,
      ArithmeticWorkshopStep.count => steps - 1,
      ArithmeticWorkshopStep.done => steps,
    };
    final stepName = switch (_model.step) {
      ArithmeticWorkshopStep.buildFirst => 'Erste Zahl legen',
      ArithmeticWorkshopStep.change =>
        widget.problem.plus ? 'Dazulegen' : 'Wegnehmen',
      ArithmeticWorkshopStep.regroup => 'Bündeln',
      ArithmeticWorkshopStep.count => 'Zählen',
      ArithmeticWorkshopStep.done => 'Geschafft',
    };
    return Row(
      children: [
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 6,
            children: [
              const Text('Lumos Rechenwerkstatt',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
              Container(
                key: const ValueKey('arith-task-label'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B2E5C),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: LumoVisualTokens.gold),
                ),
                child: Text(widget.problem.label,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: LumoVisualTokens.gold)),
              ),
              Semantics(
                label: index < steps
                    ? 'Schritt ${index + 1} von $steps: $stepName'
                    : 'Alle Schritte geschafft',
                excludeSemantics: true,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var i = 0; i < steps; i++)
                    AnimatedContainer(
                      duration: calm
                          ? Duration.zero
                          : LearningSceneMotion.methodChange,
                      margin: const EdgeInsets.only(right: 4),
                      width: i == index ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: i < index
                            ? LumoVisualTokens.gold
                            : i == index
                                ? LumoVisualTokens.cyanBright
                                : const Color(0x5553DDFD),
                      ),
                    ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(stepName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xFF8DEBFF))),
                  ),
                ]),
              ),
            ],
          ),
        ),
        if (widget.onClose != null)
          IconButton(
            key: const ValueKey('arith-close'),
            tooltip: 'Rechenwerkstatt schließen',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: widget.onClose,
            icon: const Icon(Icons.close_rounded, color: Colors.white70),
          ),
      ],
    );
  }

  Widget _lumoRow(double size) {
    const style = TextStyle(
        color: Color(0xFF0B2347), fontSize: 16, fontWeight: FontWeight.w800);
    final bubble = Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey('arith-lumo-says'),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: const Color(0xF2FFFFFF),
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(color: Color(0x55000814), blurRadius: 10),
          ],
        ),
        child: Stack(children: [
          // Unsichtbar: Platz für den längsten Satz dieser Aufgabe.
          for (final text in _model.allInstructions)
            ExcludeSemantics(
              child: Visibility(
                visible: false,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: Text(text, style: style),
              ),
            ),
          Text(_model.instruction, style: style),
        ]),
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SizedBox.square(
          dimension: size,
          child: LumoLivingCharacter(
              controller: _lumo, size: size, reduceMotion: _calm),
        ),
        const SizedBox(width: 8),
        Expanded(child: bubble),
      ],
    );
  }

  PlaceValueTone _rodTone(WorkshopPiece p) => switch (p) {
        WorkshopPiece.second => PlaceValueTone.ones,
        WorkshopPiece.bundled => _bundledTone,
        _ => PlaceValueTone.tens,
      };

  PlaceValueTone _cubeTone(WorkshopPiece p) => switch (p) {
        WorkshopPiece.second => PlaceValueTone.ones,
        WorkshopPiece.opened => PlaceValueTone.tens,
        _ => _firstCubeTone,
      };

  static const _firstCubeTone = PlaceValueTone(
    frontLight: Color(0xFF7FE3FF),
    frontDeep: Color(0xFF2A8FCC),
    top: Color(0xFFD5F7FF),
    side: Color(0xFF186B9E),
    glow: LumoVisualTokens.cyanBright,
  );

  static const _bundledTone = PlaceValueTone(
    frontLight: Color(0xFF8BEA8F),
    frontDeep: Color(0xFF2E9F52),
    top: Color(0xFFD7FFD9),
    side: Color(0xFF1F7A3D),
    glow: Color(0xFF8BEA8F),
  );

  /// Beim Zählen behält jeder Würfel seine 48-dp-Fläche, auch nachdem er
  /// gezählt ist. Sonst schrumpft der gezählte Würfel und die übrigen
  /// rutschen unter dem Finger des Kindes weg.
  Widget _countSlot(bool counting, {required Key key, required Widget child}) =>
      counting
          ? SizedBox.square(
              key: key, dimension: 48, child: Center(child: child))
          : KeyedSubtree(key: key, child: child);

  /// Stellenwerttafel: links die Zehner, rechts die Einer.
  Widget _table(double cube, bool calm) {
    final counting = _model.step == ArithmeticWorkshopStep.count ||
        _model.step == ArithmeticWorkshopStep.done;
    final minus = !widget.problem.plus;
    Widget column(String title, String? info, Widget content,
            {Key? key, Widget? reserve}) =>
        Expanded(
          child: Container(
            key: key,
            constraints: const BoxConstraints(minHeight: 150),
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
            decoration: BoxDecoration(
              color: const Color(0x33071B3D),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0x6653DDFD)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: LumoVisualTokens.cyanBright)),
                if (info != null)
                  Text(info,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 13, color: Color(0xFFBFE9F6))),
                const SizedBox(height: 8),
                // Ruhige Darstellung ohne Größenanimation: Eine Dauer von
                // null lässt AnimatedSize während des Layouts nachlaufen.
                if (calm)
                  _reserved(reserve, content)
                else
                  AnimatedSize(
                    duration: LearningSceneMotion.interaction,
                    alignment: Alignment.topCenter,
                    child: _reserved(reserve, content),
                  ),
              ],
            ),
          ),
        );

    // Während des Legens sieht das Kind, was es gelegt hat; nach dem
    // Dazulegen/Wegnehmen zählt es selbst, darum keine Summen mehr.
    String? tensInfo;
    String? onesInfo;
    switch (_model.step) {
      case ArithmeticWorkshopStep.buildFirst:
        tensInfo = '${_model.rods.length} gelegt';
        onesInfo = '${_model.cubes.length} gelegt';
      case ArithmeticWorkshopStep.change:
        if (minus) {
          tensInfo = '${_model.removedTens} von ${_model.bTens} weg';
          onesInfo = '${_model.removedOnes} von ${_model.bOnes} weg';
        } else {
          tensInfo = '${_model.laidTens} von ${_model.bTens} dazu';
          onesInfo = '${_model.laidOnes} von ${_model.bOnes} dazu';
        }
      default:
        break;
    }

    final rods = Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        for (var i = 0; i < _model.rods.length; i++)
          PlaceValueRod(
            key: ValueKey('arith-rod-$i-${_model.rods[i].name}'),
            cube: cube,
            label: 'Zehnerstange ${i + 1}'
                '${_model.countedRods.contains(i) ? ', gezählt' : ''}',
            buttonKey: ValueKey('arith-rod-$i'),
            tone: _rodTone(_model.rods[i]),
            counted: _model.countedRods.contains(i),
            badge: _model.countedRods.contains(i)
                ? '${_model.badgeForRod(i)}'
                : null,
            onTap: counting && _model.canCountRod(i)
                ? () => _model.countRod(i)
                : null,
          ),
        if (minus)
          for (var i = 0; i < _model.removedTens; i++)
            Opacity(
              key: ValueKey('arith-removed-rod-$i'),
              opacity: .22,
              child: PlaceValueRod(
                cube: cube,
                label: 'Weggenommene Zehnerstange',
                tone: PlaceValueTone.tens,
              ),
            ),
        if (_model.rods.isEmpty && (!minus || _model.removedTens == 0))
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('–', style: TextStyle(color: Color(0x88BFE9F6))),
          ),
      ],
    );

    final cubes = Wrap(
      alignment: WrapAlignment.center,
      spacing: 2,
      runSpacing: 2,
      children: [
        for (var i = 0; i < _model.cubes.length; i++)
          _countSlot(
            counting,
            key: ValueKey('arith-cube-$i-${_model.cubes[i].name}'),
            child: PlaceValueCube(
              cube: cube,
              label: 'Einerwürfel ${i + 1}'
                  '${_model.countedCubes.contains(i) ? ', gezählt' : ''}',
              buttonKey: ValueKey('arith-cube-$i'),
              tone: _cubeTone(_model.cubes[i]),
              selected: _model.countedCubes.contains(i),
              badge: _model.countedCubes.contains(i)
                  ? '${_model.badgeForCube(i)}'
                  : null,
              onTap: counting &&
                      _model.step == ArithmeticWorkshopStep.count &&
                      !_model.countedCubes.contains(i)
                  ? () => _model.countCube(i)
                  : null,
            ),
          ),
        if (minus)
          for (var i = 0; i < _model.removedOnes; i++)
            Opacity(
              key: ValueKey('arith-removed-cube-$i'),
              opacity: .22,
              child: PlaceValueCube(
                cube: cube,
                label: 'Weggenommener Einerwürfel',
              ),
            ),
        if (_model.cubes.isEmpty && (!minus || _model.removedOnes == 0))
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('–', style: TextStyle(color: Color(0x88BFE9F6))),
          ),
      ],
    );

    // Platz für alles, was bei dieser Aufgabe vorkommen kann: beim Legen,
    // nach dem Dazulegen oder Öffnen und beim Zählen in 48-dp-Feldern.
    final p = widget.problem;
    final aTens = p.a ~/ 10, aOnes = p.a % 10;
    final bTens = p.b ~/ 10, bOnes = p.b % 10;
    final expectedRods =
        p.plus ? aTens + bTens + (aOnes + bOnes >= 10 ? 1 : 0) : aTens;
    final expectedCubes =
        p.plus ? aOnes + bOnes : aOnes + (aOnes < bOnes ? 10 : 0);
    _rodsHigh = math.max(
        _rodsHigh, _model.rods.length + (minus ? _model.removedTens : 0));
    _cubesHigh = math.max(
        _cubesHigh, _model.cubes.length + (minus ? _model.removedOnes : 0));
    final rodSlots = math.max(expectedRods, _rodsHigh);
    final cubeSlots = math.max(expectedCubes, _cubesHigh);
    final countedOnes = p.result % 10;
    final rodsReserve = Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.end,
      children: [
        for (var i = 0; i < rodSlots; i++) PlaceValueRod(cube: cube, label: ''),
      ],
    );
    final cubesReserve = Stack(children: [
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 2,
        runSpacing: 2,
        children: [
          for (var i = 0; i < cubeSlots; i++)
            PlaceValueCube(cube: cube, label: ''),
        ],
      ),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 2,
        runSpacing: 2,
        children: [
          for (var i = 0; i < countedOnes; i++)
            const SizedBox.square(dimension: 48),
          if (minus)
            for (var i = 0; i < bOnes; i++)
              PlaceValueCube(cube: cube, label: ''),
        ],
      ),
    ]);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        column('Zehner', tensInfo, rods,
            key: const ValueKey('arith-tens-column'), reserve: rodsReserve),
        const SizedBox(width: 8),
        column('Einer', onesInfo, cubes,
            key: const ValueKey('arith-ones-column'), reserve: cubesReserve),
      ],
    );
  }

  /// Unsichtbare, nicht antippbare Platzhalter halten die Feldhöhe fest.
  Widget _reserved(Widget? reserve, Widget content) {
    if (reserve == null) return content;
    return Stack(
      fit: StackFit.passthrough,
      alignment: Alignment.topCenter,
      children: [
        ExcludeSemantics(
          child: IgnorePointer(
            child: Visibility(
              visible: false,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: reserve,
            ),
          ),
        ),
        content,
      ],
    );
  }

  Widget _controls() {
    final m = _model;
    final plus = widget.problem.plus;
    Widget button(String label, IconData icon, VoidCallback? onTap,
            {required String key, bool strong = false}) =>
        strong
            ? FilledButton.icon(
                key: ValueKey(key),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 52),
                  backgroundColor: LumoVisualTokens.gold,
                  foregroundColor: const Color(0xFF2A1600),
                  textStyle: const TextStyle(
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w900,
                      fontSize: 16),
                ),
                onPressed: onTap,
                icon: Icon(icon),
                label: Text(label),
              )
            : OutlinedButton.icon(
                key: ValueKey(key),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 52),
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Color(0x9953DDFD)),
                  textStyle: const TextStyle(
                      fontFamily: 'Nunito', fontWeight: FontWeight.w800),
                ),
                onPressed: onTap,
                icon: Icon(icon),
                label: Text(label),
              );

    final children = <Widget>[];
    switch (m.step) {
      case ArithmeticWorkshopStep.buildFirst:
        children.addAll([
          button(
              'Zehnerstange', Icons.add_rounded, m.canAddRod ? m.addRod : null,
              key: 'arith-add-rod'),
          button(
              'Einerwürfel', Icons.add_rounded, m.canAddCube ? m.addCube : null,
              key: 'arith-add-cube'),
          button('Stange zurück', Icons.remove_rounded,
              m.canTakeBackRod ? m.takeRod : null,
              key: 'arith-take-rod'),
          button('Würfel zurück', Icons.remove_rounded,
              m.canTakeBackCube ? m.takeCube : null,
              key: 'arith-take-cube'),
        ]);
      case ArithmeticWorkshopStep.change:
        if (plus) {
          children.addAll([
            button('Zehnerstange dazu', Icons.add_rounded,
                m.canAddRod ? m.addRod : null,
                key: 'arith-add-rod'),
            button('Einerwürfel dazu', Icons.add_rounded,
                m.canAddCube ? m.addCube : null,
                key: 'arith-add-cube'),
            button('Stange zurück', Icons.undo_rounded,
                m.canTakeBackRod ? m.takeRod : null,
                key: 'arith-take-rod'),
            button('Würfel zurück', Icons.undo_rounded,
                m.canTakeBackCube ? m.takeCube : null,
                key: 'arith-take-cube'),
          ]);
        } else {
          children.addAll([
            button('Zehnerstange wegnehmen', Icons.remove_rounded,
                m.canTakeBackRod ? m.takeRod : null,
                key: 'arith-take-rod'),
            button('Einerwürfel wegnehmen', Icons.remove_rounded,
                m.canTakeBackCube ? m.takeCube : null,
                key: 'arith-take-cube'),
            if (m.needsOpening)
              button('Zehner aufbrechen', Icons.call_split_rounded,
                  m.canOpen ? m.open : null,
                  key: 'arith-open', strong: true),
          ]);
        }
      case ArithmeticWorkshopStep.regroup:
        break;
      case ArithmeticWorkshopStep.count:
        children.add(button('Neu zählen', Icons.replay_rounded,
            m.countedRods.isEmpty && m.countedCubes.isEmpty ? null : m.recount,
            key: 'arith-recount'));
      case ArithmeticWorkshopStep.done:
        children.addAll([
          button('Noch einmal legen', Icons.replay_rounded, m.restart,
              key: 'arith-restart'),
          if (widget.onClose != null)
            button('Fertig', Icons.check_rounded, widget.onClose,
                key: 'arith-done', strong: true),
        ]);
    }
    // Neue Knöpfe kommen ans Ende: Was das Kind gerade antippt, bleibt
    // an seinem Platz.
    if (m.canBundle) {
      children.add(button(
          '10 Einer bündeln', Icons.inventory_2_rounded, m.bundle,
          key: 'arith-bundle', strong: true));
    }
    if (m.canAdvance) {
      children.add(button('Weiter', Icons.arrow_forward_rounded, m.advance,
          key: 'arith-next', strong: true));
    }
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: children,
    );
  }
}

/// Einstiegskarte zur Rechenwerkstatt für eine bestimmte Aufgabe.
Widget arithmeticWorkshopEntry(ArithmeticWorkshopProblem problem,
    {required VoidCallback onTap,
    Key buttonKey = const ValueKey('arithmetic-workshop-open')}) {
  final verb =
      problem.plus ? 'dazulegen und bündeln' : 'wegnehmen und aufbrechen';
  return WorkshopEntryCard(
    buttonKey: buttonKey,
    title: 'Mit Stangen und Würfeln rechnen',
    subtitle: 'Lege ${problem.label} mit Lumo selbst: $verb, dann zählen.',
    semanticsLabel: 'Rechenwerkstatt öffnen. ${problem.label} mit '
        'Zehnerstangen und Würfeln selbst legen.',
    tens: problem.a ~/ 10,
    ones: problem.a % 10,
    onTap: onTap,
  );
}
