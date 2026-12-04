import '../learning/whole_arithmetic.dart';
import 'principle_lesson.dart';

/// One moving ten-frame. Full tens outside the frame stay visible as a label.
/// No grades or persistent profile here. The original exercise owns assessment.
class BridgeRehearsal implements PrincipleLesson {
  @override
  String get topic => 'Über den Zehner';
  @override
  int target(int step) => step == 0 ? first : rest;
  @override
  List<int> choices(int step) => List.generate(amount, (i) => i + 1);
  @override
  String label(int step, int choice) => '$choice';
  @override
  String get handoff =>
      'Das passt! Du hast $amount in $first und $rest zerlegt. Rechne jetzt $ten ${minus ? "minus" : "plus"} $rest. Trag dein Ergebnis bei deiner Aufgabe ein.';
  const BridgeRehearsal._(this.start, this.amount, this.minus);
  final int start, amount;
  final bool minus;

  static BridgeRehearsal? read(String prompt, String expected) {
    final a = WholeArithmetic.parse(prompt, expected: expected);
    if (a == null ||
        !a.isAddOrSubtract ||
        !a.inPrimaryHundred ||
        a.right > 9 ||
        a.left % 10 == 0) {
      return null;
    }
    final b = BridgeRehearsal._(
      a.left,
      a.right,
      a.operation == WholeOperation.subtraction,
    );
    return b.rest > 0 ? b : null;
  }

  int get base => start - start % 10;
  int get first => minus ? start % 10 : 10 - start % 10;
  int get rest => amount - first;
  int get ten => minus ? base : base + 10;
  int get result => minus ? start - amount : start + amount;
  String get sign => minus ? '−' : '+';
  @override
  String get expression => '$start $sign $amount';

  // Prefer a different gap as well as a different result. Keep the same
  // operation and decade, including at the edges of the hundred chart.
  @override
  BridgeRehearsal get example {
    for (final delta in [-1, 1, -2, 2]) {
      final candidate = read(
        '${start + delta} $sign $amount',
        '${result + delta}',
      );
      if (candidate != null && candidate.ten == ten) return candidate;
    }
    // Only one possible starting digit for a crossing with amount two.
    return BridgeRehearsal._(start, amount + 1, minus);
  }

  @override
  String line(int phase) => switch (phase) {
        0 =>
          'Ich zeige dir eine ähnliche Aufgabe. Wir starten bei $start und rechnen ${minus ? "minus" : "plus"} $amount. Unser Zwischenstopp ist $ten.',
        1 => minus
            ? 'Ich nehme zuerst $first weg. Jetzt bin ich bei $ten.'
            : 'Ich lege zuerst $first dazu. Jetzt ist der Zehner voll. Das sind $ten.',
        _ =>
          'Von $amount habe ich schon $first benutzt. Es bleiben $rest. $ten ${minus ? "minus" : "plus"} $rest ist $result.',
      };

  @override
  String ask(int phase) => phase == 0
      ? 'Jetzt du! Wie viele musst du ${minus ? "wegnehmen" : "dazulegen"}, um von $start auf $ten zu kommen?'
      : 'Du bist bei $ten. Von $amount hast du schon $first benutzt. Wie viele bleiben für den zweiten Schritt?';

  @override
  String repair(int phase, int n, int attempts) {
    final target = phase == 0 ? first : rest;
    final clue = phase == 0
        ? (minus
            ? 'Zähle die markierten Kugeln über $ten.'
            : 'Zähle die markierten freien Plätze bis $ten.')
        : 'Zähle die übrigen markierten Kugeln im Vorrat.';
    final why = phase == 1 && n == amount
        ? 'Das ist die ganze Menge. Den ersten Teil hast du schon benutzt.'
        : phase == 1 && n == first
            ? 'Das war der erste Teil. Jetzt suchen wir den Rest.'
            : phase == 0 && n == amount
                ? 'Damit gehst du schon über den Zwischenstopp hinaus.'
                : phase == 0
                    ? 'Mit $n wärst du bei ${minus ? start - n : start + n}. Unser Zwischenstopp ist $ten.'
                    : 'Prüfe beide Teile. $first und $n zusammen sind ${first + n}. Wir brauchen $amount.';
    return attempts < 2
        ? '$why $clue'
        : '$clue Zähl mit mir. ${List.generate(target, (i) => i + 1).join(", ")}. Probiere es noch einmal.';
  }
}
