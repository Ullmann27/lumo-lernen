import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Geometry is measured after layout. The visual pointer always ends on the
/// actual selected glyph, including when a tablet reflows or its board scrolls.
class LumoBoardAim {
  const LumoBoardAim(this.origin, this.target);

  final Offset origin, target;
  bool get pointsRight => target.dx >= origin.dx;
  double get pitch => math.atan2(
      target.dy - origin.dy, math.max(1.0, (target.dx - origin.dx).abs()));

  @override
  bool operator ==(Object other) =>
      other is LumoBoardAim && origin == other.origin && target == other.target;

  @override
  int get hashCode => Object.hash(origin, target);
}

class LumoBoardPointing extends StatefulWidget {
  const LumoBoardPointing(
      {super.key,
      required this.quiet,
      required this.child,
      this.drawGuideLine = true});
  final bool quiet, drawGuideLine;
  final Widget child;

  @override
  State<LumoBoardPointing> createState() => _LumoBoardPointingState();
}

class _LumoBoardPointingState extends State<LumoBoardPointing> {
  final _stage = GlobalKey(), _origin = GlobalKey(), _target = GlobalKey();
  final _aim = ValueNotifier<LumoBoardAim?>(null);
  (int, int)? _targetCharacters;
  bool _queued = false;

  RenderBox? _box(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    return box is RenderBox && box.attached && box.hasSize ? box : null;
  }

  void _schedule() {
    if (_queued) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (!mounted) return;
      final stage = _box(_stage), actor = _box(_origin), item = _box(_target);
      if (stage == null || actor == null || item == null) {
        _aim.value = null;
        return;
      }
      var selected = item.size.center(Offset.zero);
      final range = _targetCharacters;
      if (item is RenderParagraph && range != null) {
        final boxes = item.getBoxesForSelection(
            TextSelection(baseOffset: range.$1, extentOffset: range.$2));
        if (boxes.isNotEmpty) {
          selected = boxes
              .map((box) => box.toRect())
              .reduce((a, b) => a.expandToInclude(b))
              .center;
        }
      }
      final target = stage.globalToLocal(item.localToGlobal(selected));
      final actorCenter = stage
          .globalToLocal(actor.localToGlobal(actor.size.center(Offset.zero)));
      final right = target.dx >= actorCenter.dx;
      final hand = stage.globalToLocal(actor.localToGlobal(Offset(
        actor.size.width * (right ? .63 : .20),
        actor.size.height * .45,
      )));
      final inside = (Offset.zero & stage.size).contains(target) &&
          (Offset.zero & stage.size).contains(hand);
      _aim.value = inside && hand.isFinite && target.isFinite
          ? LumoBoardAim(hand, target)
          : null;
    });
  }

  @override
  void dispose() {
    _aim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, __) {
        _schedule();
        return _PointingScope(
          owner: this,
          child: NotificationListener<ScrollNotification>(
            onNotification: (_) {
              _schedule();
              return false;
            },
            child: Stack(key: _stage, children: [
              widget.child,
              if (!widget.quiet)
                Positioned.fill(
                    child: IgnorePointer(
                        child: CustomPaint(
                  painter: LumoBoardPointerPainter(_aim,
                      drawGuideLine: widget.drawGuideLine),
                ))),
            ]),
          ),
        );
      });
}

class _PointingScope extends InheritedWidget {
  const _PointingScope({required this.owner, required super.child});
  final _LumoBoardPointingState owner;

  static _LumoBoardPointingState? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PointingScope>()?.owner;

  @override
  bool updateShouldNotify(_PointingScope oldWidget) =>
      !identical(owner, oldWidget.owner);
}

class LumoBoardPointerOrigin extends StatelessWidget {
  const LumoBoardPointerOrigin({super.key, required this.builder});
  final Widget Function(LumoBoardAim?) builder;

  @override
  Widget build(BuildContext context) {
    final owner = _PointingScope.of(context);
    if (owner == null) return builder(null);
    owner._schedule();
    return KeyedSubtree(
        key: owner._origin,
        child: ValueListenableBuilder<LumoBoardAim?>(
          valueListenable: owner._aim,
          builder: (_, aim, __) => builder(aim),
        ));
  }
}

class LumoBoardPointerTarget extends StatelessWidget {
  const LumoBoardPointerTarget(
      {super.key, required this.child, this.characters});
  final Widget child;
  final (int, int)? characters;

  @override
  Widget build(BuildContext context) {
    final owner = _PointingScope.of(context);
    if (owner == null) return child;
    owner._targetCharacters = characters;
    owner._schedule();
    return KeyedSubtree(key: owner._target, child: child);
  }
}

class LumoBoardPointerPainter extends CustomPainter {
  LumoBoardPointerPainter(this.aim, {this.drawGuideLine = true})
      : super(repaint: aim);
  final bool drawGuideLine;
  final ValueListenable<LumoBoardAim?> aim;

  @override
  void paint(Canvas canvas, Size size) {
    final ray = aim.value;
    if (ray == null || (ray.target - ray.origin).distance < 12) return;
    final path = Paint()
      ..strokeWidth = 2.3
      ..strokeCap = StrokeCap.round
      ..shader =
          const LinearGradient(colors: [Color(0x997DFAE6), Color(0xEEFFE09A)])
              .createShader(Rect.fromPoints(ray.origin, ray.target).inflate(1));
    if (drawGuideLine) canvas.drawLine(ray.origin, ray.target, path);
    canvas.drawCircle(
        ray.target,
        4,
        Paint()
          ..color = const Color(0xFFFFDA85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6);
  }

  @override
  bool shouldRepaint(LumoBoardPointerPainter oldDelegate) =>
      oldDelegate.aim != aim || oldDelegate.drawGuideLine != drawGuideLine;
}
