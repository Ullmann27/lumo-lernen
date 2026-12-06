import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../widgets/baby_tutor/lesson_presenter.dart';

/// The wand marks real speaking units. It demonstrates a different word so a
/// learner can try the visible exercise without being given its sequence.
class LumoSyllableMagicDemo extends StatefulWidget {
  const LumoSyllableMagicDemo(
      {super.key,
      required this.word,
      required this.parts,
      required this.reduced,
      this.showActor = true});

  final String word;
  final List<String> parts;
  final bool reduced;
  final bool showActor;

  @override
  State<LumoSyllableMagicDemo> createState() => _LumoSyllableMagicDemoState();
}

class _LumoSyllableMagicDemoState extends State<LumoSyllableMagicDemo> {
  static const _gold = Color(0xFFFFDB7A);
  static const _cyan = Color(0xFF91F6FF);
  int _run = 0;

  @override
  Widget build(BuildContext context) {
    final quiet = widget.reduced || MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            key: const ValueKey('syllable-magic-show'),
            style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => setState(() => _run++),
            icon: const Icon(Icons.auto_fix_high, color: _gold),
            label: Text(
                _run == 0 ? 'Lumo zeigt ein Beispiel' : 'Beispiel wiederholen'),
          ),
        ),
        if (_run != 0)
          DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFF0F2840),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Lumos Beispiel: ${widget.word}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, color: Colors.white)),
                  TweenAnimationBuilder<double>(
                    key: ValueKey(_run),
                    tween: Tween(begin: quiet ? 1 : 0, end: 1),
                    duration: quiet
                        ? Duration.zero
                        : Duration(
                            milliseconds: 720 + 430 * widget.parts.length),
                    builder: (_, progress, __) {
                      final split = ((progress - .26) / .16).clamp(0.0, 1.0);
                      final reading = ((progress - .43) / .55).clamp(0.0, 1.0);
                      final last = widget.parts.length - 1;
                      final index = math.min(
                          last, (reading * widget.parts.length).floor());
                      final finish = progress >= 1;
                      return LayoutBuilder(builder: (_, size) {
                        final stage = size.maxWidth >= 280 ? 112.0 : 76.0;
                        return SizedBox(
                          height: 104,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (!quiet && !finish)
                                Positioned.fill(
                                    child: CustomPaint(
                                        painter: _SyllableBeam(
                                  step: progress,
                                  stageWidth: stage,
                                  aim: split == 0
                                      ? .50
                                      : (index + .5) / widget.parts.length,
                                ))),
                              Row(children: [
                                SizedBox(
                                    width: stage,
                                    height: 94,
                                    child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          if (widget.showActor)
                                            LessonPresenter(
                                                size: stage,
                                                height: 94,
                                                voice: null,
                                                ownedText: () => null,
                                                beat: _run,
                                                quiet: quiet,
                                                pointing: !finish && split > 0),
                                          const Positioned(
                                              right: 4,
                                              top: 26,
                                              child: Icon(Icons.auto_fix_high,
                                                  color: _gold, size: 23)),
                                        ])),
                                Expanded(
                                    child: Center(
                                        child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Semantics(
                                    key: const ValueKey(
                                        'syllable-magic-example'),
                                    label: split < .25
                                        ? widget.word
                                        : 'Silben: ${widget.parts.join(', ')}',
                                    child: ExcludeSemantics(
                                        child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        for (var i = 0;
                                            i < widget.parts.length;
                                            i++)
                                          Padding(
                                            padding: EdgeInsets.symmetric(
                                                horizontal: 6 * split),
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                color: _cyan.withValues(
                                                    alpha: split *
                                                        (i == index && !finish
                                                            ? .32
                                                            : .10)),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Padding(
                                                padding: EdgeInsets.symmetric(
                                                    horizontal: 5 * split,
                                                    vertical: 6),
                                                child: Text(widget.parts[i],
                                                    style: TextStyle(
                                                      fontSize: 24,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                      color: split > .4 &&
                                                              i == index &&
                                                              !finish
                                                          ? _gold
                                                          : Colors.white,
                                                    )),
                                              ),
                                            ),
                                          ),
                                      ],
                                    )),
                                  ),
                                ))),
                              ]),
                            ],
                          ),
                        );
                      });
                    },
                  ),
                  const Text(
                      'Sprich jedes Stück mit. Jedes Sprechstück ist eine Silbe.',
                      style: TextStyle(color: Colors.white70)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _SyllableBeam extends CustomPainter {
  const _SyllableBeam(
      {required this.step, required this.stageWidth, required this.aim});

  final double step, stageWidth, aim;

  @override
  void paint(Canvas canvas, Size size) {
    final light = (math.sin(math.pi * step).clamp(0.0, 1.0) * .78).toDouble();
    if (light == 0) return;
    final origin = Offset(stageWidth - 10, size.height * .36);
    final destination =
        Offset(stageWidth + (size.width - stageWidth) * aim, size.height * .49);
    final tip = Offset.lerp(origin, destination,
        Curves.easeOutCubic.transform((step / .30).clamp(0.0, 1.0)))!;
    canvas.drawLine(
        origin,
        tip,
        Paint()
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF55D8F4).withValues(alpha: light * .36));
    canvas.drawLine(
        origin,
        tip,
        Paint()
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFC9FDFF).withValues(alpha: light));
    canvas.drawCircle(tip, 4.5,
        Paint()..color = const Color(0xFFFFDB7A).withValues(alpha: light));
  }

  @override
  bool shouldRepaint(_SyllableBeam old) =>
      old.step != step || old.stageWidth != stageWidth || old.aim != aim;
}
