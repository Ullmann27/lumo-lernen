import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/story/baby_lumo_reactions.dart';
import 'package:lumo_lernen/features/story/stellar_crystal_adventure.dart';
import 'package:lumo_lernen/features/story/stellar_crystal_graph.dart';
import 'package:lumo_lernen/features/story/stellar_observatory_graph.dart';
import 'package:lumo_lernen/widgets/fox/lumo_animated_fox.dart';

/// Regression (QA Lumo C @5367f909): Jede Fehlerhilfe nach einer falschen
/// Antwort muss Baby-LUMO ermutigen lassen – auch wenn der Graph-Cue des
/// Hilfeknotens `explain` ist (z. B. first_hint_b, shape_hint2, time_hint2,
/// final_hint_b) und auch nach `onRevealed`.
void main() {
  /// Kürzester Weg (Antwort-Labels) vom Start zum Knoten [target].
  List<String> pathTo(Map<String, StellarNode> nodes, String start, String target) {
    final prev = <String, (String, String)>{};
    final queue = <String>[start];
    final seen = <String>{start};
    while (queue.isNotEmpty) {
      final id = queue.removeAt(0);
      if (id == target) break;
      for (final c in nodes[id]!.choices) {
        if (seen.add(c.target)) {
          prev[c.target] = (id, c.label);
          queue.add(c.target);
        }
      }
    }
    final labels = <String>[];
    var at = target;
    while (at != start) {
      final (from, label) = prev[at]!;
      labels.insert(0, label);
      at = from;
    }
    return labels;
  }

  /// (Frage, falsche Antwort, Hilfeknoten) für jede Antwort, die zu keinem
  /// Kristall führt, obwohl eine Nachbarantwort einen Kristall bringt.
  List<(String, String, String)> errorHelps(Map<String, StellarNode> nodes) => [
        for (final e in nodes.entries)
          if (e.value.choices.any((c) => nodes[c.target]!.rewardSlot > 0))
            for (final c in e.value.choices)
              if (nodes[c.target]!.rewardSlot == 0) (e.key, c.label, c.target),
      ];

  Future<void> pumpScreen(WidgetTester tester, StellarMission mission, int grade,
      {required bool reduced}) async {
    tester.view.physicalSize = const Size(412, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      key: UniqueKey(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
        child: child!,
      ),
      home: LumoStellarCrystalAdventure(grade: grade, mission: mission),
    ));
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final button = find.text(label);
    expect(button, findsOneWidget, reason: label);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    // Nach Ende der Einblendung (LumoTaskReveal 300 ms) bzw. erstem Frame.
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 50));
  }

  LumoFoxExpression fox(WidgetTester tester) => tester
      .widget<LumoAnimatedFox>(find.byKey(const ValueKey('stellar-original-baby-lumo')))
      .expression;

  test('QA nodes are error helps with an explain cue', () {
    final ids = errorHelps(stellarObservatoryNodes).map((e) => e.$3).toSet();
    for (final id in ['first_hint_b', 'shape_hint2', 'time_hint2', 'final_hint_b']) {
      expect(ids, contains(id));
      expect(stellarObservatoryNodes[id]!.motionCue, 'explain');
    }
  });

  for (final mission in stellarMissions) {
    for (final grade in [2, 3, 4]) {
      testWidgets('${mission.id} grade $grade: every error help encourages', (tester) async {
        final nodes = mission.nodesForGrade(grade);
        final helps = errorHelps(nodes);
        expect(helps.length, 8);
        for (final (question, wrong, help) in helps) {
          await pumpScreen(tester, mission, grade, reduced: true);
          for (final label in pathTo(nodes, mission.startId, question)) {
            await tap(tester, label);
          }
          await tap(tester, wrong);
          expect(find.text(nodes[help]!.title), findsOneWidget);
          expect(fox(tester), LumoFoxExpression.comfort,
              reason: '${mission.id}/$grade/$help');
          expect(find.bySemanticsLabel('Baby Lumo ermutigt dich'), findsOneWidget,
              reason: '${mission.id}/$grade/$help');
          // Zurück zur Aufgabe: wieder deren Reaktion, Fehlerzustand verfällt.
          await tap(tester, nodes[help]!.choices.single.label);
          expect(fox(tester),
              babyLumoReactionForCue(nodes[question]!.motionCue).expression,
              reason: '${mission.id}/$grade/$question');
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('with full motion the error help stays encouraging after onRevealed',
      (tester) async {
    await pumpScreen(tester, stellarObservatoryMission, 2, reduced: false);
    await tap(tester, 'Ins Observatorium');
    expect(fox(tester), LumoFoxExpression.explain);
    final button = find.text('18');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    expect(find.text('Ein Stern zu weit'), findsOneWidget);
    expect(fox(tester), LumoFoxExpression.comfort);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 50));
    expect(fox(tester), LumoFoxExpression.comfort);
    expect(tester.takeException(), isNull);
  });
}
