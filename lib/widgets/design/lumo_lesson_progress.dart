import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/lumo_visual_tokens.dart';
import 'lumo_motion.dart';

/// A segmented light rail. Its value always comes from the lesson; the fill
/// transition and the glint that follows cannot award points or advance an
/// exercise.
///
/// When the real value rises, the rail fills from the old to the new value
/// and a single highlight then travels over the filled part while the newest
/// segment glows. Nothing loops; with reduced motion the rail simply shows
/// the value.
class LumoLessonProgress extends StatefulWidget {
  const LumoLessonProgress({
    super.key,
    required this.value,
    required this.totalTasks,
    this.reduceMotion = false,
  });

  final double value;
  final int totalTasks;
  final bool reduceMotion;

  /// Length of the highlight that follows a real increase.
  static const Duration glint = Duration(milliseconds: 1100);

  @override
  State<LumoLessonProgress> createState() => _LumoLessonProgressState();
}

class _LumoLessonProgressState extends State<LumoLessonProgress>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glint = AnimationController(
    vsync: this,
    duration: LumoLessonProgress.glint,
    value: 1,
  );

  bool get _quiet => widget.reduceMotion || LumoMotion.reduced(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_quiet) _glint.value = 1;
  }

  @override
  void didUpdateWidget(covariant LumoLessonProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_quiet) {
      _glint.value = 1;
    } else if (widget.value > oldWidget.value) {
      _glint.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _glint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final target = widget.value.clamp(0.0, 1.0);
    final quiet = _quiet;
    return Semantics(
      label: 'Lernfortschritt',
      value: '${(target * 100).round()} Prozent',
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          key: ValueKey(quiet),
          tween: Tween(end: target),
          duration: quiet ? Duration.zero : LumoMotion.value,
          curve: LumoMotion.enter,
          builder: (context, progress, _) => SizedBox(
            height: 14,
            width: double.infinity,
            child: CustomPaint(
              painter: _LessonRailPainter(
                value: progress,
                segments: widget.totalTasks.clamp(1, 12),
                glint: quiet ? null : _glint,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LessonRailPainter extends CustomPainter {
  _LessonRailPainter({
    required this.value,
    required this.segments,
    required this.glint,
  }) : super(repaint: glint);

  final double value;
  final int segments;

  /// 0 → 1 once after a real increase; null or 1 means at rest.
  final Animation<double>? glint;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    const gap = 3.0;
    final count = math.min(segments, math.max(1, (size.width / 12).floor()));
    final width = (size.width - gap * (count - 1)) / count;
    final t = glint?.value ?? 1.0;
    final moving = t > 0 && t < 1;
    // Rises quickly and fades out: the newest segment lights up once.
    final pulse = moving ? math.sin(math.pi * t) : 0.0;
    final head = (value * count).ceil() - 1;
    final filledWidth = size.width * value;
    final paint = Paint();
    for (var i = 0; i < count; i++) {
      final rect = Rect.fromLTWH(i * (width + gap), 0, width, size.height);
      final cell = RRect.fromRectAndRadius(rect, const Radius.circular(3));
      if (moving && i == head) {
        canvas.drawRRect(
          cell.inflate(1 + 2 * pulse),
          Paint()
            ..color = LumoVisualTokens.cyanBright.withValues(alpha: .7 * pulse)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2 + 5 * pulse),
        );
      }
      canvas.drawRRect(cell, paint..color = const Color(0xFF142F54));
      canvas.drawRRect(
        cell.deflate(.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0xFF315677),
      );
      final fill = (value * count - i).clamp(0.0, 1.0);
      if (fill <= 0) continue;
      canvas.save();
      canvas.clipRRect(cell);
      final filled = Rect.fromLTWH(rect.left, 0, width * fill, size.height);
      canvas.drawRect(
        filled,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFB8F6FF),
              LumoVisualTokens.cyan,
              Color(0xFF218FC6),
            ],
          ).createShader(rect),
      );
      canvas.drawLine(
        Offset(rect.left + 2, 2),
        Offset(filled.right, 2),
        Paint()
          ..color = const Color(0xBFFFFFFF)
          ..strokeWidth = 1,
      );
      if (moving) {
        // One slanted highlight wanders from the left edge to the fill head.
        const band = 26.0;
        final x = -band + (filledWidth + band) * Curves.easeInOut.transform(t);
        canvas.clipRect(filled);
        canvas.drawRect(
          Rect.fromLTWH(x, 0, band, size.height),
          Paint()
            ..shader = LinearGradient(
              colors: [
                const Color(0x00FFFFFF),
                Colors.white.withValues(alpha: .85 * pulse),
                const Color(0x00FFFFFF),
              ],
            ).createShader(Rect.fromLTWH(x, 0, band, size.height)),
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_LessonRailPainter oldDelegate) =>
      value != oldDelegate.value ||
      segments != oldDelegate.segments ||
      glint != oldDelegate.glint;
}
