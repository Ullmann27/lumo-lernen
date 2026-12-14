import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/features/learning_modules/zahlen_bis_10/zahlen_bis_10_screen.dart';
import 'package:lumo_lernen/features/learning_modules/zahlen_bis_100/zahlen_bis_100_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/native_storage_fixture.dart';

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 16; i++) {
    await tester.pump(const Duration(milliseconds: 25));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final limit in [10, 100]) {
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
      testWidgets('Zahlen bis $limit: $label', (tester) async {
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
          home: limit == 10
              ? ZahlenBis10Screen(appState: app)
              : ZahlenBis100Screen(appState: app),
        ));
        await _frames(tester);
        expect(voice.requestRevision > before, automatic);
        final control = find.byTooltip('Zahlenaufgabe anhören');
        expect(control, findsOneWidget);
        final beforeTap = voice.requestRevision;
        expect(
            tester
                .widgetList<IconButton>(find.byType(IconButton))
                .singleWhere(
                    (button) => button.tooltip == 'Zahlenaufgabe anhören')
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
}
