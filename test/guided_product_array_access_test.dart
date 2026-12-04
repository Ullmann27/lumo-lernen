import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lumo_lernen/features/tutoring/guided_product_array.dart';

/// Abnahmepunkte des Punktefelds 4 × 6 aus dem 120-Minuten-Auftrag:
/// große Schrift, 48-dp-Touchziele, Drehen per Wischen und reduzierte
/// Bewegung. Widget-Ebene; kein Gerätenachweis.
Widget _host({double textScale = 1.0, bool reduceMotion = false}) =>
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
            size: const Size(320, 640),
            textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          body: SingleChildScrollView(
            child: GuidedProductArray(
              rows: 4,
              columns: 6,
              practice: true,
              reduceMotion: reduceMotion,
            ),
          ),
        ),
      ),
    );

// Wischen beginnt auf einem Apfel innerhalb des drehbaren Feldes.
Finder _field() => find.byKey(const ValueKey('guided-group-apple-1-2'));

void main() {
  testWidgets('large text (200 %) on a narrow phone renders without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_host(textScale: 2.0));
    expect(tester.takeException(), isNull);
    // Bei 200 % liegt der Knopf unter der Falz: wie ein Kind erst scrollen.
    await tester.ensureVisible(find.text('Feld drehen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Feld drehen'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('6 Reihen mit je 4 Äpfeln'), findsOneWidget);
  });

  testWidgets('turn control meets the Android 48 dp tap target guideline',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_host());
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('a horizontal swipe turns the field, a tiny drag does not',
      (tester) async {
    await tester.pumpWidget(_host(reduceMotion: true));
    expect(find.text('4 Reihen mit je 6 Äpfeln'), findsOneWidget);

    await tester.drag(_field(), const Offset(12, 0));
    await tester.pumpAndSettle();
    expect(find.text('4 Reihen mit je 6 Äpfeln'), findsOneWidget,
        reason: 'Unter 28 px bleibt das Feld unverändert.');

    await tester.drag(_field(), const Offset(80, 0));
    await tester.pumpAndSettle();
    expect(find.text('6 Reihen mit je 4 Äpfeln'), findsOneWidget);
    expect(find.textContaining('goldenen Spalten'), findsOneWidget);
  });

  testWidgets('reduced motion places every apple in its final cell at once',
      (tester) async {
    await tester.pumpWidget(_host(reduceMotion: true));
    final apple = find.byKey(const ValueKey('guided-group-apple-0-0'));
    final before = tester.getTopLeft(apple);
    await tester.tap(find.text('Feld drehen'));
    await tester.pump();
    final after = tester.getTopLeft(apple);
    expect(after, isNot(before));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.getTopLeft(apple), after,
        reason: 'Ohne Animation steht der Apfel sofort am Ziel.');
  });

  testWidgets('with motion the apple is still travelling after one frame',
      (tester) async {
    await tester.pumpWidget(_host());
    final apple = find.byKey(const ValueKey('guided-group-apple-0-0'));
    await tester.tap(find.text('Feld drehen'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final moving = tester.getTopLeft(apple);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(apple), isNot(moving));
  });
}
