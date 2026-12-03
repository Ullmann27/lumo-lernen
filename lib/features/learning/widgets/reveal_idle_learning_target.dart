import 'package:flutter/widgets.dart';

/// A one-shot reveal requested by a lesson must yield to a drag or fling,
/// including one in an enclosing viewport on a narrow phone.
Future<void> revealIdleLearningTarget(
  BuildContext target, {
  double alignment = 0,
  Duration duration = Duration.zero,
  Curve curve = Curves.ease,
  ScrollPositionAlignmentPolicy alignmentPolicy =
      ScrollPositionAlignmentPolicy.explicit,
}) async {
  var scrollable = Scrollable.maybeOf(target);
  while (scrollable != null) {
    if (scrollable.position.isScrollingNotifier.value) return;
    scrollable = Scrollable.maybeOf(scrollable.context);
  }
  await Scrollable.ensureVisible(target,
      alignment: alignment, duration: duration, curve: curve,
      alignmentPolicy: alignmentPolicy);
}
