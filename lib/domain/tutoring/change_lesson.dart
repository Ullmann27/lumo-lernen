import '../learning/whole_arithmetic.dart';
import 'principle_lesson.dart';

class ChangeLesson implements PrincipleLesson {
  const ChangeLesson._(this.start, this.amount, this.minus);
  final int start, amount;
  final bool minus;
  static ChangeLesson? read(String prompt, String answer) {
    final a = WholeArithmetic.parse(prompt, expected: answer);
    if (a == null ||
        !a.isAddOrSubtract ||
        !a.inPrimaryHundred ||
        a.left > 20 ||
        a.result > 20) {
      return null;
    }
    return ChangeLesson._(
        a.left, a.right, a.operation == WholeOperation.subtraction);
  }

  int get result => minus ? start - amount : start + amount;
  @override
  String get topic => minus ? 'Wegnehmen' : 'Dazulegen';
  @override
  String get expression => '$start ${minus ? "−" : "+"} $amount';
  @override
  ChangeLesson get example {
    final delta = amount == 0 ? 0 : 2;
    final initial = minus ? 6 : 3;
    final candidate = ChangeLesson._(initial, delta, minus);
    return result == candidate.result
        ? ChangeLesson._(initial + 1, delta, minus)
        : candidate;
  }

  @override
  String line(int step) => switch (step) {
        0 => 'Wir beginnen mit $start Kugeln. Schau auf die blauen Kugeln.',
        1 => amount == 0
            ? 'Die zweite Zahl ist null. Die Menge bleibt gleich.'
            : minus
                ? 'Minus heißt hier wegnehmen. Ich nehme $amount Kugeln weg.'
                : 'Plus heißt hier dazulegen. Ich lege $amount Kugeln dazu.',
        _ =>
          'Zähle die Kugeln im Feld. $start ${minus ? "minus" : "plus"} $amount ist $result.',
      };
  @override
  String ask(int step) => step == 0
      ? 'Jetzt du! Schau auf das Zeichen. Was machen wir bei dieser Rechnung?'
      : 'Mit $start fangen wir an. Wie viele sollst du ${minus ? "wegnehmen" : "dazulegen"}?';
  @override
  int target(int step) => step == 0 ? (minus ? 1 : 0) : amount;
  @override
  List<int> choices(int step) => step == 0
      ? [0, 1]
      : (<int>{start, amount, if (amount > 0) amount - 1, if (amount < 20) amount + 1}
          .toList()
        ..sort());
  @override
  String label(int step, int choice) =>
      step == 0 ? (choice == 0 ? 'Dazulegen' : 'Wegnehmen') : '$choice';
  @override
  String repair(int step, int choice, int attempts) {
    if (step == 0) {
      return minus
          ? 'Der einzelne Strich ist ein Minus. Wir nehmen etwas weg.'
          : 'Das Kreuz ist ein Plus. Es kommt etwas dazu.';
    }
    if (attempts > 1) {
      return 'Die zweite Zahl ist $amount. Schau, was mit den goldenen Kugeln passiert.';
    }
    return choice == start
        ? 'Das ist die Startmenge. Schau auf die Zahl nach dem Zeichen.'
        : 'Schau auf die zweite Zahl. Sie sagt, um wie viel sich die Menge ändert.';
  }

  @override
  String get handoff =>
      'Zähle jetzt nur die Kugeln im Feld. Trag dein Ergebnis bei deiner Aufgabe ein.';
}
