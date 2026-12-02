import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_mesh.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_motion.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/learning/widgets/lumo_marble_plan.dart';
import 'package:lumo_lernen/features/learning/widgets/lumo_marble_tutor.dart';

class _WorkshopVoice extends Fake implements LumoVoice {
  @override
  int requestRevision = 0;
  @override
  int? playbackRequestRevision;
  @override
  final playbackPosition = ValueNotifier(Duration.zero);
  @override
  Duration get mediaPosition => playbackPosition.value;
  @override
  final clipMouth = ValueNotifier<double?>(0);
  @override
  final mediaAudibility = ValueNotifier(false);
  @override
  final status = ValueNotifier(VoiceStatus.idle);
  @override
  bool get isEnabled => true;
  @override
  LumoVoiceIdentity get identity => LumoVoiceIdentity.freeOffline;
  double speed = 1;
  int stops = 0;
  @override
  Future<void> speak(String text,
      {VoiceStyle style = VoiceStyle.warm,
      bool waitForCompletion = false,
      bool freshLocalAudio = false,
      double speedFactor = 1}) async {
    speed = speedFactor;
    playbackRequestRevision = ++requestRevision;
    status.value = VoiceStatus.speaking;
  }

  @override
  Future<void> stop() async {
    stops++;
    requestRevision++;
    status.value = VoiceStatus.idle;
    mediaAudibility.value = false;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(LumoVoiceClips.ensureFreeLoaded);
  test(
      'mobile rig moves the violet mesh and all workshop lines have locally measured visemes',
      () async {
    final motion = await BabyTutorMotion.load();
    final mesh = await BabyTutorMesh.load();
    expect(motion.joints, 27);
    expect(motion.vertices, mesh.vertexCount);
    expect(motion.clips.length, 13);
    for (final clip in motion.clips.keys) {
      final first = Float32List.fromList(mesh.xyz);
      final middle = Float32List.fromList(mesh.xyz);
      motion.deform(first, clip, 0);
      motion.deform(middle, clip, .43);
      expect(middle.every((p) => p.isFinite), isTrue);
      expect(
          [
            for (var i = 0; i < first.length; i++)
              if ((first[i] - middle[i]).abs() > .0001) i
          ].length,
          greaterThan(40),
          reason: clip);
    }
    final plan = LumoMarblePlan.forAddition(2, 2)!;
    final shapes = <String>{};
    for (final text in [
      plan.opening,
      plan.arrival,
      plan.handover,
      plan.question,
      plan.hint,
      plan.solution
    ]) {
      final clip = LumoVoiceClips.freeLookup(text)!;
      final used = clip.visemes!.split('').toSet()..remove('X');
      expect(used.length, greaterThanOrEqualTo(2));
      shapes.addAll(used);
      expect(clip.visemeAt(clip.duration + const Duration(seconds: 1)), 'rest');
    }
    expect(shapes, containsAll(['A', 'E', 'F', 'M', 'O']));
  });

  testWidgets(
      'only audible owned speech moves the mouth, repeat is slower and close releases the owner',
      (tester) async {
    final plan = LumoMarblePlan.forAddition(2, 2)!;
    final voice = _WorkshopVoice();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: LumoMarbleTutor(plan: plan, voice: voice)))));
    await tester.tap(find.byKey(const ValueKey('marble-tutor-open')));
    await tester.pump();
    String mouth() => tester
        .widget<BabyTutorModelView>(find.byType(BabyTutorModelView))
        .mouth;
    final clip = LumoVoiceClips.freeLookup(plan.opening)!;
    Duration cue = Duration.zero;
    for (int i = 0; i < clip.duration.inMilliseconds; i += 50) {
      cue = Duration(milliseconds: i);
      if (clip.visemeAt(cue) != 'rest') break;
    }
    voice.playbackPosition.value = cue;
    await tester.pump();
    expect(mouth(), 'rest');
    voice.mediaAudibility.value = true;
    await tester.pump();
    expect(mouth(), clip.visemeAt(cue));
    expect(mouth(), isNot('rest'));
    final repeat = find.widgetWithText(TextButton, 'Noch einmal');
    await tester.ensureVisible(repeat);
    await tester.tap(repeat);
    await tester.pump();
    expect(voice.speed, lessThan(1));
    expect(voice.stops, 1);
    voice.playbackRequestRevision = ++voice.requestRevision;
    voice.mediaAudibility.value = true;
    await tester.pump();
    expect(mouth(), 'rest');
    final close = find.byKey(const ValueKey('marble-tutor-close'));
    await tester.ensureVisible(close);
    await tester.tap(close);
    await tester.pump();
    expect(voice.stops, 1, reason: 'another task owns the transport');
    await tester.tap(find.byKey(const ValueKey('marble-tutor-open')));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    expect(voice.stops, 2);
  });
  test('every valid first-grade pair has three unique plausible choices', () {
    for (var a = -1; a <= 12; a++) {
      for (var b = -1; b <= 12; b++) {
        final plan = LumoMarblePlan.forAddition(a, b);
        final valid = a > 0 && b > 0 && a + b <= 10;
        expect(plan != null, valid);
        if (plan != null) {
          expect(plan.total, a + b);
          expect(plan.choices.toSet(), hasLength(3));
          expect(plan.choices, contains(a + b));
          expect(plan.choices.every((n) => n >= 1 && n <= 10), isTrue);
        }
      }
    }
  });

  testWidgets('Lumo and Tim guide 2 + 2 without revealing the answer early', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final plan = LumoMarblePlan.forAddition(2, 2)!;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LumoMarbleTutor(plan: plan, reduceMotion: true),
          ),
        ),
      ),
    );
    Future<void> tap(String key) async {
      final target = find.byKey(ValueKey(key));
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));
    }

    await tap('marble-tutor-open');
    expect(find.text('TIM'), findsNothing);
    await tap('marble-tutor-next');
    expect(find.text('TIM'), findsOneWidget);
    expect(find.text('2 + 2 = ?'), findsOneWidget);
    await tap('marble-tutor-next');
    await tap('marble-tutor-give');
    expect(find.byKey(const ValueKey('marble-tutor-answer-4')), findsNothing);
    await tap('marble-tutor-give');
    await tap('marble-tutor-answer-3');
    expect(find.text(plan.hint), findsOneWidget);
    expect(find.text('2 + 2 = 4'), findsNothing);
    await tap('marble-tutor-answer-4');
    expect(find.text(plan.solution), findsOneWidget);
    expect(find.text('2 + 2 = 4'), findsOneWidget);
    await tap('marble-tutor-restart');
    expect(find.text(plan.opening), findsOneWidget);
    await tap('marble-tutor-close');
    expect(find.text('Mit Lumo und Tim üben'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
