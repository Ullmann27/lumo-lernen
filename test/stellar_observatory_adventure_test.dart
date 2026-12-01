import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/story/stellar_crystal_adventure.dart';
import 'package:lumo_lernen/features/story/stellar_observatory_graph.dart';
import 'package:lumo_lernen/widgets/fox/lumo_animated_fox.dart';

void main() {
  // Approximate Galaxy Z Fold7 logical sizes (cover / inner screen). This is a
  // layout smoke test, not a device or 60-FPS measurement.
  for (final size in const [Size(412, 960), Size(840, 900)]) {
    testWidgets('observatory mission plays with Baby-LUMO reactions at $size',
        (tester) async {
      final semantics = tester.ensureSemantics();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const MaterialApp(
        home: LumoStellarCrystalAdventure(
            grade: 3, mission: stellarObservatoryMission),
      ));
      Future<void> tap(String text) async {
        final button = find.text(text);
        expect(button, findsOneWidget, reason: text);
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      // Aufgaben-Reaktionen folgen erst nach onRevealed (LumoTaskReveal, 300 ms).
      await tester.pump(const Duration(milliseconds: 300));
      }
      LumoAnimatedFox fox() => tester.widget<LumoAnimatedFox>(
          find.byKey(const ValueKey('stellar-original-baby-lumo')));
      expect(find.text('Das Sternenobservatorium'), findsWidgets);
      expect(find.text('STERNENOBSERVATORIUM · 3. KLASSE'), findsOneWidget);
      expect(fox().expression, LumoFoxExpression.greet);
      expect(find.bySemanticsLabel('Baby Lumo winkt dir zu'), findsOneWidget);
      await tap('Ins Observatorium');
      expect(fox().expression, LumoFoxExpression.explain);
      await tap('32');
      expect(fox().expression, LumoFoxExpression.comfort);
      expect(find.bySemanticsLabel('Baby Lumo ermutigt dich'), findsOneWidget);
      await tap('Noch einmal versuchen');
      await tap('35');
      expect(fox().expression, LumoFoxExpression.celebrate);
      expect(find.text('Kristalle: 1 von 3'), findsOneWidget);
      await tap('Weiter zur Kuppel');
      await tap('Uhr der Sterne');
      await tap('Um 19:20 Uhr');
      await tap('Zum Himmelstor');
      expect(fox().expression, LumoFoxExpression.think);
      await tap('Den Jupiter');
      await tap('Mission abschließen');
      expect(find.text('Alle drei Kristalle leuchten!'), findsOneWidget);
      expect(find.byType(LumoAnimatedFox), findsOneWidget);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }
}
