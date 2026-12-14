import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../domain/tutoring/lumo_call/board/lumo_board_schema.dart';

/// Tafel-Ausbau (14.12.2026): Bruchstücke, Zahlenstrahl, Geld und
/// Balken/Anteile für die Anruf-Tafel (`lumo.board.v1`).
///
/// Alles wird in Flutter gezeichnet: flache Formen mit Dicke, Schatten und
/// leichter Schrägsicht („2D mit 3D-Wirkung“), keine Bilddateien, kein Netz.
/// Die Inhalte sind geprüfte Daten; nichts wird interpretiert. Jedes Teil
/// bleibt über [LumoBoardTeilZugriff.target] zeig- und markierbar.
class LumoBoardTeilZugriff {
  const LumoBoardTeilZugriff({
    required this.id,
    required this.duration,
    required this.partMark,
    required this.pointed,
    required this.target,
  });

  final String id;
  final Duration duration;
  final Color? Function(int part) partMark;
  final bool Function(int part) pointed;
  final Widget Function(int part, Widget child) target;

  bool get quiet => duration == Duration.zero;
}

const _zeigeGelb = Color(0xFFFFEB3B);
const _kreideBlass = Color(0xFFE3F1FC);

double _mix(double a, double b, double t) => a + (b - a) * t;

/// Körper mit Dicke: Seitenfläche nach unten, heller Deckel, Kontur.
void _koerper(Canvas canvas, Path top, Color face, double depth,
    {double alpha = 1,
    Color outline = Colors.white70,
    double outlineWidth = 1.2}) {
  final ghost = alpha < .995;
  if (ghost) {
    canvas.saveLayer(
        top.getBounds().inflate(depth + 6),
        Paint()
          ..color = Colors.white.withValues(alpha: alpha.clamp(0.0, 1.0)));
  }
  final side = Paint()..color = Color.lerp(face, Colors.black, .4)!;
  for (var d = depth; d >= 1; d -= 1) {
    canvas.drawPath(top.shift(Offset(0, d)), side);
  }
  final b = top.getBounds();
  canvas.drawPath(
      top,
      Paint()
        ..shader = ui.Gradient.linear(b.topLeft, b.bottomRight,
            [Color.lerp(face, Colors.white, .3)!, face]));
  canvas.drawPath(
      top,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = outlineWidth
        ..strokeJoin = StrokeJoin.round
        ..color = outline);
  if (ghost) canvas.restore();
}

void _strichlinie(Canvas canvas, Offset a, Offset b, Paint paint) {
  final len = (b - a).distance;
  if (len <= 0) return;
  final dir = (b - a) / len;
  for (var d = 0.0; d < len; d += 7) {
    canvas.drawLine(a + dir * d, a + dir * math.min(d + 4, len), paint);
  }
}

// =========================================================== Bruchstücke

class _Stueck {
  const _Stueck(this.face, this.lift, this.outline, this.outlineWidth);
  final Color face;
  final double lift;
  final Color outline;
  final double outlineWidth;
}

/// Lage der Tortenstücke: Ellipse mit leichter Schrägsicht, Start oben,
/// im Uhrzeigersinn.
class _TorteGeo {
  const _TorteGeo(this.center, this.rx, this.ry);
  final Offset center;
  final double rx, ry;

  static const start0 = -math.pi / 2;

  /// Wie weit ein herausgenommenes Stück aus dem Ganzen rückt.
  static const weg = .62;

  Offset versatz(double mid, double gap, double lift) {
    final out = gap + lift * rx * weg;
    return Offset(
        math.cos(mid) * out, math.sin(mid) * out * (ry / rx) - lift * 12);
  }

  Offset boden(double mid, double gap, double lift) {
    final out = gap + lift * rx * weg;
    return Offset(math.cos(mid) * out, math.sin(mid) * out * (ry / rx));
  }

  Offset punkt(double a, double f) =>
      center + Offset(math.cos(a) * rx * f, math.sin(a) * ry * f);

  Path pfad(double start, double sweep) {
    final rect = Rect.fromCenter(center: center, width: rx * 2, height: ry * 2);
    if (sweep >= math.pi * 2 - 1e-6) return Path()..addOval(rect);
    return Path()
      ..moveTo(center.dx, center.dy)
      ..arcTo(rect, start, sweep, false)
      ..close();
  }

  /// Index des getroffenen Stücks (gleich große Stücke) oder null.
  int? treffer(Offset p, int count) {
    final v = Offset((p.dx - center.dx) / rx, (p.dy - center.dy) / ry);
    if (v.distance > 1.12) return null;
    var a = math.atan2(v.dy, v.dx) - start0;
    a %= math.pi * 2;
    return math.min(count - 1, (a / (math.pi * 2 / count)).floor());
  }
}

class _TortePainter extends CustomPainter {
  _TortePainter(this.geo, this.sweeps, this.pieces,
      {required this.depth, required this.gap, this.cuts = 1});

  final _TorteGeo geo;
  final List<double> sweeps;
  final List<_Stueck> pieces;
  final double depth, gap;
  final int cuts;

  @override
  void paint(Canvas canvas, Size size) {
    final starts = <double>[];
    var at = _TorteGeo.start0;
    for (final s in sweeps) {
      starts.add(at);
      at += s;
    }
    final single = pieces.length == 1;
    double g(int i) => single ? 0 : gap;
    double mid(int i) => starts[i] + sweeps[i] / 2;

    for (var i = 0; i < pieces.length; i++) {
      if (sweeps[i] <= 0) continue;
      final p = pieces[i];
      canvas.drawPath(
          geo
              .pfad(starts[i], sweeps[i])
              .shift(geo.boden(mid(i), g(i), p.lift) + Offset(0, depth + 5)),
          Paint()
            ..color = Colors.black.withValues(alpha: .3 * (1 - .45 * p.lift))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    }
    final order = [
      for (var i = 0; i < pieces.length; i++)
        if (sweeps[i] > 0) i
    ]..sort((a, b) {
        final la = pieces[a].lift > .02 ? 1 : 0;
        final lb = pieces[b].lift > .02 ? 1 : 0;
        if (la != lb) return la - lb;
        return math.sin(mid(a)).compareTo(math.sin(mid(b)));
      });
    final dash = Paint()
      ..color = Colors.black54
      ..strokeWidth = 1.3;
    // Wo ein Stück herausgenommen wurde, bleibt sein Platz als Kreidelinie.
    final leer = Paint()
      ..color = Colors.white60
      ..strokeWidth = 1.6;
    for (var i = 0; i < pieces.length; i++) {
      if (sweeps[i] <= 0 || pieces[i].lift < .5) continue;
      final a0 = starts[i], a1 = starts[i] + sweeps[i];
      _strichlinie(canvas, geo.center, geo.punkt(a0, 1), leer);
      _strichlinie(canvas, geo.center, geo.punkt(a1, 1), leer);
      const n = 14;
      for (var k = 0; k < n; k += 2) {
        canvas.drawLine(geo.punkt(a0 + sweeps[i] * k / n, 1),
            geo.punkt(a0 + sweeps[i] * (k + 1) / n, 1), leer);
      }
    }
    for (final i in order) {
      final p = pieces[i];
      final off = geo.versatz(mid(i), g(i), p.lift);
      _koerper(canvas, geo.pfad(starts[i], sweeps[i]).shift(off), p.face,
          depth,
          alpha: 1 - .22 * p.lift,
          outline: p.outline,
          outlineWidth: p.outlineWidth);
      for (var k = 1; k < cuts; k++) {
        final a = starts[i] + sweeps[i] * k / cuts;
        _strichlinie(canvas, geo.center + off, geo.punkt(a, 1) + off, dash);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TortePainter old) => true;
}

class _RiegelPainter extends CustomPainter {
  _RiegelPainter(this.pieces,
      {required this.pw,
      required this.ph,
      required this.gap,
      required this.depth,
      required this.left,
      required this.top,
      this.cuts = 1});

  final List<_Stueck> pieces;
  final double pw, ph, gap, depth, left, top;
  final int cuts;

  Rect rect(int i, double lift) =>
      Rect.fromLTWH(left + i * (pw + gap), top - lift * 30, pw, ph);

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < pieces.length; i++) {
      final p = pieces[i];
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              rect(i, 0).shift(Offset(2, depth + 5)), const Radius.circular(4)),
          Paint()
            ..color = Colors.black.withValues(alpha: .3 * (1 - .45 * p.lift))
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    }
    final dash = Paint()
      ..color = Colors.black54
      ..strokeWidth = 1.3;
    final leer = Paint()
      ..color = Colors.white60
      ..strokeWidth = 1.6;
    for (var i = 0; i < pieces.length; i++) {
      if (pieces[i].lift < .5) continue;
      final r = rect(i, 0);
      _strichlinie(canvas, r.topLeft, r.topRight, leer);
      _strichlinie(canvas, r.topRight, r.bottomRight, leer);
      _strichlinie(canvas, r.bottomRight, r.bottomLeft, leer);
      _strichlinie(canvas, r.bottomLeft, r.topLeft, leer);
    }
    for (var i = 0; i < pieces.length; i++) {
      final p = pieces[i];
      final r = rect(i, p.lift);
      _koerper(
          canvas,
          Path()
            ..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(4))),
          p.face,
          depth,
          alpha: 1 - .22 * p.lift,
          outline: p.outline,
          outlineWidth: p.outlineWidth);
      for (var k = 1; k < cuts; k++) {
        final x = r.left + r.width * k / cuts;
        _strichlinie(canvas, Offset(x, r.top), Offset(x, r.bottom), dash);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RiegelPainter old) => true;
}

/// Ein Ganzes in gleich große Stücke geschnitten. Die gefärbten Stücke zeigen
/// den Zähler; weggenommene Stücke heben ab und rücken hinaus. Im Tipp-Modus
/// baut das Kind den Bruch selbst.
class LumoBoardBruchBild extends StatefulWidget {
  const LumoBoardBruchBild({
    super.key,
    required this.bruch,
    required this.zugriff,
    required this.farbe,
    this.onGewaehlt,
  });

  final LumoBoardFraction bruch;
  final LumoBoardTeilZugriff zugriff;
  final Color farbe;

  /// Nur gesetzt, wenn gerade eine Zahlenfrage offen ist: Anzahl der
  /// angetippten Stücke als Antwort.
  final ValueChanged<int>? onGewaehlt;

  @override
  State<LumoBoardBruchBild> createState() => _LumoBoardBruchBildState();
}

class _LumoBoardBruchBildState extends State<LumoBoardBruchBild>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late List<double> _fromFill, _toFill, _fromLift, _toLift;
  double _fromGap = 0;
  final _picked = <int>{};

  LumoBoardFraction get b => widget.bruch;
  String get _id => widget.zugriff.id;
  Duration get _dauer => widget.zugriff.quiet
      ? Duration.zero
      : const Duration(milliseconds: 700);

  List<double> _fillFor() => [
        for (var i = 0; i < b.den; i++)
          (b.pick ? _picked.contains(i) : i < b.num) ? 1.0 : 0.0
      ];
  List<double> _liftFor() => [
        for (var i = 0; i < b.den; i++)
          (!b.pick && i < b.num && i >= b.num - b.away) ? 1.0 : 0.0
      ];

  void _reset() {
    _picked
      ..clear()
      ..addAll([if (b.pick) for (var i = 0; i < b.num; i++) i]);
    _toFill = _fillFor();
    _fromFill = List.of(_toFill);
    _toLift = _liftFor();
    _fromLift = List.filled(b.den, 0);
    _fromGap = 0;
  }

  @override
  void initState() {
    super.initState();
    _reset();
    _c = AnimationController(vsync: this, duration: _dauer)..forward();
  }

  double get _t => Curves.easeInOutCubic.transform(_c.value);

  void _retarget() {
    final t = _t;
    _fromFill = [
      for (var i = 0; i < b.den; i++) _mix(_fromFill[i], _toFill[i], t)
    ];
    _fromLift = [
      for (var i = 0; i < b.den; i++) _mix(_fromLift[i], _toLift[i], t)
    ];
    _fromGap = _mix(_fromGap, 1, t);
    _toFill = _fillFor();
    _toLift = _liftFor();
    _c
      ..duration = _dauer
      ..forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant LumoBoardBruchBild old) {
    super.didUpdateWidget(old);
    final o = old.bruch;
    if (o.den != b.den || o.pick != b.pick) {
      _reset();
      _c
        ..duration = _dauer
        ..forward(from: 0);
    } else if (o.num != b.num || o.away != b.away) {
      if (b.pick) {
        _picked
          ..clear()
          ..addAll([for (var i = 0; i < b.num; i++) i]);
      }
      _retarget();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _toggle(int i) => setState(() {
        if (!_picked.remove(i)) _picked.add(i);
        _retarget();
      });

  _Stueck _stueck(int i, double fill, double lift) {
    final z = widget.zugriff;
    final mark = z.partMark(i);
    final pointed = z.pointed(i);
    return _Stueck(
      Color.lerp(_kreideBlass, widget.farbe, fill)!,
      lift,
      pointed ? _zeigeGelb : mark ?? Colors.white70,
      pointed || mark != null ? 3 : 1.2,
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _t;
          final fill = [
            for (var i = 0; i < b.den; i++) _mix(_fromFill[i], _toFill[i], t)
          ];
          final lift = [
            for (var i = 0; i < b.den; i++) _mix(_fromLift[i], _toLift[i], t)
          ];
          final gap = _mix(_fromGap, 1, t);
          final pieces = [
            for (var i = 0; i < b.den; i++) _stueck(i, fill[i], lift[i])
          ];
          final shown = b.pick ? _picked.length : b.num - b.away;
          final figure = b.shape == LumoBoardFractionShape.circle
              ? _torte(pieces, gap)
              : _riegel(pieces, gap);
          final done = widget.onGewaehlt;
          return Semantics(
            label: '$shown von ${b.den} gleich großen Teilen markiert',
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (b.label) ...[
                    _zahl(shown),
                    const SizedBox(width: 12),
                  ],
                  figure,
                ]),
              ),
              if (b.pick && done != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  // Umbrechend: schmale Geräte und große Schrift laufen nicht über.
                  child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                    const Text('Tippe die Stücke an.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 14)),
                    FilledButton(
                      key: ValueKey('lumo-board-fraction-done-$_id'),
                      style: FilledButton.styleFrom(
                          minimumSize: const Size(72, 48)),
                      onPressed: () => done(_picked.length),
                      child: const Text('Fertig'),
                    ),
                  ]),
                ),
            ]),
          );
        },
      );

  Widget _zahl(int shown) => Column(
        key: ValueKey('lumo-board-fraction-label-$_id'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$shown',
              style: TextStyle(
                  color: widget.farbe,
                  fontSize: 26,
                  fontWeight: FontWeight.w900)),
          Container(width: 30, height: 2.5, color: Colors.white70),
          Text('${b.den}',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900)),
        ],
      );

  Widget _torte(List<_Stueck> pieces, double gap) {
    final r = b.pick ? 84.0 : 68.0;
    const depth = 11.0;
    final weg = b.away > 0;
    final room = b.pick ? 8.0 : (weg ? r * _TorteGeo.weg + 8 : 10.0);
    final unten = weg ? r * .84 * _TorteGeo.weg : 0.0;
    final size = Size(r * 2 + room * 2, r * 1.68 + depth + 34 + unten);
    final geo = _TorteGeo(
        Offset(size.width / 2, r * .84 + 20 + (weg ? unten * .35 : 0)),
        r,
        r * .84);
    final sweep = math.pi * 2 / b.den;
    final stack = SizedBox(
      width: size.width,
      height: size.height,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(
          child: CustomPaint(
            key: ValueKey('lumo-board-fraction-$_id'),
            painter: _TortePainter(
                geo, List.filled(b.den, sweep), pieces,
                depth: depth, gap: 2.5 * gap, cuts: b.cut),
          ),
        ),
        for (var i = 0; i < b.den; i++)
          () {
            final mid = _TorteGeo.start0 + sweep * (i + .5);
            final p = geo.punkt(mid, b.den == 1 ? 0 : .6) +
                geo.versatz(mid, b.den == 1 ? 0 : 2.5 * gap, pieces[i].lift);
            return Positioned(
              left: p.dx - 9,
              top: p.dy - 9,
              child: widget.zugriff.target(
                  i,
                  SizedBox(
                      key: ValueKey('lumo-board-fraction-$_id-$i'),
                      width: 18,
                      height: 18)),
            );
          }(),
      ]),
    );
    if (!b.pick) return stack;
    return GestureDetector(
      key: ValueKey('lumo-board-fraction-tap-$_id'),
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) {
        final i = geo.treffer(d.localPosition, b.den);
        if (i != null) _toggle(i);
      },
      child: stack,
    );
  }

  Widget _riegel(List<_Stueck> pieces, double gap) {
    final pw = b.pick
        ? 48.0
        : b.den <= 6
            ? 44.0
            : b.den <= 8
                ? 36.0
                : 27.0;
    final ph = b.pick ? 56.0 : 46.0;
    const depth = 9.0, left = 6.0, top = 32.0;
    final g = 3.0 * gap;
    final size =
        Size(left * 2 + b.den * pw + (b.den - 1) * g, top + ph + depth + 12);
    final painter = _RiegelPainter(pieces,
        pw: pw, ph: ph, gap: g, depth: depth, left: left, top: top,
        cuts: b.cut);
    final stack = SizedBox(
      width: size.width,
      height: size.height,
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(
          child: CustomPaint(
              key: ValueKey('lumo-board-fraction-$_id'), painter: painter),
        ),
        for (var i = 0; i < b.den; i++)
          Positioned.fromRect(
            rect: painter.rect(i, pieces[i].lift),
            child: widget.zugriff.target(
                i, SizedBox(key: ValueKey('lumo-board-fraction-$_id-$i'))),
          ),
      ]),
    );
    if (!b.pick) return stack;
    return GestureDetector(
      key: ValueKey('lumo-board-fraction-tap-$_id'),
      behavior: HitTestBehavior.opaque,
      onTapUp: (d) {
        final x = d.localPosition.dx - left;
        if (x < 0) return;
        final i = (x / (pw + g)).floor();
        if (i < b.den) _toggle(i);
      },
      child: stack,
    );
  }
}

// =========================================================== Zahlenstrahl

class _StrahlPainter extends CustomPainter {
  _StrahlPainter(this.line, this.t, this.color, this.zugriff, this.schrift);

  final LumoBoardNumberLine line;

  /// Schrift der umgebenden Tafel (gleiche Familie wie die übrigen Texte).
  final TextStyle schrift;

  /// Wie viele Sprünge schon gezeichnet sind (mit Bruchteil).
  final double t;
  final Color color;
  final LumoBoardTeilZugriff zugriff;

  static const margin = 20.0, y = 74.0;

  static double xOf(LumoBoardNumberLine l, double width, num v) =>
      margin + (v - l.from) / (l.to - l.from) * (width - margin * 2);

  void _text(Canvas canvas, String s, Offset center, TextStyle style) {
    final tp = TextPainter(
        text: TextSpan(text: s, style: schrift.merge(style)),
        textDirection: TextDirection.ltr)
      ..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    double x(num v) => xOf(line, w, v);
    final chalk = Paint()
      ..color = Colors.white
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
        Offset(margin - 10, y + 2),
        Offset(w - margin + 10, y + 2),
        Paint()
          ..color = Colors.black38
          ..strokeWidth = 3
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
    canvas.drawLine(Offset(margin - 10, y), Offset(w - margin + 10, y), chalk);

    final span = line.to - line.from;
    final minor = span <= 20 ? 1 : (span <= 50 ? 5 : 10);
    final major = span <= 12 ? 1 : (span <= 20 ? 5 : 10);
    final thin = Paint()
      ..color = Colors.white70
      ..strokeWidth = 1.4;
    for (var v = line.from; v <= line.to; v++) {
      if (v % minor != 0 && v != line.from && v != line.to) continue;
      final big = v % major == 0 || v == line.from || v == line.to;
      canvas.drawLine(Offset(x(v), y - (big ? 7 : 4)),
          Offset(x(v), y + (big ? 7 : 4)), big ? chalk : thin);
    }
    final reachedStops = line.start == null && line.hops.isEmpty
        ? const <int>[]
        : line.stops.sublist(0, t.floor().clamp(0, line.hops.length) + 1);
    var lastLabel = -100.0;
    for (var v = line.from; v <= line.to; v++) {
      if (!(v % major == 0 || v == line.from || v == line.to)) continue;
      if (x(v) - lastLabel < 22 && v != line.to) continue;
      // Wo ein Haltepunkt steht, gilt seine Zahl; die Skala tritt zurück.
      if (reachedStops.any((st) => (x(st) - x(v)).abs() < 20)) continue;
      lastLabel = x(v);
      _text(canvas, '$v', Offset(x(v), y + 19),
          const TextStyle(color: Colors.white60, fontSize: 11.5));
    }

    final stops = line.stops;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (var k = 0; k < line.hops.length; k++) {
      final part = (t - k).clamp(0.0, 1.0);
      if (part <= 0) break;
      final a = x(stops[k]), bx = x(stops[k + 1]);
      final h = ((bx - a).abs() * .5).clamp(16.0, 44.0);
      final path = Path()
        ..moveTo(a, y - 8)
        ..quadraticBezierTo((a + bx) / 2, y - 8 - h * 2, bx, y - 8);
      final metric = path.computeMetrics().first;
      final shownPath = metric.extractPath(0, metric.length * part);
      canvas.drawPath(shownPath, stroke);
      if (part >= .98) {
        final tan = metric.getTangentForOffset(metric.length)!;
        final dir = tan.vector / tan.vector.distance;
        final n = Offset(-dir.dy, dir.dx);
        final tip = Offset(bx, y - 8);
        canvas.drawPath(
            Path()
              ..moveTo(tip.dx, tip.dy)
              ..lineTo(tip.dx - dir.dx * 9 + n.dx * 5,
                  tip.dy - dir.dy * 9 + n.dy * 5)
              ..lineTo(tip.dx - dir.dx * 9 - n.dx * 5,
                  tip.dy - dir.dy * 9 - n.dy * 5)
              ..close(),
            Paint()..color = color);
        final hop = line.hops[k];
        final label = hop > 0 ? '+$hop' : '−${-hop}';
        final c = Offset((a + bx) / 2, y - 8 - h - 9);
        final r = RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: c, width: 13.0 + label.length * 8.5, height: 20),
            const Radius.circular(10));
        canvas.drawRRect(r, Paint()..color = const Color(0xFF12303A));
        canvas.drawRRect(
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = color);
        _text(
            canvas,
            label,
            c,
            TextStyle(
                color: color, fontSize: 13.5, fontWeight: FontWeight.w800));
      }
    }

    final reached = t.floor().clamp(0, line.hops.length);
    if (line.start == null && line.hops.isEmpty) return;
    for (var k = 0; k <= reached; k++) {
      final sx = x(stops[k]);
      final mark = zugriff.partMark(k);
      final pointed = zugriff.pointed(k);
      final dot = k == 0 ? Colors.white : color;
      canvas.drawCircle(Offset(sx, y + 1.5), 7, Paint()..color = Colors.black38);
      canvas.drawCircle(Offset(sx, y), 6.5, Paint()..color = mark ?? dot);
      canvas.drawCircle(
          Offset(sx, y),
          6.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = pointed ? 3 : 1.4
            ..color = pointed ? _zeigeGelb : Colors.black54);
    }
    // Zahlen der Haltepunkte: eine Zeile, nur bei Platzmangel eine zweite.
    final order = [for (var k = 0; k <= reached; k++) k]
      ..sort((a, b) => stops[a].compareTo(stops[b]));
    final rows = <List<(double, double)>>[[], []];
    for (final k in order) {
      final mark = zugriff.partMark(k);
      final style = schrift.merge(TextStyle(
          color: mark ?? (k == reached && k > 0 ? color : Colors.white),
          fontSize: 16,
          fontWeight: FontWeight.w900));
      final tp = TextPainter(
          text: TextSpan(text: '${stops[k]}', style: style),
          textDirection: TextDirection.ltr)
        ..layout();
      final sx = x(stops[k]);
      final l = sx - tp.width / 2 - 3, r = sx + tp.width / 2 + 3;
      var row = 0;
      if (rows[0].any((o) => l < o.$2 && r > o.$1)) row = 1;
      rows[row].add((l, r));
      tp.paint(canvas, Offset(sx - tp.width / 2, y + 11 + row * 19));
    }
  }

  @override
  bool shouldRepaint(covariant _StrahlPainter old) => true;
}

/// Zahlenstrahl: Sprünge erscheinen nacheinander als Bögen.
class LumoBoardZahlenstrahlBild extends StatelessWidget {
  const LumoBoardZahlenstrahlBild({
    super.key,
    required this.line,
    required this.zugriff,
    required this.farbe,
  });

  final LumoBoardNumberLine line;
  final LumoBoardTeilZugriff zugriff;
  final Color farbe;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth.isFinite
              ? box.maxWidth.clamp(220.0, 380.0)
              : 340.0;
          const h = 136.0;
          final stops = line.stops;
          final n = line.hops.length.toDouble();
          return Semantics(
            label: 'Zahlenstrahl von ${line.from} bis ${line.to}'
                '${line.hops.isEmpty ? '' : ', Sprünge bis ${stops.last}'}',
            child: SizedBox(
              width: w,
              height: h,
              child: Stack(children: [
                Positioned.fill(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: zugriff.quiet ? n : 0, end: n),
                    duration: zugriff.quiet
                        ? Duration.zero
                        : const Duration(milliseconds: 750),
                    curve: Curves.easeInOut,
                    builder: (context, t, _) => CustomPaint(
                      key: ValueKey('lumo-board-line-${zugriff.id}'),
                      painter: _StrahlPainter(line, t, farbe, zugriff,
                          DefaultTextStyle.of(context).style),
                    ),
                  ),
                ),
                for (var k = 0; k < stops.length; k++)
                  Positioned(
                    left: _StrahlPainter.xOf(line, w, stops[k]) - 10,
                    top: _StrahlPainter.y - 10,
                    child: zugriff.target(
                        k,
                        SizedBox(
                            key: ValueKey('lumo-board-line-${zugriff.id}-$k'),
                            width: 20,
                            height: 20)),
                  ),
              ]),
            ),
          );
        },
      );
}

// =========================================================== Geld

/// Münzen und Scheine als gezeichnete Spielgeld-Stücke (keine Abbildung
/// echten Geldes).
class LumoBoardGeldBild extends StatelessWidget {
  const LumoBoardGeldBild({
    super.key,
    required this.money,
    required this.zugriff,
  });

  final LumoBoardMoney money;
  final LumoBoardTeilZugriff zugriff;

  static String beschriftung(int cents) =>
      cents < 100 ? '$cents ct' : '${cents ~/ 100} €';

  static const _kupfer = Color(0xFFC77B45);
  static const _gold = Color(0xFFE2B93B);
  static const _silber = Color(0xFFCBD3DA);
  static const _scheine = {
    500: Color(0xFF9FB3A2),
    1000: Color(0xFFE08379),
    2000: Color(0xFF6C9FE3),
    5000: Color(0xFFEBA65A),
    10000: Color(0xFF7CC47A),
  };

  Widget _muenze(int cents, Color? ring) {
    final size = switch (cents) {
      1 => 32.0,
      2 => 36.0,
      5 => 40.0,
      10 => 36.0,
      20 => 40.0,
      50 => 44.0,
      100 => 44.0,
      _ => 48.0,
    };
    final (rim, core) = switch (cents) {
      <= 5 => (_kupfer, _kupfer),
      <= 50 => (_gold, _gold),
      100 => (_gold, _silber),
      _ => (_silber, _gold),
    };
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(rim, Colors.white, .45)!, rim]),
        border: Border.all(color: ring ?? Colors.black45, width: ring == null ? 1 : 3),
        boxShadow: [
          BoxShadow(
              color: Color.lerp(rim, Colors.black, .5)!,
              offset: const Offset(0, 3)),
          const BoxShadow(
              color: Colors.black38, blurRadius: 5, offset: Offset(1, 6)),
        ],
      ),
      child: Container(
        width: size * .72,
        height: size * .72,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color.lerp(core, Colors.white, .5)!, core]),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Text(beschriftung(cents),
                style: const TextStyle(
                    color: Color(0xFF2A2313),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900)),
          ),
        ),
      ),
    );
  }

  Widget _schein(int cents, Color? ring) {
    final c = _scheine[cents]!;
    return Container(
      width: 82,
      height: 46,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color.lerp(c, Colors.white, .5)!, c]),
        border: Border.all(
            color: ring ?? Colors.black45, width: ring == null ? 1 : 3),
        boxShadow: [
          BoxShadow(
              color: Color.lerp(c, Colors.black, .5)!,
              offset: const Offset(0, 3)),
          const BoxShadow(
              color: Colors.black38, blurRadius: 5, offset: Offset(1, 6)),
        ],
      ),
      child: Container(
        margin: const EdgeInsets.all(5),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: Colors.black26),
        ),
        child: Text(beschriftung(cents),
            style: const TextStyle(
                color: Color(0xFF1D2A22),
                fontSize: 17,
                fontWeight: FontWeight.w900)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final n = money.cents.length;
    return Semantics(
      label: 'Geld: ${money.cents.map(beschriftung).join(', ')}',
      child: Wrap(
        key: ValueKey('lumo-board-money-${zugriff.id}'),
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 9,
        runSpacing: 12,
        children: [
          for (var i = 0; i < n; i++)
            () {
              final cents = money.cents[i];
              final ring = zugriff.pointed(i) ? _zeigeGelb : zugriff.partMark(i);
              final piece = zugriff.target(
                  i,
                  KeyedSubtree(
                      key: ValueKey('lumo-board-money-${zugriff.id}-$i'),
                      child: cents < 500
                          ? _muenze(cents, ring)
                          : _schein(cents, ring)));
              if (zugriff.quiet) return piece;
              final from = (i / (n + 2)).clamp(0.0, .8);
              return TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: 420 + 70 * n),
                curve: Interval(from, 1, curve: Curves.easeOutBack),
                builder: (context, t, child) => Transform.translate(
                  offset: Offset(0, -18 * (1 - t.clamp(0.0, 1.0))),
                  child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
                ),
                child: piece,
              );
            }(),
        ],
      ),
    );
  }
}

// =========================================================== Balken/Anteile

class _BalkenPainter extends CustomPainter {
  _BalkenPainter(this.color, this.outline, this.outlineWidth);
  final Color color, outline;
  final double outlineWidth;

  @override
  void paint(Canvas canvas, Size size) {
    const d = 7.0;
    final front = Rect.fromLTWH(0, d, size.width - d, size.height - d);
    if (front.height <= 0) return;
    canvas.drawRect(
        front.shift(const Offset(4, 3)),
        Paint()
          ..color = Colors.black38
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.drawPath(
        Path()
          ..moveTo(front.right, front.top)
          ..lineTo(front.right + d, front.top - d)
          ..lineTo(front.right + d, front.bottom - d)
          ..lineTo(front.right, front.bottom)
          ..close(),
        Paint()..color = Color.lerp(color, Colors.black, .4)!);
    canvas.drawPath(
        Path()
          ..moveTo(front.left, front.top)
          ..lineTo(front.left + d, front.top - d)
          ..lineTo(front.right + d, front.top - d)
          ..lineTo(front.right, front.top)
          ..close(),
        Paint()..color = Color.lerp(color, Colors.white, .35)!);
    canvas.drawRect(
        front,
        Paint()
          ..shader = ui.Gradient.linear(front.topLeft, front.bottomRight,
              [Color.lerp(color, Colors.white, .2)!, color]));
    canvas.drawRect(
        front,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = outlineWidth
          ..color = outline);
  }

  @override
  bool shouldRepaint(covariant _BalkenPainter old) =>
      old.color != color ||
      old.outline != outline ||
      old.outlineWidth != outlineWidth;
}

/// Beschriftete Mengen: als wachsende Balken oder als Anteile eines Ganzen.
class LumoBoardBalkenBild extends StatelessWidget {
  const LumoBoardBalkenBild({
    super.key,
    required this.bars,
    required this.zugriff,
  });

  final LumoBoardBars bars;
  final LumoBoardTeilZugriff zugriff;

  static const farben = [
    Color(0xFF4FC3F7),
    Color(0xFFFFB74D),
    Color(0xFF81C784),
    Color(0xFFBA68C8),
    Color(0xFFFFEB3B),
    Color(0xFFE57373),
  ];

  String _wert(int v) => bars.unit == null ? '$v' : '$v ${bars.unit}';

  @override
  Widget build(BuildContext context) => Semantics(
        label: [
          for (var i = 0; i < bars.labels.length; i++)
            '${bars.labels[i]}: ${_wert(bars.values[i])}'
        ].join(', '),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: zugriff.quiet ? 1 : 0, end: 1),
            duration: zugriff.quiet
                ? Duration.zero
                : const Duration(milliseconds: 800),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) =>
                bars.style == LumoBoardBarStyle.pie ? _anteile(t) : _balken(t),
          ),
        ),
      );

  Widget _balken(double t) {
    final top = bars.values.reduce(math.max);
    const maxH = 92.0;
    return Row(
      key: ValueKey('lumo-board-bars-${zugriff.id}'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < bars.labels.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: zugriff.target(
              i,
              SizedBox(
                key: ValueKey('lumo-board-bars-${zugriff.id}-$i'),
                width: 62,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_wert(bars.values[i]),
                      style: TextStyle(
                          color: zugriff.partMark(i) ?? Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w900)),
                  const SizedBox(height: 3),
                  SizedBox(
                    width: 44,
                    height: 7 + math.max(3.0, maxH * bars.values[i] / top) * t,
                    child: CustomPaint(
                      painter: _BalkenPainter(
                          farben[i % farben.length],
                          zugriff.pointed(i)
                              ? _zeigeGelb
                              : zugriff.partMark(i) ?? Colors.white70,
                          zugriff.pointed(i) || zugriff.partMark(i) != null
                              ? 3
                              : 1.2),
                    ),
                  ),
                  Container(height: 2, color: Colors.white70),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(bars.labels[i],
                        maxLines: 1,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700)),
                  ),
                ]),
              ),
            ),
          ),
      ],
    );
  }

  Widget _anteile(double t) {
    final sum = bars.values.fold<int>(0, (s, v) => s + v);
    const r = 62.0, depth = 11.0;
    final geo = _TorteGeo(const Offset(r + 8, r * .84 + 8), r, r * .84);
    return Row(
      key: ValueKey('lumo-board-bars-${zugriff.id}'),
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: r * 2 + 16,
          height: r * 1.68 + depth + 22,
          child: CustomPaint(
            painter: _TortePainter(
              geo,
              [for (final v in bars.values) math.pi * 2 * t * v / sum],
              [
                for (var i = 0; i < bars.values.length; i++)
                  _Stueck(
                      farben[i % farben.length],
                      0,
                      zugriff.pointed(i)
                          ? _zeigeGelb
                          : zugriff.partMark(i) ?? Colors.white70,
                      zugriff.pointed(i) || zugriff.partMark(i) != null
                          ? 3
                          : 1.2)
              ],
              depth: depth,
              gap: 2,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < bars.labels.length; i++)
              zugriff.target(
                i,
                Padding(
                  key: ValueKey('lumo-board-bars-${zugriff.id}-$i'),
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: farben[i % farben.length],
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                            color: zugriff.partMark(i) ?? Colors.white70,
                            width: zugriff.partMark(i) == null ? 1 : 2.5),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text('${bars.labels[i]}  ${_wert(bars.values[i])}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
