import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_context_engine.dart';
import 'package:lumo_lernen/core/lumo_conversation_controller.dart';
import 'package:lumo_lernen/core/lumo_offline_voice_client.dart';
import 'package:lumo_lernen/core/lumo_sulafat_client.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/widgets/fox/lumo_companion_requests.dart';

import 'helpers/lumo_native_audio_harness.dart';

import 'support/authorized_loopback_transport.dart';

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
  var synthesisCount = 0;
  var failSecondSegment = false;
  String? failedNativeMethod;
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
      if (call.method == failedNativeMethod) {
        throw PlatformException(code: 'test_native_transport_failed');
      }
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
    messenger.setMockMethodCallHandler(LumoOfflineVoiceClient.channel,
        (call) async {
      if (call.method != 'synthesize') return null;
      synthesisCount++;
      if (failSecondSegment && synthesisCount > 1) {
        throw PlatformException(code: 'test_synthesis_failed');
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
      voiceServerUrl: 'http://127.0.0.1:1',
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
    synthesisCount = 0;
    failSecondSegment = false;
    failedNativeMethod = null;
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

  authorizedLoopbackTest(
      'a pending reply cannot adopt an older asynchronous native start',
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
    final reply = conversation.speakCompleted(response.reply);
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
    expect(await reply, isFalse);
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
    final reply = conversation.speakCompleted(response.reply);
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
    expect(await reply, isTrue);
    expect(voice.playbackRequestRevision, isNull);
    expect(conversation.avatarAudioActive, isFalse);
    expect(conversation.avatarMouth, 0);
  });

  authorizedLoopbackTest(
      'foreign completion during failed preflight is not answer completion',
      () async {
    final response = await conversation.ask('Hallo Lumo!');
    await voice.speak('Fremde Aufnahme');
    final completedBefore = voice.completedPlaybackCount;
    authorizationGate = Completer<String?>();
    authorizationEntered = Completer<void>();
    await voice.configure(parentSpeechAuthorization: () {
      authorizationEntered!.complete();
      return authorizationGate!.future;
    });
    final reply = conversation.speakCompleted(response.reply);
    final pendingRevision = voice.requestRevision;
    await authorizationEntered!.future;
    native.complete();
    await until(() => voice.completedPlaybackCount > completedBefore);
    authorizationGate!.complete(null);
    expect(await reply, isFalse,
        reason: 'An older completed clip cannot satisfy this failed request.');
    expect(voice.requestRevision, pendingRevision);
    expect(voice.completedPlaybackCount, completedBefore + 1,
        reason: 'The old global-counter predicate would accept this case.');
  });

  for (final failedMethod in ['pause', 'resume']) {
    test('$failedMethod error rejects a later recorded-source completion',
        () async {
      final response = await conversation.ask('Hallo Lumo!');
      await voice.configure(identity: LumoVoiceIdentity.freeOffline);
      LumoVoiceClips.debugSetFreeCatalog({
        LumoVoiceClips.keyFor(response.reply):
            clip('own_reply', response.reply),
      });
      final startsBefore = voice.startedPlaybackCount;
      final completedBefore = voice.completedPlaybackCount;
      final reply = conversation.speakCompleted(response.reply);
      await until(() => voice.startedPlaybackCount > startsBefore);
      if (failedMethod == 'resume') await voice.pause();
      failedNativeMethod = failedMethod;
      if (failedMethod == 'resume') {
        await voice.resume();
      } else {
        await voice.pause();
      }
      expect(voice.lastError.value, isNotNull);
      native.complete();
      expect(await reply, isFalse,
          reason: 'Native completion cannot erase a recorded transport error.');
      expect(voice.completedPlaybackCount, completedBefore + 1);
    });
  }

  const longReply =
      'Zuerst legen wir acht blaue und fünf rote Plättchen auf den Tisch. '
      'Ergänze die acht zur Zehn und zähle danach weiter. '
      'Zuerst legen wir acht blaue und fünf rote Plättchen auf den Tisch. '
      'Ergänze die acht zur Zehn und zähle danach weiter.';

  Future<void> prepareLocalSynthesis() async {
    await conversation.ask('Hallo Lumo!');
    await voice.configure(
        identity: LumoVoiceIdentity.freeOffline,
        localVoiceLicenseAccepted: true);
    LumoVoiceClips.debugSetFreeCatalog({});
  }

  test('complete answer succeeds only after every own generated segment',
      () async {
    await prepareLocalSynthesis();
    final count = LumoSulafatClient.segments(longReply, limit: 180).length;
    expect(count, greaterThan(1));
    final startsBefore = voice.startedPlaybackCount;
    var settled = false;
    final reply = conversation.speakCompleted(longReply).then((completed) {
      settled = true;
      return completed;
    });
    for (var index = 0; index < count; index++) {
      await until(() => voice.startedPlaybackCount == startsBefore + index + 1);
      expect(settled, isFalse,
          reason: 'No earlier segment is a complete-answer receipt.');
      native.complete();
    }
    expect(await reply, isTrue);
    expect(synthesisCount, count);
    expect(voice.playbackRequestRevision, isNull);
  });

  test('a later segment failure invalidates an earlier completed segment',
      () async {
    await prepareLocalSynthesis();
    failSecondSegment = true;
    final startsBefore = voice.startedPlaybackCount;
    final completedBefore = voice.completedPlaybackCount;
    final reply = conversation.speakCompleted(longReply);
    await until(() => voice.startedPlaybackCount > startsBefore);
    native.complete();
    expect(await reply, isFalse);
    expect(synthesisCount, 2);
    expect(voice.completedPlaybackCount, completedBefore + 1);
    expect(voice.lastError.value, isNotNull);
  });

  test('learning audio publishes completed only for the whole answer',
      () async {
    final requests = LumoCompanionRequests.instance;
    app.update(app.state.copyWith(
        section: LumoSection.exercises,
        subject: 'Mathematik',
        unit: 'Plus bis 20'));
    requests.tutor.activateProfile(app.profileGeneration);
    requests.publishTask(LumoCompanionTaskContext(
      taskId: 'complete-spoken-explanation',
      profileGeneration: app.profileGeneration,
      subject: 'Mathematik',
      unit: 'Plus bis 20',
      prompt: '8 + 5',
      explanation: longReply,
      isExplanation: true,
    ));
    await prepareLocalSynthesis();
    expect(conversation.responseIdentity, isNotNull);
    final states = <String>[];
    void record() {
      final frame = requests.learningAudio.value;
      if (frame != null) states.add(frame.state);
    }

    requests.learningAudio.addListener(record);
    addTearDown(() => requests.learningAudio.removeListener(record));
    final count = LumoSulafatClient.segments(longReply, limit: 180).length;
    final startsBefore = voice.startedPlaybackCount;
    final reply = conversation.speakCompleted(longReply);
    for (var index = 0; index < count; index++) {
      await until(() => voice.startedPlaybackCount == startsBefore + index + 1);
      expect(states, isNot(contains('completed')),
          reason: 'Earlier fragments do not finish a learning explanation.');
      native.complete();
    }
    expect(await reply, isTrue);
    expect(requests.learningAudio.value?.state, 'completed');
    expect(states.where((state) => state == 'completed'), hasLength(1));
  });

  for (final interruption in ['stop', 'profile change', 'mute']) {
    test('$interruption cannot finish a pending multi-segment answer',
        () async {
      await prepareLocalSynthesis();
      final startsBefore = voice.startedPlaybackCount;
      final reply = conversation.speakCompleted(longReply);
      await until(() => voice.startedPlaybackCount > startsBefore);
      if (interruption == 'stop') {
        conversation.interrupt();
      } else if (interruption == 'profile change') {
        await app.school.setActiveStudent('completion-other-child');
      } else {
        await voice.configure(enabled: false);
      }
      expect(await reply, isFalse);
      expect(voice.playbackRequestRevision, isNull);
      expect(conversation.avatarAudioActive, isFalse);
    });
  }
}

// Artificial PCM for the native contract parser, never an audible-device claim.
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
