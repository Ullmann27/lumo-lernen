import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lumo_lernen/features/learning/lab/learning_manipulatives.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_visuals.dart';

import '../helpers/learning_workshop_model_harness.dart';
import '../helpers/lumo_capture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadLumoCaptureFonts);

  testWidgets('refining the marked thirds preserves the coloured area',
      (tester) async {
    await mountWorkshopGuide(tester, 'guide-g4-continuity-brueche-erweitern',
        size: const Size(412, 915));
    await workshopTap(tester, 'fraction-piece-0');
    await workshopTap(tester, 'fraction-piece-2');
    await workshopTap(tester, 'workshop-fraction-halve-pieces');
    final board =
        tester.widget<FractionBuildBoard>(find.byType(FractionBuildBoard));
    expect(board.denominator, 6);
    expect(board.selected, {0, 1, 4, 5});
    expect(find.text('Gleicher Anteil am selben Ganzen: 4/6 = 2/3.'),
        findsOneWidget);
    await workshopShow(tester, 'fraction-disc');
    expect(tester.takeException(), isNull);
    final directory = Platform.environment['LUMO_WORKSHOP_MODEL_CAPTURES'];
    if (directory != null) {
      await captureLumoBoundary(tester, workshopModelCaptureKey,
          '$directory/workshop-model-thirds-phone.png');
    }
    await workshopTap(tester, 'workshop-fraction-divide-3');
    expect(
        tester
            .widget<FractionBuildBoard>(find.byType(FractionBuildBoard))
            .selected,
        isEmpty);
  });

  testWidgets('real clock guide sets and explains 15:20 on a phone',
      (tester) async {
    await mountWorkshopGuide(tester, 'guide-g4-continuity-zeit-dauer',
        size: const Size(412, 915));
    await workshopShow(tester, 'workshop-model-clock-minute-1520');
    final dial = tester
        .getRect(find.byKey(const ValueKey('workshop-clock-face-interactive')));
    await tester
        .tapAt(dial.center + Offset(dial.width * .31, dial.height * .18));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<WorkshopClockFace>(find.byType(WorkshopClockFace))
            .time
            .digital,
        '15:20');
    expect(find.byKey(const ValueKey('workshop-clock-target')), findsOneWidget);
    expect(tester.takeException(), isNull);
    final directory = Platform.environment['LUMO_WORKSHOP_MODEL_CAPTURES'];
    if (directory != null) {
      await captureLumoBoundary(tester, workshopModelCaptureKey,
          '$directory/workshop-model-clock-1520-phone.png');
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('real guide division shows twelve shared by three on a fold',
      (tester) async {
    await mountWorkshopGuide(tester, 'guide-g3-division',
        size: const Size(840, 900));
    for (var group = 0; group < 3; group++) {
      for (var stone = 0; stone < 4; stone++) {
        await workshopTap(tester, 'workshop-group-add-$group');
      }
    }
    expect(find.text('Vorrat: 0 Steine'), findsOneWidget);
    expect(find.text('12 : 3 = 4. Auf jedem Teller liegen gleich viele.'),
        findsOneWidget);
    await workshopShow(tester, 'workshop-model-twelve-shared-by-three');
    expect(tester.takeException(), isNull);
    final directory = Platform.environment['LUMO_WORKSHOP_MODEL_CAPTURES'];
    if (directory != null) {
      await captureLumoBoundary(tester, workshopModelCaptureKey,
          '$directory/workshop-model-division-fold.png');
    }
    expect(tester.takeException(), isNull);
  });
}
