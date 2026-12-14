import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/design/lumo_motion.dart';
import '../../widgets/holo/lumo_holo.dart';
import 'holo_solids.dart';
import 'lumo_holo_area_lab_screen.dart';

/// Holo-Labor: geometrische Körper als drehbare Hologramme.
///
/// Das Kind dreht den Körper mit dem Finger, tippt jede Ecke an und zählt
/// danach Flächen und Kanten. Lumo zählt auf Wunsch sichtbar vor. Das Labor
/// ist freies Entdecken: Es vergibt keine Sterne und ändert keinen
/// Lernfortschritt.
class LumoHoloLabScreen extends StatefulWidget {
  const LumoHoloLabScreen({super.key, this.reduceMotion = false});

  final bool reduceMotion;

  @override
  State<LumoHoloLabScreen> createState() => _LumoHoloLabScreenState();
}

enum _Step { corners, faces, edges, done }

class _LumoHoloLabScreenState extends State<LumoHoloLabScreen>
    with TickerProviderStateMixin {
  final _yaw = ValueNotifier<double>(.62);
  final _pitch = ValueNotifier<double>(.42);
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 18),
  )..addListener(_turn);
  late final AnimationController _count = AnimationController(vsync: this);
  double _lastSpin = 0;
  bool _dragging = false;
  Size _stage = Size.zero;

  HoloSolid _solid = HoloSolid.cube;
  _Step _step = _Step.corners;
  final List<int> _counted = [];
  HoloCount _counting = HoloCount.none;
  String? _message;
  bool _praise = false;
  int _bursts = 0;
  final Set<int> _wrong = {};

  bool get _quiet => widget.reduceMotion || LumoMotion.reduced(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_quiet || !LumoHolo.ambient) {
      _spin.stop();
    } else if (!_spin.isAnimating) {
      _spin.repeat();
    }
  }

  void _turn() {
    final delta = (_spin.value - _lastSpin + 1) % 1;
    _lastSpin = _spin.value;
    if (!_dragging) _yaw.value += delta * math.pi * 2;
  }

  @override
  void dispose() {
    _spin.dispose();
    _count.dispose();
    _yaw.dispose();
    _pitch.dispose();
    super.dispose();
  }

  void _choose(HoloSolid solid) => setState(() {
        _solid = solid;
        _counted.clear();
        _wrong.clear();
        _counting = HoloCount.none;
        _count.value = 0;
        _praise = false;
        _message = null;
        _step = solid.round ? _Step.done : _Step.corners;
      });

  void _tap(TapUpDetails details) {
    if (_step != _Step.corners || _counting != HoloCount.none) return;
    final points =
        HoloSolidPainter.project(_solid, _yaw.value, _pitch.value, _stage);
    int? best;
    var reach = 34.0;
    for (final v in _solid.corners) {
      final d = (points[v] - details.localPosition).distance;
      if (d < reach) {
        reach = d;
        best = v;
      }
    }
    if (best == null || _counted.contains(best)) return;
    setState(() {
      _counted.add(best!);
      if (_counted.length == _solid.cornerCount) {
        _praise = true;
        _bursts++;
        _message = 'Alle ${_solid.cornerCount} Ecken gefunden!';
      } else {
        _message = null;
      }
    });
  }

  /// Lumo zählt sichtbar vor: Ecken, Flächen oder Kanten leuchten der Reihe
  /// nach auf und tragen ihre Nummer.
  void _demonstrate(HoloCount kind, {required String then}) {
    final total = switch (kind) {
      HoloCount.corners => _solid.cornerCount,
      HoloCount.faces => _solid.faceCount,
      HoloCount.edges => _solid.edgeCount,
      HoloCount.none => 0,
    };
    setState(() {
      _counting = kind;
      _message = then;
      if (kind == HoloCount.corners) _counted.clear();
    });
    if (_quiet || total == 0) {
      _count.value = 1;
      return;
    }
    _count
      ..duration = Duration(milliseconds: 520 * total + 300)
      ..forward(from: 0);
  }

  void _answer(int value) {
    final right = _step == _Step.faces ? _solid.faceCount : _solid.edgeCount;
    final kind = _step == _Step.faces ? HoloCount.faces : HoloCount.edges;
    final noun = _step == _Step.faces ? 'Flächen' : 'Kanten';
    if (value == right) {
      setState(() {
        _praise = true;
        _bursts++;
        _wrong.clear();
      });
      _demonstrate(kind, then: 'Richtig: $right $noun. Zähl mit!');
    } else {
      setState(() {
        _wrong.add(value);
        _praise = false;
        _message = _wrong.length >= 2
            ? 'Wir zählen zusammen nach.'
            : 'Noch nicht. Dreh den Körper und zähle noch einmal.';
      });
      if (_wrong.length >= 2) {
        _demonstrate(kind, then: 'Es sind $right $noun. Zähl mit!');
      }
    }
  }

  void _next() => setState(() {
        _counting = HoloCount.none;
        _count.value = 0;
        _praise = false;
        _message = null;
        _wrong.clear();
        _step = switch (_step) {
          _Step.corners => _Step.faces,
          _Step.faces => _Step.edges,
          _ => _Step.done,
        };
      });

  String get _task => switch (_step) {
        _Step.corners =>
          'Dreh ${_solid.accusative} und tippe jede Ecke einmal an.',
        _Step.faces => 'Wie viele Flächen hat ${_solid.withArticle}?',
        _Step.edges => 'Wie viele Kanten hat ${_solid.withArticle}?',
        _Step.done => _solid.round
            ? _solid.fact
            : '${_solid.name}: ${_solid.cornerCount} Ecken, '
                '${_solid.edgeCount} Kanten, ${_solid.faceCount} Flächen. '
                '${_solid.fact}',
      };

  List<int> get _choices {
    final right = _step == _Step.faces ? _solid.faceCount : _solid.edgeCount;
    final other = _step == _Step.faces ? _solid.edgeCount : _solid.faceCount;
    final values = <int>{right, other, _solid.cornerCount, right + 1}
      ..removeWhere((v) => v <= 0);
    return (values.toList()..sort()).take(4).toList();
  }

  bool get _stepSolved =>
      (_step == _Step.corners && _counted.length == _solid.cornerCount) ||
      (_counting != HoloCount.none && _step != _Step.done);

  @override
  Widget build(BuildContext context) {
    const title = TextStyle(
      fontFamily: 'Nunito',
      color: LumoVisualTokens.white,
      fontSize: 19,
      height: 1.3,
      fontWeight: FontWeight.w900,
    );
    final accent = switch (_solid.id) {
      'pyramide' || 'kegel' => LumoHolo.gold,
      'prisma' || 'zylinder' => LumoHolo.mint,
      'kugel' => LumoHolo.violet,
      _ => LumoHolo.cyan,
    };
    return Scaffold(
      backgroundColor: LumoVisualTokens.night,
      appBar: AppBar(
        backgroundColor: LumoVisualTokens.navigation,
        foregroundColor: LumoVisualTokens.white,
        title: const Text('Holo-Labor'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton.icon(
              key: const ValueKey('holo-lab-open-area'),
              style: TextButton.styleFrom(
                foregroundColor: LumoVisualTokens.white,
                minimumSize: const Size(48, 48),
              ),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      LumoHoloAreaLabScreen(reduceMotion: widget.reduceMotion),
                ),
              ),
              icon: const Icon(Icons.grid_on_rounded),
              label: const Text('Flächen'),
            ),
          ),
        ],
      ),
      body: LumoHoloBackdrop(
        accent: accent,
        reduceMotion: _quiet,
        horizon: .5,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final wide = box.maxWidth >= 720;
              final stageHeight = wide
                  ? (box.maxHeight - 32).clamp(240.0, 560.0)
                  : (box.maxHeight * .42).clamp(230.0, 420.0);
              final hologram = SizedBox(
                height: stageHeight,
                child: LayoutBuilder(builder: (context, c) {
                  // Dieselbe Größe wie der Zeichner: Im breiten Format
                  // bestimmt die Spalte die Höhe, nicht stageHeight.
                  _stage = c.biggest;
                  return Semantics(
                    label: '${_solid.name} als Hologramm. '
                        'Mit dem Finger drehen, Ecken antippen.',
                    child: GestureDetector(
                      key: const ValueKey('holo-lab-stage'),
                      behavior: HitTestBehavior.opaque,
                      // Beide Richtungen gehören dem Körper: Die Seite
                      // scrollt nicht, während das Kind ihn dreht oder kippt.
                      onHorizontalDragStart: (_) => _dragging = true,
                      onHorizontalDragUpdate: (_) {},
                      onHorizontalDragEnd: (_) => _dragging = false,
                      onHorizontalDragCancel: () => _dragging = false,
                      onVerticalDragStart: (_) => _dragging = true,
                      onVerticalDragUpdate: (_) {},
                      onVerticalDragEnd: (_) => _dragging = false,
                      onVerticalDragCancel: () => _dragging = false,
                      onTapUp: _tap,
                      child: Listener(
                        // Frei in beide Richtungen drehen, sobald gezogen wird.
                        onPointerMove: (e) {
                          if (!_dragging) return;
                          _yaw.value += e.delta.dx * .012;
                          _pitch.value = (_pitch.value + e.delta.dy * .012)
                              .clamp(-1.25, 1.25);
                        },
                        child: RepaintBoundary(
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: HoloSolidPainter(
                              solid: _solid,
                              yaw: _yaw,
                              pitch: _pitch,
                              accent: accent,
                              counted: List.of(_counted),
                              counting: _counting,
                              progress: _count,
                              repaint: Listenable.merge([_yaw, _pitch, _count]),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              );
              final turnButtons = Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    key: const ValueKey('holo-lab-turn-left'),
                    tooltip: 'Nach links drehen',
                    constraints:
                        const BoxConstraints(minWidth: 52, minHeight: 52),
                    onPressed: () => _yaw.value -= math.pi / 6,
                    icon: const Icon(Icons.rotate_left_rounded),
                  ),
                  const SizedBox(width: 14),
                  if (_step == _Step.corners)
                    Flexible(
                        child: AnimatedBuilder(
                      animation: _count,
                      builder: (context, _) {
                        // Beim Vorzählen läuft die Zahl mit den Ecken mit.
                        final total = _solid.cornerCount;
                        final n = _counting == HoloCount.corners
                            ? (_count.value * (total + .6))
                                .floor()
                                .clamp(0, total)
                            : _counted.length;
                        return FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text('Gezählt: $n',
                              key: const ValueKey('holo-lab-counted'),
                              maxLines: 1,
                              style: title),
                        );
                      },
                    )),
                  const SizedBox(width: 14),
                  IconButton.filledTonal(
                    key: const ValueKey('holo-lab-turn-right'),
                    tooltip: 'Nach rechts drehen',
                    constraints:
                        const BoxConstraints(minWidth: 52, minHeight: 52),
                    onPressed: () => _yaw.value += math.pi / 6,
                    icon: const Icon(Icons.rotate_right_rounded),
                  ),
                ],
              );
              final panel = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final solid in HoloSolid.all)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              key: ValueKey('holo-lab-solid-${solid.id}'),
                              label: Text(solid.name),
                              selected: solid.id == _solid.id,
                              onSelected: (_) => _choose(solid),
                              labelStyle: TextStyle(
                                fontFamily: 'Nunito',
                                fontWeight: FontWeight.w900,
                                color: solid.id == _solid.id
                                    ? const Color(0xFF05163A)
                                    : Colors.white,
                              ),
                              selectedColor: LumoHolo.cyan,
                              backgroundColor: const Color(0xFF0E2F63),
                              side: BorderSide(
                                  color: LumoHolo.cyan.withOpacity(.55)),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.padded,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  LumoHoloStage(
                    key: const ValueKey('holo-lab-task'),
                    accent: accent,
                    flyInId: '${_solid.id}-${_step.name}',
                    burstSerial: _bursts,
                    reduceMotion: _quiet,
                    radius: 20,
                    child: LumoHoloCaption(
                      accent: accent,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_task,
                              key: const ValueKey('holo-lab-question'),
                              style: title),
                          if (_message != null) ...[
                            const SizedBox(height: 8),
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                _message!,
                                key: const ValueKey('holo-lab-message'),
                                style: title.copyWith(
                                  fontSize: 16,
                                  color: _praise
                                      ? LumoHolo.mint
                                      : LumoVisualTokens.goldLight,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if ((_step == _Step.faces || _step == _Step.edges) &&
                      _counting == HoloCount.none)
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final (i, value) in _choices.indexed)
                          LumoHoloFlyIn(
                            flyInId: '${_solid.id}-${_step.name}',
                            index: i,
                            reduceMotion: _quiet,
                            child: SizedBox(
                              width: 76,
                              height: 60,
                              child: FilledButton(
                                key: ValueKey('holo-lab-answer-$value'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: LumoVisualTokens.learning,
                                  disabledBackgroundColor:
                                      const Color(0xFF263B5E),
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18)),
                                ),
                                onPressed: _wrong.contains(value)
                                    ? null
                                    : () => _answer(value),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('$value',
                                      style: title.copyWith(fontSize: 26)),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  if (_step == _Step.corners && !_stepSolved)
                    Align(
                      child: OutlinedButton.icon(
                        key: const ValueKey('holo-lab-count-for-me'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: LumoVisualTokens.goldLight,
                          minimumSize: const Size(48, 52),
                          side: const BorderSide(color: Color(0xB3FFDA7B)),
                        ),
                        onPressed: () => _demonstrate(HoloCount.corners,
                            then: 'Es sind ${_solid.cornerCount} Ecken. '
                                'Zähl mit!'),
                        icon: const Icon(Icons.lightbulb_rounded),
                        label: const Text('Lumo zählt vor'),
                      ),
                    ),
                  if (_stepSolved)
                    FilledButton.icon(
                      key: const ValueKey('holo-lab-next'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 58),
                        backgroundColor: LumoVisualTokens.learning,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20)),
                      ),
                      onPressed: _next,
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: Text(
                        _step == _Step.edges ? 'Zusammenfassung' : 'Weiter',
                        style: title,
                      ),
                    ),
                  if (_step == _Step.done && _solid.round)
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        for (final (label, kind) in [
                          ('Ecken zeigen', HoloCount.corners),
                          ('Kanten zeigen', HoloCount.edges),
                          ('Flächen zeigen', HoloCount.faces),
                        ])
                          OutlinedButton(
                            key: ValueKey('holo-lab-show-${kind.name}'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              minimumSize: const Size(48, 52),
                              side: BorderSide(
                                  color: accent.withOpacity(.7), width: 1.4),
                            ),
                            onPressed: () {
                              final total = switch (kind) {
                                HoloCount.corners => _solid.cornerCount,
                                HoloCount.edges => _solid.edgeCount,
                                _ => _solid.faceCount,
                              };
                              final noun = switch (kind) {
                                HoloCount.corners =>
                                  total == 1 ? 'Spitze' : 'Ecken',
                                HoloCount.edges =>
                                  total == 1 ? 'runde Kante' : 'runde Kanten',
                                _ => total == 1 ? 'Fläche' : 'Flächen',
                              };
                              _demonstrate(kind,
                                  then: total == 0
                                      ? switch (kind) {
                                          HoloCount.corners =>
                                            'Hier gibt es keine Ecken.',
                                          HoloCount.edges =>
                                            'Hier gibt es keine Kanten.',
                                          _ => 'Hier gibt es keine Flächen.',
                                        }
                                      : '$total $noun.');
                            },
                            child: Text(label),
                          ),
                      ],
                    ),
                  const SizedBox(height: 10),
                  const Text(
                    'Freies Entdecken – ohne Sterne und ohne Wertung.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      color: LumoVisualTokens.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              );
              if (wide) {
                return Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Column(children: [
                          Expanded(child: hologram),
                          turnButtons,
                        ]),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 5,
                        child: SingleChildScrollView(child: panel),
                      ),
                    ],
                  ),
                );
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                children: [
                  hologram,
                  turnButtons,
                  const SizedBox(height: 10),
                  panel,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
