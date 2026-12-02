import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'baby_tutor_audio.dart';

/// The chalk tip follows measured strokes of the equation. Progress is
/// supplied by the recording's native position, including slower replay.
class BabyTutorChalkboard extends StatelessWidget {
  const BabyTutorChalkboard(
      {super.key,
      required this.line,
      required this.progress,
      required this.start,
      required this.addend,
      required this.total,
      required this.large});
  final TutorLine line;
  final double progress;
  final int start, addend, total;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final gap = 10 - start, rest = addend - gap;
    final original = '$start + $addend = ?';
    final bridge = '$start + $gap = 10';
    final prior = switch (line) {
      TutorLine.intro => original,
      TutorLine.bridge || TutorLine.wrong => original,
      _ => bridge
    };
    final current = switch (line) {
      TutorLine.intro => '$start + □ = 10',
      TutorLine.bridge => bridge,
      TutorLine.rest => '10 + $rest = ?',
      TutorLine.wrong => '$start + □ = 10',
      TutorLine.right => '10 + $rest = $total'
    };
    return Semantics(
        image: true,
        label: 'Kreidetafel. $prior. ${progress > 0 ? current : ''}',
        child: SizedBox(
            height: large ? 158 : 116,
            child: RepaintBoundary(
                child: CustomPaint(
                    key: const ValueKey('baby-tutor-chalkboard'),
                    painter: TutorChalkPainter(prior, current, progress),
                    child: const SizedBox.expand()))));
  }
}

class TutorChalkPainter extends CustomPainter {
  const TutorChalkPainter(this.prior, this.current, this.progress);
  final String prior, current;
  final double progress;

  // Rounded digit strokes in their own 10-by-16 writing space.
  static final _glyphs = <String, Path>{
    '0': Path()
      ..moveTo(6, 1)
      ..cubicTo(0, -1, -1, 15, 4, 15)
      ..cubicTo(11, 17, 12, 1, 6, 1),
    '1': Path()
      ..moveTo(1, 5)
      ..lineTo(6, .5)
      ..lineTo(6, 15)
      ..moveTo(2, 15)
      ..lineTo(9, 15),
    '2': Path()
      ..moveTo(1, 4)
      ..cubicTo(3, -2, 11, 0, 9, 5)
      ..cubicTo(8, 8, 2, 12, 1, 15)
      ..lineTo(10, 15),
    '3': Path()
      ..moveTo(1, 2)
      ..cubicTo(11, -3, 13, 6, 5, 7)
      ..cubicTo(14, 7, 10, 19, 1, 14),
    '5': Path()
      ..moveTo(9, 1)
      ..lineTo(2, 1)
      ..lineTo(1, 7)
      ..cubicTo(13, 2, 12, 17, 1, 15),
    '7': Path()
      ..moveTo(0, 1)
      ..lineTo(10, 1)
      ..lineTo(3, 15),
    '+': Path()
      ..moveTo(0, 8)
      ..lineTo(10, 8)
      ..moveTo(5, 3)
      ..lineTo(5, 13),
    '=': Path()
      ..moveTo(0, 5.5)
      ..lineTo(10, 5.5)
      ..moveTo(0, 10.5)
      ..lineTo(10, 10.5),
    '?': Path()
      ..moveTo(0, 4)
      ..cubicTo(3, -3, 12, 0, 9, 5)
      ..cubicTo(6, 8, 4, 8, 4, 11)
      ..moveTo(4, 14.4)
      ..lineTo(4, 15),
    '□': Path()..addRect(const Rect.fromLTWH(1, 2, 9, 12)),
  };

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final board =
        RRect.fromRectAndRadius(rect.deflate(5), const Radius.circular(4));
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(7)),
        Paint()..color = const Color(0xffad845d));
    canvas.drawRRect(
        board,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xff335b52),
                Color(0xff25473f),
                Color(0xff1a3731)
              ]).createShader(rect));
    canvas.drawRRect(
        board.deflate(1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0xff527269));
    final grain = Paint()..color = const Color(0x20d3e2ce);
    for (var i = 1; i < 95; i++) {
      final x = 8 + (size.width - 16) * ((i * 73) % 97) / 97,
          y = 8 + (size.height - 16) * ((i * 43) % 89) / 89;
      canvas.drawCircle(Offset(x, y), .6, grain);
    }
    void write(String line, double fraction, double y, Color color) {
      double width = 0;
      final path = Path();
      for (final char in line.split('')) {
        final glyph = _glyphs[char];
        if (glyph != null) path.addPath(glyph, Offset(width, 0));
        width += char == ' ' ? 4 : 13;
      }
      if (width == 0) return;
      final scale = math.min((size.width - 24) / width, size.height * .019);
      if (scale <= 0) return;
      final strokes = path.computeMetrics().toList();
      var remaining = strokes.fold(0.0, (n, s) => n + s.length) * fraction;
      Offset? tip;
      canvas.save();
      canvas.translate((size.width - width * scale) / 2, y - 8 * scale);
      canvas.scale(scale);
      final chalk = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 1.55;
      for (final stroke in strokes) {
        if (remaining <= 0) break;
        final length = math.min(remaining, stroke.length);
        canvas.drawPath(stroke.extractPath(0, length), chalk);
        tip = stroke.getTangentForOffset(length)?.position;
        remaining -= length;
      }
      if (tip != null && fraction < 1) {
        canvas.drawLine(
            tip,
            tip + const Offset(5, -9),
            Paint()
              ..color = const Color(0xffd5eeee)
              ..strokeWidth = 2.8
              ..strokeCap = StrokeCap.round);
      }
      canvas.restore();
    }

    if (prior.isNotEmpty) {
      write(prior, 1, size.height * .32, const Color(0xffbfcec3));
    }
    write(
        current,
        progress,
        prior.isEmpty ? size.height * .5 : size.height * .65,
        const Color(0xfffcf6d5));
    canvas.drawLine(
        Offset(size.width * .72, size.height - 5),
        Offset(size.width * .88, size.height - 5),
        Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xffecdfc6));
  }

  @override
  bool shouldRepaint(TutorChalkPainter old) =>
      old.prior != prior || old.current != current || old.progress != progress;
}
