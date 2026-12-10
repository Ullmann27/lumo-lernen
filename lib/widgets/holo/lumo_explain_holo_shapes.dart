part of 'lumo_explain_holo.dart';

// ------------------------------------------------------------------- Formen

Path _polygon(Rect r, int corners, {double turn = -math.pi / 2}) {
  final c = r.center, radius = math.min(r.width, r.height) / 2;
  final path = Path();
  for (var i = 0; i < corners; i++) {
    final a = turn + i * 2 * math.pi / corners;
    final p = c + Offset(math.cos(a), math.sin(a)) * radius;
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

Path _starPath(Rect r, int points) {
  final c = r.center, outer = math.min(r.width, r.height) / 2;
  final path = Path();
  for (var i = 0; i < points * 2; i++) {
    final a = -math.pi / 2 + i * math.pi / points;
    final p = c + Offset(math.cos(a), math.sin(a)) * (i.isEven ? outer : outer * .42);
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

/// Umriss einer benannten Figur. Unbekannte Namen ergeben `null`.
Path? _namedShape(String name, Rect r) {
  final n = name.toLowerCase();
  final square = Rect.fromCenter(
      center: r.center,
      width: math.min(r.width, r.height),
      height: math.min(r.width, r.height));
  if (n.contains('kreis') && !n.contains('halb')) return Path()..addOval(square);
  if (n.contains('halbkreis')) {
    return Path()
      ..moveTo(square.left, square.center.dy + square.height * .25)
      ..arcTo(
          Rect.fromCircle(
              center: Offset(square.center.dx, square.center.dy + square.height * .25),
              radius: square.width / 2),
          math.pi,
          math.pi,
          false)
      ..close();
  }
  if (n.contains('oval') || n.contains('ellipse')) {
    return Path()
      ..addOval(Rect.fromCenter(
          center: r.center, width: square.width, height: square.height * .62));
  }
  if (n.contains('quadrat')) return Path()..addRect(square.deflate(square.width * .06));
  if (n.contains('rechteck')) {
    return Path()
      ..addRect(Rect.fromCenter(
          center: r.center, width: square.width, height: square.height * .6));
  }
  if (n.contains('dreieck')) {
    return Path()
      ..moveTo(square.center.dx, square.top + square.height * .04)
      ..lineTo(square.right - square.width * .14, square.bottom - square.height * .06)
      ..lineTo(square.left + square.width * .14, square.bottom - square.height * .06)
      ..close();
  }
  if (n.contains('stern')) return _starPath(square, 5);
  if (n.contains('raute')) {
    return Path()
      ..moveTo(square.center.dx, square.top)
      ..lineTo(square.right - square.width * .2, square.center.dy)
      ..lineTo(square.center.dx, square.bottom)
      ..lineTo(square.left + square.width * .2, square.center.dy)
      ..close();
  }
  if (n.contains('trapez')) {
    return Path()
      ..moveTo(square.left + square.width * .26, square.top + square.height * .2)
      ..lineTo(square.right - square.width * .26, square.top + square.height * .2)
      ..lineTo(square.right, square.bottom - square.height * .2)
      ..lineTo(square.left, square.bottom - square.height * .2)
      ..close();
  }
  if (n.contains('parallelogramm')) {
    return Path()
      ..moveTo(square.left + square.width * .28, square.top + square.height * .22)
      ..lineTo(square.right, square.top + square.height * .22)
      ..lineTo(square.right - square.width * .28, square.bottom - square.height * .22)
      ..lineTo(square.left, square.bottom - square.height * .22)
      ..close();
  }
  if (n.contains('fünfeck')) return _polygon(square, 5);
  if (n.contains('sechseck')) return _polygon(square, 6, turn: 0);
  if (n.contains('achteck')) return _polygon(square, 8, turn: math.pi / 8);
  if (n.contains('herz')) {
    final w = square.width, h = square.height, x = square.left, y = square.top;
    return Path()
      ..moveTo(x + w / 2, y + h * .92)
      ..cubicTo(x - w * .12, y + h * .52, x + w * .12, y + h * .02, x + w / 2, y + h * .3)
      ..cubicTo(x + w * .88, y + h * .02, x + w * 1.12, y + h * .52, x + w / 2, y + h * .92)
      ..close();
  }
  if (n.contains('schmetterling')) {
    final c = square.center, w = square.width / 2, h = square.height / 2;
    Path wing(double side) => Path()
      ..moveTo(c.dx, c.dy)
      ..cubicTo(c.dx + side * w * .5, c.dy - h * 1.3, c.dx + side * w * 1.3,
          c.dy - h * .7, c.dx + side * w * .8, c.dy - h * .05)
      ..cubicTo(c.dx + side * w * 1.15, c.dy + h * .7, c.dx + side * w * .35,
          c.dy + h * 1.05, c.dx, c.dy + h * .2)
      ..close();
    return Path()
      ..addPath(wing(1), Offset.zero)
      ..addPath(wing(-1), Offset.zero);
  }
  return null;
}

/// Eckpunkte eines Umrisses aus geraden Strecken.
List<Offset> _corners(Path path) {
  final points = <Offset>[];
  for (final metric in path.computeMetrics()) {
    const steps = 240;
    Offset? previous;
    for (var i = 0; i < steps; i++) {
      final a = metric.getTangentForOffset(metric.length * i / steps)!;
      final b = metric
          .getTangentForOffset(metric.length * ((i + 1) % steps) / steps)!;
      final turn = (a.vector.dx * b.vector.dy - a.vector.dy * b.vector.dx).abs();
      if (turn > .25 &&
          (previous == null || (previous - b.position).distance > 6)) {
        points.add(b.position);
        previous = b.position;
      }
    }
  }
  if (points.length > 1 && (points.first - points.last).distance < 6) {
    points.removeLast();
  }
  return points;
}

void _paintShapes(_Ink ink, ShapesModel m) {
  final n = m.names.length;
  if (n == 0) return;
  final perRow = n > 4 ? (n / 2).ceil() : n;
  final rows = (n / perRow).ceil();
  final cellWidth = ink.size.width / perRow;
  final cellHeight = ink.size.height / rows;
  for (var i = 0; i < n; i++) {
    if (ink.part(i, n) <= 0) continue;
    final cell = Rect.fromLTWH(
        (i % perRow) * cellWidth, (i ~/ perRow) * cellHeight, cellWidth, cellHeight);
    final color = _groupColors[i % _groupColors.length];
    final box = Rect.fromLTRB(
        cell.left + 8, cell.top + 4, cell.right - 8, cell.bottom - 24);
    final path = _namedShape(m.names[i], box);
    if (path != null) {
      ink.fill(path, color.withOpacity(.14));
      ink.stroke(path, color, width: 2.2);
      if (m.showCorners) {
        for (final p in _corners(path)) {
          ink.canvas.drawCircle(p, 3.4, Paint()..color = _Ink.gold);
        }
      }
    } else {
      ink.unknown(box.deflate(6), mark: '');
    }
    ink.text(m.names[i], Offset(cell.center.dx, cell.bottom - 11),
        size: 12, color: color, maxWidth: cellWidth - 4);
  }
}

String _side(num value, String unit) =>
    '${_num(value)}${unit.isEmpty ? '' : ' $unit'}';

void _paintShape(_Ink ink, ShapeModel m) {
  switch (m.mode) {
    case ShapeMode.area:
      _paintArea(ink, m);
    case ShapeMode.perimeter:
      _paintPerimeter(ink, m);
    case ShapeMode.symmetry:
      _paintSymmetry(ink, m);
    case ShapeMode.corners:
    case ShapeMode.name:
      _paintTrace(ink, m);
  }
}

Rect _measuredRect(_Ink ink, ShapeModel m, {double side = 34, double top = 24, double bottom = 26}) {
  final w = ink.size.width, h = ink.size.height;
  final box = Rect.fromLTRB(side, top, w - side, h - bottom);
  final ratio = (m.width / math.max(m.height, .0001)).clamp(.45, 2.6).toDouble();
  var width = box.width, height = width / ratio;
  if (height > box.height) {
    height = box.height;
    width = height * ratio;
  }
  return Rect.fromCenter(center: box.center, width: width, height: height);
}

/// Flächeninhalt: Das Rechteck wird Reihe für Reihe mit Einheitsquadraten
/// ausgelegt. Die erste Reihe und die erste Spalte leuchten, damit sichtbar
/// wird, was Länge und Breite zählen. Das Ergebnis steht nirgends.
void _paintArea(_Ink ink, ShapeModel m) {
  final rect = _measuredRect(ink, m);
  final columns = m.width.round(), rows = m.height.round();
  final whole = columns == m.width && rows == m.height;
  final grid = whole && columns >= 1 && rows >= 1 && columns <= 20 && rows <= 20;
  ink.canvas.drawRect(rect, Paint()..color = ink.accent.withOpacity(.08));
  if (grid) {
    final cw = rect.width / columns, ch = rect.height / rows;
    final total = columns * rows;
    final shown = (total * ink.t).ceil();
    for (var i = 0; i < shown; i++) {
      final column = i % columns, row = i ~/ columns;
      final cell = Rect.fromLTWH(
          rect.left + column * cw, rect.top + row * ch, cw, ch).deflate(.8);
      final first = row == 0 || column == 0;
      final wave = ink.loop == null
          ? 0.0
          : math.max(0, math.sin((ink.loop! * 2 - row / rows) * math.pi * 2)) * .16;
      ink.canvas.drawRect(
        cell,
        Paint()
          ..color = (row == 0
                  ? _Ink.gold
                  : column == 0
                      ? LumoHolo.violet
                      : ink.accent)
              .withOpacity((first ? .42 : .20) + wave),
      );
    }
    final line = Paint()
      ..color = _Ink.white.withOpacity(.55)
      ..strokeWidth = .9;
    for (var i = 1; i < columns; i++) {
      ink.canvas.drawLine(Offset(rect.left + i * cw, rect.top),
          Offset(rect.left + i * cw, rect.bottom), line);
    }
    for (var i = 1; i < rows; i++) {
      ink.canvas.drawLine(Offset(rect.left, rect.top + i * ch),
          Offset(rect.right, rect.top + i * ch), line);
    }
  } else {
    // Große Maße: nur der Anfang des Rasters, der Rest bleibt gedacht.
    final step = math.min(rect.width, rect.height) / 6;
    for (var x = rect.left + step; x < rect.left + step * 3.5; x += step) {
      ink.dashed(Path()..moveTo(x, rect.top)..lineTo(x, rect.bottom),
          _Ink.white.withOpacity(.4), width: 1);
    }
    for (var y = rect.top + step; y < rect.top + step * 3.5; y += step) {
      ink.dashed(Path()..moveTo(rect.left, y)..lineTo(rect.right, y),
          _Ink.white.withOpacity(.4), width: 1);
    }
  }
  ink.stroke(Path()..addRect(rect), ink.accent, width: 2.4);
  ink.text(_side(m.width, m.unit), Offset(rect.center.dx, rect.top - 11),
      size: 13, color: _Ink.gold, weight: FontWeight.w900);
  _sideways(ink, _side(m.height, m.unit), Offset(rect.left - 13, rect.center.dy),
      LumoHolo.violet);
  final unit = m.unit.isEmpty ? 'Kästchen' : '${m.unit}²';
  ink.text(
    grid
        ? '1 Kästchen = 1 $unit'
        : 'Denk dir die Fläche mit Kästchen ausgelegt: 1 Kästchen = 1 $unit',
    Offset(ink.size.width / 2, ink.size.height - 11),
    size: 11,
    color: _Ink.white.withOpacity(.86),
    maxWidth: ink.size.width - 8,
  );
}

void _sideways(_Ink ink, String text, Offset center, Color color) {
  ink.canvas.save();
  ink.canvas.translate(center.dx, center.dy);
  ink.canvas.rotate(-math.pi / 2);
  ink.text(text, Offset.zero, size: 13, color: color, weight: FontWeight.w900);
  ink.canvas.restore();
}

/// Umfang: Ein Lichtpunkt läuft einmal außen herum. Jede der vier Seiten
/// trägt ihre Länge, damit keine vergessen wird.
void _paintPerimeter(_Ink ink, ShapeModel m) {
  final rect = _measuredRect(ink, m, side: 44, top: 24, bottom: 24);
  ink.canvas.drawRect(rect, Paint()..color = ink.accent.withOpacity(.06));
  final sides = [
    (rect.topLeft, rect.topRight, _Ink.gold),
    (rect.topRight, rect.bottomRight, LumoHolo.violet),
    (rect.bottomRight, rect.bottomLeft, LumoHolo.mint),
    (rect.bottomLeft, rect.topLeft, LumoHolo.rose),
  ];
  for (var i = 0; i < 4; i++) {
    final grow = ink.part(i, 4);
    if (grow <= 0) continue;
    final (a, b, color) = sides[i];
    ink.line(a, Offset.lerp(a, b, grow)!, color, width: 3.2);
  }
  final across = _side(m.width, m.unit), down = _side(m.height, m.unit);
  ink.text(across, Offset(rect.center.dx, rect.top - 11),
      size: 13, color: _Ink.gold, weight: FontWeight.w900);
  ink.text(across, Offset(rect.center.dx, rect.bottom + 11),
      size: 13, color: LumoHolo.mint, weight: FontWeight.w900);
  _sideways(ink, down, Offset(rect.right + 13, rect.center.dy), LumoHolo.violet);
  _sideways(ink, down, Offset(rect.left - 13, rect.center.dy), LumoHolo.rose);
  ink.canvas.drawCircle(rect.topLeft, 5, Paint()..color = _Ink.white);
  ink.text('Start', rect.topLeft + const Offset(-20, -10),
      size: 10.5, color: _Ink.white.withOpacity(.85));
  final outline = Path()
    ..moveTo(rect.left, rect.top)
    ..lineTo(rect.right, rect.top)
    ..lineTo(rect.right, rect.bottom)
    ..lineTo(rect.left, rect.bottom)
    ..close();
  final metric = outline.computeMetrics().first;
  final walker = metric.getTangentForOffset(
      metric.length * (ink.loop == null ? .12 : (ink.loop! * 1.5) % 1))!;
  ink.orb(walker.position, 5.5, _Ink.white);
  ink.text('rundherum', rect.center,
      size: 12, color: _Ink.white.withOpacity(.6));
}

/// Symmetrie: Eine Faltlinie dreht sich um die Mitte. So wird jede mögliche
/// Lage geprüft, ohne dass das Bild die Anzahl der Achsen vorgibt.
void _paintSymmetry(_Ink ink, ShapeModel m) {
  final w = ink.size.width, h = ink.size.height;
  final box = Rect.fromCenter(
      center: Offset(w / 2, h / 2 - 8), width: math.min(w - 40, 150), height: h - 56);
  final name = m.glyph;
  final sign = name.runes.length == 1;
  final path = sign
      ? null
      : _namedShape(
          name.isEmpty
              ? switch (m.kind) {
                  ShapeKind.square => 'Quadrat',
                  ShapeKind.rectangle => 'Rechteck',
                  ShapeKind.triangle => 'Dreieck',
                  ShapeKind.circle => 'Kreis',
                  ShapeKind.glyph => '',
                }
              : name,
          box);
  if (path != null) {
    ink.fill(path, ink.accent.withOpacity(.16));
    final metric = path.computeMetrics().toList();
    for (final part in metric) {
      ink.stroke(part.extractPath(0, part.length * ink.t), ink.accent,
          width: 2.6);
    }
  } else if (sign) {
    ink.text(name, box.center,
        size: box.height * .92,
        color: ink.accent.withOpacity(.25 + .75 * ink.t),
        weight: FontWeight.w900);
  } else {
    ink.tile(box.deflate(10), ink.accent, opacity: .10, radius: 14);
    ink.text(name, box.center, size: 18, maxWidth: box.width - 28);
  }
  // Faltlinie: senkrecht im Stand, sonst langsam rundherum.
  final angle = ink.loop == null ? math.pi / 2 : math.pi / 2 + ink.loop! * math.pi;
  final reach = math.max(box.width, box.height) / 2 + 12;
  final dir = Offset(math.cos(angle), math.sin(angle)) * reach;
  ink.canvas.save();
  ink.canvas.clipRect(Rect.fromLTRB(0, 0, w, h - 30));
  ink.dashed(
    Path()
      ..moveTo(box.center.dx - dir.dx, box.center.dy - dir.dy)
      ..lineTo(box.center.dx + dir.dx, box.center.dy + dir.dy),
    _Ink.gold,
    width: 2.4,
    dash: 7,
    gap: 5,
  );
  ink.canvas.restore();
  ink.canvas.drawCircle(box.center, 3.5, Paint()..color = _Ink.gold);
  ink.text(
    ink.loop == null
        ? 'Faltlinie: Passen beide Hälften genau aufeinander? Dreh sie weiter.'
        : 'Faltlinie: Passen beide Hälften genau aufeinander?',
    Offset(w / 2, h - 12),
    size: 11.5,
    color: _Ink.gold,
    maxWidth: w - 8,
  );
}

/// Nachfahren: Umriss mit Startpunkt, Laufrichtung und wanderndem Lichtpunkt.
void _paintTrace(_Ink ink, ShapeModel m) {
  final w = ink.size.width, h = ink.size.height;
  final box = Rect.fromCenter(
      center: Offset(w / 2, h / 2 - 8), width: math.min(w - 40, 170), height: h - 50);
  final name = m.glyph.isNotEmpty
      ? m.glyph
      : switch (m.kind) {
          ShapeKind.square => 'Quadrat',
          ShapeKind.rectangle => 'Rechteck',
          ShapeKind.triangle => 'Dreieck',
          ShapeKind.circle => 'Kreis',
          ShapeKind.glyph => '',
        };
  final path = _namedShape(name, box);
  if (path == null) {
    ink.tile(box.deflate(10), ink.accent, opacity: .10, radius: 14);
    ink.text(name, box.center, size: 18, maxWidth: box.width - 28);
    return;
  }
  ink.dashed(path, _Ink.white.withOpacity(.45), width: 1.6);
  final metric = path.computeMetrics().first;
  ink.stroke(metric.extractPath(0, metric.length * ink.t * .999), ink.accent,
      width: 3);
  if (m.mode == ShapeMode.corners) {
    for (final p in _corners(path)) {
      ink.canvas.drawCircle(p, 4.2, Paint()..color = _Ink.gold);
    }
  }
  final start = metric.getTangentForOffset(0)!;
  ink.canvas.drawCircle(start.position, 6, Paint()..color = _Ink.white);
  final at = metric.getTangentForOffset(
      metric.length * (ink.loop == null ? .08 : (ink.loop! * 1.5) % 1))!;
  final side = Offset(-at.vector.dy, at.vector.dx) * 5;
  final back = at.position - at.vector * 9;
  ink.stroke(
    Path()
      ..moveTo(back.dx + side.dx, back.dy + side.dy)
      ..lineTo(at.position.dx, at.position.dy)
      ..lineTo(back.dx - side.dx, back.dy - side.dy),
    _Ink.gold,
    width: 2.4,
  );
  ink.text(
    m.mode == ShapeMode.corners
        ? 'Weißer Punkt: Start. An jedem goldenen Punkt abbiegen.'
        : name,
    Offset(w / 2, h - 11),
    size: 11.5,
    color: _Ink.white.withOpacity(.86),
    maxWidth: w - 8,
  );
}
