import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/explain/lumo_explain_model.dart';
import 'package:lumo_lernen/features/holo_lab/lumo_holo_area_lab_screen.dart';
import 'package:lumo_lernen/features/holo_lab/lumo_shape_lesson.dart';
import 'package:lumo_lernen/features/holo_lab/lumo_shape_lesson_screen.dart';

void main() {
  test('erst zählen und abgehen, die Formel kommt danach', () {
    final area = ShapeLesson(ShapeLessonTopic.area);
    final scenes = [for (final s in area.steps) s.scene];
    expect(scenes.first, ShapeLessonScene.meaning);
    expect(scenes[1], ShapeLessonScene.everyday);
    expect(scenes.indexOf(ShapeLessonScene.count),
        lessThan(scenes.indexOf(ShapeLessonScene.formula)));
    expect(scenes.indexOf(ShapeLessonScene.unit),
        lessThan(scenes.indexOf(ShapeLessonScene.count)));
    expect(scenes.last, ShapeLessonScene.recap);
    // Vor dem Zählen steht noch keine Merkregel.
    final firstRule = area.steps.indexWhere((s) => s.rule.isNotEmpty);
    expect(firstRule, greaterThan(scenes.indexOf(ShapeLessonScene.count)));
    expect(area.steps[firstRule].rule, 'Fläche = Länge · Breite');

    final perimeter = ShapeLesson(ShapeLessonTopic.perimeter);
    final walk = [
      for (final s in perimeter.steps)
        if (s.scene == ShapeLessonScene.walk) s.progress
    ];
    expect(walk, [1, 2, 3, 4], reason: 'jede Seite wird einzeln abgegangen');
    final pScenes = [for (final s in perimeter.steps) s.scene];
    expect(pScenes.indexOf(ShapeLessonScene.walk),
        lessThan(pScenes.indexOf(ShapeLessonScene.pairs)));
    expect(
        perimeter.steps.firstWhere((s) => s.rule.isNotEmpty).rule,
        'Umfang = 2 · Länge + 2 · Breite');
  });

  test('die Rechnungen der Stunde stimmen', () {
    for (final topic in ShapeLessonTopic.values) {
      final lesson = ShapeLesson(topic);
      final w = lesson.width, h = lesson.height, s = lesson.side;
      final terms = [for (final step in lesson.steps) step.term].join('\n');
      if (topic == ShapeLessonTopic.perimeter) {
        expect(terms, contains('$w + $h + $w + $h = ${2 * (w + h)} cm'));
        expect(terms, contains('2 · $w + 2 · $h = ${2 * (w + h)} cm'));
        expect(terms, contains('4 · $s = ${4 * s} cm'));
      } else {
        expect(terms, contains('$h · $w = ${w * h} Kästchen'));
        expect(terms, contains('$w cm · $h cm = ${w * h} cm²'));
        expect(terms, contains('$s · $s = ${s * s} cm²'));
      }
    }
  });

  test('die kleine Aufgabe hat genau eine richtige, eindeutige Antwort', () {
    for (final topic in ShapeLessonTopic.values) {
      for (var w = 1; w <= 12; w++) {
        for (var h = 1; h <= 12; h++) {
          final lesson =
              ShapeLesson(topic, avoid: {w * h, 2 * (w + h)});
          final labels = [for (final c in lesson.choices) c.label];
          expect(labels.toSet(), hasLength(3), reason: '$topic $w×$h');
          final right = lesson.choices.where((c) => c.correct).toList();
          expect(right, hasLength(1));
          final qw = lesson.quizWidth, qh = lesson.quizHeight;
          final expected = topic == ShapeLessonTopic.perimeter
              ? '${2 * (qw + qh)} cm'
              : '${qw * qh} cm²';
          expect(right.single.label, expected);
          expect((qw, qh), isNot((lesson.width, lesson.height)));
          for (final c in lesson.choices) {
            expect(c.feedback, isNotEmpty);
          }
        }
      }
    }
  });

  test('keine Zahl der Stunde verrät die Lösung der Aufgabe', () {
    for (final mode in [ShapeMode.area, ShapeMode.perimeter]) {
      for (var w = 1; w <= 12; w++) {
        for (var h = 1; h <= 12; h++) {
          final model = ShapeModel(
              w == h ? ShapeKind.square : ShapeKind.rectangle,
              mode: mode,
              width: w.toDouble(),
              height: h.toDouble(),
              unit: 'cm');
          final lesson = ShapeLesson.forModel(model)!;
          final solutions = {w * h, 2 * (w + h)};
          final shown = {
            lesson.width * lesson.height,
            2 * (lesson.width + lesson.height),
            lesson.side * lesson.side,
            4 * lesson.side,
            lesson.quizWidth * lesson.quizHeight,
            2 * (lesson.quizWidth + lesson.quizHeight),
          };
          expect(shown.intersection(solutions), isEmpty,
              reason: '$mode $w×$h');
          expect(
              lesson.topic,
              mode == ShapeMode.area
                  ? ShapeLessonTopic.area
                  : ShapeLessonTopic.perimeter);
        }
      }
    }
  });

  test('nur Rechteck und Quadrat mit Fläche oder Umfang bekommen die Stunde',
      () {
    expect(ShapeLesson.forModel(null), isNull);
    expect(ShapeLesson.forModel(const PlaceValueModel(34)), isNull);
    final metres = ShapeLesson.forModel(const ShapeModel(ShapeKind.rectangle,
        mode: ShapeMode.area, width: 6, height: 4, unit: 'm'))!;
    expect(metres.unit, 'm');
    expect(metres.steps.map((s) => s.text).join(' '),
        contains('Quadratmeter'));
  });

  Future<void> open(WidgetTester tester, ShapeLesson lesson,
      {Size size = const Size(412, 915),
      double textScale = 1,
      bool offerLab = true}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!),
      home: LumoShapeLessonScreen(
          lesson: lesson, reduceMotion: true, offerLab: offerLab),
    ));
    await tester.pump();
  }

  String text(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(ValueKey(key))).data!;

  Future<void> next(WidgetTester tester) async {
    final button = find.byKey(const ValueKey('shape-lesson-next'));
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
  }

  for (final topic in ShapeLessonTopic.values) {
    testWidgets('${topic.name}: die Stunde läuft Schritt für Schritt durch',
        (tester) async {
      final lesson = ShapeLesson(topic);
      await open(tester, lesson);
      expect(find.text(lesson.title), findsOneWidget);
      expect(find.byKey(const ValueKey('shape-lesson-stage')), findsOneWidget);
      for (var i = 0; i < lesson.steps.length; i++) {
        final step = lesson.steps[i];
        expect(text(tester, 'shape-lesson-title'), step.title);
        expect(text(tester, 'shape-lesson-text'), step.text);
        if (step.term.isNotEmpty) {
          expect(text(tester, 'shape-lesson-term'), step.term);
        }
        if (step.rule.isNotEmpty) {
          expect(
              find.descendant(
                  of: find.byKey(const ValueKey('shape-lesson-rule')),
                  matching: find.text(step.rule)),
              findsOneWidget);
        }
        if (step.scene == ShapeLessonScene.quiz) {
          // Erst eine falsche Antwort: Lumo erklärt die Verwechslung.
          final wrong = lesson.choices.indexWhere((c) => !c.correct);
          final wrongButton = find.byKey(ValueKey('shape-lesson-answer-$wrong'));
          await tester.ensureVisible(wrongButton);
          await tester.pump();
          await tester.tap(wrongButton);
          await tester.pump();
          expect(text(tester, 'shape-lesson-feedback'),
              lesson.choices[wrong].feedback);
          final right = lesson.choices.indexWhere((c) => c.correct);
          final rightButton = find.byKey(ValueKey('shape-lesson-answer-$right'));
          await tester.ensureVisible(rightButton);
          await tester.pump();
          await tester.tap(rightButton);
          await tester.pump();
          expect(text(tester, 'shape-lesson-feedback'),
              lesson.choices[right].feedback);
        }
        expect(tester.takeException(), isNull, reason: 'Schritt $i');
        if (i < lesson.steps.length - 1) await next(tester);
      }
      // Am Ende geht es ins Flächen-Labor zum Selberbauen.
      final lab = find.byKey(const ValueKey('shape-lesson-lab'));
      expect(lab, findsOneWidget);
      await tester.ensureVisible(lab);
      await tester.pump();
      await tester.tap(lab);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(LumoHoloAreaLabScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('zurück geht einen Schritt zurück, alle Knöpfe sind groß genug',
      (tester) async {
    final lesson = ShapeLesson(ShapeLessonTopic.perimeter);
    await open(tester, lesson);
    await next(tester);
    await next(tester);
    expect(text(tester, 'shape-lesson-title'), lesson.steps[2].title);
    await tester.tap(find.byKey(const ValueKey('shape-lesson-back')));
    await tester.pump();
    expect(text(tester, 'shape-lesson-title'), lesson.steps[1].title);
    for (final key in ['shape-lesson-back', 'shape-lesson-next']) {
      final size = tester.getSize(find.byKey(ValueKey(key)));
      expect(size.width, greaterThanOrEqualTo(48), reason: key);
      expect(size.height, greaterThanOrEqualTo(48), reason: key);
    }
  });

  for (final (size, scale) in const [
    (Size(344, 882), 1.0),
    (Size(320, 640), 1.6),
    (Size(690, 829), 1.0),
    (Size(1280, 720), 1.0),
  ]) {
    testWidgets(
        'kein Überlauf bei ${size.width.toInt()}×${size.height.toInt()}, '
        'Schrift $scale', (tester) async {
      for (final topic in ShapeLessonTopic.values) {
        final lesson = ShapeLesson(topic);
        await open(tester, lesson, size: size, textScale: scale);
        for (var i = 0; i < lesson.steps.length; i++) {
          expect(tester.takeException(), isNull,
              reason: '${topic.name} Schritt $i');
          if (lesson.steps[i].scene == ShapeLessonScene.quiz) {
            for (var c = 0; c < lesson.choices.length; c++) {
              final answer = find.byKey(ValueKey('shape-lesson-answer-$c'));
              final box = tester.getSize(answer);
              expect(box.height, greaterThanOrEqualTo(48));
              expect(box.width, greaterThanOrEqualTo(48));
            }
          }
          if (i < lesson.steps.length - 1) await next(tester);
        }
        expect(tester.takeException(), isNull);
      }
    });
  }
}
