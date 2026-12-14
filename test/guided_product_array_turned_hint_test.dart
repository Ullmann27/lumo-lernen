import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/features/tutoring/guided_product_array.dart';

void main() {
  testWidgets('practice hint follows the anchor stripe when turning 4 × 6',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: GuidedProductArray(
            rows: 4,
            columns: 6,
            practice: true,
            reduceMotion: true,
          ),
        ),
      ),
    ));

    expect(find.text('4 Reihen mit je 6 Äpfeln'), findsOneWidget);
    expect(find.textContaining('Die blauen Reihen ergeben 2 × 6'),
        findsOneWidget);

    await tester.tap(find.text('Feld drehen'));
    await tester.pumpAndSettle();

    expect(find.text('6 Reihen mit je 4 Äpfeln'), findsOneWidget);
    expect(find.textContaining('Die blauen Spalten zeigen 6 Reihen mit je 2 Äpfeln'),
        findsOneWidget);
    expect(find.textContaining('goldenen Spalten'), findsOneWidget);
    expect(find.byType(AnimatedPositioned), findsNWidgets(24));
    expect(find.textContaining('Die blauen Reihen ergeben'), findsNothing);
  });
}
