import 'package:flutter/material.dart';

import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/design/lumo_design_system.dart';

const _kartImage = 'assets/lumo_design/characters/kart_side.webp';
const _waveImage = 'assets/lumo_design/fox/fox_kart_wave.png';

/// The lesson as a short race: the progress segments are the track, Lumo's
/// kart stands at the current task and the flag waits at the end. Several
/// right answers in a row light the turbo. Uses the real task count only.
class LumoLearningRide extends StatelessWidget {
  const LumoLearningRide({
    super.key,
    required this.currentStep,
    required this.totalSteps,
    required this.streak,
    required this.reduceMotion,
  });

  final int currentStep;
  final int totalSteps;

  /// Tasks in a row that were right at the first try.
  final int streak;
  final bool reduceMotion;

  static const turboFrom = 3;

  @override
  Widget build(BuildContext context) {
    final total = totalSteps < 1 ? 1 : totalSteps;
    final segments = total < 10 ? total : 10;
    final filled = (currentStep / total * segments).ceil();
    // Task 1 starts at the left, the last task stands just before the flag.
    final position =
        total <= 1 ? 0.0 : ((currentStep - 1) / (total - 1)).clamp(0.0, 1.0);
    final turbo = streak >= turboFrom;
    final duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 650);
    return Semantics(
      label: 'Lumos Kart bei Aufgabe $currentStep von $total',
      child: ExcludeSemantics(
        child: SizedBox(
          height: 36,
          child: Row(children: [
            Expanded(
              child: LayoutBuilder(builder: (context, constraints) {
                const kartWidth = 54.0;
                final travel =
                    (constraints.maxWidth - kartWidth).clamp(0.0, 1e9);
                return Stack(clipBehavior: Clip.none, children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 3,
                    child: Row(children: [
                      for (var i = 0; i < segments; i++)
                        Expanded(
                          child: AnimatedContainer(
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 450),
                            curve: Curves.easeOutCubic,
                            height: 10,
                            margin:
                                const EdgeInsets.symmetric(horizontal: 1.2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(5),
                              color: i < filled
                                  ? LumoVisualTokens.cyanBright
                                  : const Color(0xFF16365F),
                              boxShadow: i < filled
                                  ? [
                                      BoxShadow(
                                        color: LumoVisualTokens.cyan
                                            .withValues(alpha: .68),
                                        blurRadius: 8,
                                      ),
                                    ]
                                  : null,
                            ),
                          ),
                        ),
                    ]),
                  ),
                  AnimatedPositioned(
                    key: const ValueKey('learning-ride-kart'),
                    duration: duration,
                    curve: Curves.easeOutBack,
                    left: travel * position,
                    bottom: 6,
                    width: kartWidth,
                    height: 26,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: turbo
                            ? [
                                BoxShadow(
                                  color:
                                      LumoVisualTokens.gold.withValues(alpha: .75),
                                  blurRadius: 16,
                                  spreadRadius: 1,
                                  offset: const Offset(-8, 2),
                                ),
                              ]
                            : const [],
                      ),
                      child: Image.asset(_kartImage,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium),
                    ),
                  ),
                ]);
              }),
            ),
            const SizedBox(width: 4),
            const Padding(
              padding: EdgeInsets.only(bottom: 2),
              child: Icon(Icons.sports_score_rounded,
                  key: ValueKey('learning-ride-flag'),
                  color: LumoVisualTokens.gold,
                  size: 24),
            ),
          ]),
        ),
      ),
    );
  }
}

/// A short cheer when the child solved several tasks in a row at the first
/// try. It covers nothing the child needs and goes away by itself.
class LumoStreakBurst extends StatelessWidget {
  const LumoStreakBurst({
    super.key,
    required this.count,
    required this.reduceMotion,
  });

  final int count;
  final bool reduceMotion;

  static String message(int count) => count >= 10
      ? 'Super-Turbo! $count Aufgaben hintereinander gleich richtig!'
      : 'Turbo! $count Aufgaben hintereinander gleich richtig!';

  @override
  Widget build(BuildContext context) {
    final card = LumoGlassCard(
      padding: const EdgeInsets.fromLTRB(10, 8, 16, 8),
      radius: 22,
      borderColor: LumoVisualTokens.gold,
      // Solid enough that the title behind it does not show through.
      surfaceOpacity: .96,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Image.asset(_waveImage, width: 58, height: 58),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            message(count),
            key: const ValueKey('learning-streak-burst'),
            style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: LumoVisualTokens.goldLight,
              height: 1.2,
            ),
          ),
        ),
      ]),
    );
    if (reduceMotion) return card;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutBack,
      builder: (_, t, child) => Transform.translate(
        offset: Offset(0, -24 * (1 - t)),
        child: Transform.scale(scale: .85 + .15 * t, child: child),
      ),
      child: card,
    );
  }
}
