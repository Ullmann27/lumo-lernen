import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/guided_lesson_catalog.dart';
import 'package:lumo_lernen/features/tutoring/guided_product_array.dart';
import 'package:lumo_lernen/widgets/design/lumo_quantity_art.dart';

void main() {
  const lesson = GuidedLessonCatalog.equalGroups;
  for (final reduced in [true, false]) {
    testWidgets(
        'Drehen hält alle Äpfel und die Fünferreihe zusammen, reduzierte Bewegung $reduced',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: GuidedProductArray(
        rows: 3,
        columns: 2,
        example: true,
        reduceMotion: reduced,
      ))));
      expect(find.text('3 Reihen mit je 2 Äpfeln'), findsOneWidget);
      await tester.tap(find.text('Feld drehen'));
      await tester.pumpAndSettle();
      expect(find.text('2 Reihen mit je 3 Äpfeln'), findsOneWidget);
      expect(find.byType(LumoQuantityArt), findsNWidgets(6));
      await tester.tap(find.text('6 × 7 mit der Fünferreihe'));
      await tester.pumpAndSettle();
      expect(find.text('6 Reihen mit je 7 Äpfeln'), findsOneWidget);
      expect(find.byType(LumoQuantityArt), findsNWidgets(42));
      final apple = find.byKey(const ValueKey('guided-group-apple-5-6'));
      final old = tester.getCenter(apple);
      await tester.drag(apple, const Offset(-70, 0));
      await tester.pumpAndSettle();
      expect(find.text('7 Reihen mit je 6 Äpfeln'), findsOneWidget);
      expect(tester.getCenter(apple).dx, lessThan(old.dx));
      expect(find.byType(LumoQuantityArt), findsNWidgets(42));
    });
  }
  for (final reduced in [true, false]) {
    testWidgets(
        '2 × 10 belegt nur zwei Reihen und wächst beim Drehen mit, reduzierte Bewegung $reduced',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
        child: GuidedProductArray(
            rows: 2, columns: 10, practice: true, reduceMotion: reduced),
      ))));
      final field = find.byKey(const ValueKey('guided-array-field'));
      final apple = tester.getRect(
          find.byKey(const ValueKey('guided-group-apple-0-0')));
      final cell = apple.width;
      expect(tester.getSize(field).height, closeTo(2 * cell, .01),
          reason: 'kein leerer Platz für acht ungenutzte Reihen');
      expect(tester.getSize(field).width, closeTo(10 * cell, .01));
      expect(find.text('Das ist eine Kernaufgabe. Zähle in Schritten von 10.'),
          findsOneWidget);
      await tester.tap(find.text('Feld drehen'));
      await tester.pump(const Duration(milliseconds: 280));
      // Während des Drehens liegt jeder Apfel innerhalb der Fläche.
      final box = tester.getRect(field);
      for (var col = 0; col < 10; col++) {
        final rect = tester
            .getRect(find.byKey(ValueKey('guided-group-apple-1-$col')));
        expect(rect.bottom, lessThanOrEqualTo(box.bottom + .5));
      }
      await tester.pumpAndSettle();
      expect(tester.getSize(field).height, closeTo(10 * cell, .01));
      expect(tester.getSize(field).width, closeTo(2 * cell, .01));
      expect(find.text('10 Reihen mit je 2 Äpfeln'), findsOneWidget);
      // Der Zählhinweis folgt den Reihen des gedrehten Felds.
      expect(find.text('Das ist eine Kernaufgabe. Zähle in Schritten von 2.'),
          findsOneWidget);
    });
  }
  test('Fehler erkennen bei Plus statt Mal und beim ersten Zehnerschritt', () {
    expect(lesson.steps[3].arithmeticRetry('5'), contains('addiert'));
    expect(GuidedLessonCatalog.subtractTen.steps[5].arithmeticRetry('10'),
        contains('zurückgegangen'));
  });
}
