import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/features/learning_modules/wort_diktat/wort_diktat_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/native_storage_fixture.dart';

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 30; i++) {
    await tester.pump(const Duration(milliseconds: 25));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (label, settings, notice) in [
    (
      'exact website voice lacks the dictation recording',
      const AppSettings(soundEnabled: false),
      'LUMO konnte das Wort nicht vorsprechen.'
    ),
    (
      'automatic reading off keeps manual repeat available',
      const AppSettings(soundEnabled: false, autoReadEnabled: false),
      'Tippe zum Anhören.'
    ),
    (
      'family voice setting disables audio',
      const AppSettings(soundEnabled: false, voiceEnabled: false),
      'Die Stimme ist in den Einstellungen ausgeschaltet.'
    ),
  ]) {
    testWidgets(label, (tester) async {
      SharedPreferences.setMockInitialValues({});
      final app = await nativeStorageFixture(tester, LumoAppState.new);
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      app.updateSettings(settings);
      await tester.runAsync(() async {
        await LumoVoice.instance
            .configure(enabled: true, localVoiceLicenseAccepted: false);
        LumoVoiceClips.useWebsiteVoice();
        await LumoVoiceClips.ensureFreeLoaded();
      });
      await tester.pumpWidget(MaterialApp(
        home: WortDiktatScreen(appState: app),
      ));
      await _frames(tester);
      expect(find.text(notice), findsOneWidget);
      expect(find.byKey(const ValueKey('diktat-revealed-word')), findsNothing);
      final reading = find.byKey(const ValueKey('diktat-audio-play'));
      expect(tester.widget<GestureDetector>(reading).onTap,
          settings.voiceEnabled ? isNotNull : isNull);
      if (settings.voiceEnabled) {
        await tester.tap(reading);
        await _frames(tester);
        expect(find.text('LUMO konnte das Wort nicht vorsprechen.'),
            findsOneWidget);
        expect(
            find.byKey(const ValueKey('diktat-revealed-word')), findsNothing);
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      app.dispose();
      await tester.runAsync(() => LumoVoice.instance.stop());
      expect(tester.takeException(), isNull);
    });
  }
}
