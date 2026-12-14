import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Offline-Kernbibliothek der Anruf-Tafel: selbst gezeichnete
/// Vektorgrafiken (keine Fremdassets). Jede Grafik gehört genau zu einer
/// Katalog-ID aus `LumoBoardMediaCatalog.core`.
abstract final class LumoBoardGraphics {
  static const ids = {
    'sachkunde.pflanze.keimung',
    'sachkunde.pflanze.teile',
    'sachkunde.baum.rosskastanie',
    'sachkunde.baum.apfelbaum',
    'sachkunde.baum.bluete_frucht',
    'sachkunde.baum.nadelbaum_zapfen',
  };

  static CustomPainter? painterFor(String mediaId, double t) => switch (mediaId) {
        'sachkunde.pflanze.keimung' => _Keimung(t),
        'sachkunde.pflanze.teile' => _Teile(t),
        'sachkunde.baum.rosskastanie' => _Rosskastanie(t),
        'sachkunde.baum.apfelbaum' => _Apfelbaum(t),
        'sachkunde.baum.bluete_frucht' => _BlueteFrucht(t),
        'sachkunde.baum.nadelbaum_zapfen' => _Nadelbaum(t),
        _ => null,
      };
}

const _soil = Color(0xFF6D4C41);
const _soilDark = Color(0xFF4E342E);
const _leaf = Color(0xFF66BB6A);
const _leafDark = Color(0xFF388E3C);
const _stem = Color(0xFF7CB342);
const _bark = Color(0xFF8D6E63);
const _seed = Color(0xFFA1887F);
const _chestnut = Color(0xFF6D3B1E);
const _root = Color(0xFFD7CCC8);
const _petal = Color(0xFFF8BBD0);
const _apple = Color(0xFFE53935);

abstract class _Base extends CustomPainter {
  _Base(this.t);

  /// Aufbau-Fortschritt 0…1 (Animation beim Einblenden).
  final double t;

  Paint fill(Color c) => Paint()..color = c;
  Paint stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;

  double phase(int i, int n) => ((t * n) - i).clamp(0.0, 1.0);

  @override
  bool shouldRepaint(covariant _Base old) =>
      old.t != t || old.runtimeType != runtimeType;
}

void _leafAt(Canvas c, Offset base, double len, double angle, Paint p) {
  c.save();
  c.translate(base.dx, base.dy);
  c.rotate(angle);
  final path = Path()
    ..moveTo(0, 0)
    ..quadraticBezierTo(len * .5, -len * .38, len, 0)
    ..quadraticBezierTo(len * .5, len * .38, 0, 0);
  c.drawPath(path, p);
  c.restore();
}

class _Keimung extends _Base {
  _Keimung(super.t);
  @override
  void paint(Canvas c, Size s) {
    final ground = s.height * .62;
    c.drawRect(Rect.fromLTWH(0, ground, s.width, s.height - ground), fill(_soil));
    c.drawLine(Offset(0, ground), Offset(s.width, ground), stroke(_soilDark, 2));
    final xs = [s.width * .14, s.width * .42, s.width * .72];
    // 1 Samen
    final p0 = phase(0, 3);
    c.drawOval(
        Rect.fromCenter(center: Offset(xs[0], ground + 18), width: 22 * p0, height: 14 * p0),
        fill(_seed));
    // 2 Samen mit Wurzel und Keimling
    final p1 = phase(1, 3);
    final seed1 = Offset(xs[1], ground + 14);
    c.drawOval(Rect.fromCenter(center: seed1, width: 20, height: 13), fill(_seed));
    c.drawPath(
        Path()
          ..moveTo(seed1.dx, seed1.dy + 5)
          ..quadraticBezierTo(seed1.dx + 6, seed1.dy + 18 * p1, seed1.dx - 2, seed1.dy + 30 * p1),
        stroke(_root, 3));
    c.drawLine(seed1, Offset(seed1.dx, seed1.dy - 34 * p1), stroke(_stem, 3));
    if (p1 > .6) {
      _leafAt(c, Offset(seed1.dx, ground - 18), 14, -math.pi / 5, fill(_leaf));
      _leafAt(c, Offset(seed1.dx, ground - 18), 14, -math.pi * 4 / 5, fill(_leaf));
    }
    // 3 junge Pflanze
    final p2 = phase(2, 3);
    final base = Offset(xs[2], ground);
    for (var i = -2; i <= 2; i++) {
      c.drawLine(base, Offset(base.dx + i * 7.0, base.dy + 26 * p2), stroke(_root, 2));
    }
    final top = Offset(base.dx, base.dy - 70 * p2);
    c.drawLine(base, top, stroke(_stem, 4));
    if (p2 > .3) {
      _leafAt(c, Offset(base.dx, base.dy - 30 * p2), 26 * p2, -math.pi / 6, fill(_leaf));
      _leafAt(c, Offset(base.dx, base.dy - 44 * p2), 26 * p2, -math.pi * 5 / 6, fill(_leafDark));
      _leafAt(c, top, 18 * p2, -math.pi / 3, fill(_leaf));
    }
    // Pfeile zwischen den Stadien
    final arrow = stroke(Colors.white70, 2);
    for (final x in [s.width * .28, s.width * .57]) {
      final y = s.height * .3;
      c.drawLine(Offset(x - 12, y), Offset(x + 12, y), arrow);
      c.drawLine(Offset(x + 12, y), Offset(x + 6, y - 5), arrow);
      c.drawLine(Offset(x + 12, y), Offset(x + 6, y + 5), arrow);
    }
  }
}

class _Teile extends _Base {
  _Teile(super.t);
  @override
  void paint(Canvas c, Size s) {
    final ground = s.height * .7;
    c.drawRect(Rect.fromLTWH(0, ground, s.width, s.height - ground), fill(_soil));
    final base = Offset(s.width / 2, ground);
    for (var i = -3; i <= 3; i++) {
      c.drawLine(base, Offset(base.dx + i * 9.0, base.dy + 30 * t), stroke(_root, 2));
    }
    final top = Offset(base.dx, s.height * .2);
    c.drawLine(base, Offset.lerp(base, top, t)!, stroke(_stem, 4));
    _leafAt(c, Offset(base.dx, ground - 30), 34 * t, -math.pi / 7, fill(_leaf));
    _leafAt(c, Offset(base.dx, ground - 52), 30 * t, -math.pi * 6 / 7, fill(_leafDark));
    if (t > .7) {
      for (var i = 0; i < 6; i++) {
        final a = i * math.pi / 3;
        c.drawCircle(top + Offset(math.cos(a), math.sin(a)) * 11, 8, fill(_petal));
      }
      c.drawCircle(top, 7, fill(const Color(0xFFFFD54F)));
    }
  }
}

class _Rosskastanie extends _Base {
  _Rosskastanie(super.t);
  @override
  void paint(Canvas c, Size s) {
    final center = Offset(s.width * .5, s.height * .52);
    final r = math.min(s.width, s.height) * .34;
    // Aufgeplatzte stachelige Kapsel (Frucht)
    final husk = fill(const Color(0xFF9CCC65));
    final spike = stroke(const Color(0xFF689F38), 2);
    for (final side in [-1.0, 1.0]) {
      final o = center + Offset(side * r * .55 * t, 0);
      final rect = Rect.fromCircle(center: o, radius: r * .9);
      c.drawArc(rect, side < 0 ? math.pi / 2 : -math.pi / 2, math.pi, true, husk);
      for (var i = 0; i < 9; i++) {
        final a = (side < 0 ? math.pi / 2 : -math.pi / 2) + (i + .5) * math.pi / 9;
        final p = o + Offset(math.cos(a), math.sin(a)) * r * .9;
        c.drawLine(p, o + Offset(math.cos(a), math.sin(a)) * r * 1.08, spike);
      }
    }
    // Glänzender brauner Samen mit hellem Nabelfleck
    final seedRect = Rect.fromCenter(center: center, width: r * 1.05, height: r * .95);
    c.drawOval(seedRect, fill(_chestnut));
    c.drawOval(
        Rect.fromCenter(center: center + Offset(0, r * .22), width: r * .55, height: r * .3),
        fill(const Color(0xFFD7CCC8)));
    c.drawOval(
        Rect.fromCenter(center: center + Offset(-r * .2, -r * .2), width: r * .25, height: r * .12),
        fill(Colors.white38));
  }
}

class _Apfelbaum extends _Base {
  _Apfelbaum(super.t);
  @override
  void paint(Canvas c, Size s) {
    final trunkTop = Offset(s.width / 2, s.height * .5);
    c.drawRect(Rect.fromLTRB(s.width / 2 - 8, trunkTop.dy, s.width / 2 + 8, s.height * .95),
        fill(_bark));
    final crown = fill(_leafDark);
    for (final o in const [Offset(0, -.18), Offset(-.2, -.05), Offset(.2, -.05), Offset(0, .05)]) {
      c.drawCircle(trunkTop + Offset(o.dx * s.width, o.dy * s.height), s.height * .22 * t, crown);
    }
    if (t > .6) {
      for (final o in const [Offset(-.18, -.1), Offset(.12, -.2), Offset(.2, .02), Offset(-.05, .02), Offset(.02, -.3)]) {
        final p = trunkTop + Offset(o.dx * s.width, o.dy * s.height);
        c.drawCircle(p, 7, fill(_apple));
        c.drawLine(p + const Offset(0, -6), p + const Offset(2, -10), stroke(_bark, 1.5));
      }
    }
  }
}

class _BlueteFrucht extends _Base {
  _BlueteFrucht(super.t);
  @override
  void paint(Canvas c, Size s) {
    final flower = Offset(s.width * .2, s.height * .5);
    for (var i = 0; i < 5; i++) {
      final a = i * 2 * math.pi / 5;
      c.drawCircle(flower + Offset(math.cos(a), math.sin(a)) * 14, 10, fill(_petal));
    }
    c.drawCircle(flower, 8, fill(const Color(0xFFFFD54F)));
    final p = phase(1, 2);
    final a1 = Offset(s.width * .38, s.height * .5), a2 = Offset(s.width * .58, s.height * .5);
    final arrow = stroke(Colors.white70, 2.5);
    c.drawLine(a1, Offset.lerp(a1, a2, p)!, arrow);
    if (p > .9) {
      c.drawLine(a2, a2 + const Offset(-7, -6), arrow);
      c.drawLine(a2, a2 + const Offset(-7, 6), arrow);
    }
    // Frucht im Schnitt mit Samen (Kerngehäuse)
    final fruit = Offset(s.width * .8, s.height * .52);
    final r = 26.0 * p;
    c.drawCircle(fruit, r, fill(_apple));
    c.drawCircle(fruit, r * .78, fill(const Color(0xFFFFF59D)));
    for (var i = 0; i < 5; i++) {
      final a = i * 2 * math.pi / 5;
      c.save();
      c.translate(fruit.dx + math.cos(a) * r * .3, fruit.dy + math.sin(a) * r * .3);
      c.rotate(a);
      c.drawOval(Rect.fromCenter(center: Offset.zero, width: 9 * p, height: 5 * p), fill(_chestnut));
      c.restore();
    }
  }
}

class _Nadelbaum extends _Base {
  _Nadelbaum(super.t);
  @override
  void paint(Canvas c, Size s) {
    final x = s.width * .35;
    c.drawRect(Rect.fromLTRB(x - 6, s.height * .75, x + 6, s.height * .95), fill(_bark));
    for (var i = 0; i < 3; i++) {
      final top = s.height * (.1 + i * .2);
      final w = s.width * (.16 + i * .08) * t;
      c.drawPath(
          Path()
            ..moveTo(x, top)
            ..lineTo(x - w, top + s.height * .3)
            ..lineTo(x + w, top + s.height * .3)
            ..close(),
          fill(const Color(0xFF2E7D32)));
    }
    if (t > .5) {
      // Zapfen mit Schuppen; Samen frei an den Schuppen
      final cone = Offset(s.width * .75, s.height * .55);
      c.drawOval(Rect.fromCenter(center: cone, width: 30, height: 52), fill(_bark));
      final scale = stroke(_soilDark, 1.5);
      for (var i = -2; i <= 2; i++) {
        c.drawArc(Rect.fromCenter(center: cone + Offset(0, i * 9.0), width: 26, height: 12), 0,
            math.pi, false, scale);
      }
      c.drawOval(Rect.fromCenter(center: cone + const Offset(24, 18), width: 10, height: 6), fill(_seed));
      c.drawLine(cone + const Offset(28, 18), cone + const Offset(40, 12), stroke(_root, 2));
    }
  }
}
