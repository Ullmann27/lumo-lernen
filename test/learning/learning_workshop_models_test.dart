import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lumo_lernen/features/learning/cross_grade_practice_screen.dart';
import 'package:lumo_lernen/features/learning/lab/learning_manipulatives.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_catalog.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_model_definitions.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_visuals.dart';

import '../helpers/learning_workshop_model_harness.dart';

String modelText(WidgetTester tester, String key) => tester
    .widget<Text>(find.descendant(
        of: find.byKey(ValueKey(key)), matching: find.byType(Text)))
    .data!;

void main() {
  test('seven original model types still bind their nine original guides', () {
    final originalIds = WorkshopModels.all.map((model) => model.id).toSet();
    final guides = WorkshopCatalog.guides.where((guide) =>
        guide.model != null && originalIds.contains(guide.model!.id));
    expect(guides.length, 9);
    expect(guides.map((guide) => guide.model!.id).toSet(),
        WorkshopModels.all.map((model) => model.id).toSet());
    expect(
        WorkshopModels.all.map((model) => model.runtimeType).toSet().length, 7);
    expect(WorkshopModels.all.every((model) => model.isValid), isTrue);
    expect(WorkshopModels.all.map((model) => model.id).toSet().length, 9);
    expect(WorkshopCatalog.guides.where((guide) => guide.model != null).length,
        21);
    expect(WorkshopCatalog.guides.length, 238);
    expect(WorkshopModels.fraction.hasSameShare(6, 8), isTrue);
    expect(WorkshopModels.fraction.hasSameShare(3, 8), isFalse);
    expect(WorkshopModels.fraction.hasSameShare(0, 0), isFalse);
  });

  test('clock keeps moving hands while the digital day wraps at 24 hours', () {
    final halfPastThree = WorkshopClockTime.fromMinutes(210);
    expect(halfPastThree.digital, '03:30');
    expect(halfPastThree.minuteTurns, .5);
    expect(halfPastThree.hourTurns, closeTo(3.5 / 12, .00001));
    expect(halfPastThree.hourTurns, isNot(3 / 12));
    expect(WorkshopClockTime.fromMinutes(765 + 15).digital, '13:00');
    expect(WorkshopClockTime.fromMinutes(60 - 15).digital, '00:45');
    expect(WorkshopClockTime.fromMinutes(-15).digital, '23:45');
    final afterNoon = WorkshopClockTime.fromMinutes(15 * 60 + 20);
    expect(afterNoon.digital, '15:20');
    expect(afterNoon.hour, 3);
    expect(afterNoon.hourTurns, closeTo(200 / 720, .00001));
  });

  test(
      'invalid token orders and out-of-range clock times fail metadata validation',
      () {
    const tokens = WorkshopTokensModel(
      id: 'invalid-word',
      title: 'Wort',
      instruction: 'Lege ein Wort.',
      target: 'Banane',
      tokens: ['Ba', 'na', 'ne'],
      targetOrder: [0, 0, 2],
    );
    const clock = WorkshopClockModel(
      id: 'unreachable-clock',
      title: 'Uhr',
      instruction: 'Stelle die Uhr.',
      startHour: 3,
      startMinute: 0,
      targetHour: 3,
      targetMinute: 60,
      targetExplanation: 'Die Minute liegt außerhalb der Uhr.',
    );
    expect(tokens.isValid, isFalse);
    expect(clock.isValid, isFalse);
  });

  testWidgets('bridge moves five real stones, preserves the total and resets',
      (tester) async {
    await mountWorkshopModel(tester, WorkshopModels.bridge);
    for (var i = 0; i < 2; i++) {
      await workshopTap(tester, 'quantity-add');
    }
    expect(
        tester
            .widget<QuantityBridgeBoard>(find.byType(QuantityBridgeBoard))
            .moved,
        2);
    expect(
        find.text('Zehnerfeld: 10 · daneben: 0 · Vorrat: 3'), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await workshopTap(tester, 'quantity-add');
    }
    expect(
        find.text('Zehnerfeld: 10 · daneben: 3 · Vorrat: 0'), findsOneWidget);
    expect(
        modelText(tester, 'workshop-bridge-equation'), '8 + 5 = 10 + 3 = 13');
    expect(find.byKey(const ValueKey('quantity-bank-4')), findsNothing);
    await workshopTap(tester, 'quantity-remove');
    expect(
        find.text('Zehnerfeld: 10 · daneben: 2 · Vorrat: 1'), findsOneWidget);
    await workshopTap(tester, 'workshop-model-reset');
    expect(
        tester
            .widget<QuantityBridgeBoard>(find.byType(QuantityBridgeBoard))
            .moved,
        0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('multiplication gives every plate equal real counters',
      (tester) async {
    await mountWorkshopModel(tester, WorkshopModels.times);
    for (var i = 0; i < 4; i++) {
      await workshopTap(tester, 'workshop-groups-add');
    }
    expect(modelText(tester, 'workshop-groups-equation'),
        '4 + 4 + 4 = 12\n3 × 4 = 12');
    for (var plate = 0; plate < 3; plate++) {
      expect(find.byKey(ValueKey('workshop-group-$plate-counter-3')),
          findsOneWidget);
      expect(find.byKey(ValueKey('workshop-group-$plate-counter-4')),
          findsNothing);
    }
    await workshopTap(tester, 'workshop-groups-remove');
    expect(modelText(tester, 'workshop-groups-equation'),
        '3 + 3 + 3 = 9\n3 × 3 = 9');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'division rejects neither experimenting nor conservation of twelve',
      (tester) async {
    await mountWorkshopModel(tester, WorkshopModels.division);
    for (var plate = 0; plate < 3; plate++) {
      for (var i = 0; i < [5, 4, 3][plate]; i++) {
        await workshopTap(tester, 'workshop-group-add-$plate');
      }
    }
    expect(find.text('Vorrat: 0 Steine'), findsOneWidget);
    expect(modelText(tester, 'workshop-groups-equation'),
        contains('verschiedene Mengen'));
    expect(
        tester
            .widget<FilledButton>(
                find.byKey(const ValueKey('workshop-group-add-0')))
            .onPressed,
        isNull);
    await workshopTap(tester, 'workshop-group-remove-0');
    expect(find.text('Vorrat: 1 Stein'), findsOneWidget);
    await workshopTap(tester, 'workshop-group-add-2');
    expect(modelText(tester, 'workshop-groups-equation'),
        startsWith('12 : 3 = 4.'));
    for (var plate = 0; plate < 3; plate++) {
      expect(find.byKey(ValueKey('workshop-group-$plate-counter-3')),
          findsOneWidget);
      expect(find.byKey(ValueKey('workshop-group-$plate-counter-4')),
          findsNothing);
    }
    await workshopTap(tester, 'workshop-model-reset');
    expect(find.text('Vorrat: 12 Steine'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'fraction changes equal partitions of the same whole and shows equivalence',
      (tester) async {
    await mountWorkshopModel(tester, WorkshopModels.fraction);
    final originalWhole =
        tester.getSize(find.byKey(const ValueKey('fraction-disc')));
    for (var i = 0; i < 3; i++) {
      await workshopTap(tester, 'fraction-piece-$i');
    }
    expect(
        tester
            .widget<FractionBuildBoard>(find.byType(FractionBuildBoard))
            .selected,
        {0, 1, 2});
    await workshopTap(tester, 'workshop-fraction-divide-4');
    expect(
        tester
            .widget<FractionBuildBoard>(find.byType(FractionBuildBoard))
            .selected
            .length,
        3);
    await workshopTap(tester, 'workshop-fraction-divide-8');
    final board =
        tester.widget<FractionBuildBoard>(find.byType(FractionBuildBoard));
    expect(board.denominator, 8);
    expect(board.selected, isEmpty);
    expect(tester.getSize(find.byKey(const ValueKey('fraction-disc'))),
        originalWhole);
    for (var i = 0; i < 6; i++) {
      await workshopTap(tester, 'fraction-piece-$i');
    }
    expect(find.text('Gleicher Anteil am selben Ganzen: 6/8 = 3/4.'),
        findsOneWidget);
    await workshopTap(tester, 'fraction-piece-5');
    expect(find.byKey(const ValueKey('workshop-fraction-equivalent')),
        findsNothing);
    expect(modelText(tester, 'workshop-fraction-value'), endsWith('5/8'));
    await workshopTap(tester, 'workshop-model-reset');
    expect(
        tester
            .widget<FractionBuildBoard>(find.byType(FractionBuildBoard))
            .denominator,
        4);
    expect(
        tester
            .widget<FractionBuildBoard>(find.byType(FractionBuildBoard))
            .selected,
        isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'syllables can be placed incorrectly, undone and rebuilt into Banane',
      (tester) async {
    await mountWorkshopModel(tester, WorkshopModels.syllables);
    for (final index in [0, 1, 2]) {
      await workshopTap(tester, 'token-bank-$index');
    }
    expect(
        modelText(tester, 'workshop-token-arrangement'), 'Dein Wort: neBana');
    expect(
        find.textContaining('Lies deine Reihe und vergleiche'), findsOneWidget);
    await workshopTap(tester, 'token-work-0');
    await workshopTap(tester, 'token-bank-0');
    expect(
        tester
            .widget<LearningTokenWorkbench>(find.byType(LearningTokenWorkbench))
            .selected,
        [1, 2, 0]);
    expect(
        modelText(tester, 'workshop-token-arrangement'), 'Dein Wort: Banane');
    expect(find.text('Ba – na – ne: 3 Silben bilden Banane.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sentence keeps words and spaces separate', (tester) async {
    await mountWorkshopModel(tester, WorkshopModels.sentence);
    for (final index in [1, 2, 0]) {
      await workshopTap(tester, 'token-bank-$index');
    }
    expect(modelText(tester, 'workshop-token-arrangement'),
        'Dein Satz: Der Hund bellt.');
    expect(find.textContaining('sichtbare Abstände'), findsOneWidget);
    await workshopTap(tester, 'workshop-model-reset');
    expect(
        tester
            .widget<LearningTokenWorkbench>(find.byType(LearningTokenWorkbench))
            .selected,
        isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('water follows real phase order and closes its local cycle',
      (tester) async {
    await mountWorkshopModel(tester, WorkshopModels.water);
    await workshopTap(tester, 'workshop-water-cloud');
    expect(
        tester
            .widget<WorkshopWaterScene>(find.byType(WorkshopWaterScene))
            .stage,
        WorkshopWaterStage.water);
    // Wrong step: the state is explained as a question, the expected step
    // is not given away.
    expect(find.textContaining('„Kondensieren“ passt hier noch nicht.'),
        findsOneWidget);
    expect(find.textContaining('Verdunsten'), findsWidgets);
    expect(find.textContaining('folgt jetzt'), findsNothing);
    for (final stage in [
      WorkshopWaterStage.vapour,
      WorkshopWaterStage.cloud,
      WorkshopWaterStage.rain,
      WorkshopWaterStage.water
    ]) {
      await workshopTap(tester, 'workshop-water-${stage.name}');
      expect(
          tester
              .widget<WorkshopWaterScene>(find.byType(WorkshopWaterScene))
              .stage,
          stage);
      expect(modelText(tester, 'workshop-water-stage'), stage.title);
    }
    expect(find.textContaining('keinen festen Anfang'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('original half past three exercise remains playable', (tester) async {
    await mountWorkshopModel(tester, WorkshopModels.clock);
    expect(modelText(tester, 'workshop-clock-digital'), '03:00');
    await workshopTap(tester, 'workshop-clock-plus-quarter');
    await workshopTap(tester, 'workshop-clock-plus-quarter');
    expect(modelText(tester, 'workshop-clock-digital'), '03:30');
    expect(find.byKey(const ValueKey('workshop-clock-target')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'clock face sets exact minutes and existing minute/hour controls still work',
      (tester) async {
    await mountWorkshopModel(tester, WorkshopModels.clockPrecision);
    expect(modelText(tester, 'workshop-clock-digital'), '15:00');
    await workshopTap(tester, 'workshop-clock-plus-minute');
    expect(modelText(tester, 'workshop-clock-digital'), '15:01');
    await workshopTap(tester, 'workshop-clock-minus-minute');
    expect(modelText(tester, 'workshop-clock-digital'), '15:00');
    await workshopTap(tester, 'workshop-clock-plus-quarter');
    expect(modelText(tester, 'workshop-clock-digital'), '15:15');
    await workshopTap(tester, 'workshop-clock-minus-quarter');
    expect(modelText(tester, 'workshop-clock-digital'), '15:00');
    final dial = tester
        .getRect(find.byKey(const ValueKey('workshop-clock-face-interactive')));
    await tester
        .tapAt(dial.center + Offset(dial.width * .31, dial.height * .18));
    await tester.pumpAndSettle();
    final face =
        tester.widget<WorkshopClockFace>(find.byType(WorkshopClockFace));
    expect(face.time.digital, '15:20');
    expect(face.time.minuteTurns, closeTo(20 / 60, .00001));
    expect(face.time.hourTurns, closeTo(200 / 720, .00001));
    expect(modelText(tester, 'workshop-clock-digital'), '15:20');
    expect(find.textContaining('zwischen 3 und 4'), findsOneWidget);
    expect(find.byKey(const ValueKey('workshop-clock-target')), findsOneWidget);
    await workshopTap(tester, 'workshop-clock-minus-hour');
    expect(modelText(tester, 'workshop-clock-digital'), '14:20');
    await workshopTap(tester, 'workshop-model-reset');
    expect(modelText(tester, 'workshop-clock-digital'), '15:00');
    expect(tester.takeException(), isNull);
  });

  for (final config in <(WorkshopModelDefinition, String)>[
    (WorkshopModels.bridge, 'quantity-add'),
    (WorkshopModels.division, 'workshop-group-add-0'),
    (WorkshopModels.fraction, 'fraction-piece-0'),
    (WorkshopModels.syllables, 'token-bank-1'),
    (WorkshopModels.water, 'workshop-water-vapour'),
    (WorkshopModels.clock, 'workshop-clock-plus-quarter'),
  ]) {
    testWidgets('${config.$1.id} is usable at 320 dp and text scale 2',
        (tester) async {
      await mountWorkshopModel(tester, config.$1,
          size: const Size(320, 740), scale: 2);
      expect(tester.takeException(), isNull);
      await workshopTap(tester, config.$2);
      await workshopTap(tester, 'workshop-model-reset');
      expect(tester.takeException(), isNull);
    });
  }

  for (final config in <(WorkshopModelDefinition, String)>[
    (WorkshopModels.division, 'workshop-group-add-2'),
    (WorkshopModels.clock, 'workshop-clock-plus-quarter'),
  ]) {
    testWidgets('${config.$1.id} uses the wide surface without clipping',
        (tester) async {
      await mountWorkshopModel(tester, config.$1, size: const Size(840, 900));
      await workshopTap(tester, config.$2);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
      'real guide keeps model state when scrolling and writes no mastery',
      (tester) async {
    final app = await mountWorkshopGuide(tester, 'guide-g1-ten');
    final owner = await tester.runAsync(() => app.captureLearningProfile());
    final done = owner!.profile.dailyDone();
    final records = owner.profile.journey.records.length;
    final stars = app.state.stars;
    final xp = app.state.xp;
    await workshopTap(tester, 'quantity-add');
    await workshopTap(tester, 'quantity-add');
    await workshopTap(tester, 'workshop-solution');
    await workshopShow(tester, 'quantity-add');
    expect(
        tester
            .widget<QuantityBridgeBoard>(find.byType(QuantityBridgeBoard))
            .moved,
        2);
    expect(owner.profile.dailyDone(), done);
    expect(owner.profile.journey.records.length, records);
    expect(app.state.stars, stars);
    expect(app.state.xp, xp);
    await workshopTap(tester, 'workshop-open-practice');
    final route = tester.widget<CrossGradePracticeScreen>(
        find.byType(CrossGradePracticeScreen));
    expect(route.subject, 'Mathematik');
    expect(route.unit, 'Plus bis 20');
    expect(route.lessonGrade, 1);
    expect(app.state.grade, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile switch removes the active ungraded model',
      (tester) async {
    final app =
        await mountWorkshopGuide(tester, 'guide-g2-clock', profileGrade: 1);
    await workshopTap(tester, 'workshop-clock-plus-quarter');
    expect(app.state.grade, 1);
    await tester
        .runAsync(() => app.school.setActiveStudent('workshop-model-child-b'));
    await workshopFrames(tester);
    expect(
        find.textContaining('Kinderprofil wurde gewechselt'), findsOneWidget);
    expect(find.byType(WorkshopVisualModel), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
