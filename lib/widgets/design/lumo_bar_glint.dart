import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'lumo_motion.dart';

/// One highlight wanders over the filled part of a bar when its real
/// [value] (0–1) rises. The bar itself, its fill and its number stay the
/// caller's; nothing moves at rest, on the first build or with reduced
/// motion.
class LumoBarGlint extends StatefulWidget {
  const LumoBarGlint({
    super.key,
    required this.value,
    required this.child,
    this.reduceMotion = false,
    this.radius = 5,
  });

  final double value;
  final Widget child;
  final bool reduceMotion;
  final double radius;

  static const Duration duration = Duration(milliseconds: 1200);

  @override
  State<LumoBarGlint> createState() => _LumoBarGlintState();
}

class _LumoBarGlintState extends State<LumoBarGlint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: LumoBarGlint.duration,
    value: 1,
  );

  bool get _quiet => widget.reduceMotion || LumoMotion.reduced(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_quiet) _sweep.value = 1;
  }

  @override
  void didUpdateWidget(covariant LumoBarGlint oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_quiet) {
      _sweep.value = 1;
    } else if (widget.value > oldWidget.value) {
      _sweep.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        foregroundPainter: _BarGlintPainter(
          sweep: _sweep,
          value: widget.value.clamp(0.0, 1.0),
          radius: widget.radius,
        ),
        child: widget.child,
      );
}

class _BarGlintPainter extends CustomPainter {
  _BarGlintPainter({
    required this.sweep,
    required this.value,
    required this.radius,
  }) : super(repaint: sweep);

  final Animation<double> sweep;
  final double value;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final t = sweep.value;
    if (t <= 0 || t >= 1 || size.isEmpty || value <= 0) return;
    final strength = math.sin(math.pi * t);
    final bar =
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    // The whole bar lights up briefly, also for a very small fill.
    canvas.drawRRect(
      bar.inflate(1.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF53DDFD).withValues(alpha: .9 * strength)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 1 + 3 * strength),
    );
    final filled = size.width * value;
    const band = 22.0;
    final x = -band + (filled + band) * Curves.easeInOut.transform(t);
    canvas.save();
    canvas.clipRRect(bar);
    canvas.clipRect(Rect.fromLTWH(0, 0, filled, size.height));
    final rect = Rect.fromLTWH(x, 0, band, size.height);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(colors: [
          const Color(0x00FFFFFF),
          Colors.white.withValues(alpha: .9 * strength),
          const Color(0x00FFFFFF),
        ]).createShader(rect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BarGlintPainter oldDelegate) =>
      sweep != oldDelegate.sweep ||
      value != oldDelegate.value ||
      radius != oldDelegate.radius;
}
