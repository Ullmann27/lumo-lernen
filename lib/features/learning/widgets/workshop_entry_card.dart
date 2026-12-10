import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Gut sichtbare Karte, die eine Lumo-Werkstatt direkt bei der Aufgabe
/// öffnet (Rechenwerkstatt, Zehner-Werkstatt). Gemeinsam genutzt von der
/// regulären Lernseite und von „Frei üben“ in anderen Klassenstufen.
class WorkshopEntryCard extends StatelessWidget {
  const WorkshopEntryCard({
    super.key,
    required this.buttonKey,
    required this.title,
    required this.subtitle,
    required this.semanticsLabel,
    required this.tens,
    required this.ones,
    required this.onTap,
  });

  final Key buttonKey;
  final String title;
  final String subtitle;
  final String semanticsLabel;

  /// Kleines Bild links: so viele Stangen (höchstens vier) und Würfel
  /// (höchstens fünf) wie die erste Zahl der Aufgabe.
  final int tens;
  final int ones;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticsLabel,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: buttonKey,
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Ink(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF12447C), Color(0xFF0B2A57)],
              ),
              border: Border.all(color: const Color(0xFFFFD675), width: 1.6),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x55FFD675), blurRadius: 16, spreadRadius: -4),
              ],
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  SizedBox(
                    width: 58,
                    height: 62,
                    child: CustomPaint(
                      painter: WorkshopEntryPainter(
                          tens: math.min(tens, 4), ones: ones),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 13.5,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFBFE9F6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.arrow_forward_rounded,
                      color: Color(0xFFFFD675)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Zehnerstangen und Einerwürfel als kleines Kartenbild.
class WorkshopEntryPainter extends CustomPainter {
  const WorkshopEntryPainter({required this.tens, required this.ones});

  final int tens;
  final int ones;

  @override
  void paint(Canvas canvas, Size size) {
    final rods = tens.clamp(1, 4);
    final rodWidth = size.width / 6.2;
    final rodHeight = size.height * .68;
    final rod = Paint()..color = const Color(0xFF55D3F7);
    final line = Paint()
      ..color = const Color(0xFF0E5F92)
      ..strokeWidth = 1;
    for (var i = 0; i < rods; i++) {
      final left = i * rodWidth * 1.5;
      final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, 0, rodWidth, rodHeight),
          const Radius.circular(2.5));
      canvas.drawRRect(rect, rod);
      for (var k = 1; k < 10; k++) {
        final y = rodHeight * k / 10;
        canvas.drawLine(Offset(left, y), Offset(left + rodWidth, y), line);
      }
    }
    final cube = Paint()..color = const Color(0xFFFFC266);
    final side = size.width / 7.5;
    for (var i = 0; i < ones.clamp(0, 5); i++) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(i * side * 1.25, size.height - side, side, side),
              const Radius.circular(2)),
          cube);
    }
  }

  @override
  bool shouldRepaint(WorkshopEntryPainter old) =>
      old.tens != tens || old.ones != ones;
}
