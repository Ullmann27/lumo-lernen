import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/features/learning_modules/einmaleins/einmaleins_screen.dart';
import 'package:lumo_lernen/widgets/design/lumo_task_motion.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/native_storage_fixture.dart';

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 16; i++) {
    await tester.pump(const Duration(milliseconds: 25));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
}

class _LowestRandom implements math.Random {
  @override
  int nextInt(int max) => 0;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final fullRange in [false, true]) {
    for (final (label, settings, automatic, manual) in [
      ('auto and manual', const AppSettings(soundEnabled: false), true, true),
      (
        'manual only',
        const AppSettings(soundEnabled: false, autoReadEnabled: false),
        false,
        true
      ),
      (
        'calm',
        const AppSettings(soundEnabled: false, calmMode: true),
        false,
        true
      ),
      (
        'voice off',
        const AppSettings(soundEnabled: false, voiceEnabled: false),
        false,
        false
      ),
    ]) {
      testWidgets('Einmaleins alle Reihen=$fullRange: $label', (tester) async {
        SharedPreferences.setMockInitialValues({});
        final app = await nativeStorageFixture(tester, LumoAppState.new);
        await tester.binding.setSurfaceSize(const Size(340, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final voice = LumoVoice.instance;
        voice.clipsEnabled = false;
        addTearDown(() => voice.clipsEnabled = true);
        app.updateSettings(settings);
        await tester.runAsync(() async {
          await voice.configure(
              enabled: true, localVoiceLicenseAccepted: false);
          LumoVoiceClips.useWebsiteVoice();
          await LumoVoiceClips.ensureFreeLoaded();
        });
        final before = voice.requestRevision;
        await tester.pumpWidget(MaterialApp(
          home: EinmaleinsScreen(appState: app, fullRange: fullRange),
        ));
        await _frames(tester);
        expect(voice.requestRevision > before, automatic);
        final control = find.byTooltip('Malaufgabe anhören');
        expect(control, findsOneWidget);
        final beforeTap = voice.requestRevision;
        expect(
            tester
                .widgetList<IconButton>(find.byType(IconButton))
                .singleWhere((button) => button.tooltip == 'Malaufgabe anhören')
                .onPressed,
            manual ? isNotNull : isNull);
        if (manual) {
          expect(control.hitTestable(), findsOneWidget);
          await tester.tap(control);
        }
        await _frames(tester);
        expect(voice.requestRevision > beforeTap, manual);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        app.dispose();
        await voice.stop();
        expect(tester.takeException(), isNull);
      });
    }
  }
  for (final (fullRange, left) in [(false, 2), (true, 1)]) {
    testWidgets('Faktor eins (alle Reihen=$fullRange)', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final app = await nativeStorageFixture(tester, LumoAppState.new);
      app.updateSettings(
          const AppSettings(voiceEnabled: false, soundEnabled: false));
      await tester.pumpWidget(MaterialApp(
        home: EinmaleinsScreen(
            appState: app, fullRange: fullRange, taskRandom: _LowestRandom()),
      ));
      await _frames(tester);
      final equation = tester
          .widget<LumoEquationReveal>(find.byType(LumoEquationReveal).first);
      expect(equation.text, '$left × 1 = ?');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      app.dispose();
    });
  }
}
