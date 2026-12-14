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

/// 13 − 5 als Lernstrecke: Aufgabe → Hilf mir-Tafel → zurück, auf schmalem
/// Handy und aufgeklapptem Fold.
Future<AdaptiveTaskRenderer> _open(WidgetTester tester, Size size) async {
  SharedPreferences.setMockInitialValues({});
  LumoVoice.instance.isEnabled = false;
  LumoCompanionRequests.instance.clearLearningScope();
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final seed = Iterable<int>.generate(2000).firstWhere((i) {
    final t = ExerciseFactory(seed: i)
        .nextExact(grade: 2, subject: 'Mathematik', unit: 'Minus bis 20');
    return RegExp(r'13\s*[−–-]\s*5\b').hasMatch(t.prompt);
  });
  final app = LumoAppState();
  await app.school.setActiveStudent('tafel-13-5');
  await app.loadLearningProfile();
  await app.ensureSettingsLoaded();
  app.updateSettings(const AppSettings(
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
    LumoCompanionRequests.instance.clearLearningScope();
  });
  return tester.widget<AdaptiveTaskRenderer>(find.byType(AdaptiveTaskRenderer));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final size in [const Size(360, 800), const Size(690, 829)]) {
    testWidgets('Tafel 13 − 5 ${size.width.toInt()} dp: Steine, Stand, Rückweg',
        (tester) async {
      final task = (await _open(tester, size)).task;
      expect(task.correctAnswer.toString(), '8', reason: task.prompt);

      final page = tester.state<ScrollableState>(find.descendant(
          of: find.byType(LearningContent), matching: find.byType(Scrollable)).first);
      final help = find.widgetWithText(OutlinedButton, 'Hilf mir');
      await Scrollable.ensureVisible(tester.element(help), alignment: .18);
      await tester.pump(const Duration(milliseconds: 100));
      final offset = page.position.pixels;

      await tester.tap(help);
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(Dialog), findsOneWidget);

      // Die beweglichen Steine: 13 Plätze, jeder mit mindestens 44 dp breit
      // und 48 dp hoch, nichts abgeschnitten.
      for (var i = 0; i < 13; i++) {
        final stone = find.byKey(ValueKey('board-stone-$i'));
        await Scrollable.ensureVisible(tester.element(stone), alignment: .5);
        await tester.pump();
        final box = tester.getSize(stone);
        expect(box.width, greaterThanOrEqualTo(44), reason: 'Stein $i');
        expect(box.height, greaterThanOrEqualTo(48), reason: 'Stein $i');
      }
      expect(tester.takeException(), isNull);

      Finder status(String text) => find.descendant(
          of: find.byKey(const ValueKey('board-stone-status')),
          matching: find.textContaining(text));
      expect(status('Noch nichts weggelegt'), findsOneWidget);

      // Ein Stein über dem Zehner, dann zurückholen: Stand bleibt nachvollziehbar.
      final top = find.byKey(const ValueKey('board-stone-10'));
      await Scrollable.ensureVisible(tester.element(top), alignment: .5);
      await tester.tap(top);
      await tester.pump();
      expect(status('1 von 5 weggelegt. Noch 4.'), findsOneWidget);
      await tester.tap(top);
      await tester.pump();
      expect(status('Noch nichts weggelegt'), findsOneWidget);

      // Fünf Steine weglegen; Wiederholen ändert den Stand nicht.
      const taken = [10, 11, 12, 4, 3];
      for (final i in taken) {
        final stone = find.byKey(ValueKey('board-stone-$i'));
        await Scrollable.ensureVisible(tester.element(stone), alignment: .5);
        await tester.tap(stone);
        await tester.pump();
      }
      expect(status('Alle 5 weggelegt'), findsOneWidget);
      final replay = find.byKey(const ValueKey('tutor-board-replay'));
      await Scrollable.ensureVisible(tester.element(replay), alignment: .5);
      await tester.tap(replay);
      await tester.pump();
      expect(status('Alle 5 weggelegt'), findsOneWidget);
      final notice = find.byKey(const ValueKey('tutor-board-speech-notice'));
      expect(find.descendant(of: find.byType(Dialog), matching: notice),
          findsOneWidget);
      expect(find.descendant(
          of: notice, matching: find.textContaining('Stimme ist ausgeschaltet')),
          findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      // Schließen: der Stand der Aufgabe und die Scrollposition bleiben.
      await tester.tap(find.byTooltip('Tafel schließen'));
      await tester.pump();
      expect(find.byType(Dialog), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      expect(page.position.pixels, offset);
      // Die Tafel schaltet denselben Stein der Aufgabe um: genau die an der
      // Tafel weggelegten Steine liegen in der Aufgabe im Weggelegt-Fach.
      for (var i = 0; i < 13; i++) {
        final gone = taken.contains(i);
        expect(find.byKey(ValueKey('removed-counter-$i')),
            gone ? findsOneWidget : findsNothing, reason: 'Stein $i');
        expect(find.byKey(ValueKey('remaining-counter-$i')),
            gone ? findsNothing : findsOneWidget, reason: 'Stein $i');
      }
      expect(
          tester
              .widget<AdaptiveTaskRenderer>(find.byType(AdaptiveTaskRenderer))
              .task
              .taskInstanceId,
          task.taskInstanceId);
      expect(tester.takeException(), isNull);
    });
  }
}
