import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/lumo_voice.dart';
import '../../../widgets/fox/lumo_animated_fox.dart';
import '../../../widgets/fox/lumo_pointed_object.dart';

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
  });

  final LumoMarblePlan plan;
  final bool enabled, reduceMotion, slow;
  final LumoVoice? voice;

  @override
  State<LumoMarbleTutor> createState() => _LumoMarbleTutorState();
}

class _LumoMarbleTutorState extends State<LumoMarbleTutor> {
  static const _ice = Color(0xff9af0ff);
  static const _sand = Color(0xffffd675);
  static const _ink = Color(0xfff1f7ff);
  static const _muted = Color(0xffa9c5e1);

  int _step = -1;
  int _moved = 0;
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

  void _say() {
    final speech = widget.voice;
    if (speech == null || !speech.isEnabled || _caption.isEmpty) return;
    final before = speech.requestRevision;
    final playing = speech.speak(_caption, speedFactor: widget.slow ? .8 : 1);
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
    _stopOwnAudio();
    setState(() {
      _step = step;
      _tryAgain = false;
      if (step < 1) _moved = 0;
    });
    if (step >= 0) _say();
  }

  void _give() {
    if (_step != 2 || _moved >= _plan.right) return;
    setState(() => _moved++);
    if (_moved == _plan.right) {
      _stopOwnAudio();
      _say();
    }
  }

  void _guess(int answer) {
    if (answer == _plan.total) {
      _go(3);
    } else {
      _stopOwnAudio();
      setState(() => _tryAgain = true);
      _say();
    }
  }

  @override
  void didUpdateWidget(covariant LumoMarbleTutor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled ||
        oldWidget.plan.left != _plan.left ||
        oldWidget.plan.right != _plan.right ||
        oldWidget.voice != widget.voice) {
      _stopOwnAudio();
      _step = -1;
      _moved = 0;
      _tryAgain = false;
    }
  }

  @override
  void dispose() {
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
                      'LUMO LERNCOACH   ·   ${_step + 1} / 4',
                      style: const TextStyle(
                        color: _ice,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _stage(context, calm, duration),
                    const SizedBox(height: 9),
                    _board(calm),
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
                            onPressed: _give,
                            icon: const Icon(Icons.arrow_back_rounded),
                            label: const Text('Eine Kugel geben'),
                          ),
                        if (_step == 2 && _moved == _plan.right)
                          for (final answer in _plan.choices)
                            FilledButton(
                              key: ValueKey('marble-tutor-answer-$answer'),
                              onPressed: () => _guess(answer),
                              child: Text('$answer Kugeln'),
                            ),
                        if (_step == 3)
                          FilledButton.icon(
                            onPressed: () => _go(-1),
                            icon: const Icon(Icons.check),
                            label: const Text('Zurück zur Aufgabe'),
                          ),
                        if (_step > 0)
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
                              _say();
                            },
                            icon: const Icon(Icons.volume_up_outlined),
                            label: const Text('Anhören'),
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
      fontSize: 30,
      height: 1.08,
    );
    final equation = switch (_step) {
      0 => '${_plan.left}',
      1 || 2 => '${_plan.left} + ${_plan.right} = ?',
      _ => '${_plan.left} + ${_plan.right} = ${_plan.total}',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
          LumoPointedObject(
            targetId: 'marble-board-$_step',
            reduceMotion: calm,
            child: Text(
              equation,
              key: const ValueKey('marble-tutor-board'),
              style: style,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stage(
    BuildContext context,
    bool calm,
    Duration duration,
  ) => LayoutBuilder(
    builder: (context, constraints) {
      const height = 172.0;
      final width = constraints.maxWidth;
      final diameter = math.min(20.0, math.max(12.0, (width - 20) / 13));
      double leftSlot(int i) => 8 + (i % 5) * (diameter + 3);
      double rightSlot(int i) =>
          width - 8 - diameter - (i % 5) * (diameter + 3);
      double row(int i) => 118 + (i ~/ 5) * 24.0;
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
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: calm ? 0 : -22, end: 0),
                  duration: duration,
                  builder: (context, offset, _) => Transform.translate(
                    offset: Offset(offset, 0),
                    child: _actor(calm, offset.abs() > .1),
                  ),
                ),
              ),
              if (_step > 0)
                Positioned(
                  top: 2,
                  right: 12,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: calm ? 0 : 35, end: 0),
                    duration: duration,
                    builder: (context, offset, child) => Transform.translate(
                      offset: Offset(offset, 0),
                      child: child,
                    ),
                    child: const Semantics(
                      label: 'Tim, LUMOs Freund',
                      child: CustomPaint(
                        size: Size(84, 100),
                        painter: _TimPainter(),
                      ),
                    ),
                  ),
                ),
              const Positioned(
                left: 16,
                top: 101,
                child: Text(
                  'LUMO',
                  style: TextStyle(color: _ice, fontWeight: FontWeight.w900),
                ),
              ),
              if (_step > 0)
                const Positioned(
                  right: 20,
                  top: 101,
                  child: Text(
                    'TIM',
                    style: TextStyle(color: _sand, fontWeight: FontWeight.w900),
                  ),
                ),
              for (var i = 0; i < _plan.left; i++)
                Positioned(
                  key: ValueKey('marble-tutor-owned-$i'),
                  left: leftSlot(i),
                  top: row(i),
                  child: _marble(diameter, _ice),
                ),
              if (_step > 0)
                for (var i = 0; i < _plan.right; i++)
                  AnimatedPositioned(
                    key: ValueKey('marble-tutor-tim-$i'),
                    duration: duration,
                    curve: Curves.easeInOutCubic,
                    top: i < _moved ? row(_plan.left + i) : row(i),
                    left: i < _moved ? leftSlot(_plan.left + i) : rightSlot(i),
                    child: _marble(diameter, _sand),
                  ),
              if (_step == 2 && _moved < _plan.right)
                Positioned(
                  key: const ValueKey('marble-tutor-tim-touch'),
                  left: width / 2,
                  right: 0,
                  top: 114,
                  bottom: 0,
                  child: ExcludeSemantics(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _give,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );

  Widget _actor(bool calm, bool moving) {
    final voice = widget.voice;
    return AnimatedBuilder(
      animation: Listenable.merge([
        if (voice != null) ...[voice.mediaAudibility, voice.clipMouth],
      ]),
      builder: (context, _) {
        final speaking =
            voice != null &&
            _request != null &&
            voice.playbackRequestRevision == _request &&
            voice.mediaAudibility.value;
        return LumoAnimatedFox(
          size: 98,
          moving: moving,
          reducedMotion: calm,
          conversationPerformance: true,
          expression: _step == 3
              ? LumoFoxExpression.celebrate
              : _step < 1
              ? LumoFoxExpression.greet
              : LumoFoxExpression.explain,
          mouthOverride: speaking && !calm ? voice.clipMouth.value ?? 0 : 0,
        );
      },
    );
  }

  Widget _marble(double diameter, Color glow) => ExcludeSemantics(
    child: Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-.36, -.44),
          colors: [Colors.white, glow, Color.lerp(glow, Colors.black, .66)!],
        ),
      ),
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
