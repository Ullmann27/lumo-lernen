import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';

import '../helpers/lumo_native_audio_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final native = LumoNativeAudioHarness();
  setUpAll(native.install);
  test(
      'Website profile covers both prior inventories and never synthesizes missing speech',
      () async {
    LumoVoiceClips.useWebsiteVoice();
    await LumoVoiceClips.ensureFreeLoaded();
    const dir = 'assets/audio/voice/lumo_free';
    for (final old in ['catalog', 'principles']) {
      final previous =
          jsonDecode(File('$dir/$old.json').readAsStringSync())['clips'] as Map;
      for (final key in previous.keys.cast<String>()) {
        expect(LumoVoiceClips.freeLookup(key)?.id, startsWith('web_'),
            reason: key);
      }
    }
    for (final name in ['website', 'website_lessons']) {
      final data = jsonDecode(File('$dir/$name.json').readAsStringSync());
      expect(data['voice_id'], 'AVYJxaX5Uon5HKPfdVo9');
      expect(data['model'], 'eleven_v4');
      for (final e in (data['clips'] as Map).values) {
        final clip = LumoVoiceClips.freeLookup(e['text'] as String)!;
        expect(
            sha256
                .convert(File('$dir/${clip.id}.m4a').readAsBytesSync())
                .toString(),
            e['asset_sha256']);
        expect(clip.visemes!.length, clip.envelope.length);
        expect(clip.wordStarts, isNotEmpty);
        expect(clip.wordStarts, orderedEquals([...clip.wordStarts]..sort()));
        expect(clip.wordStarts.last, lessThan(clip.duration.inMilliseconds));
      }
    }
    final voice = LumoVoice.instance;
    await voice.configure(enabled: true, localVoiceLicenseAccepted: true);
    expect(voice.selectedVoiceName, 'LUMO Website');
    await voice.speak('Dieser Prüfsatz hat keine Aufnahme.');
    expect(voice.lastError.value, contains('keine Aufnahme'));
    expect(voice.lastStartedAudioIdentity, isNull);
  });

  test(
      'missing guided speech tries local synthesis only with parental approval',
      () async {
    final voice = LumoVoice.instance;
    final requests = <String>[];
    const channel = MethodChannel('lumo_lernen/offline_speech');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'synthesize')
        requests.add(call.arguments['text'] as String);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    const text = 'Ein unbelegter Prüfsatz für die geführte Erklärung.';
    await voice.configure(enabled: true, localVoiceLicenseAccepted: false);
    expect(
        await voice.speakAndWaitCompleted(text, allowLocalLessonSpeech: true),
        isFalse);
    expect(requests, isEmpty);
    await voice.configure(enabled: true, localVoiceLicenseAccepted: true);
    expect(await voice.speakAndWaitCompleted(text), isFalse);
    expect(requests, isEmpty);
    expect(
        await voice.speakAndWaitCompleted(text, allowLocalLessonSpeech: true),
        isFalse);
    expect(requests, [text]);
    await voice.stop();
  });

  test('a multi-sentence explanation can only use complete original takes',
      () async {
    LumoVoiceClips.useWebsiteVoice();
    await LumoVoiceClips.ensureFreeLoaded();
    const first = 'Super! Das hast du toll gemacht!';
    const second = 'Wie viele Kugeln habe ich jetzt zusammen?';
    expect(
        LumoVoiceClips.freeLessonSequence('$first $second').map((c) => c.text),
        [first, second]);
    expect(
        LumoVoiceClips.freeLessonSequence(
            '$first Das besitzt keinen Clip. $second'),
        isEmpty);
  });
  test('Anruf spielt geprüfte Website-Fuchsstimme auch bei anderer globaler Stimmauswahl', () async {
    final voice = LumoVoice.instance;
    LumoVoiceClips.useWebsiteVoice();
    await LumoVoiceClips.ensureFreeLoaded();
    await voice.configure(
      enabled: true,
      identity: LumoVoiceIdentity.sulafatOriginal,
      cloudVoiceEnabled: false,
      localVoiceLicenseAccepted: false,
    );
    addTearDown(() async {
      await voice.stop();
      await voice.configure(identity: LumoVoiceIdentity.freeOffline);
    });
    const text = 'Eine Reihe mit 4 Kugeln. Einmal 4 ist 4.';
    final clip = LumoVoiceClips.freeLookup(text)!;
    final startBefore = voice.startedPlaybackCount;
    final outcome = voice.speakBundledWebsiteRecording(text);
    for (var i = 0; i < 80 && voice.startedPlaybackCount == startBefore; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(voice.startedPlaybackCount, startBefore + 1);
    expect(voice.lastStartedAudioIdentity,
        'LUMO Website / lokale Aufnahme ${clip.id}.m4a');
    expect(native.retiredTtsCalls, isEmpty);
    native.nativePositionMs = clip.duration.inMilliseconds;
    native.complete();
    expect(await outcome, isTrue);
    expect(voice.identity, LumoVoiceIdentity.sulafatOriginal);
  });

  test('Neue Originalantwort spielt PCM mit bestätigtem Abschluss, keine Ersatzstimme', () async {
    final voice = LumoVoice.instance;
    LumoVoiceClips.useWebsiteVoice();
    await voice.configure(enabled: true, cloudVoiceEnabled: false);
    await voice.stop();
    addTearDown(voice.stop);
    const rate = 24000;
    const samples = 2400;
    final wav = Uint8List(44 + samples * 2);
    final header = ByteData.sublistView(wav);
    wav.setAll(0, 'RIFF'.codeUnits);
    header.setUint32(4, wav.length - 8, Endian.little);
    wav.setAll(8, 'WAVEfmt '.codeUnits);
    header.setUint32(16, 16, Endian.little);
    header.setUint16(20, 1, Endian.little);
    header.setUint16(22, 1, Endian.little);
    header.setUint32(24, rate, Endian.little);
    header.setUint32(28, rate * 2, Endian.little);
    header.setUint16(32, 2, Endian.little);
    header.setUint16(34, 16, Endian.little);
    wav.setAll(36, 'data'.codeUnits);
    header.setUint32(40, samples * 2, Endian.little);
    for (var i = 0; i < samples; i++) {
      header.setInt16(44 + i * 2, i.isEven ? 2400 : -2400, Endian.little);
    }
    const question = 'Wieso wirkt dieses Blatt auf dem Foto fast blau?';
    final started = voice.startedPlaybackCount;
    final completed = voice.completedPlaybackCount;
    expect(await voice.playOriginalFoxCallWav(question, Uint8List(44)), isFalse);
    expect(voice.startedPlaybackCount, started);
    final answer = voice.playOriginalFoxCallWav(question, wav);
    for (var i = 0; i < 80 && voice.startedPlaybackCount == started; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(voice.startedPlaybackCount, started + 1);
    expect(voice.lastStartedAudioIdentity, 'LUMO Website / Original-Fuchsstimme live');
    expect(native.retiredTtsCalls, isEmpty);
    expect(voice.completedPlaybackCount, completed);
    native.nativePositionMs = 100;
    native.complete();
    expect(await answer, isTrue);
    expect(voice.completedPlaybackCount, completed + 1);
  });

}
