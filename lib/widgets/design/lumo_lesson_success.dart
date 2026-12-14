import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/lumo_visual_tokens.dart';
import 'lumo_motion.dart';

/// Lets a counter hop once when its real [value] rises.
///
/// Pure presentation: the number itself is the caller's text. Nothing moves
/// on the first build, when the value falls, or with reduced motion.
class LumoCountPop extends StatefulWidget {
  const LumoCountPop({super.key, required this.value, required this.child});

  final int value;
  final Widget child;

  static const Duration duration = Duration(milliseconds: 520);

  @override
  State<LumoCountPop> createState() => _LumoCountPopState();
}

class _LumoCountPopState extends State<LumoCountPop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: LumoCountPop.duration,
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (LumoMotion.reduced(context)) _pop.value = 1;
  }

  @override
  void didUpdateWidget(covariant LumoCountPop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (LumoMotion.reduced(context)) {
      _pop.value = 1;
    } else if (widget.value > oldWidget.value) {
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _pop,
        child: widget.child,
        builder: (context, child) => Transform.scale(
          // Up to 1.2 and back; at rest exactly 1.
          scale: 1 + .2 * math.sin(math.pi * _pop.value),
          child: child,
        ),
      );
}

/// Golden stars rise once over [child] when the real [count] rises.
///
/// The stars are painted above the task and never take part in hit testing
/// or layout, so no answer is delayed or covered for input. The widget only
/// mirrors a count the lesson has already saved; it awards nothing.
class LumoSuccessStars extends StatefulWidget {
  const LumoSuccessStars({
    super.key,
    required this.count,
    required this.child,
    this.reduceMotion = false,
  });

  final int count;
  final Widget child;
  final bool reduceMotion;

  static const Duration duration = Duration(milliseconds: 1100);

  @override
  State<LumoSuccessStars> createState() => _LumoSuccessStarsState();
}

class _LumoSuccessStarsState extends State<LumoSuccessStars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rise = AnimationController(
    vsync: this,
    duration: LumoSuccessStars.duration,
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (LumoMotion.reduced(context)) _rise.value = 1;
  }

  @override
  void didUpdateWidget(covariant LumoSuccessStars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion || LumoMotion.reduced(context)) {
      _rise.value = 1;
    } else if (widget.count > oldWidget.count) {
      _rise.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _rise.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        foregroundPainter: _SuccessStarsPainter(_rise),
        child: widget.child,
      );
}

class _SuccessStarsPainter extends CustomPainter {
  _SuccessStarsPainter(this.progress) : super(repaint: progress);

  final Animation<double> progress;

  static const _stars = 12;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1 || size.isEmpty) return;
    for (var i = 0; i < _stars; i++) {
      // Fixed, evenly mixed lanes: the same picture on every device.
      final lane = (i * 7 % _stars + .5) / _stars;
      final delay = (i % 4) * .07;
      final local = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final rise = Curves.easeOutCubic.transform(local);
      final sway = math.sin((local * 2 + i) * math.pi) * 10;
      final x = size.width * (.06 + .88 * lane) + sway;
      final y = size.height * (.9 - (.5 + .3 * (i % 3) / 2) * rise);
      // Bright at once, fully visible on the way up, fading at the top.
      final alpha = math.min(1.0, local * 6) *
          (1 - ((local - .68) / .32).clamp(0.0, 1.0));
      final radius = (11 + 6 * (i % 3)) * (.5 + .5 * math.min(1, local * 4));
      final center = Offset(x, y);
      canvas.drawCircle(
        center,
        radius * 1.5,
        Paint()
          ..color = LumoVisualTokens.gold.withValues(alpha: .38 * alpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      final star = _star(center, radius, local * math.pi * (i.isEven ? 1 : -1));
      canvas.drawPath(
        star,
        Paint()
          ..color = Color.lerp(Colors.white, LumoVisualTokens.gold, .82)!
              .withValues(alpha: alpha),
      );
      canvas.drawPath(
        star,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: .8 * alpha),
      );
    }
  }

  Path _star(Offset c, double r, double turn) {
    final path = Path();
    for (var p = 0; p < 10; p++) {
      final radius = p.isEven ? r : r * .46;
      final a = turn - math.pi / 2 + p * math.pi / 5;
      final point = c + Offset(math.cos(a), math.sin(a)) * radius;
      if (p == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(_SuccessStarsPainter oldDelegate) =>
      progress != oldDelegate.progress;
}
