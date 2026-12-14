import '../../tafel/lumo_aufgaben_erkennung.dart';
import '../../tafel/lumo_einmaleins_merkhilfe.dart';
import '../../tafel/lumo_silbentrennung.dart';
import '../../tafel/lumo_wortarten.dart';
import '../lumo_call_lesson.dart';
import 'lumo_board_media_catalog.dart';
import 'lumo_board_schema.dart';
import 'lumo_board_scene.dart';

part 'lumo_board_tafel_plaene.dart';
part 'lumo_board_ausbau_plaene.dart';

/// Ein LUMO-Turn der Offline-Tafel: Sprachsegmente + Tafel-Lieferung im
/// selben Schema, das auch der Server (Bot 2) liefert.
class LumoBoardTurn {
  const LumoBoardTurn(this.speech, this.board, this.topic, {this.finished = false});

  /// Segment i gehört zu `cue` i.
  final List<String> speech;

  /// JSON-Hülle `lumo.board.v1`.
  final Map<String, Object?> board;
  final LumoBoardTopic topic;
  final bool finished;
}

enum LumoBoardTopic {
  bridgeTen,
  addition,
  subtraction,
  multiplication,
  division,
  fraction,
  outOfRange,
  syllables,
  plantGrowth,
  chestnut,
  fruitTrees,
  unknown,
  // Tafel-Nachhilfe (8.12.2026)
  written,
  timesTrick,
  timesRow,
  wordClass,
  sentencePart,
  clarify,
  // Tafel-Ausbau (14.12.2026)
  fractionOps,
  numberLine,
  knowledge,
}

/// Kleine Bausteine für Aktionen (nur Datenstrukturen).
abstract final class B {
  static Map<String, Object?> write(String id, Map<String, Object?> content,
          {int cue = 0, String slot = 'main'}) =>
      {'type': 'write', 'id': id, 'content': content, 'slot': slot, 'cue': cue};
  static Map<String, Object?> math(String t) => {'kind': 'math', 'text': t};
  static Map<String, Object?> text(String t) => {'kind': 'text', 'text': t};
  static Map<String, Object?> dots(int n, [String color = 'blue']) =>
      {'kind': 'dots', 'count': n, 'color': color};
  static Map<String, Object?> tens(int n, [String color = 'blue']) =>
      {'kind': 'tens', 'tens': n ~/ 10, 'ones': n % 10, 'color': color};
  static Map<String, Object?> syllables(List<String> p) =>
      {'kind': 'syllables', 'parts': p};
  static Map<String, Object?> card(String t, [String? note]) =>
      {'kind': 'wordCard', 'text': t, if (note != null) 'note': note};
  static Map<String, Object?> process(List<String> s) =>
      {'kind': 'process', 'steps': s};
  static Map<String, Object?> highlight(String target,
          {int? part, String color = 'yellow', int cue = 0}) =>
      {
        'type': 'highlight',
        'target': target,
        if (part != null) 'part': part,
        'color': color,
        'cue': cue
      };
  static Map<String, Object?> group(String id, int groups, int perGroup,
          {int pool = 0, String? label, int cue = 0}) =>
      {
        'type': 'group',
        'id': id,
        'groups': groups,
        'perGroup': perGroup,
        'pool': pool,
        if (label != null) 'label': label,
        'cue': cue
      };
  static Map<String, Object?> arrow(String from, String to,
          {int? fromPart, int? toPart, String? label, int cue = 0}) =>
      {
        'type': 'arrow',
        'from': from,
        'to': to,
        if (fromPart != null) 'fromPart': fromPart,
        if (toPart != null) 'toPart': toPart,
        if (label != null) 'label': label,
        'cue': cue
      };
  static Map<String, Object?> point(String target, {int? part, int cue = 0}) =>
      {'type': 'pointAt', 'target': target, if (part != null) 'part': part, 'cue': cue};
  static Map<String, Object?> graphic(String id, String mediaId,
          {List<Map<String, Object?>> labels = const [], int cue = 0}) =>
      {
        'type': 'showGraphic',
        'id': id,
        'mediaId': mediaId,
        if (labels.isNotEmpty) 'labels': labels,
        'cue': cue
      };
  static Map<String, Object?> label(String t, double x, double y) =>
      {'text': t, 'x': x, 'y': y};
  static Map<String, Object?> step(int index, int total,
          {String? title, bool clear = false, List<String> keep = const [], int cue = 0}) =>
      {
        'type': 'step',
        'index': index,
        'total': total,
        if (title != null) 'title': title,
        if (clear) 'clear': true,
        if (keep.isNotEmpty) 'keep': keep,
        'cue': cue
      };
  static Map<String, Object?> column(List<String> rows,
          {String? op, String? carry, String? result}) =>
      {
        'kind': 'column',
        'rows': rows,
        if (op != null) 'op': op,
        if (carry != null) 'carry': carry,
        if (result != null) 'result': result,
      };
  static Map<String, Object?> timesRow(int factor, {int? mark, bool hide = false}) =>
      {'kind': 'timesRow', 'factor': factor, if (mark != null) 'mark': mark, if (hide) 'hide': true};
  static Map<String, Object?> array(int rows, int cols, {int? split, String color = 'blue'}) =>
      {'kind': 'array', 'rows': rows, 'cols': cols, if (split != null) 'split': split, 'color': color};
  static Map<String, Object?> fraction(int num, int den,
          {String shape = 'circle',
          int away = 0,
          int cut = 1,
          bool pick = false,
          bool label = true,
          String color = 'blue'}) =>
      {
        'kind': 'fraction',
        'num': num,
        'den': den,
        'shape': shape,
        if (away > 0) 'away': away,
        if (cut > 1) 'cut': cut,
        if (pick) 'pick': true,
        if (!label) 'label': false,
        'color': color,
      };
  static Map<String, Object?> numberLine(int from, int to,
          {int? start, List<int> hops = const [], String color = 'orange'}) =>
      {
        'kind': 'numberLine',
        'from': from,
        'to': to,
        if (start != null) 'start': start,
        if (hops.isNotEmpty) 'hops': hops,
        'color': color,
      };
  static Map<String, Object?> money(List<int> cents) =>
      {'kind': 'money', 'cents': cents};
  static Map<String, Object?> bars(List<String> labels, List<int> values,
          {String? unit, String style = 'bars'}) =>
      {
        'kind': 'bars',
        'labels': labels,
        'values': values,
        if (unit != null) 'unit': unit,
        'style': style,
      };
  static Map<String, Object?> words(List<String> parts, List<String> tags) =>
      {'kind': 'words', 'parts': parts, 'tags': tags};
  static Map<String, Object?> ask(String id, String question, String kind,
          {List<String> choices = const [], Object? expected, int cue = 0}) =>
      {
        'type': 'ask',
        'id': id,
        'question': question,
        'answerKind': kind,
        if (choices.isNotEmpty) 'choices': choices,
        if (expected != null) 'expected': expected,
        'cue': cue
      };
}

/// Liest eine Zahl aus Ziffern oder einfachen deutschen Zahlwörtern (0–100).
int? lumoParseChildNumber(Object? value) {
  if (value is int) return value;
  if (value is! String) return null;
  final s = value.trim().toLowerCase();
  final digits = RegExp(r'-?\d+').firstMatch(s);
  if (digits != null) return int.tryParse(digits.group(0)!);
  const ones = {
    'null': 0, 'eins': 1, 'ein': 1, 'eine': 1, 'zwei': 2, 'drei': 3,
    'vier': 4, 'fünf': 5, 'sechs': 6, 'sieben': 7, 'acht': 8, 'neun': 9,
    'zehn': 10, 'elf': 11, 'zwölf': 12, 'dreizehn': 13, 'vierzehn': 14,
    'fünfzehn': 15, 'sechzehn': 16, 'siebzehn': 17, 'achtzehn': 18,
    'neunzehn': 19,
  };
  const tens = {
    'zwanzig': 20, 'dreißig': 30, 'vierzig': 40, 'fünfzig': 50,
    'sechzig': 60, 'siebzig': 70, 'achtzig': 80, 'neunzig': 90,
    'hundert': 100,
  };
  final word = s.replaceAll(RegExp(r'[^a-zäöüß]'), '');
  if (ones.containsKey(word)) return ones[word];
  if (tens.containsKey(word)) return tens[word];
  for (final t in tens.entries) {
    if (word.endsWith(t.key)) {
      final head = word.substring(0, word.length - t.key.length);
      final unit = head.endsWith('und') ? head.substring(0, head.length - 3) : head;
      final u = ones[unit];
      if (u != null && u < 10) return t.value + u;
    }
  }
  return null;
}

/// Offline-Antwortlogik der universellen Tafel. Der nächste Schritt hängt
/// von der TATSÄCHLICHEN Antwort ab (Fehlermuster), nicht von einem festen
/// Standardtext. Liefert dieselben Hüllen wie der Server; jede wird vor der
/// Ausgabe mit [LumoBoardValidator] geprüft.
class LumoBoardTutor {
  LumoBoardTutor({LumoBoardMediaCatalog catalog = LumoBoardMediaCatalog.core})
      : _validator = LumoBoardValidator(catalog: catalog);

  final LumoBoardValidator _validator;
  int _seq = 0;
  LumoBoardTopic _topic = LumoBoardTopic.unknown;
  int _a = 0, _b = 0;
  String _op = '+';
  int _wrong = 0;
  String? _pendingAsk;
  List<String> _word = const [];
  String _wordText = '';
  final _TafelZustand _tafel = _TafelZustand();
  final _AusbauZustand _ausbau = _AusbauZustand();

  /// Zuletzt offene Frage vor einer spontanen Rückfrage (zum Fortsetzen).
  LumoBoardTurn? _resume;
  LumoBoardTurn? _last;

  LumoBoardTopic get topic => _topic;
  String? get pendingQuestionId => _pendingAsk;

  LumoBoardTurn _turn(List<String> speech, List<Map<String, Object?>> actions,
      {bool finished = false}) {
    _seq++;
    final env = LumoBoardEnvelope.fromTurn(
        turnId: 'off-$_seq', seq: _seq, actions: actions);
    final check = _validator.parse(env,
        knownIds: const {...LumoBoardTutor._anyIds});
    assert(check.envelope != null && check.issues.isEmpty,
        'Offline-Tafel erzeugt ungültige Aktionen: ${check.issues}');
    final ask = actions.isNotEmpty && actions.last['type'] == 'ask'
        ? actions.last['id'] as String
        : null;
    _pendingAsk = ask;
    final t = LumoBoardTurn(List.unmodifiable(speech), env, _topic, finished: finished);
    _last = t;
    return t;
  }

  // Für die Selbstprüfung: Ziele dürfen auf frühere Turns verweisen.
  static const _anyIds = <String>{
    'eq', 'a', 'b', 'split', 'sum', 'count', 'groups', 'word', 'child',
    'right', 'rule', 'proc', 'pic', 'need', 'kastanie', 'kcard', 'frucht',
    'obst', 'baum', 'bluete', 'nadel', 'note', 'result', 'skip', 'hint',
    'col', 'reihe', 'feld', 'satz', 'frage', 'bsp', 'teil', 'zahlen', 'rest',
    'probe', 'merk', 'quot', 'bruchband',
    // Tafel-Ausbau (14.12.2026)
    'bruch-a', 'bruch-b', 'bruch-c', 'bau', 'strahl', 'zerl', 'geld',
    'balken', 'wissen', 'kette',
  };

  static final _arith =
      RegExp(r'^\s*(\d{1,4})\s*([+\-−x×*·:÷/])\s*(\d{1,4})\s*(=\s*\??)?\s*\??\s*$');

  /// Erste Frage des Kindes (Text aus Spracherkennung oder Eingabe).
  LumoBoardTurn start(String question) {
    _wrong = 0;
    _resume = null;
    final q = question.trim();
    // Tafel-Ausbau: Brüche rechnen, Zahlenstrahl, Wissenstafeln. Greift nur
    // bei Eingaben, die bisher nicht (oder nur allgemein) erkannt wurden.
    final ausbau = _ausbauStart(q);
    if (ausbau != null) return ausbau;
    final fraction = lumoProperFractionQuestion(q);
    if (fraction != null) {
      _a = fraction.$1;
      _b = fraction.$2;
      _topic = LumoBoardTopic.fraction;
      return _fractionDenominator();
    }
    final m = _arith.firstMatch(q.replaceFirst(RegExp(r'^(was ist|wie viel ist|rechne)\s*', caseSensitive: false), ''));
    if (m != null) {
      final a = int.parse(m.group(1)!), b = int.parse(m.group(3)!);
      final op = switch (m.group(2)!) {
        '+' => '+',
        '-' || '−' => '−',
        'x' || '×' || '*' || '·' => '×',
        _ => '÷',
      };
      return _startArithmetic(a, op, b);
    }
    final lower = q.toLowerCase();
    if (lower.contains('trenn') || lower.contains('silbe')) {
      const filler = {
        'wie', 'trennt', 'trenne', 'trennen', 'trenn', 'man', 'du', 'ich',
        'das', 'wort', 'die', 'silben', 'silbe', 'von', 'bei', 'in', 'hat',
        'viele', 'wieviele', 'mir', 'bitte', 'zeig', 'mal', 'kannst', 'wir',
      };
      final words = RegExp(r'[A-Za-zÄÖÜäöüß]{2,20}')
          .allMatches(q)
          .map((m) => m.group(0)!)
          .where((w) => !filler.contains(w.toLowerCase()))
          .toList();
      if (words.isNotEmpty) return startSyllables(words.last);
    }
    if (lower.contains('pflanze') &&
        (lower.contains('wächst') || lower.contains('wachsen') || lower.contains('wachst'))) {
      return _startPlant();
    }
    if (lower.contains('kastanie')) return _chestnut(resumeAfter: false);
    if (lower.contains('früchte') || lower.contains('frucht') || lower.contains('obst')) {
      if (lower.contains('baum') || lower.contains('bäume')) return _startTrees();
    }
    // Tafel-Nachhilfe: jede weitere erkannte Aufgabe (Zahlwörter, schriftlich,
    // Einmaleins-Trick, Wortarten, Satzglieder, Nachfragen).
    final tafel = _tafelStart(q);
    if (tafel != null) return tafel;
    _topic = LumoBoardTopic.unknown;
    return _turn([
      'Dazu habe ich noch kein geprüftes Tafelbild.',
      'Magst du mir sagen, ob es um Rechnen, Wörter oder Natur geht?'
    ], [
      B.step(1, 1, title: 'Neue Frage', clear: true),
      B.write('note', B.text('Noch kein geprüftes Tafelbild'), slot: 'title'),
      B.ask('q-topic', 'Worum geht es?', 'choice',
          choices: ['Rechnen', 'Wörter', 'Natur'], cue: 1),
    ]);
  }

  LumoBoardTurn _fractionDenominator({bool retry = false}) {
    final speech = [
      'Der Nenner ist die Zahl unten.',
      retry
          ? 'Zähl alle gleich großen Teile. Die blauen und die hellen zählen.'
          : 'Ich teile ein Ganzes in gleich große Stücke.',
      'Wie viele gleich große Teile hat das Ganze?'
    ];
    return _turn(speech, [
      B.step(1, 3, title: 'Ein Ganzes teilen', clear: true),
      B.write('eq', B.card('$_a von $_b'), slot: 'title'),
      B.write('bruchband', B.array(_b, 1, split: _a), slot: 'work', cue: 1),
      B.point('bruchband', cue: 1),
      B.ask('q-fraction-all', speech.last, 'number', expected: _b, cue: 2),
    ]);
  }

  LumoBoardTurn _fractionNumerator({bool retry = false}) {
    final speech = [
      retry
          ? 'Du hast alle Teile gezählt. Diesmal zähl nur die blauen Teile.'
          : 'Oben steht der Zähler. Er sagt, wie viele Teile wir nehmen.',
      'Wie viele Teile sind blau?'
    ];
    return _turn(speech, [
      B.step(2, 3, title: 'Markierte Teile zählen', clear: true),
      B.write('eq', B.card('$_a von $_b'), slot: 'title'),
      B.write('bruchband', B.array(_b, 1, split: _a), slot: 'work'),
      B.point('bruchband', part: _a - 1),
      B.ask('q-fraction-blue', speech.last, 'number', expected: _a, cue: 1),
    ]);
  }

  int get _fractionTransferCount => _b == 2 ? 1 : _a == 1 ? 2 : _a - 1;

  LumoBoardTurn _fractionTransfer({bool retry = false}) {
    final n = _fractionTransferCount;
    final speech = [
      if (retry)
        'Unten bleiben $_b Teile. Du zählst nur, wie viele davon jetzt blau sind.'
      else
        'Jetzt probierst du ein zweites Beispiel.',
      'Wie viele der $_b Teile sind jetzt blau?'
    ];
    return _turn(speech, [
      B.step(3, 3, title: 'Jetzt probierst du es', clear: true),
      B.write('eq', B.card('$n von $_b'), slot: 'title'),
      B.write('bruchband', B.array(_b, 1, split: n), slot: 'work', cue: 1),
      B.ask('q-fraction-own', speech.last, 'number', expected: n, cue: 1),
    ]);
  }

  LumoBoardTurn _fractionAnswer(LumoBoardAnswer answer) {
    final got = lumoParseChildNumber(answer.value);
    return switch (answer.questionId) {
      'q-fraction-all' => got == _b
          ? _fractionNumerator() : _fractionDenominator(retry: true),
      'q-fraction-blue' => got == _a
          ? _fractionTransfer() : _fractionNumerator(retry: true),
      'q-fraction-own' when got == _fractionTransferCount => _turn([
        'Genau richtig!', 'Unten zählst du alle Teile. Oben zählst du nur die blauen.'
      ], [
        B.highlight('bruchband', color: 'green', part: _fractionTransferCount - 1),
      ], finished: true),
      'q-fraction-own' => _fractionTransfer(retry: true),
      _ => _fractionDenominator(),
    };
  }

  // ------------------------------------------------------------ Rechnen

  LumoBoardTurn _startArithmetic(int a, String op, int b) {
    _a = a;
    _b = b;
    _op = op;
    final eq = '$a $op $b = ?';
    switch (op) {
      case '+' when LumoCallLesson.isBridgeTen(a, b):
        _topic = LumoBoardTopic.bridgeTen;
        final gap = 10 - a;
        return _turn([
          'Schau, $a plus $b. Das geht über die 10.',
          'Die $a Plättchen liegen im Zehnerfeld.',
          'Wie viele fehlen der $a bis zur 10?'
        ], [
          B.step(1, 3, title: 'Zuerst die 10 voll machen', clear: true),
          B.write('eq', B.math(eq), slot: 'title'),
          B.write('a', B.dots(a), slot: 'work', cue: 1),
          B.write('b', B.dots(b, 'orange'), slot: 'work', cue: 1),
          B.point('a', cue: 1),
          B.ask('q-gap', 'Wie viele fehlen der $a bis zur 10?', 'number',
              expected: gap, cue: 2),
        ]);
      case '+' when a + b <= 100:
        _topic = LumoBoardTopic.addition;
        return _turn([
          'Wir legen $a und $b mit Zehnerstangen und Einern.',
          'Zuerst die Zehner zusammen, dann die Einer.',
          'Wie viel ist $a plus $b?'
        ], [
          B.step(1, 2, title: 'Zehner und Einer', clear: true),
          B.write('eq', B.math(eq), slot: 'title'),
          B.write('a', B.tens(a), slot: 'work', cue: 0),
          B.write('b', B.tens(b, 'orange'), slot: 'work', cue: 0),
          B.highlight('a', cue: 1),
          B.highlight('b', cue: 1),
          B.ask('q-sum', 'Wie viel ist $a + $b?', 'number', expected: a + b, cue: 2),
        ]);
      case '−' when b <= a && a <= 100:
        _topic = LumoBoardTopic.subtraction;
        return _turn([
          'Minus heißt wegnehmen. Hier liegen $a.',
          'Wir nehmen $b weg.',
          'Wie viele bleiben übrig?'
        ], [
          B.step(1, 2, title: 'Wegnehmen', clear: true),
          B.write('eq', B.math(eq), slot: 'title'),
          B.write('a', B.tens(a), slot: 'work'),
          B.write('b', B.dots(b, 'red'), slot: 'side', cue: 1),
          B.arrow('a', 'b', label: '$b weg', cue: 1),
          B.ask('q-diff', 'Wie viele bleiben übrig?', 'number', expected: a - b, cue: 2),
        ]);
      case '×' when a >= 1 && a <= 10 && b >= 0 && b <= 10:
        _topic = LumoBoardTopic.multiplication;
        return _turn([
          '$a mal $b heißt: $a Gruppen mit je $b.',
          'Ich lege die Gruppen auf die Tafel.',
          'Wie viele sind es zusammen?'
        ], [
          B.step(1, 2, title: '$a Gruppen zu je $b', clear: true),
          B.write('eq', B.math(eq), slot: 'title'),
          B.group('groups', a, b, label: '$a Gruppen zu je $b', cue: 1),
          B.point('groups', part: 0, cue: 1),
          B.ask('q-prod', 'Wie viele sind es zusammen?', 'number', expected: a * b, cue: 2),
        ]);
      case '÷' when b >= 1 && b <= 10 && a <= 10 * b && a ~/ b <= 10:
        _topic = LumoBoardTopic.division;
        final q = a ~/ b, r = a % b;
        final rounds = <Map<String, Object?>>[
          for (var i = 1; i <= q; i++)
            B.group('groups', b, i, pool: a - i * b, label: '$a auf $b verteilen',
                cue: i <= 3 ? 1 : 2),
        ];
        return _turn([
          '$a geteilt durch $b heißt: $a gerecht auf $b Gruppen verteilen.',
          'Reihum bekommt jede Gruppe eins.',
          if (r == 0) 'Alles ist verteilt.' else '$r bleiben übrig.',
          'Wie viele bekommt jede Gruppe?'
        ], [
          B.step(1, 2, title: 'Gerecht verteilen', clear: true),
          B.write('eq', B.math(eq), slot: 'title'),
          B.group('groups', b, 0, pool: a, label: '$a auf $b verteilen'),
          ...rounds,
          B.point('groups', part: 0, cue: 2),
          B.ask('q-quot', 'Wie viele bekommt jede Gruppe?', 'number', expected: q, cue: 3),
        ]);
    }
    final erkannt = LumoRechenAufgabe(a, switch (op) {
      '+' => LumoRechenart.plus,
      '−' => LumoRechenart.minus,
      '×' => LumoRechenart.mal,
      _ => LumoRechenart.geteilt,
    }, b);
    if (erkannt.weg == LumoRechenweg.schriftlich) {
      return _startSchriftlich(a, lumoRechenzeichen(erkannt.art), b);
    }
    _topic = LumoBoardTopic.outOfRange;
    return _turn([
      'Das sind große Zahlen. Dafür habe ich kein Legebild.',
      'Wir können es schriftlich rechnen oder mit kleineren Zahlen üben.'
    ], [
      B.step(1, 1, title: 'Große Aufgabe', clear: true),
      B.write('eq', B.math(eq.length <= 32 ? eq : '?'), slot: 'title'),
      B.ask('q-small', 'Mit kleineren Zahlen üben?', 'yesNo', cue: 1),
    ]);
  }

  LumoBoardTurn _arithmeticAnswer(LumoBoardAnswer answer) {
    final n = lumoParseChildNumber(answer.value);
    final a = _a, b = _b;
    if (n == null) {
      return _turn(['Ich habe keine Zahl verstanden. Sag sie mir noch einmal.'],
          [_reask()]);
    }
    switch (answer.questionId) {
      case 'q-gap':
        final gap = 10 - a;
        if (n == gap) return _bridgeSplit(supported: false);
        if (n == a + b) {
          return _turn([
            'Stimmt, $a plus $b ist ${a + b}!',
            'Weißt du auch, wie man über die 10 kommt? $a und ${10 - a} ist 10.'
          ], [
            B.write('eq', B.math('$a + $b = ${a + b}'), slot: 'title'),
            B.highlight('eq', color: 'green'),
            ..._transferAsk(cue: 1),
          ]);
        }
        _wrong++;
        if (_wrong >= 3) return _bridgeSplit(supported: true);
        if ((n - gap).abs() == 1) {
          return _turn([
            'Fast! Zähl die leeren Plätze im Zehnerfeld noch einmal.',
          ], [
            B.highlight('a', color: 'yellow'),
            B.point('a', part: a),
            B.ask('q-gap', 'Wie viele Plätze sind leer?', 'number', expected: gap),
          ]);
        }
        if (n == a || n == b) {
          return _turn([
            '$n ist die Zahl aus der Aufgabe.',
            'Ich meine die leeren Plätze bis zur 10.'
          ], [
            B.point('a', part: a),
            B.ask('q-gap', 'Wie viele Plätze sind leer?', 'number', expected: gap, cue: 1),
          ]);
        }
        return _turn([
          'Schauen wir genau hin: Im Zehnerfeld ist Platz für 10.',
          'Wie viele leere Plätze siehst du?'
        ], [
          B.highlight('a'),
          B.point('a', part: a),
          B.ask('q-gap', 'Wie viele Plätze sind leer?', 'number', expected: gap, cue: 1),
        ]);
      case 'q-ten':
        final sum = a + b;
        if (n == sum) {
          return _turn([
            'Genau! 10 plus ${sum - 10} ist $sum, also ist $a plus $b gleich $sum.',
          ], [
            B.write('eq', B.math('$a + $b = $sum'), slot: 'title'),
            B.highlight('eq', color: 'green'),
            ..._transferAsk(cue: 0),
          ]);
        }
        _wrong++;
        if ((n - sum).abs() == 1) {
          return _turn([
            'Fast! Nach der 10 zählen wir die ${sum - 10} Plättchen weiter.',
            [for (var i = 11; i <= sum; i++) '$i'].join(', ')
          ], [
            B.write('count', B.text([for (var i = 11; i <= sum; i++) '$i'].join(', ')),
                slot: 'side', cue: 1),
            B.point('b', cue: 1),
            B.ask('q-ten', 'Was ist 10 + ${sum - 10}?', 'number', expected: sum, cue: 1),
          ]);
        }
        if (n == a * b) {
          return _turn(['$n wäre $a mal $b. Hier legen wir aber dazu.'], [
            B.highlight('eq', part: 1),
            B.ask('q-ten', 'Was ist 10 + ${sum - 10}?', 'number', expected: sum),
          ]);
        }
        return _turn([
          'Die 10 ist voll. Dazu kommen noch ${sum - 10}.',
        ], [
          B.highlight('a', color: 'green'),
          B.highlight('b', color: 'orange'),
          B.ask('q-ten', 'Was ist 10 + ${sum - 10}?', 'number', expected: sum),
        ]);
      case 'q-transfer':
        final (ta, tb) = _transfer();
        if (n == ta + tb) {
          return _turn(['Super, $ta plus $tb ist ${ta + tb}! Du kannst über die 10 rechnen.'], [
            B.write('result', B.math('$ta + $tb = ${ta + tb}'), slot: 'side'),
            B.highlight('result', color: 'green'),
          ], finished: true);
        }
        _wrong = 0;
        return _startArithmetic(ta, '+', tb);
    }
    // Einschritt-Aufgaben: q-sum, q-diff, q-prod, q-quot.
    final expected = switch (answer.questionId) {
      'q-sum' => a + b,
      'q-diff' => a - b,
      'q-prod' => a * b,
      'q-quot' => a ~/ b,
      _ => null,
    };
    if (expected == null) {
      return _turn(['Lass uns die Aufgabe noch einmal anschauen.'], [_reask()]);
    }
    if (n == expected) {
      final r = _op == '÷' ? a % b : 0;
      return _turn([
        'Richtig, $expected!',
        if (r > 0) '$r bleiben übrig, das ist der Rest.'
      ], [
        B.write('eq',
            r > 0 ? B.text('$a ÷ $b = $expected Rest $r') : B.math('$a $_op $b = $expected'),
            slot: 'title'),
        B.highlight('eq', color: 'green'),
        B.step(2, 2, title: 'Geschafft', cue: r > 0 ? 1 : 0),
      ], finished: true);
    }
    _wrong++;
    final speech = <String>[];
    final actions = <Map<String, Object?>>[];
    switch (_op) {
      case '×':
        if (n == a + b) {
          speech.add('Du hast $a plus $b gerechnet. Mal heißt $a Gruppen mit je $b.');
          actions.add(B.highlight('groups'));
        } else {
          speech.add('Zählen wir in ${b}er-Sprüngen.');
          final skip = [for (var i = 1; i <= a; i++) '${i * b}'].join(', ');
          speech.add(skip);
          actions.add(B.write('skip', B.text(skip.length <= 48 ? skip : skip.substring(0, 48)),
              slot: 'side', cue: 1));
          for (var g = 0; g < a && g < 3; g++) {
            actions.add(B.highlight('groups', part: g, cue: 1));
          }
        }
      case '÷':
        if (n == a - b) {
          speech.add('$n wäre $a minus $b. Wir verteilen aber gerecht.');
        } else if (n == a * b) {
          speech.add('$n wäre $a mal $b. Beim Teilen wird jede Gruppe kleiner.');
        } else {
          speech.add('Zähl die Plättchen in einer einzigen Gruppe.');
        }
        actions.add(B.point('groups', part: 0));
        actions.add(B.highlight('groups', part: 0));
      case '−':
        if (n == a + b) {
          speech.add('Du hast dazugezählt. Minus heißt wegnehmen.');
          actions.add(B.highlight('b', color: 'red'));
        } else if ((n - expected).abs() == 1) {
          speech.add('Fast! Zähl noch einmal genau nach.');
          actions.add(B.point('a'));
        } else {
          speech.add('Schau auf die Zehnerstangen: Zuerst die Einer wegnehmen.');
          actions.add(B.highlight('a'));
        }
      default:
        if ((n - expected).abs() == 10) {
          speech.add('Schau auf die Zehnerstangen. Zähl die Zehner noch einmal.');
          actions.add(B.highlight('a'));
          actions.add(B.highlight('b'));
        } else if ((n - expected).abs() == 1) {
          speech.add('Fast! Zähl die Einer noch einmal.');
          actions.add(B.point('b'));
        } else {
          speech.add('Erst die Zehner zusammen, dann die Einer.');
          actions.add(B.highlight('a'));
        }
    }
    if (_wrong >= 2) {
      speech.add('Wir zeigen es gemeinsam: $a $_op $b = $expected.');
      actions.add(B.write('eq', B.math('$a $_op $b = $expected'), slot: 'title', cue: speech.length - 1));
      actions.add(B.highlight('eq', color: 'green', cue: speech.length - 1));
      return _turn(speech, actions, finished: true);
    }
    actions.add(_reask(cue: speech.length - 1));
    return _turn(speech, actions);
  }

  LumoBoardTurn _bridgeSplit({required bool supported}) {
    final a = _a, b = _b, gap = 10 - a, rest = b - gap;
    _wrong = 0;
    return _turn([
      supported
          ? 'Ich zeige es dir: $gap Plätze sind noch leer.'
          : 'Genau, $gap fehlen bis zur 10!',
      'Also zerlegen wir die $b in $gap und $rest.',
      'Die $gap schieben wir ins Zehnerfeld. Jetzt ist die 10 voll.',
      'Was ist 10 plus $rest?'
    ], [
      B.step(2, 3, title: 'Zerlegen: $b = $gap + $rest'),
      B.write('split', B.math('$b = $gap + $rest'), slot: 'side', cue: 1),
      B.arrow('b', 'split', label: 'zerlegen', cue: 1),
      B.write('a', B.dots(10), slot: 'work', cue: 2),
      B.write('b', B.dots(rest, 'orange'), slot: 'work', cue: 2),
      B.highlight('a', color: 'green', cue: 2),
      B.ask('q-ten', 'Was ist 10 + $rest?', 'number', expected: 10 + rest, cue: 3),
    ]);
  }

  (int, int) _transfer() {
    for (final p in const [(9, 6), (8, 5), (7, 6), (6, 8), (9, 4)]) {
      if (p != (_a, _b) && LumoCallLesson.isBridgeTen(p.$1, p.$2)) return p;
    }
    return (9, 6);
  }

  List<Map<String, Object?>> _transferAsk({int cue = 0}) {
    final (ta, tb) = _transfer();
    return [
      B.step(3, 3, title: 'Jetzt du', cue: cue),
      B.ask('q-transfer', 'Schaffst du $ta + $tb?', 'number', expected: ta + tb, cue: cue),
    ];
  }

  Map<String, Object?> _reask({int cue = 0}) {
    final last = _last;
    final actions = last == null ? const <Object?>[] : last.board['actions'] as List<Object?>;
    for (final a in actions.reversed) {
      if (a is Map && a['type'] == 'ask') {
        return {...a.cast<String, Object?>(), 'cue': cue};
      }
    }
    return B.ask('q-again', 'Noch einmal?', 'yesNo', cue: cue);
  }

  // ------------------------------------------------------------ Silben

  /// Silbentrennung mit geprüften Silben aus `LumoCallLesson.syllablesOf`.
  LumoBoardTurn startSyllables(String word) {
    _topic = LumoBoardTopic.syllables;
    _wrong = 0;
    final parts = LumoCallLesson.syllablesOf(word) ?? _silbenRegel(word);
    _wordText = word.trim();
    if (parts == null) {
      _word = const [];
      return _turn([
        'Für „$_wordText“ habe ich keine geprüfte Silbentrennung.',
        'Wir klatschen es gemeinsam, und deine Lehrerin kann es bestätigen.'
      ], [
        B.step(1, 1, title: 'Silben klatschen', clear: true),
        B.write('word', B.card(_wordText.length <= 48 ? _wordText : 'Wort', 'nicht geprüft'), slot: 'title'),
        B.ask('q-clap', 'Wie oft klatschst du?', 'number', cue: 1),
      ]);
    }
    _word = parts;
    return _turn([
      'Wir trennen „$_wordText“ in Silben.',
      'Sprich langsam und klatsch bei jeder Silbe.'
    ], [
      B.step(1, 2, title: 'Silben klatschen', clear: true),
      B.write('word', B.card(_wordText), slot: 'title'),
      B.ask('q-syl', 'Wie trennst du „$_wordText“?', 'syllables',
          expected: parts, cue: 1),
    ]);
  }

  /// Small read-along for familiar words. The already reviewed syllables
  /// are shown, not guessed. Voice mode treats the final word as one unit.
  LumoBoardTurn? startGradeOneReadAlong(String word) {
    final parts = LumoCallLesson.syllablesOf(word);
    if (parts == null || parts.isEmpty) return null;
    _topic = LumoBoardTopic.syllables;
    _wrong = 0;
    _wordText = word;
    _word = parts;
    return _turn([
      'Lies die gelegten Teile von links nach rechts. Klingen sie wie das ganze Wort?',
    ], [
      B.step(1, 1, title: 'Lies mit', clear: true),
      B.write('right', B.syllables(parts), slot: 'work'),
      B.point('right', part: 0),
      B.ask('q-read-along', 'Lies laut', 'free'),
    ]);
  }

  LumoBoardTurn _gradeOneReadAlongAnswer(LumoBoardAnswer answer) {
    final said = _splitAnswer(answer.value).join().toLowerCase()
        .replaceFirst(RegExp(r'[.!?]+$'), '');
    if (said == _wordText.toLowerCase()) {
      return _turn(['Super! Das hast du toll gemacht!'], [
        for (var i = 0; i < _word.length; i++)
          B.highlight('right', part: i, color: 'green'),
      ], finished: true);
    }
    // A transcript mismatch isn't a reliable pronunciation score.
    return _turn(['Schau noch einmal genau hin.'], [
      B.point('right', part: 0),
      B.ask('q-read-along', 'Lies noch mal', 'free'),
    ]);
  }

  static List<String> _splitAnswer(Object value) {
    if (value is List) return [for (final v in value) '$v'.trim()];
    return '$value'
        .split(RegExp(r'[-–|·\s]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  LumoBoardTurn _syllableAnswer(LumoBoardAnswer answer) {
    final right = _word;
    if (answer.questionId == 'q-count' || answer.questionId == 'q-clap') {
      final n = lumoParseChildNumber(answer.value);
      if (right.isEmpty) {
        return _turn(['Danke! Ohne geprüfte Liste sage ich nicht, ob $n stimmt.'],
            [B.write('note', B.text('Bitte mit der Lehrerin prüfen'), slot: 'side')],
            finished: true);
      }
      if (n == right.length) {
        return _turn(['Genau, ${right.length} Silben!'], [
          for (var i = 0; i < right.length; i++)
            B.highlight('right', part: i, color: 'green'),
        ], finished: true);
      }
      return _turn([
        'Hör noch einmal: ${right.join(' – ')}.',
        'Jede Silbe hat einen Selbstlaut.'
      ], [
        for (var i = 0; i < right.length; i++) B.point('right', part: i),
        B.ask('q-count', 'Wie viele Silben hat „$_wordText“?', 'number',
            expected: right.length, cue: 1),
      ]);
    }
    final child = _splitAnswer(answer.value);
    final joined = child.join().toLowerCase();
    if (joined != _wordText.toLowerCase()) {
      return _turn([
        'Ich habe „${child.join('-')}“ verstanden. Das ist ein anderes Wort.',
        'Sag mir noch einmal, wie du „$_wordText“ trennst.'
      ], [_reask(cue: 1)]);
    }
    if (child.length == right.length &&
        [for (var i = 0; i < right.length; i++) child[i].toLowerCase() == right[i].toLowerCase()]
            .every((x) => x)) {
      return _turn(['Richtig: ${right.join(' – ')}!'], [
        B.write('right', B.syllables(right), slot: 'work'),
        for (var i = 0; i < right.length; i++)
          B.highlight('right', part: i, color: 'green'),
      ], finished: true);
    }
    // Falsch getrennt: Grenzen vergleichen und die erste falsche Silbe zeigen.
    final rightBounds = _bounds(right), childBounds = _bounds(child);
    final wrongChild = <int>[
      for (var i = 0; i < child.length; i++)
        if (!_samePart(i, childBounds, rightBounds)) i
    ];
    final wrongRight = <int>[
      for (var i = 0; i < right.length; i++)
        if (!_samePart(i, rightBounds, childBounds)) i
    ];
    final first = wrongChild.isEmpty ? 0 : wrongChild.first;
    final why = child.length != right.length
        ? (child.length > right.length
            ? 'Du hast ${child.length} Teile, aber ich höre nur ${right.length} Silben.'
            : 'Du hast ${child.length} Teile, ich höre ${right.length} Silben.')
        : 'Bei „${child[first]}“ ist die Grenze verrutscht.';
    final selbstlautRegel = child.any((p) => !RegExp('[aeiouäöüy]', caseSensitive: false).hasMatch(p))
        ? '„${child.firstWhere((p) => !RegExp('[aeiouäöüy]', caseSensitive: false).hasMatch(p))}“ hat keinen Selbstlaut, das kann keine Silbe sein.'
        : 'Wir sprechen langsam: ${right.join(' – ')}.';
    return _turn([
      why,
      selbstlautRegel,
      'So ist es richtig: ${right.join(' – ')}.',
      'Wie viele Silben hat „$_wordText“?'
    ], [
      B.step(2, 2, title: 'Silbengrenzen prüfen'),
      B.write('child', B.syllables(child.length <= 8 ? child : child.take(8).toList()), slot: 'work'),
      for (final i in wrongChild.take(4)) B.highlight('child', part: i, color: 'red'),
      B.point('child', part: first, cue: 1),
      B.write('right', B.syllables(right), slot: 'work', cue: 2),
      for (final i in wrongRight.take(4)) B.highlight('right', part: i, color: 'green', cue: 2),
      B.arrow('child', 'right', fromPart: first, toPart: wrongRight.isEmpty ? 0 : wrongRight.first,
          label: 'richtig', cue: 2),
      B.ask('q-count', 'Wie viele Silben hat „$_wordText“?', 'number',
          expected: right.length, cue: 3),
    ]);
  }

  static List<(int, int)> _bounds(List<String> parts) {
    final out = <(int, int)>[];
    var pos = 0;
    for (final p in parts) {
      out.add((pos, pos + p.length));
      pos += p.length;
    }
    return out;
  }

  static bool _samePart(int i, List<(int, int)> mine, List<(int, int)> other) =>
      other.contains(mine[i]);

  // ------------------------------------------------------------ Pflanze

  static const _plantSteps = ['Samen', 'Wurzel', 'Keimling', 'Pflanze', 'Blüte'];

  LumoBoardTurn _startPlant() {
    _topic = LumoBoardTopic.plantGrowth;
    _wrong = 0;
    return _turn([
      'Eine Pflanze beginnt als kleiner Samen.',
      'In der Erde wächst zuerst eine Wurzel, dann der Keimling.',
      'Daraus wird eine Pflanze, und später blüht sie.',
      'Was braucht ein Samen, damit er keimt?'
    ], [
      B.step(1, 3, title: 'Vom Samen zur Pflanze', clear: true),
      B.write('proc', B.process(_plantSteps), slot: 'work'),
      B.graphic('pic', 'sachkunde.pflanze.keimung', labels: [
        B.label('Samen', .2, .82),
        B.label('Wurzel', .45, .92),
        B.label('Keimling', .7, .35),
      ]),
      B.point('proc', part: 0),
      B.highlight('proc', part: 1, cue: 1),
      B.highlight('proc', part: 2, cue: 1),
      B.point('proc', part: 2, cue: 1),
      B.highlight('proc', part: 3, cue: 2),
      B.highlight('proc', part: 4, cue: 2),
      B.ask('q-need', 'Was braucht ein Samen zum Keimen?', 'choice',
          choices: ['Wasser und Wärme', 'Nur Dunkelheit', 'Zucker'],
          expected: 'Wasser und Wärme', cue: 3),
    ]);
  }

  LumoBoardTurn _plantAnswer(LumoBoardAnswer answer) {
    final v = '${answer.value}'.toLowerCase();
    switch (answer.questionId) {
      case 'q-need':
        final water = v.contains('wasser') && !v.contains('ohne wasser') &&
            !v.contains('kein wasser');
        final heat = (v.contains('wärme') || v.contains('warm')) &&
            !v.contains('ohne wärme') && !v.contains('keine wärme') &&
            !v.contains('nicht warm');
        if (water && heat && !v.contains('nur wasser')) {
          return _turn([
            'Ja! Die meisten Samen brauchen Wasser, Luft und eine passende Temperatur.',
            'Was kommt zuerst aus dem Samen heraus?'
          ], [
            B.step(2, 3, title: 'Keimen'),
            B.write('need', B.text('Wasser + Wärme + Luft'), slot: 'side'),
            B.highlight('need', color: 'green'),
            B.point('proc', part: 1, cue: 1),
            B.ask('q-first', 'Was wächst zuerst?', 'choice',
                choices: ['Die Wurzel', 'Die Blüte'], expected: 'Die Wurzel', cue: 1),
          ]);
        }
        _wrong++;
        return _turn([
          water && !heat
              ? 'Wasser stimmt. Was gibt dem Samen im Frühling noch den richtigen Start?'
              : heat && !water
                  ? 'Wärme stimmt. Womit befeuchten wir die Erde?'
                  : v.contains('dunkel')
              ? 'Manche Samen keimen im Dunkeln. Aber ohne Wasser keimt kein Samen.'
              : v.contains('zucker')
                  ? 'Zucker braucht der Samen nicht. Seine Nahrung hat er schon in sich.'
                  : 'Denk an ein Beet im Frühling: Es wird warm, und wir gießen.',
          'Was braucht er also?'
        ], [
          B.point('pic'),
          B.ask('q-need', 'Was braucht ein Samen zum Keimen?', 'choice',
              choices: ['Wasser und Wärme', 'Nur Dunkelheit', 'Zucker'],
              expected: 'Wasser und Wärme', cue: 1),
        ]);
      case 'q-first':
        if (v.contains('wurzel')) {
          return _turn([
            'Genau, zuerst die Wurzel. Sie hält die Pflanze fest und holt Wasser.',
            'Aus der Blüte entsteht später etwas Wichtiges. Was?'
          ], [
            B.step(3, 3, title: 'Blüte und Frucht'),
            B.highlight('proc', part: 1, color: 'green'),
            B.point('proc', part: 4, cue: 1),
            B.ask('q-fruit', 'Was entsteht aus der Blüte?', 'choice',
                choices: ['Frucht mit Samen', 'Ein Stein'],
                expected: 'Frucht mit Samen', cue: 1),
          ]);
        }
        return _turn([
          'Die Blüte kommt erst viel später, wenn die Pflanze groß ist.',
          'Was braucht der Keimling zuerst, um Wasser zu holen?'
        ], [
          B.point('proc', part: 4),
          B.highlight('proc', part: 1, cue: 1),
          B.ask('q-first', 'Was wächst zuerst?', 'choice',
              choices: ['Die Wurzel', 'Die Blüte'], expected: 'Die Wurzel', cue: 1),
        ]);
      case 'q-fruit':
        if (v.contains('frucht') || v.contains('samen')) {
          return _turn([
            'Richtig! In der Frucht stecken neue Samen. So beginnt alles von vorn.'
          ], [
            B.arrow('proc', 'proc', fromPart: 4, toPart: 0, label: 'neue Samen'),
            B.highlight('proc', part: 0, color: 'green'),
          ], finished: true);
        }
        return _turn(['Ein Stein wächst nicht. Aus der Blüte wird eine Frucht, darin sind Samen.'], [
          B.point('proc', part: 4),
          B.ask('q-fruit', 'Was entsteht aus der Blüte?', 'choice',
              choices: ['Frucht mit Samen', 'Ein Stein'], expected: 'Frucht mit Samen'),
        ]);
      case 'q-resume':
        if (answer.value == true || v.startsWith('j')) {
          final back = _resume;
          _resume = null;
          if (back != null) {
            _topic = back.topic;
            final ask = (back.board['actions'] as List).last as Map;
            return _turn(['Gut, weiter mit unserer Pflanze.'], [
              B.point('proc', part: 0),
              {...ask.cast<String, Object?>(), 'cue': 0},
            ]);
          }
        }
        return _turn(['Gut, dann machen wir hier Schluss. Die Tafel bleibt offen.'], [
          B.highlight('kcard', color: 'green'),
        ], finished: true);
    }
    return _turn(['Lass uns bei der Pflanze weitermachen.'], [_reask()]);
  }

  /// Spontane Rückfrage des Kindes mitten im Gespräch (z. B. „Ist eine
  /// Kastanie auch ein Samen?“). Die offene Frage wird gemerkt und danach
  /// fortgesetzt.
  LumoBoardTurn childSays(String utterance) {
    final lower = utterance.toLowerCase();
    if (lower.contains('kastanie')) {
      return _chestnut(resumeAfter: _pendingAsk != null);
    }
    if (_pendingAsk != null && _topic == LumoBoardTopic.fraction &&
        _wantsHelp(lower) && lumoParseChildNumber(lower) == null) {
      return switch (_pendingAsk) {
        'q-fraction-blue' => _fractionNumerator(retry: true),
        'q-fraction-own' => _fractionTransfer(retry: true),
        _ => _fractionDenominator(retry: true),
      };
    }
    if (_pendingAsk != null) {
      final ausbau = _ausbauHilfe(utterance) ?? _strahlAlsHilfe(utterance);
      if (ausbau != null) return ausbau;
      final hilfe = _tafelHilfe(utterance);
      if (hilfe != null) return hilfe;
      // „Ich versteh’s nicht“ ohne Zahl: einfacher erklären statt „keine Zahl
      // verstanden“.
      if (_wantsHelp(utterance) &&
          lumoParseChildNumber(utterance) == null &&
          const {
            LumoBoardTopic.written,
            LumoBoardTopic.timesTrick,
            LumoBoardTopic.timesRow,
            LumoBoardTopic.wordClass,
            LumoBoardTopic.sentencePart,
            LumoBoardTopic.clarify,
          }.contains(_topic)) {
        final anders = tafelAnders();
        if (anders != null) return anders;
      }
    }
    if (_pendingAsk == null) return start(utterance);
    // Sonst als Antwort auf die offene Frage werten.
    final kind = _askKind();
    return respond(LumoBoardAnswer(
        questionId: _pendingAsk!, kind: kind, value: utterance));
  }

  /// „Anders erklären“ zur laufenden Aufgabe (null, wenn es nichts zu erklären gibt).
  LumoBoardTurn? erklaereAnders() => tafelAnders();

  static bool _wantsHelp(String u) => RegExp(
          r"zu schwer|versteh|weiß nicht|weiss nicht|keine ahnung|hilf|kapier|check|kann.*(nicht|ned)|anders|langsam|nochmal|noch einmal",
          caseSensitive: false)
      .hasMatch(u);

  LumoBoardAnswerKind _askKind() {
    final actions = _last?.board['actions'] as List?;
    final ask = actions?.lastOrNull;
    if (ask is Map) {
      for (final k in LumoBoardAnswerKind.values) {
        if (k.name == ask['answerKind']) return k;
      }
    }
    return LumoBoardAnswerKind.free;
  }

  LumoBoardTurn _chestnut({required bool resumeAfter}) {
    if (resumeAfter && _last != null) _resume = _last;
    final inPlant = _topic == LumoBoardTopic.plantGrowth;
    _topic = LumoBoardTopic.chestnut;
    final actions = <Map<String, Object?>>[
      B.graphic('kastanie', 'sachkunde.baum.rosskastanie', labels: [
        B.label('Samen', .55, .55),
        B.label('Fruchthülle', .2, .2),
      ]),
      B.write('kcard', B.card('Kastanie', 'Samen der Rosskastanie'), slot: 'side', cue: 1),
      if (inPlant) B.arrow('kcard', 'proc', toPart: 0, label: 'ist ein Samen', cue: 1),
      B.highlight('kastanie', part: 0, cue: 1),
      if (resumeAfter)
        B.ask('q-resume', 'Weiter mit der Pflanze?', 'yesNo', cue: 2)
      else
        B.ask('q-plant', 'Wollen wir schauen, wie daraus ein Baum wächst?', 'yesNo', cue: 2),
    ];
    final t = _turn([
      'Gute Frage! Die braune Kastanie ist ein Samen.',
      'Bei der Rosskastanie steckt sie in einer stacheligen Hülle, das ist die Frucht. '
          'Aus dem Samen kann ein neuer Baum keimen.',
      resumeAfter ? 'Wollen wir mit unserer Pflanze weitermachen?' : 'Wollen wir das anschauen?'
    ], actions);
    _topic = resumeAfter && _resume != null ? LumoBoardTopic.plantGrowth : LumoBoardTopic.chestnut;
    return t;
  }

  // ------------------------------------------------------------ Bäume

  LumoBoardTurn _startTrees() {
    _topic = LumoBoardTopic.fruitTrees;
    return _turn([
      'Gute Frage! Das Wort Frucht hat zwei Bedeutungen.',
      'Im Alltag meinen wir Obst, das man essen kann.',
      'Pflanzenforscher nennen alles Frucht, was aus einer Blüte mit Samen wird.',
      'Was meinst du?'
    ], [
      B.step(1, 2, title: 'Was ist eine Frucht?', clear: true),
      B.write('frucht', B.card('Frucht', 'zwei Bedeutungen'), slot: 'title'),
      B.write('obst', B.card('Alltag', 'Obst zum Essen'), slot: 'work', cue: 1),
      B.write('bluete', B.card('Forscher', 'aus der Blüte, mit Samen'), slot: 'work', cue: 2),
      B.arrow('frucht', 'obst', cue: 1),
      B.arrow('frucht', 'bluete', cue: 2),
      B.ask('q-meaning', 'Was meinst du?', 'choice',
          choices: ['Obst zum Essen', 'Wie Forscher'], cue: 3),
    ]);
  }

  LumoBoardTurn _treeAnswer(LumoBoardAnswer answer) {
    final v = '${answer.value}'.toLowerCase();
    switch (answer.questionId) {
      case 'q-meaning':
        final obst = v.contains('obst') || v.contains('essen') || v.contains('alltag');
        final bot = v.contains('forsch') || v.contains('botan') || v.contains('wissenschaft');
        if (obst && !bot) {
          return _turn([
            'Obstbäume sind zum Beispiel Apfel, Birne, Kirsche, Marille und Zwetschke.',
            'Übrigens: Für Forscher tragen auch Eiche und Ahorn Früchte, nur essen wir sie nicht.',
            'Willst du wissen, warum?'
          ], [
            B.step(2, 2, title: 'Obstbäume', clear: true, keep: ['frucht']),
            B.graphic('baum', 'sachkunde.baum.apfelbaum'),
            B.write('obst', B.text('Apfel, Birne, Kirsche, Marille'), slot: 'work'),
            B.write('note', B.card('Zwetschke', 'auch ein Obstbaum'), slot: 'work'),
            B.write('hint', B.card('Eichel', 'Frucht, aber kein Obst'), slot: 'side', cue: 1),
            B.ask('q-why', 'Willst du wissen, warum?', 'yesNo', cue: 2),
          ]);
        }
        if (bot && !obst) return _botanical();
        return _turn([
          'Ich bin nicht sicher, was du meinst.',
          'Meinst du Obst zum Essen, oder wie Forscher es meinen?'
        ], [
          B.point('frucht'),
          B.ask('q-meaning', 'Was meinst du?', 'choice',
              choices: ['Obst zum Essen', 'Wie Forscher'], cue: 1),
        ]);
      case 'q-why':
        if (answer.value == true || v.startsWith('j')) return _botanical();
        return _turn(['Gut! Dann genieß deinen nächsten Apfel.'], [
          B.highlight('baum', color: 'green'),
        ], finished: true);
      case 'q-conifer':
        final no = answer.value == false || v.startsWith('n');
        if (no) {
          return _turn([
            'Richtig! Nadelbäume haben Zapfen. Ihre Samen liegen frei an den Schuppen, ohne Frucht.'
          ], [
            B.highlight('nadel', color: 'green'),
          ], finished: true);
        }
        return _turn([
          'Nicht ganz. Nadelbäume haben Zapfen. Die Samen liegen frei, ohne Frucht drumherum.',
          'Also: Hat ein Nadelbaum echte Früchte?'
        ], [
          B.point('nadel'),
          B.ask('q-conifer', 'Hat ein Nadelbaum echte Früchte?', 'yesNo', expected: false, cue: 1),
        ]);
    }
    return _turn(['Lass uns noch einmal schauen.'], [_reask()]);
  }

  LumoBoardTurn _botanical() => _turn([
        'Für Forscher ist eine Frucht das, was aus der Blüte wird und die Samen umhüllt.',
        'Darum tragen alle Laubbäume Früchte: der Apfelbaum, aber auch Eiche, Ahorn und Kastanie.',
        'Nadelbäume sind anders: Sie haben Zapfen.',
        'Hat ein Nadelbaum echte Früchte?'
      ], [
        B.step(2, 2, title: 'Frucht wie Forscher', clear: true, keep: ['frucht']),
        B.graphic('bluete', 'sachkunde.baum.bluete_frucht',
            labels: [B.label('Blüte', .15, .2), B.label('Frucht', .8, .2)]),
        B.write('obst', B.text('Apfel, Eichel, Ahorn, Kastanie'), slot: 'work', cue: 1),
        B.graphic('nadel', 'sachkunde.baum.nadelbaum_zapfen',
            labels: [B.label('Zapfen', .62, .6)], cue: 2),
        B.ask('q-conifer', 'Hat ein Nadelbaum echte Früchte?', 'yesNo',
            expected: false, cue: 3),
      ]);

  // ------------------------------------------------------------ Antwort

  /// Nächster Schritt passend zur tatsächlichen Antwort des Kindes.
  LumoBoardTurn respond(LumoBoardAnswer answer) {
    if (answer.questionId == 'q-plant') {
      if (answer.value == true || '${answer.value}'.toLowerCase().startsWith('j')) {
        return _startPlant();
      }
      return _turn(['Gut, dann bleibt die Kastanie an der Tafel.'], [
        B.highlight('kcard', color: 'green'),
      ], finished: true);
    }
    if (answer.questionId == 'q-topic') {
      final v = '${answer.value}'.toLowerCase();
      return _turn([
        v.contains('rechn')
            ? 'Sag mir die Rechnung, zum Beispiel 8 plus 7.'
            : v.contains('wört')
                ? 'Sag mir ein Wort, das wir in Silben trennen.'
                : 'Frag mich etwas über Pflanzen oder Bäume.'
      ], [B.write('note', B.text('Ich höre zu'), slot: 'title')]);
    }
    if (answer.questionId == 'q-read-along' &&
        _topic == LumoBoardTopic.syllables) {
      return _gradeOneReadAlongAnswer(answer);
    }
    if (answer.questionId == 'q-small') {
      return _startArithmetic(8, '+', 7);
    }
    final ausbau = _ausbauRespond(answer);
    if (ausbau != null) return ausbau;
    final tafel = _tafelRespond(answer);
    if (tafel != null) return tafel;
    return switch (_topic) {
      LumoBoardTopic.bridgeTen ||
      LumoBoardTopic.addition ||
      LumoBoardTopic.subtraction ||
      LumoBoardTopic.multiplication ||
      LumoBoardTopic.division =>
        _arithmeticAnswer(answer),
      LumoBoardTopic.fraction => _fractionAnswer(answer),
      LumoBoardTopic.syllables => _syllableAnswer(answer),
      LumoBoardTopic.plantGrowth || LumoBoardTopic.chestnut => _plantAnswer(answer),
      LumoBoardTopic.fruitTrees => _treeAnswer(answer),
      _ => start('${answer.value}'),
    };
  }
}

/// A clearly stated proper fraction, separate from ordinary division.
(int, int)? lumoProperFractionQuestion(String question) {
  final q = question.toLowerCase();
  if (q.length > 180) return null;
  final numeric = RegExp(r'\b(\d{1,2})\s*/\s*(\d{1,2})\b').allMatches(q).toList();
  if (numeric.length > 1 || RegExp(r'[+×*÷=]|\d\s*[-−]\s*\d').hasMatch(q)) return null;
  int? a, b;
  if (numeric.length == 1) {
    final m = numeric.single;
    a = int.parse(m[1]!);
    b = int.parse(m[2]!);
  } else {
    final word = RegExp(
      r'\b(ein(?:e|s)?|zwei|drei|vier|fünf|sechs|sieben|acht|neun)\s+(halb(?:e|es)?|drittel|viertel|fünftel|sechstel|siebtel|achtel|neuntel|zehntel)\b',
    ).firstMatch(q);
    if (word == null || RegExp(r'stunden?|uhr|minuten?|kilometer').hasMatch(q)) return null;
    a = word[1]!.startsWith('ein') ? 1 : lumoParseChildNumber(word[1]);
    b = word[2]!.startsWith('halb') ? 2 : const {
      'drittel': 3, 'viertel': 4, 'fünftel': 5, 'sechstel': 6,
      'siebtel': 7, 'achtel': 8, 'neuntel': 9, 'zehntel': 10,
    }[word[2]];
  }
  if (a == null || b == null || a < 1 || a >= b || b > 10) return null;
  return (a, b);
}

/// Bequemer Helfer für Bot 2/Tests: Turn sofort komplett auf eine Szene
/// anwenden (ohne Sprachsynchronisierung).
LumoBoardScene lumoApplyTurn(LumoBoardPlayer player, LumoBoardTurn turn) {
  final r = player.load(turn.board);
  if (r.envelope != null) player.playAll();
  return player.scene;
}
