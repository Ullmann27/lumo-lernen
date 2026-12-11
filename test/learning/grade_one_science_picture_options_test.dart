import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';
import 'package:lumo_lernen/domain/learning/lumo_learning_domain.dart';
import 'package:lumo_lernen/features/learning/adapters/legacy_lumo_task_adapter.dart';
import 'package:lumo_lernen/features/learning/renderers/adaptive_task_renderer.dart';

TaskInstance _from(LumoTask task) =>
    const LegacyLumoTaskAdapter().toTaskInstance(
      task: task,
      childId: 'offline-qa',
      difficulty: task.grade,
      now: DateTime.utc(2026, 12, 9),
    );

TaskInstance _exact(String unit, String prompt) => _from(Iterable.generate(
    300,
    (seed) => ExerciseFactory(seed: seed).nextExact(
          grade: 1,
          subject: 'Sachunterricht',
          unit: unit,
          currentGradeOnly: true,
        )).firstWhere((task) => task.prompt == prompt));

LumoTask _weather({
  int grade = 1,
  List<String> options = const ['Regen', 'Wind', 'Sonne', 'Nebel'],
}) =>
    LumoTask(
        id: 'visual-weather',
        grade: grade,
        subject: 'Sachunterricht',
        unit: 'Wetter',
        prompt: 'Was fällt aus Wolken als Wasser?',
        choices: options,
        answer: 'Regen',
        explanation: 'Regen besteht aus Wassertropfen.');

Future<void> _open(WidgetTester t, TaskInstance task,
    {required double width,
    double scale = 1,
    ValueChanged<AdaptiveTaskAnswer>? onAnswered}) async {
  await t.binding.setSurfaceSize(Size(width, 840));
  addTearDown(() => t.binding.setSurfaceSize(null));
  await t.pumpWidget(MaterialApp(
    builder: (context, child) => MediaQuery(
      data:
          MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: Scaffold(
        body: SingleChildScrollView(
            child: AdaptiveTaskRenderer(
      key: ValueKey(task.taskInstanceId),
      task: task,
      reduceMotion: true,
      onAnswered: onAnswered,
    ))),
  ));
  await t.pump();
}

Finder _picture(String label) =>
    find.byKey(ValueKey('science-choice-picture-$label'));

void main() {
  testWidgets(
      'a real weather card has four neutral choices and taps score the exact objects',
      (t) async {
    final task = _exact('Wetter', 'Was fällt aus Wolken als Wasser?');
    final events = <AdaptiveTaskAnswer>[];
    await _open(t, task, width: 344, onAnswered: events.add);
    for (final option in task.options) {
      expect(_picture(option.label), findsOneWidget);
      expect(t.getSize(_picture(option.label)), const Size(54, 54));
    }
    expect(events, isEmpty);
    await t.ensureVisible(_picture('Wind'));
    await t.tap(_picture('Wind'));
    await t.pump();
    expect(events.single.correct, isFalse);
    expect(events.single.answer, 'Wind');
    await t.ensureVisible(_picture('Regen'));
    await t.tap(_picture('Regen'));
    await t.pump();
    expect(events.last.correct, isTrue);
    expect(events.last.answer, 'Regen');
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'all four picture options in a real animal lesson survive narrow large text',
      (t) async {
    final task = _exact('Tiere', 'Welches Tier ist ein Fisch?');
    await _open(t, task, width: 320, scale: 2);
    for (final option in task.options) {
      await t.ensureVisible(_picture(option.label));
      expect(_picture(option.label).hitTestable(), findsOneWidget);
    }
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'unknown option or grade two keeps every option in text without answer clues',
      (t) async {
    await _open(
        t, _from(_weather(options: ['Regen', 'Wind', 'Sonne', 'Jause'])),
        width: 344);
    for (final item in ['Regen', 'Wind', 'Sonne', 'Jause']) {
      expect(_picture(item), findsNothing);
      expect(find.byKey(ValueKey('answer-option-$item')), findsOneWidget);
    }
    await _open(t, _from(_weather(grade: 2)), width: 690);
    expect(_picture('Regen'), findsNothing);
    expect(t.takeException(), isNull);
  });
}
