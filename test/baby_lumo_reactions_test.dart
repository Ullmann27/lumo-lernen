import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/story/baby_lumo_reactions.dart';
import 'package:lumo_lernen/features/story/stellar_crystal_graph.dart';
import 'package:lumo_lernen/features/story/stellar_observatory_graph.dart';
import 'package:lumo_lernen/widgets/fox/lumo_animated_fox.dart';

void main() {
  test('every reaction uses an existing original fox expression', () {
    expect(BabyLumoReaction.values.length, 7);
    expect(BabyLumoReaction.greet.expression, LumoFoxExpression.greet);
    expect(BabyLumoReaction.listen.expression, LumoFoxExpression.idle);
    expect(BabyLumoReaction.think.expression, LumoFoxExpression.think);
    expect(BabyLumoReaction.explain.expression, LumoFoxExpression.explain);
    expect(BabyLumoReaction.encourage.expression, LumoFoxExpression.comfort);
    expect(BabyLumoReaction.rest.expression, LumoFoxExpression.idle);
    expect(BabyLumoReaction.cheer.expression, LumoFoxExpression.celebrate);
    final labels = BabyLumoReaction.values.map((r) => r.semanticsLabel).toSet();
    expect(labels.length, BabyLumoReaction.values.length);
  });

  test('#580 cue mapping is preserved exactly', () {
    const original = <String, LumoFoxExpression>{
      'welcome_wave': LumoFoxExpression.greet,
      'farewell': LumoFoxExpression.greet,
      'celebrate': LumoFoxExpression.celebrate,
      'encourage': LumoFoxExpression.comfort,
      'explain': LumoFoxExpression.explain,
      'point': LumoFoxExpression.explain,
      'listen': LumoFoxExpression.idle,
    };
    for (final entry in original.entries) {
      expect(babyLumoReactionForCue(entry.key).expression, entry.value,
          reason: entry.key);
    }
    expect(babyLumoReactionForCue('unbekannt'), BabyLumoReaction.rest);
    expect(babyLumoReactionForCue('think'), BabyLumoReaction.think);
  });

  test('every cue used by a mission graph is known', () {
    for (final mission in stellarMissions) {
      for (final grade in [2, 3, 4]) {
        for (final node in mission.nodesForGrade(grade).values) {
          final known = {
            'welcome_wave', 'farewell', 'celebrate', 'encourage',
            'explain', 'point', 'listen', 'think',
          };
          expect(known, contains(node.motionCue),
              reason: '${mission.id}/$grade/${node.title}');
        }
      }
    }
  });

  test('event transitions comfort on mistakes and cheer only on success', () {
    for (final current in BabyLumoReaction.values) {
      expect(babyLumoNextReaction(current, BabyLumoEvent.answerIncorrect),
          BabyLumoReaction.encourage);
      expect(babyLumoNextReaction(current, BabyLumoEvent.hintShown),
          BabyLumoReaction.encourage);
      expect(babyLumoNextReaction(current, BabyLumoEvent.answerCorrect),
          BabyLumoReaction.cheer);
      expect(babyLumoNextReaction(current, BabyLumoEvent.childInteracting),
          BabyLumoReaction.listen);
      expect(babyLumoNextReaction(current, BabyLumoEvent.answerSubmitted),
          BabyLumoReaction.think);
      expect(babyLumoNextReaction(current, BabyLumoEvent.paused),
          BabyLumoReaction.rest);
      for (final event in BabyLumoEvent.values) {
        if (event == BabyLumoEvent.answerCorrect) continue;
        expect(babyLumoNextReaction(current, event),
            isNot(BabyLumoReaction.cheer), reason: '$current/$event');
      }
    }
    expect(babyLumoNextReaction(BabyLumoReaction.cheer, BabyLumoEvent.idleTimeout),
        BabyLumoReaction.rest);
    expect(babyLumoNextReaction(BabyLumoReaction.explain, BabyLumoEvent.idleTimeout),
        BabyLumoReaction.explain);
  });

  test('controller does not notify for an unchanged reaction', () {
    final controller = BabyLumoReactionController();
    var notifications = 0;
    controller.addListener(() => notifications++);
    controller.report(BabyLumoEvent.missionStarted);
    expect(notifications, 0);
    controller.report(BabyLumoEvent.taskShown);
    controller.report(BabyLumoEvent.taskShown);
    expect(notifications, 1);
    expect(controller.value, BabyLumoReaction.explain);
    controller.dispose();
  });

  testWidgets('avatar keeps voice off, mouth closed and labels the state',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: BabyLumoReactionAvatar(
            foxKey: ValueKey('baby'),
            reaction: BabyLumoReaction.encourage,
            reducedMotion: true,
          ),
        ),
      ),
    ));
    final fox = tester.widget<LumoAnimatedFox>(find.byKey(const ValueKey('baby')));
    expect(fox.voiceEnabled, isFalse);
    expect(fox.mouthOverride, 0.0);
    expect(fox.reducedMotion, isTrue);
    expect(fox.moving, isFalse);
    expect(fox.expression, LumoFoxExpression.comfort);
    expect(find.bySemanticsLabel('Baby Lumo ermutigt dich'), findsOneWidget);
    expect(find.byType(LumoAnimatedFox), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  test('original mission object still drives the #580 session', () {
    final s = StellarCrystalSession();
    expect(s.mission.id, 'sternenkristalle');
    expect(s.nodeId, 'welcome');
  });
}
