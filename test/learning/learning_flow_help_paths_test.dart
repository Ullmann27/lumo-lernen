// Hilfe nach einem Fehler in drei regulären Lernabläufen: zeigen, wo es
// hakt, ohne die Lösung vorzusagen, und einen zweiten Weg anbieten.
// Widget-Ebene; kein Gerätenachweis.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_catalog.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_model_definitions.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_syllable_flow.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_visuals.dart';
import 'package:lumo_lernen/features/tutoring/guided_product_array.dart';
import 'package:lumo_lernen/widgets/design/lumo_motion.dart';

import '../helpers/learning_workshop_model_harness.dart';

List<SyllableTask> get _syllableTasks =>
    WorkshopSyllableTasks.forGuide(WorkshopCatalog.guides
        .singleWhere((guide) => guide.id == WorkshopSyllableTasks.guideId))!;

Widget _host(Widget child, {bool disableAnimations = true}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
            size: const Size(600, 1600), disableAnimations: disableAnimations),
        child: Scaffold(
          backgroundColor: const Color(0xFF061C3D),
          body: SingleChildScrollView(
            child: Padding(padding: const EdgeInsets.all(12), child: child),
          ),
        ),
      ),
    );

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pump();
  final size = tester.getSize(finder);
  expect(size.width, greaterThanOrEqualTo(48), reason: '$key width');
  expect(size.height, greaterThanOrEqualTo(48), reason: '$key height');
  await tester.tap(finder);
  await tester.pump();
}

void main() {
  setUp(() => LumoMotion.appReduced = false);

  group('Mathe: Einmaleins-Rückmeldung', () {
    test('Einzahl und Mehrzahl stimmen', () {
      expect(GuidedProductArray.rowsText(1), '1 Reihe');
      expect(GuidedProductArray.rowsText(4), '4 Reihen');
      expect(GuidedProductArray.applesWith(1), '1 Apfel');
      expect(GuidedProductArray.applesWith(6), '6 Äpfeln');
      expect(GuidedProductArray.apples(1), '1 Apfel');
    });

    test('erklärt den Fehler, ohne das Ergebnis zu nennen', () {
      final plus = GuidedProductArray.explainMistake(4, 6, 10)!;
      expect(plus, contains('4 + 6 = 10'));
      final row = GuidedProductArray.explainMistake(4, 6, 30)!;
      expect(row, contains('Eine Reihe zu viel'));
      final column =
          GuidedProductArray.explainMistake(4, 6, 20, marked: false)!;
      expect(column, contains('In jeder Reihe fehlt ein Apfel'));
      expect(column, contains('Im Punktefeld'));
      expect(GuidedProductArray.explainMistake(4, 6, 23),
          'Ganz knapp! Zähle noch einmal in Schritten von 6.');
      for (final text in [plus, row, column]) {
        expect(text, isNot(contains('= 24')));
        expect(text, isNot(contains(' 24 ')));
      }
      expect(GuidedProductArray.explainMistake(4, 6, 24), isNull);
      expect(GuidedProductArray.explainMistake(4, 6, 99), isNull);
    });
  });

  group('Deutsch: Silben legen', () {
    testWidgets('zeigt die erste vertauschte Stelle und nur diese',
        (tester) async {
      await tester
          .pumpWidget(_host(WorkshopSyllableFlow(tasks: [_syllableTasks[2]])));
      await tester.pump();
      final state = tester
          .state<WorkshopSyllableFlowState>(find.byType(WorkshopSyllableFlow));
      final task = state.controller.task;
      expect(task.syllables, ['Ba', 'na', 'ne']);
      // Ba – ne – na: Anfang richtig, ab Stelle 2 vertauscht.
      state.controller.place(0);
      state.controller.place(2);
      state.controller.place(1);
      await tester.pump();
      expect(
          find.byKey(const ValueKey('syllable-first-wrong-1')), findsOneWidget);
      expect(
          find.byKey(const ValueKey('syllable-first-wrong-2')), findsNothing);
      expect(
          find.textContaining('An Stelle 2 ist es zum ersten Mal vertauscht'),
          findsOneWidget);
      expect(find.textContaining('Banane'), findsWidgets);
      // „ne“ zurücklegen: An Stelle 2 liegt jetzt „na“ (richtig), die alte
      // Markierung darf nicht stehen bleiben.
      state.controller.remove(2);
      await tester.pump();
      expect(state.controller.placed, [0, 1]);
      expect(find.byKey(const ValueKey('syllable-first-wrong-1')), findsNothing);
      state.controller.place(2);
      await tester.pump();
      expect(state.controller.solved, isTrue);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Mitklatschen als zweiter Weg deckt Stück für Stück auf',
        (tester) async {
      await tester
          .pumpWidget(_host(WorkshopSyllableFlow(tasks: [_syllableTasks[2]])));
      await tester.pump();
      final state = tester
          .state<WorkshopSyllableFlowState>(find.byType(WorkshopSyllableFlow));
      expect(find.byKey(const ValueKey('syllable-clap')), findsNothing,
          reason: 'zweiter Weg erst nach einem Fehler');
      state.controller.place(2);
      state.controller.place(1);
      state.controller.place(0);
      await tester.pump();
      await _tap(tester, 'syllable-clap');
      expect(find.byKey(const ValueKey('syllable-clap-panel')), findsOneWidget);
      expect(find.text('Ba'), findsWidgets);
      for (var i = 0; i < 3; i++) {
        await _tap(tester, 'syllable-clap-beat');
      }
      final beats = [
        for (var i = 0; i < 3; i++)
          find.descendant(
              of: find.byKey(ValueKey('syllable-clap-beat-$i')),
              matching: find.byType(Text))
      ];
      expect(beats.map((f) => tester.widget<Text>(f).data), ['Ba', 'na', 'ne']);
      expect(find.textContaining('3 Klatscher'), findsOneWidget);
      // Klatscher stehen als Takt nebeneinander, nicht als volle Zeilen.
      final rects = [
        for (var i = 0; i < 3; i++)
          tester.getRect(find.byKey(ValueKey('syllable-clap-beat-$i')))
      ];
      for (final rect in rects) {
        expect(rect.top, rects.first.top);
        expect(rect.width, lessThan(120));
        expect(rect.height, greaterThanOrEqualTo(48));
      }
      final clap = tester.widget<FilledButton>(
          find.byKey(const ValueKey('syllable-clap-beat')));
      expect(clap.onPressed, isNull);
      expect(tester.takeException(), isNull);
    });
  });

  group('Sachunterricht: Wasserkreislauf', () {
    Future<void> mountWater(WidgetTester tester,
        {required bool reduced}) async {
      await tester.pumpWidget(_host(
          WorkshopVisualModel(definition: WorkshopModels.water),
          disableAnimations: reduced));
      await tester.pump();
    }

    testWidgets('Vorgang ansehen spielt einen kurzen Film', (tester) async {
      await mountWater(tester, reduced: false);
      expect(find.byKey(const ValueKey('workshop-water-still')), findsNothing);
      await _tap(tester, 'workshop-water-play');
      final scene = find.byType(WorkshopWaterScene);
      expect(tester.widget<WorkshopWaterScene>(scene).progress, lessThan(.2));
      await tester.pump(const Duration(milliseconds: 800));
      final mid = tester.widget<WorkshopWaterScene>(scene).progress;
      expect(mid, greaterThan(.2));
      expect(mid, lessThan(1));
      await tester.pumpAndSettle();
      expect(tester.widget<WorkshopWaterScene>(scene).progress, 1);
    });

    testWidgets('reduzierte Bewegung zeigt ein Standbild', (tester) async {
      await mountWater(tester, reduced: true);
      expect(find.byKey(const ValueKey('workshop-water-play')), findsNothing);
      expect(
          find.byKey(const ValueKey('workshop-water-still')), findsOneWidget);
      expect(
          tester
              .widget<WorkshopWaterScene>(find.byType(WorkshopWaterScene))
              .progress,
          1);
    });

    testWidgets('falscher Schritt fragt nach dem Zustand, ganzer Kreis lobt',
        (tester) async {
      await mountWorkshopModel(tester, WorkshopModels.water);
      await workshopTap(tester, 'workshop-water-rain');
      expect(find.textContaining('„Als Regen fallen“ passt hier noch nicht.'),
          findsOneWidget);
      expect(find.textContaining('Was passiert, wenn die Sonne es erwärmt?'),
          findsOneWidget);
      expect(
          find.byKey(const ValueKey('workshop-water-success')), findsNothing);
      for (final stage in [
        WorkshopWaterStage.vapour,
        WorkshopWaterStage.cloud,
        WorkshopWaterStage.rain,
        WorkshopWaterStage.water,
      ]) {
        await workshopTap(tester, 'workshop-water-${stage.name}');
      }
      expect(
          find.byKey(const ValueKey('workshop-water-success')), findsOneWidget);
      expect(find.textContaining('passt hier noch nicht'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
