import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../widgets/design/lumo_motion.dart';
import '../../widgets/design/lumo_task_motion.dart';

/// Brings the current, interactive task into its final place. A task instance
/// keeps its field, focus and animation state while its answers or layout change.
class LumoTaskEntrance extends StatefulWidget {
  const LumoTaskEntrance({
    super.key,
    required this.instanceId,
    required this.reduceMotion,
    required this.child,
  });

  final String instanceId;
  final bool reduceMotion;
  final Widget child;

  @override
  State<LumoTaskEntrance> createState() => _LumoTaskEntranceState();
}

class _LumoTaskEntranceState extends State<LumoTaskEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: LumoTaskMotion.item,
  );
  late final CurvedAnimation _progress =
      CurvedAnimation(parent: _controller, curve: LumoMotion.enter);
  late final Animation<Offset> _position = Tween<Offset>(
    begin: const Offset(.82, 0),
    end: Offset.zero,
  ).animate(_progress);
  String? _shownInstance;
  ScrollPosition? _scroll;
  bool _pending = false;
  bool _checkScheduled = false;

  // Help and progress cards can put the task below the fold. Spend its one
  // entrance when the child can actually see it.
  void _checkAfterLayout() {
    if (!_pending || _checkScheduled) return;
    _checkScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkScheduled = false;
      if (!mounted || !_pending) return;
      final box = context.findRenderObject() as RenderBox?;
      if (box == null || !box.hasSize) return;
      final viewport = RenderAbstractViewport.maybeOf(box);
      if (viewport != null) {
        final bounds = MatrixUtils.transformRect(
            box.getTransformTo(viewport), Offset.zero & box.size);
        final overlap = bounds.intersect(viewport.paintBounds);
        if (overlap.width <= 0 ||
            overlap.height < math.min(72.0, bounds.height)) return;
      }
      _pending = false;
      _controller.forward(from: 0);
    });
  }

  void _update() {
    final newInstance = _shownInstance != widget.instanceId;
    _shownInstance = widget.instanceId;
    if (widget.reduceMotion || LumoMotion.reduced(context)) {
      _pending = false;
      if (!_controller.isCompleted) _controller.value = 1;
    } else {
      if (newInstance) {
        _pending = true;
        _controller.value = 0;
      }
      _checkAfterLayout();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scroll = Scrollable.maybeOf(context)?.position;
    if (_scroll != scroll) {
      _scroll?.removeListener(_checkAfterLayout);
      _scroll = scroll;
      _scroll?.addListener(_checkAfterLayout);
    }
    _update();
  }

  @override
  void didUpdateWidget(covariant LumoTaskEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    _update();
  }

  @override
  void dispose() {
    _scroll?.removeListener(_checkAfterLayout);
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRect(
        child: SlideTransition(
          position: _position,
          textDirection: Directionality.of(context),
          child: widget.child,
        ),
      );
}
