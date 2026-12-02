import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/lumo_voice.dart';
import '../../../core/lumo_voice_clips.dart';
import '../../../widgets/baby_tutor/baby_tutor_audio.dart';
import '../../../widgets/baby_tutor/baby_tutor_mesh.dart';
import '../../../widgets/fox/lumo_animated_fox.dart';

import 'lumo_marble_plan.dart';

/// Inline real-time explainer. No video, network dependency, or new voice route.
class LumoMarbleTutor extends StatefulWidget {
  const LumoMarbleTutor({
    super.key,
    required this.plan,
    this.enabled = true,
    this.reduceMotion = false,
    this.slow = false,
    this.voice,
    this.answers,
    this.onAnswer,
    this.onOpen,
    this.onClose,
    this.onContinue,
    this.initiallyOpen = false,
  });

  final LumoMarblePlan plan;
  final bool enabled, reduceMotion, slow;
  final LumoVoice? voice;
  final List<int>? answers;
  final ValueChanged<int>? onAnswer;
  final VoidCallback? onOpen, onClose, onContinue;
  final bool initiallyOpen;

  @override
  State<LumoMarbleTutor> createState() => _LumoMarbleTutorState();
}

class _LumoMarbleTutorState extends State<LumoMarbleTutor>
    with WidgetsBindingObserver {
  static const _ice = Color(0xff9af0ff);
  static const _sand = Color(0xffffd675);
  static const _ink = Color(0xfff1f7ff);
  static const _muted = Color(0xffa9c5e1);

  final _stageKey = GlobalKey();
  int _step = -1, _lastStep = 0;
  final _given = <int>{};
  int get _moved => _given.length;
  int _counted = 0, _performance = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.initiallyOpen && widget.enabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && widget.enabled) _go(0);
      });
    }
  }

  bool _tryAgain = false;
  int? _request;
  LumoVoice? _speech;

  LumoMarblePlan get _plan => widget.plan;
  String get _caption => switch (_step) {
        0 => _plan.opening,
        1 => _plan.arrival,
        2 when _moved < _plan.right => _plan.handover,
        2 when _tryAgain => _plan.hint,
        2 => _plan.question,
        3 => _plan.solution,
        _ => '',
      };

  void _say({bool slower = false}) {
    final speech = widget.voice;
    if (speech == null || !speech.isEnabled || _caption.isEmpty) return;
    final before = speech.requestRevision;
    final playing =
        speech.speak(_caption, speedFactor: widget.slow || slower ? .8 : 1);
    final after = speech.requestRevision;
    if (before != after) {
      _request = after;
      _speech = speech;
    }
    unawaited(playing.catchError((Object _) {}));
  }

  void _stopOwnAudio() {
    final speech = _speech;
    final owner = _request;
    _request = null;
    _speech = null;
    if (speech != null && owner != null && speech.requestRevision == owner) {
      unawaited(speech.stop().catchError((Object _) {}));
    }
  }

  void _go(int step) {
    final reopening = step == 0 && _step < 0;
    if (step < 0 && _step >= 0) {
      _lastStep = _step;
      widget.onClose?.call();
    }
    if (step == 0 && _step < 0) widget.onOpen?.call();
    _stopOwnAudio();
    setState(() {
      _performance++;
      _step = reopening ? _lastStep : step;
      if (!reopening && step >= 0) _tryAgain = false;
      if (step == 0 && !reopening) {
        _given.clear();
        _counted = 0;
      }
    });
    if (step >= 0) _say();
    if (step == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final stage = _stageKey.currentContext;
        if (stage == null || !mounted || _step < 0) return;
        Scrollable.ensureVisible(stage,
            alignment: .28,
            duration:
                widget.reduceMotion || MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic);
      });
    }
  }

  void _give([int? selected]) {
    if (_step != 2 || _moved >= _plan.right) return;
    final id = selected ??
        List.generate(_plan.right, (i) => i)
            .firstWhere((i) => !_given.contains(i));
    if (_given.contains(id)) return;
    setState(() {
      _given.add(id);
      _performance++;
    });
    if (_moved == _plan.right) {
      _stopOwnAudio();
      _say();
    }
  }

  void _guess(int answer) {
    widget.onAnswer?.call(answer);
    if (answer == _plan.total) {
      _go(3);
    } else {
      _stopOwnAudio();
      setState(() {
        _tryAgain = true;
        _counted = 0;
        _performance++;
      });
      _say();
    }
  }

  @override
  void didUpdateWidget(covariant LumoMarbleTutor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.voice != widget.voice) _stopOwnAudio();
    if ((!widget.enabled && oldWidget.enabled && _step != 3) ||
        oldWidget.plan.left != _plan.left ||
        oldWidget.plan.right != _plan.right) {
      _stopOwnAudio();
      _step = -1;
      _lastStep = 0;
      _given.clear();
      _tryAgain = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _stopOwnAudio();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopOwnAudio();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final calm = widget.reduceMotion || MediaQuery.disableAnimationsOf(context);
    final duration = Duration(
      milliseconds: calm
          ? 0
          : widget.slow
              ? 690
              : 410,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: _step < 0
          ? Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                key: const ValueKey('marble-tutor-open'),
                onPressed: widget.enabled ? () => _go(0) : null,
                icon: const Icon(Icons.school_outlined),
                label: const Text('Mit Lumo und Tim üben'),
              ),
            )
          : DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xff183c5e), Color(0xff111e3c)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(color: const Color(0xff4a839c)),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Kugelwerkstatt',
                            style: TextStyle(
                              color: _ink,
                              fontWeight: FontWeight.w900,
                              fontSize: 20,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Kugelwerkstatt schließen',
                          key: const ValueKey('marble-tutor-close'),
                          color: _ink,
                          onPressed: () => _go(-1),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    Text(
                      [
                        'Meine Kugeln',
                        'Tim kommt dazu',
                        'Kugeln übergeben und zählen',
                        'Geschafft'
                      ][_step],
                      style: const TextStyle(
                        color: _ice,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    KeyedSubtree(
                        key: _stageKey, child: _stage(context, calm, duration)),
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _caption,
                        key: const ValueKey('marble-tutor-caption'),
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 17,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (_step < 2)
                          FilledButton(
                            key: const ValueKey('marble-tutor-next'),
                            onPressed: () => _go(_step + 1),
                            child: const Text('Weiter'),
                          ),
                        if (_step == 2 && _moved < _plan.right)
                          FilledButton.icon(
                            key: const ValueKey('marble-tutor-give'),
                            onPressed: () => _give(),
                            icon: const Icon(Icons.arrow_back_rounded),
                            label: const Text('Eine Kugel geben'),
                          ),
                        if (_step == 2 && _moved == _plan.right)
                          for (final answer in widget.answers ?? _plan.choices)
                            FilledButton(
                              key: ValueKey('marble-tutor-answer-$answer'),
                              onPressed: () => _guess(answer),
                              child: Text('$answer Kugeln'),
                            ),
                        if (_tryAgain && _counted < _plan.total)
                          OutlinedButton.icon(
                              key: const ValueKey('marble-tutor-count'),
                              onPressed: () => setState(() {
                                    _counted++;
                                    _performance++;
                                  }),
                              icon: const Icon(Icons.touch_app),
                              label: const Text('Eine Kugel zählen')),
                        if (_step == 3)
                          FilledButton.icon(
                            key: const ValueKey('marble-tutor-continue'),
                            onPressed: widget.onContinue ?? () => _go(-1),
                            icon: const Icon(Icons.check),
                            label: Text(widget.onContinue == null
                                ? 'Zurück zur Aufgabe'
                                : 'Nächste Aufgabe'),
                          ),
                        if (_step > 0 && widget.enabled)
                          TextButton.icon(
                            key: const ValueKey('marble-tutor-restart'),
                            onPressed: () => _go(0),
                            icon: const Icon(Icons.replay_rounded),
                            label: const Text('Von vorn'),
                          ),
                        if (widget.voice != null)
                          TextButton.icon(
                            onPressed: () {
                              _stopOwnAudio();
                              setState(() => _performance++);
                              _say(slower: true);
                            },
                            icon: const Icon(Icons.volume_up_outlined),
                            label: const Text('Noch einmal'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _board(bool calm) {
    final style = TextStyle(
      color: _step == 3 ? _sand : _ice,
      fontWeight: FontWeight.w900,
      fontSize: 27,
      height: 1.08,
    );
    final equation = switch (_step) {
      0 => '${_plan.left}',
      1 || 2 => '${_plan.left} + ${_plan.right} = ?',
      _ => '${_plan.left} + ${_plan.right} = ${_plan.total}',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: const Color(0xff102f35),
        border: Border.all(color: const Color(0xff497a81)),
      ),
      child: Column(
        children: [
          const Text(
            'RECHENTAFEL',
            style: TextStyle(
              color: _muted,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
              fit: BoxFit.scaleDown,
              child: TweenAnimationBuilder<double>(
                  key: ValueKey(equation),
                  tween: Tween(begin: calm ? 1 : 0, end: 1),
                  duration:
                      calm ? Duration.zero : const Duration(milliseconds: 520),
                  builder: (context, amount, child) => ClipRect(
                      child: Align(
                          alignment: Alignment.centerLeft,
                          widthFactor: amount,
                          child: child)),
                  child: Text(equation,
                      key: const ValueKey('marble-tutor-board'),
                      style: style))),
        ],
      ),
    );
  }

  Widget _stage(
    BuildContext context,
    bool calm,
    Duration duration,
  ) =>
      LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.maxWidth < 390 ? 262.0 : 292.0;
          final actorHeight = height - 90;
          final width = constraints.maxWidth;
          final diameter = math.min(20.0, math.max(12.0, (width - 20) / 13));
          double leftSlot(int i) => 8 + (i % 5) * (diameter + 3);
          double rightSlot(int i) =>
              width - 8 - diameter - (i % 5) * (diameter + 3);
          double row(int i) => height - 56 + (i ~/ 5) * 25.0;
          final actorWidth = math.min(width * .55, actorHeight * 1.15);
          final nextCount = _counted.clamp(0, _plan.total - 1);
          final targetOnLeft = _tryAgain &&
              _counted > 0 &&
              leftSlot(nextCount) + diameter * .5 < 3 + actorWidth * .4;
          return SizedBox(
            height: height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xff112c4b),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  Positioned(
                      top: 0,
                      left: 3,
                      child: SizedBox(
                          width: actorWidth,
                          height: actorHeight,
                          child: _actor(calm, targetOnLeft, actorHeight))),
                  Positioned(
                      top: 8,
                      right: 8,
                      width: width * .46,
                      child: _board(calm)),
                  if (_step > 0)
                    Positioned(
                      top: actorHeight - 83,
                      right: 12,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: calm ? 0 : 35, end: 0),
                        duration: duration,
                        builder: (context, offset, child) =>
                            Transform.translate(
                          offset: Offset(offset, 0),
                          child: child,
                        ),
                        child: Semantics(
                          label: 'Tim, LUMOs Freund',
                          child: CustomPaint(
                            size: Size(66, 78),
                            painter: _TimPainter(),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    left: 16,
                    top: actorHeight + 2,
                    child: const Text(
                      'LUMO',
                      style:
                          TextStyle(color: _ice, fontWeight: FontWeight.w900),
                    ),
                  ),
                  if (_step > 0)
                    Positioned(
                      right: 20,
                      top: actorHeight + 2,
                      child: const Text(
                        'TIM',
                        style: TextStyle(
                            color: _sand, fontWeight: FontWeight.w900),
                      ),
                    ),
                  for (var i = 0; i < _plan.left; i++)
                    Positioned(
                      key: ValueKey('marble-tutor-owned-$i'),
                      left: leftSlot(i),
                      top: row(i),
                      child: _marble(diameter, _ice, i),
                    ),
                  if (_step > 0)
                    for (var i = 0; i < _plan.right; i++)
                      AnimatedPositioned(
                        key: ValueKey('marble-tutor-tim-$i'),
                        duration: duration,
                        curve: Curves.easeInOutCubic,
                        top: _given.contains(i) ? row(_plan.left + i) : row(i),
                        left: _given.contains(i)
                            ? leftSlot(_plan.left + i)
                            : rightSlot(i),
                        child: Semantics(
                            button: _step == 2 && !_given.contains(i),
                            label: 'Tims Kugel ${i + 1}',
                            child: GestureDetector(
                                key: ValueKey('marble-tutor-ball-$i'),
                                onTap: _step == 2 && !_given.contains(i)
                                    ? () => _give(i)
                                    : null,
                                child:
                                    _marble(diameter, _sand, _plan.left + i))),
                      ),
                ],
              ),
            ),
          );
        },
      );

  Widget _actor(bool calm, bool targetOnLeft, double height) {
    final voice = widget.voice;
    return AnimatedBuilder(
      animation: Listenable.merge([
        if (voice != null) ...[
          voice.playbackPosition,
          voice.mediaAudibility,
          voice.clipMouth,
          voice.status
        ],
      ]),
      builder: (context, _) {
        final speaking = voice != null &&
            _request != null &&
            voice.playbackRequestRevision == _request &&
            voice.requestRevision == _request &&
            voice.status.value == VoiceStatus.speaking &&
            voice.mediaAudibility.value;
        final fallback = LumoAnimatedFox(
          size: height * .9,
          moving: false,
          reducedMotion: calm,
          conversationPerformance: true,
          expression: _step == 3
              ? LumoFoxExpression.celebrate
              : _step < 1
                  ? LumoFoxExpression.greet
                  : LumoFoxExpression.explain,
          mouthOverride: speaking && !calm ? voice.clipMouth.value ?? 0 : 0,
        );
        final clip = speaking && voice.identity == LumoVoiceIdentity.freeOffline
            ? LumoVoiceClips.freeLookup(_caption)
            : null;
        return BabyTutorModelView(
            height: height,
            quiet: calm,
            interactive: false,
            fallback: fallback,
            replay: _performance,
            closeUp: true,
            marked: _step < 3,
            line: _step == 3 ? TutorLine.right : TutorLine.bridge,
            mouth: clip?.visemeAt(voice!.mediaPosition) ?? 'rest',
            targetOnLeft: targetOnLeft,
            beforeMotion: _step == 0
                ? const ['tutor_walk_in_place', 'tutor_soft_stop']
                : const [],
            afterMotion: switch (_step) {
              2 when _tryAgain => const [],
              2 when _moved > 0 && _moved < _plan.right => const [
                  'tutor_bend_pickup',
                  'tutor_rest'
                ],
              2 when _moved == _plan.right => const [
                  'tutor_talk_gesture',
                  'tutor_rest'
                ],
              2 => const ['tutor_rest'],
              3 => const ['tutor_laugh', 'tutor_rest'],
              _ => const []
            },
            motionClip: switch (_step) {
              0 || 1 => 'tutor_point_left',
              2 when _tryAgain && _counted > 0 =>
                targetOnLeft ? 'tutor_point_right' : 'tutor_point_left',
              2 when _tryAgain => 'tutor_point_down',
              2 when _moved > 0 => 'tutor_receive',
              2 => 'tutor_encourage',
              _ => 'tutor_joy'
            });
      },
    );
  }

  Widget _marble(double diameter, Color glow, int slot) => ExcludeSemantics(
        child: Container(
          width: diameter,
          height: diameter,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: _tryAgain && slot < _counted
                ? Border.all(color: _sand, width: 3)
                : null,
            gradient: RadialGradient(
              center: const Alignment(-.36, -.44),
              colors: [
                Colors.white,
                glow,
                Color.lerp(glow, Colors.black, .66)!
              ],
            ),
          ),
          child: _tryAgain && slot < _counted
              ? Text('${slot + 1}',
                  style: const TextStyle(
                      color: Colors.black,
                      fontSize: 11,
                      fontWeight: FontWeight.bold))
              : null,
        ),
      );
}

class _TimPainter extends CustomPainter {
  const _TimPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;
    void oval(double x, double y, double w, double h, Color color) {
      canvas.drawOval(Rect.fromLTWH(x, y, w, h), paint..color = color);
    }

    canvas.scale(size.width / 84, size.height / 100);
    oval(8, 88, 66, 8, const Color(0x70122031));
    oval(18, 53, 48, 37, const Color(0xff258a78));
    oval(14, 63, 24, 19, const Color(0xff68c6a9));
    oval(48, 61, 24, 19, const Color(0xff68c6a9));
    oval(11, 42, 16, 16, const Color(0xffd68d6c));
    oval(57, 42, 16, 16, const Color(0xffd68d6c));
    oval(18, 26, 48, 43, const Color(0xffffbf91));
    oval(16, 18, 50, 23, const Color(0xff523347));
    oval(22, 14, 32, 19, const Color(0xff6e4358));
    oval(29, 42, 6, 9, const Color(0xff243044));
    oval(48, 42, 6, 9, const Color(0xff243044));
    canvas.drawArc(
      const Rect.fromLTWH(34, 49, 16, 11),
      .17,
      2.8,
      false,
      paint
        ..color = const Color(0xff9b4352)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );
    paint.style = PaintingStyle.fill;
    oval(26, 70, 32, 9, const Color(0xfff1cc86));
  }

  @override
  bool shouldRepaint(covariant _TimPainter oldDelegate) => false;
}
