import '../half_plus_quarter.dart';
import 'explain_math_world.dart';
import 'explain_text.dart';
import 'lumo_explain_guard.dart';
import 'lumo_explain_model.dart';

/// Mathematik: Erklärungen aus den Zahlen der Aufgabe. Jede Stufe ist ein
/// neuer Schritt; das Ergebnis wird nie genannt.
LumoTaskExplanation? explainMath(ExplainInput t) {
  final p = t.prompt.trim();
  final b = MathBuild(t);
  return _arithmetic(b, p) ??
      _decimal(b, p) ??
      _fraction(b, p) ??
      _compare(b, p) ??
      _quantity(b, p) ??
      _numberWord(b, p) ??
      _row(b, p) ??
      _wall(b, p) ??
      _placeholder(b, p) ??
      _riddle(b, p) ??
      _placeValue(b, p) ??
      _parity(b, p) ??
      _partOf(b, p) ??
      _fits(b, p) ??
      _million(b, p) ??
      explainMathWorld(b, p);
}

/// Baut eine Erklärung und wählt bei jedem Text die erste Fassung, die die
/// Lösung nicht verrät.
class MathBuild {
  MathBuild(this.t);
  final ExplainInput t;

  String pick(Object text) {
    if (text is String) return text;
    final options = text as List<String>;
    return options.firstWhere(
      (o) => !LumoExplainGuard.leaks(t, o),
      orElse: () => options.last,
    );
  }

  LumoTaskExplanation make({
    required String way,
    required Object goal,
    required Object s1,
    required Object s2,
    required Object s3,
    required Object check,
    required List<String> anchors,
    ExplainModel? model,
  }) {
    final safe = [
      for (final a in anchors)
        if (a.trim().isNotEmpty && !LumoExplainGuard.leaks(t, a)) Ex.label(a),
    ];
    return LumoTaskExplanation(
      way: way,
      goal: pick(goal),
      steps: [pick(s1), pick(s2), pick(s3)],
      check: pick(check),
      anchors: safe.isEmpty ? [Ex.label(t.unit)] : safe.take(4).toList(),
      model: model,
    );
  }
}

final _calc = RegExp(
  r'^(?:(Schriftlich|Blitzlicht):\s*|Rechne\s+)?(\d{1,7})\s*([+\-−–×x·*:÷])\s*(\d{1,7})\s*(?:=\s*\?)?\s*[.!?]?$',
  caseSensitive: false,
);

/// Rundet auf die vorderste Stelle: 283 → 300, 4189 → 4000.
int _rough(int n) {
  var unit = 1;
  while (n ~/ unit >= 10) {
    unit *= 10;
  }
  return ((n + unit ~/ 2) ~/ unit) * unit;
}

int _digit(int n, int place) {
  var value = n;
  for (var i = 0; i < place; i++) {
    value ~/= 10;
  }
  return value % 10;
}

LumoTaskExplanation? _arithmetic(MathBuild b, String p) {
  final m = _calc.firstMatch(p);
  if (m == null) return null;
  final written = (m[1] ?? '').toLowerCase() == 'schriftlich';
  final x = int.parse(m[2]!), y = int.parse(m[4]!);
  return switch (m[3]!.toLowerCase()) {
    '+' => _plus(b, x, y, written),
    '-' || '−' || '–' => x >= y ? _minus(b, x, y, written) : null,
    '×' || 'x' || '·' || '*' => _times(b, x, y, written, m[3]!),
    _ => y == 0 ? null : _divide(b, x, y, written),
  };
}

LumoTaskExplanation _plus(MathBuild b, int x, int y, bool written) {
  final sum = x + y;
  if (!written && sum <= 20) {
    final big = x >= y ? x : y, small = x >= y ? y : x;
    final crossing = x < 10 && y < 10 && sum > 10;
    final zero = x == 0 || y == 0;
    return b.make(
      way: crossing
          ? 'Erst bis zur 10, dann weiter'
          : 'Von der größeren Zahl weiterzählen',
      goal: 'Du suchst, wie viele es sind, wenn zu $x noch $y dazukommen.',
      s1: 'Leg $x Kugeln hin. Dann kommen $y Kugeln dazu.',
      s2: zero
          ? 'Null heißt: Es kommt nichts dazu. Schau, was mit der anderen '
              'Zahl passiert.'
          : crossing
              ? 'Von $x bis zur 10 fehlen ${10 - x}. Hol sie dir aus der $y.'
              : 'Beginne bei der größeren Zahl $big. Zähle von dort $small '
                  'Schritte weiter.',
      s3: zero
          ? 'Plus null verändert die Menge nicht. Wie viele Kugeln liegen '
              'also da?'
          : crossing
              ? [
                  'Der Zehner ist voll. Von der $y sind noch ${y - (10 - x)} '
                      'übrig. Zähle sie zur 10 dazu.',
                  'Der Zehner ist voll. Zähle den Rest der $y zur 10 dazu.',
                ]
              : 'Zeig für jeden Schritt einen Finger. Bei '
                  '${small == 1 ? 'einem Finger' : '$small Fingern'} bist du '
                  'am Ziel. Wo stehst du?',
      check: 'Rechne andersherum: $y + $x. Kommt dasselbe heraus?',
      anchors: ['$x', '+ $y'],
      model: ObjectsModel([
        ObjectGroup('Zuerst', x),
        ObjectGroup('Dazu', y),
      ], relation: ObjectsRelation.join),
    );
  }
  if (!written && sum <= 100) {
    final tens = y ~/ 10 * 10, ones = y % 10;
    final nextTen = (x ~/ 10 + 1) * 10;
    final crossing = tens == 0 && x % 10 != 0 && x % 10 + ones > 10;
    return b.make(
      way: tens > 0 && ones > 0
          ? 'Erst die Zehner, dann die Einer'
          : crossing
              ? 'Erst bis zum Zehner, dann weiter'
              : 'Stelle für Stelle',
      goal: 'Du suchst die Summe von $x und $y.',
      s1: tens > 0 && ones > 0
          ? 'Zerlege $y in $tens und $ones: erst die Zehner, dann die Einer.'
          : ones == 0
              ? '$y sind ${tens ~/ 10 == 1 ? 'ein ganzer Zehner' : '${tens ~/ 10} ganze Zehner'}. '
                  'Bei $x ändert sich nur die Zehnerstelle.'
              : 'Zu $x kommen $ones Einer dazu. Schau auf die Einerstelle '
                  'von $x.',
      s2: tens > 0
          ? 'Spring von $x in Zehnerschritten weiter: '
              '${tens ~/ 10 == 1 ? 'einmal' : '${tens ~/ 10}-mal'} plus 10.'
          : crossing
              ? 'Von $x bis zum nächsten Zehner $nextTen fehlen '
                  '${nextTen - x}.'
              : 'Rechne nur mit den Einern: ${x % 10} + $ones. Die Zehner '
                  'bleiben stehen.',
      s3: tens > 0 && ones > 0
          ? 'Nach den Zehnern stehst du bei ${x + tens}. Jetzt '
              '${ones == 1 ? 'kommt noch 1 Einer' : 'kommen noch $ones Einer'} '
              'dazu.'
          : ones == 0
              ? 'Rechne ${x ~/ 10} Zehner plus ${tens ~/ 10} Zehner. Die '
                  'Einer von $x bleiben, wie sie sind.'
              : crossing
                  ? 'Zerlege $ones in ${nextTen - x} und '
                      '${ones - (nextTen - x)}: erst bis $nextTen, dann den '
                      'Rest dazu.'
                  : 'Zähle von $x mit den Fingern $ones Schritte weiter. Wo '
                      'landest du?',
      check: 'Rechne zur Probe zurück: dein Ergebnis minus $y muss $x '
          'ergeben.',
      anchors: ['$x', '$y', if (tens > 0 && ones > 0) '$tens und $ones'],
      model: NumberLineModel(
        from: x ~/ 10 * 10,
        // Immer über das Ergebnis hinaus: Das Ende des Strahls verrät nichts.
        to: (sum ~/ 10 + 1) * 10,
        step: 10,
        marks: [x],
        hidden: [sum],
        jumps: [
          if (tens > 0 && ones > 0) LineJump(x, x + tens, '+$tens'),
          if (tens > 0 && ones > 0)
            LineJump(x + tens, sum, '+$ones')
          else
            LineJump(x, sum, '+$y'),
        ],
      ),
    );
  }
  final carry = x % 10 + y % 10 >= 10;
  return b.make(
    way: 'Schriftlich: Stelle für Stelle',
    goal: 'Du rechnest $x + $y, Stelle für Stelle von rechts nach links.',
    s1: 'Schreib $x und $y untereinander: Einer unter Einer, Zehner unter '
        'Zehner.',
    s2: 'Beginne rechts bei den Einern: ${x % 10} + ${y % 10}. '
        '${carry ? 'Das sind zehn oder mehr: Schreib nur die Einer an und merk dir 1.' : 'Das passt in die Einerstelle. Du musst dir nichts merken.'}',
    s3: 'Jetzt die Zehner: ${_digit(x, 1)} + ${_digit(y, 1)}'
        '${carry ? ' und die gemerkte 1' : ''}. Rechne danach jede weitere '
        'Stelle genauso.',
    check: [
      'Überschlage: ungefähr ${_rough(x)} + ${_rough(y)}. Liegt dein '
          'Ergebnis in der Nähe?',
      'Rechne zur Probe zurück: dein Ergebnis minus $y muss $x ergeben.',
    ],
    anchors: ['$x', '$y', 'Einer: ${x % 10} + ${y % 10}'],
    model: ColumnModel(['$x', '$y'], '+'),
  );
}

LumoTaskExplanation _minus(MathBuild b, int x, int y, bool written) {
  if (!written && x <= 20) {
    final crossing = x > 10 && y < 10 && x - y < 10 && y > x - 10;
    final zero = y == 0;
    return b.make(
      way: crossing
          ? 'Erst zurück zur 10, dann weiter'
          : 'Wegnehmen und zurückzählen',
      goal: 'Du suchst, wie viele übrig bleiben, wenn von $x '
          '${y == 1 ? 'eines weggeht' : 'genau $y weggehen'}.',
      s1: zero
          ? 'Leg $x Kugeln hin. Null wegnehmen heißt: Du nimmst keine weg.'
          : 'Leg $x Kugeln hin. $y davon nimmst du weg.',
      s2: zero
          ? 'Schau auf deine Kugeln: Hat sich etwas verändert?'
          : crossing
              ? 'Nimm zuerst ${x - 10} weg. Dann bist du genau bei 10.'
              : 'Geh von $x genau $y '
                  '${y == 1 ? 'Schritt' : 'Schritte'} zurück. Zeig für '
                  'jeden Schritt einen Finger.',
      s3: zero
          ? 'Minus null lässt die Menge, wie sie ist. Wie viele Kugeln '
              'liegen da?'
          : crossing
              ? [
                  'Von den $y fehlen noch ${y - (x - 10)}. Geh von der 10 '
                      'so viele Schritte zurück.',
                  'Von den $y ist noch ein Rest wegzunehmen. Geh von der '
                      '10 so viele Schritte zurück.',
                ]
              : 'Dreh die Aufgabe um: Welche Zahl und $y ergeben zusammen '
                  '$x?',
      check: 'Zähle zur Probe: dein Ergebnis plus $y muss wieder $x '
          'ergeben.',
      anchors: ['$x', '− $y'],
      model: ObjectsModel(
        [ObjectGroup('Am Anfang', x, crossed: y)],
        relation: ObjectsRelation.take,
      ),
    );
  }
  if (!written && x <= 100) {
    final tens = y ~/ 10 * 10, ones = y % 10;
    final lowTen = x ~/ 10 * 10;
    final crossing = tens == 0 && x % 10 != 0 && x % 10 < ones;
    return b.make(
      way: tens > 0 && ones > 0
          ? 'Erst die Zehner, dann die Einer'
          : crossing
              ? 'Erst zurück zum Zehner, dann weiter'
              : 'Stelle für Stelle',
      goal: 'Du suchst, was von $x bleibt, wenn du $y wegnimmst.',
      s1: tens > 0 && ones > 0
          ? 'Zerlege $y in $tens und $ones: Nimm zuerst die Zehner weg, '
              'dann die Einer.'
          : ones == 0
              ? '$y sind ${tens ~/ 10 == 1 ? 'ein ganzer Zehner' : '${tens ~/ 10} ganze Zehner'}. '
                  'Bei $x ändert sich nur die Zehnerstelle.'
              : 'Von $x gehen $ones Einer weg. Schau auf die Einerstelle '
                  'von $x.',
      s2: tens > 0
          ? 'Spring von $x in Zehnerschritten zurück: '
              '${tens ~/ 10 == 1 ? 'einmal' : '${tens ~/ 10}-mal'} minus 10.'
          : crossing
              ? 'Geh von $x zuerst ${x % 10} zurück. Dann stehst du auf '
                  'dem Zehner $lowTen.'
              : 'Rechne nur mit den Einern: ${x % 10} − $ones. Die Zehner '
                  'bleiben stehen.',
      s3: tens > 0 && ones > 0
          ? [
              'Nach den Zehnern stehst du bei ${x - tens}. Jetzt '
                  '${ones == 1 ? 'geht noch 1 Einer' : 'gehen noch $ones Einer'} '
                  'weg.',
              'Nach den Zehnern '
                  '${ones == 1 ? 'geht noch 1 Einer' : 'gehen noch $ones Einer'} '
                  'weg. Wo landest du?',
            ]
          : ones == 0
              ? 'Rechne ${x ~/ 10} Zehner minus ${tens ~/ 10} Zehner. Die '
                  'Einer von $x bleiben, wie sie sind.'
              : crossing
                  ? 'Von den $ones fehlen noch ${ones - x % 10}. Geh vom '
                      'Zehner $lowTen so viele Schritte zurück.'
                  : 'Zähle von $x mit den Fingern $ones Schritte zurück. Wo '
                      'landest du?',
      check: 'Rechne zur Probe dazu: dein Ergebnis plus $y muss $x ergeben.',
      anchors: ['$x', '$y', if (tens > 0 && ones > 0) '$tens und $ones'],
      model: NumberLineModel(
        // Der Strahl beginnt vor dem Ergebnis: Sein Anfang verrät nichts.
        from: (x - y) % 10 == 0 && x - y >= 10
            ? x - y - 10
            : (x - y) ~/ 10 * 10,
        to: ((x + 9) ~/ 10) * 10,
        step: 10,
        marks: [x],
        hidden: [x - y],
        jumps: [
          if (tens > 0 && ones > 0) LineJump(x, x - tens, '−$tens'),
          if (tens > 0 && ones > 0)
            LineJump(x - tens, x - y, '−$ones')
          else
            LineJump(x, x - y, '−$y'),
        ],
      ),
    );
  }
  final borrow = y % 10 > x % 10;
  return b.make(
    way: 'Schriftlich: von unten nach oben ergänzen',
    goal: 'Du rechnest $x − $y, Stelle für Stelle von rechts nach links.',
    s1: 'Schreib $x oben und $y darunter: Einer unter Einer, Zehner unter '
        'Zehner.',
    s2: 'Beginne rechts bei den Einern: Wie viel fehlt von ${y % 10} bis '
        '${x % 10}? '
        '${borrow ? 'Das geht nicht. Ergänze bis ${10 + x % 10} und merk dir 1.' : 'Das geht ohne Merken.'}',
    s3: 'Jetzt die Zehner: Ergänze von ${_digit(y, 1)}'
        '${borrow ? ' plus der gemerkten 1' : ''} bis ${_digit(x, 1)}. '
        'Mach bei den nächsten Stellen genauso weiter.',
    check: 'Probe: dein Ergebnis plus $y muss wieder $x ergeben.',
    anchors: ['$x', '$y', 'Einer: ${y % 10} bis ${x % 10}'],
    model: ColumnModel(['$x', '$y'], '−'),
  );
}

LumoTaskExplanation _times(
    MathBuild b, int x, int y, bool written, String sign) {
  final s = sign == '·' || sign == '*' ? '·' : '×';
  if (x <= 10 && y <= 10) {
    final rows = x == 1 ? '1 Reihe' : '$x Reihen';
    final each = y == 1 ? 'je 1 Kugel' : 'je $y Kugeln';
    final String third;
    if (x == 0 || y == 0) {
      third = 'Mal null heißt: Es liegt gar nichts da. Wie viele Kugeln '
          'sind das?';
    } else if (x == 1) {
      third = 'Einmal $y: Es gibt nur eine einzige Reihe. Zähle sie.';
    } else if (x == 2) {
      third = 'Mal 2 heißt verdoppeln: $y und noch einmal $y.';
    } else if (x == 10) {
      third = 'Mal 10: Aus jeder Kugel wird eine Zehnerstange. Du hast $y '
          'Zehnerstangen.';
    } else if (x == 5) {
      third = 'Mal 5 ist die Hälfte von mal 10. Rechne 10 $s $y und nimm '
          'davon die Hälfte.';
    } else if (x < 5) {
      third = 'Rechne zuerst 2 $s $y. Dann fehlen noch '
          '${x - 2 == 1 ? 'eine Reihe' : '${x - 2} Reihen'} mit je $y.';
    } else if (x < 8) {
      third = 'Nimm 5 $s $y als Hilfe. Dann fehlen noch '
          '${x - 5 == 1 ? 'eine Reihe' : '${x - 5} Reihen'} mit je $y.';
    } else {
      third = 'Nimm 10 $s $y als Hilfe. Zieh dann '
          '${10 - x == 1 ? 'eine Reihe' : '${10 - x} Reihen'} mit je $y '
          'wieder ab.';
    }
    return b.make(
      way: 'Gleich große Reihen',
      goal: 'Du suchst, wie viele Kugeln in $rows mit $each liegen.',
      s1: '$x $s $y heißt: $rows mit $each.',
      s2: x == 0 || y == 0
          ? 'Stell dir die Reihen vor: Liegt überhaupt eine Kugel da?'
          : 'Zähle in ${y}er-Schritten. Für jede Reihe ein Schritt, also '
              '${x == 1 ? 'ein Schritt' : '$x Schritte'}.',
      s3: third,
      check: 'Tausche zur Probe: $y $s $x muss dasselbe ergeben.',
      anchors: ['$x Reihen', 'je $y'],
      model: ObjectsModel(
        [for (var i = 0; i < x; i++) ObjectGroup('Reihe ${i + 1}', y)],
        relation: ObjectsRelation.equalGroups,
      ),
    );
  }
  final big = x >= y ? x : y, small = x >= y ? y : x;
  return b.make(
    way: 'Jede Stelle einzeln malnehmen',
    goal: 'Du rechnest $x $s $y, Stelle für Stelle.',
    s1: 'Zerlege $big in seine Stellen. Jede Stelle wird mit $small '
        'malgenommen.',
    s2: 'Beginne bei den Einern: ${big % 10} $s $small. Schreib die Einer '
        'an und merk dir die Zehner.',
    s3: 'Dann die Zehner: ${_digit(big, 1)} $s $small, dazu die gemerkte '
        'Zahl. Mach bei jeder weiteren Stelle so weiter.',
    check: [
      'Überschlage: ungefähr ${_rough(big)} $s $small. Liegt dein Ergebnis '
          'in der Nähe?',
      'Rechne zur Probe: dein Ergebnis geteilt durch $small muss $big '
          'ergeben.',
    ],
    anchors: ['$big', '$s $small', 'Einer: ${big % 10} $s $small'],
    model: ColumnModel(['$big', '$small'], '×'),
  );
}

LumoTaskExplanation _divide(MathBuild b, int x, int y, bool written) {
  if (written && x >= 100) {
    final digits = '$x';
    final take = int.parse(digits[0]) >= y ? 1 : 2;
    final first = digits.substring(0, take);
    final next = take < digits.length ? digits[take] : '';
    return b.make(
      way: 'Schriftlich teilen: links beginnen',
      goal: 'Du teilst $x durch $y, Stelle für Stelle von links.',
      s1: [
        'Beginne links. Passt $y in die ${digits[0]}? '
            '${take == 1 ? 'Ja, also beginnst du mit dieser einen Ziffer.' : 'Nein, also nimmst du die ersten zwei Ziffern: $first.'}',
        'Beginne links bei der ersten Ziffer von $x. Ist sie kleiner als '
            '$y, nimmst du die ersten zwei Ziffern zusammen.',
      ],
      s2: 'Wie oft passt $y in $first? Schreib diese Ziffer ins Ergebnis '
          'und zieh das Vielfache ab.',
      s3: next.isEmpty
          ? 'Bleibt am Ende etwas übrig, das kleiner als $y ist? Das ist '
              'der Rest.'
          : [
              'Hol die nächste Ziffer $next herunter und teile weiter. '
                  'Was am Ende übrig bleibt, ist der Rest.',
              'Hol die nächste Ziffer von $x herunter und teile weiter. '
                  'Was am Ende übrig bleibt, ist der Rest.',
            ],
      check: 'Probe: dein Ergebnis mal $y, plus der Rest, muss $x ergeben.',
      anchors: ['Erster Teil: $first', 'Teiler: $y'],
      model: ColumnModel(['$x', '$y'], ':'),
    );
  }
  final chunk = (x ~/ (y * 10)) * y * 10;
  final large = x > y * 10 && chunk > 0 && chunk < x;
  return b.make(
    way: large ? 'In zwei leichte Teile zerlegen' : 'Gerecht verteilen',
    goal: 'Du suchst, wie viele in jeder Gruppe liegen, wenn du $x auf $y '
        '${y == 1 ? 'Gruppe' : 'Gruppen'} verteilst.',
    s1: '$x : $y heißt: $x Kugeln gerecht auf $y '
        '${y == 1 ? 'Gruppe' : 'Gruppen'} verteilen.',
    s2: 'Frag andersherum: Wie oft passt $y in $x? Zähle in '
        '${y}er-Schritten bis $x.',
    s3: large
        ? [
            'Zerlege $x in $chunk und ${x - chunk}. Teile beide Teile '
                'durch $y und zähle die Ergebnisse zusammen.',
            'Zerlege $x in zwei Teile, die du leicht durch $y teilen '
                'kannst. Zähle die Ergebnisse zusammen.',
          ]
        : 'Suche die Malaufgabe mit der Lücke: Wie viel mal $y ergibt $x?',
    check: 'Probe: dein Ergebnis mal $y muss wieder $x ergeben.',
    anchors: ['$x Kugeln', '$y Gruppen'],
    model: x <= 60
        ? ObjectsModel([
            ObjectGroup('Vorrat', x),
            for (var i = 0; i < y && i < 10; i++)
              ObjectGroup('Gruppe ${i + 1}', 0),
          ], relation: ObjectsRelation.share)
        : BarModel(
            [for (var i = 0; i < y && i < 10; i++) const BarPart('?', null)],
            whole: BarPart('zusammen', x),
          ),
  );
}

final _dec = RegExp(
    r'^(\d+),(\d)\s*([+\-−])\s*(\d+),(\d)\s*=\s*\?$');

LumoTaskExplanation? _decimal(MathBuild b, String p) {
  final m = _dec.firstMatch(p);
  if (m == null) return null;
  final a = '${m[1]},${m[2]}', c = '${m[4]},${m[5]}';
  final ta = int.parse(m[2]!), tc = int.parse(m[5]!);
  final plus = m[3] == '+';
  return b.make(
    way: 'Komma unter Komma',
    goal: plus
        ? 'Du zählst die Kommazahlen $a und $c zusammen.'
        : 'Du nimmst von $a die Kommazahl $c weg.',
    s1: 'Schreib $a und $c untereinander, Komma genau unter Komma.',
    s2: plus
        ? 'Rechne zuerst die Zehntel hinter dem Komma: $ta + $tc. Werden '
            'es zehn Zehntel, ist das ein Ganzes zum Merken.'
        : 'Rechne zuerst die Zehntel hinter dem Komma: von $tc bis $ta '
            'ergänzen. '
            '${tc > ta ? 'Das geht nicht: Ergänze bis ${10 + ta} und merk dir 1.' : 'Das geht ohne Merken.'}',
    s3: plus
        ? 'Jetzt die Ganzen vor dem Komma: ${m[1]} + ${m[4]}, dazu das '
            'gemerkte Ganze, falls es eines gab. Setz das Komma wieder.'
        : 'Jetzt die Ganzen vor dem Komma: von ${m[4]} bis ${m[1]} '
            'ergänzen, mit der gemerkten 1, falls es eine gab. Setz das '
            'Komma wieder.',
    check: plus
        ? 'Überschlage mit ganzen Zahlen: Liegt dein Ergebnis nahe bei '
            '${m[1]} + ${m[4]}?'
        : 'Probe: dein Ergebnis plus $c muss wieder $a ergeben.',
    anchors: [a, c, 'Zehntel: $ta und $tc'],
    model: ColumnModel([a, c], plus ? '+' : '−'),
  );
}

final _fracAdd = RegExp(r'^(\d+)/(\d+)\s*\+\s*(\d+)/(\d+)\s*=\s*\?$');
final _fracExpand =
    RegExp(r'Erweitere den Bruch (\d+)/(\d+) mit (\d+)\.');

LumoTaskExplanation? _fraction(MathBuild b, String p) {
  if (b.t.visual == HalfPlusQuarter.visual && p == HalfPlusQuarter.prompt) {
    return b.make(
      way: 'Halbe in gleich große Viertel teilen',
      goal: 'Du legst 1/2 und 1/4 auf denselben Streifen.',
      s1: '1/2 und 1/4 sind verschieden groß. Vergleiche die beiden Stücke.',
      s2: 'Unterteile 1/2 in Stücke so groß wie 1/4. Die blaue Fläche '
          'bleibt dabei gleich groß.',
      s3: 'Lege das Stück 1/4 dazu. Zähle nur gleich große Stücke.',
      check: 'Vergleiche die gefärbten Stücke mit allen Stücken des Ganzen.',
      anchors: ['1/2', '1/4'],
      // Show only the original half. The child adds the other piece.
      model: const FractionModel(1, 2, split: 2, pizza: false),
    );
  }
  final add = _fracAdd.firstMatch(p);
  if (add != null && add[2] == add[4]) {
    final n1 = int.parse(add[1]!), n2 = int.parse(add[3]!);
    final d = int.parse(add[2]!);
    final piece = _pieceName(d);
    return b.make(
      way: 'Gleich große Stücke zählen',
      goal: 'Du zählst $n1/$d und $n2/$d zusammen.',
      s1: 'Beide Brüche haben unten die $d. Das Ganze ist also in $d '
          'gleich große Stücke geteilt: $piece.',
      s2: 'Zähle die Stücke: zuerst ${Ex.count(n1, 'Stück', 'Stücke')}, '
          'dann ${n2 == 1 ? 'kommt 1 Stück' : 'kommen $n2 Stücke'} dazu.',
      s3: 'Die Stücke bleiben gleich groß, darum bleibt unten die $d '
          'stehen. Nur die Zahlen oben zählst du zusammen.',
      check: 'Schau auf dein Ergebnis: Steht unten wieder die $d? Sind es '
          'oben höchstens $d Stücke?',
      anchors: ['$n1/$d', '$n2/$d', 'unten: $d'],
      model: FractionModel(n1, d, second: n2),
    );
  }
  final ex = _fracExpand.firstMatch(p);
  if (ex != null) {
    final n = int.parse(ex[1]!), d = int.parse(ex[2]!);
    final f = int.parse(ex[3]!);
    return b.make(
      way: 'Oben und unten mit derselben Zahl',
      goal: 'Du erweiterst den Bruch $n/$d mit $f.',
      s1: 'Erweitern heißt: Die Zahl oben und die Zahl unten werden beide '
          'mit $f malgenommen.',
      s2: 'Stell dir vor, jedes der $d Stücke wird in $f kleinere Stücke '
          'geschnitten. Wie viele Stücke hat das Ganze dann?',
      s3: 'Rechne oben $n · $f und unten $d · $f. Der Bruch sieht anders '
          'aus, ist aber gleich viel wert.',
      check: 'Prüfe: Hast du oben und unten wirklich mit derselben Zahl $f '
          'gerechnet?',
      anchors: ['$n/$d', 'mal $f'],
      model: FractionModel(n, d, split: f),
    );
  }
  return null;
}

String _pieceName(int d) => switch (d) {
      2 => 'Halbe',
      3 => 'Drittel',
      4 => 'Viertel',
      5 => 'Fünftel',
      6 => 'Sechstel',
      7 => 'Siebtel',
      8 => 'Achtel',
      9 => 'Neuntel',
      10 => 'Zehntel',
      12 => 'Zwölftel',
      _ => '$d gleiche Teile',
    };

final _cmp = RegExp(
    r'^Welches Zeichen (?:gehört in die Lücke|passt)\?\s*(.+?)\s*⬜\s*(.+)$');

LumoTaskExplanation? _compare(MathBuild b, String p) {
  final m = _cmp.firstMatch(p);
  if (m == null) return null;
  final left = m[1]!.trim(), right = m[2]!.trim();
  const mouth = 'Das Zeichen öffnet sein Maul immer zur größeren Zahl. Sind '
      'beide gleich groß, gehört das Gleichheitszeichen hin.';
  if (left.contains('+') || left.contains('−') || left.contains('-')) {
    return b.make(
      way: 'Erst rechnen, dann vergleichen',
      goal: 'Du suchst das Zeichen zwischen $left und $right.',
      s1: 'Rechne zuerst die linke Seite aus: $left.',
      s2: 'Vergleiche dein Ergebnis mit $right. Welche der beiden Zahlen '
          'kommt beim Zählen später?',
      s3: mouth,
      check: 'Lies deinen Vergleich laut vor: Stimmt der Satz mit „größer '
          'als“, „kleiner als“ oder „gleich“?',
      anchors: [left, right],
      model: CompareModel(left, right),
    );
  }
  final l = left.replaceAll(RegExp(r'[^0-9]'), '');
  final r = right.replaceAll(RegExp(r'[^0-9]'), '');
  if (l.isEmpty || r.isEmpty) return null;
  String first, second;
  if (l.length != r.length) {
    first = '$left hat ${l.length} Stellen, $right hat ${r.length} '
        'Stellen. Zähle nach.';
    second = 'Eine Zahl mit mehr Stellen ist immer die größere Zahl.';
  } else {
    var i = 0;
    while (i < l.length && l[i] == r[i]) {
      i++;
    }
    first = 'Beide Zahlen haben ${l.length} Stellen. Vergleiche sie von '
        'links, Stelle für Stelle.';
    second = i >= l.length
        ? 'Geh alle Stellen von $left und $right durch. Findest du '
            'irgendwo einen Unterschied?'
        : i == 0
            ? 'Schau auf die erste Stelle: ${l[0]} und ${r[0]}. Sie sind '
                'verschieden, also entscheidet schon diese Stelle.'
            : 'Die ${i == 1 ? 'erste Stelle ist' : 'ersten $i Stellen sind'} '
                'gleich. Schau auf die nächste: ${l[i]} und ${r[i]}.';
  }
  return b.make(
    way: 'Von links Stelle für Stelle',
    goal: 'Du suchst das Zeichen zwischen $left und $right.',
    s1: first,
    s2: second,
    s3: mouth,
    check: 'Lies deinen Vergleich laut vor: Stimmt der Satz mit „größer '
        'als“, „kleiner als“ oder „gleich“?',
    anchors: [left, right],
    model: CompareModel(left, right),
  );
}

final _qty = RegExp(r'^(\S+) oder (\S+) – wo sind mehr (.+?)\?$');

int _symbols(String run) => run.runes
    .where((r) => r != 0xFE0F && r != 0x200D && r > 0x2000)
    .length;

LumoTaskExplanation? _quantity(MathBuild b, String p) {
  final m = _qty.firstMatch(p);
  if (m == null) return null;
  final name = m[3]!;
  final symbol = String.fromCharCodes(m[1]!.runes.take(1));
  return b.make(
    way: 'Zählen und Paare bilden',
    goal: 'Du suchst die Seite, auf der mehr $name liegen.',
    s1: 'Zähle die $name auf der linken Seite. Zähle danach die rechte '
        'Seite. Tippe jedes Stück nur einmal an.',
    s2: 'Verbinde in Gedanken immer ein Stück von der linken Seite mit '
        'einem von der rechten Seite.',
    s3: 'Bleibt links oder rechts etwas ohne Partner? Oder geht es genau '
        'auf?',
    check: 'Sag beide Zahlen laut. Welche kommt beim Zählen später? Dort '
        'liegen mehr $name.',
    anchors: ['linke Seite', 'rechte Seite', name],
    model: ObjectsModel([
      ObjectGroup('linke Seite', _symbols(m[1]!), symbol: symbol),
      ObjectGroup('rechte Seite', _symbols(m[2]!), symbol: symbol),
    ]),
  );
}

final _word = RegExp(r'^Wie schreibt man die Zahl (\d+) als Wort\?$');

LumoTaskExplanation? _numberWord(MathBuild b, String p) {
  final m = _word.firstMatch(p);
  if (m == null) return null;
  final n = int.parse(m[1]!);
  final Object second;
  if (n >= 13 && n <= 19) {
    second = 'Bei den Zahlen von 13 bis 19 hörst du zuerst die Einer und '
        'dann „zehn“.';
  } else if (n == 11 || n == 12) {
    second = 'Die Zahl $n hat einen ganz eigenen Namen. Er klingt nicht '
        'nach „zehn“.';
  } else if (n > 20 && n % 10 != 0) {
    second = 'Bei $n sagst du zuerst die Einer, dann „und“, dann die '
        'Zehner.';
  } else if (n >= 20) {
    second = 'Die Zahl $n ist eine Zehnerzahl. Vorn hörst du, wie viele '
        'Zehner es sind. Hinten endet das Wort auf „-zig“ oder „-ßig“.';
  } else {
    second = 'Zähle an den Fingern laut bis $n. Das letzte Wort, das du '
        'sagst, ist dein Zahlwort.';
  }
  return b.make(
    way: 'Laut sprechen und hinhören',
    goal: 'Du suchst das Zahlwort für die Zahl $n.',
    s1: 'Sprich die Zahl $n laut und langsam. Hör dir dabei selbst zu.',
    s2: second,
    s3: 'Lies alle Karten laut: ${Ex.und(b.t.choices)}. Welche klingt '
        'genau wie deine Zahl $n?',
    check: 'Zähle zur Probe weiter: Welche Zahl kommt gleich nach deinem '
        'Wort?',
    anchors: ['$n'],
    model: CardsModel('$n', b.t.choices, note: 'Welches Wort klingt so?'),
  );
}

final _rowPrompt = RegExp(r'^Welche Zahl fehlt\?\s*(.+)$');

LumoTaskExplanation? _row(MathBuild b, String p) {
  final m = _rowPrompt.firstMatch(p);
  if (m == null) return null;
  final items = [for (final part in m[1]!.split(',')) part.trim()];
  final gap = items.indexWhere((i) => int.tryParse(i) == null);
  if (gap < 0 || items.length < 3) return null;
  int? x, y;
  for (var i = 0; i + 1 < items.length; i++) {
    final a = int.tryParse(items[i]), c = int.tryParse(items[i + 1]);
    if (a != null && c != null) {
      x = a;
      y = c;
      break;
    }
  }
  if (x == null || y == null) return null;
  final shown = [
    for (var i = 0; i < items.length; i++) i == gap ? '▢' : items[i],
  ];
  final before = gap > 0 ? items[gap - 1] : null;
  final after = gap + 1 < items.length ? items[gap + 1] : null;
  return b.make(
    way: 'Den Schritt der Reihe finden',
    goal: 'Du suchst die Zahl für die Lücke in der Reihe '
        '${shown.join(', ')}.',
    s1: 'Schau auf zwei Nachbarn: $x und $y. Wie groß ist der Schritt von '
        'der einen zur anderen?',
    s2: 'Prüfe denselben Schritt an einer anderen Stelle der Reihe. Er '
        'ist überall gleich groß.',
    s3: before == null
        ? 'Die Lücke steht ganz vorn. Geh von $after genau einen Schritt '
            'zurück.'
        : after == null
            ? 'Die Lücke steht am Ende. Geh von $before genau einen '
                'Schritt weiter.'
            : 'Die Lücke liegt zwischen $before und $after. Geh von '
                '$before einen Schritt weiter.',
    check: 'Lies die ganze Reihe mit deiner Zahl vor. Stimmt jeder '
        'Schritt?',
    anchors: ['$x', '$y', 'Lücke'],
    model: SequenceModel(shown, gapIndex: gap, connector: ''),
  );
}

final _wallPrompt =
    RegExp(r'Unten liegen (\d+), (\d+) und (\d+)\.');

LumoTaskExplanation? _wall(MathBuild b, String p) {
  if (!p.contains('Zahlenmauer')) return null;
  final m = _wallPrompt.firstMatch(p);
  if (m == null) return null;
  final x = int.parse(m[1]!), y = int.parse(m[2]!), z = int.parse(m[3]!);
  return b.make(
    way: 'Von unten nach oben bauen',
    goal: 'Du suchst die Zahl im obersten Stein der Zahlenmauer.',
    s1: 'Zwei Steine nebeneinander ergeben zusammen den Stein darüber. '
        'Unten liegen $x, $y und $z.',
    s2: 'Rechne zuerst die mittlere Reihe aus: links $x + $y, rechts '
        '$y + $z.',
    s3: 'Zähle jetzt die beiden mittleren Steine zusammen. Das ist der '
        'Stein ganz oben.',
    check: 'Prüfe jeden Stein: Ist er die Summe der zwei Steine unter ihm?',
    anchors: ['$x', '$y', '$z', 'oben'],
    model: WallModel([x, y, z]),
  );
}

final _star = RegExp(r'(\d+|★)\s*([+−\-])\s*(\d+|★)\s*=\s*(\d+)');

LumoTaskExplanation? _placeholder(MathBuild b, String p) {
  if (!p.contains('★')) return null;
  final m = _star.firstMatch(p);
  if (m == null) return null;
  final plus = m[2] == '+';
  final result = int.parse(m[4]!);
  final known = int.tryParse(m[1]!) ?? int.tryParse(m[3]!);
  if (known == null) return null;
  final starFirst = m[1] == '★';
  final shown = '${m[1]} ${plus ? '+' : '−'} ${m[3]} = $result';
  final String s1, s2, s3, check;
  if (plus) {
    s1 = 'Der Stern steht für eine Zahl. Zusammen mit $known ergibt sie '
        '$result.';
    s2 = 'Zähle von $known weiter bis $result. Zeig für jeden Schritt '
        'einen Finger.';
    s3 = 'Die Zahl der Finger ist deine Sternzahl. Du kannst auch '
        'rückwärts rechnen: $result − $known.';
    check = 'Setz deine Zahl für den Stern ein. Kommt wirklich $result '
        'heraus?';
  } else if (starFirst) {
    s1 = 'Der Stern ist die Zahl am Anfang. Es gehen $known weg, und '
        '$result bleiben übrig.';
    s2 = 'Dreh es um: Leg zu den $result die $known wieder dazu.';
    s3 = 'Rechne rückwärts: $result + $known. So findest du die Zahl vom '
        'Anfang.';
    check = 'Setz deine Zahl für den Stern ein: Bleiben nach dem '
        'Wegnehmen von $known genau $result?';
  } else {
    s1 = 'Der Stern ist die Zahl, die weggenommen wird. Von $known '
        'bleiben $result übrig.';
    s2 = 'Zähle von $known zurück bis $result. Zeig für jeden Schritt '
        'einen Finger.';
    s3 = 'Die Zahl der Finger ist deine Sternzahl. Du kannst auch '
        'rechnen: $known − $result.';
    check = 'Setz deine Zahl für den Stern ein. Bleiben wirklich $result '
        'übrig?';
  }
  final lo = plus ? known : result, hi = plus ? result : known;
  return b.make(
    way: 'Die versteckte Zahl aufspüren',
    goal: 'Du suchst die Zahl unter dem Stern in $shown.',
    s1: s1,
    s2: s2,
    s3: s3,
    check: check,
    anchors: [shown, '★'],
    model: starFirst && !plus
        ? SequenceModel(['?', '− $known', '= $result'], gapIndex: 0)
        : NumberLineModel(
            from: lo > 2 ? lo - 2 : 0,
            to: hi + 2,
            step: 1,
            marks: [lo, hi],
            jumps: [LineJump(plus ? lo : hi, plus ? hi : lo, '★')],
          ),
  );
}

final _riddleTake =
    RegExp(r'nimmt (\d+) weg\. Übrig bleiben (\d+)\.');
final _riddleAdd =
    RegExp(r'(\d+) dazuzählt, kommt (\d+) heraus');

LumoTaskExplanation? _riddle(MathBuild b, String p) {
  final take = _riddleTake.firstMatch(p);
  if (take != null) {
    final n = int.parse(take[1]!), rest = int.parse(take[2]!);
    return b.make(
      way: 'Rückwärts rechnen',
      goal: 'Du suchst die gedachte Zahl vom Anfang.',
      s1: 'Von der gedachten Zahl gehen $n weg. Danach sind noch $rest '
          'übrig.',
      s2: 'Geh den Weg zurück: Leg die $n wieder zu den $rest dazu.',
      s3: 'Schreib es mit Fragezeichen: ? − $n = $rest. Rechne rückwärts '
          'mit $rest + $n.',
      check: 'Nimm von deiner Zahl $n weg. Bleiben genau $rest übrig?',
      anchors: ['$n weg', '$rest übrig'],
      model: SequenceModel(['?', '− $n', '= $rest'], gapIndex: 0),
    );
  }
  final add = _riddleAdd.firstMatch(p);
  if (add != null) {
    final n = int.parse(add[1]!), total = int.parse(add[2]!);
    return b.make(
      way: 'Rückwärts rechnen',
      goal: 'Du suchst die gedachte Zahl vom Anfang.',
      s1: 'Zur gedachten Zahl kommen $n dazu. Dann sind es $total.',
      s2: 'Geh den Weg zurück: Nimm von den $total die $n wieder weg.',
      s3: 'Schreib es mit Fragezeichen: ? + $n = $total. Rechne rückwärts '
          'mit $total − $n.',
      check: 'Zähle zu deiner Zahl $n dazu. Kommt genau $total heraus?',
      anchors: ['$n dazu', '$total'],
      model: SequenceModel(['?', '+ $n', '= $total'], gapIndex: 0),
    );
  }
  return null;
}

final _places =
    RegExp(r'^Wie viele (Einer|Zehner|Hunderter) hat (\d+)\?$');

LumoTaskExplanation? _placeValue(MathBuild b, String p) {
  final m = _places.firstMatch(p);
  if (m == null) return null;
  final place = m[1]!, n = int.parse(m[2]!);
  final (where, block, other) = switch (place) {
    'Einer' => ('ganz rechts', 'einzelnen Würfel', 'Stangen'),
    'Zehner' => ('an der zweiten Stelle von rechts', 'Zehnerstangen',
        'einzelnen Würfel'),
    _ => ('an der dritten Stelle von rechts', 'Hunderterplatten',
        'Stangen und Würfel'),
  };
  return b.make(
    way: 'Stangen und Würfel legen',
    goal: 'Du suchst, wie viele $place in der Zahl $n stecken.',
    s1: 'Schau dir die Ziffern von $n an. Die $place stehen $where.',
    s2: 'Leg $n mit Zehnerstangen und einzelnen Würfeln. Eine Stange sind '
        'zehn Würfel.',
    s3: 'Gefragt sind nur die $place. Zähle die $block, nicht die $other.',
    check: 'Lies $n noch einmal Ziffer für Ziffer. Zeigst du auf die '
        'Stelle der $place?',
    anchors: ['$n', place],
    model: PlaceValueModel(n, focus: place[0]),
  );
}

final _parityPrompt = RegExp(r'^Ist (\d+) gerade oder ungerade\?$');

LumoTaskExplanation? _parity(MathBuild b, String p) {
  final m = _parityPrompt.firstMatch(p);
  if (m == null) return null;
  final n = int.parse(m[1]!);
  final last = n % 10;
  return b.make(
    way: 'Paare bilden',
    goal: 'Du findest heraus, ob $n gerade oder ungerade ist.',
    s1: n >= 10
        ? 'Bei $n entscheidet nur die letzte Ziffer: die $last.'
        : 'Leg $n Kugeln hin und schau, ob du sie zu zweit ordnen kannst.',
    s2: last == 0
        ? 'Die letzte Ziffer ist 0: Alle Kugeln stecken in vollen Zehnern. '
            'Kann man einen Zehner in Paare teilen?'
        : 'Bilde mit ${Ex.count(last, 'Kugel', 'Kugeln')} Paare: immer '
            'zwei zusammen. Bleibt eine Kugel allein?',
    s3: 'Bleibt keine Kugel übrig, ist die Zahl gerade. Bleibt eine '
        'allein, ist sie ungerade.',
    check: 'Zähle in Zweierschritten: 2, 4, 6, 8 … Kommt die letzte '
        'Ziffer von $n dabei vor?',
    anchors: ['$n', if (n >= 10) 'letzte Ziffer: $last'],
    model: ObjectsModel(
      [ObjectGroup(n >= 10 ? 'Einer von $n' : '$n Kugeln', last)],
      relation: ObjectsRelation.pairs,
    ),
  );
}

const _countWords = <int, String>{
  2: 'zwei',
  3: 'drei',
  4: 'vier',
  5: 'fünf',
  6: 'sechs',
  8: 'acht',
  10: 'zehn',
};

const _parts = <String, int>{
  'die Hälfte': 2,
  'ein Drittel': 3,
  'ein Viertel': 4,
  'ein Fünftel': 5,
  'ein Sechstel': 6,
  'ein Achtel': 8,
  'ein Zehntel': 10,
};

final _partPrompt = RegExp(
    r'^Was ist (das Doppelte|die Hälfte|ein Drittel|ein Viertel|ein Fünftel|ein Sechstel|ein Achtel|ein Zehntel) von (\d+)\?$');

LumoTaskExplanation? _partOf(MathBuild b, String p) {
  final m = _partPrompt.firstMatch(p);
  if (m == null) return null;
  final n = int.parse(m[2]!);
  if (m[1] == 'das Doppelte') {
    final tens = n ~/ 10 * 10, ones = n % 10;
    final split = tens > 0 && ones > 0;
    return b.make(
      way: 'Zweimal dieselbe Menge',
      goal: 'Du suchst das Doppelte von $n.',
      s1: 'Das Doppelte heißt: $n und noch einmal $n.',
      s2: split
          ? 'Zerlege $n in $tens und $ones. Verdopple jeden Teil für sich.'
          : 'Leg $n Kugeln hin und daneben genauso viele noch einmal.',
      s3: split
          ? 'Zähle das Doppelte von $tens und das Doppelte von $ones '
              'zusammen.'
          : 'Zähle beide Reihen zusammen: $n + $n.',
      check: 'Probe: Die Hälfte von deinem Ergebnis muss wieder $n sein.',
      anchors: ['$n', 'noch einmal $n'],
      model: BarModel(
        [BarPart('$n', n), BarPart('noch einmal', n)],
        whole: const BarPart('das Doppelte', null),
      ),
    );
  }
  final parts = _parts[m[1]!]!;
  final name = m[1]!;
  final count = _countWords[parts] ?? '$parts';
  final tens = n ~/ 10 * 10, ones = n % 10;
  final easy = parts == 2 && tens > 0 && ones > 0 && tens % 20 == 0 &&
      ones.isEven;
  return b.make(
    way: parts == 2 ? 'In zwei gleiche Teile' : 'Gerecht in $count Teile',
    goal: 'Du suchst $name von $n.',
    s1: '${Ex.cap(name)} heißt: $n in $count gleich große Teile teilen '
        'und einen Teil davon nehmen.',
    s2: n <= 24
        ? 'Verteile $n Kugeln reihum auf $count Schalen: immer eine in '
            'jede Schale.'
        : easy
            ? 'Zerlege $n in $tens und $ones. Teile jeden Teil für sich '
                'in zwei gleiche Hälften.'
            : 'Frag andersherum: Welche Zahl ergibt ${count}mal genommen '
                'genau $n?',
    s3: n <= 24
        ? 'Sind alle Kugeln verteilt? Zähle, wie viele in einer einzigen '
            'Schale liegen.'
        : easy
            ? 'Zähle die Hälfte von $tens und die Hälfte von $ones '
                'zusammen.'
            : 'Teile $n durch $count. Zerlege $n dafür in Teile, die du '
                'leicht durch $count teilen kannst.',
    check: 'Probe: dein Ergebnis ${count}mal genommen muss wieder $n '
        'ergeben.',
    anchors: ['$n', name],
    model: BarModel(
      [for (var i = 0; i < parts; i++) const BarPart('?', null)],
      whole: BarPart('das Ganze', n),
    ),
  );
}

final _fitPrompt = RegExp(r'^Wie oft passt (\d+) in (\d+)\?$');

LumoTaskExplanation? _fits(MathBuild b, String p) {
  final m = _fitPrompt.firstMatch(p);
  if (m == null) return null;
  final part = int.parse(m[1]!), whole = int.parse(m[2]!);
  if (part == 0) return null;
  return b.make(
    way: 'Gleich große Gruppen bilden',
    goal: 'Du suchst, wie oft die $part in die $whole hineinpasst.',
    s1: 'Leg $whole Kugeln hin. Mach daraus Gruppen mit je $part Kugeln.',
    s2: 'Zähle in ${part}er-Schritten bis $whole. Zeig für jeden Schritt '
        'einen Finger.',
    s3: 'Wie viele Finger zeigst du, wenn du bei $whole ankommst? So oft '
        'passt die $part hinein.',
    check: 'Probe: So viele Gruppen mit je $part müssen zusammen wieder '
        '$whole ergeben.',
    anchors: ['$whole Kugeln', 'je $part'],
    model: whole <= 60
        ? ObjectsModel(
            [ObjectGroup('$whole Kugeln', whole), ObjectGroup('je', part)],
            relation: ObjectsRelation.share,
          )
        : null,
  );
}

final _round =
    RegExp(r'^Runde ([\d\s ]+?) auf (Zehner|Hunderter|Tausender|Zehntausender)\.$');
final _digitValue =
    RegExp(r'^Welchen Wert hat die Ziffer (\d) in ([\d\s ]+)\?$');

const _placeNames = [
  'Einer',
  'Zehner',
  'Hunderter',
  'Tausender',
  'Zehntausender',
  'Hunderttausender',
  'Millionen',
];

LumoTaskExplanation? _million(MathBuild b, String p) {
  final round = _round.firstMatch(p);
  if (round != null) {
    final shown = round[1]!.trim();
    final n = int.tryParse(shown.replaceAll(RegExp(r'[^0-9]'), ''));
    if (n == null) return null;
    final place = _placeNames.indexOf(round[2]!);
    final decider = _placeNames[place - 1];
    final digit = _digit(n, place - 1);
    return b.make(
      way: 'Die Nachbarstelle entscheidet',
      goal: 'Du rundest $shown auf ${round[2]}.',
      s1: 'Beim Runden auf ${round[2]} schaust du auf die Stelle rechts '
          'daneben: die $decider.',
      s2: 'An der Stelle der $decider steht in $shown die Ziffer $digit.',
      s3: 'Bei 0 bis 4 rundest du ab, bei 5 bis 9 auf. Alle Stellen '
          'rechts von den ${round[2]}n werden zu Nullen.',
      check: 'Liegt deine gerundete Zahl nahe bei $shown? Sie darf nur '
          'Nullen hinter den ${round[2]}n haben.',
      anchors: [shown, '$decider: $digit'],
      model: PlaceValueModel(n, focus: _placeLetter(place - 1)),
    );
  }
  final value = _digitValue.firstMatch(p);
  if (value != null) {
    final shown = value[2]!.trim();
    final digits = shown.replaceAll(RegExp(r'[^0-9]'), '');
    final index = digits.indexOf(value[1]!);
    if (index < 0) return null;
    final fromRight = digits.length - index;
    return b.make(
      way: 'Stelle abzählen',
      goal: 'Du suchst, wie viel die Ziffer ${value[1]} in $shown wert '
          'ist.',
      s1: 'Such die Ziffer ${value[1]} in $shown. Zähle von rechts, an '
          'welcher Stelle sie steht.',
      s2: 'Die Stellen heißen von rechts: Einer, Zehner, Hunderter, '
          'Tausender, Zehntausender, Hunderttausender.',
      s3: 'Die Ziffer ${value[1]} steht an der $fromRight. Stelle von '
          'rechts. Ihr Wert ist ${value[1]} mal der Wert dieser Stelle.',
      check: 'Schreib deinen Wert unter $shown: Steht die ${value[1]} '
          'genau unter ihrer Stelle, mit Nullen dahinter?',
      anchors: [shown, 'Ziffer ${value[1]}'],
      model: PlaceValueModel(int.parse(digits),
          focus: _placeLetter(fromRight - 1)),
    );
  }
  return null;
}

String _placeLetter(int place) =>
    const ['E', 'Z', 'H', 'T', 'ZT', 'HT', 'M'][place.clamp(0, 6)];
