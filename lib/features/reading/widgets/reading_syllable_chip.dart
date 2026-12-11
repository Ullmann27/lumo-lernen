import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';

class ReadingSyllableChip extends StatelessWidget {
  const ReadingSyllableChip({
    super.key,
    required this.parts,
    this.active = false,
    this.done = false,
    this.problem = false,
    this.listening = false,
    this.paper = false,
    this.suffix = '',
  });

  final List<String> parts;
  final bool active;

  /// Beim Mitlesen schon gehört: ruhige Lesespur ohne Rahmen.
  final bool done;
  final bool problem;
  final bool listening;
  final bool paper;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final visible =
        parts.where((part) => part.trim().isNotEmpty).toList(growable: false);
    final accent = problem
        ? LumoColors.orange
        : listening
            ? LumoColors.teal
            : LumoColors.orange;
    final marked = active || problem;
    final trail = done && !marked;
    final size = active ? 29.0 : 27.0;
    final base = paper ? const Color(0xFF103457) : LumoColors.blue;
    final alternate = paper ? const Color(0xFF9E3D24) : LumoColors.practice;
    final practiceColor = paper ? const Color(0xFF793D15) : LumoColors.orange;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      padding: EdgeInsets.symmetric(
          horizontal: marked || trail ? 10 : 0,
          vertical: marked || trail ? 6 : 0),
      decoration: BoxDecoration(
        color: marked
            ? accent.withOpacity(.10)
            : trail
                ? LumoColors.teal.withOpacity(.16)
                : Colors.transparent,
        borderRadius: BorderRadius.circular(LumoRadius.sm),
        border: marked
            ? Border.all(color: accent.withOpacity(.55), width: 1.6)
            : null,
      ),
      child: RichText(
        textScaler: MediaQuery.textScalerOf(context),
        text: TextSpan(
          style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: size,
              fontWeight: FontWeight.w900,
              color: base,
              height: 1.18),
          children: [
            for (final (index, part) in visible.indexed)
              TextSpan(
                  text: part,
                  style: TextStyle(
                    color: problem
                        ? practiceColor
                        : index.isEven
                            ? base
                            : alternate,
                  )),
            if (suffix.isNotEmpty && !visible.join().endsWith(suffix))
              TextSpan(text: suffix),
          ],
        ),
      ),
    );
  }
}
