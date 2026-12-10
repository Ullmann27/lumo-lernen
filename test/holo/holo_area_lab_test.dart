import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/explain/lumo_explain_model.dart';
import 'package:lumo_lernen/features/holo_lab/lumo_area_lab_link.dart';
import 'package:lumo_lernen/features/holo_lab/lumo_holo_area_lab_screen.dart';
import 'package:lumo_lernen/features/holo_lab/lumo_holo_lab_screen.dart';
import 'package:lumo_lernen/features/holo_lab/lumo_shape_lesson_screen.dart';
import 'package:lumo_lernen/features/learning/widgets/lumo_explain_panel.dart';

void main() {
  test('Fläche zählt Kästchen, Umfang zählt Randstücke', () {
    final rect = HoloAreaShape.rectangle(4, 3);
    expect(rect.area, 12);
    expect(rect.perimeter, 14);
    expect(rect.edges, hasLength(14));
    expect(rect.asRectangle, (4, 3));

    // Ein Kästchen aus der Ecke: weniger Fläche, gleicher Rand.
    final notched = HoloAreaShape(Set.of(rect.cells)..remove(0));
    expect(notched.area, 11);
    expect(notched.perimeter, 14);
    expect(notched.asRectangle, isNull);

    expect(HoloAreaShape.rectangle(1, 1).perimeter, 4);
    // Zwei Kästchen, die sich nur an einer Ecke berühren.
    const diagonal = HoloAreaShape({0, HoloAreaShape.defaultColumns + 1});
    expect(diagonal.perimeter, 8);
    expect(const HoloAreaShape({}).perimeter, 0);

    // Gleiche Fläche, verschiedener Umfang: 12 = 6 · 2 = 4 · 3.
    expect(HoloAreaShape.rectangle(6, 2).area, 12);
    expect(HoloAreaShape.rectangle(6, 2).perimeter, 16);
    // Größer als das Raster geht nicht.
    expect(HoloAreaShape.rectangle(99, 99).area,
        HoloAreaShape.defaultColumns * HoloAreaShape.defaultRows);
  });

  test('der Rand wird einmal außen herum gezählt, Start oben links', () {
    final edges = HoloAreaShape.rectangle(3, 2).edges;
    expect((edges.first.x1, edges.first.y1), (0, 0));
    // Erst die drei oberen Stücke, dann geht es rechts hinunter.
    expect([for (final e in edges.take(3)) e.y1 == 0 && e.y2 == 0],
        everyElement(isTrue));
    expect(edges[3].x1, 3);
    expect(edges[3].x2, 3);
  });

  Future<void> open(WidgetTester tester, {Size size = const Size(412, 915)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        const MaterialApp(home: LumoHoloAreaLabScreen(reduceMotion: true)));
    await tester.pump();
  }

  String text(WidgetTester tester, String key) =>
      tester.widget<Text>(find.byKey(ValueKey(key))).data!;

  Future<void> tapCell(WidgetTester tester, int column, int row) async {
    final cell = find.byKey(ValueKey('area-lab-cell-$column-$row'));
    // Nach einem Knopf weiter unten liegt das Raster nicht mehr im Bild.
    await tester.ensureVisible(cell);
    await tester.pump();
    await tester.tap(cell);
    await tester.pump();
  }

  testWidgets('Rechteck aufziehen: Fläche und Umfang folgen dem Bau',
      (tester) async {
    await open(tester);
    expect(text(tester, 'area-lab-area'),
        'Fläche: 3 Reihen mit je 4 Kästchen.\n3 · 4 = 12 Kästchen = 12 cm²');
    expect(text(tester, 'area-lab-perimeter'), 'Umfang: 4 + 3 + 4 + 3 = 14 cm');

    await tapCell(tester, 5, 1);
    expect(text(tester, 'area-lab-area'),
        'Fläche: 2 Reihen mit je 6 Kästchen.\n2 · 6 = 12 Kästchen = 12 cm²');
    expect(text(tester, 'area-lab-perimeter'), 'Umfang: 6 + 2 + 6 + 2 = 16 cm');

    // Jedes Kästchen ist groß genug für einen Kinderfinger.
    final cell = tester.getSize(find.byKey(const ValueKey('area-lab-cell-0-0')));
    expect(cell.width, greaterThanOrEqualTo(48));
    expect(cell.height, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Quadrat bleibt Quadrat, eigene Form zählt Randstücke',
      (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('area-lab-HoloAreaBuild.square')));
    await tester.pump();
    expect(text(tester, 'area-lab-area'), contains('3 · 3 = 9 Kästchen'));
    await tapCell(tester, 3, 1);
    expect(text(tester, 'area-lab-area'), contains('4 · 4 = 16 Kästchen'));
    expect(text(tester, 'area-lab-perimeter'), 'Umfang: 4 + 4 + 4 + 4 = 16 cm');

    await tester.tap(find.byKey(const ValueKey('area-lab-HoloAreaBuild.free')));
    await tester.pump();
    await tapCell(tester, 0, 0);
    expect(text(tester, 'area-lab-area'), 'Fläche: 15 Kästchen = 15 cm²');
    expect(text(tester, 'area-lab-perimeter'),
        'Umfang: 16 Randstücke = 16 cm');

    await tester.ensureVisible(find.byKey(const ValueKey('area-lab-clear')));
    await tester.tap(find.byKey(const ValueKey('area-lab-clear')));
    await tester.pump();
    expect(text(tester, 'area-lab-area'),
        'Tippe ein Kästchen an und baue eine Form.');
    await tapCell(tester, 2, 2);
    expect(text(tester, 'area-lab-area'), 'Fläche: 1 Kästchen = 1 cm²');
    expect(text(tester, 'area-lab-perimeter'), 'Umfang: 1 + 1 + 1 + 1 = 4 cm');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Lumo zählt vor und die Forscherfrage wechselt', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('area-lab-HoloAreaView.perimeter')));
    await tester.pump();
    await tester.ensureVisible(
        find.byKey(const ValueKey('area-lab-count-for-me')));
    await tester.tap(find.byKey(const ValueKey('area-lab-count-for-me')));
    await tester.pump();
    final first = text(tester, 'area-lab-question');
    await tester.ensureVisible(
        find.byKey(const ValueKey('area-lab-next-question')));
    await tester.tap(find.byKey(const ValueKey('area-lab-next-question')));
    await tester.pump();
    expect(text(tester, 'area-lab-question'), isNot(first));
    expect(find.text('Freies Entdecken – ohne Sterne und ohne Wertung.'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('schmales und breites Format ohne Überlauf', (tester) async {
    await open(tester, size: const Size(320, 640));
    expect(tester.takeException(), isNull);
    await open(tester, size: const Size(1180, 820));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('area-lab-stage')), findsOneWidget);
  });

  testWidgets('das Holo-Labor führt ins Flächen-Labor', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        const MaterialApp(home: LumoHoloLabScreen(reduceMotion: true)));
    await tester.pump();
    final entry = find.byKey(const ValueKey('holo-lab-open-area'));
    expect(tester.getSize(entry).height, greaterThanOrEqualTo(48));
    await tester.tap(entry);
    await tester.pumpAndSettle();
    expect(find.text('Flächen-Labor'), findsOneWidget);
    expect(find.byKey(const ValueKey('area-lab-stage')), findsOneWidget);
  });

  testWidgets('das Labor führt in Lumos Holo-Stunde und zurück',
      (tester) async {
    await open(tester);
    final lesson = find.byKey(const ValueKey('area-lab-lesson'));
    await tester.ensureVisible(lesson);
    await tester.pump();
    expect(find.text('Lumo erklärt die Fläche'), findsOneWidget);
    expect(tester.getSize(lesson).height, greaterThanOrEqualTo(48));
    await tester.tap(lesson);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LumoShapeLessonScreen), findsOneWidget);
    expect(find.text('Fläche verstehen'), findsOneWidget);
    // Aus der Stunde führt kein zweiter Weg zurück ins Labor im Kreis.
    expect(
        tester
            .widget<LumoShapeLessonScreen>(find.byType(LumoShapeLessonScreen))
            .offerLab,
        isFalse);
    expect(tester.takeException(), isNull);
  });

  test('das Labor startet nie mit den Zahlen der Aufgabe', () {
    for (var w = 1; w <= 12; w++) {
      for (var h = 1; h <= 12; h++) {
        for (final mode in [ShapeMode.area, ShapeMode.perimeter]) {
          final start = LumoAreaLabLink.startShape(ShapeModel(
              ShapeKind.rectangle,
              mode: mode,
              width: w,
              height: h));
          expect(start.area, isNot(w * h), reason: '$w x $h');
          expect(start.perimeter, isNot(2 * (w + h)), reason: '$w x $h');
        }
      }
    }
    // Nur Flächen- und Umfangbilder von Rechteck und Quadrat führen ins Labor.
    expect(LumoAreaLabLink.of(const ShapeModel(ShapeKind.circle)), isNull);
    expect(
        LumoAreaLabLink.of(const ShapeModel(ShapeKind.rectangle,
            mode: ShapeMode.symmetry)),
        isNull);
    expect(LumoAreaLabLink.of(const CardsModel('Tiere', ['a', 'b'])), isNull);
  });

  testWidgets('eine Umfangaufgabe führt ins Labor, Ansicht Umfang',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const own = LumoTaskExplanation(
      way: 'Einmal außen herum gehen',
      goal: 'Gesucht ist der Weg um das Rechteck.',
      steps: ['Geh einmal außen herum.', 'Zähle jede Seite.', 'Addiere.'],
      check: 'Hast du alle vier Seiten?',
      anchors: ['4 cm', '3 cm'],
      model: ShapeModel(ShapeKind.rectangle,
          mode: ShapeMode.perimeter, width: 4, height: 3, unit: 'cm'),
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: LumoExplainPanel(
            text: own.steps.first,
            level: 1,
            explanation: own,
            quiet: true,
          ),
        ),
      ),
    ));
    await tester.pump();
    final link = find.byKey(const ValueKey('lumo-explain-area-lab'));
    expect(link, findsOneWidget);
    expect(tester.getSize(link).height, greaterThanOrEqualTo(48));
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.text('Flächen-Labor'), findsOneWidget);
    // 4 mal 3 ist die Aufgabe: Das Labor zeigt ein anderes Rechteck.
    expect(text(tester, 'area-lab-perimeter'), isNot(contains('= 14 cm')));
    expect(text(tester, 'area-lab-area'), isNot(contains('12 Kästchen')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('eine Umfangaufgabe führt im Erklärfeld auch in die Holo-Stunde',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const own = LumoTaskExplanation(
      way: 'Einmal außen herum gehen',
      goal: 'Gesucht ist der Weg um das Rechteck.',
      steps: ['Geh einmal außen herum.', 'Zähle jede Seite.', 'Addiere.'],
      check: 'Hast du alle vier Seiten?',
      anchors: ['5 cm', '3 cm'],
      model: ShapeModel(ShapeKind.rectangle,
          mode: ShapeMode.perimeter, width: 5, height: 3, unit: 'cm'),
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: LumoExplainPanel(
            text: own.steps.first,
            level: 1,
            explanation: own,
            quiet: true,
          ),
        ),
      ),
    ));
    await tester.pump();
    final link = find.byKey(const ValueKey('lumo-explain-shape-lesson'));
    expect(link, findsOneWidget);
    expect(find.text('Lumo erklärt den Umfang'), findsOneWidget);
    expect(tester.getSize(link).height, greaterThanOrEqualTo(48));
    // Der Weg ins Labor bleibt daneben erhalten.
    expect(find.byKey(const ValueKey('lumo-explain-area-lab')), findsOneWidget);
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.text('Umfang verstehen'), findsOneWidget);
    final lesson = tester
        .widget<LumoShapeLessonScreen>(find.byType(LumoShapeLessonScreen))
        .lesson;
    // 5 mal 3 ist die Aufgabe: Die Stunde rechnet ein anderes Rechteck vor.
    expect(2 * (lesson.width + lesson.height), isNot(16));
    expect(lesson.width * lesson.height, isNot(15));
    expect(tester.takeException(), isNull);
  });
}
