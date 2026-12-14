import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/features/holo_lab/lumo_shape_lesson.dart';
import 'package:lumo_lernen/features/holo_lab/lumo_shape_lesson_screen.dart';
import 'package:lumo_lernen/features/learning/learning_content.dart';
import 'package:lumo_lernen/features/learning/renderers/adaptive_task_renderer.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Heinz, 10.12.2026: Die Hilfen in der Aufgabe sollen ein System sein –
/// sortiert, klar beschriftet und für ein Kind unkompliziert. Vorher standen
/// bis zu vier Hilfeknöpfe einzeln über der Aufgabe, zwei davon öffneten
/// dieselbe Tafel, weitere lagen hinter unbeschrifteten Pfeilen.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<LumoAppState> open(WidgetTester tester,
      {required int grade,
      required String unit,
      String subject = 'Mathematik',
      Size size = const Size(412, 915),
      double textScale = 1}) async {
    SharedPreferences.setMockInitialValues({});
    LumoVoice.instance.isEnabled = false;
    addTearDown(() => LumoVoice.instance.isEnabled = true);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final app = LumoAppState();
    addTearDown(app.dispose);
    await tester.runAsync(() async {
      await app.school.setActiveStudent('help-panel');
      await app.loadLearningProfile();
    });
    app.updateSettings(const AppSettings(
        voiceEnabled: false,
        autoReadEnabled: false,
        soundEnabled: false,
        reduceAnimations: true));
    app.update(app.state.copyWith(grade: grade, subject: subject, unit: unit));
    await tester.pumpWidget(MaterialApp(
        theme: LumoAppTheme.light(),
        builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!),
        home: Scaffold(body: LearningContent(appState: app))));
    await tester.pump();
    return app;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  }

  AdaptiveTaskRenderer renderer(WidgetTester tester) =>
      tester.widget<AdaptiveTaskRenderer>(find.byType(AdaptiveTaskRenderer));

  const panel = ValueKey('lumo-help-panel');
  const more = ValueKey('learning-more-help');
  Finder inPanel(Finder finder) =>
      find.descendant(of: find.byKey(panel), matching: finder);

  testWidgets('alle Hilfen stehen in einem beschrifteten Feld über der Aufgabe',
      (tester) async {
    await open(tester, grade: 2, unit: 'Plus bis 100');
    await settle(tester);
    expect(find.byKey(panel), findsOneWidget);
    expect(inPanel(find.textContaining('Lumos Hilfe')), findsOneWidget);
    final board = inPanel(find.widgetWithText(OutlinedButton, 'Hilf mir'));
    final tutoring = inPanel(find.byKey(const ValueKey('nachhilfe-open')));
    expect(board, findsOneWidget);
    expect(inPanel(find.text('Lumo kommt an die Tafel')), findsOneWidget);
    expect(tutoring, findsOneWidget);
    expect(inPanel(find.text('Schritt für Schritt mit Lumo')), findsOneWidget);
    // Feste Reihenfolge: erst die Tafel, dann die Nachhilfe.
    final a = tester.getTopLeft(board), b = tester.getTopLeft(tutoring);
    expect(a.dy < b.dy || (a.dy == b.dy && a.dx < b.dx), isTrue);
    // Lumos Stimme ist ohne Blättern da.
    for (final label in ['Noch einmal', 'Langsamer']) {
      expect(inPanel(find.widgetWithText(OutlinedButton, label)).hitTestable(),
          findsOneWidget,
          reason: label);
    }
    // Das Feld steht über der Aufgabe.
    expect(tester.getBottomLeft(find.byKey(panel)).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.byType(AdaptiveTaskRenderer)).dy));
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('„Mehr Hilfen“ klappt die weiteren Hilfen auf und wieder zu',
      (tester) async {
    await open(tester, grade: 2, unit: 'Plus bis 100');
    await settle(tester);
    final toggle = find.byKey(more);
    expect(inPanel(find.text('Mehr Hilfen')), findsOneWidget);
    final hidden = [
      find.widgetWithText(OutlinedButton, 'Anders erklären'),
      find.byKey(const ValueKey('learning-self-try')),
      find.byKey(const ValueKey('learning-3d-workshop')),
    ];
    // Zugeklappt bleibt nichts antippbar, es geht aber auch nichts verloren.
    for (final finder in hidden) {
      expect(finder, findsOneWidget);
      expect(finder.hitTestable(), findsNothing);
    }
    await tester.ensureVisible(toggle);
    await tester.pump();
    await tester.tap(toggle);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(inPanel(find.text('Weniger Hilfen')), findsOneWidget);
    for (final finder in hidden) {
      expect(finder.hitTestable(), findsOneWidget);
      final size = tester.getSize(finder);
      expect(size.height, greaterThanOrEqualTo(48));
      expect(size.width, greaterThanOrEqualTo(48));
    }
    await tester.ensureVisible(toggle);
    await tester.pump();
    await tester.tap(toggle);
    await tester.pump();
    for (final finder in hidden) {
      expect(finder.hitTestable(), findsNothing);
    }
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('keine zwei Knöpfe für dieselbe Tafel', (tester) async {
    await open(tester, grade: 3, unit: 'Umfang');
    await settle(tester);
    // Ohne eigene Lektion gab es „Nachhilfe mit Lumo“ und „Hilf mir“ für
    // dieselbe Tafel. Jetzt führt genau ein Knopf dorthin.
    expect(find.text('Nachhilfe mit Lumo'), findsNothing);
    expect(find.byKey(const ValueKey('principle-preview')), findsNothing);
    expect(find.widgetWithText(OutlinedButton, 'Hilf mir'), findsOneWidget);
    await close(tester);
  });

  for (final (grade, unit, topic) in const [
    (3, 'Umfang', ShapeLessonTopic.perimeter),
    (4, 'Flächeninhalt', ShapeLessonTopic.area),
  ]) {
    testWidgets('$unit: „Schritt für Schritt“ öffnet Lumos Holo-Stunde',
        (tester) async {
      await open(tester, grade: grade, unit: unit);
      await settle(tester);
      final before = renderer(tester).task.taskInstanceId;
      final answer = RegExp(r'\d+')
          .firstMatch('${renderer(tester).task.correctAnswer}')![0]!;
      expect(renderer(tester).requestedHelpLevel, 0);
      final entry = find.byKey(const ValueKey('shape-lesson-open'));
      expect(entry, findsOneWidget);
      expect(inPanel(find.text('Schritt für Schritt mit Lumo')), findsOneWidget);
      expect(tester.getSize(entry).height, greaterThanOrEqualTo(48));
      await tester.ensureVisible(entry);
      await tester.pump();
      await tester.tap(entry);
      await settle(tester);
      final screen = find.byType(LumoShapeLessonScreen);
      expect(screen, findsOneWidget);
      final lesson = tester.widget<LumoShapeLessonScreen>(screen).lesson;
      expect(lesson.topic, topic);
      // Die Stunde rechnet nicht die Aufgabe des Kindes vor.
      final shown = {
        lesson.width * lesson.height,
        2 * (lesson.width + lesson.height),
        lesson.side * lesson.side,
        4 * lesson.side,
        lesson.quizWidth * lesson.quizHeight,
        2 * (lesson.quizWidth + lesson.quizHeight),
      };
      expect(shown, isNot(contains(int.parse(answer))));

      await tester.pageBack();
      await settle(tester);
      expect(find.byType(LumoShapeLessonScreen), findsNothing);
      // Dieselbe Aufgabe, und die Stunde zählt wie jede Nachhilfe als Hilfe.
      expect(renderer(tester).task.taskInstanceId, before);
      expect(renderer(tester).requestedHelpLevel, greaterThanOrEqualTo(1));
      expect(tester.takeException(), isNull);
      await close(tester);
    });
  }

  testWidgets('Aufgaben ohne Geometrie bekommen die Holo-Stunde nicht',
      (tester) async {
    await open(tester, grade: 2, unit: 'Plus bis 100');
    await settle(tester);
    expect(find.byKey(const ValueKey('shape-lesson-open')), findsNothing);
    await close(tester);
  });

  for (final (size, scale) in const [
    (Size(344, 882), 1.0),
    (Size(320, 640), 1.6),
    (Size(690, 829), 1.0),
  ]) {
    testWidgets(
        'das Hilfefeld passt bei ${size.width.toInt()} dp, Schrift $scale',
        (tester) async {
      for (final (grade, unit) in const [
        (3, 'Umfang'),
        (2, 'Plus bis 100'),
        (2, 'Zehner und Einer'),
      ]) {
        await open(tester,
            grade: grade, unit: unit, size: size, textScale: scale);
        await settle(tester);
        expect(tester.takeException(), isNull, reason: unit);
        final buttons = inPanel(find.byWidgetPredicate(
            (w) => w is OutlinedButton || w is FilledButton || w is TextButton));
        expect(buttons, findsWidgets);
        for (final element in buttons.hitTestable().evaluate()) {
          final box = element.renderObject! as RenderBox;
          expect(box.size.height, greaterThanOrEqualTo(48), reason: unit);
          expect(box.size.width, greaterThanOrEqualTo(48), reason: unit);
        }
        await tester.ensureVisible(find.byKey(more));
        await tester.pump();
        await tester.tap(find.byKey(more));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull, reason: '$unit, aufgeklappt');
        await close(tester);
      }
    });
  }
}
