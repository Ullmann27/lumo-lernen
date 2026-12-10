part of 'lumo_explain_holo.dart';

// ------------------------------------------------------------------ Mengen

/// Anordnung der Gegenstände. Wird für Höhe und Zeichnung gleich berechnet.
class _ObjectsLayout {
  _ObjectsLayout(this.model, this.width) {
    final trays = model.relation == ObjectsRelation.equalGroups ||
        model.relation == ObjectsRelation.share;
    var y = 0.0;
    if (!trays) {
      cell = ((width - 8) / 10.8).clamp(10.0, 26.0);
      for (var i = 0; i < model.groups.length; i++) {
        final g = model.groups[i];
        final count = math.min(g.count, 100);
        final rows = math.max(1, (count / 10).ceil());
        final sign = model.relation == ObjectsRelation.join && i > 0;
        if (sign) y += 4;
        blocks.add(_ObjectsBlock(g, i, Offset(sign ? cell : 0, y), 10, count,
            plus: sign));
        y += 16 + rows * cell + 8;
      }
      if (model.relation == ObjectsRelation.pairs) y += 12;
      height = math.max(48, y);
      return;
    }
    cell = (width / 22).clamp(9.0, 17.0);
    var groups = model.groups;
    if (model.relation == ObjectsRelation.share && groups.isNotEmpty) {
      final supply = groups.first;
      final count = math.min(supply.count, 100);
      final supplyCell = ((width - 8) / 10.8).clamp(9.0, 20.0);
      final rows = math.max(1, (count / 10).ceil());
      blocks.add(_ObjectsBlock(supply, 0, Offset.zero, 10, count,
          cell: supplyCell));
      y += 16 + rows * supplyCell + 10;
      groups = groups.sublist(1);
    }
    var x = 0.0, rowHeight = 0.0;
    for (var i = 0; i < groups.length; i++) {
      final g = groups[i];
      final count = math.min(g.count, 40);
      final shown = count == 0 ? 4 : count;
      final perRow = shown <= 5 ? shown : (shown / 2).ceil().clamp(3, 5);
      final rows = math.max(1, (shown / perRow).ceil());
      final w = perRow * cell + 12, h = rows * cell + 12;
      if (x + w > width && x > 0) {
        x = 0;
        y += rowHeight + 20;
        rowHeight = 0;
      }
      blocks.add(_ObjectsBlock(g, i + 1, Offset(x, y), perRow, count,
          tray: Size(w, h)));
      x += w + 8;
      rowHeight = math.max(rowHeight, h);
    }
    height = math.max(48, y + rowHeight + (groups.isEmpty ? 0 : 18));
  }

  final ObjectsModel model;
  final double width;
  late final double cell;
  late final double height;
  final blocks = <_ObjectsBlock>[];
}

class _ObjectsBlock {
  const _ObjectsBlock(this.group, this.index, this.origin, this.perRow,
      this.count,
      {this.tray, this.plus = false, this.cell});
  final ObjectGroup group;
  final int index, perRow, count;
  final Offset origin;
  final Size? tray;
  final bool plus;
  final double? cell;
}

void _paintObjects(_Ink ink, ObjectsModel m) {
  final layout = _ObjectsLayout(m, ink.size.width);
  final pairs = m.relation == ObjectsRelation.pairs;
  for (var b = 0; b < layout.blocks.length; b++) {
    final block = layout.blocks[b];
    final g = block.group;
    final cell = block.cell ?? layout.cell;
    final color = _groupColors[block.index % _groupColors.length];
    final build = ink.part(b, layout.blocks.length);
    if (block.tray case final tray?) {
      final rect = block.origin & tray;
      ink.tile(rect, color, opacity: .10, radius: 9);
      for (var i = 0; i < block.count; i++) {
        final c = rect.topLeft +
            Offset(6 + (i % block.perRow + .5) * cell,
                6 + (i ~/ block.perRow + .5) * cell);
        if (i / math.max(1, block.count) <= build) {
          _object(ink, g, c, cell, color);
        }
      }
      if (block.count == 0) {
        ink.text('?', rect.center,
            size: 15, color: _Ink.gold.withOpacity(.5 + .4 * ink.pulse),
            weight: FontWeight.w900);
      }
      if (g.label.isNotEmpty) {
        ink.text(g.label, Offset(rect.center.dx, rect.bottom + 9),
            size: 10.5, color: color, maxWidth: tray.width + 8);
      }
      continue;
    }
    final left = block.origin.dx;
    if (block.plus) {
      ink.text('+', Offset(cell * .45, block.origin.dy + 16 + cell / 2),
          size: 18, color: _Ink.gold, weight: FontWeight.w900);
    }
    if (g.label.isNotEmpty) {
      final size = ink.text(g.label, Offset.zero, size: 11.5, paint: false);
      ink.text(g.label,
          Offset(left + size.width / 2, block.origin.dy + 7),
          size: 11.5, color: color);
    }
    for (var i = 0; i < block.count; i++) {
      final column = i % block.perRow, row = i ~/ block.perRow;
      final c = Offset(
        left + (column + .5) * cell + (column >= 5 && !pairs ? cell * .5 : 0),
        block.origin.dy + 16 + (row + .5) * cell,
      );
      if (i / math.max(1, block.count) > build) continue;
      final gone = i >= block.count - g.crossed;
      _object(ink, g, c, cell, color, faded: gone);
      if (gone) {
        final r = cell * .34;
        final cross = Path()
          ..moveTo(c.dx - r, c.dy - r)
          ..lineTo(c.dx + r, c.dy + r)
          ..moveTo(c.dx + r, c.dy - r)
          ..lineTo(c.dx - r, c.dy + r);
        ink.stroke(cross, LumoHolo.rose, width: 2.2);
      }
    }
  }
  if (pairs && layout.blocks.isNotEmpty && layout.blocks.first.count >= 2) {
    // Ein Paar als Beispiel: „immer zwei zusammen“. Weiter paart das Kind.
    final block = layout.blocks.first;
    final cell = layout.cell;
    final rect = Rect.fromLTWH(block.origin.dx + 1, block.origin.dy + 17,
        cell * 2 - 2, cell - 2);
    ink.dashed(
      Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(cell / 2))),
      _Ink.gold.withOpacity(.6 + .4 * ink.pulse),
      width: 1.8,
      dash: 5,
      gap: 4,
    );
    ink.text('ein Paar', Offset(rect.center.dx, rect.bottom + 9),
        size: 10.5, color: _Ink.gold);
  }
}

void _object(_Ink ink, ObjectGroup g, Offset c, double cell, Color color,
    {bool faded = false}) {
  if (g.symbol.isEmpty) {
    ink.orb(c, cell * .36, faded ? color.withOpacity(.35) : color);
    return;
  }
  if (g.symbol == '€') {
    ink.canvas.drawCircle(c, cell * .42,
        Paint()..color = _Ink.gold.withOpacity(faded ? .25 : .9));
    ink.text('€', c,
        size: cell * .5, color: const Color(0xFF4A3200),
        weight: FontWeight.w900);
    return;
  }
  ink.text(g.symbol, c,
      size: cell * .78, color: Colors.white.withOpacity(faded ? .35 : 1));
}

// ----------------------------------------------------------- Streifenbild

String _amount(num? value, String unit) =>
    value == null ? '?' : '${_num(value)}${unit.isEmpty ? '' : ' $unit'}';

void _paintBar(_Ink ink, BarModel m) {
  final w = ink.size.width;
  var top = 4.0;
  final barWidth = (w - 8) * ink.t;
  if (m.whole case final whole?) {
    final brace = Path()
      ..moveTo(4, top + 26)
      ..lineTo(4, top + 18)
      ..lineTo(4 + barWidth, top + 18)
      ..lineTo(4 + barWidth, top + 26);
    ink.stroke(brace, whole.value == null ? _Ink.gold : ink.accent, width: 1.8);
    final label = whole.value == null
        ? '${whole.label}: ?'
        : whole.label == _amount(whole.value, m.unit) || whole.label.isEmpty
            ? _amount(whole.value, m.unit)
            : whole.label.contains(RegExp(r'\d'))
                ? whole.label
                : '${whole.label}: ${_amount(whole.value, m.unit)}';
    ink.text(label, Offset(w / 2, top + 7),
        size: 13,
        color: whole.value == null ? _Ink.gold : _Ink.white,
        maxWidth: w - 16);
    top += 32;
  }
  final values = [for (final p in m.parts) p.value];
  final known = values.whereType<num>().where((v) => v > 0).toList();
  final proportional =
      known.length == values.length && m.parts.length <= 5 && known.isNotEmpty;
  final total = proportional ? known.fold<num>(0, (a, b) => a + b) : 0;
  const minWidth = 46.0;
  final widths = <double>[
    for (final p in m.parts)
      proportional ? (w - 8) * (p.value! / total) : (w - 8) / m.parts.length,
  ];
  if (proportional) {
    // Kleine Teile bleiben lesbar; der Rest teilt sich den übrigen Platz.
    var short = 0.0, wide = 0.0;
    for (final v in widths) {
      if (v < minWidth) {
        short += minWidth - v;
      } else {
        wide += v - minWidth;
      }
    }
    if (short > 0 && wide > short) {
      for (var i = 0; i < widths.length; i++) {
        widths[i] = widths[i] < minWidth
            ? minWidth
            : widths[i] - (widths[i] - minWidth) / wide * short;
      }
    }
  }
  var x = 4.0;
  for (var i = 0; i < m.parts.length; i++) {
    final p = m.parts[i];
    final rect = Rect.fromLTWH(x + 1.5, top, widths[i] - 3, 38);
    x += widths[i];
    if (ink.part(i, m.parts.length) <= 0) continue;
    final color = _groupColors[i % _groupColors.length];
    final labelHasNumber = p.label.contains(RegExp(r'\d'));
    if (p.value == null) {
      ink.unknown(rect);
    } else {
      ink.tile(rect, color, opacity: .22);
      ink.text(labelHasNumber ? p.label : _amount(p.value, m.unit), rect.center,
          size: widths[i] < 60 ? 11 : 13, maxWidth: rect.width - 4);
    }
    if (p.label.isNotEmpty && p.label != '?' && !labelHasNumber) {
      ink.text(p.label, Offset(rect.center.dx, rect.bottom + 11),
          size: 10.5, color: color, maxWidth: widths[i] - 2);
    }
  }
}

// ------------------------------------------------------------ Zahlenstrahl

void _paintNumberLine(_Ink ink, NumberLineModel m) {
  final w = ink.size.width;
  const pad = 18.0;
  final y = m.jumps.isEmpty ? 40.0 : 72.0;
  final span = (m.to - m.from).abs() < 1e-9 ? 1 : (m.to - m.from);
  double x(num v) => pad + (v - m.from) / span * (w - 2 * pad);
  final end = pad + (w - 2 * pad) * ink.t;
  ink.line(Offset(pad - 8, y), Offset(end + 8, y), ink.accent, width: 2.4);
  if (ink.t > .95) {
    ink.stroke(
      Path()
        ..moveTo(w - pad + 2, y - 5)
        ..lineTo(w - pad + 9, y)
        ..lineTo(w - pad + 2, y + 5),
      ink.accent,
      width: 2.2,
    );
  }
  final count = m.step <= 0 ? 0 : ((m.to - m.from) / m.step).round();
  final stride = count <= 12 ? 1 : (count / 10).ceil();
  bool hidden(num v) => m.hidden.any((h) => (h - v).abs() < 1e-9);
  bool marked(num v) => m.marks.any((h) => (h - v).abs() < 1e-9);
  if (count <= 60) {
    for (var i = 0; i <= count; i++) {
      final v = m.from + m.step * i;
      final px = x(v);
      if (px > end + 1) break;
      final major = i % stride == 0;
      ink.line(Offset(px, y - (major ? 7 : 4)), Offset(px, y + (major ? 7 : 4)),
          ink.accent.withOpacity(major ? 1 : .6),
          width: 1.5, glow: false);
      if (hidden(v)) continue;
      if (major && !marked(v)) {
        ink.text(_num(v), Offset(px, y + 18),
            size: 11.5, color: _Ink.white.withOpacity(.85));
      }
    }
  } else {
    for (final v in [m.from, m.to]) {
      ink.text(_num(v), Offset(x(v), y + 18), size: 11.5);
    }
  }
  for (final v in m.marks) {
    if (hidden(v) || x(v) > end + 1) continue;
    ink.orb(Offset(x(v), y), 5.5, _Ink.gold);
    var crowded = false;
    if (count <= 60) {
      for (var i = 0; i <= count; i += stride) {
        final tick = m.from + m.step * i;
        if (!marked(tick) && (x(tick) - x(v)).abs() < 20) crowded = true;
      }
    }
    ink.text(_num(v), Offset(x(v), y + (crowded ? 34 : 19)),
        size: 13, color: _Ink.gold, weight: FontWeight.w900);
  }
  for (final v in m.hidden) {
    if (x(v) > end + 1) continue;
    ink.unknown(Rect.fromCenter(center: Offset(x(v), y + 20), width: 26, height: 22));
    ink.canvas.drawCircle(Offset(x(v), y), 4, Paint()..color = _Ink.gold);
  }
  for (var i = 0; i < m.jumps.length; i++) {
    final jump = m.jumps[i];
    final grow = ink.part(i, m.jumps.length);
    if (grow <= 0) continue;
    final a = x(jump.from), b = x(jump.to);
    final lift = (b - a).abs().clamp(26.0, 80.0) * .55;
    final arc = Path()
      ..moveTo(a, y - 6)
      ..quadraticBezierTo((a + b) / 2, y - 6 - lift * 2, b, y - 6);
    final metric = arc.computeMetrics().first;
    final color = _groupColors[(i + 2) % _groupColors.length];
    ink.stroke(metric.extractPath(0, metric.length * grow), color, width: 2);
    if (grow >= 1) {
      final tip = metric.getTangentForOffset(metric.length)!;
      final back = tip.position - tip.vector * 7;
      final side = Offset(-tip.vector.dy, tip.vector.dx) * 4;
      ink.stroke(
        Path()
          ..moveTo(back.dx + side.dx, back.dy + side.dy)
          ..lineTo(tip.position.dx, tip.position.dy)
          ..lineTo(back.dx - side.dx, back.dy - side.dy),
        color,
        width: 2,
      );
      if (jump.label.isNotEmpty) {
        ink.text(jump.label, Offset((a + b) / 2, y - 14 - lift),
            size: 12, color: color, weight: FontWeight.w900);
      }
    }
    if (ink.loop case final loop?) {
      final dot = metric.getTangentForOffset(
          metric.length * ((loop * 3 + i * .3) % 1))!;
      ink.orb(dot.position, 3.2, color);
    }
  }
}

// ------------------------------------------------------------ Stellenwerte

const _placeLetters = ['E', 'Z', 'H', 'T', 'ZT', 'HT', 'M'];
const _placeColors = [
  LumoHolo.gold,
  LumoHolo.cyan,
  LumoHolo.mint,
  LumoHolo.violet,
  LumoHolo.rose,
  LumoHolo.gold,
  LumoHolo.cyan,
];

void _paintPlaceValue(_Ink ink, PlaceValueModel m) {
  final digits = m.number.abs().toString();
  final n = digits.length.clamp(1, 7);
  final w = ink.size.width, h = ink.size.height;
  final columnWidth = (w / math.max(n, 2)).clamp(40.0, 96.0);
  final left = (w - columnWidth * n) / 2;
  final blocks = m.number.abs() <= 9999;
  for (var i = 0; i < n; i++) {
    final place = n - 1 - i;
    final digit = int.parse(digits[i]);
    final color = _placeColors[place];
    final rect = Rect.fromLTWH(left + i * columnWidth + 2, 0, columnWidth - 4, h);
    final focus = m.focus == _placeLetters[place];
    ink.tile(rect, color,
        opacity: focus ? .14 + .10 * ink.pulse : .05, radius: 10);
    ink.text(_placeLetters[place], Offset(rect.center.dx, 13),
        size: 14, color: color, weight: FontWeight.w900);
    final area = Rect.fromLTRB(rect.left + 5, 28, rect.right - 5, h - 6);
    if (!blocks) {
      ink.text('$digit', area.center, size: 30, weight: FontWeight.w900);
      continue;
    }
    final shown = (digit * ink.part(i, n)).round();
    switch (place) {
      case 0:
        _unitCubes(ink, area, shown, color);
      case 1:
        _rods(ink, area, shown, color);
      case 2:
        _plates(ink, area, shown, color);
      default:
        _bigCubes(ink, area, shown, color);
    }
  }
}

void _unitCubes(_Ink ink, Rect area, int count, Color color) {
  final s = math.min(area.width / 3.4, area.height / 3.4).clamp(6.0, 16.0);
  for (var i = 0; i < count; i++) {
    final c = Offset(area.center.dx + (i % 3 - 1) * s * 1.15,
        area.bottom - s * .7 - (i ~/ 3) * s * 1.15);
    ink.tile(Rect.fromCenter(center: c, width: s, height: s), color,
        opacity: .55, radius: 2.5);
  }
}

void _rods(_Ink ink, Rect area, int count, Color color) {
  // Auch neun Stangen bleiben in ihrer Spalte.
  final rod = math.min(math.min(area.width / 10.5, 7.0),
      area.width / (math.max(count, 1) * 1.45));
  final gap = rod * .45;
  final total = count * rod + math.max(0, count - 1) * gap;
  final height = area.height.clamp(40.0, 96.0);
  for (var i = 0; i < count; i++) {
    final x = area.center.dx - total / 2 + i * (rod + gap);
    final rect = Rect.fromLTWH(x, area.bottom - height, rod, height);
    ink.tile(rect, color, opacity: .5, radius: 2);
    final notch = Paint()
      ..color = const Color(0xFF061A3D).withOpacity(.55)
      ..strokeWidth = 1;
    for (var k = 1; k < 10; k++) {
      final y = rect.top + rect.height * k / 10;
      ink.canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), notch);
    }
  }
}

void _plates(_Ink ink, Rect area, int count, Color color) {
  final s = math.min(area.width / 3.3, area.height / 3.4).clamp(8.0, 24.0);
  for (var i = 0; i < count; i++) {
    final rect = Rect.fromCenter(
      center: Offset(area.center.dx + (i % 3 - 1) * s * 1.12,
          area.bottom - s * .6 - (i ~/ 3) * s * 1.12),
      width: s,
      height: s,
    );
    ink.tile(rect, color, opacity: .42, radius: 2.5);
    final grid = Paint()
      ..color = const Color(0xFF061A3D).withOpacity(.4)
      ..strokeWidth = .7;
    for (var k = 1; k < 5; k++) {
      final d = s * k / 5;
      ink.canvas.drawLine(
          rect.topLeft.translate(d, 0), rect.bottomLeft.translate(d, 0), grid);
      ink.canvas.drawLine(
          rect.topLeft.translate(0, d), rect.topRight.translate(0, d), grid);
    }
  }
}

void _bigCubes(_Ink ink, Rect area, int count, Color color) {
  final s = math.min(area.width / 3.6, area.height / 3.9).clamp(8.0, 22.0);
  for (var i = 0; i < count; i++) {
    final base = Offset(area.center.dx + (i % 3 - 1) * s * 1.2 - s / 2,
        area.bottom - s - (i ~/ 3) * s * 1.25);
    final front = base & Size(s, s);
    final d = s * .28;
    ink.fill(
      Path()
        ..moveTo(front.left, front.top)
        ..lineTo(front.left + d, front.top - d)
        ..lineTo(front.right + d, front.top - d)
        ..lineTo(front.right + d, front.bottom - d)
        ..lineTo(front.right, front.bottom)
        ..lineTo(front.right, front.top)
        ..close(),
      color.withOpacity(.32),
    );
    ink.tile(front, color, opacity: .6, radius: 2);
  }
}

// ------------------------------------------------------ Schriftlich rechnen

void _paintColumn(_Ink ink, ColumnModel m) {
  final w = ink.size.width;
  const cell = 26.0, rowHeight = 34.0;
  final stacked = m.op == '+' || m.op == '−' || m.op == '-';
  if (!stacked) {
    final line = '${m.rows.join(' ${m.op} ')} =';
    final size = ink.text(line, Offset.zero, size: 26, paint: false);
    final total = size.width + 12 + 52;
    final start = (w - total) / 2;
    ink.text(line, Offset(start + size.width / 2, 34),
        size: 26, weight: FontWeight.w900);
    ink.unknown(Rect.fromLTWH(start + size.width + 12, 16, 52, 36));
    ink.text(
      m.op == ':' ? 'Beginne links bei der ersten Ziffer.' : 'Stelle für Stelle, rechts beginnen.',
      Offset(w / 2, 78),
      size: 11.5,
      color: ink.accent,
      maxWidth: w - 12,
    );
    return;
  }
  // Stellengerecht: am Komma ausrichten, sonst rechtsbündig.
  String whole(String r) => r.split(',').first;
  String rest(String r) => r.contains(',') ? r.split(',').last : '';
  final wholeLength = m.rows.map((r) => whole(r).length).fold(0, math.max);
  final restLength = m.rows.map((r) => rest(r).length).fold(0, math.max);
  final columns = wholeLength + (restLength > 0 ? restLength + 1 : 0);
  final gridWidth = columns * cell;
  final left = (w - gridWidth) / 2 + cell * .5;
  double columnX(int index) => left + index * cell + cell / 2;
  // Aktive Spalte von rechts, ohne das Komma mitzuzählen.
  var active = columns - 1 - m.activeColumn;
  if (restLength > 0 && m.activeColumn >= restLength) active -= 1;
  if (active >= 0 && active < columns) {
    ink.tile(
      Rect.fromLTWH(columnX(active) - cell / 2 + 1, 2, cell - 2,
          (m.rows.length + 1) * rowHeight + 6),
      _Ink.gold,
      opacity: .08 + .10 * ink.pulse,
    );
  }
  for (var r = 0; r < m.rows.length; r++) {
    if (ink.part(r, m.rows.length + 1) <= 0) continue;
    final row = m.rows[r];
    final padded = whole(row).padLeft(wholeLength) +
        (restLength > 0 ? ',${rest(row).padRight(restLength)}' : '');
    final y = 4 + rowHeight * (r + .5);
    for (var i = 0; i < padded.length; i++) {
      if (padded[i] == ' ') continue;
      ink.text(padded[i], Offset(columnX(i), y),
          size: 24, weight: FontWeight.w800);
    }
    if (r == m.rows.length - 1) {
      ink.text(m.op, Offset(left - cell * .7, y),
          size: 24, color: _Ink.gold, weight: FontWeight.w900);
    }
  }
  final lineY = 6 + rowHeight * m.rows.length;
  ink.line(Offset(left - cell * 1.2, lineY),
      Offset(left + gridWidth * ink.t, lineY), ink.accent, width: 2.2);
  for (var i = 0; i < columns; i++) {
    final comma = restLength > 0 && i == wholeLength;
    final rect = Rect.fromCenter(
        center: Offset(columnX(i), lineY + rowHeight * .5 + 2),
        width: cell - 5,
        height: rowHeight - 8);
    if (comma) {
      ink.text(',', rect.center, size: 24, weight: FontWeight.w800);
    } else {
      ink.unknown(rect, mark: i == active ? '?' : '');
    }
  }
}

// ---------------------------------------------------------------------- Uhr

void _paintClock(_Ink ink, ClockModel m) {
  final c = ink.size.center(Offset.zero);
  final r = math.min(ink.size.width, ink.size.height) / 2 - 6;
  ink.canvas.drawCircle(c, r, Paint()..color = ink.accent.withOpacity(.07));
  ink.stroke(Path()..addOval(Rect.fromCircle(center: c, radius: r)), ink.accent,
      width: 2.4);
  for (var i = 0; i < 60; i++) {
    final a = i * math.pi / 30 - math.pi / 2;
    final dir = Offset(math.cos(a), math.sin(a));
    final major = i % 5 == 0;
    ink.line(c + dir * (r - (major ? 9 : 5)), c + dir * (r - 2),
        ink.accent.withOpacity(major ? 1 : .5),
        width: major ? 2 : 1, glow: false);
  }
  for (var i = 1; i <= 12; i++) {
    if (ink.part(i - 1, 12) <= 0) continue;
    final a = i * math.pi / 6 - math.pi / 2;
    ink.text('$i', c + Offset(math.cos(a), math.sin(a)) * (r - 20),
        size: r > 60 ? 13 : 11, color: _Ink.white.withOpacity(.92));
  }
  final minuteAngle = m.minute * math.pi / 30 - math.pi / 2;
  final hourAngle =
      ((m.hour % 12) + m.minute / 60) * math.pi / 6 - math.pi / 2;
  double strength(ClockFocus focus) =>
      m.focus == ClockFocus.both || m.focus == focus ? 1 : .38;
  final minuteEnd =
      c + Offset(math.cos(minuteAngle), math.sin(minuteAngle)) * (r - 26) * ink.t;
  final hourEnd =
      c + Offset(math.cos(hourAngle), math.sin(hourAngle)) * (r * .5) * ink.t;
  ink.line(c, minuteEnd,
      LumoHolo.cyan.withOpacity(strength(ClockFocus.minute)),
      width: 3, glow: m.focus != ClockFocus.hour);
  ink.line(c, hourEnd, _Ink.gold.withOpacity(strength(ClockFocus.hour)),
      width: 5.5, glow: m.focus != ClockFocus.minute);
  ink.canvas.drawCircle(c, 4.5, Paint()..color = _Ink.white);
  if (m.focus != ClockFocus.both) {
    final end = m.focus == ClockFocus.hour ? hourEnd : minuteEnd;
    ink.canvas.drawCircle(
      end,
      5 + 4 * ink.pulse,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = _Ink.white.withOpacity(.75),
    );
  }
}

// --------------------------------------------------------------------- Geld

String _money(int cents) {
  if (cents < 100) return '$cents ct';
  final euro = cents ~/ 100, rest = cents % 100;
  return rest == 0 ? '$euro €' : '$euro,${rest.toString().padLeft(2, '0')} €';
}

double _paintPiece(_Ink ink, int cents, Offset center, {double opacity = 1}) {
  if (cents >= 500) {
    final color = switch (cents) {
      500 => const Color(0xFF9DB8A6),
      1000 => const Color(0xFFE68C8C),
      2000 => const Color(0xFF7DB5F0),
      5000 => const Color(0xFFF0B46A),
      _ => const Color(0xFF8ED69A),
    };
    final rect = Rect.fromCenter(center: center, width: 66, height: 38);
    ink.tile(rect, color.withOpacity(opacity), opacity: .35 * opacity, radius: 5);
    ink.text(_money(cents), center,
        size: 14, color: _Ink.white.withOpacity(opacity),
        weight: FontWeight.w900);
    return 66;
  }
  final r = cents >= 100 ? 21.0 : cents >= 10 ? 18.0 : 15.0;
  final color = cents >= 100
      ? const Color(0xFFE6E2D3)
      : cents >= 10
          ? const Color(0xFFF2C65A)
          : const Color(0xFFD08A5B);
  ink.canvas.drawCircle(center, r, Paint()..color = color.withOpacity(.9 * opacity));
  if (cents >= 100) {
    ink.canvas.drawCircle(center, r * .68,
        Paint()..color = const Color(0xFFF2C65A).withOpacity(opacity));
  }
  ink.canvas.drawCircle(
    center,
    r,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = Colors.white.withOpacity(.8 * opacity),
  );
  ink.text(_money(cents), center,
      size: cents >= 100 ? 12 : 10.5,
      color: const Color(0xFF3A2600).withOpacity(opacity),
      weight: FontWeight.w900);
  return r * 2;
}

void _paintMoney(_Ink ink, MoneyModel m) {
  final w = ink.size.width;
  final y = m.targetCents == null ? ink.size.height / 2 : 34.0;
  final repeat = m.pieces.length == 1 && m.targetCents != null;
  final pieces = repeat
      ? [m.pieces.first, m.pieces.first, m.pieces.first]
      : m.pieces.take(8).toList();
  final widths = [for (final p in pieces) p >= 500 ? 66.0 : p >= 100 ? 42.0 : p >= 10 ? 36.0 : 30.0];
  final total = widths.fold<double>(0, (a, b) => a + b) +
      (pieces.length - 1) * 8 +
      (repeat || m.pieces.length > 8 ? 30 : 0);
  final fit = math.min(1.0, (w - 8) / total);
  ink.canvas.save();
  ink.canvas.translate(w / 2, y);
  ink.canvas.scale(fit);
  ink.canvas.translate(-w / 2, -y);
  var x = (w - total) / 2;
  for (var i = 0; i < pieces.length; i++) {
    final grow = ink.part(i, pieces.length);
    if (grow > 0) {
      _paintPiece(ink, pieces[i], Offset(x + widths[i] / 2, y),
          opacity: repeat && i > 0 ? .55 : 1);
    }
    x += widths[i] + 8;
  }
  if (repeat || m.pieces.length > 8) {
    ink.text('…', Offset(x + 10, y), size: 22, color: _Ink.gold);
  }
  ink.canvas.restore();
  if (m.targetCents case final target?) {
    final label = repeat
        ? 'immer dieselbe, bis ${_money(target)} voll sind'
        : 'Ziel: ${_money(target)}';
    final rect = Rect.fromCenter(
        center: Offset(w / 2, 82), width: math.min(w - 12, 260), height: 28);
    ink.tile(rect, _Ink.gold, opacity: .12);
    ink.text(label, rect.center,
        size: 12.5, color: _Ink.gold, maxWidth: rect.width - 10);
  }
}

// ------------------------------------------------------------------- Brüche

void _paintFraction(_Ink ink, FractionModel m) {
  final d = math.max(1, m.denominator);
  final filled = m.numerator + m.second;
  final wholes = math.max(1, (filled / d).ceil()).clamp(1, 3);
  final w = ink.size.width, h = ink.size.height;
  if (!m.pizza) {
    final cellWidth = ((w - 12) / d).clamp(8.0, 60.0);
    final left = (w - cellWidth * d) / 2;
    for (var i = 0; i < d; i++) {
      final rect = Rect.fromLTWH(left + i * cellWidth + 1, h / 2 - 22, cellWidth - 2, 44);
      final on = i < m.numerator, also = !on && i < filled;
      ink.tile(rect, on ? ink.accent : also ? LumoHolo.violet : _Ink.white,
          opacity: (on || also) && ink.part(i, d) > 0 ? .5 : .05, radius: 4);
    }
    return;
  }
  final r = math.min(h / 2 - 6, (w / wholes - 14) / 2);
  for (var p = 0; p < wholes; p++) {
    final c = Offset(w / 2 + (p - (wholes - 1) / 2) * (2 * r + 14), h / 2);
    final rect = Rect.fromCircle(center: c, radius: r);
    for (var i = 0; i < d; i++) {
      final index = p * d + i;
      final start = -math.pi / 2 + i * 2 * math.pi / d;
      final on = index < m.numerator, also = !on && index < filled;
      if ((on || also) && ink.part(index, math.max(1, filled)) > 0) {
        ink.canvas.drawArc(
          rect.deflate(2),
          start,
          2 * math.pi / d,
          true,
          Paint()
            ..color = (on ? ink.accent : LumoHolo.violet)
                .withOpacity(.50 + (also ? .15 * ink.pulse : 0)),
        );
      }
    }
    for (var i = 0; i < d * m.split; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / (d * m.split);
      final edge = c + Offset(math.cos(a), math.sin(a)) * r;
      if (d * m.split == 1) break;
      if (i % m.split == 0) {
        ink.line(c, edge, _Ink.white.withOpacity(.9), width: 1.6, glow: false);
      } else {
        ink.dashed(Path()..moveTo(c.dx, c.dy)..lineTo(edge.dx, edge.dy),
            _Ink.gold.withOpacity(.4 + .5 * ink.t), width: 1.3, dash: 4, gap: 4);
      }
    }
    ink.stroke(Path()..addOval(rect), ink.accent, width: 2.2);
  }
}

// ---------------------------------------------------------------- Vergleich

/// Zwei ganze Zahlen bis 999, davon mindestens eine mit Zehnern: Sie lassen
/// sich als Hunderterplatten, Zehnerstangen und Einerwürfel nebeneinanderlegen.
(int, int)? _compareBlocks(CompareModel m) {
  final digits = RegExp(r'^\d{1,3}$');
  final left = m.left.trim(), right = m.right.trim();
  if (!digits.hasMatch(left) || !digits.hasMatch(right)) return null;
  final l = int.parse(left), r = int.parse(right);
  return l < 10 && r < 10 ? null : (l, r);
}

void _paintCompare(_Ink ink, CompareModel m) {
  final w = ink.size.width, h = ink.size.height;
  final side = (w - 66) / 2;
  final leftRect = Rect.fromLTWH(2, 8, side, h - 34);
  final rightRect = Rect.fromLTWH(w - side - 2, 8, side, h - 34);
  double fit(String s) => s.length <= 4 ? 26 : s.length <= 8 ? 20 : 15;
  ink.tile(leftRect, LumoHolo.cyan, opacity: .14, radius: 12);
  ink.tile(rightRect, LumoHolo.mint, opacity: .14, radius: 12);
  final blocks = _compareBlocks(m);
  if (blocks == null) {
    ink.text(m.left, leftRect.center,
        size: fit(m.left), weight: FontWeight.w900, maxWidth: side - 8);
    ink.text(m.right, rightRect.center,
        size: fit(m.right), weight: FontWeight.w900, maxWidth: side - 8);
  } else {
    // Von links nach rechts gelegt: erst Hunderter, dann Zehner, dann Einer.
    // So sieht das Kind, warum die größte Stelle zuerst entscheidet. Beide
    // Seiten haben dieselben Spalten, auch wenn eine Zahl kürzer ist.
    final places = math.max(blocks.$1, blocks.$2) >= 100 ? 3 : 2;
    final shares = places == 3 ? const [.34, .40, .26] : const [.62, .38];
    for (final (i, rect, number) in [
      (0, leftRect, blocks.$1),
      (1, rightRect, blocks.$2),
    ]) {
      ink.text('$number', Offset(rect.center.dx, rect.top + 18),
          size: 24, weight: FontWeight.w900);
      final part = ink.part(i, 2);
      final inner = rect.width - 8;
      var x = rect.left + 4;
      for (var column = 0; column < places; column++) {
        final place = places - 1 - column;
        final width = inner * shares[column];
        final area = Rect.fromLTRB(
            x + 2, rect.top + 36, x + width - 2, rect.bottom - 22);
        x += width;
        final digit = switch (place) {
          2 => number ~/ 100,
          1 => number ~/ 10 % 10,
          _ => number % 10,
        };
        final shown = (digit * part).round();
        final color = _placeColors[place];
        switch (place) {
          case 2:
            _plates(ink, area, shown, color);
          case 1:
            _rods(ink, area, shown, color);
          default:
            _unitCubes(ink, area, shown, color);
        }
        ink.text(_placeLetters[place], Offset(area.center.dx, rect.bottom - 11),
            size: 12.5, color: color, weight: FontWeight.w900);
      }
    }
  }
  ink.unknown(Rect.fromCenter(
      center: Offset(w / 2, leftRect.center.dy), width: 44, height: 44));
  ink.text('<   =   >', Offset(w / 2, h - 11),
      size: 13, color: _Ink.gold.withOpacity(.55 + .4 * ink.pulse),
      weight: FontWeight.w900);
}

// -------------------------------------------------------------- Zahlenmauer

void _paintWall(_Ink ink, WallModel m) {
  final n = m.bottom.length;
  if (n == 0) return;
  final w = ink.size.width;
  final brick = math.min(84.0, (w - 8) / n);
  const brickHeight = 36.0;
  for (var row = 0; row < n; row++) {
    final count = n - row;
    final left = (w - count * brick) / 2;
    final y = ink.size.height - 6 - (row + 1) * (brickHeight + 4);
    if (ink.part(row, n) <= 0) continue;
    for (var i = 0; i < count; i++) {
      final rect = Rect.fromLTWH(left + i * brick + 2, y, brick - 4, brickHeight);
      final known = row == 0
          ? '${m.bottom[i]}'
          : row == n - 1 && m.top != null
              ? '${m.top}'
              : null;
      if (known == null) {
        ink.unknown(rect);
      } else {
        ink.tile(rect, row == 0 ? LumoHolo.cyan : LumoHolo.mint, opacity: .2);
        ink.text(known, rect.center, size: 18, weight: FontWeight.w900);
      }
    }
  }
}
