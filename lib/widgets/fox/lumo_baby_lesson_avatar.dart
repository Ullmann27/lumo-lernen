import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/lumo_voice.dart';
import 'lumo_animated_fox.dart';
import 'lumo_character.dart';

enum _Cue {
  ready('Du schaffst das!', Icons.auto_awesome_rounded, Color(0xFFA9D7FF),
      LumoFoxExpression.idle),
  greeting('Hallo!', Icons.waving_hand_rounded, Color(0xFFFFDD9C),
      LumoFoxExpression.greet),
  listening('Ich höre zu', Icons.hearing_rounded, Color(0xFFB5E5FF),
      LumoFoxExpression.idle),
  thinking('Ich denke mit', Icons.lightbulb_outline_rounded, Color(0xFFE2CEFF),
      LumoFoxExpression.think),
  explaining('Schau mit mir', Icons.chat_bubble_outline_rounded,
      Color(0xFFB5E5FF), LumoFoxExpression.explain),
  retry('Versuch’s noch mal', Icons.favorite_rounded, Color(0xFFFFDBB4),
      LumoFoxExpression.comfort),
  correct('Gut gemacht!', Icons.star_rounded, Color(0xFFFFDD9C),
      LumoFoxExpression.celebrate);

  const _Cue(this.label, this.icon, this.ink, this.expression);
  final String label;
  final IconData icon;
  final Color ink;
  final LumoFoxExpression expression;
}

/// Baby-LUMO in the actual learning header. The lesson owns answer events and
/// audio. This portrait does not grade work, speak, or open the microphone.
class LumoBabyLessonAvatar extends StatefulWidget {
  const LumoBabyLessonAvatar({
    super.key,
    required this.taskId,
    required this.controller,
    required this.listening,
    required this.reduceMotion,
    this.explaining = false,
    this.voice,
    this.ownsPlayback,
  });

  final String taskId;
  final LumoCharacterController controller;
  final bool listening, reduceMotion, explaining;
  final LumoVoice? voice;
  final bool Function()? ownsPlayback;

  @override
  State<LumoBabyLessonAvatar> createState() => _LumoBabyLessonAvatarState();
}

class _LumoBabyLessonAvatarState extends State<LumoBabyLessonAvatar> {
  _Cue? _reaction;
  Timer? _reactionTimer;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_react);
  }

  @override
  void didUpdateWidget(LumoBabyLessonAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_react);
      widget.controller.addListener(_react);
    }
    if (oldWidget.taskId != widget.taskId ||
        oldWidget.controller != widget.controller) {
      _reactionTimer?.cancel();
      _reaction = null;
    }
  }

  void _react() {
    final cue = switch (widget.controller.pending) {
      LumoCharacterAction.hello || LumoCharacterAction.wave => _Cue.greeting,
      LumoCharacterAction.think => _Cue.thinking,
      LumoCharacterAction.cheer => _Cue.correct,
      LumoCharacterAction.comfort => _Cue.retry,
      LumoCharacterAction.talk || LumoCharacterAction.wiggle || null => null,
    };
    if (cue == null) return;
    _reactionTimer?.cancel();
    setState(() => _reaction = cue);
    _reactionTimer = Timer(const Duration(milliseconds: 2200), () {
      setState(() => _reaction = null);
    });
  }

  @override
  void dispose() {
    _reactionTimer?.cancel();
    widget.controller.removeListener(_react);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final voice = widget.voice;
    final active = ModalRoute.isCurrentOf(context) ?? true;
    final quiet =
        widget.reduceMotion || MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: Listenable.merge([
        if (voice != null) ...[
          voice.status,
          voice.mediaAudibility,
          voice.clipMouth
        ],
      ]),
      builder: (context, _) {
        final speaking = active &&
            !widget.listening &&
            voice != null &&
            voice.status.value == VoiceStatus.speaking &&
            voice.mediaAudibility.value &&
            (widget.ownsPlayback?.call() ?? false);
        final cue = !active
            ? _Cue.ready
            : widget.listening
                ? _Cue.listening
                : _reaction == _Cue.correct || _reaction == _Cue.retry
                    ? _reaction!
                    : speaking || widget.explaining
                        ? _Cue.explaining
                        : _reaction ?? _Cue.ready;
        return Semantics(
          label: 'Baby Lumo',
          button: true,
          child: GestureDetector(
            onTap: widget.controller.wave,
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: 106,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: RadialGradient(
                          colors: [Color(0x866B47A3), Color(0x006B47A3)]),
                    ),
                    child: LumoAnimatedFox(
                      key: const ValueKey('lesson-baby-lumo-original-rig'),
                      size: 96,
                      moving: false,
                      active: active,
                      reducedMotion: quiet,
                      expression: cue.expression,
                      conversationPerformance: true,
                      mouthOverride:
                          speaking && !quiet ? voice.clipMouth.value ?? 0 : 0,
                    ),
                  ),
                  Container(
                    constraints: const BoxConstraints(minHeight: 24),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF202043),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: cue.ink.withValues(alpha: .44)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(cue.icon,
                            key: cue == _Cue.ready
                                ? const ValueKey('lesson-encouragement-sparkle')
                                : null,
                            size: 12,
                            color: cue.ink),
                        const SizedBox(width: 4),
                        Flexible(
                            child: Text(cue.label,
                                key: const ValueKey('lesson-baby-lumo-cue'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontFamily: 'Nunito',
                                    color: cue.ink,
                                    fontSize: 11,
                                    height: 1.15,
                                    fontWeight: FontWeight.w900))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
