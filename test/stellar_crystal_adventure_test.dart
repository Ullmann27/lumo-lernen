import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/story/stellar_crystal_adventure.dart';
import 'package:lumo_lernen/widgets/fox/lumo_animated_fox.dart';

void main() {
  testWidgets('fourth grade is rendered and respects reduced motion', (tester) async {
    tester.view.physicalSize = const Size(690, 829);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child!,
      ),
      home: const LumoStellarCrystalAdventure(grade: 4),
    ));
    expect(find.text('STERNENINSEL · 4. KLASSE'), findsOneWidget);
    final fox = tester.widget<LumoAnimatedFox>(find.byKey(
      const ValueKey('stellar-original-baby-lumo')));
    expect(fox.reducedMotion, isTrue);
    final start = find.text('Zum Portal');
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pump();
    expect(find.text('2 223 Sterne'), findsOneWidget);
    expect(find.text('25 Sterne'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('quest screen can answer, receive a targeted hint and restart', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(
      home: LumoStellarCrystalAdventure(),
    ));
    Future<void> tap(String text) async {
      final button = find.text(text);
      expect(button, findsOneWidget);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // Aufgaben-Reaktionen folgen erst nach onRevealed (LumoTaskReveal, 300 ms).
      await tester.pump(const Duration(milliseconds: 300));
    }
    LumoAnimatedFox fox() => tester.widget<LumoAnimatedFox>(find.byKey(
      const ValueKey('stellar-original-baby-lumo')));
    expect(fox().expression, LumoFoxExpression.greet);
    expect(fox().voiceEnabled, isFalse);
    expect(fox().mouthOverride, 0.0);
    await tap('Zum Portal');
    expect(fox().expression, LumoFoxExpression.explain);
    await tap('24 Sterne');
    expect(find.text('Ein Schritt bis 20'), findsOneWidget);
    await tap('Noch einmal versuchen');
    await tap('25 Sterne');
    expect(find.text('Kristalle: 1 von 3'), findsOneWidget);
    expect(fox().expression, LumoFoxExpression.celebrate);
    await tap('Abenteuer neu starten');
    expect(find.text('Das Tor der Sterneninsel'), findsOneWidget);
    expect(find.text('Kristalle: 0 von 3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
