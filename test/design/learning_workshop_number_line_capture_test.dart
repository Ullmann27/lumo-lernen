import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/tutoring/guided_number_line.dart';

import '../helpers/learning_workshop_model_harness.dart';
import '../helpers/lumo_capture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadLumoCaptureFonts);

  testWidgets('four single jumps count moves rather than the start',
      (tester) async {
    await mountWorkshopGuide(tester, 'guide-g1-continuity-zahlenstrahl',
        size: const Size(390, 844));
    await workshopShow(tester, 'number-line-marker');
    expect(find.text('Einer-Sprünge: 0 von 4'), findsOneWidget);
    expect(
        tester
            .widget<GuidedNumberLine>(find.byType(GuidedNumberLine))
            .reduceMotion,
        isTrue);
    for (var n = 3; n <= 6; n++) {
      await tester.tap(find.byTooltip('Einen Schritt vor'));
      await tester.pump();
      await tester.tap(find.text('$n prüfen'));
      await tester.pump();
      expect(find.text('Einer-Sprünge: ${n - 2} von 4'), findsOneWidget);
    }
    expect(find.text('2 + 4 = 6'), findsWidgets);
    expect(find.text('Probe: 6 − 4 = 2'), findsOneWidget);
    final dir = Platform.environment['LUMO_WORKSHOP_MODEL_CAPTURES'];
    if (dir != null) {
      await workshopShow(tester, 'workshop-model-vier-einerspruenge');
      await captureLumoBoundary(
          tester, workshopModelCaptureKey, '$dir/einerspruenge.png');
    }
    await tester.tap(find.text('Noch einmal springen'));
    await tester.pump();
    expect(find.text('Einer-Sprünge: 0 von 4'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('subtracting eight jumps back to ten and then to seven',
      (tester) async {
    await mountWorkshopGuide(tester, 'guide-g2-continuity-minus20',
        size: const Size(390, 844));
    await workshopShow(tester, 'number-line-marker');
    await tester.tap(find.text('15 prüfen'));
    await tester.pump();
    expect(find.text('Suche zuerst die 10.'), findsOneWidget);
    for (final target in [(5, 10), (3, 7)]) {
      for (var n = 0; n < target.$1; n++) {
        await tester.tap(find.byTooltip('Einen Schritt zurück'));
        await tester.pump();
      }
      await tester.tap(find.text('${target.$2} prüfen'));
      await tester.pump();
    }
    expect(find.text('Probe: 7 + 8 = 15'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
