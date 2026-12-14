import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/features/learning_modules/bruchrechnen/bruchrechnen_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/native_storage_fixture.dart';

class _TestAudioCache extends AudioCache {
  @override
  Future<Uri> load(String fileName) async => Uri.file('/tmp/$fileName');
}

Future<void> _pumpAudio(WidgetTester tester) async {
  for (var i = 0; i < 16; i++) {
    await tester.pump(const Duration(milliseconds: 25));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const global = MethodChannel('xyz.luan/audioplayers.global');
  const nativeAudio = MethodChannel('xyz.luan/audioplayers');
  const globalEvents = EventChannel('xyz.luan/audioplayers.global/events');
  const playerEvents =
      EventChannel('xyz.luan/audioplayers/events/lumo-sulafat');
  MockStreamHandlerEventSink? sink;
  final sources = <String>[];
  setUpAll(() {
    AudioCache.instance = _TestAudioCache();
    messenger.setMockMethodCallHandler(global, (_) async => null);
    messenger.setMockMethodCallHandler(nativeAudio, (call) async {
      if (call.method == 'setSourceUrl') {
        sources.add(call.arguments['url'] as String);
        sink?.success({'event': 'audio.onPrepared', 'value': true});
      }
      return null;
    });
    messenger.setMockStreamHandler(
        globalEvents, MockStreamHandler.inline(onListen: (_, __) {}));
    messenger.setMockStreamHandler(playerEvents,
        MockStreamHandler.inline(onListen: (_, events) {
      sink = events;
    }));
  });

  for (final (label, settings, automatic, manual) in [
    ('normal', const AppSettings(soundEnabled: false), true, true),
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
      'off',
      const AppSettings(soundEnabled: false, voiceEnabled: false),
      false,
      false
    ),
  ]) {
    testWidgets('fraction voice $label', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final app = await nativeStorageFixture(tester, LumoAppState.new);
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      app.updateSettings(settings);
      // The first case covers the native dispatch. Keep other settings
      // checks at the request boundary so a shared native player does not
      // carry pending playback Futures between fake Flutter test clocks.
      LumoVoice.instance.clipsEnabled = automatic;
      addTearDown(() => LumoVoice.instance.clipsEnabled = true);
      await tester.runAsync(() async {
        await LumoVoice.instance
            .configure(enabled: true, localVoiceLicenseAccepted: false);
        LumoVoiceClips.useWebsiteVoice();
        await LumoVoiceClips.ensureFreeLoaded();
      });
      final sourcesBefore = sources.length;
      final before = LumoVoice.instance.requestRevision;
      await tester
          .pumpWidget(MaterialApp(home: BruchrechnenScreen(appState: app)));
      await _pumpAudio(tester);
      expect(LumoVoice.instance.requestRevision > before, automatic);
      final read = find.byTooltip('Bruchaufgabe anhören');
      expect(read, findsOneWidget);
      final afterAutomatic = LumoVoice.instance.requestRevision;
      await tester.tap(read, warnIfMissed: false);
      await _pumpAudio(tester);
      expect(LumoVoice.instance.requestRevision > afterAutomatic, manual);
      if (automatic) {
        final clip = LumoVoiceClips.freeLookup('Welcher Bruch wurde gegessen?');
        expect(clip, isNotNull);
        expect(sources.any((url) => url.contains(clip!.id)), isTrue);
      } else if (!manual) {
        expect(sources, hasLength(sourcesBefore));
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      app.dispose();
      if (automatic) {
        final stopped = LumoVoice.instance.stop();
        await _pumpAudio(tester);
        await stopped;
      }
      expect(tester.takeException(), isNull);
    });
  }
}
