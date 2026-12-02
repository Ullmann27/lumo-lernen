import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_catalog.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_guide_screen.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_model_definitions.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_visuals.dart';

const workshopModelCaptureKey = ValueKey('workshop-model-capture');

Future<void> workshopFrames(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 30));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
}

Future<void> workshopShow(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  // Text input schedules its own caret scroll after the current frame.
  // Let that finish before positioning another control for a real tap.
  await workshopFrames(tester);
  if (finder.evaluate().isEmpty) {
    final scrollable = find.byType(Scrollable).first;
    final position = tester.state<ScrollableState>(scrollable).position;
    // A lazy ListView does not expose an offscreen kept-alive child to the
    // default finder. Returning to a previous model requires scrolling up.
    if (position.pixels > position.minScrollExtent) {
      position.jumpTo(position.minScrollExtent);
      await workshopFrames(tester);
    }
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(finder, 320,
          maxScrolls: 80, scrollable: scrollable);
    }
  }
  await tester.ensureVisible(finder);
  await workshopFrames(tester);
}

Future<void> workshopTap(WidgetTester tester, String key) async {
  await workshopShow(tester, key);
  final finder = find.byKey(ValueKey(key));
  final size = tester.getSize(finder);
  expect(size.width, greaterThanOrEqualTo(48), reason: '$key touch width');
  expect(size.height, greaterThanOrEqualTo(48), reason: '$key touch height');
  expect(finder.hitTestable(), findsOneWidget,
      reason: '$key must receive the intended real pointer event');
  await tester.tap(finder);
  await workshopFrames(tester);
}

Future<void> mountWorkshopModel(
    WidgetTester tester, WorkshopModelDefinition definition,
    {Size size = const Size(600, 1000), double scale = 1}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(
    theme: LumoAppTheme.light(),
    home: MediaQuery(
      data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(scale),
          disableAnimations: true),
      child: Scaffold(
        backgroundColor: const Color(0xFF061C3D),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: WorkshopVisualModel(definition: definition),
          ),
        ),
      ),
    ),
  ));
  await workshopFrames(tester);
}

Future<LumoAppState> mountWorkshopGuide(WidgetTester tester, String guideId,
    {Size size = const Size(600, 1000),
    double scale = 1,
    int? profileGrade}) async {
  final guide =
      WorkshopCatalog.guides.singleWhere((item) => item.id == guideId);
  SharedPreferences.setMockInitialValues({});
  final voiceEnabled = LumoVoice.instance.isEnabled;
  LumoVoice.instance.isEnabled = false;
  addTearDown(() => LumoVoice.instance.isEnabled = voiceEnabled);
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  late LumoAppState app;
  await tester.runAsync(() async {
    app = LumoAppState();
    await app.school.setActiveStudent('workshop-model-child-a');
    await app.hydrateFromWallet();
    await app.loadLearningProfile();
    app.update(app.state.copyWith(grade: profileGrade ?? guide.grade));
    app.updateSettings(const AppSettings(
      voiceEnabled: false,
      autoReadEnabled: false,
      soundEnabled: false,
      reduceAnimations: true,
      calmMode: true,
    ));
  });
  await tester.pumpWidget(MaterialApp(
    theme: LumoAppTheme.light(),
    builder: (context, child) => RepaintBoundary(
      key: workshopModelCaptureKey,
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale), disableAnimations: true),
        child: child!,
      ),
    ),
    home: LearningWorkshopGuideScreen(appState: app, guide: guide),
  ));
  await workshopFrames(tester);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    app.dispose();
  });
  return app;
}
