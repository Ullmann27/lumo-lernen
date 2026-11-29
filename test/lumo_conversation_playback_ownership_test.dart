import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_context_engine.dart';
import 'package:lumo_lernen/core/lumo_conversation_controller.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/widgets/fox/lumo_companion_requests.dart';

import 'helpers/lumo_native_audio_harness.dart';

/// Native-method/event contract regression. The harness deliberately simulates
/// player acknowledgement, audibility and a waveform; it proves ownership,
/// not audible Android playback or physical lip synchronisation.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final native = LumoNativeAudioHarness();
  final voice = LumoVoice.instance;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const players = MethodChannel('xyz.luan/audioplayers');
  const diagnostics = MethodChannel('lumo_lernen/diagnostics');
  Completer<void>? nativeStartGate;
  Completer<void>? nativeStartEntered;
  Completer<String?>? authorizationGate;
  Completer<void>? authorizationEntered;
  late LumoAppState app;
  late LumoContextEngine context;
  late LumoConversationController conversation;

  LumoVoiceClip clip(String id, String text) => LumoVoiceClip(
        id: id,
        text: text,
        duration: const Duration(seconds: 10),
        envelope: const [0, .8, .4, 0],
        fps: 20,
      );

  Future<void> until(bool Function() condition) async {
    final deadline = DateTime.now().add(const Duration(seconds: 3));
    while (!condition()) {
      if (DateTime.now().isAfter(deadline)) {
        fail('The simulated native playback did not reach its expected state.');
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  void releaseNativeStart() {
    final gate = nativeStartGate;
    nativeStartGate = null;
    if (gate != null && !gate.isCompleted) gate.complete();
  }

  setUpAll(() {
    native.install();
    messenger.setMockMethodCallHandler(players, (call) async {
      native.calls.add(call);
      if (call.method == 'setSourceUrl' || call.method == 'setSourceBytes') {
        native.events?.success({'event': 'audio.onPrepared', 'value': true});
      }
      if (call.method == 'resume' && nativeStartGate != null) {
        if (!nativeStartEntered!.isCompleted) nativeStartEntered!.complete();
        await nativeStartGate!.future;
      }
      if (call.method == 'getCurrentPosition') return native.nativePositionMs;
      return null;
    });
    messenger.setMockMethodCallHandler(
        diagnostics, (call) async => call.method == 'mediaAudible');
  });

  setUp(() async {
    const settings = AppSettings(
      voiceEnabled: true,
      autoReadEnabled: false,
      reduceAnimations: true,
      localVoiceLicenseAccepted: false,
    );
    SharedPreferences.setMockInitialValues({
      'lumo_app_settings_v1': jsonEncode(settings.toJson()),
    });
    LumoCompanionRequests.instance.clearLearningScope();
    app = LumoAppState();
    await app.ensureSettingsLoaded();
    app.update(app.state.copyWith(section: LumoSection.agent));
    context = LumoContextEngine(app);
    conversation = LumoConversationController(context);
    await voice.configure(
      enabled: true,
      identity: LumoVoiceIdentity.sulafatOriginal,
      cloudVoiceEnabled: true,
      localVoiceLicenseAccepted: false,
    );
    await voice.stop();
    voice.clipsEnabled = true;
    native.nativePositionMs = 50;
    native.calls.clear();
    nativeStartGate = null;
    nativeStartEntered = null;
    authorizationGate = null;
    authorizationEntered = null;
    LumoVoiceClips.debugSetCatalog({
      LumoVoiceClips.keyFor('Fremde Aufnahme'):
          clip('foreign', 'Fremde Aufnahme'),
    });
  });

  tearDown(() async {
    releaseNativeStart();
    if (authorizationGate != null && !authorizationGate!.isCompleted) {
      authorizationGate!.complete(null);
    }
    conversation.dispose();
    context.dispose();
    app.dispose();
    LumoCompanionRequests.instance.clearLearningScope();
    await voice.stop();
    await voice.clearParentSpeechAuthorization();
    await voice.configure(cloudVoiceEnabled: false);
    LumoVoiceClips.debugSetCatalog(null);
    LumoVoiceClips.debugSetFreeCatalog(null);
  });

  test('a pending reply cannot adopt an older asynchronous native start',
      () async {
    final response = await conversation.ask('Hallo Lumo!');
    expect(conversation.responseMaySpeak, isTrue);
    nativeStartGate = Completer<void>();
    nativeStartEntered = Completer<void>();
    final foreign = voice.speak('Fremde Aufnahme');
    final foreignRevision = voice.requestRevision;
    await nativeStartEntered!.future;
    expect(voice.playbackRequestRevision, isNull,
        reason: 'A request waiting for native start owns no playback yet.');

    authorizationGate = Completer<String?>();
    authorizationEntered = Completer<void>();
    await voice.configure(parentSpeechAuthorization: () {
      authorizationEntered!.complete();
      return authorizationGate!.future;
    });
    final reply = conversation.speak(response.reply);
    final replyRevision = voice.requestRevision;
    expect(replyRevision, greaterThan(foreignRevision));
    await authorizationEntered!.future;

    // The OLD native start finishes after the NEW request acquired ownership.
    // A start counter or copying the latest request here would misattribute it.
    releaseNativeStart();
    await foreign;
    await until(() => voice.mediaAudible && (voice.clipMouth.value ?? 0) > 0);
    expect(voice.status.value, VoiceStatus.speaking);
    expect(voice.mouthEnvelopeAvailable, isTrue);
    expect(voice.playbackRequestRevision, foreignRevision);
    expect(voice.requestRevision, replyRevision);
    expect(conversation.avatarAudioActive, isFalse);
    expect(conversation.avatarMouth, 0);

    // Failed preflight deliberately preserves the original playing clip.
    authorizationGate!.complete(null);
    await reply;
    expect(voice.playbackRequestRevision, foreignRevision);
    expect(voice.status.value, VoiceStatus.speaking);
    expect(conversation.avatarAudioActive, isFalse);
    await voice.stop();
    expect(voice.playbackRequestRevision, isNull);
  });

  test('only confirmed own playback drives the avatar across pause and finish',
      () async {
    final response = await conversation.ask('Hallo Lumo!');
    await voice.configure(identity: LumoVoiceIdentity.freeOffline);
    LumoVoiceClips.debugSetFreeCatalog({
      LumoVoiceClips.keyFor(response.reply): LumoVoiceClip(
        id: 'own_reply',
        text: response.reply,
        duration: const Duration(seconds: 10),
        envelope: const [0, .8, .4, 0],
        fps: 20,
        assetDirectory: 'audio/voice/lumo_free',
      ),
    });
    nativeStartGate = Completer<void>();
    nativeStartEntered = Completer<void>();
    final reply = conversation.speak(response.reply);
    final revision = voice.requestRevision;
    await nativeStartEntered!.future;
    expect(voice.playbackRequestRevision, isNull);
    expect(conversation.avatarAudioActive, isFalse);
    expect(conversation.avatarMouth, 0);
    releaseNativeStart();
    await until(() => voice.mediaAudible && (voice.clipMouth.value ?? 0) > 0);
    expect(voice.playbackRequestRevision, revision);
    expect(conversation.avatarAudioActive, isTrue);
    expect(conversation.avatarMouth, closeTo(.8, .001));

    await voice.pause();
    expect(voice.playbackRequestRevision, revision);
    expect(conversation.avatarAudioActive, isFalse);
    expect(conversation.avatarMouth, 0);
    await voice.resume();
    await until(() => voice.mediaAudible && (voice.clipMouth.value ?? 0) > 0);
    expect(voice.playbackRequestRevision, revision);
    expect(conversation.avatarAudioActive, isTrue);

    native.complete();
    await reply;
    expect(voice.playbackRequestRevision, isNull);
    expect(conversation.avatarAudioActive, isFalse);
    expect(conversation.avatarMouth, 0);
  });
}
