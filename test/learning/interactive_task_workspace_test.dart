import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';
import 'package:lumo_lernen/features/learning/adapters/legacy_lumo_task_adapter.dart';
import 'package:lumo_lernen/domain/learning/lumo_learning_domain.dart';
import 'package:lumo_lernen/features/learning/renderers/adaptive_task_renderer.dart';
import 'package:lumo_lernen/features/learning/widgets/interactive_task_workspace.dart';
import 'package:lumo_lernen/widgets/fox/lumo_pointed_object.dart';

import '../helpers/lumo_capture.dart';

TaskInstance task({
  String id = 'checked-eight-plus-five',
  LearningSubject subject = LearningSubject.mathematik,
  VisualType visual = VisualType.dots,
  String prompt = '8 + 5 = ?',
  Object answer = 13,
  List<Object> choices = const [12, 13, 14],
  Map<String, Object?> data = const {
    'operation': 'addition',
    'left': 8,
    'right': 5,
  },
}) =>
    TaskInstance(
      taskInstanceId: id,
      templateId: 'checked-workspace-fixture',
      childId: 'local-fixture',
      seedHash: id,
      subject: subject,
      skillId: const SkillId('workspace-fixture'),
      taskType: TaskType.multipleChoice,
      difficulty: 1,
      parameters: const {},
      prompt: prompt,
      options: [
        for (final value in choices)
          AnswerOption(id: '$value', label: '$value', payload: value)
      ],
      correctAnswer: answer,
      visualPayload: VisualPayload(type: visual, data: data),
      helpPayload: const HelpPayload(
        shortHint: 'Schau dir die gegebenen Angaben genau an.',
        guidedSteps: [
          'Schau genau hin.',
          'Probiere mit den Dingen.',
          'Prüfe einen Schritt nach dem anderen.'
        ],
      ),
      generatedAt: DateTime(2026, 11, 15),
    );

TaskInstance banana() => task(
      id: 'checked-banana',
      subject: LearningSubject.deutsch,
      visual: VisualType.syllables,
      prompt: 'Wie viele Silben hat Banane?',
      answer: 3,
      choices: const [2, 3, 4],
      data: const {
        'word': 'Banane',
        'syllables': ['Ba', 'na', 'ne']
      },
    );

TaskInstance pattern() => task(
      id: 'checked-pattern',
      subject: LearningSubject.logik,
      visual: VisualType.sequence,
      prompt: 'Kreis – Dreieck – Kreis – Dreieck – Kreis. Welche Form folgt?',
      answer: 'Dreieck',
      choices: const ['Kreis', 'Dreieck', 'Quadrat'],
      data: const {
        'sequence': ['Kreis', 'Dreieck', 'Kreis', 'Dreieck', 'Kreis'],
        'period': 2
      },
    );

Future<void> showWorkspace(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(440, 1000),
  double textScale = 1,
  bool quiet = true,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(
    theme: ThemeData(fontFamily: 'Nunito', brightness: Brightness.dark),
    home: MediaQuery(
      data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
          disableAnimations: quiet),
      child: Scaffold(
        backgroundColor: const Color(0xFF071B32),
        body: RepaintBoundary(
          key: const ValueKey('workspace-capture'),
          child: SingleChildScrollView(
            child: Padding(padding: const EdgeInsets.all(16), child: child),
          ),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<void> tap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

Future<void> _captureWay(
    WidgetTester tester, String name, String target) async {
  final destination = Platform.environment['LUMO_WAY_CAPTURES'];
  if (destination == null) return;
  await Scrollable.ensureVisible(tester.element(find.byKey(ValueKey(target))),
      alignment: .35);
  await tester.pumpAndSettle();
  await captureLumoBoundary(
      tester, const ValueKey('workspace-capture'), '$destination/$name.png');
}

/// The gesture and the material share a layout. Object identity comes from
/// the live board, including when a wrong tap leaves the model unchanged.
String pointedObject(WidgetTester tester) =>
    tester.widget<LumoPointedObject>(find.byType(LumoPointedObject)).targetId;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadLumoCaptureFonts);

  testWidgets('a pointing paw settles once and holds still in quiet mode',
      (tester) async {
    Widget point(bool reduced) => LumoPointedObject(
        targetId: 'sample',
        reduceMotion: reduced,
        child: const Text('Ba'));
    final pose = find.descendant(
        of: find.byType(LumoPointedObject), matching: find.byType(Transform));
    double angle() => tester.widget<Transform>(pose).transform.entry(1, 0);

    await showWorkspace(tester, const SizedBox(), quiet: false);
    await tester.pumpWidget(MaterialApp(home: Center(child: point(false))));
    expect(angle(), closeTo(0, .001));
    await tester.pump(const Duration(milliseconds: 150));
    final halfway = angle();
    expect(halfway, greaterThan(0));
    await tester.pump(const Duration(milliseconds: 220));
    final held = angle();
    expect(held, greaterThan(halfway));
    await tester.pump(const Duration(seconds: 2));
    expect(angle(), held);

    for (final systemQuiet in [true, false]) {
      await showWorkspace(tester, point(!systemQuiet), quiet: systemQuiet);
      expect(find.descendant(of: find.byType(LumoPointedObject),
          matching: find.byType(TweenAnimationBuilder<double>)), findsNothing);
      expect(angle(), held);
    }
  });

  testWidgets('Zeig mir deinen Weg compares unequal groups without grading',
      (tester) async {
    final answers = <AdaptiveTaskAnswer>[];
    final events = <TaskWorkspaceInteraction>[];
    final division = task(
        id: '24-auf-4',
        prompt: '24 : 4 = ?',
        answer: 6,
        choices: const [5, 6, 8],
        visual: VisualType.divisionGroups,
        data: const {'operation': 'division', 'left': 24, 'right': 4});
    await showWorkspace(
        tester,
        AdaptiveTaskRenderer(
            task: division, onAnswered: answers.add, onInteraction: events.add),
        size: const Size(344, 882),
        textScale: 1.4);
    expect(find.byType(LumoPointedObject), findsNothing);
    await tap(tester, 'division-explain');
    expect(pointedObject(tester), 'group-supply');
    expect(events.last.objectId, 'group-supply');
    final add = tester
        .widget<OutlinedButton>(find.byKey(const ValueKey('group-0-add')))
        .onPressed!;
    for (var i = 0; i < 8; i++) {
      add();
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('division-compare')), findsOneWidget);
    expect(pointedObject(tester), 'group-1');
    expect(events.last.explanation, contains('Gruppe 1'));
    expect(events.last.explanation, contains('Gruppe 2'));
    expect(events.last.explanation, isNot(contains('6 Steine')));
    await _captureWay(tester, 'division', 'group-1');
    await tap(tester, 'division-move-one');
    expect(events.last.visibleState['allocations'], [7, 1, 0, 0]);
    expect(pointedObject(tester), 'group-2');
    expect(events.last.visibleState['supply'], 16);
    expect(events.last.isHelp, isTrue);
    await tap(tester, 'workspace-reset');
    expect(find.byType(LumoPointedObject), findsNothing);
    await tap(tester, 'group-share-round');
    expect(events.last.visibleState['allocations'], [1, 1, 1, 1]);
    expect(events.last.visibleState['supply'], 20);
    expect(answers, isEmpty);
  });

  testWidgets('Zeig mir deinen Weg highlights the first misplaced syllable',
      (tester) async {
    final events = <TaskWorkspaceInteraction>[];
    await showWorkspace(tester,
        InteractiveTaskWorkspace(task: banana(), onInteraction: events.add));
    await tap(tester, 'workspace-reveal-syllables');
    await tap(tester, 'workspace-arrange-syllables');
    await tap(tester, 'token-bank-2');
    expect(events.last.visibleState['syllableMismatch'], 0);
    expect(pointedObject(tester), 'token-work-2');
    expect(events.last.explanation, contains('erste'));
    expect(events.last.explanation, isNot(contains('Ba ist')));
    expect(find.byKey(const ValueKey('syllable-0')), findsNothing);
    await _captureWay(tester, 'silben', 'token-work-2');
    await tap(tester, 'token-work-2');
    await tap(tester, 'token-bank-1');
    expect(events.last.visibleState['syllableMismatch'], isNull);
    expect(find.byType(LumoPointedObject), findsNothing);
    await tap(tester, 'syllable-way-clap');
    expect(events.last.action, 'explainLearningWay');
    expect(events.last.isHelp, isTrue);
  });

  testWidgets(
      'Zeig mir deinen Weg keeps the drop at its station when a step is skipped',
      (tester) async {
    final events = <TaskWorkspaceInteraction>[];
    final answers = <AdaptiveTaskAnswer>[];
    final generated = ExerciseFactory(seed: 55).nextExact(
        grade: 3,
        subject: 'Sachunterricht',
        unit: 'Wasserkreislauf',
        currentGradeOnly: true);
    final water = const LegacyLumoTaskAdapter()
        .toTaskInstance(task: generated, childId: 'way-fixture', difficulty: 3);
    await showWorkspace(
        tester,
        AdaptiveTaskRenderer(
            task: water, onAnswered: answers.add, onInteraction: events.add),
        size: const Size(344, 882),
        textScale: 1.4);
    await tap(tester, 'water-step-2');
    expect(events.last.visibleState['waterStep'], 0);
    expect(events.last.visibleState['waterAttempt'], 2);
    expect(events.last.objectId, 'water-step-0');
    expect(pointedObject(tester), 'water-step-0');
    expect(events.last.explanation, contains('Wärme'));
    await _captureWay(tester, 'wasser', 'water-step-0');
    for (final step in [1, 2, 3, 0]) {
      await tap(tester, 'water-step-$step');
      expect(pointedObject(tester), 'water-step-$step');
    }
    expect(events.last.visibleState['waterStep'], 0);
    expect(events.last.visibleState['waterLap'], isTrue);
    expect(answers, isEmpty);
    await tap(tester, 'workspace-reset');
    expect(events.last.visibleState['waterLap'], isFalse);
  });

  testWidgets('regular practice renders a full 10 by 10 array without grading',
      (tester) async {
    final answers = <AdaptiveTaskAnswer>[];
    final interactions = <TaskWorkspaceInteraction>[];
    await showWorkspace(
      tester,
      AdaptiveTaskRenderer(
        task: task(
            id: 'ten-times-ten',
            prompt: '10 × 10 = ?',
            answer: 100,
            choices: const [
              90,
              100,
              110
            ],
            data: const {
              'operation': 'multiplication',
              'left': 10,
              'right': 10
            }),
        onAnswered: answers.add,
        onInteraction: interactions.add,
      ),
      size: const Size(344, 882),
      textScale: 1.4,
    );
    final array = find.byKey(const ValueKey('learning-times-array'));
    final captures = Platform.environment['LUMO_LIVE_VISUAL_CAPTURES'];
    if (captures != null) {
      await captureLumoBoundary(tester, const ValueKey('workspace-capture'),
          '$captures/learn-times-fold-cover.png');
    }
    expect(array, findsOneWidget);
    expect(find.byKey(const ValueKey('times-group-9-stone-9')), findsOneWidget);
    expect(find.byKey(const ValueKey('times-group-10')), findsNothing);
    final control = find.byKey(const ValueKey('times-group-9'));
    expect(tester.getSize(control).shortestSide, greaterThanOrEqualTo(48));
    await tap(tester, 'times-group-9');
    expect(interactions.last.visibleState['countedGroups'], [9]);
    expect(answers, isEmpty);
    await tap(tester, 'workspace-reset');
    expect(interactions.last.visibleState['countedGroups'], isEmpty);
  });

  testWidgets('selected number in a sequence is the pointed object',
      (tester) async {
    final sequence = task(id: 'in-fours', prompt: '4, 8, 12, …',
        answer: 16, choices: const [14, 16, 20], data: const {
          'sequence': [4, 8, 12], 'step': 4,
        });
    await showWorkspace(tester, InteractiveTaskWorkspace(task: sequence));
    await tap(tester, 'number-pattern-1');
    expect(pointedObject(tester), 'number-pattern-1');
    await tap(tester, 'number-pattern-2');
    expect(pointedObject(tester), 'number-pattern-2');
  });

  testWidgets('large division conserves stones across an equal sharing round',
      (tester) async {
    final events = <TaskWorkspaceInteraction>[];
    await showWorkspace(
        tester,
        AdaptiveTaskRenderer(
          task: task(
              id: '72-shared',
              prompt: '72 : 9 = ?',
              answer: 8,
              choices: const [7, 8, 9],
              visual: VisualType.divisionGroups,
              data: const {'operation': 'division', 'left': 72, 'right': 9}),
          onInteraction: events.add,
        ),
        size: const Size(690, 829));
    expect(events.last.visibleState['supply'], 72);
    await tap(tester, 'division-explain');
    expect(pointedObject(tester), 'group-supply');
    await tap(tester, 'group-share-round');
    expect(pointedObject(tester), 'group-0');
    expect(events.last.visibleState['allocations'], List.filled(9, 1));
    expect(events.last.visibleState['supply'], 63);
    await tap(tester, 'group-8-add');
    expect(
        events.last.visibleState['allocations'], [1, 1, 1, 1, 1, 1, 1, 1, 2]);
    expect(events.last.visibleState['supply'], 62);
    await tap(tester, 'group-8-return');
    expect(events.last.visibleState['allocations'], List.filled(9, 1));
    expect(events.last.visibleState['supply'], 63);
    final captures = Platform.environment['LUMO_LIVE_VISUAL_CAPTURES'];
    if (captures != null) {
      await tester
          .ensureVisible(find.byKey(const ValueKey('group-share-round')));
      await tester.pumpAndSettle();
      await captureLumoBoundary(tester, const ValueKey('workspace-capture'),
          '$captures/learn-division-fold-open.png');
    }
  });

  testWidgets(
      'real class 2 clock lets children inspect each hand without grading',
      (tester) async {
    final taskData = ExerciseFactory(seed: 70).nextExact(
        grade: 2,
        subject: 'Mathematik',
        unit: 'Uhrzeit',
        currentGradeOnly: true);
    final exercise = const LegacyLumoTaskAdapter().toTaskInstance(
        task: taskData, childId: 'clock-fixture', difficulty: 2);
    final events = <TaskWorkspaceInteraction>[];
    final answers = <AdaptiveTaskAnswer>[];
    await showWorkspace(
        tester,
        AdaptiveTaskRenderer(
          task: exercise,
          onAnswered: answers.add,
          onInteraction: events.add,
        ),
        size: const Size(344, 882),
        textScale: 1.4);
    expect(find.byKey(const ValueKey('learning-clock-known')), findsOneWidget);
    await tap(tester, 'clock-focus-minutes');
    expect(events.last.visibleState['clockFocus'], 'minutes');
    expect(events.last.isHelp, isTrue);
    expect(events.last.explanation, contains('fünf Minuten'));
    expect(events.last.explanation,
        isNot(contains(exercise.correctAnswer.toString())));
    await tap(tester, 'clock-focus-hours');
    expect(events.last.visibleState['clockFocus'], 'hours');
    expect(answers, isEmpty);
    await tap(tester, 'workspace-reset');
    expect(events.last.visibleState['clockFocus'], isNull);
  });

  testWidgets('generated exchange task shows only the requested denomination',
      (tester) async {
    final taskData = ExerciseFactory(seed: 51).nextExact(
        grade: 3,
        subject: 'Mathematik',
        unit: 'Geld bis 100 Euro',
        currentGradeOnly: true);
    final exercise = const LegacyLumoTaskAdapter().toTaskInstance(
        task: taskData, childId: 'money-fixture', difficulty: 3);
    final events = <TaskWorkspaceInteraction>[];
    final answers = <AdaptiveTaskAnswer>[];
    await showWorkspace(
        tester,
        AdaptiveTaskRenderer(
          task: exercise,
          onAnswered: answers.add,
          onInteraction: events.add,
        ),
        size: const Size(320, 800),
        textScale: 1.4);
    final model = exercise.visualPayload.data;
    final denomination = model['denominationCents']! as int;
    final target = model['targetCents']! as int;
    expect(events.last.visibleState['placedCents'], 0);
    expect(find.byKey(const ValueKey('exchange-workbench')), findsOneWidget);
    final add = tester
        .widget<OutlinedButton>(find.byKey(const ValueKey('exchange-add')))
        .onPressed!;
    for (var i = 0; i < 104; i++) {
      add();
    }
    await tester.pumpAndSettle();
    expect(events.last.visibleState['placedCents'], target);
    expect(events.last.visibleState['pieceCount'], target ~/ denomination);
    expect(answers, isEmpty);
    await tap(tester, 'exchange-return');
    expect(events.last.visibleState['placedCents'], target - denomination);
    await tap(tester, 'workspace-reset');
    expect(events.last.visibleState['pieceCount'], 0);
  });

  testWidgets(
      'regular maths builds the original equation and only fills it after a correct answer',
      (tester) async {
    final answers = <AdaptiveTaskAnswer>[];
    await showWorkspace(
        tester,
        AdaptiveTaskRenderer(
          task: task(),
          onAnswered: answers.add,
        ),
        quiet: false);
    expect(
        find.byKey(const ValueKey('learning-equation-reveal')), findsOneWidget);
    expect(find.text('8 + 5 = ?'), findsOneWidget);
    expect(find.text('8 + 5 = 13'), findsNothing);
    final answer = find.text('13');
    await tester.ensureVisible(answer);
    await tester.pumpAndSettle();
    await tester.tap(answer);
    await tester.pumpAndSettle();
    expect(answers.single.correct, isTrue);
    expect(find.text('8 + 5 = 13'), findsOneWidget);
  });

  testWidgets('8 + 5 conserves thirteen distinct objects while completing ten',
      (tester) async {
    final events = <TaskWorkspaceInteraction>[];
    await showWorkspace(tester,
        InteractiveTaskWorkspace(task: task(), onInteraction: events.add));
    expect(events.last.visibleState['inFrame'], 8);
    expect(events.last.visibleState['inSupply'], 5);
    expect((events.last.visibleState['objects'] as List).length, 13);
    await tap(tester, 'quantity-add');
    expect(events.last.visibleState['inFrame'], 9);
    expect(events.last.visibleState['freePlaces'], 1);
    await tap(tester, 'quantity-add');
    final state = events.last.visibleState;
    expect(state['inFrame'], 10);
    expect(state['inSupply'], 3);
    expect(state['freePlaces'], 0);
    final objects = state['objects'] as List;
    expect(objects.length, 13);
    expect(objects.map((o) => (o as Map)['id']).toSet().length, 13);
    expect(
        objects.where((o) => (o as Map)['location'] == 'ten-frame').length, 10);
    expect(events.last.explanation, contains('10 + 3'));
    expect(events.last.explanation, isNot(contains('= 13')));
    await tap(tester, 'workspace-reset');
    expect(events.last.visibleState['inFrame'], 8);
    expect(events.last.visibleState['inSupply'], 5);
  });

  testWidgets('subtraction across ten follows the stones in both directions',
      (tester) async {
    final events = <TaskWorkspaceInteraction>[];
    Future<void> start(int left, int right) => showWorkspace(tester,
        InteractiveTaskWorkspace(
          task: task(id: 'take-$left-$right', prompt: '$left − $right = ?',
              answer: left - right, data: {'operation': 'subtraction', 'left': left, 'right': right}),
          onInteraction: events.add,
        ), size: const Size(360, 800));
    await start(13, 5);
    expect(find.textContaining('Tippe 3 Steine'), findsOneWidget);
    await tap(tester, 'subtraction-predict-false');
    expect(find.textContaining('Größer würde sie beim Dazulegen'), findsOneWidget);
    expect(events.last.visibleState['remaining'], 13);
    await tap(tester, 'subtraction-predict-true');
    expect(find.textContaining('Jeder weggelegte Stein'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await tap(tester, 'remaining-counter-$i');
    }
    expect(find.textContaining('Jetzt liegen genau zehn da.'), findsOneWidget);
    expect(events.last.visibleState['stillToRemove'], 2);
    await tap(tester, 'remaining-counter-3');
    expect(find.textContaining('noch einen Stein weg.'), findsOneWidget);
    await tap(tester, 'removed-counter-3');
    expect(events.last.visibleState['remaining'], 10);
    await tap(tester, 'remaining-counter-3');
    await tap(tester, 'remaining-counter-4');
    expect(events.last.visibleState['remaining'], 8);
    expect(find.textContaining('Wie viele sind geblieben?'), findsOneWidget);
    await tap(tester, 'workspace-reset');
    expect(events.last.visibleState['remaining'], 13);
    expect(find.textContaining('Jeder weggelegte Stein'), findsNothing);
    await start(11, 4);
    expect(find.textContaining('Tippe einen Stein'), findsOneWidget);
    await start(15, 2);
    expect(find.byKey(const ValueKey('subtraction-predict-true')), findsNothing);
  });

  testWidgets('subtraction refuses extra fast removals and keeps total fixed',
      (tester) async {
    final events = <TaskWorkspaceInteraction>[];
    await showWorkspace(
        tester,
        InteractiveTaskWorkspace(
          task: task(
              id: 'take-five',
              prompt: '12 − 5 = ?',
              answer: 7,
              data: const {'operation': 'subtraction', 'left': 12, 'right': 5}),
          onInteraction: events.add,
        ));
    // These callbacks intentionally run before a rebuild, like queued taps.
    final callbacks = [
      for (var i = 0; i < 8; i++)
        tester
            .widget<InkWell>(find.descendant(
                of: find.byKey(ValueKey('remaining-counter-$i')),
                matching: find.byType(InkWell)))
            .onTap!
    ];
    for (final callback in callbacks) {
      callback();
    }
    await tester.pumpAndSettle();
    expect(events.last.visibleState['remaining'], 7);
    expect(events.last.visibleState['stillToRemove'], 0);
    expect((events.last.visibleState['removed'] as List).length, 5);
    expect(
        find.byWidgetPredicate((w) =>
            w.key is ValueKey<String> &&
            (w.key as ValueKey<String>).value.startsWith('removed-counter-')),
        findsNWidgets(5));
    expect(
        find.byWidgetPredicate((w) =>
            w.key is ValueKey<String> &&
            (w.key as ValueKey<String>).value.startsWith('remaining-counter-')),
        findsNWidgets(7));
    await tap(tester, 'removed-counter-0');
    expect(events.last.visibleState['remaining'], 8);
  });

  testWidgets('group actions cannot create or lose counters during rapid taps',
      (tester) async {
    final events = <TaskWorkspaceInteraction>[];
    await showWorkspace(
        tester,
        InteractiveTaskWorkspace(
          task: task(
              id: 'one-divided-one',
              prompt: '1 : 1 = ?',
              answer: 1,
              visual: VisualType.divisionGroups,
              data: const {'operation': 'division', 'left': 1, 'right': 1}),
          onInteraction: events.add,
        ));
    final add = tester
        .widget<OutlinedButton>(find.byKey(const ValueKey('group-0-add')))
        .onPressed!;
    add();
    add();
    add();
    await tester.pumpAndSettle();
    expect(events.last.visibleState['allocations'], [1]);
    expect(events.last.visibleState['supply'], 0);
    final remove = tester
        .widget<InkWell>(find.descendant(
            of: find.byKey(const ValueKey('group-0-counter-0')),
            matching: find.byType(InkWell)))
        .onTap!;
    remove();
    remove();
    remove();
    await tester.pumpAndSettle();
    expect(events.last.visibleState['allocations'], [0]);
    expect(events.last.visibleState['supply'], 1);
  });

  testWidgets(
      'Banane uses verified units and host highlight, never an audio timer',
      (tester) async {
    final events = <TaskWorkspaceInteraction>[];
    await showWorkspace(tester,
        InteractiveTaskWorkspace(task: banana(), onInteraction: events.add));
    expect(find.text('Banane'), findsOneWidget);
    expect(find.byKey(const ValueKey('syllable-0')), findsNothing);
    await tap(tester, 'workspace-reveal-syllables');
    expect(events.last.isHelp, isTrue);
    expect(find.text('Ba'), findsOneWidget);
    expect(find.text('na'), findsOneWidget);
    expect(find.text('ne'), findsOneWidget);
    await tap(tester, 'syllable-1');
    expect(events.last.objectId, 'syllable-1');
    expect(pointedObject(tester), 'syllable-1');
    expect(events.last.visibleState['activeSyllable'], 1);
    await tester.pump(const Duration(seconds: 3));
    expect(events.last.visibleState['activeSyllable'], 1);
    await tap(tester, 'workspace-arrange-syllables');
    for (final id in [1, 2, 0]) {
      await tap(tester, 'token-bank-$id');
    }
    expect(events.last.visibleState['arranged'], [1, 2, 0]);
    expect(find.text('Ba'), findsOneWidget);
    expect(events.last.visibleState['syllablesVisible'], isFalse);
    await tap(tester, 'workspace-arrange-syllables');
    expect(find.byKey(const ValueKey('syllable-0')), findsOneWidget);
  });

  testWidgets('pattern uses shapes, highlights repetition and does not answer',
      (tester) async {
    final events = <TaskWorkspaceInteraction>[];
    await showWorkspace(tester,
        InteractiveTaskWorkspace(task: pattern(), onInteraction: events.add));
    expect(find.byKey(const ValueKey('interactive-workspace-pattern')),
        findsOneWidget);
    for (var i = 0; i < 5; i++) {
      expect(find.byKey(ValueKey('pattern-$i')), findsOneWidget);
    }
    expect(find.text('Dreieck'), findsNothing,
        reason: 'The answer is not printed by the exploration surface.');
    await tap(tester, 'workspace-show-pattern-group');
    expect(events.last.isHelp, isTrue);
    expect(events.last.visibleState['groupVisible'], isTrue);
    expect(pointedObject(tester), 'pattern-0');
    expect(find.byKey(const ValueKey('pattern-group-hint')), findsOneWidget);
    final group = find.byKey(const ValueKey('pattern-group'));
    expect(group, findsOneWidget);
    expect(
        find.descendant(
            of: group, matching: find.byKey(const ValueKey('pattern-0'))),
        findsOneWidget);
    expect(
        find.descendant(
            of: group, matching: find.byKey(const ValueKey('pattern-1'))),
        findsOneWidget);
    expect(
        find.descendant(
            of: group, matching: find.byKey(const ValueKey('pattern-2'))),
        findsNothing);
    expect(events.last.explanation, isNot(contains('kommt Dreieck')));
  });

  testWidgets('queued token taps preserve earlier placements exactly once',
      (tester) async {
    final events = <TaskWorkspaceInteraction>[];
    await showWorkspace(tester,
        InteractiveTaskWorkspace(task: banana(), onInteraction: events.add));
    await tap(tester, 'workspace-reveal-syllables');
    await tap(tester, 'workspace-arrange-syllables');
    final callbacks = [
      for (final index in [1, 2, 0, 1])
        tester
            .widget<InkWell>(find.descendant(
                of: find.byKey(ValueKey('token-bank-$index')),
                matching: find.byType(InkWell)))
            .onTap!
    ];
    for (final callback in callbacks) {
      callback();
    }
    await tester.pumpAndSettle();
    expect(events.last.visibleState['arranged'], [1, 2, 0]);
    expect(events.last.visibleState['objectIds'],
        containsAll(['syllable-workbench', 'token-0', 'token-1', 'token-2']));
    expect(tester.takeException(), isNull);
  });

  testWidgets('unverified arithmetic never becomes a false quantity model',
      (tester) async {
    await showWorkspace(
        tester,
        InteractiveTaskWorkspace(
            task: task(answer: 15),
            fallback: const Text('Vorliegende Aufgabe')));
    expect(find.byKey(const ValueKey('interactive-workspace-evidence')),
        findsOneWidget);
    expect(find.byKey(const ValueKey('quantity-add')), findsNothing);
    await tap(tester, 'workspace-inspect-evidence');
    await tap(tester, 'evidence-0');
    expect(find.text('Vorliegende Aufgabe'), findsOneWidget);
  });

  testWidgets('changing tasks resets all exploration state without scoring',
      (tester) async {
    var current = task();
    late StateSetter update;
    final events = <TaskWorkspaceInteraction>[];
    await showWorkspace(tester, StatefulBuilder(builder: (context, setState) {
      update = setState;
      return InteractiveTaskWorkspace(task: current, onInteraction: events.add);
    }));
    await tap(tester, 'quantity-add');
    update(() => current = banana());
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('quantity-add')), findsNothing);
    expect(find.byKey(const ValueKey('syllable-0')), findsNothing);
    expect(events.last.taskId, 'checked-banana');
    expect(events.last.action, 'workspaceReady');
  });

  testWidgets('normal renderer records assistance and locks duplicate answers',
      (tester) async {
    final answers = <AdaptiveTaskAnswer>[];
    await showWorkspace(
        tester,
        AdaptiveTaskRenderer(
            task: banana(), onAnswered: answers.add, reduceMotion: true));
    await tap(tester, 'workspace-reveal-syllables');
    final answer = find.text('3');
    await tester.ensureVisible(answer);
    await tester.pump();
    await tester.tap(answer);
    await tester.pumpAndSettle();
    expect(answers.length, 1);
    expect(answers.single.correct, isTrue);
    expect(answers.single.hintUsed, isTrue);
    await tester.tap(answer);
    await tester.pumpAndSettle();
    expect(answers.length, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fraction parts stay distinct through rapid taps and reset',
      (tester) async {
    final events = <TaskWorkspaceInteraction>[];
    await showWorkspace(
        tester,
        InteractiveTaskWorkspace(
            task: task(
                id: 'quarter-plus-two-quarters',
                visual: VisualType.fractionPizza,
                prompt: '1/4 + 2/4 = ?',
                answer: '3/4',
                choices: const [
                  '1/4',
                  '2/4',
                  '3/4'
                ],
                data: const {
                  'operation': 'fraction_addition',
                  'numerator': 1,
                  'denominator': 4,
                  'extra': 2
                }),
            onInteraction: events.add),
        size: const Size(320, 800));
    expect(events.last.visibleState['denominator'], 4);
    expect(events.last.visibleState['selectedParts'], [0]);
    final callbacks = [
      for (final index in [1, 2])
        tester
            .widget<InkWell>(find.descendant(
                of: find.byKey(ValueKey('fraction-piece-$index')),
                matching: find.byType(InkWell)))
            .onTap!
    ];
    for (final callback in callbacks) {
      callback();
    }
    await tester.pumpAndSettle();
    expect(events.last.visibleState['selectedParts'], [0, 1, 2]);
    expect(events.last.explanation, contains('3 sind gerade markiert'));
    expect(find.byKey(const ValueKey('fraction-piece-4')), findsNothing);
    expect(tester.takeException(), isNull);
    await tap(tester, 'workspace-reset');
    expect(events.last.visibleState['selectedParts'], [0]);
    for (final event in events) {
      expect(event.visibleState['objectIds'], contains(event.objectId));
    }
  });

  testWidgets('incorrect fraction payload cannot display a false model',
      (tester) async {
    await showWorkspace(
        tester,
        InteractiveTaskWorkspace(
            task: task(
                visual: VisualType.fractionPizza,
                prompt: '1/4 + 2/4 = ?',
                answer: '4/4',
                data: const {
              'operation': 'fraction_addition',
              'numerator': 1,
              'denominator': 4,
              'extra': 2
            })));
    expect(find.byKey(const ValueKey('interactive-workspace-evidence')),
        findsOneWidget);
    expect(find.byKey(const ValueKey('fraction-disc')), findsNothing);
  });

  testWidgets('decimal columns preserve tenths without creating whole objects',
      (tester) async {
    final events = <TaskWorkspaceInteraction>[];
    await showWorkspace(
        tester,
        InteractiveTaskWorkspace(
            task: task(
                id: 'exact-tenths',
                visual: VisualType.none,
                prompt: '0,1 + 0,2 = ?',
                answer: '0,3',
                choices: const [
                  '0,3',
                  '0,4',
                  '0,5'
                ],
                data: const {
                  'operation': 'decimal_addition',
                  'decimalPlaces': 1,
                  'leftMinorUnits': 1,
                  'rightMinorUnits': 2,
                  'resultMinorUnits': 3
                }),
            onInteraction: events.add),
        size: const Size(320, 800),
        textScale: 1.4);
    expect(events.last.visibleState['kind'], 'decimal');
    expect(events.last.visibleState['decimalPlaces'], 1);
    expect(events.last.visibleState['leftMinorUnits'], 1);
    expect(events.last.visibleState['rightMinorUnits'], 2);
    expect(events.last.visibleState.containsKey('left'), isFalse);
    expect(events.last.visibleState.containsKey('objects'), isFalse);
    expect(find.byKey(const ValueKey('quantity-add')), findsNothing);
    expect(find.text('0,3'), findsNothing);
    await tap(tester, 'decimal-place-1');
    expect(events.last.explanation, contains('Zehntel'));
    expect(events.last.visibleState['focusedPlace'], 1);
    expect(events.last.isHelp, isFalse);
    expect(events.last.visibleState['objectIds'], contains('decimal-place-1'));
  });

  testWidgets('decimal answer and unit scale must agree before display',
      (tester) async {
    await showWorkspace(
        tester,
        InteractiveTaskWorkspace(
            task: task(
                visual: VisualType.none,
                prompt: '0,1 + 0,2 = ?',
                answer: '3',
                data: const {
              'operation': 'decimal_addition',
              'decimalPlaces': 1,
              'leftMinorUnits': 1,
              'rightMinorUnits': 2,
              'resultMinorUnits': 3
            })));
    expect(find.byKey(const ValueKey('interactive-workspace-evidence')),
        findsOneWidget);
    expect(find.byKey(const ValueKey('decimal-place-0')), findsNothing);
  });

  testWidgets('plant part inspection focuses the actual part and records help',
      (tester) async {
    final events = <TaskWorkspaceInteraction>[];
    await showWorkspace(
        tester,
        InteractiveTaskWorkspace(
            task: task(
                id: 'plant-water',
                subject: LearningSubject.sachkunde,
                visual: VisualType.none,
                prompt: 'Welcher Pflanzenteil nimmt Wasser auf?',
                answer: 'Wurzel',
                choices: const ['Wurzel', 'Blatt', 'Blüte'],
                data: const {'sceneKind': 'plant_parts', 'plantPart': 'root'}),
            onInteraction: events.add),
        size: const Size(320, 800),
        textScale: 1.4);
    expect(events.last.visibleState['focusedPart'], isNull);
    await tap(tester, 'plant-root');
    expect(events.last.visibleState['focusedPart'], 'root');
    expect(events.last.explanation, contains('nehmen Wasser'));
    expect(events.last.isHelp, isTrue);
    expect(
        events.last.visibleState['objectIds'],
        containsAll(
            ['plant-root', 'plant-stem', 'plant-leaf', 'plant-flower']));
    expect(tester.takeException(), isNull);
  });

  testWidgets('decreasing number pattern reveals its step but not its answer',
      (tester) async {
    final events = <TaskWorkspaceInteraction>[];
    await showWorkspace(
        tester,
        InteractiveTaskWorkspace(
            task: task(
                id: 'count-back-two',
                subject: LearningSubject.logik,
                visual: VisualType.sequence,
                prompt: '10, 8, 6, 4, ?',
                answer: 2,
                data: const {
                  'sequence': [10, 8, 6, 4],
                  'step': -2
                }),
            onInteraction: events.add),
        size: const Size(320, 800));
    expect(events.last.visibleState['kind'], 'numberPattern');
    expect(find.text('2'), findsNothing);
    await tap(tester, 'workspace-show-number-step');
    expect(find.text('Immer − 2'), findsOneWidget);
    expect(events.last.visibleState['stepVisible'], isTrue);
    expect(events.last.isHelp, isTrue);
    expect(events.last.explanation, contains('Zahlenschritt'));
    expect(
        events.last.visibleState['objectIds'], contains(events.last.objectId));
  });

  testWidgets('host speed and replay update the same current workspace',
      (tester) async {
    var slow = false;
    var replay = 0;
    late StateSetter update;
    final events = <TaskWorkspaceInteraction>[];
    final current = task();
    await showWorkspace(tester, StatefulBuilder(builder: (context, setState) {
      update = setState;
      return InteractiveTaskWorkspace(
          task: current,
          slow: slow,
          replaySerial: replay,
          onInteraction: events.add);
    }));
    await tap(tester, 'quantity-add');
    update(() => slow = true);
    await tester.pumpAndSettle();
    expect(find.text('Normales Tempo'), findsOneWidget);
    await tap(tester, 'workspace-change-representation');
    expect(events.last.visibleState['slow'], isTrue);
    expect(events.last.visibleState['representation'], 'numberLine');
    expect(events.last.visibleState['objectIds'], isNot(contains('initial-0')));
    expect(events.last.visibleState['objectIds'], contains('number-line'));
    update(() => replay++);
    await tester.pumpAndSettle();
    expect(events.last.visibleState['representation'], 'counters');
    expect(events.last.visibleState['moved'], 0);
    expect(events.last.visibleState['slow'], isTrue);
    for (final event in events) {
      expect(event.visibleState['objectIds'], contains(event.objectId));
    }
  });

  testWidgets('syllable selection follows actual host segment changes',
      (tester) async {
    String? active = 'syllable-0';
    late StateSetter update;
    final current = banana();
    await showWorkspace(tester, StatefulBuilder(builder: (context, setState) {
      update = setState;
      return InteractiveTaskWorkspace(
          task: current, helpLevel: 2, activeObjectId: active);
    }));
    expect(
        tester
            .widget<Semantics>(find.byKey(const ValueKey('syllable-0')))
            .properties
            .selected,
        isTrue);
    update(() => active = 'syllable-2');
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<Semantics>(find.byKey(const ValueKey('syllable-2')))
            .properties
            .selected,
        isTrue);
    expect(
        tester
            .widget<Semantics>(find.byKey(const ValueKey('syllable-0')))
            .properties
            .selected,
        isFalse);
    await tester.pump(const Duration(seconds: 3));
    expect(
        tester
            .widget<Semantics>(find.byKey(const ValueKey('syllable-2')))
            .properties
            .selected,
        isTrue);
  });

  for (final config in [
    ('phone-320', const Size(320, 800), 1.0),
    ('fold-cover', const Size(344, 882), 1.4),
    ('fold-open', const Size(840, 900), 1.0),
  ]) {
    for (final entry in [
      ('quantity', task()),
      ('syllables', banana()),
      ('pattern', pattern())
    ]) {
      testWidgets('real ${entry.$1} view fits ${config.$1}', (tester) async {
        await showWorkspace(
            tester, AdaptiveTaskRenderer(task: entry.$2, reduceMotion: true),
            size: config.$2, textScale: config.$3);
        final key = switch (entry.$1) {
          'quantity' => 'quantity-add',
          'syllables' => 'workspace-reveal-syllables',
          _ => 'workspace-show-pattern-group',
        };
        final size = tester.getSize(find.byKey(ValueKey(key)));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
        await tap(tester, key);
        if (entry.$1 == 'quantity') await tap(tester, key);
        expect(tester.takeException(), isNull);
        final directory = Platform.environment['LUMO_WORKSPACE_CAPTURES'];
        if (directory != null) {
          // Capture the actual interactive Flutter view after actual actions.
          // This intentionally makes no claim of a physical-device capture.
          final workspace = find.byType(InteractiveTaskWorkspace);
          await tester.ensureVisible(workspace);
          await tester.pumpAndSettle();
          await captureLumoBoundary(tester, const ValueKey('workspace-capture'),
              '$directory/${config.$1}-${entry.$1}.png');
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      });
    }
  }
}
