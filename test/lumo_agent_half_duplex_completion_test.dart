import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_ai_proxy_client.dart';
import 'package:lumo_lernen/core/lumo_offline_voice_client.dart';
import 'package:lumo_lernen/core/lumo_sulafat_client.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/features/agent/lumo_agent_content.dart';
import 'package:lumo_lernen/widgets/fox/lumo_companion_requests.dart';

import 'helpers/lumo_native_audio_harness.dart';

const _longReply =
    'Zuerst legen wir acht blaue und fünf rote Plättchen auf den Tisch. '
    'Ergänze die acht zur Zehn und zähle danach weiter. '
    'Zuerst legen wir acht blaue und fünf rote Plättchen auf den Tisch. '
    'Ergänze die acht zur Zehn und zähle danach weiter.';

/// End-to-end widget/native-channel contract with simulated transcripts and
/// PCM. It proves loop ownership and permissions, not a physical microphone,
/// an online service, audible output or acoustic echo cancellation.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const speech = MethodChannel('plugin.csdcorp.com/speech_to_text');
  final voice = LumoVoice.instance;
  final native = LumoNativeAudioHarness();
  var listens = 0;
  var microphoneActive = false;
  var synthesisCount = 0;
  var failSecondSegment = false;
  var activeOutcome = '';
  final overlaps = <String>[];

  setUpAll(() {
    native.install();
    messenger.setMockMethodCallHandler(
        const MethodChannel('lumo_lernen/diagnostics'),
        (call) async => call.method == 'mediaAudible');
    messenger.setMockMethodCallHandler(speech, (call) async {
      if (call.method == 'locales') return ['de_DE:Deutsch'];
      if (call.method == 'listen') {
        listens++;
        microphoneActive = true;
        if (voice.status.value == VoiceStatus.speaking) {
          overlaps.add('microphone started during playback');
        }
      } else if (call.method == 'cancel' || call.method == 'stop') {
        microphoneActive = false;
      }
      return true;
    });
    messenger.setMockMethodCallHandler(LumoOfflineVoiceClient.channel,
        (call) async {
      if (call.method != 'synthesize') return null;
      synthesisCount++;
      if (microphoneActive) overlaps.add('answer started during capture');
      if (failSecondSegment && synthesisCount > 1) {
        throw PlatformException(code: 'test_second_segment_failed');
      }
      return {
        'wav': _testPcmWave(),
        'profile': LumoOfflineVoiceClient.profile,
        'preset': 'F2',
        'language': 'de',
        'sampleRate': 44100,
        'local': true,
      };
    });
  });

  Future<void> platform(String method, Object value) async {
    final done = Completer<void>();
    messenger.handlePlatformMessage(
      speech.name,
      const StandardMethodCodec().encodeMethodCall(MethodCall(method, value)),
      (_) => done.complete(),
    );
    await done.future;
  }

  Future<void> flush(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 20));
  }

  Future<void> until(WidgetTester tester, bool Function() condition) async {
    for (var index = 0; index < 100 && !condition(); index++) {
      await flush(tester);
    }
    expect(condition(), isTrue,
        reason: '$activeOutcome: expected contract state; listens=$listens, '
            'synthesis=$synthesisCount, voice=${voice.status.value}, '
            'error=${voice.lastError.value}');
  }

  // One real process-wide player and one widget clock cover five separately
  // mounted conversations. A retired fake clock must not own native streams
  // that the singleton player retains in a later widget test.
  testWidgets('opt-in loop: complete, failed, stopped, changed and one-shot',
      (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final outcome in [
      'complete answer',
      'second segment error',
      'stop',
      'profile change',
      'single microphone tap',
    ]) {
      activeOutcome = outcome;
      const settings = AppSettings(
        microphoneEnabled: true,
        voiceEnabled: true,
        autoReadEnabled: false,
        reduceAnimations: true,
        localVoiceLicenseAccepted: true,
        aiProxyEnabled: true,
      );
      SharedPreferences.setMockInitialValues({
        'lumo_app_settings_v1': jsonEncode(settings.toJson()),
      });
      LumoCompanionRequests.instance.clearLearningScope();
      final app = LumoAppState();
      var prepared = false;
      final preparation = app.ensureSettingsLoaded().then((_) async {
        app.update(app.state.copyWith(section: LumoSection.agent));
        await voice.configure(
          enabled: true,
          identity: LumoVoiceIdentity.freeOffline,
          cloudVoiceEnabled: false,
          localVoiceLicenseAccepted: true,
        );
        await voice.stop();
        prepared = true;
      });
      await until(tester, () => prepared);
      await preparation;
      voice.clipsEnabled = true;
      LumoVoiceClips.debugSetFreeCatalog({});
      listens = 0;
      microphoneActive = false;
      synthesisCount = 0;
      overlaps.clear();
      failSecondSegment = outcome == 'second segment error';
      final proxy = _ReplyProxy();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.binding.setSurfaceSize(const Size(900, 1600));
      try {
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: LumoAgentContent(
                appState: app, onSection: (_) {}, proxy: proxy),
          ),
        ));
        await flush(tester);
        expect(listens, 0,
            reason: 'Opening the view never opens the microphone.');
        final loop = find.byKey(const ValueKey('lumo-continuous-conversation'));
        expect(find.text('Freisprechen starten'), findsOneWidget);
        final start = outcome == 'single microphone tap'
            ? find.widgetWithText(FilledButton, 'Sprechen')
            : loop;
        await tester.ensureVisible(start);
        await tester.tap(start);
        await until(tester, () => listens == 1);
        await platform('notifyStatus', 'listening');
        await tester.pump();
        final startsBefore = voice.startedPlaybackCount;
        await platform(
          'textRecognition',
          jsonEncode(SpeechRecognitionResult.init([
            SpeechRecognitionWords(
                'Wie kann ich acht plus fünf rechnen?', null, .9),
          ], ResultType.finalResult)
              .toJson()),
        );
        await until(
            tester, () => voice.startedPlaybackCount == startsBefore + 1);
        expect(proxy.calls, 1);
        expect(listens, 1);
        expect(microphoneActive, isFalse);
        final segments =
            LumoSulafatClient.segments(_longReply, limit: 180).length;
        expect(segments, greaterThan(1));

        if (outcome == 'stop' || outcome == 'profile change') {
          if (outcome == 'stop') {
            await tester.ensureVisible(loop);
            await tester.tap(loop);
          } else {
            await tester.runAsync(
                () => app.school.setActiveStudent('half-duplex-other-child'));
          }
          await flush(tester);
          // A delayed completion notification after cancellation has no owner.
          native.complete();
          await flush(tester);
        } else {
          for (var index = 0; index < segments; index++) {
            await until(tester,
                () => voice.startedPlaybackCount == startsBefore + index + 1);
            expect(listens, 1,
                reason: 'Earlier segments never reopen the microphone.');
            native.complete();
            await flush(tester);
            if (failSecondSegment) break;
          }
        }

        if (outcome == 'complete answer') {
          await until(tester, () => listens == 2);
          await platform('notifyStatus', 'listening');
          await tester.pump();
          expect(find.text('Gespräch beenden'), findsOneWidget);
          expect(synthesisCount, segments);
          expect(microphoneActive, isTrue);
        } else {
          if (failSecondSegment) {
            await until(tester, () => voice.lastError.value != null);
            expect(synthesisCount, 2);
          }
          for (var index = 0; index < 5; index++) {
            await flush(tester);
          }
          expect(listens, 1,
              reason:
                  'Only a whole own answer in the opted-in loop may listen.');
          expect(microphoneActive, isFalse);
          expect(find.text('Freisprechen starten'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
        expect(overlaps, isEmpty,
            reason:
                'Capture and speech must not overlap at the native boundary.');
      } finally {
        // Drain cancellation in the widget's fake-async zone. Waiting for a
        // second native stop in runAsync would strand fake-zone callbacks.
        await tester.pumpWidget(const SizedBox.shrink());
        var stopped = false;
        final stopping = voice.stop().then((_) => stopped = true);
        await until(tester, () => stopped);
        await stopping;
        await flush(tester);
        app.dispose();
        LumoCompanionRequests.instance.clearLearningScope();
        LumoVoiceClips.debugSetFreeCatalog(null);
      }
    }
  });
}

class _ReplyProxy extends LumoAiProxyClient {
  int calls = 0;

  @override
  bool isConfigured(AppSettings settings) => settings.aiProxyEnabled;

  @override
  void warmup(AppSettings settings) {}

  @override
  Future<LumoAiProxyResponse> ask({
    required AppSettings settings,
    required LumoSessionState state,
    required String message,
    List<LumoAiChatTurn> history = const [],
    LumoAiContext context = LumoAiContext.companion,
    Map<String, Object?>? extras,
    LumoSpeechCancellation? cancellation,
  }) async {
    calls++;
    return const LumoAiProxyResponse(
        reply: _longReply, blocked: false, source: 'openai_proxy');
  }
}

// Artificial PCM for the native parser; no acoustic evidence is inferred.
Uint8List _testPcmWave() {
  const sampleRate = 44100;
  const count = sampleRate ~/ 2;
  final result = Uint8List(44 + count * 2);
  final bytes = ByteData.sublistView(result);
  void tag(int offset, String text) =>
      result.setRange(offset, offset + text.length, text.codeUnits);
  tag(0, 'RIFF');
  bytes.setUint32(4, result.length - 8, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little);
  bytes.setUint16(22, 1, Endian.little);
  bytes.setUint32(24, sampleRate, Endian.little);
  bytes.setUint32(28, sampleRate * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  bytes.setUint32(40, count * 2, Endian.little);
  for (var index = 0; index < count; index++) {
    bytes.setInt16(44 + index * 2, index.isEven ? 1200 : -1200, Endian.little);
  }
  return result;
}
