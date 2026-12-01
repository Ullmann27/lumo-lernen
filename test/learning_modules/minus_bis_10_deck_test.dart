import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/learning_modules/minus_bis_10/minus_bis_10_deck.dart';

void main() {
  test('each real thirty-task deck has unique valid operands and zero cases in every round', () {
    for (var seed = 0; seed < 128; seed++) {
      final tasks = MinusBis10Deck.round(math.Random(seed));
      expect(tasks, hasLength(30));
      expect(tasks.toSet(), hasLength(30));
      for (final (a, b) in tasks) {
        expect(a, inInclusiveRange(0, 10));
        expect(b, inInclusiveRange(0, a));
      }
      for (var r = 0; r < 3; r++) {
        final round = tasks.sublist(r * 10, (r + 1) * 10);
        expect(round.any((p) => p.$1 > 0 && p.$1 == p.$2), isTrue);
        expect(round.any((p) => p.$2 == 0), isTrue);
        expect(round.where((p) => p.$2 > 0 && p.$2 < p.$1), hasLength(8));
      }
    }
  });

  test('four distinct bounded answers for every result including zero and ten', () {
    for (var result = 0; result <= 10; result++) {
      for (var seed = 0; seed < 128; seed++) {
        final choices = MinusBis10Deck.answers(result, math.Random(seed));
        expect(choices, hasLength(4));
        expect(choices.toSet(), hasLength(4));
        expect(choices, contains(result));
        expect(choices, everyElement(inInclusiveRange(0, 10)));
        expect(choices.every((n) => (n - result).abs() <= 3), isTrue);
      }
    }
    expect(() => MinusBis10Deck.answers(-1, math.Random(0)), throwsRangeError);
    expect(() => MinusBis10Deck.answers(11, math.Random(0)), throwsRangeError);
  });
}
