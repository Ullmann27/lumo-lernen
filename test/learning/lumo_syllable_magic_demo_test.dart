import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/learning/lab/lumo_syllable_magic_demo.dart';

void main() {
  testWidgets('a calm example has the exact syllables and no flashing',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: LumoSyllableMagicDemo(
      word: 'Banane',
      parts: ['Ba', 'na', 'ne'],
      reduced: true,
    ))));
    final button = find.byKey(const ValueKey('syllable-magic-show'));
    final result = find.byKey(const ValueKey('syllable-magic-example'));
    expect(result, findsNothing);
    expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
    await tester.tap(button);
    await tester.pump();
    expect(tester.widget<Semantics>(result).properties.label,
        'Silben: Ba, na, ne');
    expect(find.text('Lumos Beispiel: Banane'), findsOneWidget);
    expect(find.text('Beispiel wiederholen'), findsOneWidget);
  });

  testWidgets('the wand starts with a word and ends showing its real syllables',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: LumoSyllableMagicDemo(
      word: 'Sonne',
      parts: ['Son', 'ne'],
      reduced: false,
    ))));
    await tester.tap(find.byKey(const ValueKey('syllable-magic-show')));
    await tester.pump();
    final result = find.byKey(const ValueKey('syllable-magic-example'));
    expect(tester.widget<Semantics>(result).properties.label, 'Sonne');
    await tester.pump(const Duration(milliseconds: 900));
    expect(
        tester.widget<Semantics>(result).properties.label, 'Silben: Son, ne');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Son'), findsOneWidget);
    expect(find.text('ne'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
