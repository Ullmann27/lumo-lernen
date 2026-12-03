import 'package:flutter/material.dart';

import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/design/lumo_design_system.dart';
import '../../../widgets/design/lumo_materials.dart';
import '../../../widgets/design/lumo_scene_artwork.dart';
import '../../../widgets/design/lumo_scene_atmosphere.dart';
import '../../../widgets/fox/lumo_character.dart';
import '../../../widgets/fox/lumo_companion_requests.dart';
import 'lumo_home_life.dart';

/// The greeting, original fox and two working entries share one landscape.
class LumoHomeHero extends StatefulWidget {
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
  State<LumoHomeHero> createState() => _LumoHomeHeroState();
}

class _LumoHomeHeroState extends State<LumoHomeHero> {
  final _lumo = LumoCharacterController();

  String get name => widget.name;
  bool get reduceMotion => widget.reduceMotion;
  VoidCallback get onLearn => widget.onLearn;
  VoidCallback get onTutor => widget.onTutor;

  @override
  void dispose() {
    _lumo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = LumoGreetingScope.of(context);
    if (progress != null) return _hero(progress);
    return LumoStartGreeting(
        reduceMotion: reduceMotion,
        onWave: _lumo.wave,
        builder: (context, greeting) => _hero(greeting),
      );
  }

  Widget _hero(Animation<double> hello) => LayoutBuilder(
        builder: (context, bounds) {
          final width = bounds.maxWidth;
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final largeType = scale > 1.45;
          final compactLandscape = MediaQuery.sizeOf(context).height <= 480 &&
              width >= 480 && !largeType;
          final foxSize = compactLandscape ? 108.0 : (width * .48).clamp(96.0, 226.0);
          // Lumo hops in from the right and then waves.
          final fox = LumoGreetingPart(
            greeting: hello,
            from: 0,
            to: .42,
            offset: Offset(foxSize * 1.25, 0),
            fromScale: .9,
            alignment: Alignment.bottomCenter,
            child: LumoCharacter(
              size: foxSize,
              pose: LumoDesignFoxPose.kartWave,
              intro: false,
              shadow: false,
              idleHops: false,
              child: LumoFoxPose(pose: LumoDesignFoxPose.kartWave, size: foxSize),
              reduceMotion: reduceMotion,
              controller: _lumo,
              onTap: LumoCompanionRequests.instance.requestAppExplanation,
            ),
          );
          final greeting = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LumoGreetingPart(
                greeting: hello,
                from: .18,
                to: .62,
                wipe: true,
                child: Text('Hallo, $name!',
                  key: const ValueKey('home-greeting'),
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: compactLandscape ? 24 : width < 330
                        ? 24
                        : width < 560
                            ? 30
                            : 38,
                    height: 1.08,
                    color: LumoVisualTokens.white,
                    fontWeight: FontWeight.w900,
                  )),
              ),
              const SizedBox(height: 7),
              LumoGreetingPart(
                greeting: hello,
                from: .55,
                to: .9,
                child: const Text('Bereit für ein neues Abenteuer?',
                  style: TextStyle(
                      fontFamily: 'Nunito',
                      color: LumoVisualTokens.white,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                      fontSize: 15)),
              ),
            ],
          );
          // The suggested first step breathes with a soft golden light.
          final tutor = LumoPulseHalo(
            reduceMotion: reduceMotion,
            child: LumoGoldAction(
              key: const ValueKey('home-tutor-start'),
              label: 'Mit Baby-Lumo üben',
              icon: Icons.auto_stories_rounded,
              onPressed: onTutor,
            ),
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
              border: Border.all(color: const Color(0xFF4AACDC)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(1),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(23),
                child: LumoSceneAtmosphere(
                  reduceMotion: reduceMotion,
                  scenery: const LumoSceneArtwork(
                    asset: 'assets/lumo_design/bg/bg_kart.png',
                    alignment: Alignment(0, .78),
                  ),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Color(0xEC08234B),
                          Color(0x9E072143),
                          Color(0x080C2541)
                        ],
                        stops: [0, .45, 1],
                      ),
                    ),
                    child: Stack(children: [
                      Positioned.fill(
                        child: LumoTwinkleField(reduceMotion: reduceMotion),
                      ),
                      Padding(
                      padding: EdgeInsets.all(compactLandscape ? 8 : width < 330 ? 12 : 16),
                      child: compactLandscape
                          ? Row(children: [
                              Expanded(child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  greeting,
                                  const SizedBox(height: 4),
                                  Row(children: [
                                    Flexible(child: tutor),
                                    const SizedBox(width: 8),
                                    learn,
                                  ]),
                                ],
                              )),
                              const SizedBox(width: 8),
                              fox,
                            ])
                          : Column(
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
                    ]),
                  ),
                ),
              ),
            ),
          );
        },
      );
}
