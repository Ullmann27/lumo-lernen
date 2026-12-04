import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/learning/widgets/task_tutor_board.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_mesh.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_motion.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_stage.dart';
import 'interactive_task_workspace_test.dart' show task;
import '../helpers/lumo_capture.dart';

void main() {
  testWidgets(
      'Actual board models a neighbour, counts after retries and preserves the original answer',
      (tester) async {
    final dest = Platform.environment['LUMO_BRIDGE_CAPTURE'];
    await tester.runAsync(() async {
      await BabyTutorMesh.load();
      await BabyTutorMotion.load(TutorAct.set);
      if (dest != null) await loadLumoCaptureFonts();
    });
    const key = ValueKey('board-capture');
    final speech = <String>[];
    var closed = false;
    await tester.pumpWidget(MaterialApp(
        theme:
            ThemeData(fontFamily: 'Nunito', colorSchemeSeed: Colors.deepPurple),
        home: Scaffold(
            body: Center(
                child: RepaintBoundary(
                    key: key,
                    child: SizedBox(
                        width: 390,
                        height: 570,
                        child: TaskTutorBoard(
                          task: task(),
                          frame: const TaskTutorFrame(
                              'Schau auf den Zehner.', ['Zehner'], 0),
                          quiet: false,
                          voice: null,
                          ownsVoice: (_) => false,
                          onRepeat: () {},
                          onNext: () {},
                          onClose: () {
                            closed = true;
                          },
                          onQuestion: (_) {},
                          onModelSpeech: (s, slow) async {
                            speech.add(s);
                          },
                          onStopModel: () {},
                        )))))));
    final frames = Platform.environment['LUMO_BRIDGE_FRAMES'];
    int frame = 0;
    Future<void> tap(String label) async {
      final f = find.widgetWithText(FilledButton, label);
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pump();
      await tester.runAsync(() async {
        await BabyTutorMesh.load();
        await BabyTutorMotion.load(TutorAct.set);
      });
      await tester.pump();
      if (frames == null || closed) {
        await tester.pump(const Duration(milliseconds: 1450));
      } else {
        for (var i = 0; i < 96; i++) {
          await tester.pump(const Duration(microseconds: 41667));
          await captureLumoBoundaryNow(tester, key, '$frames/${frame++}.png',
              pixelRatio: 1.6);
        }
      }
    }

    await tap('LUMO, zeig es mir vor');
    await tap('Weiter zeigen');
    if (dest != null) {
      await captureLumoBoundaryNow(tester, key, '$dest/LUMO-Vormachen.png');
    }
    await tap('Weiter zeigen');
    await tap('Jetzt bin ich dran');
    await tap('5');
    await tap('5');
    expect(speech.last, contains('Zähl mit mir'));
    if (dest != null) {
      await captureLumoBoundaryNow(tester, key, '$dest/LUMO-Hilfe.png');
    }
    await tap('2');
    await tap('3');
    expect(speech.last, isNot(contains('13')));
    await tap('Ergebnis selbst eintragen');
    expect(closed, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
