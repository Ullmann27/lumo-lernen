import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_catalog.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_model_definitions.dart';

import '../helpers/learning_workshop_model_harness.dart';
import '../helpers/lumo_capture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadLumoCaptureFonts);

  test(
      'eight authored decompositions match their target, including compensation',
      () {
    final models = WorkshopCatalog.guides
        .map((g) => g.model)
        .whereType<WorkshopStepSumModel>();
    expect(models.length, 8);
    for (final m in models) {
      expect(m.isValid, isTrue, reason: m.id);
      expect(m.moves.fold<int>(m.start, (v, delta) => v + delta),
          m.start + m.change);
    }
  });

  testWidgets('round, undo, and compensate on the real grade three route',
      (tester) async {
    await mountWorkshopGuide(tester, 'guide-g3-continuity-plus100',
        size: const Size(390, 844));
    await workshopTap(tester, 'step-sum-card-1');
    expect(find.textContaining('Starte mit der runden Nachbarzahl'),
        findsOneWidget);
    await workshopTap(tester, 'step-sum-card-0');
    expect(find.byKey(const ValueKey('sum-value-76')), findsOneWidget);
    await workshopTap(tester, 'step-sum-back');
    expect(find.byKey(const ValueKey('sum-value-46')), findsOneWidget);
    await workshopTap(tester, 'step-sum-card-0');
    await workshopTap(tester, 'step-sum-card-1');
    expect(find.text('Probe: 74 − 28 = 46'), findsOneWidget);
    await workshopShow(
        tester, 'workshop-model-rechenkarten-g3-continuity-plus100');
    final dir = Platform.environment['LUMO_WORKSHOP_MODEL_CAPTURES'];
    if (dir != null) {
      await captureLumoBoundary(
          tester, workshopModelCaptureKey, '$dir/rechenkarten.png');
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('thousands, hundreds, tens and ones subtract from 6004',
      (tester) async {
    await mountWorkshopGuide(tester, 'guide-g4-continuity-minus10000',
        size: const Size(320, 740), scale: 1.7);
    for (var i = 0; i < 4; i++) {
      await workshopTap(tester, 'step-sum-card-$i');
    }
    expect(find.text('Probe: 3218 + 2786 = 6004'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
