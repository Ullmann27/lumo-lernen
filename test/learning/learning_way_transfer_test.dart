import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';
import 'package:lumo_lernen/domain/learning/lumo_learning_domain.dart';
import 'package:lumo_lernen/features/learning/adapters/legacy_lumo_task_adapter.dart';
import 'package:lumo_lernen/features/learning/renderers/adaptive_task_renderer.dart';
import 'package:lumo_lernen/features/learning/widgets/learning_way_transfer.dart';

import 'interactive_task_workspace_test.dart'
    show banana, showWorkspace, tap, task;

TaskInstance division() => task(
    id: '24-auf-4',
    prompt: '24 : 4 = ?',
    answer: 6,
    choices: const [5, 6, 8],
    visual: VisualType.divisionGroups,
    data: const {'operation': 'division', 'left': 24, 'right': 4});

void main() {
  test('each challenge uses another example and exactly one correct option',
      () {
    final water = const LegacyLumoTaskAdapter().toTaskInstance(
      task: ExerciseFactory(seed: 55).nextExact(
          grade: 3, subject: 'Sachunterricht', unit: 'Wasserkreislauf'),
      childId: 'way-fixture',
      difficulty: 3,
    );
    for (final source in [division(), banana(), water]) {
      final challenge = LearningWayChallenge.forTask(source)!;
      expect(challenge.prompt, isNot(source.prompt));
      expect(challenge.options.toSet(), hasLength(3));
      expect(challenge.options[challenge.correctIndex], isNotEmpty);
    }
    final numbers = LearningWayChallenge.forTask(division())!;
    expect(numbers.prompt, contains('28'));
    expect(numbers.options[numbers.correctIndex], '7');
    expect(LearningWayChallenge.forTask(task()), isNull);
  });

  testWidgets(
      'practice offers a separate challenge only after a correct answer',
      (tester) async {
    final answers = <AdaptiveTaskAnswer>[];
    await showWorkspace(
        tester,
        AdaptiveTaskRenderer(
            task: division(),
            offerLearningWayTransfer: true,
            onAnswered: answers.add),
        size: const Size(344, 882));
    const key = ValueKey('learning-way-transfer');
    expect(find.byKey(key), findsNothing);
    final response = find.text('6');
    await tester.ensureVisible(response);
    await tester.pumpAndSettle();
    await tester.tap(response);
    await tester.pumpAndSettle();
    expect(answers.single.correct, isTrue);
    await tap(tester, 'learning-way-transfer');
    expect(find.textContaining('28 Steine'), findsOneWidget);
    final check = LearningWayChallenge.forTask(division())!;
    await tap(tester, 'learning-way-option-${(check.correctIndex + 1) % 3}');
    expect(find.textContaining('Noch nicht'), findsOneWidget);
    await tap(tester, 'learning-way-option-${check.correctIndex}');
    expect(find.text('Beim zweiten Versuch richtig.'), findsOneWidget);
    expect(answers, hasLength(1));
  });

  testWidgets('a graded test never offers learning way methods or transfer',
      (tester) async {
    await showWorkspace(
        tester,
        AdaptiveTaskRenderer(
            task: division(),
            allowRetry: false,
            offerLearningWayTransfer: true));
    expect(find.byKey(const ValueKey('division-explain')), findsNothing);
    final response = find.text('6');
    await tester.ensureVisible(response);
    await tester.pumpAndSettle();
    await tester.tap(response);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('learning-way-transfer')), findsNothing);
  });
}
