import 'lumo_call_lesson.dart';
import 'lumo_call_safety.dart';

enum LumoCallIntentKind {
  repeat,
  slower,
  different,
  next,
  safetyRedirect,
  interrupt,
  hangUp,
  mute,
  unmute,
  startLesson,
  answer,
  checkClaim,
  addingFactors,
  unclear,
  unknown,
}

class LumoCallIntent {
  const LumoCallIntent(this.kind,
      {this.number,
      this.lesson,
      this.claimCorrect,
      this.reply,
      this.arrayMode,
      this.factors});
  final LumoCallIntentKind kind;
  final int? number;
  final LumoCallLesson? lesson;

  /// Bei [LumoCallIntentKind.checkClaim]: lokal nachgerechnet.
  final bool? claimCorrect;
  final String? reply;
  final LumoCallArrayMode? arrayMode;
  final (int, int)? factors;
}

/// Austauschbare Dialogkomponente. Die Standardimplementierung arbeitet
/// vollständig offline. Eine freie KI darf nur eingesetzt werden, wenn sie
/// [available] und [verified] ist; sie ist dann in der Oberfläche zu
/// kennzeichnen. Ohne Konfiguration bleibt der geführte Modus nutzbar.
abstract class LumoCallDialogue {
  const LumoCallDialogue();
  String get label;
  bool get isFreeAi;
  bool get available;
  bool get verified;
  LumoCallIntent interpret(String input, {bool awaitingNumber = false});
}

/// Auswahl ohne Seiteneffekte: Freie KI nur, wenn tatsächlich verfügbar,
/// geprüft und von den Eltern für externe Verarbeitung freigegeben.
LumoCallDialogue chooseLumoCallDialogue({
  LumoCallDialogue? freeAi,
  required bool externalApproved,
}) {
  if (freeAi != null &&
      freeAi.isFreeAi &&
      freeAi.available &&
      freeAi.verified &&
      externalApproved) {
    return freeAi;
  }
  return const GuidedOfflineDialogue();
}

/// Aussage über die tatsächliche Abdeckung für Eltern und Tests.
class LumoCallCoverage {
  static const covered = <String, List<String>>{
    'Mathe': [
      'Zehnerübergang (z. B. 7 + 5)',
      '13 − 5',
      'Einmaleins und Reihen von 1 bis 10 mit verschiedenen Erklärwegen'
    ],
    'Deutsch': ['Silben klatschen für geprüfte Wörter'],
    'Sachunterricht': ['Wasserkreislauf vom See über die Wolke zum Regen'],
  };
  static const notYet = [
    'Weitere Minusaufgaben',
    'Division',
    'Sachaufgaben',
    'Englisch und weitere Themen im Sachunterricht',
  ];
}

class GuidedOfflineDialogue extends LumoCallDialogue {
  const GuidedOfflineDialogue();
  @override
  String get label => 'Geführter Modus (offline)';
  @override
  bool get isFreeAi => false;
  @override
  bool get available => true;
  @override
  bool get verified => true;

  static const _numberWords = <String, int>{
    'null': 0,
    'eins': 1,
    'ein': 1,
    'eine': 1,
    'zwei': 2,
    'drei': 3,
    'vier': 4,
    'fünf': 5,
    'fuenf': 5,
    'sechs': 6,
    'sieben': 7,
    'acht': 8,
    'neun': 9,
    'zehn': 10,
    'elf': 11,
    'zwölf': 12,
    'zwoelf': 12,
    'dreizehn': 13,
    'vierzehn': 14,
    'fünfzehn': 15,
    'sechzehn': 16,
    'siebzehn': 17,
    'achtzehn': 18,
    'neunzehn': 19,
    'zwanzig': 20,
  };

  /// Ersetzt Zahlwörter durch Ziffern und vereinheitlicht Rechenzeichen.
  static String normalize(String input) {
    var s = input.toLowerCase().trim();
    s = s
        .replaceAll('−', ' minus ')
        .replaceAll('×', ' mal ')
        .replaceAll('·', ' mal ')
        .replaceAll('*', ' mal ')
        .replaceAll('+', ' plus ')
        .replaceAll('=', ' ist ');
    s = s.replaceAllMapped(RegExp(r'\s-\s|(?<=\d)-(?=\d)'), (_) => ' minus ');
    final words = s.split(RegExp(r'[\s,;?!]+')).where((w) => w.isNotEmpty);
    return words.map((w) {
      final clean = w.replaceAll(RegExp(r'[.]+$'), '');
      return _numberWords[clean]?.toString() ?? clean;
    }).join(' ');
  }

  static int? parseNumber(String input) {
    final m = RegExp(r'\d+').firstMatch(normalize(input));
    if (m == null) return null;
    return int.tryParse(m[0]!);
  }

  static const _rowNames = {
    'einser': 1,
    'zweier': 2,
    'dreier': 3,
    'vierer': 4,
    'fuenfer': 5,
    'sechser': 6,
    'siebener': 7,
    'achter': 8,
    'neuner': 9,
    'zehner': 10,
  };
  static final _numericRow = RegExp(
      r'\b(10|[1-9])\s*er\s*[-–]?\s*reihe\b|\breihe\s+mit\s+(10|[1-9])\b');
  static final _namedRow =
      RegExp(r'\b(' + _rowNames.keys.join('|') + r')\s*[-–]?\s*reihe\b');

  static int? _row(String text) {
    final numeric = _numericRow.firstMatch(text);
    if (numeric != null) return int.tryParse((numeric[1] ?? numeric[2])!);
    // „Zehnerreihe“ means ten in this explicitly multiplicative context.
    return _rowNames[_namedRow.firstMatch(text)?[1]];
  }

  @override
  LumoCallIntent interpret(String input, {bool awaitingNumber = false}) {
    final safety = LumoCallSafety.redirect(input);
    if (safety != null) {
      return LumoCallIntent(LumoCallIntentKind.safetyRedirect, reply: safety);
    }
    final text = normalize(input);
    final folded = LumoCallSafety.folded(text);
    if (text.isEmpty) return const LumoCallIntent(LumoCallIntentKind.unclear);
    bool has(String w) => RegExp('\\b$w\\b').hasMatch(text);

    if (has('auflegen') || text.contains('tschüs')) {
      return const LumoCallIntent(LumoCallIntentKind.hangUp);
    }
    if (const {'stopp', 'stop', 'warte', 'halt'}.contains(text)) {
      return const LumoCallIntent(LumoCallIntentKind.interrupt);
    }
    final row = _row(folded);
    if (row != null) {
      return LumoCallIntent(LumoCallIntentKind.startLesson,
          lesson: LumoCallLesson.timesTable(row));
    }
    if (has('malrechnen') || has('einmaleins')) {
      return LumoCallIntent(LumoCallIntentKind.startLesson,
          lesson: LumoCallLesson.callExample(times: true));
    }
    if (has('stopp') || has('stop') || has('warte') || has('halt')) {
      return const LumoCallIntent(LumoCallIntentKind.interrupt);
    }
    if (folded == 'weiter' ||
        folded == 'naechster schritt' ||
        folded == 'zeig weiter') {
      return const LumoCallIntent(LumoCallIntentKind.next);
    }
    if (RegExp(
            r'\b(?:wasserkreislauf|wie entsteht(?: der)? regen|woher kommt(?: der)? regen)\b')
        .hasMatch(folded)) {
      return LumoCallIntent(LumoCallIntentKind.startLesson,
          lesson: LumoCallLesson.waterCycle());
    }
    if (awaitingNumber) {
      // Only a completed, explicit explanation of the method qualifies.
      // An unfinished sentence, a question or a request for a new sum does not.
      final addition = RegExp(
        r'^(?:ich (?:rechne|habe gerechnet)|ich denke ich rechne) '
        r'(\d{1,2}) plus (\d{1,2})(?: (?:ist|gleich) \d{1,3})?$',
      ).firstMatch(folded);
      if (addition != null && !input.contains('?')) {
        return LumoCallIntent(LumoCallIntentKind.addingFactors,
            factors: (int.parse(addition[1]!), int.parse(addition[2]!)));
      }
      if (RegExp(r'\b(?:einzeln|punkt fuer punkt|kugel fuer kugel)\b')
          .hasMatch(folded)) {
        return const LumoCallIntent(LumoCallIntentKind.different,
            arrayMode: LumoCallArrayMode.skipCount);
      }
      if (RegExp(r'\breihe(?:n)?\b.*\b(?:vergessen|ausgelassen|uebersehen)\b')
          .hasMatch(folded)) {
        return const LumoCallIntent(LumoCallIntentKind.different,
            arrayMode: LumoCallArrayMode.buildFromKnown);
      }
    }
    if (text.contains('langsamer')) {
      return const LumoCallIntent(LumoCallIntentKind.slower);
    }
    if (text.contains('anders') || text.contains('nicht verstanden')) {
      return const LumoCallIntent(LumoCallIntentKind.different);
    }
    if (text.contains('noch einmal') ||
        text.contains('nochmal') ||
        has('wiederholen')) {
      return const LumoCallIntent(LumoCallIntentKind.repeat);
    }
    if (text.contains('stumm') || has('leise')) {
      return const LumoCallIntent(LumoCallIntentKind.mute);
    }
    if (text.contains('ton an') || text.contains('laut')) {
      return const LumoCallIntent(LumoCallIntentKind.unmute);
    }

    final op = RegExp(
        r'\b(\d{1,4})\s*(plus|minus|mal|geteilt durch|geteilt)\s*(\d{1,4})\b(?:\s*(?:ist|gleich)\s*(\d{1,8})\b)?');
    final m = op.firstMatch(text);
    if (m != null) {
      final a = int.parse(m[1]!), b = int.parse(m[3]!);
      final sym = m[2]!;
      final claimed = m[4] == null ? null : int.parse(m[4]!);
      final result = switch (sym) {
        'plus' => a + b,
        'minus' => a - b,
        'mal' => a * b,
        _ => b == 0 || a % b != 0 ? null : a ~/ b,
      };
      if (claimed != null && result != null) {
        return LumoCallIntent(LumoCallIntentKind.checkClaim,
            claimCorrect: claimed == result,
            lesson: _lessonFor(sym, a, b, '$a $sym $b'));
      }
      final lesson = _lessonFor(sym, a, b, '$a $sym $b');
      if (lesson != null) {
        return LumoCallIntent(LumoCallIntentKind.startLesson, lesson: lesson);
      }
      return const LumoCallIntent(LumoCallIntentKind.unknown,
          reply:
              'Dafür habe ich noch keine Tafel. Ich kann dir den Zehnerübergang, '
              'das Einmaleins und Silben zeigen.');
    }

    final syl =
        RegExp(r'silben?\s+(?:von|bei|in|vom)?\s*(\p{L}+)', unicode: true)
            .firstMatch(text);
    if (syl != null) {
      final word = syl[1]!;
      if (LumoCallLesson.syllablesOf(word) != null) {
        final shown = LumoCallLesson.knownWords
            .firstWhere((w) => w.toLowerCase() == word);
        return LumoCallIntent(LumoCallIntentKind.startLesson,
            lesson: LumoCallLesson.syllables(shown));
      }
      return LumoCallIntent(LumoCallIntentKind.unknown,
          reply: 'Dieses Wort kenne ich noch nicht sicher. '
              'Ich kann ${LumoCallLesson.knownWords.take(4).join(', ')} zeigen.');
    }
    if (text.contains('silbe')) {
      return const LumoCallIntent(LumoCallIntentKind.unclear,
          reply: 'Welches Wort soll ich in Silben zeigen?');
    }

    if (awaitingNumber) {
      final n = RegExp(r'^(?:(?:ich glaube|es sind|das ist|ich denke) )?\d+$')
              .hasMatch(text)
          ? int.tryParse(text.split(' ').last)
          : null;
      if (n != null) {
        return LumoCallIntent(LumoCallIntentKind.answer, number: n);
      }
      return const LumoCallIntent(LumoCallIntentKind.unclear,
          reply:
              'Welche Zahl meinst du? Du kannst sie sagen, tippen oder eine Karte wählen.');
    }
    if (RegExp(r'\d').hasMatch(text)) {
      return const LumoCallIntent(LumoCallIntentKind.unclear,
          reply:
              'Meinst du eine Rechenaufgabe? Sag zum Beispiel sieben plus fünf.');
    }
    return const LumoCallIntent(LumoCallIntentKind.unknown,
        reply: 'Das kann ich noch nicht erklären. '
            'Wähle eine Aufgabe oder frage nach einer Rechenaufgabe.');
  }

  static LumoCallLesson? _lessonFor(String sym, int a, int b, String task) {
    if (sym == 'minus' && a == 13 && b == 5) {
      return LumoCallLesson.callExample(times: false);
    }
    if (sym == 'mal' && a == 2 && b == 4) {
      return LumoCallLesson.callExample(times: true);
    }
    if (sym == 'plus') {
      if (LumoCallLesson.isBridgeTen(a, b)) {
        return LumoCallLesson.bridgeTen(a, b, task: task);
      }
      if (LumoCallLesson.isBridgeTen(b, a)) {
        return LumoCallLesson.bridgeTen(b, a, task: task);
      }
    }
    if (sym == 'mal' && a >= 2 && a <= 10 && b >= 2 && b <= 10) {
      return LumoCallLesson.multiplication(a, b, task: task);
    }
    return null;
  }
}

/// Lokaler Produktionsbericht: Sätze, für die keine Aufnahme existiert. Nur im
/// Speicher; er enthält keine Eingaben des Kindes.
class LumoCallProductionReport {
  final Set<String> _missing = {};
  int _spoken = 0;
  int _textOnly = 0;

  void recordSpoken() => _spoken++;
  void recordMissing(String sentence) {
    _textOnly++;
    if (_missing.length < 500) _missing.add(sentence);
  }

  List<String> get missing => (_missing.toList()..sort());
  int get spoken => _spoken;
  int get textOnly => _textOnly;
  double get coverage =>
      _spoken + _textOnly == 0 ? 1 : _spoken / (_spoken + _textOnly);
}
