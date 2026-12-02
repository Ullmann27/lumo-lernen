import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/story/baby_lumo_reactions.dart';
import 'package:lumo_lernen/features/story/stellar_crystal_adventure.dart';
import 'package:lumo_lernen/features/story/stellar_observatory_graph.dart';
import 'package:lumo_lernen/widgets/design/lumo_task_motion.dart';
import 'package:lumo_lernen/widgets/fox/lumo_animated_fox.dart';

/// Anbindung Baby-LUMO ↔ Bot A `onRevealed` (#592): Aufgaben-Reaktionen erst
/// nach „Aufgabe fertig eingeblendet“, Rückmeldungen sofort.
void main() {
  test('controller: task cues wait for reveal, feedback is immediate', () {
    final c = BabyLumoReactionController();
    var notifications = 0;
    c.addListener(() => notifications++);
    for (final cue in ['explain', 'point', 'listen', 'think']) {
      expect(babyLumoCueWaitsForReveal(cue), isTrue);
    }
    c.enterCue('explain');
    expect(c.value, BabyLumoReaction.greet);
    expect(notifications, 0);
    c.taskRevealed('explain');
    expect(c.value, BabyLumoReaction.explain);
    c.enterCue('encourage');
    expect(c.value, BabyLumoReaction.encourage);
    c.taskRevealed('encourage');
    expect(c.value, BabyLumoReaction.encourage);
    c.enterCue('celebrate');
    expect(c.value, BabyLumoReaction.cheer);
    c.enterCue('listen');
    c.taskRevealed('listen');
    expect(c.value, BabyLumoReaction.listen);
    c.enterCue('think');
    c.taskRevealed('think');
    expect(c.value, BabyLumoReaction.think);
    c.enterCue('farewell');
    expect(c.value, BabyLumoReaction.greet);
    c.dispose();
  });

  Future<void> open(WidgetTester tester, Widget home, {bool reduced = false}) async {
    tester.view.physicalSize = const Size(412, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: child!,
      ),
      home: home,
    ));
  }

  LumoFoxExpression fox(WidgetTester tester) => tester
      .widget<LumoAnimatedFox>(find.byKey(const ValueKey('stellar-original-baby-lumo')))
      .expression;

  Future<void> tapOnly(WidgetTester tester, String text) async {
    final button = find.text(text);
    expect(button, findsOneWidget, reason: text);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
  }

  testWidgets('greets until the task has flown in, then explains', (tester) async {
    await open(tester, const LumoStellarCrystalAdventure());
    expect(fox(tester), LumoFoxExpression.greet);
    final reveal = tester.widget<LumoTaskReveal>(
        find.byKey(const ValueKey('stellar-task-reveal')));
    expect(reveal.onRevealed, isNotNull);
    await tapOnly(tester, 'Zum Portal');
    // Inhalt ist noch in Bewegung: Baby-LUMO bewegt sich nicht gleichzeitig.
    expect(fox(tester), LumoFoxExpression.greet);
    await tester.pump(const Duration(milliseconds: 150));
    expect(fox(tester), LumoFoxExpression.greet);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 50));
    expect(fox(tester), LumoFoxExpression.explain);
    expect(find.bySemanticsLabel('Baby Lumo zeigt dir die Aufgabe'), findsOneWidget);

    // Fehler: Ermutigung sofort, ohne auf eine Bewegung zu warten.
    await tapOnly(tester, '24 Sterne');
    expect(fox(tester), LumoFoxExpression.comfort);
    await tester.pump(const Duration(milliseconds: 600));
    expect(fox(tester), LumoFoxExpression.comfort);

    // Zurück zur Aufgabe: Ermutigung bleibt, bis die Aufgabe steht.
    await tapOnly(tester, 'Noch einmal versuchen');
    expect(fox(tester), LumoFoxExpression.comfort);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 50));
    expect(fox(tester), LumoFoxExpression.explain);

    // Richtige Antwort: Jubel sofort.
    await tapOnly(tester, '25 Sterne');
    expect(fox(tester), LumoFoxExpression.celebrate);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a stale reveal of a left task does not override feedback', (tester) async {
    await open(tester, const LumoStellarCrystalAdventure());
    await tapOnly(tester, 'Zum Portal');
    // Antwort noch während der Einblendung (Eingaben werden nie blockiert).
    await tester.pump(const Duration(milliseconds: 100));
    await tapOnly(tester, '24 Sterne');
    expect(find.text('Ein Schritt bis 20'), findsOneWidget);
    expect(fox(tester), LumoFoxExpression.comfort);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 50));
    expect(fox(tester), LumoFoxExpression.comfort);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion switches right after the first frame', (tester) async {
    await open(tester, const LumoStellarCrystalAdventure(), reduced: true);
    await tapOnly(tester, 'Zum Portal');
    await tester.pump();
    expect(fox(tester), LumoFoxExpression.explain);
    expect(tester.widget<LumoAnimatedFox>(
        find.byKey(const ValueKey('stellar-original-baby-lumo'))).reducedMotion, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reading listens and logic thinks after reveal', (tester) async {
    await open(tester, const LumoStellarCrystalAdventure(
        mission: stellarObservatoryMission), reduced: true);
    for (final label in ['Ins Observatorium', '15', 'Weiter zur Kuppel',
        'Fernrohr der Formen', 'Ein Quadrat', 'Zum Himmelstor']) {
      await tapOnly(tester, label);
      await tester.pump();
    }
    expect(fox(tester), LumoFoxExpression.think);
    expect(find.bySemanticsLabel('Baby Lumo denkt mit dir nach'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await open(tester, const LumoStellarCrystalAdventure(), reduced: true);
    for (final label in ['Zum Portal', '25 Sterne', 'Weiter zum Wegweiser',
        'Wald der Geschichten']) {
      await tapOnly(tester, label);
      await tester.pump();
    }
    expect(fox(tester), LumoFoxExpression.idle);
    expect(find.bySemanticsLabel('Baby Lumo hört dir zu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
