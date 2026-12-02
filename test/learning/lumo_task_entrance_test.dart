import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lumo_lernen/app/app_shell.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/reward_wallet_repository.dart';
import 'package:lumo_lernen/core/user_profile.dart';
import 'package:lumo_lernen/features/learning/baby_tutor_lesson.dart';
import 'package:lumo_lernen/features/learning/lumo_task_entrance.dart';
import 'package:lumo_lernen/features/learning/renderers/adaptive_task_renderer.dart';
import 'package:lumo_lernen/widgets/design/lumo_motion.dart';

import '../helpers/lumo_capture.dart';

const boundary = ValueKey('learning-motion-capture');

Future<void> frames(WidgetTester tester, [int count = 8]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

double offset(WidgetTester tester) => tester
    .widget<SlideTransition>(find
        .descendant(
          of: find.byType(LumoTaskEntrance),
          matching: find.byType(SlideTransition),
        )
        .first)
    .position
    .value
    .dx;

Future<void> saveFrame(WidgetTester tester, String name) async {
  final dir = Platform.environment['LUMO_TASK_CAPTURES'];
  if (dir == null) return;
  final layer =
      tester.renderObject<RenderRepaintBoundary>(find.byKey(boundary));
  await tester.runAsync(() async {
    final image = await layer.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$dir/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(loadLumoCaptureFonts);
  setUp(() {
    LumoMotion.appReduced = false;
    LumoVoice.instance.isEnabled = false;
  });

  testWidgets('one entrance per visible instance; edits, resize and quiet mode',
      (tester) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    Widget screen(String task, {bool quiet = false, bool system = false}) =>
        MaterialApp(
            home: MediaQuery(
                data: MediaQueryData(disableAnimations: system),
                child: Scaffold(
                    body: ListView(controller: scroll, children: [
                  const SizedBox(height: 850),
                  LumoTaskEntrance(
                      instanceId: task,
                      reduceMotion: quiet,
                      child: const TextField(key: ValueKey('answer'))),
                  const SizedBox(height: 400),
                ]))));
    final answer = find.byKey(const ValueKey('answer'));
    await tester.binding.setSurfaceSize(const Size(393, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(screen('one'));
    await tester.pump(const Duration(seconds: 2));
    scroll.jumpTo(480);
    await tester.pump();
    expect(offset(tester), greaterThan(.75),
        reason: 'starts when scrolled into view');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 70));
    expect(offset(tester), inExclusiveRange(0, .75));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(answer, '12');
    await tester.pumpWidget(screen('one'));
    await tester.binding.setSurfaceSize(const Size(840, 760));
    await tester.pump();
    expect(offset(tester), 0);
    expect(find.text('12'), findsOneWidget);
    await tester.pumpWidget(screen('two'));
    expect(offset(tester), greaterThan(.75));
    await tester.pumpWidget(screen('two', system: true));
    expect(offset(tester), 0, reason: 'system request settles immediately');
    await tester.pumpWidget(screen('two'));
    expect(offset(tester), 0);
    await tester.pumpWidget(screen('three', quiet: true));
    expect(offset(tester), 0, reason: 'quiet mode suppresses a new entrance');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'home opens live 7 + 5; a normal maths task flies into the lesson',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'lumo_app_settings_v1': jsonEncode(const AppSettings(
        voiceEnabled: false,
        autoReadEnabled: false,
        soundEnabled: false,
        reduceAnimations: false,
        calmMode: false,
      ).toJson()),
    });
    await RewardWalletRepository.instance.reset();
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final date = DateTime(2026, 12, 2);
    await tester.pumpWidget(RepaintBoundary(
        key: boundary,
        child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: LumoAppTheme.light(),
            home: AppShell(
                profile: UserProfile(
                    id: 'motion-fixture',
                    name: 'Mia',
                    age: 7,
                    grade: 1,
                    createdAt: date,
                    lastActiveAt: date)))));
    await frames(tester);
    final openTutor = find.byKey(const ValueKey('home-tutor-start'));
    await tester.ensureVisible(openTutor);
    await tester.tap(openTutor);
    await frames(tester);
    expect(find.byKey(const ValueKey('tutor-subject-Mathematik')),findsOneWidget);
    final bridge = find.byKey(const ValueKey('tutor-bridge-lab'));
    await tester.ensureVisible(bridge);
    await tester.tap(bridge);
    await frames(tester);
    expect(find.byType(BabyTutorLesson), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('baby-tutor-close')));
    await frames(tester);
    expect(find.byType(BabyTutorLesson), findsNothing);

    Future<void> tapRoute(String key) async {
      final item = find.byKey(ValueKey(key));
      await tester.ensureVisible(item);
      await tester.tap(item);
      await frames(tester);
    }

    await tapRoute('home-start-learning');
    await tapRoute('learning-subject-Mathematik');
    final unit =
        find.byKey(const ValueKey('learning-unit-Mathematik-Plus bis 20'));
    await tester.scrollUntilVisible(unit, 100,
        scrollable: find.byType(Scrollable).last);
    await Scrollable.ensureVisible(tester.element(unit), alignment: .35);
    await frames(tester);
    expect(unit.hitTestable(), findsOneWidget);
    await tester.tap(unit);
    final task = find.byType(LumoTaskEntrance);
    for (var i = 0; i < 80 && task.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 8));
    }
    expect(task, findsOneWidget);
    expect(find.byType(AdaptiveTaskRenderer), findsOneWidget);
    await tester.ensureVisible(task);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 36));
    final first = offset(tester);
    expect(first, greaterThan(0));
    await saveFrame(tester, '01-einflug');
    await tester.pump(const Duration(milliseconds: 85));
    expect(offset(tester), inExclusiveRange(0, first));
    await saveFrame(tester, '02-unterwegs');
    await tester.pump(const Duration(milliseconds: 350));
    expect(offset(tester), 0);
    await saveFrame(tester, '03-angekommen');

    final renderer = find.byType(AdaptiveTaskRenderer);
    final firstTask = tester.widget<AdaptiveTaskRenderer>(renderer).task;
    final wrong = firstTask.options.firstWhere(
      (o) => '${o.payload ?? o.label}' != '${firstTask.correctAnswer}',
    );
    final right = firstTask.options.firstWhere(
      (o) => '${o.payload ?? o.label}' == '${firstTask.correctAnswer}',
    );
    Future<void> tapCrystal(String label) async {
      final crystal = find.byKey(ValueKey('math-crystal-$label'));
      await Scrollable.ensureVisible(tester.element(crystal), alignment: .4);
      await tester.pump(const Duration(milliseconds: 350));
      expect(crystal.hitTestable(), findsOneWidget);
      await tester.tap(crystal);
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
    }

    await tapCrystal(wrong.label);
    expect(tester.widget<AdaptiveTaskRenderer>(renderer).task.taskInstanceId,
        firstTask.taskInstanceId);
    expect(offset(tester), 0);
    await tester.binding.setSurfaceSize(const Size(840, 760));
    await tester.pump();
    expect(tester.widget<AdaptiveTaskRenderer>(renderer).task.taskInstanceId,
        firstTask.taskInstanceId);
    expect(offset(tester), 0);
    await tapCrystal(right.label);
    for (var i = 0; i < 180; i++) {
      if (tester.widget<AdaptiveTaskRenderer>(renderer).task.taskInstanceId !=
          firstTask.taskInstanceId) break;
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    expect(tester.widget<AdaptiveTaskRenderer>(renderer).task.taskInstanceId,
        isNot(firstTask.taskInstanceId));
    await tester.ensureVisible(task);
    await tester.pump();
    expect(offset(tester), greaterThan(.5),
        reason: 'a genuinely new task flies');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(offset(tester), 0);

    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await frames(tester);
  });
}
