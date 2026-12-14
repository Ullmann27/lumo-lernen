import 'package:flutter/material.dart';
import '../../../domain/tutoring/change_lesson.dart';
import '../../../domain/learning/lumo_learning_domain.dart';
import '../../../domain/tutoring/bridge_rehearsal.dart';
import '../../../domain/tutoring/group_lesson.dart';
import '../../../domain/tutoring/principle_lesson.dart';
import '../../../domain/tutoring/word_lesson.dart';

PrincipleLesson? lessonFor(TaskInstance t, {int? previous}) {
  final expected = '${t.correctAnswer}';
  if (t.subject == LearningSubject.mathematik) {
    return BridgeRehearsal.read(t.prompt, expected) ??
        GroupLesson.read(t.prompt, expected, previous: previous) ??
        ChangeLesson.read(t.prompt, expected);
  }
  if (t.subject == LearningSubject.deutsch &&
      t.visualPayload.type == VisualType.syllables) {
    return WordLesson.read(t.prompt, expected, t.visualPayload.data);
  }
  return null;
}

const _gold = Color(0xffffc755), _blue = Color(0xff65cfff);

class PrincipleMaterial extends StatelessWidget {
  const PrincipleMaterial(
      {super.key,
      required this.lesson,
      required this.demo,
      required this.step,
      required this.help,
      required this.quiet});
  final PrincipleLesson lesson;
  final bool demo, quiet;
  final int step, help;
  @override
  Widget build(BuildContext context) {
    final t = lesson;
    if (t is ChangeLesson) {
      final move = demo ? step > 0 : step == 2 || (step == 1 && help > 1);
      final n = t.minus ? t.start : t.start + t.amount;
      return Column(children: [
        Text(demo && step == 2 ? '${t.expression} = ${t.result}' : t.expression,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        LayoutBuilder(builder: (_, b) {
          final u = b.maxWidth / 5;
          return SizedBox(
              height: u * 4.3,
              child: Stack(children: [
                for (int i = 0; i < n; i++)
                  AnimatedPositioned(
                      key: ValueKey(i),
                      duration: quiet
                          ? Duration.zero
                          : const Duration(milliseconds: 850),
                      curve: Curves.easeInOutCubic,
                      left: (i % 5) * u,
                      top: (i ~/ 5) * u +
                          (t.minus && move && i >= t.result ? .22 * u : 0),
                      width: u,
                      height: u,
                      child: AnimatedOpacity(
                          duration: quiet
                              ? Duration.zero
                              : const Duration(milliseconds: 600),
                          opacity: t.minus
                              ? (move && i >= t.result ? .25 : 1)
                              : (i < t.start || move ? 1 : 0),
                          child: Container(
                              margin: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                      center: const Alignment(-.35, -.4),
                                      radius: .85,
                                      colors: [
                                        Colors.white,
                                        (t.minus
                                                ? move && i >= t.result
                                                : i >= t.start)
                                            ? _gold
                                            : _blue,
                                        const Color(0xff254567)
                                      ])),
                              child: t.minus && move && i >= t.result
                                  ? const FittedBox(
                                      child: Icon(Icons.close,
                                          color: Colors.white))
                                  : null)))
              ]));
        }),
        if (move && t.minus) const Text('Durchgestrichene Kugeln sind weg.'),
      ]);
    }
    if (t is WordLesson) {
      final reveal = demo ? step > 0 : help > 0 || step == 2;
      if (!reveal) {
        return Text(t.expression,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold));
      }
      return Wrap(spacing: 5, runSpacing: 6, children: [
        for (var i = 0; i < t.parts.length; i++)
          TweenAnimationBuilder<double>(
              duration: quiet
                  ? Duration.zero
                  : Duration(milliseconds: 480 * t.parts.length),
              tween: Tween(begin: 0, end: 1),
              builder: (_, v, child) {
                final active = (v * t.parts.length).floor() == i ||
                    (!demo &&
                        help > 0 &&
                        i == (step == 0 ? 0 : t.parts.length - 1));
                return Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                        color: active ? _gold : _blue,
                        borderRadius: BorderRadius.circular(12)),
                    child: Text(t.parts[i],
                        style: const TextStyle(
                            color: Colors.black,
                            fontSize: 22,
                            fontWeight: FontWeight.bold)));
              })
      ]);
    }
    final g = t as GroupLesson;
    final rows = demo && !g.divide ? g.shown(step) : g.rows;
    final rounds = g.divide
        ? (demo
            ? (step == 0 ? 0 : g.width)
            : (step == 0
                ? 0
                : step == 1
                    ? 1
                    : g.width))
        : g.width;
    final count = rows * rounds;
    final formula = g.divide
        ? g.expression
        : demo
            ? g.sum(rows)
            : step == 0
                ? g.expression
                : step == 1
                    ? g.sum(g.anchor)
                    : g.rows <= 2
                        ? g.sum(rows)
                        : '${g.anchor * g.width} + ${g.sum(rows - g.anchor)}';
    return Column(children: [
      Text(
          demo && step == 2
              ? '$formula = ${g.divide ? g.width : g.total}'
              : formula,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 21)),
      const SizedBox(height: 8),
      TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: count.toDouble()),
          duration: quiet
              ? Duration.zero
              : Duration(milliseconds: g.divide ? 1800 : 900),
          curve: Curves.easeInOut,
          builder: (_, v, child) {
            final visible = v.round();
            return Column(children: [
              if (g.divide) Text('Vorrat · ${g.total - visible}'),
              for (int i = 0; i < rows; i++)
                Container(
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.black12,
                        border: Border.all(
                            color: help > 0 && step == 0
                                ? _gold
                                : Colors.white24)),
                    child: Row(children: [
                      SizedBox(
                          width: 25,
                          child: Text('${i + 1}', textAlign: TextAlign.center)),
                      Expanded(
                          child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                            for (int j = 0; j < g.width; j++)
                              Flexible(
                                  child: ConstrainedBox(
                                      constraints:
                                          const BoxConstraints(maxWidth: 29),
                                      child: AspectRatio(
                                          aspectRatio: 1,
                                          child: Padding(
                                              padding: const EdgeInsets.all(1),
                                              child: DecoratedBox(
                                                  decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      gradient: (g.divide
                                                                  ? j * rows + i
                                                                  : i * g.width +
                                                                      j) <
                                                              visible
                                                          ? RadialGradient(
                                                              center:
                                                                  const Alignment(
                                                                      -.35,
                                                                      -.4),
                                                              radius: .85,
                                                              colors: [
                                                                  Colors.white,
                                                                  (demo ? i == rows - 1 : step > 0 && i < g.anchor) ||
                                                                          g.divide
                                                                      ? _gold
                                                                      : _blue,
                                                                  const Color(
                                                                      0xff254567)
                                                                ])
                                                          : null))))))
                          ])),
                      if (!g.divide &&
                          ((demo && visible >= (i + 1) * g.width) ||
                              (!demo && step == 1 && help > 1 && i < g.anchor)))
                        Text('${(i + 1) * g.width}',
                            style: const TextStyle(color: _gold)),
                    ])),
            ]);
          }),
      if (demo && !g.divide) Text('$rows × ${g.width} = $count'),
    ]);
  }
}
