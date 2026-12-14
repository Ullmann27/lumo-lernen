import 'package:flutter/material.dart';
import '../../core/lumo_voice.dart';
import '../../core/lumo_voice_clips.dart';
import 'baby_tutor_audio.dart';
import 'baby_tutor_mesh.dart';
import 'baby_tutor_stage.dart';
import 'lumo_board_pointing.dart';

/// The owner supplies only its own currently playing sentence. Unrelated
/// narration must never move this fox's mouth.
class LessonPresenter extends StatelessWidget {
  const LessonPresenter(
      {super.key,
      required this.size,
      required this.height,
      required this.voice,
      required this.ownedText,
      required this.beat,
      required this.quiet,
      this.entrance = false,
      this.walkingOnBoard = false,
      this.pointing = true,
      this.listening = false,
      this.thinking = false,
      this.watchingBoard = false,
      this.groundedPraise = false,
      this.loadingPortraitAsset,
      this.aim,
      this.chalkContact = 0,
      this.chalkTurn = 0,
      this.chalkPin,
      this.chalkApplause = false,
      this.containedSpeech = false,
      this.outcome});
  final double size, height;
  final LumoVoice? voice;
  final String? Function() ownedText;
  final int beat;
  final bool quiet, entrance, pointing, listening, thinking, groundedPraise;
  final bool? outcome;
  final String? loadingPortraitAsset;
  final LumoBoardAim? aim;
  final double chalkContact, chalkTurn;
  final Offset? chalkPin;
  final bool chalkApplause, containedSpeech;
  final bool watchingBoard, walkingOnBoard;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        child: AnimatedBuilder(
          animation: Listenable.merge([
            if (voice != null) ...[
              voice!.playbackPosition,
              voice!.clipMouth,
              voice!.status,
              voice!.mediaAudibility,
            ],
          ]),
          builder: (context, _) {
            final audibleText = voice == null ? null : ownedText();
            final speaking = voice != null &&
                voice!.status.value == VoiceStatus.speaking &&
                voice!.mediaAudible &&
                audibleText != null;
            final clip =
                speaking && voice!.identity == LumoVoiceIdentity.freeOffline
                    ? voice!.currentRecordedClip ??
                        LumoVoiceClips.freeLookup(audibleText)
                    : null;
            // Lumo walks to the board, waves, explains with
            // his hands and shows the marked part. Each new
            // hint starts a fresh gesture.
            return BabyTutorModelView(
              height: height,
              closeUp: true,
              interactive: false,
              aim: aim,
              chalkContact: chalkContact,
              chalkTurn: chalkTurn,
              chalkPin: chalkPin,
              chalkApplause: chalkApplause,
              fallback: loadingPortraitAsset == null
                  ? null
                  : Image.asset(
                      loadingPortraitAsset!,
                      key: const ValueKey('lumo-original-loading-portrait'),
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
              act: TutorAct(
                // Keep the original mouth cues without an oversized
                // talking-arm gesture on a tight shared-board stage.
                speaking: speaking && !containedSpeech,
                mood: outcome == true
                    ? TutorMood.right
                    : outcome == false
                        ? TutorMood.wrong
                        : TutorMood.neutral,
                entrance: entrance,
                walkingOnBoard: walkingOnBoard,
                pointing: pointing,
                listening: listening,
                thinking: thinking,
                watchingBoard: watchingBoard,
                beat: beat,
                groundedPraise: groundedPraise,
              ),
              line: outcome == true
                  ? TutorLine.right
                  : outcome == false
                      ? TutorLine.wrong
                      : TutorLine.bridge,
              marked: true,
              mouth: !speaking
                  ? 'rest'
                  : clip?.visemes != null
                      ? clip!.visemeAt(voice!.mediaPosition)
                      : voice!.estimatedMouth ??
                          TutorAct.mouthFor(voice!.clipMouth.value),
              quiet: quiet || MediaQuery.disableAnimationsOf(context),
            );
          },
        ),
      );
}
