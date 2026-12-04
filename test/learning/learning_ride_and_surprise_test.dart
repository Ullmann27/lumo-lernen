import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/learning/learning_streak.dart';
import 'package:lumo_lernen/features/learning/widgets/lumo_learning_ride.dart';
import 'package:lumo_lernen/features/learning/widgets/lumo_round_surprise.dart';

void main() {
  group('LearningStreak', () {
    test('counts first-try right answers and celebrates 3, 5, 10, 15', () {
      final streak = LearningStreak();
      final milestones = <int>[];
      for (var i = 0; i < 15; i++) {
        final m = streak.answer(correct: true, firstTry: true);
        if (m != null) milestones.add(m);
      }
      expect(milestones, [3, 5, 10, 15]);
      expect(streak.count, 15);
    });

    test('a mistake or a right answer after a mistake starts again', () {
      final streak = LearningStreak();
      streak.answer(correct: true, firstTry: true);
      streak.answer(correct: true, firstTry: true);
      expect(streak.answer(correct: false, firstTry: true), isNull);
      expect(streak.count, 0);
      streak.answer(correct: true, firstTry: true);
      expect(streak.answer(correct: true, firstTry: false), isNull);
      expect(streak.count, 0);
    });
  });

  Future<void> pumpRide(WidgetTester tester, int step, int total,
      {int streak = 0}) async {
    await tester.binding.setSurfaceSize(const Size(400, 200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            child: LumoLearningRide(
                currentStep: step,
                totalSteps: total,
                streak: streak,
                reduceMotion: true),
          ),
        ),
      ),
    ));
  }

  testWidgets('the kart starts at the left and stands at the flag at the end',
      (tester) async {
    await pumpRide(tester, 1, 10);
    final kart = find.byKey(const ValueKey('learning-ride-kart'));
    final flag = find.byKey(const ValueKey('learning-ride-flag'));
    final startLeft = tester.getTopLeft(kart).dx;
    await pumpRide(tester, 10, 10);
    final endRight = tester.getTopRight(kart).dx;
    expect(endRight, greaterThan(startLeft + 150));
    expect(endRight, lessThanOrEqualTo(tester.getTopLeft(flag).dx + 1));
    await pumpRide(tester, 6, 10);
    final middle = tester.getCenter(kart).dx;
    expect(middle, greaterThan(startLeft + 60));
    expect(middle, lessThan(endRight - 60));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a single task and a turbo series draw without errors',
      (tester) async {
    await pumpRide(tester, 1, 1, streak: 5);
    expect(find.byKey(const ValueKey('learning-ride-kart')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the round surprise opens a fact or a riddle with its answer',
      (tester) async {
    for (var index = 0; index < LumoRoundSurprise.all.length; index++) {
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: LumoRoundSurprise(
                      key: ValueKey(index), index: index)))));
      expect(find.byKey(const ValueKey('round-surprise-text')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('round-surprise-open')));
      await tester.pump();
      final (_, text, answer) = LumoRoundSurprise.all[index];
      expect(find.text(text), findsOneWidget);
      if (answer == null) {
        expect(find.byKey(const ValueKey('round-surprise-solve')), findsNothing);
      } else {
        expect(find.text(answer), findsNothing,
            reason: 'the riddle does not give its answer away');
        await tester.tap(find.byKey(const ValueKey('round-surprise-solve')));
        await tester.pump();
        expect(find.text(answer), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    }
  });

  test('every surprise appears once and facts and riddles alternate', () {
    final texts = LumoRoundSurprise.all.map((e) => e.$2).toList();
    expect(texts.toSet().length, texts.length);
    expect(LumoRoundSurprise.all.length,
        LumoRoundSurprise.facts.length + LumoRoundSurprise.riddles.length);
    expect(LumoRoundSurprise.all[0].$3, isNull);
    expect(LumoRoundSurprise.all[1].$3, isNotNull);
  });
}
