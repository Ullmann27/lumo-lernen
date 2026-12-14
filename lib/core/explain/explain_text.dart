/// Kleine Textwerkzeuge für die Erklärungen.
abstract final class Ex {
  static final _quoted = RegExp('[„"“]([^„"“”]+)[“"”]');
  static final _int = RegExp(r'\d+');

  /// Ausschnitte in Anführungszeichen, in der Reihenfolge der Aufgabe.
  static List<String> quoted(String text) =>
      [for (final m in _quoted.allMatches(text)) m[1]!.trim()];

  static List<int> ints(String text) =>
      [for (final m in _int.allMatches(text)) int.parse(m[0]!)];

  /// „A, B oder C“.
  static String oder(List<String> items) => _join(items, 'oder');

  /// „A, B und C“.
  static String und(List<String> items) => _join(items, 'und');

  static String _join(List<String> items, String last) {
    if (items.isEmpty) return '';
    if (items.length == 1) return items.first;
    return '${items.sublist(0, items.length - 1).join(', ')} $last '
        '${items.last}';
  }

  /// Wort in Anführungszeichen.
  static String q(String word) => '„$word“';

  static String cap(String text) =>
      text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

  /// Kürzt ein Etikett für die Tafel auf höchstens [max] Zeichen.
  static String label(String text, [int max = 30]) {
    final t = text.trim().replaceAll(RegExp(r'\s+'), ' ');
    return t.length <= max ? t : '${t.substring(0, max - 1).trimRight()}…';
  }

  /// „1 Apfel“ / „3 Äpfel“.
  static String count(int n, String one, String many) =>
      n == 1 ? '1 $one' : '$n $many';
}
