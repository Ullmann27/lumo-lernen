import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/design/lumo_motion.dart';

/// Plays the start greeting once per app start.
///
/// The first home screen of a process gets a 0 → 1 run; every later one
/// (returning to Start, another profile) and reduced motion stand at 1, the
/// finished picture. The greeting only moves what is already there.
class LumoStartGreeting extends StatefulWidget {
  const LumoStartGreeting({
    super.key,
    required this.builder,
    this.reduceMotion = false,
    this.onWave,
    this.enabled = true,
  });

  final Widget Function(BuildContext context, Animation<double> greeting)
      builder;
  final bool enabled;
  final bool reduceMotion;

  /// Called once when Lumo has arrived, so he can wave.
  final VoidCallback? onWave;

  static const Duration duration = Duration(milliseconds: 2400);

  static bool _played = false;

  /// Whether this app start has already greeted.
  static bool get played => _played;

  /// Tests start like a fresh app start.
  @visibleForTesting
  static void resetForTest() => _played = false;

  @override
  State<LumoStartGreeting> createState() => _LumoStartGreetingState();
}

class _LumoStartGreetingState extends State<LumoStartGreeting>
    with SingleTickerProviderStateMixin {
  late final AnimationController _greeting = AnimationController(
    vsync: this,
    duration: LumoStartGreeting.duration,
    value: 1,
  );
  bool _decided = false;
  bool _waved = true;

  bool get _quiet => widget.reduceMotion || LumoMotion.reduced(context);

  void _onTick() {
    if (_waved || _greeting.value < .42) return;
    _waved = true;
    widget.onWave?.call();
  }

  @override
  void initState() {
    super.initState();
    _greeting.addListener(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startIfReady();
  }

  void _startIfReady() {
    if (!widget.enabled || _quiet) {
      // Reduced motion shows the finished greeting and uses up nothing.
      _greeting.value = 1;
      return;
    }
    if (_decided) return;
    _decided = true;
    if (LumoStartGreeting._played) return;
    LumoStartGreeting._played = true;
    _waved = false;
    _greeting.forward(from: 0);
  }

  @override
  void didUpdateWidget(covariant LumoStartGreeting oldWidget) {
    super.didUpdateWidget(oldWidget);
    _startIfReady();
  }

  @override
  void dispose() {
    _greeting.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _greeting);
}

/// The logo, navigation and kart use the same start clock.
class LumoGreetingScope extends InheritedWidget {
  const LumoGreetingScope({super.key, required this.progress, required super.child});
  final Animation<double> progress;

  static Animation<double>? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LumoGreetingScope>()?.progress;

  @override
  bool updateShouldNotify(LumoGreetingScope oldWidget) => progress != oldWidget.progress;
}

class LumoGreetingChrome extends StatelessWidget {
  const LumoGreetingChrome({super.key, required this.child, this.navigation = false});
  final Widget child;
  final bool navigation;

  @override
  Widget build(BuildContext context) {
    final progress = LumoGreetingScope.of(context);
    if (progress == null) return child;
    return AnimatedBuilder(
      animation: progress,
      child: child,
      builder: (context, child) {
        final t = progress.value;
        if (t >= 1) return child!;
        if (navigation) {
          return Transform.translate(
            offset: Offset(0, 30 * (1 - const Interval(.20, .76,
                curve: Curves.easeOutCubic).transform(t))),
            child: child,
          );
        }
        final glow = math.sin(t * math.pi);
        return DecoratedBox(
          decoration: BoxDecoration(gradient: RadialGradient(
            center: const Alignment(-.81, -.12), radius: .8,
            colors: [Color.fromRGBO(55, 210, 253, glow * .54), Colors.transparent],
          )),
          child: child,
        );
      },
    );
  }
}

/// A part of the greeting: fades in and springs up to its place within
/// [from]–[to] of the greeting. Layout and hit testing stay untouched.
class LumoGreetingPart extends StatelessWidget {
  const LumoGreetingPart({
    super.key,
    required this.greeting,
    required this.from,
    required this.to,
    required this.child,
    this.offset = const Offset(0, 14),
    this.fromScale = .8,
    this.alignment = Alignment.centerLeft,
    this.wipe = false,
  });

  final Animation<double> greeting;
  final double from;
  final double to;
  final Widget child;
  final Offset offset;
  final double fromScale;
  final Alignment alignment;

  /// Reveal from left to right, as if the words were being written.
  final bool wipe;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: greeting,
        child: child,
        builder: (context, child) {
          final t = ((greeting.value - from) / (to - from)).clamp(0.0, 1.0);
          if (t >= 1) return child!;
          final spring = Curves.easeOutBack.transform(t);
          Widget part = Opacity(
            opacity: wipe ? 1 : Curves.easeOut.transform(t),
            child: child,
          );
          if (wipe) {
            part = ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) => LinearGradient(
                colors: const [Colors.white, Colors.white, Color(0x00FFFFFF)],
                stops: [0, t, math.min(1, t + .12)],
              ).createShader(bounds),
              child: part,
            );
          }
          return Transform.translate(
            offset: offset * (1 - spring),
            transformHitTests: false,
            child: Transform.scale(
              scale: fromScale + (1 - fromScale) * spring,
              alignment: alignment,
              transformHitTests: false,
              child: part,
            ),
          );
        },
      );
}

/// Small four-pointed lights that twinkle over a scene, in the style of the
/// stars already in the night artwork. Painted only; with reduced motion
/// they stand still.
class LumoTwinkleField extends StatefulWidget {
  const LumoTwinkleField({
    super.key,
    this.reduceMotion = false,
    this.count = 14,
  });

  final bool reduceMotion;
  final int count;

  @override
  State<LumoTwinkleField> createState() => _LumoTwinkleFieldState();
}

class _LumoTwinkleFieldState extends State<LumoTwinkleField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  void _sync() {
    final quiet = widget.reduceMotion || LumoMotion.reduced(context);
    if (quiet) {
      _clock.stop();
      _clock.value = .3;
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant LumoTwinkleField oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _TwinklePainter(_clock, widget.count),
            size: Size.infinite,
          ),
        ),
      );
}

class _TwinklePainter extends CustomPainter {
  _TwinklePainter(this.clock, this.count) : super(repaint: clock);

  final Animation<double> clock;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    for (var i = 0; i < count; i++) {
      // Fixed places from a simple hash: the same sky on every device.
      final x = ((i * 0.618034 + .11) % 1) * size.width;
      final y = ((i * 0.381966 + .07) % 1) * size.height * .86;
      final phase = (clock.value * (1 + i % 3) + i * .173) % 1;
      final glow = .25 + .75 * (.5 + .5 * math.sin(phase * 2 * math.pi));
      final r = (4.5 + 5 * (i % 4) / 3) * (.7 + .3 * glow);
      final color = i % 5 == 0
          ? LumoVisualTokens.gold
          : i.isEven
              ? Colors.white
              : LumoVisualTokens.cyanBright;
      final c = Offset(x, y);
      canvas.drawCircle(
        c,
        r * 1.6,
        Paint()
          ..color = color.withValues(alpha: .28 * glow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      final path = Path()
        ..moveTo(c.dx, c.dy - r)
        ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
        ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
        ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r);
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: glow));
    }
  }

  @override
  bool shouldRepaint(_TwinklePainter oldDelegate) =>
      clock != oldDelegate.clock || count != oldDelegate.count;
}

/// A softly breathing light around the suggested next step. The halo is
/// painted outside the child; size, layout and taps are the child's own.
/// With reduced motion it is a steady, quiet glow.
class LumoPulseHalo extends StatefulWidget {
  const LumoPulseHalo({
    super.key,
    required this.child,
    this.color = LumoVisualTokens.gold,
    this.radius = 18,
    this.reduceMotion = false,
  });

  final Widget child;
  final Color color;
  final double radius;
  final bool reduceMotion;

  @override
  State<LumoPulseHalo> createState() => _LumoPulseHaloState();
}

class _LumoPulseHaloState extends State<LumoPulseHalo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );

  void _sync() {
    final quiet = widget.reduceMotion || LumoMotion.reduced(context);
    if (quiet) {
      _pulse.stop();
      _pulse.value = .35;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant LumoPulseHalo oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _HaloPainter(_pulse, widget.color, widget.radius),
        child: widget.child,
      );
}

class _HaloPainter extends CustomPainter {
  _HaloPainter(this.pulse, this.color, this.radius) : super(repaint: pulse);

  final Animation<double> pulse;
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = Curves.easeInOut.transform(pulse.value);
    final box =
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    canvas.drawRRect(
      box.inflate(2 + 4 * t),
      Paint()
        ..color = color.withValues(alpha: .28 + .42 * t)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 6 + 8 * t),
    );
    canvas.drawRRect(
      box.inflate(1.5 + 2.5 * t),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: .25 + .45 * t),
    );
  }

  @override
  bool shouldRepaint(_HaloPainter oldDelegate) =>
      pulse != oldDelegate.pulse ||
      color != oldDelegate.color ||
      radius != oldDelegate.radius;
}
