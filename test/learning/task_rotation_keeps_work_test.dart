import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';
import 'package:lumo_lernen/features/learning/learning_content.dart';
import 'package:lumo_lernen/features/learning/renderers/adaptive_task_renderer.dart';
import 'package:lumo_lernen/widgets/fox/lumo_companion_requests.dart';

/// Drehen des Handys oder Auf- und Zuklappen des Fold wechselt die Aufgabe
/// zwischen „nebeneinander" und „untereinander". Was das Kind schon gelegt
/// hat, muss dabei liegen bleiben.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<LumoAppState> openMinus(WidgetTester tester, Size size) async {
    SharedPreferences.setMockInitialValues({});
    LumoVoice.instance.isEnabled = false;
    final bus = LumoCompanionRequests.instance;
    bus.clearLearningScope();
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    await tester.binding.setSurfaceSize(size);
    final seed = Iterable<int>.generate(2000).firstWhere((i) {
      final t = ExerciseFactory(seed: i)
          .nextExact(grade: 2, subject: 'Mathematik', unit: 'Minus bis 20');
      return RegExp(r'13\s*[−–-]\s*5\b').hasMatch(t.prompt);
    });
    final app = LumoAppState();
    await app.school.setActiveStudent('dreh-kind');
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
      home: Scaffold(
        backgroundColor: const Color(0xFF071A3A),
        body: AnimatedBuilder(
          animation: app,
          builder: (_, __) => LearningContent(appState: app, taskSeed: seed),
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
      tester.view.reset();
    });
    return app;
  }

  for (final (from, to) in [
    (const Size(915, 412), const Size(412, 915)),
    (const Size(412, 915), const Size(915, 412)),
    (const Size(915, 412), const Size(690, 829)),
  ]) {
    final name = '${from.width.toInt()}x${from.height.toInt()} → '
        '${to.width.toInt()}x${to.height.toInt()}';
    testWidgets('weggelegte Steine bleiben beim Drehen liegen: $name',
        (tester) async {
      await openMinus(tester, from);
      final renderer = find.byType(AdaptiveTaskRenderer);
      final task = tester.widget<AdaptiveTaskRenderer>(renderer).task;
      expect(task.correctAnswer.toString(), '8', reason: task.prompt);

      for (var i = 0; i < 3; i++) {
        final chip = find.byKey(ValueKey('remaining-counter-$i'));
        await Scrollable.ensureVisible(tester.element(chip), alignment: .2);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(chip);
        await tester.pump(const Duration(milliseconds: 100));
      }
      for (var i = 0; i < 3; i++) {
        expect(find.byKey(ValueKey('removed-counter-$i')), findsOneWidget);
      }

      tester.view.physicalSize = to * 3;
      await tester.binding.setSurfaceSize(to);
      await tester.pump(const Duration(milliseconds: 250));

      expect(tester.widget<AdaptiveTaskRenderer>(renderer).task.taskInstanceId,
          task.taskInstanceId);
      for (var i = 0; i < 3; i++) {
        expect(find.byKey(ValueKey('removed-counter-$i')), findsOneWidget,
            reason: 'Stein $i ist nach dem Drehen wieder zurückgelegt');
        expect(find.byKey(ValueKey('remaining-counter-$i')), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
