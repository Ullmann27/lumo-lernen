import 'lumo_call_lesson.dart';

enum LumoCallIntentKind {
  repeat,
  slower,
  different,
  interrupt,
  hangUp,
  mute,
  unmute,
  startLesson,
  answer,
  checkClaim,
  unclear,
  unknown,
}

class LumoCallIntent {
  const LumoCallIntent(this.kind,
      {this.number, this.lesson, this.claimCorrect, this.reply});
  final LumoCallIntentKind kind;
  final int? number;
  final LumoCallLesson? lesson;

  /// Bei [LumoCallIntentKind.checkClaim]: lokal nachgerechnet.
  final bool? claimCorrect;
  final String? reply;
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
      'Einmaleins (2 × 4, 3 × 4, Tauschaufgabe)'
    ],
    'Deutsch': ['Silben klatschen für geprüfte Wörter'],
  };
  static const notYet = [
    'Weitere Minusaufgaben',
    'Division',
    'Sachaufgaben',
    'Englisch, Sachunterricht',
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
    return words
        .map((w) {
          final clean = w.replaceAll(RegExp(r'[.]+$'), '');
          return _numberWords[clean]?.toString() ?? clean;
        })
        .join(' ');
  }

  static int? parseNumber(String input) {
    final m = RegExp(r'\d+').firstMatch(normalize(input));
    if (m == null) return null;
    return int.tryParse(m[0]!);
  }

  @override
  LumoCallIntent interpret(String input, {bool awaitingNumber = false}) {
    final text = normalize(input);
    if (text.isEmpty) return const LumoCallIntent(LumoCallIntentKind.unclear);
    bool has(String w) => RegExp('\\b$w\\b').hasMatch(text);

    if (has('auflegen') || text.contains('tschüs')) {
      return const LumoCallIntent(LumoCallIntentKind.hangUp);
    }
    if (has('malrechnen') || has('einmaleins')) {
      return LumoCallIntent(LumoCallIntentKind.startLesson,
          lesson: LumoCallLesson.callExample(times: true));
    }
    if (has('stopp') || has('stop') || has('warte') || has('halt')) {
      return const LumoCallIntent(LumoCallIntentKind.interrupt);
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
        r'(\d+)\s*(plus|minus|mal|geteilt durch|geteilt)\s*(\d+)(?:\s*(?:ist|gleich)\s*(\d+))?');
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

    final syl = RegExp(r'silben?\s+(?:von|bei|in|vom)?\s*(\p{L}+)',
            unicode: true)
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
          reply: 'Welche Zahl meinst du? Tippe eine Antwortkarte an.');
    }
    if (RegExp(r'\d').hasMatch(text)) {
      return const LumoCallIntent(LumoCallIntentKind.unclear,
          reply: 'Meinst du eine Rechenaufgabe? Sag zum Beispiel sieben plus fünf.');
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
