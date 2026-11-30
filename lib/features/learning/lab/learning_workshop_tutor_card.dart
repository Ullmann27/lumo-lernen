import 'package:flutter/material.dart';

import '../../../core/lumo_learning_narration.dart';
import '../../../core/lumo_voice.dart';
import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/fox/lumo_animated_fox.dart';

/// A view over the guide's page-owned narration; it creates no audio service.
class LearningWorkshopTutorCard extends StatelessWidget {
  const LearningWorkshopTutorCard({
    super.key,
    required this.narration,
    required this.active,
    required this.voiceEnabled,
    required this.reduceMotion,
    required this.step,
    required this.stepCount,
    required this.onRead,
    required this.onSlower,
    required this.onRepeat,
    required this.onPause,
  });

  final LumoLearningNarration narration;
  final bool active, voiceEnabled, reduceMotion;
  final int step, stepCount;
  final VoidCallback onRead, onSlower, onRepeat, onPause;

  @override
  Widget build(BuildContext context) {
    final voice = LumoVoice.instance;
    return AnimatedBuilder(
      animation: Listenable.merge([
        narration,
        voice.status,
        voice.clipMouth,
        voice.mediaAudibility,
        voice.lastError,
      ]),
      builder: (context, _) {
        final canRead = active && voiceEnabled && voice.isEnabled;
        final speaking = active && narration.avatarAudioActive;
        final preparing = active && narration.isActive && !speaking;
        final quiet = reduceMotion || MediaQuery.disableAnimationsOf(context);
        final status = !active
            ? 'Lumo macht Pause.'
            : !voiceEnabled
            ? 'Wir lesen gemeinsam. Die Stimme ist ausgeschaltet.'
            : narration.isPaused
            ? 'Wir machen Pause. Du kannst noch einmal zuhören.'
            : speaking
            ? 'Lumo liest diesen Schritt vor.'
            : preparing
            ? 'Lumo bereitet das Vorlesen vor.'
            : 'Du bestimmst das Tempo. Wir gehen Schritt für Schritt.';
        final failed =
            narration.currentText != null &&
            !narration.isActive &&
            !narration.isPaused &&
            voice.lastError.value != null;
        return Container(
          key: const ValueKey('workshop-tutor-card'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF333366), Color(0xFF123C5A)],
            ),
            border: Border.all(color: const Color(0xFF8A97CD)),
          ),
          child: LayoutBuilder(
            builder: (context, bounds) {
              final stacked =
                  bounds.maxWidth < 430 ||
                  MediaQuery.textScalerOf(context).scale(16) > 24;
              final fox = Semantics(
                image: true,
                label: 'Baby Lumo, dein Lernfuchs im violetten Pullover',
                child: ExcludeSemantics(
                  child: LumoAnimatedFox(
                    key: const ValueKey('workshop-tutor-original-baby'),
                    moving: false,
                    active: active,
                    reducedMotion: quiet,
                    conversationPerformance: true,
                    mouthOverride: speaking ? narration.avatarMouth : 0,
                    expression: speaking
                        ? LumoFoxExpression.explain
                        : preparing
                        ? LumoFoxExpression.think
                        : LumoFoxExpression.greet,
                    size: stacked ? 132 : 152,
                  ),
                ),
              );
              final controls = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Lumo erklärt mit dir',
                    style: TextStyle(
                      color: LumoVisualTokens.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Schritt $step von $stepCount',
                    style: const TextStyle(
                      color: LumoVisualTokens.cyanBright,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    status,
                    key: const ValueKey('workshop-tutor-status'),
                    style: const TextStyle(
                      color: Color(0xFFE0E9FA),
                      fontSize: 16,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        key: const ValueKey('workshop-tutor-read'),
                        onPressed: canRead ? onRead : null,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        icon: const Icon(Icons.volume_up_rounded),
                        label: const Text('Vorlesen'),
                      ),
                      OutlinedButton.icon(
                        key: const ValueKey('workshop-tutor-slower'),
                        onPressed: canRead ? onSlower : null,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          foregroundColor: LumoVisualTokens.white,
                        ),
                        icon: const Icon(Icons.slow_motion_video_rounded),
                        label: const Text('Langsamer'),
                      ),
                      if (narration.isActive)
                        OutlinedButton.icon(
                          key: const ValueKey('workshop-tutor-pause'),
                          onPressed: active ? onPause : null,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            foregroundColor: LumoVisualTokens.white,
                          ),
                          icon: const Icon(Icons.pause_rounded),
                          label: const Text('Pause'),
                        ),
                      if (narration.currentText != null && !narration.isActive)
                        OutlinedButton.icon(
                          key: const ValueKey('workshop-tutor-repeat'),
                          onPressed: canRead ? onRepeat : null,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            foregroundColor: LumoVisualTokens.white,
                          ),
                          icon: const Icon(Icons.replay_rounded),
                          label: const Text('Noch einmal'),
                        ),
                    ],
                  ),
                  if (failed) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Vorlesen ist gerade nicht verfügbar. '
                      'Die Erklärung und alle Hinweise stehen hier zum Lesen.',
                      key: ValueKey('workshop-tutor-audio-unavailable'),
                      style: TextStyle(
                        color: Color(0xFFFFD182),
                        fontSize: 16,
                        height: 1.4,
                      ),
                    ),
                  ],
                ],
              );
              return stacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(child: fox),
                        const SizedBox(height: 8),
                        controls,
                      ],
                    )
                  : Row(
                      children: [
                        fox,
                        const SizedBox(width: 16),
                        Expanded(child: controls),
                      ],
                    );
            },
          ),
        );
      },
    );
  }
}
