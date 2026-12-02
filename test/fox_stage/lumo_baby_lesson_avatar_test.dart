import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/widgets/fox/lumo_animated_fox.dart';
import 'package:lumo_lernen/widgets/fox/lumo_baby_lesson_avatar.dart';
import 'package:lumo_lernen/widgets/fox/lumo_character.dart';

class _Playback extends Fake implements LumoVoice {
  @override
  final status = ValueNotifier<VoiceStatus>(VoiceStatus.idle);
  @override
  final mediaAudibility = ValueNotifier<bool>(false);
  @override
  final clipMouth = ValueNotifier<double?>(null);

  void dispose() {
    status.dispose();
    mediaAudibility.dispose();
    clipMouth.dispose();
  }
}

void main() {
  testWidgets('only confirmed, owned and audible playback opens the mouth',
      (tester) async {
    final controller = LumoCharacterController();
    final voice = _Playback();
    addTearDown(controller.dispose);
    addTearDown(voice.dispose);
    var owns = false;
    Future<void> show({bool listening = false, bool quiet = false}) =>
        tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: LumoBabyLessonAvatar(
              taskId: 'live',
              controller: controller,
              listening: listening,
              reduceMotion: quiet,
              voice: voice,
              ownsPlayback: () => owns,
            ),
          ),
        ));
    LumoAnimatedFox fox() =>
        tester.widget<LumoAnimatedFox>(find.byType(LumoAnimatedFox));
    await show();
    controller.talk();
    voice.status.value = VoiceStatus.preparing;
    voice.clipMouth.value = .6;
    await tester.pump();
    expect(fox().mouthOverride, 0);
    voice.status.value = VoiceStatus.speaking;
    voice.mediaAudibility.value = true;
    await tester.pump();
    expect(fox().mouthOverride, 0, reason: 'another route owns that audio');
    owns = true;
    voice.clipMouth.value = .7;
    await tester.pump();
    expect(fox().mouthOverride, .7);
    expect(fox().expression, LumoFoxExpression.explain);
    await show(listening: true);
    expect(find.text('Ich höre zu'), findsOneWidget);
    expect(fox().mouthOverride, 0);
    await show(quiet: true);
    expect(fox().mouthOverride, 0);
    expect(fox().reducedMotion, isTrue);
    await show();
    voice.mediaAudibility.value = false;
    await tester.pump();
    expect(fox().mouthOverride, 0);
    voice.mediaAudibility.value = true;
    voice.status.value = VoiceStatus.paused;
    await tester.pump();
    expect(fox().mouthOverride, 0);
  });
}
