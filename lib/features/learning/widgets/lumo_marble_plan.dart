/// Captions and quantities for the addition currently being assessed.
class LumoMarblePlan {
  const LumoMarblePlan._(this.left, this.right);

  final int left;
  final int right;
  int get total => left + right;

  static LumoMarblePlan? forAddition(int left, int right) =>
      left > 0 && right > 0 && left + right <= 10
          ? LumoMarblePlan._(left, right)
          : null;

  List<int> get choices {
    final distractors = total == 10 ? <int>[8, 9] : <int>[total - 1, total + 1];
    final ordered = [...distractors, total]..sort();
    final offset = (left + 2 * right) % 3;
    return [...ordered.skip(offset), ...ordered.take(offset)];
  }

  String _amount(int count) => count == 1
      ? 'eine Kugel'
      : count == 2
          ? 'zwei Kugeln'
          : '$count Kugeln';
  String get opening => 'Schau! Ich habe ${_amount(left)}.';
  String get arrival =>
      'Tim bringt ${_amount(right)} mit. Hilfst du ihm, sie zu mir zu rollen?';
  String get handover =>
      'Tippe auf Tims Kugeln. Gib sie mir eine nach der anderen.';
  String get question => 'Wie viele Kugeln habe ich jetzt zusammen?';
  String get hint =>
      'Zähle alle Kugeln bei mir. Jede Kugel zählt genau einmal.';
  String get solution => left == 2 && right == 2
      ? 'Genau, vier! Zwei Kugeln waren schon da. Zwei kamen dazu. Zwei plus zwei ist vier.'
      : 'Genau, $total. Ich hatte ${_amount(left)} und bekam ${_amount(right)} dazu. $left plus $right ist $total.';
}
