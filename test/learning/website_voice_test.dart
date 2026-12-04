import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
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
}
