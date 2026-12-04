import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/core/tutor_mouth_track.dart';
import 'package:lumo_lernen/domain/tutoring/group_lesson.dart';
import 'package:lumo_lernen/features/learning/widgets/task_tutor_board.dart';
import 'package:lumo_lernen/features/learning/widgets/principle_material.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_mesh.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_motion.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_stage.dart';
import 'interactive_task_workspace_test.dart' show task, banana;
import '../helpers/lumo_capture.dart';

void main() {
  test('All hundred products and exact inverse divisions have valid decisions',
      () {
    for (int a = 1; a <= 10; a++) {
      for (int b = 1; b <= 10; b++) {
        for (final g in [
          GroupLesson.read('$a × $b', '${a * b}')!,
          GroupLesson.read('${a * b} : $a', '$b')!
        ]) {
          expect(g.example.expression, isNot(g.expression));
          if (!g.divide) {
            for (int i = 1; i <= g.example.rows; i++) {
              expect(i * g.example.width, isNot(g.total));
            }
          }
          for (int i = 0; i < 2; i++) {
            expect(g.choices(i), contains(g.target(i)));
            expect(g.repair(i, 0, 1), isNotEmpty);
          }
        }
      }
    }
    expect(GroupLesson.read('5 : 2', '2'), isNull);
    expect(GroupLesson.read('4 × 4', '8'), isNull);
    expect(GroupLesson.read('4 × 4', '16', previous: 8)!.ask(0),
        contains('Vielleicht'));
    final word = lessonFor(banana())!;
    expect(word.label(0, word.target(0)), 'Ba');
    expect(word.label(1, word.target(1)), 'ne');
  });
  test('Estimated mouth stays shut in measured gaps and follows German vowels',
      () {
    final track = TutorMouthTrack.estimate('A O', [1, 1, 0, 0, 1, 1], 20);
    expect(track.at(Duration.zero), 'A');
    expect(track.at(const Duration(milliseconds: 100)), 'rest');
    expect(track.at(const Duration(milliseconds: 210)), 'O');
    expect(track.at(const Duration(seconds: 1)), 'rest');
  });
  testWidgets('Real board, recorded speech clock, mistake, retry and handoff',
      (tester) async {
    final dest = Platform.environment['LUMO_PRODUCT_FRAMES'];
    final voice = LumoVoice.instance;
    addTearDown(() {
      voice.status.value = VoiceStatus.values.first;
      voice.mediaAudibility.value = false;
      voice.playbackPosition.value = Duration.zero;
      LumoVoiceClips.debugSetFreeCatalog(null);
    });
    await tester.runAsync(() async {
      final mesh = await BabyTutorMesh.load();
      expect(mesh.rig, isNotNull);
      await BabyTutorMotion.load(TutorAct.set);
      if (dest != null) await loadLumoCaptureFonts();
      LumoVoiceClips.debugSetFreeCatalog(LumoVoiceClips.parseCatalog(
          await File('assets/audio/voice/lumo_free/website_lessons.json')
              .readAsString()));
    });
    const key = ValueKey('product-capture');
    String words = '';
    await tester.pumpWidget(MaterialApp(
        theme:
            ThemeData(fontFamily: 'Nunito', colorSchemeSeed: Colors.deepPurple),
        home: Scaffold(
            body: Center(
                child: RepaintBoundary(
                    key: key,
                    child: SizedBox(
                        width: 400,
                        height: 590,
                        child: TaskTutorBoard(
                          task: task(
                              prompt: '4 × 4 = ?',
                              answer: 16,
                              choices: const [
                                12,
                                16,
                                20
                              ],
                              data: const {
                                'operation': 'multiplication',
                                'left': 4,
                                'right': 4
                              }),
                          frame: const TaskTutorFrame(
                              'Schau auf die Reihen.', ['Reihen'], 0),
                          quiet: false,
                          voice: voice,
                          ownsVoice: (text) => text == words,
                          onRepeat: () {},
                          onNext: () {},
                          onClose: () {},
                          onQuestion: (_) {},
                          onModelSpeech: (s, slow) async {
                            words = s;
                          },
                          onStopModel: () {},
                        )))))));
    int frame = 0;
    Future<void> tap(String label) async {
      final f = find.widgetWithText(FilledButton, label);
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pump();
      final clip = LumoVoiceClips.freeLookup(words)!;
      expect(clip.visemes!.length, clip.envelope.length);
      expect(clip.wordStarts.length, words.split(' ').length);
      await tester.runAsync(() async {
        await BabyTutorMesh.load();
        await BabyTutorMotion.load(TutorAct.set);
      });
      final length = (clip.duration.inMilliseconds * 24 / 1000).ceil() + 16;
      if (dest != null) {
        File('$dest/segments')
            .writeAsStringSync('${clip.id} $length\n', mode: FileMode.append);
      }
      for (int i = 0; i < length; i += dest == null ? 12 : 1) {
        final pos = Duration(microseconds: i * 1000000 ~/ 24);
        voice.status.value = VoiceStatus.speaking;
        voice.mediaAudibility.value = pos < clip.duration;
        voice.playbackPosition.value = pos;
        await tester
            .pump(Duration(microseconds: dest == null ? 500000 : 41667));
        if (dest != null) {
          await captureLumoBoundaryNow(tester, key, '$dest/${frame++}.png',
              pixelRatio: 1.6);
        }
      }
    }

    await tap('LUMO, zeig es mir vor');
    await tap('Weiter zeigen');
    await tap('Weiter zeigen');
    await tap('Jetzt bin ich dran');
    await tap('4');
    await tap('4');
    await tap('4');
    await tap('12');
    expect(find.text('Ergebnis selbst eintragen'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
