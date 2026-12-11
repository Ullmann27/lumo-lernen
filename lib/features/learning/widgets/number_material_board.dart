import 'package:flutter/material.dart';

import '../../../domain/learning/lumo_learning_domain.dart';

/// Concrete materials for the questions supplied by the Austrian maths templates.
/// Only the quantities given in the question are passed to the drawing.
class NumberMaterialBoard extends StatelessWidget {
  const NumberMaterialBoard._(this.title, this.instruction, this.material);

  final String title;
  final String instruction;
  final Widget material;

  static NumberMaterialBoard? forTask(TaskInstance task) {
    if (task.subject != LearningSubject.mathematik) return null;
    final prompt = task.prompt;
    if (task.parameters['unit'] == 'Zahlenmauer') {
      final match = RegExp(r'Unten liegen (\d+), (\d+) und (\d+)(?:, oben steht (\d+))?\.').firstMatch(prompt);
      if (match == null) return null;
      final base = [match[1]!, match[2]!, match[3]!];
      return NumberMaterialBoard._('Zahlenmauer', 'Zwei Nachbarsteine tragen den Stein darüber.',
        Column(children: [
          _bricks([match[4] ?? '?']),
          _bricks([match[4] == null ? '·' : '?', '·']),
          _bricks(base),
        ]));
    }
    final visual = task.parameters['visual'];
    if (visual == 'length_fact' || visual == 'ruler') {
      final cm = RegExp(r'(\d+) cm').allMatches(prompt)
          .map((m) => int.parse(m[1]!)).toList();
      final half = prompt.contains('halber Meter');
      final meters = RegExp(r'(\d+) Meter').firstMatch(prompt);
      final extra = RegExp(r'und (\d+) Zentimeter').firstMatch(prompt);
      if (cm.isEmpty && meters == null && !half) return null;
      final values = cm.isNotEmpty ? cm : [if (half) 50 else int.parse(meters![1]!) * 100 + (int.tryParse(extra?[1] ?? '') ?? 0)];
      final max = values.reduce((a,b) => a > b ? a : b);
      final scale = ((max + 99) ~/ 100).clamp(1, 100) * 100;
      return NumberMaterialBoard._('Am Maßband', 'Vergleiche die markierten Strecken am gleichen Maßstab.',
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < values.length; i++) ...[
            Align(alignment: Alignment.centerLeft, child: FractionallySizedBox(
              widthFactor: values[i] / scale, child: Container(height: 13,
                decoration: BoxDecoration(color: i == 0 ? _aqua : _gold, borderRadius: BorderRadius.circular(4))))),
            const SizedBox(height: 5),
          ],
          SizedBox(height: 19, child: CustomPaint(painter: _Ruler(scale ~/ 100))),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('0'), Text('${scale ~/ 100} m')]),
        ]));
    }
    if (!const ['half','double','parity'].contains(visual)) return null;
    final match = RegExp(r'\b(\d{1,3})\b').firstMatch(prompt);
    if (match == null) return null;
    final n = int.parse(match[1]!);
    if (n < 1 || n > 100) return null;
    Widget counters(int count, Color color, {bool pairs = false}) => Wrap(
      spacing: 5, runSpacing: 4, children: [
        if (pairs)
          for (var i = 0; i < count; i += 2)
            DecoratedBox(decoration: BoxDecoration(border: Border.all(color: _aqua.withValues(alpha: .64)), borderRadius: BorderRadius.circular(8)),
              child: Padding(padding: const EdgeInsets.all(3), child: Row(mainAxisSize: MainAxisSize.min,children: [_dot(color), if (i + 1 < count) _dot(color)])))
        else for (var i = 0; i < count; i++) _dot(color),
      ]);
    if (visual == 'parity') {
      return NumberMaterialBoard._('Paare bilden', 'Schau auf die Paare. Bleibt ein Stein allein?', counters(n, _aqua, pairs: true));
    }
    final doubling = visual == 'double';
    return NumberMaterialBoard._(doubling ? 'Zweimal gleich viel' : 'Zwei gleiche Gruppen',
      doubling ? 'Lege dieselbe Menge noch einmal dazu.' : 'Teile die Steine gerecht auf. Zähle eine Gruppe.',
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var side = 0; side < 2; side++) ...[
          if (side == 1) const SizedBox(width: 8),
          Expanded(child: DecoratedBox(decoration: BoxDecoration(
            color: const Color(0xff143d59), borderRadius: BorderRadius.circular(12)),
            child: Padding(padding: const EdgeInsets.all(9),
              child: counters(doubling ? n : n ~/ 2, side == 0 ? _aqua : _gold)))),
        ],
      ]));
  }

  static const _aqua = Color(0xff6ce3eb), _gold = Color(0xffffc369);

  static Widget _dot(Color color) => Container(width: 10, height: 10,
      margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle));

  static Widget _bricks(List<String> labels) => Row(mainAxisAlignment: MainAxisAlignment.center,
    children: [for (final label in labels) Flexible(child: Container(
      constraints: const BoxConstraints(maxWidth: 76, minHeight: 38), margin: const EdgeInsets.all(2),
      alignment: Alignment.center, decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: label == '?' ? _gold : _aqua),
        color: const Color(0xff183c63)), child: Text(label, style: const TextStyle(fontWeight: FontWeight.w900))))]);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xff0c304b), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xff387992))),
    child: DefaultTextStyle(style: const TextStyle(color: Colors.white, fontFamily: 'Nunito', fontSize: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12), material, const SizedBox(height: 10), Text(instruction),
      ])));
}

class _Ruler extends CustomPainter {
  const _Ruler(this.meters);
  final int meters;
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()..color = const Color(0xffe6f4f4)..strokeWidth = 2;
    final steps = meters <= 2 ? meters * 10 : meters;
    canvas.drawLine(Offset.zero, Offset(size.width, 0), pen);
    for (var i = 0; i <= steps; i++) {
      final x = size.width * i / steps;
      canvas.drawLine(Offset(x, 0), Offset(x, i % 5 == 0 ? 17 : 9), pen);
    }
  }
  @override
  bool shouldRepaint(_Ruler oldDelegate) => oldDelegate.meters != meters;
}
