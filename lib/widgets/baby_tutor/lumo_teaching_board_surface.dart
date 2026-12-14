import 'package:flutter/material.dart';

/// Shared visual surface for the help board, the tutor lesson and LUMO calls.
class LumoTeachingBoardSurface extends StatelessWidget {
  const LumoTeachingBoardSurface(
      {super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  static const _shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(20)),
    side: BorderSide(color: Color(0xFF93C7AA), width: 1.2),
  );

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFF183C3B),
        shape: _shape,
        child:
            padding == null ? child : Padding(padding: padding!, child: child),
      );
}
