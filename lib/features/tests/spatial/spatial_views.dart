import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/holo/lumo_holo.dart';
import '../iq/iq_style.dart';
import 'spatial_model.dart';

/// Farbe und Symbol je Bereich.
({IconData icon, Color color}) spatialAreaStyle(SpatialArea area) =>
    switch (area) {
      SpatialArea.count => (icon: Icons.view_in_ar_rounded, color: LumoHolo.cyan),
      SpatialArea.views => (icon: Icons.visibility_rounded, color: LumoHolo.mint),
      SpatialArea.rotate => (icon: Icons.threed_rotation_rounded, color: LumoHolo.violet),
      SpatialArea.nets => (icon: Icons.grid_view_rounded, color: LumoHolo.gold),
      SpatialArea.mirror => (icon: Icons.flip_rounded, color: LumoHolo.rose),
      SpatialArea.memory => (icon: Icons.psychology_alt_rounded, color: LumoHolo.cyan),
    };

// ------------------------------------------------------------- Würfelbau

/// Zeichnet einen Würfelbau als Hologramm, schräg von vorne rechts oben.
///
/// Die Flächen sind deckend: Verdeckte Würfel bleiben wirklich verdeckt.
class VoxelHoloPainter extends CustomPainter {
  const VoxelHoloPainter({
    required this.build,
    required this.accent,
    this.marker,
    this.floor = true,
  });

  final VoxelBuild build;
  final Color accent;

  /// Pfeil mit der gefragten Blickrichtung.
  final SpatialView? marker;
  final bool floor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = build.width, d = build.depth;
    final h = math.max(build.maxHeight, 1);
    const ax = VoxelBuild.axisX, ay = VoxelBuild.axisY, az = VoxelBuild.axisZ;
    Offset raw(double x, double y, double z) => Offset(
          x * ax.$1 + y * ay.$1 + z * az.$1,
          x * ax.$2 + y * ay.$2 + z * az.$2,
        );
    final view = marker;
    final (Offset, Offset)? arrow = switch (view) {
      SpatialView.front => (raw(w / 2, d + 1.5, 0), raw(w / 2, d + .3, 0)),
      SpatialView.side => (raw(w + 1.5, d / 2, 0), raw(w + .3, d / 2, 0)),
      SpatialView.top => (
          raw(w / 2, d / 2, h + 1.5),
          raw(w / 2, d / 2, h + .3)
        ),
      null => null,
    };
    // Ausdehnung in Einheiten der Würfelkante.
    var bounds = Rect.fromPoints(raw(0, 0, 0), raw(0, 0, 0));
    for (final x in [0.0, w.toDouble()]) {
      for (final y in [0.0, d.toDouble()]) {
        for (final z in [0.0, h.toDouble()]) {
          final q = raw(x, y, z);
          bounds = bounds.expandToInclude(Rect.fromPoints(q, q));
        }
      }
    }
    if (arrow != null) {
      bounds = bounds
          .expandToInclude(Rect.fromCircle(
              center: arrow.$1 + (arrow.$1 - arrow.$2) * .3, radius: .55));
    }
    final unit = math.min(
      size.width * .92 / bounds.width,
      size.height * .9 / bounds.height,
    );
    final origin = Offset(
      size.width / 2 - bounds.center.dx * unit,
      size.height / 2 - bounds.center.dy * unit,
    );
    Offset p(double x, double y, double z) => origin + raw(x, y, z) * unit;

    if (floor) {
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = accent.withValues(alpha: .28);
      for (var x = 0; x <= w; x++) {
        canvas.drawLine(p(x.toDouble(), 0, 0), p(x.toDouble(), d.toDouble(), 0), line);
      }
      for (var y = 0; y <= d; y++) {
        canvas.drawLine(p(0, y.toDouble(), 0), p(w.toDouble(), y.toDouble(), 0), line);
      }
    }

    final topFill = Paint()..color = Color.lerp(accent, Colors.white, .42)!;
    final frontFill = Paint()
      ..color = Color.lerp(accent, const Color(0xFF06245A), .38)!;
    final sideFill = Paint()
      ..color = Color.lerp(accent, const Color(0xFF041A44), .66)!;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = math.max(1.2, unit * .045)
      ..color = const Color(0xFFEFFBFF);
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(3, unit * .12)
      ..color = accent.withValues(alpha: .35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

    Path quad(Offset a, Offset b, Offset c, Offset e) => Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(c.dx, c.dy)
      ..lineTo(e.dx, e.dy)
      ..close();

    // Von hinten nach vorne und von unten nach oben.
    for (var sum = 0; sum <= w + d - 2; sum++) {
      for (var y = 0; y < d; y++) {
        final x = sum - y;
        if (x < 0 || x >= w) continue;
        for (var z = 0; z < build.heights[y][x]; z++) {
          final x0 = x.toDouble(), y0 = y.toDouble(), z0 = z.toDouble();
          final faces = [
            (
              quad(p(x0, y0 + 1, z0 + 1), p(x0 + 1, y0 + 1, z0 + 1),
                  p(x0 + 1, y0 + 1, z0), p(x0, y0 + 1, z0)),
              frontFill
            ),
            (
              quad(p(x0 + 1, y0, z0 + 1), p(x0 + 1, y0 + 1, z0 + 1),
                  p(x0 + 1, y0 + 1, z0), p(x0 + 1, y0, z0)),
              sideFill
            ),
            (
              quad(p(x0, y0, z0 + 1), p(x0 + 1, y0, z0 + 1),
                  p(x0 + 1, y0 + 1, z0 + 1), p(x0, y0 + 1, z0 + 1)),
              topFill
            ),
          ];
          for (final (path, fill) in faces) {
            canvas.drawPath(path, glow);
            canvas.drawPath(path, fill);
            canvas.drawPath(path, edge);
          }
        }
      }
    }

    if (arrow != null) {
      _arrow(canvas, origin + arrow.$1 * unit, origin + arrow.$2 * unit, unit);
      final tail = arrow.$1 + (arrow.$1 - arrow.$2) * .3;
      _label(canvas, size, origin + tail * unit, switch (view!) {
        SpatialView.top => 'oben',
        SpatialView.front => 'vorne',
        SpatialView.side => 'rechts',
      });
    }
  }

  /// Beschriftung am Pfeilanfang, immer ganz im Bild.
  void _label(Canvas canvas, Size size, Offset at, String text) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: iqText(13.5, weight: FontWeight.w900, color: LumoHolo.gold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final x = (at.dx - painter.width / 2)
        .clamp(0.0, math.max(0.0, size.width - painter.width));
    final y = (at.dy - painter.height / 2)
        .clamp(0.0, math.max(0.0, size.height - painter.height));
    painter.paint(canvas, Offset(x.toDouble(), y.toDouble()));
  }

  void _arrow(Canvas canvas, Offset from, Offset to, double unit) {
    const gold = LumoHolo.gold;
    final shaft = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(3, unit * .14)
      ..color = gold;
    final dir = (to - from) / (to - from).distance;
    final normal = Offset(-dir.dy, dir.dx);
    final head = math.max(9.0, unit * .34);
    canvas.drawLine(from, to - dir * head * .6, shaft);
    canvas.drawPath(
      Path()
        ..moveTo(to.dx, to.dy)
        ..lineTo((to - dir * head + normal * head * .6).dx,
            (to - dir * head + normal * head * .6).dy)
        ..lineTo((to - dir * head - normal * head * .6).dx,
            (to - dir * head - normal * head * .6).dy)
        ..close(),
      Paint()..color = gold,
    );
  }

  @override
  bool shouldRepaint(VoxelHoloPainter old) =>
      old.build.key != build.key ||
      old.accent != accent ||
      old.marker != marker ||
      old.floor != floor;
}

// ----------------------------------------------------------------- Raster

/// Zeichnet ein flaches Raster (Ansicht oder Spiegelmuster).
class SpatialGridPainter extends CustomPainter {
  const SpatialGridPainter({
    required this.grid,
    required this.accent,
    this.frame = false,
  });

  final SpatialGrid grid;
  final Color accent;

  /// Alle Felder zeigen (Spiegelmuster) statt nur der gefüllten (Ansicht).
  final bool frame;

  @override
  void paint(Canvas canvas, Size size) {
    if (grid.rows == 0 || grid.cols == 0) return;
    final cell = math.min(size.width / grid.cols, size.height / grid.rows);
    final origin = Offset(
      (size.width - cell * grid.cols) / 2,
      (size.height - cell * grid.rows) / 2,
    );
    final empty = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: .28);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, cell * .05)
      ..color = const Color(0xFFEFFBFF);
    for (var r = 0; r < grid.rows; r++) {
      for (var c = 0; c < grid.cols; c++) {
        final rect = Rect.fromLTWH(
            origin.dx + c * cell, origin.dy + r * cell, cell, cell);
        final value = grid.cells[r][c];
        if (value == 0) {
          if (frame) canvas.drawRect(rect.deflate(.5), empty);
          continue;
        }
        final color = value == 2 ? LumoHolo.gold : accent;
        final inner = RRect.fromRectAndRadius(
            rect.deflate(cell * .05), Radius.circular(cell * .12));
        canvas.drawRRect(
            inner, Paint()..color = Color.lerp(color, Colors.white, .2)!);
        canvas.drawRRect(inner, edge);
      }
    }
  }

  @override
  bool shouldRepaint(SpatialGridPainter old) =>
      old.grid.key != grid.key || old.accent != accent || old.frame != frame;
}

// ------------------------------------------------------------------- Netz

/// Zeichnet eine Fläche aus Quadraten (mögliches Würfelnetz).
class SpatialNetPainter extends CustomPainter {
  const SpatialNetPainter({required this.net, required this.accent});

  final SpatialNet net;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = math.min(size.width / net.width, size.height / net.height);
    final origin = Offset(
      (size.width - cell * net.width) / 2,
      (size.height - cell * net.height) / 2,
    );
    final fill = Paint()..color = Color.lerp(accent, const Color(0xFF06245A), .25)!;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.4, cell * .06)
      ..color = const Color(0xFFEFFBFF);
    for (final (x, y) in net.cells) {
      final rect =
          Rect.fromLTWH(origin.dx + x * cell, origin.dy + y * cell, cell, cell);
      canvas.drawRect(rect, fill);
      canvas.drawRect(rect, edge);
    }
  }

  @override
  bool shouldRepaint(SpatialNetPainter old) =>
      old.net.key != net.key || old.accent != accent;
}

// ------------------------------------------------------------ Hologramm

/// Die Holo-Bühne über einer Aufgabe: zeigt den Bau, das Spiegelmuster oder
/// den Würfel, zu dem ein Netz gefaltet werden soll.
class SpatialHoloStem extends StatelessWidget {
  const SpatialHoloStem({
    super.key,
    required this.puzzle,
    this.reduceMotion = false,
    this.covered = false,
    this.height = 220,
  });

  final SpatialPuzzle puzzle;
  final bool reduceMotion;

  /// Gedächtnis-Aufgabe nach dem Einprägen: Der Bau ist verdeckt.
  final bool covered;
  final double height;

  @override
  Widget build(BuildContext context) {
    final style = spatialAreaStyle(puzzle.area);
    return LumoHoloStage(
      accent: style.color,
      flyInId: '${puzzle.id}-$covered',
      reduceMotion: reduceMotion,
      tilt: false,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xE6082A62), Color(0xF0041A44)],
          ),
        ),
        padding: const EdgeInsets.all(12),
        child: Semantics(
          image: true,
          label: _semantics,
          child: ExcludeSemantics(child: _content(style.color)),
        ),
      ),
    );
  }

  String get _semantics {
    if (covered) return 'Der Bau ist jetzt verdeckt.';
    final build = puzzle.build;
    if (build != null) {
      return 'Hologramm: ein Bau aus Würfeln, '
          '${build.width} breit, ${build.depth} tief, '
          'höchstens ${build.maxHeight} hoch.';
    }
    if (puzzle.pattern != null) {
      return 'Hologramm: ein Muster neben einem Spiegel.';
    }
    return 'Hologramm: ein Würfel.';
  }

  Widget _content(Color accent) {
    if (covered) {
      return Center(
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.visibility_off_rounded, color: accent, size: 36),
          const SizedBox(width: 10),
          Flexible(
            child: Text('Der Bau ist verdeckt.',
                style: iqText(16, color: const Color(0xFFDCE8F8))),
          ),
        ]),
      );
    }
    final build = puzzle.build;
    if (build != null) {
      // Eigene Ebene: Das Dauerlicht der Holo-Bühne läuft darüber, ohne dass
      // der Bau in jedem Bild neu gezeichnet werden muss.
      return RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: VoxelHoloPainter(
              build: build, accent: accent, marker: puzzle.view),
        ),
      );
    }
    final pattern = puzzle.pattern;
    if (pattern != null) return _MirrorStem(puzzle: puzzle, accent: accent);
    return const _CubeStem();
  }
}

/// Muster, Spiegel und leeres Feld mit Fragezeichen.
class _MirrorStem extends StatelessWidget {
  const _MirrorStem({required this.puzzle, required this.accent});

  final SpatialPuzzle puzzle;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final below = puzzle.mirrorBelow;
    final pattern = AspectRatio(
      aspectRatio: 1,
      child: CustomPaint(
        painter: SpatialGridPainter(
            grid: puzzle.pattern!, accent: accent, frame: true),
      ),
    );
    final unknown = AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white.withValues(alpha: .4)),
          color: Colors.white.withValues(alpha: .05),
        ),
        child: Center(
          child: Text('?',
              style: iqText(44, weight: FontWeight.w900, color: LumoHolo.gold)),
        ),
      ),
    );
    final mirror = Container(
      width: below ? null : 5,
      height: below ? 5 : null,
      margin: below
          ? const EdgeInsets.symmetric(vertical: 6)
          : const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        color: LumoHolo.gold,
        boxShadow: iqGlow(LumoHolo.gold, alpha: .7, blur: 12),
      ),
    );
    final label = Text('Spiegel',
        style: iqText(12.5, weight: FontWeight.w900, color: LumoHolo.gold));
    if (below) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AspectRatio(
            aspectRatio: .5,
            child: Column(children: [
              Expanded(child: pattern),
              mirror,
              Expanded(child: unknown),
            ]),
          ),
          const SizedBox(width: 10),
          label,
        ],
      );
    }
    return Column(
      children: [
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(child: pattern),
              mirror,
              Flexible(child: unknown),
            ],
          ),
        ),
        const SizedBox(height: 4),
        label,
      ],
    );
  }
}

/// Der Würfel, zu dem ein Netz gefaltet werden soll.
class _CubeStem extends StatelessWidget {
  const _CubeStem();

  static final _cube = VoxelBuild(const [
    [1]
  ]);

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            flex: 5,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: CustomPaint(
                size: Size.infinite,
                painter: VoxelHoloPainter(
                    build: _cube, accent: LumoHolo.gold, floor: false),
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: Text(
              'Ein Würfel hat 6 gleiche Flächen.',
              style: iqText(16, color: const Color(0xFFDCE8F8), height: 1.3),
            ),
          ),
        ],
      );
}

// --------------------------------------------------------------- Antwort

/// Eine Antwortkarte mit Bild oder Zahl.
class SpatialOptionCard extends StatelessWidget {
  const SpatialOptionCard({
    super.key,
    required this.index,
    required this.option,
    required this.accent,
    required this.selected,
    required this.onTap,
    this.frame = false,
  });

  final int index;
  final SpatialOption option;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  /// Raster mit allen Feldern zeichnen (Spiegeln).
  final bool frame;

  String get _letter => String.fromCharCode(65 + index);

  @override
  Widget build(BuildContext context) {
    final number = option.number;
    final Widget picture;
    if (number != null) {
      picture = Center(
        child: Text('$number', style: iqText(38, weight: FontWeight.w900)),
      );
    } else if (option.build != null) {
      picture = CustomPaint(
        size: Size.infinite,
        painter: VoxelHoloPainter(
            build: option.build!, accent: accent, floor: false),
      );
    } else if (option.grid != null) {
      picture = CustomPaint(
        size: Size.infinite,
        painter: SpatialGridPainter(
            grid: option.grid!, accent: accent, frame: frame),
      );
    } else {
      picture = CustomPaint(
        size: Size.infinite,
        painter: SpatialNetPainter(net: option.net!, accent: accent),
      );
    }
    return Semantics(
      button: true,
      selected: selected,
      label: number == null ? 'Bild $_letter' : 'Antwort $_letter: $number',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          constraints: const BoxConstraints(minHeight: 56, minWidth: 56),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: selected
                ? const Color(0xF01B4A8F)
                : LumoVisualTokens.navigation.withValues(alpha: .82),
            border: Border.all(
              color: selected ? LumoHolo.gold : accent.withValues(alpha: .45),
              width: selected ? 3 : 1.2,
            ),
            boxShadow: selected ? iqGlow(LumoHolo.gold, alpha: .45) : null,
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                      12, number == null ? 26 : 8, 12, number == null ? 10 : 8),
                  // Das Bild bleibt stehen, wenn nur der Rahmen der Karte
                  // beim Auswählen wechselt.
                  child: RepaintBoundary(child: picture),
                ),
              ),
              Positioned(
                left: 8,
                top: 6,
                child: Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected
                        ? LumoHolo.gold
                        : Colors.white.withValues(alpha: .16),
                  ),
                  child: selected
                      ? const Icon(Icons.check_rounded,
                          size: 18, color: LumoVisualTokens.night)
                      : Text(_letter,
                          style: iqText(13.5, weight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
