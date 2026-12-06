import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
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
}
