/// Lumo liest mit: folgt dem Kind beim Vorlesen Wort für Wort.
///
/// Die Teilresultate der Spracherkennung sind veränderliche Vorschauen. Sie
/// bewegen nur die sichtbare Lesespur und bewerten nichts; bewertet wird
/// weiterhin allein das finale Ergebnis.
///
/// Damit die Markierung nicht stehen bleibt, überspringt der Mitleser
/// Füllwörter und nicht erkannte Laute, rastet nach einem verpassten Wort
/// wieder ein, erkennt getrennt oder zusammen erkannte Wörter und das gerade
/// begonnene Wort am Wortanfang.
class ReadingLiveFollower {
  const ReadingLiveFollower();

  /// Wie weit darf die Spur nach einem verpassten Wort vorspringen.
  static const int resyncWindow = 2;

  ReadingLivePosition follow({
    required List<String> words,
    required String transcript,
  }) {
    final expected = words.map(normalize).toList(growable: false);
    final count = expected.length;
    if (count == 0) return const ReadingLivePosition.start();
    final spoken = tokens(transcript);
    var next = _skipEmpty(expected, 0);
    var index = 0;
    var beginning = false;
    while (index < spoken.length && next < count) {
      final token = spoken[index];
      final last = index == spoken.length - 1;
      beginning = false;
      if (matches(expected[next], token)) {
        next = _skipEmpty(expected, next + 1);
        index++;
        continue;
      }
      // Die Erkennung teilt ein Wort: „Sonnen blume“ für „Sonnenblume“.
      if (!last && matches(expected[next], token + spoken[index + 1])) {
        next = _skipEmpty(expected, next + 1);
        index += 2;
        continue;
      }
      // Die Erkennung verbindet zwei Wörter: „zumhaus“ für „zum Haus“.
      final following = _skipEmpty(expected, next + 1);
      if (following < count &&
          matches(expected[next] + expected[following], token)) {
        next = _skipEmpty(expected, following + 1);
        index++;
        continue;
      }
      // Das Kind spricht dieses Wort gerade (Wortanfang der Vorschau).
      if (last && _begins(expected[next], token)) {
        beginning = true;
        index++;
        break;
      }
      final resync = _resync(expected, next, token);
      if (resync != null) {
        next = _skipEmpty(expected, resync + 1);
        index++;
        continue;
      }
      // Füllwort, Wiederholung oder unklarer Laut: Spur bleibt stehen.
      index++;
    }
    return ReadingLivePosition(
      readCount: next.clamp(0, count).toInt(),
      activeIndex: (next >= count ? count - 1 : next).clamp(0, count - 1).toInt(),
      complete: next >= count,
      wordStarted: beginning,
    );
  }

  /// Ein Wort, das die Erkennung ausgelassen hat, hält die Spur nicht auf.
  /// Ein Sprung braucht einen deutlichen Treffer, damit kurze Wörter wie
  /// „und“ oder „die“ die Markierung nicht nach vorn ziehen.
  int? _resync(List<String> expected, int next, String token) {
    final end = (next + resyncWindow).clamp(0, expected.length - 1).toInt();
    for (var candidate = next + 1; candidate <= end; candidate++) {
      final word = expected[candidate];
      if (word.length < 3) continue;
      if (word == token || _variant(word, token)) return candidate;
      if (word.length >= 4 && similarity(word, token) >= .8) return candidate;
    }
    return null;
  }

  bool _begins(String expected, String token) {
    if (token.length < 2 || token.length >= expected.length) return false;
    if (expected.startsWith(token)) return true;
    return token.length >= 3 &&
        similarity(expected.substring(0, token.length), token) >= .66;
  }

  int _skipEmpty(List<String> expected, int from) {
    var index = from;
    while (index < expected.length && expected[index].isEmpty) {
      index++;
    }
    return index;
  }

  /// Gleiches Wort für die Lesespur. Kindgerecht tolerant, für kurze Wörter
  /// streng, damit „der“ nicht als „die“ durchgeht.
  bool matches(String expected, String token) {
    if (expected.isEmpty || token.isEmpty) return false;
    if (expected == token || _variant(expected, token)) return true;
    if (expected.length <= 2) return false;
    final score = similarity(expected, token);
    if (expected.length == 3) return score >= .66 && token.length >= 3;
    if (expected.length <= 5) return score >= .6;
    return score >= .55;
  }

  bool _variant(String expected, String token) {
    if (expected == 'lumo') {
      return const <String>{
        'limo',
        'loma',
        'luna',
        'luno',
        'lumos',
        'lumen',
        'humo',
        'lu',
      }.contains(token);
    }
    if (expected == 'fuchs') return token == 'fux' || token == 'fuks';
    if (expected == 'ich') return token == 'isch' || token == 'ik';
    return false;
  }

  static double similarity(String a, String b) {
    if (a == b) return 1;
    if (a.isEmpty || b.isEmpty) return 0;
    final distance = _levenshtein(a, b);
    final longest = a.length > b.length ? a.length : b.length;
    return (1 - distance / longest).clamp(0.0, 1.0).toDouble();
  }

  static int _levenshtein(String a, String b) {
    var previous = List<int>.generate(b.length + 1, (index) => index);
    var current = List<int>.filled(b.length + 1, 0);
    for (var i = 0; i < a.length; i++) {
      current[0] = i + 1;
      for (var j = 0; j < b.length; j++) {
        final insert = current[j] + 1;
        final delete = previous[j + 1] + 1;
        final replace = previous[j] + (a[i] == b[j] ? 0 : 1);
        current[j + 1] = insert < delete
            ? (insert < replace ? insert : replace)
            : (delete < replace ? delete : replace);
      }
      final swap = previous;
      previous = current;
      current = swap;
    }
    return previous[b.length];
  }

  static const Map<String, String> _numbers = <String, String>{
    '0': 'null',
    '1': 'eins',
    '2': 'zwei',
    '3': 'drei',
    '4': 'vier',
    '5': 'fuenf',
    '6': 'sechs',
    '7': 'sieben',
    '8': 'acht',
    '9': 'neun',
    '10': 'zehn',
    '11': 'elf',
    '12': 'zwoelf',
    '13': 'dreizehn',
    '14': 'vierzehn',
    '15': 'fuenfzehn',
    '16': 'sechzehn',
    '17': 'siebzehn',
    '18': 'achtzehn',
    '19': 'neunzehn',
    '20': 'zwanzig',
  };

  /// Kleinbuchstaben, Umlaute ausgeschrieben, nur Buchstaben.
  static String normalize(String value) => value
      .toLowerCase()
      .replaceAll('ä', 'ae')
      .replaceAll('ö', 'oe')
      .replaceAll('ü', 'ue')
      .replaceAll('ß', 'ss')
      .replaceAll(RegExp(r'[^a-z]'), '');

  /// Gesprochene Wörter; Ziffern der Erkennung werden zu Zahlwörtern.
  static List<String> tokens(String transcript) => transcript
      .split(RegExp(r'[\s\-–—/]+'))
      .map((raw) {
        final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
        if (digits.isNotEmpty && digits.length == raw.length) {
          return _numbers[digits] ?? '';
        }
        return normalize(raw);
      })
      .where((token) => token.isNotEmpty)
      .toList(growable: false);
}

class ReadingLivePosition {
  const ReadingLivePosition({
    required this.readCount,
    required this.activeIndex,
    required this.complete,
    this.wordStarted = false,
  });

  const ReadingLivePosition.start()
      : readCount = 0,
        activeIndex = 0,
        complete = false,
        wordStarted = false;

  /// Wörter, die die Vorschau bereits gehört hat.
  final int readCount;

  /// Das Wort, das das Kind gerade liest.
  final int activeIndex;

  /// Alle Wörter des Satzes sind gehört.
  final bool complete;

  /// Das aktive Wort ist in der Vorschau angefangen.
  final bool wordStarted;
}
