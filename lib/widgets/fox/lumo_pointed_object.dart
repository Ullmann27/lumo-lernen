import 'package:flutter/material.dart';

import 'lumo_animated_fox.dart';

/// Baby Lumo points left from the edge of the actual learning object. The
/// child's tap target and its layout stay together when the board wraps.
class LumoPointedObject extends StatelessWidget {
  const LumoPointedObject({
    super.key,
    required this.child,
    required this.targetId,
    required this.reduceMotion,
  });

  final Widget child;
  final String targetId;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final quiet = reduceMotion || MediaQuery.disableAnimationsOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(child: child),
        IgnorePointer(
          child: Semantics(
            image: true,
            label: 'Baby Lumo zeigt hierhin.',
            child: SizedBox(
              width: 43,
              height: 56,
              child: quiet
                  ? const _PointPose(1)
                  : TweenAnimationBuilder<double>(
                      key: ValueKey(targetId),
                      tween: Tween(begin: 0, end: 1),
                      curve: Curves.easeOutCubic,
                      duration: const Duration(milliseconds: 320),
                      builder: (context, reach, child) => _PointPose(reach),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One original idle frame, with its far sleeve and paw pivoting at the
/// shoulder. The muzzle is part of the unchanging source image. Both layers
/// share one Flutter image-cache entry.
class _PointPose extends StatelessWidget {
  const _PointPose(this.reach);
  final double reach;

  @override
  Widget build(BuildContext context) {
    final source = LumoFoxFrames.idle.first;
    Widget sprite() => SizedBox(
          width: source.width,
          height: source.height,
          child: Stack(children: [
            Positioned(
              left: -source.left,
              top: -source.top,
              child: Image.asset(LumoFoxFrames.idleAsset,
                  excludeFromSemantics: true),
            ),
          ]),
        );
    return FittedBox(
      child: SizedBox(
        width: source.width + 85,
        height: source.height,
        child: Stack(children: [
          Positioned(
            left: 85,
            child:
                ClipPath(clipper: const _PawMask(body: true), child: sprite()),
          ),
          Positioned(
            left: 85,
            child: Transform.rotate(
              alignment: Alignment.topLeft,
              origin: const Offset(47, 211),
              angle: 1.12 * reach,
              child: ClipPath(
                  clipper: const _PawMask(body: false), child: sprite()),
            ),
          ),
        ]),
      ),
    );
  }
}

class _PawMask extends CustomClipper<Path> {
  const _PawMask({required this.body});
  final bool body;

  @override
  Path getClip(Size size) {
    // Coordinates in the first 253 × 453 idle cell. Follow the cuff and
    // fingers so lifting the arm leaves the jumper and trouser leg intact.
    final sleeve = Path()
      ..moveTo(0, 193)
      ..lineTo(51, 193)
      ..quadraticBezierTo(54, 209, 44, 230)
      ..quadraticBezierTo(35, 254, 31, 285)
      ..quadraticBezierTo(39, 300, 32, 317)
      ..lineTo(35, 333)
      ..lineTo(0, 338)
      ..close();
    return body
        ? Path.combine(PathOperation.difference,
            Path()..addRect(Offset.zero & size), sleeve)
        : sleeve;
  }

  @override
  bool shouldReclip(_PawMask oldClipper) => body != oldClipper.body;
}
