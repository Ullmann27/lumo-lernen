import '../learning/whole_arithmetic.dart';
import 'principle_lesson.dart';

class GroupLesson implements PrincipleLesson {
  const GroupLesson._(this.rows, this.width, this.divide, this.previous);
  final int rows, width;
  final bool divide;
  final int? previous;

  static GroupLesson? read(String prompt, String answer, {int? previous}) {
    final a = WholeArithmetic.parse(prompt, expected: answer);
    if (a == null || a.isAddOrSubtract) return null;
    final divide = a.operation == WholeOperation.division;
    final r = divide ? a.right : a.left, w = divide ? a.result : a.right;
    if (r < 1 || w < 1 || r > 10 || w > 10) return null;
    return GroupLesson._(r, w, divide, previous);
  }

  int get total => rows * width;
  @override
  String get topic =>
      divide ? 'Gerecht aufteilen' : 'Malnehmen mit gleichen Gruppen';
  @override
  String get expression => divide ? '$total : $rows' : '$rows × $width';
  @override
  GroupLesson get example {
    if (divide) return GroupLesson._(rows, width == 3 ? 2 : 3, true, null);
    // The demo builds one and two rows before three. For those first
    // two exercises use a different table so no demo subtotal solves it.
    if (rows <= 2) {
      final other = [4, 3, 5, 2, 6].firstWhere((w) =>
          w != width && ![w, 2 * w, 3 * w].contains(total));
      return GroupLesson._(3, other, false, null);
    }
    return GroupLesson._(rows == 3 ? 2 : 3, width, false, null);
  }

  int get anchor => rows > 5
      ? 5
      : rows > 2
          ? rows - 1
          : 1;
  int shown(int step) => step == 0
      ? 1
      : step == 1
          ? 2
          : rows;
  String sum(int n) => List.filled(n, '$width').join(' + ');
  @override
  String line(int step) {
    if (divide) {
      return [
        'Ich verteile $total Kugeln gerecht auf $rows Teller.',
        'In jeder Runde bekommt jeder Teller genau eine Kugel. Schau, wie sie sich füllen.',
        'Jetzt ist der Vorrat leer. Auf jedem Teller liegen $width Kugeln. $total geteilt durch $rows ist $width.',
      ][step];
    }
    if (step == 0) {
      return 'Eine Reihe mit $width ${width == 1 ? "Kugel" : "Kugeln"}. Einmal $width ist $width.';
    }
    if (step == 1) {
      return 'Noch eine gleiche Reihe. $width plus $width ist ${2 * width}. Das ist zweimal $width.';
    }
    if (rows == 2) {
      return 'Siehst du die beiden Reihen? Zweimal $width ist dasselbe wie $width plus $width. Zusammen sind es $total.';
    }
    return 'Jetzt kommt noch eine Reihe dazu. Zweimal $width waren ${2 * width}. Noch $width dazu ergibt $total. Das ist dreimal $width.';
  }

  @override
  String ask(int step) {
    if (divide) {
      return step == 0
          ? 'Jetzt du! Auf wie viele Teller verteilst du $total Kugeln?'
          : 'Jeder Teller bekommt eine Kugel. Wie viele Kugeln brauchst du für eine ganze Runde?';
    }
    if (step == 0) {
      final clue = previous == rows + width && previous != total
          ? 'Vielleicht hast du die beiden Zahlen addiert. Bei mal legen wir gleich große Reihen. '
          : previous == total - width
              ? 'Schau, ob du auch die letzte Reihe mitgezählt hast. '
              : '';
      return 'Jetzt du! ${clue}Wie viele Reihen brauchst du für $rows mal $width?';
    }
    if (rows <= 2) return 'Wie viele Kugeln gehören in jede einzelne Reihe?';
    return 'Wir nehmen die ersten $anchor Reihen als Hilfe. Wie viele Kugeln sind das zusammen?';
  }

  @override
  int target(int step) => step == 0 || divide ? rows : anchor * width;
  @override
  List<int> choices(int step) {
    final n = target(step);
    final values = <int>{
      n,
      n + 1,
      if (n > 1) n - 1,
      if (step == 0) width,
      if (step == 1 && !divide) width,
      if (n > width) n - width,
      n + width
    };
    return values.where((x) => x > 0 && x <= 100).toList()..sort();
  }

  @override
  String label(int step, int choice) => '$choice';
  @override
  String repair(int step, int choice, int attempts) {
    if (divide) {
      if (step == 0) {
        return 'Die zweite Zahl sagt, auf wie viele Teller wir verteilen. Zähle die markierten Teller.';
      }
      return 'Gehe einmal reihum. Jeder Teller bekommt genau eine Kugel. Zähle nur die Kugeln dieser Runde.';
    }
    if (step == 0) {
      return choice == width
          ? 'Das ist die Anzahl in einer Reihe. Zähle die Reihen von oben nach unten.'
          : 'Zähle jede markierte Reihe genau einmal, von oben nach unten.';
    }
    if (rows <= 2) {
      return 'Schau nur auf die erste Reihe. Zähle die Kugeln von links nach rechts.';
    }
    if (attempts > 1) {
      return 'Zähle in Sprüngen mit mir. ${List.generate(anchor, (i) => (i + 1) * width).join(", ")}. Wo landest du?';
    }
    return choice == width
        ? 'Das ist eine Reihe. Wir brauchen die ersten $anchor Reihen zusammen.'
        : 'Zähle nur die goldenen Reihen. Pro Reihe kommen $width dazu.';
  }

  @override
  String get handoff {
    if (divide) {
      return 'Jetzt verteile den Rest genauso. Wie viele Kugeln liegen am Ende auf einem Teller? Trag das Ergebnis bei deiner Aufgabe ein.';
    }
    if (rows == 1) {
      return 'Du hast eine Reihe. Wie viele Kugeln sind es insgesamt?';
    }
    if (rows == 2) {
      return 'Addiere beide Reihen. Wie viel ist $width plus $width?';
    }
    final left = rows - anchor;
    return 'Richtig! Die ersten $anchor Reihen sind ${anchor * width}. ${left == 1 ? "Eine Reihe kommt" : "$left Reihen kommen"} noch dazu. Rechne von dort weiter und trag das Ergebnis ein.';
  }
}
