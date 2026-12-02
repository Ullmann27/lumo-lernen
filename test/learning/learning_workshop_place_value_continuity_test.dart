import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_catalog.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_model_definitions.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_visuals.dart';
import 'package:lumo_lernen/features/learning/scenes/learning_scene_contract.dart';
import 'package:lumo_lernen/features/learning/scenes/place_value/zehner_werkstatt_view.dart';
import 'package:lumo_lernen/features/learning/widgets/lumo_place_value_workshop.dart';

import '../helpers/learning_workshop_model_harness.dart';

WorkshopGuide get placeGuide =>
    WorkshopCatalog.guides.singleWhere((guide) => guide.id == 'guide-g2-place');

LearningSceneRequest scene(WidgetTester tester) => tester
    .widget<ZehnerWerkstattView>(find.byType(ZehnerWerkstattView))
    .director
    .request;

int representedValue(LearningSceneRequest request) => request.objects.fold<int>(
  0,
  (total, object) =>
      total +
      (object.type == 'ten_rod'
          ? 10
          : object.type == 'unit_cube'
          ? 1
          : 0),
);

String sharedLearningSnapshot(LumoAppState app, LearningProfileLease owner) =>
    jsonEncode({
      'grade': app.state.grade,
      'stars': app.state.stars,
      'xp': app.state.xp,
      'daily': owner.profile.daily,
      'lastTopics': owner.profile.lastTopics,
      'skills': owner.profile.skills.map(
        (key, value) => MapEntry(key, value.toJson()),
      ),
      'journey': owner.profile.journey.toJson(),
      'sceneMemory': owner.profile.sceneMemory.toJson(),
    });

String preferencesSnapshot(SharedPreferences preferences) {
  final keys = preferences.getKeys().toList()..sort();
  return jsonEncode({for (final key in keys) key: preferences.get(key)});
}

Future<void> enterAndCheck(WidgetTester tester, String answer) async {
  await workshopShow(tester, 'workshop-check-answer');
  await tester.enterText(
    find.byKey(const ValueKey('workshop-check-answer')),
    answer,
  );
  await workshopTap(tester, 'workshop-check');
}

void main() {
  test('the original place-value model is explicitly bound and bounded', () {
    expect(placeGuide.model, same(WorkshopModels.placeValue));
    expect(WorkshopModels.placeValue.number, 34);
    expect(WorkshopModels.placeValue.isValid, isTrue);
    for (final number in [9, 100]) {
      expect(
        WorkshopPlaceValueModel(
          id: 'invalid-place-$number',
          title: 'Ungültiger Bereich',
          instruction: 'Diese Metadaten dürfen keine Werkstatt öffnen.',
          number: number,
        ).isValid,
        isFalse,
      );
    }
    expect(placeGuide.accepts('52'), isTrue);
    expect(placeGuide.accepts('25'), isFalse);
    expect(placeGuide.accepts('7'), isFalse);
  });

  test(
    'specific hints retain the original answer and honest unknown fallback',
    () {
      expect(placeGuide.explanationForError(' 52. '), isNull);
      expect(placeGuide.explanationForError(' ZWEIUNDFÜNFZIG! '), isNull);
      expect(
        placeGuide.explanationForError(' 25! '),
        startsWith('25 hat zwei Zehner und fünf Einer.'),
      );
      expect(
        placeGuide.explanationForError(' SIEBEN. '),
        contains('fünf Zehner haben zusammen den Wert 50'),
      );
      expect(placeGuide.explanationForError('999'), placeGuide.mistake);
      expect(
        placeGuide.explanationForError('   '),
        startsWith('Schreibe zuerst deine Antwort.'),
      );
    },
  );

  for (final config in [
    (const Size(320, 740), 2.0),
    (const Size(840, 900), 1.0),
  ]) {
    testWidgets(
      'place-value model fits unbounded vertical content at ${config.$1} scale ${config.$2}',
      (tester) async {
        await mountWorkshopModel(
          tester,
          WorkshopModels.placeValue,
          size: config.$1,
          scale: config.$2,
        );
        final workshop = tester.widget<LumoPlaceValueWorkshop>(
          find.byType(LumoPlaceValueWorkshop),
        );
        expect(workshop.number, 34);
        expect(workshop.reduceMotion, isTrue);
        expect(workshop.sounds, isFalse);
        expect(workshop.lesson, isNull);
        expect(workshop.onTransferChecked, isNull);
        expect(scene(tester).fact('counted'), 0);
        expect(representedValue(scene(tester)), 34);

        await workshopTap(tester, 'lumo-tens-block-0');
        expect(scene(tester).fact('counted'), 1);
        expect(find.textContaining('Du hast 1 vollen Zehner gezählt.'), findsOneWidget);
        await workshopTap(tester, 'workshop-model-reset');
        expect(scene(tester).fact('counted'), 0);
        expect(representedValue(scene(tester)), 34);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await workshopFrames(tester);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'actual guide preserves the model and its completed transfer stays local',
    (tester) async {
      final app = await mountWorkshopGuide(tester, 'guide-g2-place');
      final owner = await tester.runAsync(() => app.captureLearningProfile());
      expect(owner, isNotNull);
      final lease = owner!;
      await tester.runAsync(() async {
        await lease.profile.loadJourney();
        await lease.profile.loadSceneMemory();
      });
      await workshopFrames(tester);
      final preferences = await tester.runAsync(
        () => SharedPreferences.getInstance(),
      );
      expect(preferences, isNotNull);
      final localPreferences = preferences!;
      final learningBefore = sharedLearningSnapshot(app, lease);
      final preferencesBefore = preferencesSnapshot(localPreferences);

      final originalState = tester.state(find.byType(LumoPlaceValueWorkshop));
      await workshopTap(tester, 'lumo-tens-block-0');
      await workshopTap(tester, 'workshop-solution');
      await workshopShow(tester, 'lumo-tens-block-0');
      expect(
        tester.state(find.byType(LumoPlaceValueWorkshop)),
        same(originalState),
      );
      expect(scene(tester).fact('counted'), 1);

      await workshopTap(tester, 'lumo-place-value-bundle-mode');
      expect(
        scene(tester).objects.where((object) => object.type == 'ten_rod'),
        hasLength(2),
      );
      expect(
        scene(tester).objects.where((object) => object.type == 'unit_cube'),
        hasLength(14),
      );
      expect(representedValue(scene(tester)), 34);
      for (var index = 0; index < 10; index++) {
        await workshopTap(tester, 'lumo-loose-cube-$index');
      }
      await workshopTap(tester, 'lumo-bundle-ten');
      expect(scene(tester).fact('bundled'), 1);
      expect(representedValue(scene(tester)), 34);

      await workshopTap(tester, 'lumo-place-value-build-next');
      expect(scene(tester).fact('target'), 61);
      for (var index = 0; index < 6; index++) {
        await workshopTap(tester, 'lumo-build-add-ten');
      }
      await workshopTap(tester, 'lumo-build-add-one');
      await workshopTap(tester, 'lumo-build-check');
      expect(scene(tester).stage, LearningSceneStage.explain);
      await workshopTap(tester, 'lumo-comprehension-3');
      expect(scene(tester).stage, LearningSceneStage.explain);
      await workshopTap(tester, 'lumo-comprehension-1');
      expect(scene(tester).stage, LearningSceneStage.done);
      expect(
        scene(tester).fact('independent'),
        0,
        reason: 'A wrong explanation must not become an independent transfer.',
      );

      await enterAndCheck(tester, '52');
      expect(find.text('Das passt für dieses Beispiel.'), findsOneWidget);
      await workshopFrames(tester);
      expect(sharedLearningSnapshot(app, lease), learningBefore);
      expect(preferencesSnapshot(localPreferences), preferencesBefore);

      await workshopTap(tester, 'workshop-model-reset');
      expect(
        tester.state(find.byType(LumoPlaceValueWorkshop)),
        isNot(same(originalState)),
      );
      expect(scene(tester).fact('counted'), 0);
      expect(scene(tester).stage, LearningSceneStage.explore);
      expect(sharedLearningSnapshot(app, lease), learningBefore);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'profile retirement removes the interactive workshop and callbacks',
    (tester) async {
      final app = await mountWorkshopGuide(
        tester,
        'guide-g2-place',
        profileGrade: 1,
      );
      await workshopTap(tester, 'lumo-tens-block-0');
      expect(app.state.grade, 1);
      await tester.runAsync(
        () => app.school.setActiveStudent('workshop-place-child-b'),
      );
      await workshopFrames(tester);
      expect(
        find.textContaining('Kinderprofil wurde gewechselt'),
        findsOneWidget,
      );
      expect(find.byType(WorkshopVisualModel), findsNothing);
      expect(find.byType(LumoPlaceValueWorkshop), findsNothing);
      expect(find.byKey(const ValueKey('workshop-check')), findsNothing);
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'alternative explanation and error feedback stay separate from grading',
    (tester) async {
      await mountWorkshopGuide(
        tester,
        'guide-g2-place',
        size: const Size(320, 740),
        scale: 2,
      );
      await workshopTap(tester, 'workshop-alternative-path');
      final alternative = find.text('Dasselbe mit losen Einern');
      expect(alternative, findsOneWidget);
      await tester.ensureVisible(alternative);
      await workshopFrames(tester);
      expect(tester.getSize(alternative).height, greaterThan(0));
      expect(tester.takeException(), isNull);

      await enterAndCheck(tester, '25');
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('workshop-error-explanation')),
            )
            .data,
        startsWith('25 hat zwei Zehner und fünf Einer.'),
      );
      expect(
        find.byKey(const ValueKey('workshop-answer-explanation')),
        findsNothing,
      );
      await workshopShow(tester, 'workshop-check-answer');
      await tester.enterText(
        find.byKey(const ValueKey('workshop-check-answer')),
        '52',
      );
      await workshopFrames(tester);
      expect(
        find.byKey(const ValueKey('workshop-error-explanation')),
        findsNothing,
        reason: 'Editing must clear the previous answer-specific feedback.',
      );
      await workshopTap(tester, 'workshop-check');
      expect(find.text('Das passt für dieses Beispiel.'), findsOneWidget);
      await enterAndCheck(tester, ' ');
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('workshop-error-explanation')),
            )
            .data,
        startsWith('Schreibe zuerst deine Antwort.'),
      );
      expect(
        find.byKey(const ValueKey('workshop-answer-explanation')),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
