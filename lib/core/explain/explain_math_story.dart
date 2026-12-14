import 'explain_math.dart';
import 'explain_text.dart';
import 'lumo_explain_model.dart';

/// Rechengeschichten, Sachaufgaben und Diagramm-Rechnungen. Der Rechenweg
/// stammt aus der geprüften Lösung der Aufgabe; genannt werden nur die Zahlen
/// der Geschichte, nie ein Zwischenergebnis und nie das Ergebnis.
LumoTaskExplanation? explainMathStory(MathBuild b, String p) {
  final calcs = _parse(b.t.solution);
  if (calcs.isEmpty) return null;
  final question = _question(p);
  if (question == null) return null;

  final money = calcs.any((c) => c.terms.any((t) => t.unit == '€'));
  final used = <String>[];
  for (final c in calcs) {
    for (final t in c.terms) {
      if (!t.inter && !used.contains(t.shown)) used.add(t.shown);
    }
  }
  if (used.isEmpty) return null;
  final spare = _spareNumbers(p, calcs);
  final first = 'Such ${money ? 'die Geldbeträge' : 'die Zahlen'} in der '
      'Geschichte: ${Ex.und(used)}. Sag zu '
      '${money ? 'jedem Betrag' : 'jeder Zahl'}, wofür '
      '${money ? 'er' : 'sie'} steht.'
      '${spare ? ' Achtung: Nicht jede Zahl wird gebraucht.' : ''}';

  if (calcs.length == 1) return _single(b, p, question, calcs.single, first);

  final fresh = [
    for (final c in calcs)
      if (c.terms.every((t) => !t.inter)) c,
  ];
  if (fresh.isEmpty) return null;
  final plan = <String>[
    'Rechne zuerst ${[for (final c in fresh) c.text].join(' und ')}.',
    for (final c in calcs)
      if (!fresh.contains(c)) _next(c),
  ];
  final lead = fresh.first;
  return b.make(
    way: 'Schritt für Schritt: ${calcs.length} Rechnungen',
    goal: 'Du beantwortest die Frage: „$question“',
    s1: first,
    s2: [
      'Die Aufgabe hat mehrere Schritte. Beginne mit ${lead.text}: '
          '${_meaningShort(lead.op)}',
      'Die Aufgabe hat mehrere Schritte. Überlege zuerst, was am Anfang '
          'passiert: ${_meaningShort(lead.op)}',
    ],
    s3: [
      plan.join(' '),
      'Rechne die Schritte der Reihe nach. Schreib jedes Zwischenergebnis '
          'auf und rechne damit weiter.',
    ],
    check: 'Schreib zu jedem Zwischenergebnis dazu, was es zählt. '
        'Beantwortet dein letzter Schritt wirklich die Frage?',
    anchors: used,
    model: SequenceModel(
      [
        for (final c in fresh) c.text,
        for (final c in calcs)
          if (!fresh.contains(c)) _chip(c),
        '?',
      ],
      gapIndex: calcs.length,
    ),
  );
}

class _Term {
  const _Term(this.number, this.unit, this.inter);
  final String number;
  final String unit;

  /// Zwischenergebnis einer früheren Rechnung.
  final bool inter;

  String get shown => unit.isEmpty ? number : '$number $unit';
  num? get value => num.tryParse(number.replaceAll(',', '.'));
}

class _Calc {
  const _Calc(this.terms, this.op, this.result);
  final List<_Term> terms;

  /// „+“, „−“, „·“ oder „:“.
  final String op;
  final String? result;

  String get text => [for (final t in terms) t.shown].join(' $op ');
}

const _num = r'\d+(?:,\d+)?';
const _unit =
    r'(?:\s?(€|kg|g|cm|ml|Minuten|Minute|Stunden|Stunde|Grad)(?![A-Za-zäöüß]))?';
const _op = r'(\+|\s[−–-]\s|·|×|\s:\s|\bplus\b|\bminus\b|\bmal\b)';
final _expr = RegExp(
    '($_num)$_unit((?:\\s*$_op\\s*$_num$_unit)+)'
    '(?:\\s*(?:=|sind|ergibt|ergeben)\\s*($_num))?');
final _tail = RegExp('$_op\\s*($_num)$_unit');

String _normal(String op) => switch (op.trim()) {
      '+' || 'plus' => '+',
      '·' || '×' || 'mal' => '·',
      ':' => ':',
      _ => '−',
    };

List<_Calc> _parse(String solution) {
  // Nach „denn“ oder „Probe“ folgt nur noch die Gegenrechnung.
  final cut = RegExp(r'\b(denn|Probe)\b').firstMatch(solution);
  if (cut != null) solution = solution.substring(0, cut.start);
  final results = <String>{};
  final out = <_Calc>[];
  for (final m in _expr.allMatches(solution)) {
    final tails = _tail.allMatches(m[3]!).toList();
    if (tails.isEmpty) continue;
    final ops = {for (final t in tails) _normal(t[1]!)};
    if (ops.length != 1) continue;
    final terms = <_Term>[
      _Term(m[1]!, m[2] ?? '', results.contains(m[1])),
      for (final t in tails)
        _Term(t[2]!, t[3] ?? '', results.contains(t[2])),
    ];
    final result = m[m.groupCount];
    out.add(_Calc(terms, ops.single, result));
    if (result != null) results.add(result);
    if (out.length == 4) break;
  }
  return out;
}

String? _question(String p) {
  final line = p.trim().split('\n').last.trim();
  final sentences = RegExp(r'[^.!?]*\?').allMatches(line).toList();
  if (sentences.isEmpty) return null;
  final q = sentences.last[0]!.trim();
  return q.length > 150 ? null : q;
}

bool _spareNumbers(String p, List<_Calc> calcs) {
  final used = {
    for (final c in calcs)
      for (final t in c.terms) t.number,
  };
  // „4a“ ist ein Klassenname und keine Menge.
  return RegExp('$_num(?![A-Za-z\\d])')
      .allMatches(p)
      .any((m) => !used.contains(m[0]) && m[0] != '1');
}

String _meaningShort(String op) => switch (op) {
      '+' => 'Hier wird zusammengezählt.',
      '−' => 'Hier geht etwas weg.',
      '·' => 'Hier gibt es mehrmals gleich viel.',
      _ => 'Hier wird gerecht verteilt.',
    };

String _next(_Calc c) {
  final inter = [for (final t in c.terms) t.inter];
  final a = c.terms.first, z = c.terms.last;
  if (c.terms.length != 2) {
    final known = [
      for (final t in c.terms)
        if (!t.inter) t.shown,
    ];
    return 'Rechne dann mit dem Zwischenergebnis weiter: '
        '${c.op == '+' ? 'plus' : c.op == '−' ? 'minus' : c.op == '·' ? 'mal' : 'geteilt durch'} '
        '${Ex.und(known)}.';
  }
  if (inter[0] && inter[1]) {
    return switch (c.op) {
      '+' => 'Zähle beide Zwischenergebnisse zusammen.',
      '−' => 'Zieh das kleinere Zwischenergebnis vom größeren ab.',
      '·' => 'Nimm beide Zwischenergebnisse miteinander mal.',
      _ => 'Teile das erste Zwischenergebnis durch das zweite.',
    };
  }
  if (inter[0]) {
    return switch (c.op) {
      '+' => 'Zähle dann ${z.shown} dazu.',
      '−' => 'Nimm dann ${z.shown} weg.',
      '·' => 'Nimm das Zwischenergebnis dann mal ${z.shown}.',
      _ => 'Teile das Zwischenergebnis dann durch ${z.shown}.',
    };
  }
  if (inter[1]) {
    return switch (c.op) {
      '+' => 'Zähle dann ${a.shown} dazu.',
      '−' => 'Zieh das Zwischenergebnis dann von ${a.shown} ab.',
      '·' => 'Nimm das Zwischenergebnis dann mal ${a.shown}.',
      _ => 'Teile ${a.shown} dann durch das Zwischenergebnis.',
    };
  }
  return 'Rechne auch ${c.text}.';
}

String _chip(_Calc c) {
  final known = [
    for (final t in c.terms)
      if (!t.inter) t.shown,
  ];
  if (known.isEmpty) return c.op == '+' ? 'zusammen' : c.op;
  if (c.op == '−' && c.terms.length == 2 && c.terms.last.inter) {
    return '${known.first} − …';
  }
  return '${c.op} ${known.join(' ${c.op} ')}';
}

LumoTaskExplanation? _single(
    MathBuild b, String p, String question, _Calc c, String first) {
  final a = c.terms.first, z = c.terms.last;
  final ints = c.terms.every((t) => t.value is int);
  if (c.terms.length > 2) {
    if (c.op != '+') return null;
    return b.make(
      way: 'Alles zusammenzählen',
      goal: 'Du beantwortest die Frage: „$question“',
      s1: first,
      s2: 'Alle ${c.terms.length} Zahlen werden zusammengezählt: '
          '${c.text}.',
      s3: 'Rechne Schritt für Schritt: erst zwei Zahlen, dann die nächste '
          'dazu. Such Zahlen, die zusammen einen vollen Zehner ergeben.',
      check: 'Zähle zur Probe in anderer Reihenfolge zusammen. Kommt '
          'dasselbe heraus?',
      anchors: [for (final t in c.terms) t.shown],
      model: BarModel(
        [for (final t in c.terms) BarPart(t.shown, t.value)],
        whole: const BarPart('zusammen', null),
      ),
    );
  }
  final String way, meaning, check;
  final Object how;
  ExplainModel? model;
  switch (c.op) {
    case '+':
      way = 'Zusammenzählen';
      meaning = p.contains('zusammen')
          ? 'In der Frage steht „zusammen“: Beides wird zusammengezählt. '
              'Das ist eine Plus-Aufgabe.'
          : 'Es kommt etwas dazu. Die Menge wird größer: Das ist eine '
              'Plus-Aufgabe.';
      how = 'Rechne ${c.text}. ${_howPlus(a, z, ints)}';
      check = 'Überschlage: Dein Ergebnis muss größer sein als ${a.shown} '
          'und größer als ${z.shown}.';
      model = BarModel(
        [BarPart(a.shown, a.value), BarPart(z.shown, z.value)],
        whole: const BarPart('zusammen', null),
      );
    case '−':
      final change = RegExp(r'Wechselgeld|zurück\?').hasMatch(p);
      final diff = RegExp(
              r'mehr als|länger\?|Unterschied|wärmer|Wie viel mehr|mehr da')
          .hasMatch(p);
      final missing = RegExp(r'fehl|noch warten|wartet er noch').hasMatch(p);
      way = change
          ? 'Vom bezahlten Geld abziehen'
          : diff
              ? 'Den Unterschied finden'
              : missing
                  ? 'Ergänzen, was fehlt'
                  : 'Wegnehmen';
      meaning = change
          ? 'Wechselgeld ist, was vom bezahlten Geld übrig bleibt: '
              'bezahlter Betrag minus Preis.'
          : diff
              ? 'Du vergleichst zwei Mengen. Den Unterschied findest du, '
                  'indem du die kleinere von der größeren abziehst.'
              : missing
                  ? 'Gesucht ist, was noch fehlt. Das findest du mit Minus '
                      'oder indem du von ${z.shown} bis ${a.shown} '
                      'weiterzählst.'
                  : 'Es geht etwas weg. Die Menge wird kleiner: Das ist '
                      'eine Minus-Aufgabe.';
      how = change || diff || missing
          ? 'Rechne ${c.text}. Du kannst auch von ${z.shown} bis '
              '${a.shown} weiterzählen und schauen, wie weit es ist.'
          : 'Rechne ${c.text}. ${_howMinus(a, z, ints)}';
      check = 'Probe: dein Ergebnis plus ${z.shown} muss wieder ${a.shown} '
          'ergeben.';
      model = BarModel(
        [BarPart(z.shown, z.value), const BarPart('?', null)],
        whole: BarPart(a.shown, a.value),
      );
    case '·':
      way = 'Mehrmals gleich viel';
      meaning = 'Es gibt mehrmals gleich viel: ${a.number}-mal ${z.shown}. '
          'Das ist eine Malaufgabe.';
      final x = a.value, y = z.value;
      how = x is int && y is int && x <= 10 && y <= 10
          ? 'Rechne ${c.text}. Zähle in ${y}er-Schritten, '
              '${x == 1 ? 'einen Schritt' : '$x Schritte'} lang.'
          : x is int && y is int
              ? 'Rechne ${c.text}. Zerlege die größere Zahl in Zehner und '
                  'Einer und nimm jeden Teil einzeln mal.'
              : 'Rechne ${c.text}. Zähle ${z.shown} so oft zusammen, wie '
                  'die erste Zahl sagt.';
      check = 'Probe: Zähle ${z.shown} ${a.number}-mal zusammen. Kommt '
          'dasselbe heraus?';
      model = x is int && y is int && x <= 10 && y <= 10
          ? ObjectsModel(
              [for (var i = 0; i < x; i++) ObjectGroup('${i + 1}', y)],
              relation: ObjectsRelation.equalGroups,
            )
          : x is int
              ? BarModel(
                  [
                    for (var i = 0; i < x && i < 10; i++)
                      BarPart(z.shown, y),
                  ],
                  whole: const BarPart('zusammen', null),
                )
              : null;
    default:
      way = 'Gerecht verteilen';
      meaning = 'Hier wird gerecht verteilt: ${a.shown} auf ${z.number} '
          'gleiche Teile. Das ist eine Geteilt-Aufgabe.';
      how = 'Rechne ${c.text}. Frag dich: Wie oft passt ${z.number} in '
          '${a.number}? Die passende Malaufgabe hilft dir.';
      check = 'Probe: dein Ergebnis mal ${z.number} muss wieder ${a.shown} '
          'ergeben.';
      final parts = z.value;
      model = parts is int
          ? BarModel(
              [
                for (var i = 0; i < parts && i < 10; i++)
                  const BarPart('?', null),
              ],
              whole: BarPart(a.shown, a.value),
            )
          : null;
  }
  return b.make(
    way: way,
    goal: 'Du beantwortest die Frage: „$question“',
    s1: first,
    s2: meaning,
    s3: how,
    check: check,
    anchors: [a.shown, '${c.op} ${z.shown}'],
    model: model,
  );
}

String _howPlus(_Term a, _Term z, bool ints) {
  if (!ints) {
    return 'Rechne zuerst die Stellen hinter dem Komma, dann die Stellen '
        'davor. Komma steht unter Komma.';
  }
  final x = a.value as int, y = z.value as int;
  final big = x >= y ? x : y, small = x >= y ? y : x;
  if (x + y <= 20) {
    return 'Beginne bei der größeren Zahl $big und zähle $small weiter.';
  }
  if (x + y <= 100) {
    final tens = small ~/ 10 * 10, ones = small % 10;
    return tens > 0 && ones > 0
        ? 'Zerlege $small in $tens und $ones: erst die Zehner dazu, dann '
            'die Einer.'
        : 'Beginne bei $big und rechne die Zehner und die Einer getrennt.';
  }
  return 'Schreib die Zahlen untereinander und rechne Stelle für Stelle '
      'von rechts.';
}

String _howMinus(_Term a, _Term z, bool ints) {
  if (!ints) {
    return 'Rechne zuerst die Stellen hinter dem Komma, dann die Stellen '
        'davor. Komma steht unter Komma.';
  }
  final x = a.value as int, y = z.value as int;
  if (x <= 20) {
    return 'Geh von $x genau $y ${y == 1 ? 'Schritt' : 'Schritte'} zurück.';
  }
  if (x <= 100) {
    return y >= 10
        ? 'Nimm zuerst die Zehner von $y weg, dann die Einer.'
        : 'Geh zuerst zurück bis zum Zehner, dann den Rest.';
  }
  return 'Schreib die Zahlen untereinander und rechne Stelle für Stelle '
      'von rechts.';
}
