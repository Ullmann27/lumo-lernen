import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/learning/lumo_learning_domain.dart';
import 'package:lumo_lernen/features/learning/widgets/task_tutor_board.dart';
import 'package:lumo_lernen/widgets/baby_tutor/lumo_teaching_board_surface.dart';

TaskInstance task(String prompt,
        {Object answer = 6,
        LearningSubject subject = LearningSubject.mathematik}) =>
    TaskInstance(
      taskInstanceId: prompt,
      templateId: 'regression',
      childId: 'local',
      seedHash: 'fixed',
      subject: subject,
      skillId: const SkillId('halve'),
      taskType: TaskType.multipleChoice,
      difficulty: 2,
      parameters: const {},
      prompt: prompt,
      options: const [],
      correctAnswer: answer,
      visualPayload: const VisualPayload(type: VisualType.none),
      helpPayload: const HelpPayload(),
      generatedAt: DateTime.utc(2026, 12, 6),
    );

void main() {
  test('the retired solution card has no route into the practice UI', () {
    final code =
        File('lib/features/learning/learning_content.dart').readAsStringSync();
    expect(code, isNot(contains('LumoVisualAidService')));
    expect(code, isNot(contains('_VisualAidCard')));
    final sources = Directory('lib/features')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final file in sources) {
      expect(file.readAsStringSync(), isNot(contains('Lumos Bildidee:')),
          reason: file.path);
    }
  });

  test('at every help level halving uses material instead of a supplied answer',
      () {
    for (final prompt in ['Was ist die Hälfte von 12?', 'Halbiere 18.']) {
      for (final level in [1, 2, 3]) {
        final model =
            task(prompt, answer: 'DIE LÖSUNG SOLL NICHT SICHTBAR WERDEN');
        for (final question in [null, ...TutorQuestion.values]) {
          final frame = TaskTutorFrame.forTask(
              model, null, level, 'DIE LÖSUNG SOLL NICHT SICHTBAR WERDEN',
              question: question);
          expect(frame.halfTotal, prompt.contains('12') ? 12 : 18);
          expect(frame.instruction,
              isNot(contains(model.correctAnswer.toString())));
          expect(frame.items, ['Vorrat', 'Linke Gruppe', 'Rechte Gruppe']);
        }
      }
    }
  });

  testWidgets('a child distributes all twelve and must still answer the task',
      (tester) async {
    final model = task('Was ist die Hälfte von 12?');
    final frame =
        TaskTutorFrame.forTask(model, null, 3, 'Die richtige Lösung ist: 6');
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: TaskTutorBoard(
      task: model,
      frame: frame,
      quiet: true,
      voice: null,
      ownsVoice: (_) => false,
      onRepeat: () {},
      onNext: () {},
      onClose: () {},
    )))));
    expect(find.byType(LumoTeachingBoardSurface), findsOneWidget);
    expect(find.text('Was ist die Hälfte von 12?'), findsOneWidget);
    expect(find.text('6'), findsNothing);
    expect(find.text('Die richtige Lösung ist: 6'), findsNothing);
    final move = find.byKey(const ValueKey('tutor-halving-move'));
    expect(tester.getSize(move).height, greaterThanOrEqualTo(48));
    for (var i = 0; i < 12; i++) {
      expect(
          find.text(i.isEven
              ? 'Einen Stein links ablegen'
              : 'Einen Stein rechts ablegen'),
          findsOneWidget);
      await tester.ensureVisible(move);
      await tester.tap(move);
      await tester.pump();
    }
    expect(move, findsNothing);
    expect(find.bySemanticsLabel('Links, 6 Steine'), findsOneWidget);
    expect(find.bySemanticsLabel('Rechts, 6 Steine'), findsOneWidget);
    expect(find.textContaining('gib deine Antwort bei der Aufgabe ein'),
        findsOneWidget);
    expect(find.text('6'), findsNothing);
  });
}
