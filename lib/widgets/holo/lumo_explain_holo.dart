import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/explain/lumo_explain_model.dart';
import 'lumo_holo.dart';

part 'lumo_explain_holo_math.dart';
part 'lumo_explain_holo_shapes.dart';
part 'lumo_explain_holo_text.dart';

/// Holo-Bild zu Lumos Erklärung: Das Datenmodell der Aufgabe wird als
/// leuchtende Projektion gezeichnet. Das Bild zeigt nur, was in der Aufgabe
/// steht. Gesuchte Werte erscheinen als Fragezeichen.
///
/// Reine Darstellung: keine Bewertung, kein Einfluss auf Sterne oder
/// Fortschritt. Mit [quiet] oder „Animationen reduzieren“ steht das Bild
/// sofort fertig da.
class LumoExplainHolo extends StatefulWidget {
  const LumoExplainHolo({
    super.key,
    required this.model,
    this.quiet = false,
    this.accent = LumoHolo.cyan,
  });

  final ExplainModel model;
  final bool quiet;
  final Color accent;

  /// Kurze Beschreibung des Bildes für Vorlesehilfen. Sie nennt nur, was das
  /// Bild zeigt, nie die Lösung.
  static String describe(ExplainModel model) => switch (model) {
        ObjectsModel m => 'Bild mit Mengen: '
            '${m.groups.map((g) => g.label).where((l) => l.isNotEmpty).join(', ')}',
        BarModel _ => 'Streifenbild mit Teilen und Ganzem',
        NumberLineModel m => 'Zahlenstrahl von ${_num(m.from)} bis ${_num(m.to)}',
        PlaceValueModel m => 'Stellenwertbild zur Zahl ${m.number}',
        ColumnModel m => 'Rechnung untereinander: ${m.rows.join(' ${m.op} ')}',
        ClockModel _ => 'Uhr mit Stunden- und Minutenzeiger',
        MoneyModel _ => 'Bild mit Münzen und Scheinen',
        FractionModel m => 'Bruchbild mit ${m.denominator} gleichen Teilen',
        CompareModel m => _compareBlocks(m) == null
            ? 'Vergleich: ${m.left} und ${m.right}'
            : 'Vergleich: ${m.left} und ${m.right}, gelegt mit Platten, '
                'Stangen und Würfeln für Hunderter, Zehner und Einer',
        WallModel _ => 'Zahlenmauer',
        ShapesModel m => 'Formen: ${m.names.join(', ')}',
        ShapeModel m => switch (m.mode) {
            ShapeMode.area => 'Figur mit Kästchen für den Flächeninhalt',
            ShapeMode.perimeter => 'Figur mit dem Weg außen herum',
            ShapeMode.symmetry => 'Figur mit Faltlinie',
            ShapeMode.corners => 'Figur zum Nachfahren',
            ShapeMode.name => 'Figur',
          },
        WordModel m => 'Wortbild: ${m.word}',
        SentenceModel _ => 'Satz mit markierten Stellen',
        CardsModel m => 'Antwortkarten zum Leitwort ${m.lens}',
        SequenceModel _ => 'Reihenfolge mit Lücke',
      };

  @override
  State<LumoExplainHolo> createState() => _LumoExplainHoloState();
}

String _num(num v) =>
    v == v.roundToDouble() ? v.round().toString() : v.toString().replaceAll('.', ',');

class _LumoExplainHoloState extends State<LumoExplainHolo>
    with TickerProviderStateMixin {
  late final AnimationController _build = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  AnimationController? _loop;

  bool get _still =>
      widget.quiet || (MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync(restart: _build.value == 0);
  }

  @override
  void didUpdateWidget(covariant LumoExplainHolo oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync(restart: !identical(oldWidget.model, widget.model));
  }

  void _sync({required bool restart}) {
    if (_still) {
      _build.value = 1;
      _loop?.dispose();
      _loop = null;
      return;
    }
    if (restart) _build.forward(from: 0);
    if (LumoHolo.ambient && _loop == null) {
      _loop = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 5200),
      )..repeat();
    }
  }

  @override
  void dispose() {
    _build.dispose();
    _loop?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final accent = widget.accent;
    final Widget picture = switch (model) {
      WordModel m => _WordPicture(m, accent),
      SentenceModel m => _SentencePicture(m, accent),
      CardsModel m => _CardsPicture(m, accent),
      SequenceModel m => _SequencePicture(m, accent),
      _ => LayoutBuilder(
          builder: (context, bounds) {
            final width = bounds.maxWidth.isFinite ? bounds.maxWidth : 320.0;
            final height = _pictureHeight(model, width);
            return AnimatedBuilder(
              animation: Listenable.merge([_build, if (_loop != null) _loop!]),
              builder: (context, _) => CustomPaint(
                size: Size(width, height),
                painter: _ExplainPainter(
                  model: model,
                  accent: accent,
                  t: Curves.easeOutCubic.transform(_build.value),
                  loop: _loop?.value,
                ),
              ),
            );
          },
        ),
    };
    return Semantics(
      key: const ValueKey('lumo-explain-holo'),
      image: true,
      label: LumoExplainHolo.describe(model),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xF2061A3D), Color(0xF20A2C5E)],
            ),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accent.withOpacity(.55), width: 1.2),
          ),
          child: CustomPaint(
            painter: _HoloFloorPainter(accent),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.blur_on_rounded, size: 15, color: accent),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'Lumos Holo-Bild',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: accent,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: .5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ExcludeSemantics(child: picture),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bodenraster und Abtastlinien der Projektion.
class _HoloFloorPainter extends CustomPainter {
  const _HoloFloorPainter(this.accent);
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = accent.withOpacity(.07)
      ..strokeWidth = 1;
    for (var y = 6.0; y < size.height; y += 6) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
    final glow = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width / 2, size.height + 10),
        size.width * .7,
        [accent.withOpacity(.20), accent.withOpacity(0)],
      );
    canvas.drawRect(Offset.zero & size, glow);
  }

  @override
  bool shouldRepaint(covariant _HoloFloorPainter oldDelegate) =>
      oldDelegate.accent != accent;
}

double _pictureHeight(ExplainModel model, double width) => switch (model) {
      ObjectsModel m => _ObjectsLayout(m, width).height,
      BarModel m => (m.whole == null ? 48.0 : 80.0) +
          (m.parts.any((p) =>
                  p.label.isNotEmpty &&
                  p.label != '?' &&
                  !p.label.contains(RegExp(r'\d')))
              ? 22
              : 0),
      NumberLineModel m => m.jumps.isEmpty ? 100 : 132,
      PlaceValueModel _ => 146,
      ColumnModel m =>
        m.op == '+' || m.op == '−' || m.op == '-' ? 44.0 + m.rows.length * 34 : 96,
      ClockModel _ => 168,
      MoneyModel _ => 104,
      FractionModel _ => 136,
      CompareModel m => _compareBlocks(m) == null ? 96 : 178,
      WallModel m => 22.0 + m.bottom.length * 40,
      ShapesModel m => m.names.length > 4 ? 190 : 104,
      ShapeModel _ => 188,
      _ => 0,
    };

/// Zeichenwerkzeug der Projektion: leuchtende Linien, Schrift, Fragezeichen.
class _Ink {
  _Ink(this.canvas, this.size, this.accent, this.t, this.loop);
  final Canvas canvas;
  final Size size;
  final Color accent;

  /// Aufbau von 0 bis 1.
  final double t;

  /// Dauerlauf von 0 bis 1 oder null ohne Bewegung.
  final double? loop;

  static const gold = LumoHolo.gold;
  static const white = Color(0xFFF3FAFF);

  /// Weiches Auf und Ab zwischen 0 und 1.
  double get pulse =>
      loop == null ? .6 : .5 + .5 * math.sin(loop! * math.pi * 4);

  /// Aufbau des Teils [i] von [n], zeitlich gestaffelt.
  double part(int i, int n) {
    if (n <= 1) return t;
    final span = 1 / (1 + (n - 1) * .35);
    return ((t - i * .35 * span) / span).clamp(0.0, 1.0);
  }

  void stroke(Path path, Color color, {double width = 2, bool glow = true}) {
    if (glow) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width + 4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = color.withOpacity(.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  void line(Offset a, Offset b, Color color,
          {double width = 2, bool glow = true}) =>
      stroke(Path()..moveTo(a.dx, a.dy)..lineTo(b.dx, b.dy), color,
          width: width, glow: glow);

  void dashed(Path path, Color color,
      {double width = 1.6, double dash = 6, double gap = 5}) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += dash + gap) {
        canvas.drawPath(
            metric.extractPath(d, math.min(d + dash, metric.length)), paint);
      }
    }
  }

  void fill(Path path, Color color) =>
      canvas.drawPath(path, Paint()..color = color);

  void orb(Offset c, double r, Color color) {
    canvas.drawCircle(
      c,
      r * 1.5,
      Paint()
        ..color = color.withOpacity(.25)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .7),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.radial(
          c.translate(-r * .3, -r * .35),
          r * 1.3,
          [Colors.white, color, color.withOpacity(.7)],
          const [0, .45, 1],
        ),
    );
  }

  Size text(
    String value,
    Offset center, {
    double size = 13,
    Color color = white,
    FontWeight weight = FontWeight.w700,
    double? maxWidth,
    bool paint = true,
    TextAlign align = TextAlign.center,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'Nunito',
          color: color,
          fontSize: size,
          fontWeight: weight,
          height: 1.1,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth ?? double.infinity);
    if (paint) {
      painter.paint(
          canvas, center - Offset(painter.width / 2, painter.height / 2));
    }
    return painter.size;
  }

  /// Gesuchte Stelle: goldener, gestrichelter Kasten mit Fragezeichen.
  void unknown(Rect rect, {String mark = '?'}) {
    final shape = RRect.fromRectAndRadius(rect, const Radius.circular(7));
    canvas.drawRRect(
        shape, Paint()..color = gold.withOpacity(.10 + .10 * pulse));
    dashed(Path()..addRRect(shape), gold, width: 1.8);
    if (mark.isNotEmpty) {
      text(mark, rect.center,
          size: math.min(rect.height * .6, 20), color: gold,
          weight: FontWeight.w900);
    }
  }

  void tile(Rect rect, Color color, {double opacity = .16, double radius = 7}) {
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(radius));
    canvas.drawRRect(shape, Paint()..color = color.withOpacity(opacity));
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = color.withOpacity(.85),
    );
  }
}

class _ExplainPainter extends CustomPainter {
  const _ExplainPainter({
    required this.model,
    required this.accent,
    required this.t,
    required this.loop,
  });

  final ExplainModel model;
  final Color accent;
  final double t;
  final double? loop;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = _Ink(canvas, size, accent, t, loop);
    switch (model) {
      case ObjectsModel m:
        _paintObjects(ink, m);
      case BarModel m:
        _paintBar(ink, m);
      case NumberLineModel m:
        _paintNumberLine(ink, m);
      case PlaceValueModel m:
        _paintPlaceValue(ink, m);
      case ColumnModel m:
        _paintColumn(ink, m);
      case ClockModel m:
        _paintClock(ink, m);
      case MoneyModel m:
        _paintMoney(ink, m);
      case FractionModel m:
        _paintFraction(ink, m);
      case CompareModel m:
        _paintCompare(ink, m);
      case WallModel m:
        _paintWall(ink, m);
      case ShapesModel m:
        _paintShapes(ink, m);
      case ShapeModel m:
        _paintShape(ink, m);
      case WordModel _:
      case SentenceModel _:
      case CardsModel _:
      case SequenceModel _:
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _ExplainPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.loop != loop ||
      !identical(oldDelegate.model, model) ||
      oldDelegate.accent != accent;
}

const _groupColors = [
  LumoHolo.cyan,
  LumoHolo.gold,
  LumoHolo.mint,
  LumoHolo.rose,
  LumoHolo.violet,
];
