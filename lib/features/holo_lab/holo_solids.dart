import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../widgets/holo/lumo_holo.dart';

/// Geometrischer Körper des Holo-Labors.
///
/// Die Zahlen folgen dem Volksschulstoff: Ecken, Kanten und Flächen. Runde
/// Körper nennen ihre runden Kanten und gewölbten Flächen ausdrücklich.
class HoloSolid {
  const HoloSolid({
    required this.id,
    required this.name,
    required this.withArticle,
    required this.vertices,
    required this.faces,
    required this.edges,
    required this.corners,
    required this.cornerCount,
    required this.edgeCount,
    required this.faceCount,
    required this.fact,
    this.rings = const [],
    this.round = false,
    this.sphere = false,
  });

  final String id;
  final String name;

  /// „der Würfel“, „die Pyramide“ …
  final String withArticle;

  /// Wen-Fall: nur „der“ ändert sich („Dreh den Würfel“).
  String get accusative => withArticle.startsWith('der ')
      ? 'den ${withArticle.substring(4)}'
      : withArticle;

  /// Modellkoordinaten (x rechts, y oben, z zum Betrachter).
  final List<List<double>> vertices;
  final List<List<int>> faces;
  final List<(int, int)> edges;

  /// Eckpunkte, die das Kind antippen kann.
  final List<int> corners;
  final int cornerCount;
  final int edgeCount;
  final int faceCount;
  final String fact;

  /// Geschlossene Linienzüge runder Kanten.
  final List<List<int>> rings;
  final bool round;
  final bool sphere;

  static final List<HoloSolid> all = [
    cube,
    cuboid,
    pyramid,
    prism,
    cylinder,
    cone,
    ball,
  ];

  static final cube = _box('wuerfel', 'Würfel', 'der Würfel', 1, 1, 1,
      'Alle sechs Flächen des Würfels sind gleich große Quadrate.');

  static final cuboid = _box('quader', 'Quader', 'der Quader', 1.45, .85, .95,
      'Beim Quader sind gegenüberliegende Flächen gleich groß.');

  static final pyramid = HoloSolid(
    id: 'pyramide',
    name: 'Pyramide',
    withArticle: 'die Pyramide',
    vertices: const [
      [-1.1, -.9, -1.1],
      [1.1, -.9, -1.1],
      [1.1, -.9, 1.1],
      [-1.1, -.9, 1.1],
      [0, 1.15, 0],
    ],
    faces: const [
      [0, 1, 2, 3],
      [0, 1, 4],
      [1, 2, 4],
      [2, 3, 4],
      [3, 0, 4],
    ],
    edges: const [
      (0, 1),
      (1, 2),
      (2, 3),
      (3, 0),
      (0, 4),
      (1, 4),
      (2, 4),
      (3, 4)
    ],
    corners: const [0, 1, 2, 3, 4],
    cornerCount: 5,
    edgeCount: 8,
    faceCount: 5,
    fact: 'Die Pyramide steht auf einem Quadrat. Vier Dreiecke treffen sich '
        'oben in der Spitze.',
  );

  static final prism = HoloSolid(
    id: 'prisma',
    name: 'Prisma',
    withArticle: 'das Dreiecksprisma',
    vertices: const [
      [-1.05, -.8, 1.2],
      [1.05, -.8, 1.2],
      [0, 1.0, 1.2],
      [-1.05, -.8, -1.2],
      [1.05, -.8, -1.2],
      [0, 1.0, -1.2],
    ],
    faces: const [
      [0, 1, 2],
      [3, 4, 5],
      [0, 1, 4, 3],
      [1, 2, 5, 4],
      [2, 0, 3, 5],
    ],
    edges: const [
      (0, 1),
      (1, 2),
      (2, 0),
      (3, 4),
      (4, 5),
      (5, 3),
      (0, 3),
      (1, 4),
      (2, 5),
    ],
    corners: const [0, 1, 2, 3, 4, 5],
    cornerCount: 6,
    edgeCount: 9,
    faceCount: 5,
    fact: 'Das Dreiecksprisma sieht aus wie ein Dach: zwei Dreiecke und '
        'drei Rechtecke.',
  );

  static final cylinder = _round('zylinder', 'Zylinder', 'der Zylinder',
      apex: false,
      fact: 'Der Zylinder hat keine Ecken. Er hat zwei runde Kanten und drei '
          'Flächen: zwei Kreise und den gewölbten Mantel. Auf der Seite '
          'rollt er geradeaus.');

  static final cone = _round('kegel', 'Kegel', 'der Kegel',
      apex: true,
      fact: 'Der Kegel hat eine Spitze und eine runde Kante. Er hat zwei '
          'Flächen: einen Kreis und den gewölbten Mantel. Er rollt im Kreis.');

  static final ball = HoloSolid(
    id: 'kugel',
    name: 'Kugel',
    withArticle: 'die Kugel',
    vertices: _sphereVertices(),
    faces: const [],
    edges: const [],
    corners: const [],
    cornerCount: 0,
    edgeCount: 0,
    faceCount: 1,
    fact: 'Die Kugel hat keine Ecken und keine Kanten. Sie hat eine einzige '
        'gewölbte Fläche und rollt in jede Richtung.',
    rings: _sphereRings(),
    round: true,
    sphere: true,
  );

  static HoloSolid _box(String id, String name, String withArticle, double x,
          double y, double z, String fact) =>
      HoloSolid(
        id: id,
        name: name,
        withArticle: withArticle,
        vertices: [
          [-x, -y, -z],
          [x, -y, -z],
          [x, y, -z],
          [-x, y, -z],
          [-x, -y, z],
          [x, -y, z],
          [x, y, z],
          [-x, y, z],
        ],
        faces: const [
          [0, 1, 2, 3],
          [4, 5, 6, 7],
          [0, 1, 5, 4],
          [2, 3, 7, 6],
          [1, 2, 6, 5],
          [0, 3, 7, 4],
        ],
        edges: const [
          (0, 1),
          (1, 2),
          (2, 3),
          (3, 0),
          (4, 5),
          (5, 6),
          (6, 7),
          (7, 4),
          (0, 4),
          (1, 5),
          (2, 6),
          (3, 7),
        ],
        corners: const [0, 1, 2, 3, 4, 5, 6, 7],
        cornerCount: 8,
        edgeCount: 12,
        faceCount: 6,
        fact: fact,
      );

  static const _segments = 28;

  static HoloSolid _round(String id, String name, String withArticle,
      {required bool apex, required String fact}) {
    final vertices = <List<double>>[];
    for (var i = 0; i < _segments; i++) {
      final a = i / _segments * math.pi * 2;
      vertices.add([math.cos(a) * 1.05, -1.05, math.sin(a) * 1.05]);
    }
    final bottom = [for (var i = 0; i < _segments; i++) i];
    if (apex) {
      vertices.add([0, 1.25, 0]);
      return HoloSolid(
        id: id,
        name: name,
        withArticle: withArticle,
        vertices: vertices,
        faces: [
          bottom,
          for (var i = 0; i < _segments; i++)
            [i, (i + 1) % _segments, _segments],
        ],
        edges: const [],
        corners: const [_segments],
        cornerCount: 1,
        edgeCount: 1,
        faceCount: 2,
        fact: fact,
        rings: [bottom],
        round: true,
      );
    }
    for (var i = 0; i < _segments; i++) {
      final a = i / _segments * math.pi * 2;
      vertices.add([math.cos(a) * 1.05, 1.05, math.sin(a) * 1.05]);
    }
    final top = [for (var i = 0; i < _segments; i++) _segments + i];
    return HoloSolid(
      id: id,
      name: name,
      withArticle: withArticle,
      vertices: vertices,
      faces: [
        bottom,
        top,
        for (var i = 0; i < _segments; i++)
          [
            i,
            (i + 1) % _segments,
            _segments + (i + 1) % _segments,
            _segments + i,
          ],
      ],
      edges: const [],
      corners: const [],
      cornerCount: 0,
      edgeCount: 2,
      faceCount: 3,
      fact: fact,
      rings: [bottom, top],
      round: true,
    );
  }

  static const _sphereSteps = 36;

  static List<List<double>> _sphereVertices() {
    final vertices = <List<double>>[];
    // Breitenkreise.
    for (final lat in const [-.62, -.32, 0.0, .32, .62]) {
      final y = math.sin(lat * math.pi / 2) * 1.2;
      final r = math.sqrt(math.max(0, 1.2 * 1.2 - y * y));
      for (var i = 0; i < _sphereSteps; i++) {
        final a = i / _sphereSteps * math.pi * 2;
        vertices.add([math.cos(a) * r, y, math.sin(a) * r]);
      }
    }
    // Längenkreise.
    for (var m = 0; m < 4; m++) {
      final turn = m / 4 * math.pi;
      for (var i = 0; i < _sphereSteps; i++) {
        final a = i / _sphereSteps * math.pi * 2;
        final x = math.cos(a) * 1.2;
        vertices
            .add([x * math.cos(turn), math.sin(a) * 1.2, x * math.sin(turn)]);
      }
    }
    return vertices;
  }

  static List<List<int>> _sphereRings() => [
        for (var ring = 0; ring < 9; ring++)
          [for (var i = 0; i < _sphereSteps; i++) ring * _sphereSteps + i],
      ];
}

/// Was die Projektion gerade vorzählt.
enum HoloCount { none, corners, edges, faces }

/// Zeichnet einen Körper als drehbares Hologramm.
class HoloSolidPainter extends CustomPainter {
  HoloSolidPainter({
    required this.solid,
    required this.yaw,
    required this.pitch,
    required this.accent,
    required this.counted,
    required this.counting,
    required this.progress,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final HoloSolid solid;
  final ValueNotifier<double> yaw;
  final ValueNotifier<double> pitch;
  final Color accent;

  /// Vom Kind angetippte Ecken in der Reihenfolge des Zählens.
  final List<int> counted;
  final HoloCount counting;

  /// 0…1: wie weit das Vorzählen gekommen ist.
  final Animation<double> progress;

  /// Bildschirmpunkte der antippbaren Ecken nach dem letzten Zeichnen.
  static List<Offset> project(
      HoloSolid solid, double yaw, double pitch, Size size) {
    final points = _transform(solid, yaw, pitch);
    return [for (final p in points) _screen(p, size)];
  }

  static List<List<double>> _transform(
      HoloSolid solid, double yaw, double pitch) {
    final cy = math.cos(yaw), sy = math.sin(yaw);
    final cp = math.cos(pitch), sp = math.sin(pitch);
    return [
      for (final v in solid.vertices)
        () {
          final x = v[0] * cy + v[2] * sy;
          final z0 = -v[0] * sy + v[2] * cy;
          final y = v[1] * cp - z0 * sp;
          final z = v[1] * sp + z0 * cp;
          return [x, y, z];
        }(),
    ];
  }

  static Offset _screen(List<double> p, Size size) {
    final scale = size.shortestSide * .27;
    final depth = 5.2 / (5.2 - p[2]);
    return Offset(
      size.width / 2 + p[0] * scale * depth,
      size.height * .5 - p[1] * scale * depth,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final world = _transform(solid, yaw.value, pitch.value);
    final screen = [for (final p in world) _screen(p, size)];
    final shown = progress.value;

    // Projektorscheibe und Lichtkegel unter dem Körper.
    final base = Offset(size.width / 2, size.height * .9);
    final rx = size.shortestSide * .36;
    final disc = Rect.fromCenter(center: base, width: rx * 2, height: rx * .44);
    canvas.drawPath(
      Path()
        ..moveTo(base.dx - rx * .8, base.dy)
        ..lineTo(base.dx - rx * 1.25, size.height * .1)
        ..lineTo(base.dx + rx * 1.25, size.height * .1)
        ..lineTo(base.dx + rx * .8, base.dy)
        ..close(),
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [accent.withOpacity(.20), accent.withOpacity(0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawOval(
      disc,
      Paint()
        ..shader = RadialGradient(
          colors: [accent.withOpacity(.5), accent.withOpacity(0)],
        ).createShader(disc),
    );
    canvas.drawOval(
      disc.deflate(rx * .1),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withOpacity(.7),
    );

    if (solid.sphere) {
      final centre = Offset(size.width / 2, size.height * .5);
      final radius = size.shortestSide * .27 * 1.2;
      final ball = Rect.fromCircle(center: centre, radius: radius * 1.02);
      canvas.drawCircle(
        centre,
        radius * 1.02,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.35, -.4),
            colors: [
              Colors.white.withOpacity(.30),
              accent.withOpacity(.20),
              accent.withOpacity(.06),
            ],
          ).createShader(ball),
      );
      if (counting == HoloCount.faces && shown > 0) {
        canvas.drawCircle(centre, radius * 1.02,
            Paint()..color = LumoHolo.gold.withOpacity(.30));
        _label(canvas, centre, '1', plate: true);
      }
    }

    // Flächen von hinten nach vorn.
    final order = [
      for (var i = 0; i < solid.faces.length; i++) i
    ]..sort((a, b) =>
        _depth(world, solid.faces[a]).compareTo(_depth(world, solid.faces[b])));
    final faceLit = counting == HoloCount.faces
        ? (shown * _countable(HoloCount.faces)).floor()
        : -1;
    for (final index in order) {
      final face = solid.faces[index];
      final path = Path()..addPolygon([for (final v in face) screen[v]], true);
      final facing = _facing(world, face);
      final group = _faceGroup(index);
      final lit = faceLit >= 0 && group < faceLit;
      canvas.drawPath(
        path,
        Paint()
          ..color = (lit ? LumoHolo.gold : accent)
              .withOpacity(lit ? .42 : (.07 + .17 * facing.abs())),
      );
    }

    // Kanten.
    final glow = Paint()
      ..blendMode = BlendMode.plus
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    void stroke(Offset a, Offset b, double z, {bool lit = false}) {
      final near = ((z + 1.6) / 3.2).clamp(0.0, 1.0);
      final colour = lit ? LumoHolo.gold : accent;
      canvas.drawLine(
          a,
          b,
          glow
            ..strokeWidth = lit ? 9 : 6
            ..color = colour.withOpacity(.10 + .16 * near));
      canvas.drawLine(
          a,
          b,
          glow
            ..strokeWidth = lit ? 3.4 : 2.2
            ..color = (lit ? LumoHolo.gold : Colors.white)
                .withOpacity(.35 + .6 * near));
    }

    final edgeLit = counting == HoloCount.edges
        ? (shown * _countable(HoloCount.edges)).floor()
        : -1;
    for (var i = 0; i < solid.edges.length; i++) {
      final (a, b) = solid.edges[i];
      stroke(screen[a], screen[b], (world[a][2] + world[b][2]) / 2,
          lit: i < edgeLit);
    }
    for (var r = 0; r < solid.rings.length; r++) {
      final ring = solid.rings[r];
      final lit = !solid.sphere && r < edgeLit;
      for (var i = 0; i < ring.length; i++) {
        final a = ring[i], b = ring[(i + 1) % ring.length];
        stroke(screen[a], screen[b], (world[a][2] + world[b][2]) / 2, lit: lit);
      }
    }
    // Mantellinien runder Körper am sichtbaren Rand.
    if (solid.round && !solid.sphere) {
      final bottom = solid.rings.first;
      var left = bottom.first, right = bottom.first;
      for (final v in bottom) {
        if (screen[v].dx < screen[left].dx) left = v;
        if (screen[v].dx > screen[right].dx) right = v;
      }
      if (solid.rings.length == 2) {
        final offset = solid.rings[1].first - bottom.first;
        stroke(screen[left], screen[left + offset], 0);
        stroke(screen[right], screen[right + offset], 0);
      } else {
        final apex = solid.corners.first;
        stroke(screen[left], screen[apex], 0);
        stroke(screen[right], screen[apex], 0);
      }
    }

    // Ecken.
    final cornerLit = counting == HoloCount.corners
        ? (shown * solid.corners.length).floor()
        : -1;
    for (var i = 0; i < solid.corners.length; i++) {
      final v = solid.corners[i];
      final at = screen[v];
      final number = counted.indexOf(v);
      final lit = number >= 0 || i < cornerLit;
      canvas.drawCircle(
        at,
        lit ? 15 : 9,
        Paint()
          ..blendMode = BlendMode.plus
          ..color = (lit ? LumoHolo.gold : accent).withOpacity(.32),
      );
      canvas.drawCircle(
        at,
        lit ? 8.5 : 4.5,
        Paint()..color = lit ? LumoHolo.gold : Colors.white,
      );
      if (lit) _label(canvas, at, '${number >= 0 ? number + 1 : i + 1}');
    }

    // Nummern beim Vorzählen von Flächen und Kanten.
    if (faceLit > 0) {
      final seen = <int>{};
      for (var index = 0; index < solid.faces.length; index++) {
        final group = _faceGroup(index);
        if (group >= faceLit || !seen.add(group)) continue;
        final face = solid.faces[index];
        var centre = Offset.zero;
        for (final v in face) {
          centre += screen[v];
        }
        _label(canvas, centre / face.length.toDouble(), '${group + 1}',
            plate: true);
      }
    }
    if (edgeLit > 0) {
      for (var i = 0; i < math.min(edgeLit, solid.edges.length); i++) {
        final (a, b) = solid.edges[i];
        _label(canvas, (screen[a] + screen[b]) / 2, '${i + 1}', plate: true);
      }
      if (!solid.sphere) {
        for (var r = 0; r < math.min(edgeLit, solid.rings.length); r++) {
          final ring = solid.rings[r];
          _label(canvas, screen[ring[ring.length ~/ 4]], '${r + 1}',
              plate: true);
        }
      }
    }
  }

  /// Wie viele Dinge beim Vorzählen nacheinander aufleuchten.
  int _countable(HoloCount kind) => switch (kind) {
        HoloCount.corners => solid.corners.length,
        HoloCount.edges => solid.edgeCount,
        HoloCount.faces => solid.faceCount,
        HoloCount.none => 0,
      };

  /// Bei runden Körpern bilden alle Mantelstücke gemeinsam eine Fläche.
  int _faceGroup(int index) {
    if (!solid.round) return index;
    final flat = solid.rings.length;
    return index < flat ? index : flat;
  }

  double _depth(List<List<double>> world, List<int> face) {
    var z = 0.0;
    for (final v in face) {
      z += world[v][2];
    }
    return z / face.length;
  }

  double _facing(List<List<double>> world, List<int> face) {
    final a = world[face[0]], b = world[face[1]], c = world[face[2]];
    final ux = b[0] - a[0], uy = b[1] - a[1];
    final vx = c[0] - a[0], vy = c[1] - a[1];
    final nz = ux * vy - uy * vx;
    return (nz / 2).clamp(-1.0, 1.0);
  }

  void _label(Canvas canvas, Offset at, String text, {bool plate = false}) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Nunito',
          fontSize: plate ? 15 : 12,
          fontWeight: FontWeight.w900,
          color: const Color(0xFF05163A),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    if (plate) {
      canvas.drawCircle(at, 13, Paint()..color = LumoHolo.gold);
    }
    painter.paint(canvas, at - Offset(painter.width / 2, painter.height / 2));
    painter.dispose();
  }

  @override
  bool shouldRepaint(covariant HoloSolidPainter oldDelegate) =>
      oldDelegate.solid != solid ||
      oldDelegate.accent != accent ||
      oldDelegate.counting != counting ||
      oldDelegate.counted.length != counted.length;
}
