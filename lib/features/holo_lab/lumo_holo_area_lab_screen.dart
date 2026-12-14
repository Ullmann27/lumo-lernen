import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/design/lumo_motion.dart';
import '../../widgets/holo/lumo_holo.dart';
import 'lumo_shape_lesson.dart';
import 'lumo_shape_lesson_screen.dart';

/// Wie das Kind im Flächen-Labor baut.
enum HoloAreaBuild { rectangle, square, free }

/// Was das Hologramm gerade zeigt.
enum HoloAreaView { area, perimeter }

/// Eine Form aus Einheitsquadraten auf einem festen Raster.
///
/// Flächeninhalt ist die Zahl der Kästchen, Umfang die Zahl der Randstücke.
/// Das gilt für jedes Rechteck genauso wie für jede selbst gebaute Form.
@immutable
class HoloAreaShape {
  const HoloAreaShape(this.cells,
      {this.columns = defaultColumns, this.rows = defaultRows});

  static const defaultColumns = 7;
  static const defaultRows = 5;

  /// Rechteck ab der Ecke oben links.
  factory HoloAreaShape.rectangle(int width, int height,
      {int columns = defaultColumns, int rows = defaultRows}) {
    final w = width.clamp(1, columns), h = height.clamp(1, rows);
    return HoloAreaShape({
      for (var r = 0; r < h; r++)
        for (var c = 0; c < w; c++) r * columns + c,
    }, columns: columns, rows: rows);
  }

  final Set<int> cells;
  final int columns, rows;

  bool has(int column, int row) =>
      column >= 0 &&
      row >= 0 &&
      column < columns &&
      row < rows &&
      cells.contains(row * columns + column);

  /// Flächeninhalt in Kästchen.
  int get area => cells.length;

  /// Alle Randstücke, einmal außen herum sortiert.
  List<HoloAreaEdge> get edges {
    final out = <HoloAreaEdge>[];
    for (final cell in cells) {
      final c = cell % columns, r = cell ~/ columns;
      if (!has(c, r - 1)) out.add(HoloAreaEdge(c, r, c + 1, r));
      if (!has(c + 1, r)) out.add(HoloAreaEdge(c + 1, r, c + 1, r + 1));
      if (!has(c, r + 1)) out.add(HoloAreaEdge(c + 1, r + 1, c, r + 1));
      if (!has(c - 1, r)) out.add(HoloAreaEdge(c, r + 1, c, r));
    }
    if (out.isEmpty) return out;
    var cx = 0.0, cy = 0.0;
    for (final e in out) {
      cx += (e.x1 + e.x2) / 2;
      cy += (e.y1 + e.y2) / 2;
    }
    cx /= out.length;
    cy /= out.length;
    double angle(HoloAreaEdge e) {
      final a = math.atan2((e.y1 + e.y2) / 2 - cy, (e.x1 + e.x2) / 2 - cx);
      // Start oben links, dann im Uhrzeigersinn.
      return (a + math.pi * .75) % (math.pi * 2);
    }

    out.sort((a, b) => angle(a).compareTo(angle(b)));
    return out;
  }

  /// Umfang in Kästchenlängen.
  int get perimeter {
    var count = 0;
    for (final cell in cells) {
      final c = cell % columns, r = cell ~/ columns;
      if (!has(c, r - 1)) count++;
      if (!has(c + 1, r)) count++;
      if (!has(c, r + 1)) count++;
      if (!has(c - 1, r)) count++;
    }
    return count;
  }

  /// Breite und Höhe, wenn die Form ein volles Rechteck ist.
  (int, int)? get asRectangle {
    if (cells.isEmpty) return null;
    var minC = columns, maxC = -1, minR = rows, maxR = -1;
    for (final cell in cells) {
      final c = cell % columns, r = cell ~/ columns;
      minC = math.min(minC, c);
      maxC = math.max(maxC, c);
      minR = math.min(minR, r);
      maxR = math.max(maxR, r);
    }
    final w = maxC - minC + 1, h = maxR - minR + 1;
    return w * h == cells.length ? (w, h) : null;
  }

  /// Zählreihenfolge der Kästchen: Reihe für Reihe.
  List<int> get counted => cells.toList()..sort();
}

/// Ein Randstück von Gitterpunkt zu Gitterpunkt.
@immutable
class HoloAreaEdge {
  const HoloAreaEdge(this.x1, this.y1, this.x2, this.y2);
  final int x1, y1, x2, y2;
}

/// Flächen-Labor: Formen aus Kästchen als Hologramm.
///
/// Das Kind zieht ein Rechteck auf oder baut eine eigene Form. Das Hologramm
/// zeigt den Flächeninhalt als gezählte Kästchen und den Umfang als Weg außen
/// herum. Freies Entdecken: keine Sterne, kein Lernfortschritt.
class LumoHoloAreaLabScreen extends StatefulWidget {
  const LumoHoloAreaLabScreen({
    super.key,
    this.reduceMotion = false,
    this.initialShape,
    this.initialView = HoloAreaView.area,
    this.offerLesson = true,
  });

  final bool reduceMotion;

  /// Den Weg in Lumos Holo-Stunde anbieten. Aus, wenn das Labor aus der
  /// Stunde geöffnet wurde.
  final bool offerLesson;

  /// Form beim Öffnen; ohne Angabe ein Rechteck mit 4 mal 3 Kästchen.
  final HoloAreaShape? initialShape;

  /// Ansicht beim Öffnen: Fläche oder Umfang.
  final HoloAreaView initialView;

  @override
  State<LumoHoloAreaLabScreen> createState() => _LumoHoloAreaLabScreenState();
}

class _LumoHoloAreaLabScreenState extends State<LumoHoloAreaLabScreen>
    with TickerProviderStateMixin {
  HoloAreaBuild _build = HoloAreaBuild.rectangle;
  late HoloAreaView _view = widget.initialView;
  late HoloAreaShape _shape =
      widget.initialShape ?? HoloAreaShape.rectangle(4, 3);
  int _question = 0;

  /// Lumo zählt vor: 0 bis 1 über alle Kästchen oder Randstücke.
  late final AnimationController _count = AnimationController(vsync: this);
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5200),
  );
  bool _counting = false;

  bool get _quiet => widget.reduceMotion || LumoMotion.reduced(context);

  static const _questions = <String>[
    'Baue zwei verschiedene Formen mit 12 Kästchen. Ist ihr Rand gleich lang?',
    'Welches Rechteck mit 12 Kästchen hat den kürzesten Rand?',
    'Nimm ein Kästchen aus einer Ecke weg. Was passiert mit dem Rand?',
    'Findest du ein Rechteck, bei dem Fläche und Umfang dieselbe Zahl haben?',
    'Verdopple eine Seite. Wird die Fläche auch doppelt so groß?',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_quiet || !LumoHolo.ambient) {
      _ambient.stop();
    } else if (!_ambient.isAnimating) {
      _ambient.repeat();
    }
  }

  @override
  void dispose() {
    _count.dispose();
    _ambient.dispose();
    super.dispose();
  }

  void _stopCounting() {
    _count.stop();
    _counting = false;
  }

  void _setBuild(HoloAreaBuild build) => setState(() {
        _stopCounting();
        _build = build;
        final rect = _shape.asRectangle;
        if (build == HoloAreaBuild.square) {
          final side = rect == null
              ? 3
              : math.min(math.min(rect.$1, rect.$2), _shape.rows);
          _shape = HoloAreaShape.rectangle(side, side);
        } else if (build == HoloAreaBuild.rectangle && rect == null) {
          _shape = HoloAreaShape.rectangle(4, 3);
        }
      });

  void _tapCell(int column, int row) => setState(() {
        _stopCounting();
        switch (_build) {
          case HoloAreaBuild.rectangle:
            _shape = HoloAreaShape.rectangle(column + 1, row + 1);
          case HoloAreaBuild.square:
            final side = math.min(math.max(column, row) + 1, _shape.rows);
            _shape = HoloAreaShape.rectangle(side, side);
          case HoloAreaBuild.free:
            final cell = row * _shape.columns + column;
            final next = Set<int>.of(_shape.cells);
            if (!next.remove(cell)) next.add(cell);
            _shape = HoloAreaShape(next);
        }
      });

  void _clear() => setState(() {
        _stopCounting();
        _shape = const HoloAreaShape({});
      });

  Future<void> _countForMe() async {
    final total =
        _view == HoloAreaView.area ? _shape.area : _shape.perimeter;
    if (total == 0) return;
    if (_quiet) {
      setState(() {
        _counting = true;
        _count.value = 1;
      });
      return;
    }
    setState(() => _counting = true);
    _count.duration = Duration(milliseconds: 260 * total + 300);
    try {
      await _count.forward(from: 0).orCancel;
    } on TickerCanceled {
      // Das Kind hat inzwischen weitergebaut.
    }
  }

  String get _areaLine {
    final n = _shape.area;
    if (n == 0) return 'Tippe ein Kästchen an und baue eine Form.';
    final rect = _shape.asRectangle;
    final count = '$n Kästchen = $n cm²';
    if (rect == null || n == 1) return 'Fläche: $count';
    final (w, h) = rect;
    return 'Fläche: $h ${h == 1 ? 'Reihe' : 'Reihen'} mit je $w Kästchen.\n'
        '$h · $w = $count';
  }

  String get _perimeterLine {
    final p = _shape.perimeter;
    if (p == 0) return 'Tippe ein Kästchen an und baue eine Form.';
    final rect = _shape.asRectangle;
    if (rect == null) return 'Umfang: $p Randstücke = $p cm';
    final (w, h) = rect;
    return 'Umfang: $w + $h + $w + $h = $p cm';
  }

  @override
  Widget build(BuildContext context) {
    const title = TextStyle(
      fontFamily: 'Nunito',
      color: LumoVisualTokens.white,
      fontSize: 18,
      height: 1.3,
      fontWeight: FontWeight.w900,
    );
    final accent =
        _view == HoloAreaView.area ? LumoHolo.cyan : LumoHolo.mint;
    final task = switch (_build) {
      HoloAreaBuild.rectangle =>
        'Tippe ein Kästchen an: Dorthin wächst die Ecke des Rechtecks.',
      HoloAreaBuild.square =>
        'Tippe ein Kästchen an: Das Quadrat wird so groß.',
      HoloAreaBuild.free =>
        'Tippe Kästchen an und aus. Baue deine eigene Form.',
    };
    return Scaffold(
      backgroundColor: LumoVisualTokens.night,
      appBar: AppBar(
        backgroundColor: LumoVisualTokens.navigation,
        foregroundColor: LumoVisualTokens.white,
        title: const Text('Flächen-Labor'),
      ),
      body: LumoHoloBackdrop(
        accent: accent,
        reduceMotion: _quiet,
        horizon: .5,
        child: SafeArea(
          child: LayoutBuilder(builder: (context, box) {
            final wide = box.maxWidth >= 720;
            final stageWidth =
                wide ? (box.maxWidth - 48) * .52 : box.maxWidth - 32;
            final cell = (stageWidth / _shape.columns).clamp(48.0, 76.0);
            final stage = FittedBox(
              fit: BoxFit.scaleDown,
              child: _AreaStage(
                key: const ValueKey('area-lab-stage'),
                shape: _shape,
                view: _view,
                cell: cell,
                accent: accent,
                count: _counting ? _count : null,
                ambient: _ambient,
                onTap: _tapCell,
              ),
            );
            final panel = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LumoHoloCaption(
                  accent: accent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(task, style: title.copyWith(fontSize: 15.5)),
                      const SizedBox(height: 8),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _areaLine,
                          key: const ValueKey('area-lab-area'),
                          style: title.copyWith(
                            color: _view == HoloAreaView.area
                                ? LumoHolo.gold
                                : LumoVisualTokens.muted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _perimeterLine,
                        key: const ValueKey('area-lab-perimeter'),
                        style: title.copyWith(
                          color: _view == HoloAreaView.perimeter
                              ? LumoHolo.mint
                              : LumoVisualTokens.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _Choice<HoloAreaView>(
                  label: 'Was zeigt das Hologramm?',
                  value: _view,
                  accent: accent,
                  options: const [
                    (HoloAreaView.area, 'Fläche', Icons.grid_on_rounded),
                    (
                      HoloAreaView.perimeter,
                      'Umfang',
                      Icons.crop_square_rounded
                    ),
                  ],
                  onChanged: (v) => setState(() {
                    _stopCounting();
                    _view = v;
                  }),
                ),
                const SizedBox(height: 10),
                _Choice<HoloAreaBuild>(
                  label: 'Welche Form baust du?',
                  value: _build,
                  accent: accent,
                  options: const [
                    (
                      HoloAreaBuild.rectangle,
                      'Rechteck',
                      Icons.rectangle_outlined
                    ),
                    (HoloAreaBuild.square, 'Quadrat', Icons.square_outlined),
                    (HoloAreaBuild.free, 'Eigene Form', Icons.extension_rounded),
                  ],
                  onChanged: _setBuild,
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    OutlinedButton.icon(
                      key: const ValueKey('area-lab-count-for-me'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: LumoVisualTokens.goldLight,
                        minimumSize: const Size(48, 52),
                        side: const BorderSide(color: Color(0xB3FFDA7B)),
                      ),
                      onPressed: _shape.area == 0 ? null : _countForMe,
                      icon: const Icon(Icons.lightbulb_rounded),
                      label: const Text('Lumo zählt vor'),
                    ),
                    if (widget.offerLesson)
                      OutlinedButton.icon(
                        key: const ValueKey('area-lab-lesson'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          minimumSize: const Size(48, 52),
                          side: BorderSide(color: accent.withOpacity(.7)),
                        ),
                        onPressed: () {
                          setState(_stopCounting);
                          Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => LumoShapeLessonScreen(
                              lesson: ShapeLesson(
                                  _view == HoloAreaView.perimeter
                                      ? ShapeLessonTopic.perimeter
                                      : ShapeLessonTopic.area),
                              reduceMotion: widget.reduceMotion,
                              offerLab: false,
                              doneLabel: 'Zurück ins Labor',
                            ),
                          ));
                        },
                        icon: const Icon(Icons.school_rounded),
                        label: Text(_view == HoloAreaView.perimeter
                            ? 'Lumo erklärt den Umfang'
                            : 'Lumo erklärt die Fläche'),
                      ),
                    if (_build == HoloAreaBuild.free)
                      OutlinedButton.icon(
                        key: const ValueKey('area-lab-clear'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          minimumSize: const Size(48, 52),
                          side: BorderSide(color: accent.withOpacity(.7)),
                        ),
                        onPressed: _shape.area == 0 ? null : _clear,
                        icon: const Icon(Icons.layers_clear_rounded),
                        label: const Text('Leeren'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                LumoHoloCaption(
                  accent: LumoHolo.violet,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.science_rounded,
                          color: LumoHolo.violet, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Lumos Forscherfrage',
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                color: LumoHolo.violet,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _questions[_question],
                              key: const ValueKey('area-lab-question'),
                              style: title.copyWith(fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('area-lab-next-question'),
                        tooltip: 'Andere Forscherfrage',
                        constraints: const BoxConstraints(
                            minWidth: 48, minHeight: 48),
                        color: Colors.white,
                        onPressed: () => setState(() => _question =
                            (_question + 1) % _questions.length),
                        icon: const Icon(Icons.autorenew_rounded),
                      ),
                    ],
                  ),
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
                    Expanded(flex: 52, child: stage),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 48,
                      child: SingleChildScrollView(child: panel),
                    ),
                  ],
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              children: [stage, const SizedBox(height: 12), panel],
            );
          }),
        ),
      ),
    );
  }
}

/// Auswahl aus zwei oder drei großen Schaltern.
class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    required this.accent,
  });

  final String label;
  final T value;
  final List<(T, String, IconData)> options;
  final ValueChanged<T> onChanged;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      child: Row(
        children: [
          for (final (i, (option, text, icon)) in options.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                button: true,
                selected: option == value,
                child: Material(
                  color: option == value
                      ? accent.withOpacity(.24)
                      : const Color(0x33102A52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: option == value
                          ? accent
                          : Colors.white.withOpacity(.28),
                      width: option == value ? 2 : 1.2,
                    ),
                  ),
                  child: InkWell(
                    key: ValueKey('area-lab-$option'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => onChanged(option),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 52),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(icon,
                                size: 18,
                                color: option == value
                                    ? accent
                                    : Colors.white70),
                            const SizedBox(width: 6),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  text,
                                  style: const TextStyle(
                                    fontFamily: 'Nunito',
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Das Raster: Jedes Kästchen ist eine eigene Schaltfläche, die Projektion
/// liegt als Bild darüber.
class _AreaStage extends StatelessWidget {
  const _AreaStage({
    super.key,
    required this.shape,
    required this.view,
    required this.cell,
    required this.accent,
    required this.count,
    required this.ambient,
    required this.onTap,
  });

  final HoloAreaShape shape;
  final HoloAreaView view;
  final double cell;
  final Color accent;
  final Animation<double>? count;
  final Animation<double> ambient;
  final void Function(int column, int row) onTap;

  @override
  Widget build(BuildContext context) {
    final size = Size(cell * shape.columns, cell * shape.rows);
    return Semantics(
      container: true,
      label: 'Kästchenraster als Hologramm. '
          '${shape.area} Kästchen belegt, Rand ${shape.perimeter} lang.',
      child: SizedBox(
        width: size.width,
        height: size.height,
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _AreaPainter(
                    shape: shape,
                    view: view,
                    cell: cell,
                    accent: accent,
                    count: count,
                    ambient: ambient,
                  ),
                ),
              ),
            ),
            for (var r = 0; r < shape.rows; r++)
              for (var c = 0; c < shape.columns; c++)
                Positioned(
                  left: c * cell,
                  top: r * cell,
                  width: cell,
                  height: cell,
                  child: Semantics(
                    button: true,
                    selected: shape.has(c, r),
                    label: 'Kästchen Reihe ${r + 1}, Spalte ${c + 1}',
                    child: GestureDetector(
                      key: ValueKey('area-lab-cell-$c-$r'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(c, r),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _AreaPainter extends CustomPainter {
  _AreaPainter({
    required this.shape,
    required this.view,
    required this.cell,
    required this.accent,
    required this.count,
    required this.ambient,
  }) : super(repaint: Listenable.merge([ambient, if (count != null) count]));

  final HoloAreaShape shape;
  final HoloAreaView view;
  final double cell;
  final Color accent;
  final Animation<double>? count;
  final Animation<double> ambient;

  static const _edgeColors = [
    LumoHolo.gold,
    LumoHolo.violet,
    LumoHolo.mint,
    LumoHolo.rose,
  ];

  void _label(Canvas canvas, String text, Offset center, Color color,
      {double size = 15, bool plate = false}) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Nunito',
          color: color,
          fontSize: size,
          fontWeight: FontWeight.w900,
          shadows: const [Shadow(color: Color(0xCC03122E), blurRadius: 4)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    if (plate) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: center,
              width: painter.width + 12,
              height: painter.height + 4),
          const Radius.circular(9),
        ),
        Paint()..color = const Color(0xE6061A3D),
      );
    }
    painter.paint(
        canvas, center - Offset(painter.width / 2, painter.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final board = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(board, const Radius.circular(10)),
      Paint()..color = const Color(0xB3061A3D),
    );
    // Leeres Raster: zarte Punkte und Linien, damit jedes Kästchen sichtbar
    // antippbar ist.
    final lattice = Paint()
      ..color = accent.withOpacity(.22)
      ..strokeWidth = 1;
    for (var c = 0; c <= shape.columns; c++) {
      canvas.drawLine(
          Offset(c * cell, 0), Offset(c * cell, size.height), lattice);
    }
    for (var r = 0; r <= shape.rows; r++) {
      canvas.drawLine(
          Offset(0, r * cell), Offset(size.width, r * cell), lattice);
    }
    final dot = Paint()..color = accent.withOpacity(.55);
    for (var c = 0; c <= shape.columns; c++) {
      for (var r = 0; r <= shape.rows; r++) {
        canvas.drawCircle(Offset(c * cell, r * cell), 1.6, dot);
      }
    }

    final area = view == HoloAreaView.area;
    final order = shape.counted;
    final counted = count == null
        ? -1
        : (count!.value * (area ? order.length : shape.perimeter)).ceil();
    final wave = ambient.value;
    for (final (i, index) in order.indexed) {
      final c = index % shape.columns, r = index ~/ shape.columns;
      final rect =
          Rect.fromLTWH(c * cell, r * cell, cell, cell).deflate(2.2);
      final shimmer = LumoHolo.ambient
          ? math.max(0, math.sin((wave * 2 - (c + r) / 9) * math.pi * 2)) * .14
          : 0.0;
      final lit = area && count != null && i < counted;
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(5)),
        Paint()
          ..color = (lit ? LumoHolo.gold : accent)
              .withOpacity((area ? .34 : .16) + (lit ? .22 : 0) + shimmer),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(5)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withOpacity(area ? .55 : .25),
      );
      if (lit) {
        _label(canvas, '${i + 1}', rect.center, Colors.white,
            size: cell * .34);
      }
    }

    final edges = shape.edges;
    for (final (i, e) in edges.indexed) {
      final a = Offset(e.x1 * cell, e.y1 * cell);
      final b = Offset(e.x2 * cell, e.y2 * cell);
      // Oben, rechts, unten, links bekommen je eine Farbe.
      final side = e.y1 == e.y2 ? (e.x2 > e.x1 ? 0 : 2) : (e.y2 > e.y1 ? 1 : 3);
      final lit = !area && count != null && i < counted;
      final color = area
          ? accent
          : (count != null && !lit
              ? Colors.white.withOpacity(.45)
              : _edgeColors[side]);
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = color.withOpacity(.35)
          ..strokeWidth = area ? 6 : 9
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = color
          ..strokeWidth = area ? 2.4 : 4
          ..strokeCap = StrokeCap.round,
      );
      if (lit) {
        final mid = Offset.lerp(a, b, .5)!;
        final inward = switch (side) {
          0 => const Offset(0, 1),
          1 => const Offset(-1, 0),
          2 => const Offset(0, -1),
          _ => const Offset(1, 0),
        };
        _label(canvas, '${i + 1}', mid + inward * (cell * .24), Colors.white,
            size: cell * .26);
      }
    }

    // Im Umfang-Bild läuft ein Lichtpunkt außen herum.
    if (!area && edges.isNotEmpty && LumoHolo.ambient && count == null) {
      final at = (wave * edges.length) % edges.length;
      final e = edges[at.floor()];
      final p = Offset.lerp(Offset(e.x1 * cell, e.y1 * cell),
          Offset(e.x2 * cell, e.y2 * cell), at - at.floor())!;
      canvas.drawCircle(
          p,
          9,
          Paint()
            ..color = Colors.white.withOpacity(.35)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      canvas.drawCircle(p, 4.5, Paint()..color = Colors.white);
    }

    // Maße eines Rechtecks direkt an den Seiten. Beim Vorzählen stehen dort
    // die Zählzahlen.
    final rect = shape.asRectangle;
    if (rect != null && shape.has(0, 0) && count == null) {
      final (w, h) = rect;
      if (w * cell >= 40) {
        _label(canvas, '$w cm', Offset(w * cell / 2, 13), LumoHolo.gold,
            size: 13, plate: true);
      }
      if (h * cell >= 40) {
        canvas.save();
        canvas.translate(13, h * cell / 2);
        canvas.rotate(-math.pi / 2);
        _label(canvas, '$h cm', Offset.zero, LumoHolo.violet,
            size: 13, plate: true);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AreaPainter old) =>
      old.shape != shape ||
      old.view != view ||
      old.cell != cell ||
      old.accent != accent ||
      old.count != count;
}
