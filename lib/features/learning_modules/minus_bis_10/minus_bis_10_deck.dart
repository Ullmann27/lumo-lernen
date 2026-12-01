import 'dart:math' as math;

/// Builds three distinct ten-task rounds. Every round practises both
/// subtracting nothing and taking everything away, not just positive remainders.
class MinusBis10Deck {
  MinusBis10Deck._();

  static List<(int, int)> round(math.Random random) {
    final positive = <(int, int)>[
      for (var a = 2; a <= 10; a++)
        for (var b = 1; b < a; b++) (a, b),
    ]..shuffle(random);
    final takeAll = <(int, int)>[
      for (var a = 1; a <= 10; a++) (a, a),
    ]..shuffle(random);
    final takeNothing = <(int, int)>[
      for (var a = 0; a <= 10; a++) (a, 0),
    ]..shuffle(random);
    return List.unmodifiable([
      for (var r = 0; r < 3; r++)
        ...(<(int, int)>[
          takeAll[r],
          takeNothing[r],
          ...positive.sublist(r * 8, (r + 1) * 8),
        ]..shuffle(random)),
    ]);
  }

  /// A bounded selection with three distinct plausible wrong answers.
  /// At 0 and 10 the old +/-2 rejection loop could not terminate.
  static List<int> answers(int correct, math.Random random) {
    if (correct < 0 || correct > 10) {
      throw RangeError.range(correct, 0, 10, 'correct');
    }
    final nearby = <int>[
      for (var n = 0; n <= 10; n++)
        if (n != correct && (n - correct).abs() <= 3) n,
    ]..shuffle(random);
    return <int>[correct, ...nearby.take(3)]..shuffle(random);
  }
}
