import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lumo_lernen/features/tutoring/guided_product_array.dart';

/// Adaptive Hilfe im Punktefeld 4 × 6: Nach einer falschen Antwort markiert
/// das Feld den Teil, auf den der Fehler zeigt. Widget-Ebene; kein
/// Gerätenachweis.
Widget _host(int? lastWrongAnswer) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: GuidedProductArray(
            rows: 4,
            columns: 6,
            practice: true,
            lastWrongAnswer: lastWrongAnswer,
            reduceMotion: true,
          ),
        ),
      ),
    );

Finder _hint() => find.byKey(const ValueKey('guided-array-mistake-hint'));

void main() {
  test('classifies the typical multiplication mistakes for 4 × 6', () {
    ProductArrayMistake? kind(int? answer) =>
        GuidedProductArray.mistakeFor(4, 6, answer);
    expect(kind(10), ProductArrayMistake.plusInsteadOfTimes);
    expect(kind(30), ProductArrayMistake.rowMiscount);
    expect(kind(18), ProductArrayMistake.rowMiscount);
    expect(kind(28), ProductArrayMistake.columnMiscount);
    expect(kind(20), ProductArrayMistake.columnMiscount);
    expect(kind(23), ProductArrayMistake.nearMiss);
    expect(kind(24), isNull);
    expect(kind(null), isNull);
    expect(kind(99), isNull);
  });

  testWidgets('no mistake: no hint and no marked apples', (tester) async {
    await tester.pumpWidget(_host(null));
    expect(_hint(), findsNothing);
    expect(find.byKey(const ValueKey('guided-marked-apple-0-0')), findsNothing);
  });

  testWidgets('plus instead of times names both operations', (tester) async {
    await tester.pumpWidget(_host(10));
    expect(_hint(), findsOneWidget);
    expect(find.textContaining('4 + 6 = 10'), findsOneWidget);
    expect(find.textContaining('4 Reihen mit je 6'), findsWidgets);
  });

  testWidgets('one row too many marks the start of every row', (tester) async {
    await tester.pumpWidget(_host(30));
    expect(find.textContaining('Eine Reihe zu viel'), findsOneWidget);
    for (var row = 0; row < 4; row++) {
      expect(
          find.byKey(ValueKey('guided-marked-apple-$row-0')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('guided-marked-apple-0-1')), findsNothing);
  });

  testWidgets('one apple missing per row marks the first row', (tester) async {
    await tester.pumpWidget(_host(20));
    expect(
        find.textContaining('In jeder Reihe fehlt ein Apfel'), findsOneWidget);
    for (var col = 0; col < 6; col++) {
      expect(
          find.byKey(ValueKey('guided-marked-apple-0-$col')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('guided-marked-apple-1-0')), findsNothing);
  });

  testWidgets('the hint is announced and survives turning the field',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_host(23));
    expect(
        tester.getSemantics(_hint()),
        matchesSemantics(
            isLiveRegion: true,
            label: 'Ganz knapp! Zähle noch einmal in Schritten von 6.'));
    await tester.ensureVisible(find.text('Feld drehen'));
    await tester.tap(find.text('Feld drehen'));
    await tester.pump();
    expect(_hint(), findsOneWidget);
    semantics.dispose();
  });
}
