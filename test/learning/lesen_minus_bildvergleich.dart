import 'dart:io';

import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_mesh.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_motion.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';
import 'package:lumo_lernen/features/home/home_content.dart';
import 'package:lumo_lernen/features/learning/learning_content.dart';
import 'package:lumo_lernen/features/learning/renderers/adaptive_task_renderer.dart';
import 'package:lumo_lernen/features/reading/lumo_reading_buddy_screen.dart';
import 'package:lumo_lernen/widgets/fox/lumo_companion_requests.dart';

import '../helpers/lumo_capture.dart';

Future<void> _openMath(WidgetTester tester, Size size, int seed) async {
  SharedPreferences.setMockInitialValues({});
  LumoVoice.instance.isEnabled = false;
  final bus = LumoCompanionRequests.instance;
  bus.clearLearningScope();
  await tester.binding.setSurfaceSize(size);
  final app = LumoAppState();
  await app.school.setActiveStudent('stage-child');
  await app.loadLearningProfile();
  await app.ensureSettingsLoaded();
  app.updateSettings(AppSettings(
      voiceEnabled: false,
      autoReadEnabled: false,
      microphoneEnabled: false,
      reduceAnimations: true));
  app.update(app.state.copyWith(
      subject: 'Mathematik',
      unit: 'Minus bis 20',
      grade: 2,
      sessionKind: LumoSessionKind.quickPractice));
  await tester.pumpWidget(MaterialApp(
    theme: LumoAppTheme.light(),
    debugShowCheckedModeBanner: false,
    home: RepaintBoundary(
      key: const ValueKey('capture'),
      child: Scaffold(
        backgroundColor: const Color(0xFF071A3A),
        body: AnimatedBuilder(
          animation: app,
          builder: (_, __) => LearningContent(appState: app, taskSeed: seed),
        ),
      ),
    ),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 30));
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    app.dispose();
    bus.clearLearningScope();
    await tester.binding.setSurfaceSize(null);
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadLumoCaptureFonts);
  final dest = Platform.environment['LUMO_LESSON_CAPTURES'] ??
      Directory.systemTemp.createTempSync('lumo-lesen-minus-').path;
  for (final size in [const Size(360, 800), const Size(800, 360)]) {
    final orientation = size.width == 360 ? 'hoch' : 'quer';
    void phone(WidgetTester tester) {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
    }

    testWidgets('Startseite bei den Geschichten $orientation', (tester) async {
      phone(tester);
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({});
      final app = LumoAppState();
      await app.ensureSettingsLoaded();
      app.updateSettings(const AppSettings(
          voiceEnabled: false, autoReadEnabled: false, reduceAnimations: true));
      await tester.pumpWidget(MaterialApp(
        theme: LumoAppTheme.light(),
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(
          key: const ValueKey('capture'),
          child: Scaffold(body: HomeContent(appState: app, onSection: (_) {})),
        ),
      ));
      final stories = find.byKey(const ValueKey('home-stories'));
      await tester.scrollUntilVisible(stories, 240,
          scrollable: find.byType(Scrollable).first, maxScrolls: 60);
      await Scrollable.ensureVisible(tester.element(stories), alignment: .18);
      await captureLumoBoundary(
          tester, const ValueKey('capture'), '$dest/start-$orientation.png',
          pixelRatio: 3);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      app.dispose();
    });

    testWidgets('Unterricht Minus bis 20 $orientation', (tester) async {
      phone(tester);
      final seed = Iterable<int>.generate(2000).firstWhere((i) {
        final t = ExerciseFactory(seed: i)
            .nextExact(grade: 2, subject: 'Mathematik', unit: 'Minus bis 20');
        return RegExp(r'13\s*[−–-]\s*5\b').hasMatch(t.prompt);
      });
      await tester.runAsync(() async {
        await BabyTutorMesh.load();
        await BabyTutorMotion.load('meshy_motion');
      });
      await _openMath(tester, size, seed);
      final task = tester
          .widget<AdaptiveTaskRenderer>(find.byType(AdaptiveTaskRenderer))
          .task;
      expect(task.correctAnswer.toString(), '8', reason: task.prompt);
      Future<void> point(Finder finder, {double alignment = .18}) async {
        await Scrollable.ensureVisible(tester.element(finder),
            alignment: alignment);
        await tester.pump(const Duration(milliseconds: 100));
      }

      for (var i = 0; i < 3; i++) {
        final chip = find.byKey(ValueKey('remaining-counter-$i'));
        await point(chip);
        await tester.tap(chip);
        await tester.pump(const Duration(milliseconds: 100));
      }
      final target = find.text('Wegnehmen und nachzählen');
      await point(target, alignment: .07);
      await captureLumoBoundary(
          tester, const ValueKey('capture'), '$dest/minus-$orientation.png',
          pixelRatio: 3);
      expect(find.byKey(const ValueKey('removed-counter-2')), findsOneWidget);
      final help = find.widgetWithText(OutlinedButton, 'Hilf mir');
      await point(help);
      await tester.tap(help);
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(Dialog), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
      final choose = find.byTooltip('Hilfe auswählen');
      await point(choose);
      await tester.tap(choose);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Was soll ich herausfinden?'), findsOneWidget);
      await tester.tap(find.text('Wie geht mein Versuch weiter?'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('3 von 5 Steinen'), findsWidgets);
      final stone = find.byKey(const ValueKey('board-stone-3'));
      await point(stone);
      await tester.tap(stone);
      await tester.pump();
      expect(find.textContaining('4 von 5 Steinen'), findsWidgets);
      await tester.tap(stone);
      await tester.pump();
      expect(find.textContaining('3 von 5 Steinen'), findsWidgets);
      final replay = find.byKey(const ValueKey('tutor-board-replay'));
      await point(replay);
      await tester.tap(replay);
      await tester.pump();
      expect(find.textContaining('3 von 5 Steinen'), findsWidgets);
      for (final fold in [const Size(690, 829), size]) {
        tester.view.physicalSize = fold * 3;
        await tester.binding.setSurfaceSize(fold);
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(Dialog), findsOneWidget);
        expect(find.byKey(const ValueKey('board-stone-2')), findsOneWidget);
      }
      await point(choose);
      await captureLumoBoundary(tester, const ValueKey('capture'),
          '$dest/tafel-$orientation.png', pixelRatio: 3);
      await tester.tap(find.byTooltip('Tafel schließen'));
      await tester.pump();
      expect(find.byType(Dialog), findsNothing);
      expect(find.byKey(const ValueKey('removed-counter-2')), findsOneWidget);
      await point(help);
      await tester.tap(help);
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(Dialog), findsNothing);
      for (final foldSize in [const Size(690, 829), const Size(344, 882)]) {
        tester.view.physicalSize = foldSize * 3;
        await tester.binding.setSurfaceSize(foldSize);
        await tester.pump(const Duration(milliseconds: 100));
        expect(
            tester
                .widget<AdaptiveTaskRenderer>(find.byType(AdaptiveTaskRenderer))
                .task
                .taskInstanceId,
            task.taskInstanceId);
        for (var i = 0; i < 3; i++) {
          expect(find.byKey(ValueKey('removed-counter-$i')), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('Leseansicht Im Winter $orientation', (tester) async {
      phone(tester);
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({});
      final app = LumoAppState();
      await app.school.setActiveStudent('lesekind');
      await app.loadLearningProfile();
      await app.ensureSettingsLoaded();
      app.updateSettings(AppSettings(
          voiceEnabled: false,
          autoReadEnabled: false,
          reduceAnimations: true,
          microphoneEnabled: false));
      await tester.pumpWidget(MaterialApp(
          theme: LumoAppTheme.light(),
          debugShowCheckedModeBanner: false,
          home: RepaintBoundary(
              key: const ValueKey('capture'),
              child: LumoReadingBuddyScreen(appState: app))));
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pump();
        await tester.tap(f);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 32));
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        }
      }

      await tap(find.text('Im Winter'));
      final finish = find.byKey(const ValueKey('reading-finish'));
      await tester.ensureVisible(finish);
      await captureLumoBoundary(tester, const ValueKey('capture'),
          '$dest/still-lesen-$orientation.png',
          pixelRatio: 3);
      await tap(finish);
      await tap(find.byKey(const ValueKey('reading-answer-2')));
      final msg = find.text('Was bekommt der Schneemann als Nase?');
      await Scrollable.ensureVisible(tester.element(msg), alignment: .03);
      await tester.pump(const Duration(milliseconds: 100));
      await captureLumoBoundary(
          tester, const ValueKey('capture'), '$dest/lesen-$orientation.png',
          pixelRatio: 3);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      app.dispose();
    });
  }
}
