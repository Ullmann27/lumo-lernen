import 'package:flutter/material.dart';

import '../../../widgets/design/lumo_design_system.dart';
import '../../../widgets/design/lumo_scene_artwork.dart';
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
    this.missionTitle,
    this.onMission,
  });

  final String name;
  final bool reduceMotion;
  final VoidCallback onLearn;
  final VoidCallback onTutor;
  final String? missionTitle;
  final VoidCallback? onMission;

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
          final stacked = scale >= 1.7 && width / scale < 240;
          final compact =
              width < 275 || MediaQuery.sizeOf(context).height < 600;
          final foxSize = compact ? 68.0 : (width * .31).clamp(86.0, 155.0);
          final radius = BorderRadius.circular(26);
          final fox = LumoGreetingPart(
            greeting: hello,
            from: 0,
            to: .42,
            offset: const Offset(38, 0),
            fromScale: .94,
            alignment: Alignment.bottomCenter,
            child: LumoCharacter(
              size: foxSize,
              pose: LumoDesignFoxPose.bookWelcome,
              intro: false,
              shadow: false,
              idleHops: false,
              child: LumoFoxPose(
                  pose: LumoDesignFoxPose.bookWelcome, size: foxSize),
              reduceMotion: reduceMotion,
              controller: _lumo,
              onTap: LumoCompanionRequests.instance.requestAppExplanation,
            ),
          );
          final greeting = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!compact && !stacked)
                const Text('LUMOS LERNREISE',
                    style: TextStyle(
                      color: Color(0xFF96EDE4),
                      fontFamily: 'Nunito',
                      fontSize: 11,
                      letterSpacing: 1.8,
                      fontWeight: FontWeight.w900,
                    )),
              if (!compact && !stacked) const SizedBox(height: 8),
              Text(
                'Hallo, $name!',
                key: const ValueKey('home-greeting'),
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Nunito',
                  fontSize: compact
                      ? 20
                      : width < 360
                          ? 26
                          : 34,
                  height: 1.08,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 7),
              const Text('Bereit für ein neues Abenteuer?',
                  style: TextStyle(
                    color: Color(0xFFD8E8FF),
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  )),
            ],
          );
          final tutor = _shortcut(
            key: const ValueKey('home-tutor-start'),
            icon: Icons.auto_stories_rounded,
            label: 'Mit Baby-Lumo üben',
            onTap: onTutor,
          );
          final learn = _shortcut(
            key: const ValueKey('home-start-learning'),
            icon: Icons.explore_outlined,
            label: 'Loslernen',
            onTap: onLearn,
          );
          return DecoratedBox(
            key: const ValueKey('home-adventure-hero'),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: const Color(0xFF467A97)),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x55000000),
                    blurRadius: 18,
                    offset: Offset(0, 8))
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: Stack(
                children: [
                  const Positioned.fill(
                      child: LumoSceneArtwork(
                    asset: 'assets/lumo_design/bg/bg_learn.png',
                    alignment: Alignment.centerRight,
                  )),
                  const Positioned.fill(
                      child: DecoratedBox(
                          decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFA0A2444),
                        Color(0xE0153F5E),
                        Color(0xFC071D39)
                      ],
                    ),
                  ))),
                  Positioned.fill(
                      child: IgnorePointer(
                    child: LumoTwinkleField(reduceMotion: reduceMotion),
                  )),
                  Padding(
                    padding: EdgeInsets.all(width < 330 ? 12 : 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (stacked) ...[
                          greeting,
                          Align(alignment: Alignment.centerRight, child: fox),
                        ] else
                          Row(children: [
                            Expanded(child: greeting),
                            const SizedBox(width: 8),
                            fox,
                          ]),
                        if (widget.onMission != null &&
                            widget.missionTitle != null) ...[
                          const SizedBox(height: 10),
                          LumoHomeMissionButton(
                              title: widget.missionTitle!,
                              onTap: widget.onMission!),
                        ],
                        const SizedBox(height: 10),
                        if (width / scale < 340) ...[
                          tutor,
                          const SizedBox(height: 7),
                          learn,
                        ] else
                          Row(children: [
                            Expanded(child: tutor),
                            const SizedBox(width: 8),
                            Expanded(child: learn),
                          ]),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

  Widget _shortcut({
    required Key key,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) =>
      OutlinedButton.icon(
        key: key,
        onPressed: onTap,
        icon: Icon(icon, size: 19),
        label: Text(label, textAlign: TextAlign.center),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: Colors.white,
          backgroundColor: const Color(0x97304D66),
          side: const BorderSide(color: Color(0xFF6D96AC)),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(
              fontFamily: 'Nunito', fontWeight: FontWeight.w800),
        ),
      );
}

class LumoHomeMissionButton extends StatelessWidget {
  const LumoHomeMissionButton(
      {super.key, required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FilledButton(
        key: const ValueKey('home-today-practice'),
        onPressed: onTap,
        style: FilledButton.styleFrom(
          foregroundColor: const Color(0xFF132D49),
          backgroundColor: const Color(0xFFFFD978),
          minimumSize: const Size(48, 72),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Row(children: [
          const Icon(Icons.bolt_rounded, size: 25),
          const SizedBox(width: 9),
          Expanded(
              child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('DEIN NÄCHSTER SCHRITT',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 10,
                    letterSpacing: .9,
                    fontWeight: FontWeight.w900,
                  )),
              Text(title,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 17,
                    height: 1.18,
                    fontWeight: FontWeight.w900,
                  )),
            ],
          )),
          const SizedBox(width: 7),
          const Icon(Icons.arrow_forward_rounded, size: 20),
        ]),
      );
}
