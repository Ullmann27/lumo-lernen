import 'package:flutter/material.dart';

import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/design/lumo_character_stage.dart';
import '../../../widgets/design/lumo_design_system.dart';
import '../../../widgets/design/lumo_materials.dart';
import '../../../widgets/design/lumo_scene_artwork.dart';
import '../../../widgets/design/lumo_scene_atmosphere.dart';
import '../../../widgets/fox/lumo_companion_requests.dart';

/// The greeting, original fox and two working entries share one landscape.
class LumoHomeHero extends StatelessWidget {
  const LumoHomeHero({
    super.key,
    required this.name,
    required this.reduceMotion,
    required this.onLearn,
    required this.onTutor,
  });

  final String name;
  final bool reduceMotion;
  final VoidCallback onLearn;
  final VoidCallback onTutor;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, bounds) {
          final width = bounds.maxWidth;
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final largeType = scale > 1.45;
          final foxSize = (width * .34).clamp(74.0, 164.0);
          final fox = LumoCharacterStage(
            size: foxSize,
            pose: LumoDesignFoxPose.bookWelcome,
            reduceMotion: reduceMotion,
            onTap: LumoCompanionRequests.instance.requestAppExplanation,
          );
          final greeting = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hallo, $name!',
                  key: const ValueKey('home-greeting'),
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: width < 330
                        ? 24
                        : width < 560
                            ? 30
                            : 38,
                    height: 1.08,
                    color: LumoVisualTokens.white,
                    fontWeight: FontWeight.w900,
                  )),
              const SizedBox(height: 7),
              const Text('Bereit für ein neues Abenteuer?',
                  style: TextStyle(
                      fontFamily: 'Nunito',
                      color: LumoVisualTokens.white,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                      fontSize: 15)),
            ],
          );
          final tutor = LumoGoldAction(
            key: const ValueKey('home-tutor-start'),
            label: '7 + 5 mit Baby-Lumo',
            icon: Icons.auto_stories_rounded,
            onPressed: onTutor,
          );
          final learn = OutlinedButton.icon(
            key: const ValueKey('home-start-learning'),
            icon: const Icon(Icons.explore_outlined, size: 20),
            label: const Text('Loslernen'),
            onPressed: onLearn,
            style: OutlinedButton.styleFrom(
              foregroundColor: LumoVisualTokens.white,
              backgroundColor: const Color(0xE80A2944),
              side: const BorderSide(color: Color(0xFF82B7C7)),
              minimumSize: const Size(48, 52),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15)),
            ),
          );
          return DecoratedBox(
            key: const ValueKey('home-adventure-hero'),
            decoration: BoxDecoration(
              color: LumoVisualTokens.glassDeep,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF537F9A)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(1),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(23),
                child: LumoSceneAtmosphere(
                  reduceMotion: reduceMotion,
                  scenery: const LumoSceneArtwork(
                    asset: 'assets/lumo_design/bg/bg_glass_islands.png',
                    alignment: Alignment(0, -.42),
                  ),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Color(0xF40B203A),
                          Color(0xCE10304C),
                          Color(0x280C2541)
                        ],
                        stops: [0, .45, 1],
                      ),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(width < 330 ? 12 : 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (largeType)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                greeting,
                                Align(
                                    alignment: Alignment.centerRight,
                                    child: fox),
                              ],
                            )
                          else
                            Row(children: [
                              Expanded(child: greeting),
                              const SizedBox(width: 8),
                              fox,
                            ]),
                          const SizedBox(height: 10),
                          if (largeType || width / scale < 340)
                            Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  tutor,
                                  const SizedBox(height: 8),
                                  learn,
                                ])
                          else
                            Row(children: [
                              Flexible(flex: 3, child: tutor),
                              const SizedBox(width: 8),
                              learn,
                            ]),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );
}
