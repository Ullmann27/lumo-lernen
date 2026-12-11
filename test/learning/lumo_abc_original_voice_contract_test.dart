import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
      '25 approved ABC cards have Original voice; unverified X stays unbundled',
      () async {
    LumoVoiceClips.useWebsiteVoice();
    await LumoVoiceClips.ensureFreeLoaded();
    final source = File('lib/features/learning/lumo_abc_tafel_screen.dart')
        .readAsStringSync();
    final entries = RegExp(r"letter: '([A-Z])', exampleWord: '([^']+)'")
        .allMatches(source)
        .toList();
    expect(entries.length, 26);
    for (final m in entries) {
      final prompt = '${m[1]} wie ${m[2]}';
      final clip = LumoVoiceClips.freeLookup(prompt);
      if (m[1] == 'X') {
        expect(clip, isNull, reason: 'Pronunciation has not been confirmed');
        continue;
      }
      expect(clip?.id, startsWith('web_'), reason: prompt);
      expect(clip!.duration.inMilliseconds, greaterThan(500), reason: prompt);
      expect(clip.envelope.any((x) => x > .20), isTrue, reason: prompt);
      expect(
          File('assets/${clip.assetSource}').lengthSync(), greaterThan(4000));
    }
  });
}
