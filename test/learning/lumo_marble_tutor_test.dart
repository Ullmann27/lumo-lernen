import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/learning/widgets/lumo_marble_plan.dart';
import 'package:lumo_lernen/features/learning/widgets/lumo_marble_tutor.dart';

void main() {
  test('every valid first-grade pair has three unique plausible choices', () {
    for (var a = -1; a <= 12; a++) {
      for (var b = -1; b <= 12; b++) {
        final plan = LumoMarblePlan.forAddition(a, b);
        final valid = a > 0 && b > 0 && a + b <= 10;
        expect(plan != null, valid);
        if (plan != null) {
          expect(plan.total, a + b);
          expect(plan.choices.toSet(), hasLength(3));
          expect(plan.choices, contains(a + b));
          expect(plan.choices.every((n) => n >= 1 && n <= 10), isTrue);
        }
      }
    }
  });

  testWidgets('Lumo and Tim guide 2 + 2 without revealing the answer early', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final plan = LumoMarblePlan.forAddition(2, 2)!;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LumoMarbleTutor(plan: plan, reduceMotion: true),
          ),
        ),
      ),
    );
    Future<void> tap(String key) async {
      final target = find.byKey(ValueKey(key));
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));
    }

    await tap('marble-tutor-open');
    expect(find.text('TIM'), findsNothing);
    await tap('marble-tutor-next');
    expect(find.text('TIM'), findsOneWidget);
    expect(find.text('2 + 2 = ?'), findsOneWidget);
    await tap('marble-tutor-next');
    await tap('marble-tutor-give');
    expect(find.byKey(const ValueKey('marble-tutor-answer-4')), findsNothing);
    await tap('marble-tutor-give');
    await tap('marble-tutor-answer-3');
    expect(find.text(plan.hint), findsOneWidget);
    expect(find.text('2 + 2 = 4'), findsNothing);
    await tap('marble-tutor-answer-4');
    expect(find.text(plan.solution), findsOneWidget);
    expect(find.text('2 + 2 = 4'), findsOneWidget);
    await tap('marble-tutor-restart');
    expect(find.text(plan.opening), findsOneWidget);
    await tap('marble-tutor-close');
    expect(find.text('Mit Lumo und Tim üben'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
