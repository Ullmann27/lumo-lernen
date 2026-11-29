import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/features/learning/cross_grade_practice_screen.dart';
import 'package:lumo_lernen/features/learning/curriculum_activities_screen.dart';
import 'package:lumo_lernen/features/learning/lab/learning_lab_hub.dart';
import 'package:lumo_lernen/features/learning/lab/learning_lab_screen.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_guide_screen.dart';

Future<void> frames(WidgetTester tester) async {
  for (var i = 0; i < 16; i++) {
    await tester.pump(const Duration(milliseconds: 25));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(finder, 300,
        scrollable: find.byType(Scrollable).first);
  }
  await tester.ensureVisible(finder);
  await tester.pump();
  expect(tester.getSize(finder).height, greaterThanOrEqualTo(48));
  await tester.tap(finder);
  await frames(tester);
}

Future<LumoAppState> mountHub(WidgetTester tester,
    {int grade = 1,
    Size size = const Size(600, 1100),
    double scale = 1}) async {
  SharedPreferences.setMockInitialValues({});
  LumoVoice.instance.isEnabled = false;
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  late LumoAppState app;
  await tester.runAsync(() async {
    app = LumoAppState();
    await app.school.setActiveStudent('workshop-navigation-child');
    await app.hydrateFromWallet();
    await app.loadLearningProfile();
    app.update(app.state.copyWith(grade: grade));
    app.updateSettings(const AppSettings(
        voiceEnabled: false, autoReadEnabled: false, reduceAnimations: true));
  });
  await tester.pumpWidget(MaterialApp(
    theme: LumoAppTheme.light(),
    builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale), disableAnimations: true),
        child: child!),
    home: LearningLabHub(appState: app),
  ));
  await frames(tester);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    app.dispose();
  });
  return app;
}

void main() {
  testWidgets('existing learning model remains reachable through the new hub',
      (tester) async {
    await mountHub(tester);
    await tester.enterText(
        find.byKey(const ValueKey('workshop-search')), 'Zehnerbrücke');
    await tester.pump();
    await tapKey(tester, 'lab-topic-bridge');
    expect(find.byType(LearningLabScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('lab-phase-example')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'guide self-check does not award mastery and leads to the exact real unit',
      (tester) async {
    final app = await mountHub(tester);
    final initialGrade = app.state.grade;
    final owner = await tester.runAsync(() => app.captureLearningProfile());
    final initialDone = owner!.profile.dailyDone();
    final initialRecords = owner.profile.journey.records.length;
    await tester.enterText(
        find.byKey(const ValueKey('workshop-search')), 'Plus heißt');
    await tester.pump();
    await tapKey(tester, 'workshop-entry-guide-g1-plus');
    expect(find.byType(LearningWorkshopGuideScreen), findsOneWidget);
    await tapKey(tester, 'workshop-step-next');
    expect(find.textContaining('Zusammenlegen'), findsOneWidget);
    await tapKey(tester, 'workshop-solution');
    await tester
        .ensureVisible(find.byKey(const ValueKey('workshop-check-answer')));
    await tester.enterText(
        find.byKey(const ValueKey('workshop-check-answer')), '6');
    await tapKey(tester, 'workshop-check');
    expect(find.text('Das passt für dieses Beispiel.'), findsOneWidget);
    expect(owner.profile.dailyDone(), initialDone);
    expect(owner.profile.journey.records.length, initialRecords);
    await tapKey(tester, 'workshop-open-practice');
    final screen = tester.widget<CrossGradePracticeScreen>(
        find.byType(CrossGradePracticeScreen));
    expect(screen.subject, 'Mathematik');
    expect(screen.unit, 'Plus bis 10');
    expect(screen.lessonGrade, 1);
    expect(app.state.grade, initialGrade);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'class four browsing opens voluntary extension without changing profile class',
      (tester) async {
    final app = await mountHub(tester);
    await tapKey(tester, 'workshop-grade');
    await tester.tap(find.text('4. Klasse').last);
    await frames(tester);
    expect(app.state.grade, 1);
    await tester.ensureVisible(find.byKey(const ValueKey('workshop-search')));
    await tester.enterText(
        find.byKey(const ValueKey('workshop-search')), 'Kommazahlen');
    await tester.pump();
    await tapKey(tester, 'workshop-entry-guide-g4-decimal');
    expect(
        find.byKey(const ValueKey('workshop-extension-label')), findsOneWidget);
    await tapKey(tester, 'workshop-open-practice');
    final screen = tester.widget<CrossGradePracticeScreen>(
        find.byType(CrossGradePracticeScreen));
    expect(screen.lessonGrade, 4);
    expect(screen.unit, 'Dezimalzahlen');
    expect(screen.enrolledGrade, 1);
    expect(app.state.grade, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'a project opens its selected existing activity and journal entrance',
      (tester) async {
    await mountHub(tester, grade: 2);
    await tester.enterText(
        find.byKey(const ValueKey('workshop-search')), 'Mini-Brücke');
    await tester.pump();
    await tapKey(tester, 'workshop-entry-activity-g2_tech_bridge');
    final activity = tester.widget<CurriculumActivitiesScreen>(
        find.byType(CurriculumActivitiesScreen));
    expect(activity.activityId, 'g2_tech_bridge');
    expect(activity.grade, 2);
    expect(activity.subject, 'Technik und Design');
    expect(find.byKey(const ValueKey('activity-g2_tech_bridge-journal')),
        findsOneWidget);
    expect(find.text('Werkzeug sicher nutzen'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty searches recover without changing the selected class',
      (tester) async {
    final app = await mountHub(tester, grade: 3);
    await tester.enterText(find.byKey(const ValueKey('workshop-search')),
        'keinpassendeslernthema');
    await tester.pump();
    expect(find.byKey(const ValueKey('workshop-no-results')), findsOneWidget);
    await tapKey(tester, 'workshop-reset-filters');
    expect(find.byKey(const ValueKey('workshop-no-results')), findsNothing);
    expect(app.state.grade, 3);
    expect(tester.takeException(), isNull);
  });

  for (final config in [
    (const Size(320, 740), 2.0),
    (const Size(840, 720), 1.0),
    (const Size(915, 412), 1.4),
  ]) {
    testWidgets('workshop layout at ${config.$1} with text scale ${config.$2}',
        (tester) async {
      await mountHub(tester, size: config.$1, scale: config.$2);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const ValueKey('workshop-search')));
      await tester.enterText(
          find.byKey(const ValueKey('workshop-search')), 'Plus heißt');
      await tester.pump();
      await tapKey(tester, 'workshop-entry-guide-g1-plus');
      await tapKey(tester, 'workshop-step-next');
      expect(tester.takeException(), isNull);
    });
  }
}
