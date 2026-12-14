import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/domain/tutoring/group_lesson.dart';
import 'package:lumo_lernen/domain/tutoring/change_lesson.dart';
import 'package:lumo_lernen/features/learning/widgets/principle_material.dart';
import 'interactive_task_workspace_test.dart' show banana;

void main() {
  testWidgets(
      'Verified lesson files, monotone word clocks and complete times table demos',
      (tester) async {
    const dir = 'assets/audio/voice/lumo_free';
    final raw = File('$dir/principles.json').readAsStringSync();
    final clips = LumoVoiceClips.parseCatalog(raw);
    final data = jsonDecode(raw)['clips'];
    expect(clips.length, 61);
    for (final e in clips.entries) {
      final c = e.value;
      expect(
          sha256.convert(File('$dir/${c.id}.m4a').readAsBytesSync()).toString(),
          data[e.key]['asset_sha256']);
      expect(c.visemes!.length, c.envelope.length);
      expect(c.wordStarts.length, c.text.split(' ').length);
      expect(c.wordStarts, orderedEquals([...c.wordStarts]..sort()));
      expect(c.wordStarts.last, lessThan(c.duration.inMilliseconds));
      expect(c.wordAt(c.duration), -1);
      expect(c.visemes, matches(RegExp(r'^[AEOMFX]+$')));
    }
    LumoVoiceClips.debugSetFreeCatalog(null);
    await tester.runAsync(() => LumoVoiceClips.ensureFreeLoaded());
    for (int a = 1; a <= 10; a++) {
      for (int b = 1; b <= 10; b++) {
        final t = GroupLesson.read('$a × $b', '${a * b}')!;
        for (int i = 0; i < 3; i++) {
          expect(LumoVoiceClips.freeLookup(t.example.line(i)), isNotNull);
        }
      }
    }
  });
  testWidgets('Narrow material views across operations, retries and syllables',
      (tester) async {
    for (final t in [
      ChangeLesson.read('0 + 0', '0')!,
      ChangeLesson.read('20 − 18', '2')!,
      GroupLesson.read('100 : 10', '10')!,
      GroupLesson.read('10 × 10', '100')!,
      lessonFor(banana())!
    ]) {
      for (int i = 0; i < 3; i++) {
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
                    child: SizedBox(
                        width: 178,
                        child: PrincipleMaterial(
                            lesson: t,
                            demo: false,
                            step: i,
                            help: 2,
                            quiet: true))))));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    }
  });
}
