import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/learning/lab/learning_manipulatives.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_catalog.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_model_definitions.dart';

import '../helpers/learning_workshop_model_harness.dart';

void main() {
  final models = WorkshopCatalog.guides
      .where((guide) => guide.id.contains('-language-') && guide.model != null)
      .map((guide) => guide.model! as WorkshopTokensModel);
  for (final model in models) {
    testWidgets('${model.id}: real tokens work at 320 dp and text scale 2',
        (tester) async {
      await mountWorkshopModel(tester, model,
          size: const Size(320, 740), scale: 2);
      expect(tester.takeException(), isNull);
      for (final index in model.targetOrder.reversed) {
        await workshopTap(tester, 'token-bank-$index');
      }
      expect(find.textContaining('Lies deine Reihe und vergleiche'),
          findsOneWidget);
      await workshopTap(tester, 'workshop-model-reset');
      for (final index in model.targetOrder) {
        await workshopTap(tester, 'token-bank-$index');
      }
      final text = tester
          .widget<Text>(find.descendant(
            of: find.byKey(const ValueKey('workshop-token-arrangement')),
            matching: find.byType(Text),
          ))
          .data;
      expect(text,
          '${model.syllables ? 'Dein Wort' : 'Dein Satz'}: ${model.target}');
      expect(
          tester
              .widget<LearningTokenWorkbench>(
                  find.byType(LearningTokenWorkbench))
              .selected,
          model.targetOrder);
      await workshopTap(tester, 'workshop-model-reset');
      expect(
          tester
              .widget<LearningTokenWorkbench>(
                  find.byType(LearningTokenWorkbench))
              .selected,
          isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
}
