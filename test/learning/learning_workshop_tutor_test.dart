import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_catalog.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_guide_screen.dart';
import 'package:lumo_lernen/widgets/fox/lumo_animated_fox.dart';

import '../helpers/learning_workshop_model_harness.dart';
import '../helpers/lumo_native_audio_harness.dart';

/// Native audio acknowledgements are simulated. These cases prove lifecycle,
/// ownership and UI contracts, not actual sound or lip sync on an Android phone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final voice = LumoVoice.instance;
  final native = LumoNativeAudioHarness();
  final navigatorKey = GlobalKey<NavigatorState>();
  late LumoAppState app;
  const firstText = 'Lege drei Steine und dann zwei Steine dazu.';
  const secondText = 'Zähle alle fünf Steine genau einmal.';
  const foreignText = 'Eine andere Seite spricht jetzt.';
  const guide = WorkshopGuide(
    id: 'tutor-lifecycle-fixture',
    grade: 1,
    subject: 'Mathematik',
    unit: 'Plus bis 10',
    title: 'Gemeinsam zählen',
    goal: 'Wir legen zwei kleine Mengen zusammen.',
    steps: [
      WorkshopStep('Zusammenlegen', firstText, ['3 + 2']),
      WorkshopStep('Zählen', secondText, ['5']),
    ],
    mistake: 'Zähle jeden Stein genau einmal.',
    challenge: 'Wie viel ist 3 + 2?',
    answers: ['5'],
    answerExplanation: 'Zusammen sind es fünf Steine.',
  );

  setUpAll(() {
    native.install();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('lumo_lernen/diagnostics'),
      (call) async => call.method == 'mediaAudible',
    );
  });

  Future<void> mount(
    WidgetTester tester, {
    Size size = const Size(600, 1100),
    double scale = 1,
    bool enabled = true,
  }) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.runAsync(() async {
      app = LumoAppState();
      await app.school.setActiveStudent('tutor-child-a');
      await app.hydrateFromWallet();
      await app.loadLearningProfile();
      app.update(app.state.copyWith(grade: 1));
      app.updateSettings(
        AppSettings(
          voiceEnabled: enabled,
          autoReadEnabled: false,
          reduceAnimations: true,
          calmMode: true,
        ),
      );
      await voice.configure(
        identity: LumoVoiceIdentity.freeOffline,
        enabled: enabled,
        cloudVoiceEnabled: false,
        localVoiceLicenseAccepted: false,
      );
      await voice.stop();
      voice.clipsEnabled = true;
      LumoVoiceClips.debugSetFreeCatalog({
        for (final (index, text) in [
          firstText,
          secondText,
          foreignText,
        ].indexed)
          LumoVoiceClips.keyFor(text): LumoVoiceClip(
            id: 'workshop-tutor-fixture-$index',
            text: text,
            duration: const Duration(seconds: 30),
            envelope: const [.2, .8, .4],
            fps: 20,
            assetDirectory: 'audio/voice/lumo_free',
          ),
      });
    });
    native.calls.clear();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        theme: LumoAppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: LearningWorkshopGuideScreen(appState: app, guide: guide),
      ),
    );
    await workshopFrames(tester);
    addTearDown(() async {
      debugPrint('B2 diagnostic: before teardown unmount');
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      debugPrint('B2 diagnostic: before teardown voice stop');
      final stopping = voice.stop();
      await workshopFrames(tester);
      await stopping;
      debugPrint('B2 diagnostic: after teardown voice stop');
      LumoVoiceClips.debugSetFreeCatalog(null);
      app.dispose();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
  }

  Future<void> tutorTap(WidgetTester tester, String key) async {
    await workshopShow(tester, key);
    final finder = find.byKey(ValueKey(key));
    final size = tester.getSize(finder);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(finder.hitTestable(), findsOneWidget);
    // Native plugin Futures must originate in the real async zone. The
    // central singleton retains a short startup queue between widget tests.
    await tester.runAsync(() => tester.tap(finder));
    await workshopFrames(tester);
  }

  Future<void> speaking(WidgetTester tester) async {
    await tester.runAsync(() async {
      final deadline = DateTime.now().add(const Duration(seconds: 3));
      while (voice.status.value != VoiceStatus.speaking) {
        if (DateTime.now().isAfter(deadline)) {
          fail('The simulated page-owned audio did not start.');
        }
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    });
    await tester.pump();
  }

  _workshopTest(
    'opening is silent, original Baby is visible and calm mode is static',
    (tester) async {
      await mount(tester, enabled: false);
      final baby = tester.widget<LumoAnimatedFox>(
        find.byKey(const ValueKey('workshop-tutor-original-baby')),
      );
      expect(baby.conversationPerformance, isTrue);
      expect(baby.mouthOverride, 0);
      expect(baby.reducedMotion, isTrue);
      expect(native.calls.where((call) => call.method == 'resume'), isEmpty);
      final read = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Vorlesen'),
      );
      expect(read.onPressed, isNull);
      expect(find.textContaining('Stimme ist ausgeschaltet'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  _workshopTest('read, pause, repeat and a new step retire only page audio', (
    tester,
  ) async {
    debugPrint('B2 diagnostic: before mount');
    await mount(tester);
    debugPrint('B2 diagnostic: after mount');
    final starts = voice.startedPlaybackCount;
    await tutorTap(tester, 'workshop-tutor-slower');
    debugPrint('B2 diagnostic: after slower tap');
    await speaking(tester);
    debugPrint('B2 diagnostic: speaking');
    expect(voice.startedPlaybackCount, starts + 1);
    await tutorTap(tester, 'workshop-tutor-pause');
    debugPrint('B2 diagnostic: paused');
    expect(voice.status.value, VoiceStatus.idle);
    await tutorTap(tester, 'workshop-tutor-repeat');
    debugPrint('B2 diagnostic: repeat tapped');
    await speaking(tester);
    debugPrint('B2 diagnostic: repeat speaking');
    expect(voice.startedPlaybackCount, starts + 2);
    await tutorTap(tester, 'workshop-step-next');
    debugPrint('B2 diagnostic: next tapped');
    expect(voice.status.value, VoiceStatus.idle);
    await workshopShow(tester, 'workshop-tutor-card');
    expect(find.text('Schritt 2 von 2'), findsOneWidget);
    expect(find.byKey(const ValueKey('workshop-tutor-repeat')), findsNothing);
    expect(tester.takeException(), isNull);
    debugPrint('B2 diagnostic: test completed');
  });

  _workshopTest('background and covering route pause without automatic replay',
      (
    tester,
  ) async {
    await mount(tester);
    await tutorTap(tester, 'workshop-tutor-read');
    await speaking(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await workshopFrames(tester);
    expect(voice.status.value, VoiceStatus.idle);
    final afterPause = voice.startedPlaybackCount;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await workshopFrames(tester);
    expect(voice.startedPlaybackCount, afterPause);
    await tutorTap(tester, 'workshop-tutor-repeat');
    await speaking(tester);
    unawaited(
      navigatorKey.currentState!.push<void>(
        MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('Andere Ansicht')),
        ),
      ),
    );
    await workshopFrames(tester);
    expect(voice.status.value, VoiceStatus.idle);
    final afterCover = voice.startedPlaybackCount;
    navigatorKey.currentState!.pop();
    await workshopFrames(tester);
    expect(voice.startedPlaybackCount, afterCover);
    expect(tester.takeException(), isNull);
  });

  _workshopTest(
    'profile retirement stops owned audio and removes tutor actions',
    (tester) async {
      await mount(tester);
      await tutorTap(tester, 'workshop-tutor-read');
      await speaking(tester);
      await tester.runAsync(() => app.school.setActiveStudent('tutor-child-b'));
      await workshopFrames(tester);
      expect(voice.status.value, VoiceStatus.idle);
      expect(
        find.textContaining('Kinderprofil wurde gewechselt'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('workshop-tutor-card')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  _workshopTest('closing old guide preserves a newer audio owner', (
    tester,
  ) async {
    await mount(tester);
    await tutorTap(tester, 'workshop-tutor-read');
    await speaking(tester);
    final foreign = voice.speak(foreignText);
    await workshopFrames(tester);
    await foreign;
    await speaking(tester);
    final foreignRevision = voice.requestRevision;
    await tester.pumpWidget(const SizedBox.shrink());
    await workshopFrames(tester);
    expect(voice.status.value, VoiceStatus.speaking);
    expect(voice.requestRevision, foreignRevision);
    expect(tester.takeException(), isNull);
  });

  for (final config in [
    (const Size(320, 740), 2.0),
    (const Size(840, 720), 1.0),
    (const Size(915, 412), 1.4),
  ]) {
    _workshopTest('tutor controls fit ${config.$1}, text scale ${config.$2}', (
      tester,
    ) async {
      await mount(tester, size: config.$1, scale: config.$2, enabled: false);
      for (final key in ['workshop-tutor-read', 'workshop-tutor-slower']) {
        await workshopShow(tester, key);
        final size = tester.getSize(find.byKey(ValueKey(key)));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
        expect(tester.takeException(), isNull);
      }
    });
  }
}

void _workshopTest(String description, WidgetTesterCallback body) {
  testWidgets(description, body, timeout: const Timeout(Duration(seconds: 25)));
}
