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
  boardAction,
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
      this.factors,
      this.pending,
      this.boardAction});
  final LumoCallIntentKind kind;
  final int? number;
  final LumoCallLesson? lesson;

  /// Bei [LumoCallIntentKind.checkClaim]: lokal nachgerechnet.
  final bool? claimCorrect;
  final String? reply;
  final LumoCallArrayMode? arrayMode;
  final (int, int)? factors;
  final LumoCallClarification? pending;
  final LumoCallBoardAction? boardAction;
}

/// Geklärte Felder statt eines gespeicherten Eingabetexts.
sealed class LumoCallClarification {
  const LumoCallClarification();
}

final class LumoCallSyllablePrompt extends LumoCallClarification {
  const LumoCallSyllablePrompt();
}

final class LumoCallChooseArithmeticPrompt extends LumoCallClarification {
  const LumoCallChooseArithmeticPrompt();
}

final class LumoCallArithmeticPrompt extends LumoCallClarification {
  const LumoCallArithmeticPrompt._(this.left, {this.right, this.operation});

  final int left;
  final int? right;
  final String? operation;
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
      'Plus und Minus bis 100 mit Zehnerstangen und Einern',
      'Einmaleins und Reihen von 1 bis 10 mit verschiedenen Erklärwegen',
      'Teilen ohne Rest im kleinen Einmaleins',
    ],
    'Deutsch': ['Silben klatschen für geprüfte Wörter'],
    'Sachunterricht': ['Wasserkreislauf vom See über die Wolke zum Regen'],
  };
  static const notYet = [
    'Teilen mit Rest, Dezimalzahlen und Kettenaufgaben',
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
        .replaceAll('=', ' ist ')
        .replaceAll(RegExp(r'[÷/]'), ' geteilt durch ');
    s = s.replaceAllMapped(
        RegExp(r'(?<=\d)\s*-\s*(?=\d)|\s-\s'), (_) => ' minus ');
    s = s.replaceAll(':', ' : ');
    final words = s
        .split(RegExp(r'[\s,;?!]+'))
        .where((w) => w.isNotEmpty)
        .map((w) => w.replaceAll(RegExp(r'[.]+$'), ''))
        .toList();
    const operators = {
      'plus',
      'minus',
      'mal',
      'geteilt',
      'durch',
      'x',
      ':',
      'ist',
      'gleich'
    };
    String token(int i) {
      final word = words[i];
      if ((word == 'ein' || word == 'eine') &&
          words.length > 1 &&
          !(i > 0 && operators.contains(words[i - 1])) &&
          !(i + 1 < words.length &&
              (operators.contains(words[i + 1]) || words[i + 1] == 'silbe'))) {
        return word; // In “eine Frage” it is an article, not another operand.
      }
      return (_numberWords[word] ?? _compoundNumber(word))?.toString() ?? word;
    }

    return List.generate(words.length, token)
        .join(' ')
        .replaceAllMapped(RegExp(r'(?<=\d)\s*x\s*(?=\d)'), (_) => ' mal ')
        .replaceAllMapped(
            RegExp(r'(?<=\d)\s*:\s*(?=\d)'), (_) => ' geteilt durch ');
  }

  static int? _compoundNumber(String word) {
    final folded = LumoCallSafety.folded(word);
    if (folded == 'hundert' || folded == 'einhundert') return 100;
    const tens = {
      'zwanzig': 20,
      'dreissig': 30,
      'vierzig': 40,
      'fuenfzig': 50,
      'sechzig': 60,
      'siebzig': 70,
      'achtzig': 80,
      'neunzig': 90,
    };
    if (tens.containsKey(folded)) return tens[folded];
    final parts = folded.split('und');
    if (parts.length != 2) return null;
    final unit = _numberWords[parts.first];
    final ten = tens[parts.last];
    return unit != null && unit > 0 && unit < 10 && ten != null
        ? unit + ten
        : null;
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
  LumoCallIntent interpret(String input,
      {bool awaitingNumber = false,
      bool recognizeAddingFactors = true,
      (int, int)? activeArray,
      LumoCallBoard? currentBoard,
      LumoCallClarification? pending}) {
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
    if ((has('malrechnen') || has('einmaleins')) &&
        !RegExp(r'\d').hasMatch(text)) {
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
    final science = _science(folded, currentBoard);
    if (science != null) return science;
    if (awaitingNumber) {
      // Only a completed, explicit explanation of the method qualifies.
      // An unfinished sentence, a question or a request for a new sum does not.
      final addition = RegExp(
        r'^(?:ich (?:rechne|habe gerechnet)|ich denke ich rechne) '
        r'(\d{1,2}) plus (\d{1,2})(?: (?:ist|gleich) \d{1,3})?$',
      ).firstMatch(folded);
      if (recognizeAddingFactors && addition != null && !input.contains('?')) {
        final a = int.parse(addition[1]!), b = int.parse(addition[2]!);
        if (activeArray == null ||
            activeArray == (a, b) ||
            activeArray == (b, a)) {
          return LumoCallIntent(LumoCallIntentKind.addingFactors,
              factors: (a, b));
        }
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

    final language = _language(text, currentBoard, pending);
    if (language != null) return language;
    final arithmetic = _arithmetic(
        input, text, pending is LumoCallArithmeticPrompt ? pending : null);
    if (arithmetic != null) return arithmetic;
    if (pending is LumoCallChooseArithmeticPrompt) {
      return LumoCallIntent(LumoCallIntentKind.unclear,
          pending: pending,
          reply: 'Sag bitte eine einzelne Rechnung mit beiden Zahlen.');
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
    if (currentBoard?.kind == LumoCallBoardKind.waterCycle) {
      return const LumoCallIntent(LumoCallIntentKind.unclear,
          reply:
              'Meinst du Verdunstung, die Bildung der Wolken oder den Regen? Du kannst auch eine Station antippen.');
    }
    return const LumoCallIntent(LumoCallIntentKind.unknown,
        reply: 'Das kann ich noch nicht erklären. '
            'Wähle eine Aufgabe oder frage nach einer Rechenaufgabe.');
  }

  static LumoCallIntent? _science(String text, LumoCallBoard? board) {
    final inCycle = board?.kind == LumoCallBoardKind.waterCycle;
    final topic =
        RegExp(r'\b(?:wasserkreislauf|verdunst\w*|kondens\w*|niederschlag)\b|'
            r'\b(?:wie entsteht(?: der)? regen|woher kommt(?: der)? regen)\b|'
            r'\b(?:wasser\b.*\bwolke[n]?|wolke[n]?\b.*\bwasser)\b');
    final misconception = RegExp(r'\b(?:wolke[n]?|wolken)\b.*\bsaug\w*');
    final waterHeated = RegExp(r'\b(?:sonne|waerme)\b');
    final cloud = RegExp(r'\b(?:wolke[n]?|kondens\w*|troepfchen)\b');
    final evaporation = RegExp(r'\b(?:verdunst\w*|wasserdampf)\b');
    final rain = RegExp(r'\b(?:regen|niederschlag|regnet)\b');
    if (!topic.hasMatch(text) &&
        !(inCycle &&
            (waterHeated.hasMatch(text) ||
                cloud.hasMatch(text) ||
                evaporation.hasMatch(text) ||
                rain.hasMatch(text)))) {
      return null;
    }

    final suction = misconception.hasMatch(text);
    final LumoWaterStage stage;
    if (suction ||
        waterHeated.hasMatch(text) ||
        RegExp(r'\bverdunst\w*').hasMatch(text)) {
      stage = LumoWaterStage.lake;
    } else if (rain.hasMatch(text)) {
      // A standalone question about the origin of rain follows the cycle
      // from the beginning, not only its final arrow.
      stage = inCycle || text.contains('niederschlag')
          ? LumoWaterStage.rain
          : LumoWaterStage.lake;
    } else if (cloud.hasMatch(text) || evaporation.hasMatch(text)) {
      stage = LumoWaterStage.vapor;
    } else {
      stage = LumoWaterStage.lake;
    }
    return inCycle
        ? LumoCallIntent(LumoCallIntentKind.boardAction,
            boardAction:
                LumoCallBoardAction.water(stage, correctSuction: suction))
        : LumoCallIntent(LumoCallIntentKind.startLesson,
            lesson: LumoCallLesson.waterCycle(start: stage));
  }

  static LumoCallIntent? _language(
      String text, LumoCallBoard? board, LumoCallClarification? pending) {
    final folded = LumoCallSafety.folded(text);
    final mentionsSyllables = RegExp(r'\bsilben?\b').hasMatch(folded);
    final wordAnswer = pending is LumoCallSyllablePrompt &&
        RegExp(r'^(?:das wort\s+)?\p{L}+$', unicode: true).hasMatch(text);
    if (!mentionsSyllables && !wordAnswer) return null;
    final words = RegExp(r'\p{L}+', unicode: true)
        .allMatches(text)
        .map((match) => match[0]!)
        .toSet();
    final known = LumoCallLesson.knownWords
        .where((word) => words.contains(word.toLowerCase()))
        .toList();
    final currentWord = board?.kind == LumoCallBoardKind.syllables
        ? board!.parts.join().toLowerCase()
        : null;
    final answer = RegExp(
            r'^(?:(?:ich hoere|ich zaehle|ich glaube|es sind|das sind|'
            r'\p{L}+ hat)\s+)?(\d{1,2})\s+silben?$',
            unicode: true)
        .firstMatch(folded);
    if (currentWord != null &&
        answer != null &&
        (known.isEmpty ||
            (known.length == 1 && known.first.toLowerCase() == currentWord))) {
      return LumoCallIntent(LumoCallIntentKind.answer,
          number: int.parse(answer[1]!));
    }
    if (known.length == 1 && (mentionsSyllables || wordAnswer)) {
      return LumoCallIntent(LumoCallIntentKind.startLesson,
          lesson: LumoCallLesson.syllables(known.single, direct: true));
    }
    if (wordAnswer ||
        RegExp(r'\bsilben?\s+(?:von|bei|in|vom)\s+\p{L}+', unicode: true)
            .hasMatch(folded)) {
      return const LumoCallIntent(LumoCallIntentKind.unknown,
          pending: LumoCallSyllablePrompt(),
          reply:
              'Das Wort kenne ich noch nicht sicher. Welches geprüfte Wort soll ich zeigen?');
    }
    return const LumoCallIntent(LumoCallIntentKind.unclear,
        pending: LumoCallSyllablePrompt(),
        reply: 'Welches Wort soll ich in Silben zeigen?');
  }

  static const _sign = r'plus|minus|mal|geteilt(?: durch)?|durch';
  static final _equation = RegExp(r'\b(\d{1,4})\s*(' +
      _sign +
      r')\s*(\d{1,4})\b(?:\s*(?:ist|gleich)\s*(\d{1,8})\b)?');
  static final _share = RegExp(r'\b(?:verteile\w*|teil(?:e|en)?)\s+(\d{1,4})'
      r'(?:\s+(?:plaettchen|kugeln|aepfel|stueck))?\s+(?:auf|an|unter)\s+'
      r'(\d{1,4})\s+(?:gruppen|schalen|kinder)\b');
  static final _incomplete = RegExp(r'\b(\d{1,3})\s*(' + _sign + r')\b');
  static final _twoNumbers = RegExp(r'\b(\d{1,3})\s+und\s+(\d{1,3})\b');
  static final _number = RegExp(r'\b\d+\b');
  static final _onlySign = RegExp(r'^(?:ich meine |bitte )?(' + _sign + r')$');

  static LumoCallIntent? _arithmetic(
      String raw, String text, LumoCallArithmeticPrompt? pending) {
    // A minus between two numbers is binary even with uneven spaces.
    // Reject signs on operands instead of silently using their absolute value.
    final signed = RegExp(r'(?:^|[\s(])[-−]\s*\d').allMatches(raw).any(
          (m) =>
              !RegExp(r'\d$').hasMatch(raw.substring(0, m.start).trimRight()),
        );
    if (RegExp(r'\d[,.]\d').hasMatch(raw) || signed) {
      return const LumoCallIntent(LumoCallIntentKind.unclear,
          reply:
              'Sag mir bitte eine Aufgabe mit ganzen, nicht negativen Zahlen.');
    }
    final folded = LumoCallSafety.folded(text);
    final equation = _equation.firstMatch(folded);
    final share = _share.firstMatch(folded);
    final numbers = _number.allMatches(folded).length;
    if (equation != null || share != null) {
      if (equation != null &&
              (share != null ||
                  RegExp(r'\b(?:' + _sign + r')\b').allMatches(folded).length !=
                      1) ||
          numbers != (equation?[4] == null ? 2 : 3) ||
          RegExp(r'\boder\b').hasMatch(folded)) {
        return const LumoCallIntent(LumoCallIntentKind.unclear,
            pending: LumoCallChooseArithmeticPrompt(),
            reply:
                'Ich habe mehrere Zahlen oder Rechenschritte gehört. Welche einzelne Aufgabe soll auf die Tafel?');
      }
      if (equation == null) {
        return _bind('geteilt', int.parse(share![1]!), int.parse(share[2]!));
      }
      return _bind(equation[2]!, int.parse(equation[1]!),
          int.parse(equation[3]!), int.tryParse(equation[4] ?? ''));
    }
    if (pending != null) {
      final n = RegExp(r'^(?:(?:durch|ich meine|durch die zahl) )?(\d{1,3})$')
          .firstMatch(folded);
      if (pending.operation != null &&
          n != null &&
          (!folded.startsWith('durch ') ||
              (pending.operation!.startsWith('geteilt') ||
                  pending.operation == 'durch'))) {
        return _bind(pending.operation!, pending.left, int.parse(n[1]!));
      }
      final sign = _onlySign.firstMatch(folded);
      if (pending.right != null && sign != null) {
        return _bind(sign[1]!, pending.left, pending.right!);
      }
    }
    final incomplete = numbers == 1 ? _incomplete.firstMatch(folded) : null;
    if (incomplete != null) {
      return LumoCallIntent(LumoCallIntentKind.unclear,
          pending: LumoCallArithmeticPrompt._(int.parse(incomplete[1]!),
              operation: incomplete[2]!),
          reply: 'Welche zweite Zahl gehört zur Rechnung?');
    }
    final pair = numbers == 2 ? _twoNumbers.firstMatch(folded) : null;
    if (pair != null) {
      return LumoCallIntent(LumoCallIntentKind.unclear,
          pending: LumoCallArithmeticPrompt._(int.parse(pair[1]!),
              right: int.parse(pair[2]!)),
          reply:
              'Was soll ich mit den beiden Zahlen rechnen: plus, minus, mal oder geteilt?');
    }
    // An unrelated reply does not silently become an answer on the old board.
    if (pending != null &&
        numbers == 0 &&
        !RegExp(r'\b(?:silbe|wasserkreislauf)').hasMatch(folded)) {
      return LumoCallIntent(LumoCallIntentKind.unclear,
          pending: pending,
          reply: pending.right == null
              ? 'Welche zweite Zahl meinst du?'
              : 'Sag bitte plus, minus, mal oder geteilt.');
    }
    return null;
  }

  static LumoCallIntent _bind(String operation, int a, int b, [int? claim]) {
    final isDivision = operation.startsWith('geteilt') || operation == 'durch';
    final task = '$a ${isDivision ? 'geteilt durch' : operation} $b';
    final LumoCallLesson? lesson;
    final int result;
    if (isDivision) {
      if (b == 0) {
        return LumoCallIntent(LumoCallIntentKind.unclear,
            pending: LumoCallArithmeticPrompt._(a, operation: 'geteilt'),
            reply:
                'Durch null kann man nicht teilen. Durch welche Zahl möchtest du teilen?');
      }
      if (a == 0 || b > 10 || a % b != 0 || a ~/ b > 10) {
        return const LumoCallIntent(LumoCallIntentKind.unknown,
            reply:
                'Ich kann hier Aufgaben ohne Rest im kleinen Einmaleins zeigen. Welche passende Teilaufgabe möchtest du sehen?');
      }
      lesson = LumoCallLesson.division(a, b, task: task);
      result = a ~/ b;
    } else if (operation == 'mal') {
      if (a < 1 || a > 10 || b < 1 || b > 10) {
        return const LumoCallIntent(LumoCallIntentKind.unknown,
            reply:
                'Auf dieser Tafel kann ich Faktoren von eins bis zehn als Gruppen zeigen. Welche Aufgabe daraus meinst du?');
      }
      lesson = a == 2 && b == 4
          ? LumoCallLesson.callExample(times: true)
          : LumoCallLesson.multiplication(a, b, task: task);
      result = a * b;
    } else {
      final subtract = operation == 'minus';
      result = subtract ? a - b : a + b;
      if (a > 100 || b > 100 || result < 0 || result > 100) {
        return const LumoCallIntent(LumoCallIntentKind.unknown,
            reply:
                'Für diese Plus- und Minustafel bleiben wir bei 0 bis 100. Welche Aufgabe in diesem Bereich möchtest du rechnen?');
      }
      lesson = !subtract && LumoCallLesson.isBridgeTen(a, b)
          ? LumoCallLesson.bridgeTen(a, b, task: task, direct: true)
          : subtract && a == 13 && b == 5
              ? LumoCallLesson.callExample(times: false)
              : LumoCallLesson.placeValue(a, b, subtract: subtract, task: task);
    }
    return claim == null
        ? LumoCallIntent(LumoCallIntentKind.startLesson, lesson: lesson)
        : LumoCallIntent(LumoCallIntentKind.checkClaim,
            claimCorrect: claim == result, lesson: lesson);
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
