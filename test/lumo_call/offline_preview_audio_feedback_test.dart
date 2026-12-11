import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_offline_preview.dart';
import 'package:shared_preferences/shared_preferences.dart';

const warning =
    'Für diesen Schritt ist die Originalstimme gerade nicht verfügbar.';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LumoVoiceClips.useWebsiteVoice();
  });

  for (final (label, enabled) in [
    ('fehlende Aufnahme', true),
    ('Audio nicht bereit', false)
  ]) {
    testWidgets('Offline-Tafel meldet $label und bleibt bedienbar',
        (tester) async {
      final app = LumoAppState();
      final voice = LumoVoice.instance;
      final previousClips = voice.clipsEnabled;
      final previousEnabled = voice.isEnabled;
      voice.clipsEnabled = false;
      voice.isEnabled = enabled;
      addTearDown(() {
        voice.clipsEnabled = previousClips;
        voice.isEnabled = previousEnabled;
        app.dispose();
      });
      app.updateSettings(const AppSettings(reduceAnimations: true));
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester
          .pumpWidget(MaterialApp(home: LumoCallOfflinePreview(appState: app)));
      await tester.pump();
      await tester.ensureVisible(find.text('Anhören'));
      await tester.tap(find.text('Anhören'));
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.text(warning), findsOneWidget);
      expect(find.text('Stopp'), findsNothing);
      expect(find.text('Anhören'), findsOneWidget);
      await tester.ensureVisible(find.text('Weiter'));
      await tester.tap(find.text('Weiter'));
      await tester.pump();
      expect(find.text(warning), findsNothing);
      expect(find.text('Kostenlose Offline-Tafel'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  for (final settings in [
    const AppSettings(voiceEnabled: false, reduceAnimations: true),
    const AppSettings(soundEnabled: false, reduceAnimations: true),
  ]) {
    testWidgets(
        'Offline-Tafel respektiert Stimme/Ton aus ${settings.voiceEnabled}',
        (tester) async {
      final app = LumoAppState();
      addTearDown(app.dispose);
      app.updateSettings(settings);
      await tester
          .pumpWidget(MaterialApp(home: LumoCallOfflinePreview(appState: app)));
      expect(find.text('Anhören'), findsNothing);
      expect(find.text(warning), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
