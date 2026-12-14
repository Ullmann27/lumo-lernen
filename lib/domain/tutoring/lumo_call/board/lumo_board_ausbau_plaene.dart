part of 'lumo_board_tutor.dart';

// Tafel-Ausbau (Auftrag Heinz, 14.12.2026): Brüche mit Stücken zum Anfassen
// (zusammenlegen, wegnehmen, vergleichen, kürzen, erweitern, selbst bauen),
// Plus und Minus bis 100 am Zahlenstrahl Schritt für Schritt und feste
// Wissenstafeln (Steuern, Geld, Wirtschaft, Sparen, Wahl, Gesetz, gemeinsam
// entscheiden). Alles offline, alle Zahlen werden hier selbst berechnet,
// alle Wissensinhalte sind fest geschrieben (keine KI, kein Server).
//
// Nur ergänzend: bestehende Abläufe (Bruchband-Lektion, Zehnerstangen,
// Tafel-Nachhilfe) bleiben unverändert; dieser Teil greift nur bei
// Eingaben, die vorher nicht oder falsch erkannt wurden.

enum _AusbauArt {
  bruchPlus,
  bruchMinus,
  bruchVergleich,
  bruchGleich,
  bruchKuerzen,
  bruchErweitern,
  bruchBauen,
  strahl,
  wissen,
}

enum _WissenThema { politik, wahl, gesetz, steuern, sparen, wirtschaft, geld }

class _AusbauZustand {
  _AusbauArt art = _AusbauArt.strahl;
  int schritt = 0;
  int fehler = 0;
  // Brüche: n1/d1 (op) n2/d2; Faktor für Kürzen/Erweitern.
  int n1 = 0, d1 = 2, n2 = 0, d2 = 2, faktor = 1;
  // Bauen
  int bauZiel = 0, bauNenner = 4;
  // Zahlenstrahl
  int a = 0, b = 0;
  bool minus = false;
  List<int> hops = const [];
  int von = 0, bis = 100;
  // Wissen
  _WissenThema thema = _WissenThema.geld;
}

class _WSchritt {
  const _WSchritt({
    required this.titel,
    required this.sagen,
    required this.tafel,
    required this.frage,
    required this.art,
    this.wahl = const [],
    required this.richtig,
    required this.gut,
    required this.korrektur,
    required this.hilfe,
  });

  final String titel;

  /// Sätze vor der Frage (Segment 0 …).
  final List<String> sagen;

  /// Tafelaktionen; `cue` bezieht sich auf [sagen].
  final List<Map<String, Object?>> tafel;
  final String frage;

  /// 'choice', 'number' oder 'yesNo'.
  final String art;
  final List<String> wahl;

  /// Index (choice), Zahl (number) oder bool (yesNo).
  final Object richtig;
  final String gut, korrektur, hilfe;
}

const _nennerNamen = {
  2: 'Halbe',
  3: 'Drittel',
  4: 'Viertel',
  5: 'Fünftel',
  6: 'Sechstel',
  7: 'Siebtel',
  8: 'Achtel',
  9: 'Neuntel',
  10: 'Zehntel',
  11: 'Elftel',
  12: 'Zwölftel',
};

String _stuecke(int d) => _nennerNamen[d] ?? 'Teile';
String _einStueck(int d) => d == 2 ? 'ein Halbes' : 'ein ${_stuecke(d)}';
String _bruchName(int n, int d) =>
    n == 1 ? _einStueck(d) : '$n ${_stuecke(d)}';
String _bruch(int n, int d) => '$n/$d';

int _ggT(int a, int b) => b == 0 ? a : _ggT(b, a % b);

/// „drei Achtel“ → „3/8“, „ein Viertel“ → „1/4“.
String _bruchZiffern(String lower) {
  int? nenner(String w) {
    if (w.startsWith('halb')) return 2;
    if (w.startsWith('fuenftel')) return 5;
    if (w.startsWith('siebentel')) return 7;
    for (final e in _nennerNamen.entries) {
      if (w.startsWith(e.value.toLowerCase())) return e.key;
    }
    return null;
  }

  return lower.replaceAllMapped(
      RegExp(
          r'\b(ein(?:e|s|en)?|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf|\d{1,2})\s+'
          r'(halb(?:e|es|en)?|drittel|viertel|fünftel|fuenftel|sechstel|siebtel|siebentel|achtel|neuntel|zehntel|elftel|zwölftel)\b'),
      (m) {
    final n = m[1]!.startsWith('ein') ? 1 : lumoParseChildNumber(m[1]);
    final d = nenner(m[2]!);
    return n == null || d == null ? m[0]! : '$n/$d';
  });
}

bool _bruchOk(int n, int d) => d >= 2 && d <= 12 && n >= 0 && n <= d;

/// Plus/Minus aus freiem Text: „37 + 25“, „zeig mir 62 minus 25“,
/// „siebenunddreißig plus fünfundzwanzig“.
(int, bool, int)? _plusMinusAusText(String q) {
  final s = q.toLowerCase().replaceAll('−', '-');
  final m = RegExp(r'(\d{1,3})\s*(\+|-|plus|minus|weniger)\s*(\d{1,3})')
      .firstMatch(s);
  if (m != null) {
    final op = m[2]!;
    return (
      int.parse(m[1]!),
      op == '-' || op == 'minus' || op == 'weniger',
      int.parse(m[3]!)
    );
  }
  final toks = s
      .split(RegExp(r'[^a-zäöüß0-9+\-]+'))
      .where((t) => t.isNotEmpty)
      .toList();
  for (var i = 1; i + 1 < toks.length; i++) {
    final t = toks[i];
    if (!const {'plus', 'minus', 'weniger', '+', '-'}.contains(t)) continue;
    final a = lumoParseChildNumber(toks[i - 1]);
    final b = lumoParseChildNumber(toks[i + 1]);
    if (a != null && b != null) {
      return (a, t == 'minus' || t == 'weniger' || t == '-', b);
    }
  }
  return null;
}

/// Sprünge am Zahlenstrahl: erst bis zum Zehner, dann die Zehner, dann den
/// Rest (Plus); beim Minus erst zurück zum Zehner, dann Zehner, dann Rest.
List<int> _strahlSpruenge(int a, bool minus, int b) {
  final t = b ~/ 10 * 10, o = b % 10, ao = a % 10;
  final out = <int>[];
  if (!minus) {
    if (ao == 0 || ao + o < 10) {
      if (t > 0) out.add(t);
      if (o > 0) out.add(o);
    } else {
      final gap = 10 - ao;
      out.add(gap);
      if (t > 0) out.add(t);
      if (o - gap > 0) out.add(o - gap);
    }
  } else {
    if (o <= ao) {
      if (t > 0) out.add(-t);
      if (o > 0) out.add(-o);
    } else {
      if (ao > 0) out.add(-ao);
      if (t > 0) out.add(-t);
      out.add(-(o - ao));
    }
  }
  return out;
}

final _wissensFrage = RegExp(
    r'\?|\b(?:was|wie|warum|wieso|weshalb|wozu|wofür|wer|erklär\w*|erklaer\w*|versteh\w*|bedeute\w*|heißt|heisst|zeig\w*|weiß nicht|weiss nicht)\b');

/// Parteien, Personen, Wahlkampf und Wahlempfehlungen bekommen keine
/// Wissenstafel (Auftrag: nur neutrale Grundbegriffe).
final lumoStaatskundeSperre = RegExp(
    r'partei|politiker|wahlkampf|wahlprogramm|kanzler|präsident|praesident|'
    r'minister|regierung|parlament|abgeordnet|nationalrat|bundestag|landtag|'
    r'opposition|koalition|wen soll|wen wähl|wen waehl|wählen soll|waehlen soll|'
    r'links|rechts|demonstr|krieg');

_WissenThema? _wissenThema(String lower) {
  if (RegExp(r'\d').hasMatch(lower)) return null; // Sachaufgaben bleiben Rechnen
  if (lumoStaatskundeSperre.hasMatch(lower)) return null;
  if (!_wissensFrage.hasMatch(lower)) return null;
  if (RegExp(r'\bpolitik\b|\bdemokratie').hasMatch(lower)) {
    return _WissenThema.politik;
  }
  if (RegExp(r'\bwahl(?:en|tag|zettel)?\b|\bwählen\b|\bwählt\b|\babstimm')
      .hasMatch(lower)) {
    return _WissenThema.wahl;
  }
  if (RegExp(r'\bgesetz(?:e|en)?\b').hasMatch(lower)) return _WissenThema.gesetz;
  if (RegExp(r'\bsteuer(?:n|geld)?\b').hasMatch(lower) &&
      !RegExp(r'auto|lenk|fahr|boot|roboter|flugzeug|schiff|kart|rad\b')
          .hasMatch(lower)) {
    return _WissenThema.steuern;
  }
  if (RegExp(r'\bspar(?:en|t|e|schwein)?\b').hasMatch(lower)) {
    return _WissenThema.sparen;
  }
  if (RegExp(r'\bpreis|\bkostet\b|\bkosten\b|wirtschaft|\bmarkt\b|verkauf|einkauf')
      .hasMatch(lower)) {
    return _WissenThema.wirtschaft;
  }
  if (RegExp(r'\bgeld\b').hasMatch(lower)) return _WissenThema.geld;
  return null;
}

extension _AusbauPlaene on LumoBoardTutor {
  _AusbauZustand get _z => _ausbau;

  /// Neue Erkennung; null, wenn die Eingabe zu einem bestehenden Weg gehört.
  LumoBoardTurn? _ausbauStart(String question) {
    final lower = question.toLowerCase();
    if (lower.length > 240) return null;
    final bruch = _bruchStart(lower);
    if (bruch != null) return bruch;
    if (lumoSchrittBitte.hasMatch(lower)) {
      final pm = _plusMinusAusText(lower);
      if (pm != null) {
        final t = _strahlStart(pm.$1, pm.$2, pm.$3);
        if (t != null) return t;
      }
    }
    final thema = _wissenThema(lower);
    if (thema != null) return _wissenStart(thema);
    return null;
  }

  LumoBoardTurn? _ausbauRespond(LumoBoardAnswer answer) {
    if (!answer.questionId.startsWith('q-ab-')) return null;
    return switch (_z.art) {
      _AusbauArt.strahl => _strahlAntwort(answer),
      _AusbauArt.wissen => _wissenAntwort(answer),
      _ => _bruchAntwort(answer),
    };
  }

  /// „Ich versteh das nicht“ während eines Ausbau-Ablaufs.
  LumoBoardTurn? _ausbauHilfe(String utterance) {
    if (!const {
      LumoBoardTopic.fractionOps,
      LumoBoardTopic.numberLine,
      LumoBoardTopic.knowledge,
    }.contains(_topic)) {
      return null;
    }
    if (_pendingAsk == null || !_pendingAsk!.startsWith('q-ab-')) return null;
    if (!LumoBoardTutor._wantsHelp(utterance) ||
        lumoParseChildNumber(utterance) != null) {
      return null;
    }
    return switch (_z.art) {
      _AusbauArt.strahl => _strahlZeigen(),
      _AusbauArt.wissen => _wissenHilfe(),
      _ => _bruchHilfe(),
    };
  }

  /// Bei einer offenen Plus/Minus-Frage der Zehnerstangen: „zeig es mir am
  /// Zahlenstrahl“ oder „ich versteh das nicht“ → Schritt für Schritt.
  LumoBoardTurn? _strahlAlsHilfe(String utterance) {
    if (_pendingAsk != 'q-sum' && _pendingAsk != 'q-diff') return null;
    if (_topic != LumoBoardTopic.addition &&
        _topic != LumoBoardTopic.subtraction) {
      return null;
    }
    final lower = utterance.toLowerCase();
    final bitte = lumoSchrittBitte.hasMatch(lower) ||
        (LumoBoardTutor._wantsHelp(lower) &&
            lumoParseChildNumber(lower) == null);
    if (!bitte) return null;
    final t = _strahlStart(_a, _topic == LumoBoardTopic.subtraction, _b,
        intro: 'Ich zeige es dir am Zahlenstrahl, Schritt für Schritt.');
    return t;
  }

  // ================================================================ Brüche

  LumoBoardTurn? _bruchStart(String lower) {
    if (RegExp(r'stunden?|\buhr|minuten?|kilometer|meter\b').hasMatch(lower)) {
      return null;
    }
    final s = _bruchZiffern(lower);
    final fr = RegExp(r'(\d{1,2})\s*/\s*(\d{1,2})').allMatches(s).toList();
    final bauWunsch = RegExp(r'\bbau|bastel|selbst|färb|faerb').hasMatch(s);
    if (bauWunsch &&
        (RegExp(r'\bbruch|\bbrüche|\bbrueche').hasMatch(s) || fr.length == 1)) {
      var n = 3, d = 4;
      if (fr.length == 1) {
        final a = int.parse(fr[0][1]!), b = int.parse(fr[0][2]!);
        if (_bruchOk(a, b) && a > 0) {
          n = a;
          d = b;
        }
      }
      return _bruchBauen(n, d, intro: true);
    }
    if (fr.length == 2) {
      final n1 = int.parse(fr[0][1]!), d1 = int.parse(fr[0][2]!);
      final n2 = int.parse(fr[1][1]!), d2 = int.parse(fr[1][2]!);
      if (!_bruchOk(n1, d1) || !_bruchOk(n2, d2)) return null;
      final zwischen = s.substring(fr[0].end, fr[1].start);
      _z
        ..n1 = n1
        ..d1 = d1
        ..n2 = n2
        ..d2 = d2
        ..schritt = 0
        ..fehler = 0;
      final alsVergleich = RegExp(r'\bals\b').hasMatch(zwischen);
      if (!alsVergleich && RegExp(r'\+|plus|dazu').hasMatch(zwischen)) {
        if (d1 != d2 || n1 + n2 > d1 || n1 == 0 || n2 == 0) return null;
        return _bruchPlus();
      }
      if (!alsVergleich && RegExp(r'-|−|minus|weniger|weg|ohne').hasMatch(zwischen)) {
        if (d1 != d2 || n2 > n1 || n2 == 0) return null;
        return _bruchMinus();
      }
      final gleich = n1 * d2 == n2 * d1;
      if (RegExp(r'=|gleich|dasselbe|genauso|gleich viel').hasMatch(s) &&
          gleich &&
          d1 != d2) {
        return _bruchGleich();
      }
      if (RegExp(r'größer|groesser|kleiner|mehr|weniger|vergleich|oder|gleich|welche')
          .hasMatch(s)) {
        if (n1 == 0 || n2 == 0) return null;
        return _bruchVergleich();
      }
      return null;
    }
    if (fr.length == 1) {
      final n = int.parse(fr[0][1]!), d = int.parse(fr[0][2]!);
      if (!_bruchOk(n, d) || n == 0) return null;
      if (RegExp(r'kürz|kuerz').hasMatch(s)) return _bruchKuerzen(n, d);
      if (RegExp(r'erweiter').hasMatch(s)) {
        final mit = RegExp(r'mit\s+(\d)').firstMatch(s);
        var k = mit == null ? 2 : int.parse(mit[1]!);
        if (k < 2 || k > 4 || d * k > 12) k = 2;
        if (d * k > 12) return null;
        return _bruchErweitern(n, d, k);
      }
    }
    return null;
  }

  LumoBoardTurn _bruchPlus({bool retry = false}) {
    final z = _z..art = _AusbauArt.bruchPlus;
    _topic = LumoBoardTopic.fractionOps;
    final d = z.d1;
    final speech = [
      retry
          ? 'Die Stücke bleiben gleich groß. Zähl nur die farbigen Stücke beider Kreise zusammen.'
          : 'Beide Brüche haben ${_stuecke(d)}. Die Stücke sind gleich groß.',
      'Wir legen die farbigen Stücke zusammen.',
      'Wie viele ${_stuecke(d)} sind es zusammen?',
    ];
    return _turn(speech, [
      B.step(1, 3, title: 'Gleiche Stücke zusammenlegen', clear: !retry),
      B.write('eq', B.text('${_bruch(z.n1, d)} + ${_bruch(z.n2, d)} = ?'),
          slot: 'title'),
      B.write('bruch-a', B.fraction(z.n1, d), slot: 'work'),
      B.write('bruch-b', B.fraction(z.n2, d, color: 'orange'), slot: 'work'),
      B.highlight('bruch-a', color: 'blue', cue: 1),
      B.highlight('bruch-b', color: 'orange', cue: 1),
      B.ask('q-ab-bruch', speech.last, 'number', expected: z.n1 + z.n2, cue: 2),
    ]);
  }

  LumoBoardTurn _bruchMinus({bool retry = false}) {
    final z = _z..art = _AusbauArt.bruchMinus;
    _topic = LumoBoardTopic.fractionOps;
    final d = z.d1;
    final speech = [
      retry
          ? 'Schau auf den Kreis: Die herausgeflogenen Stücke zählen nicht mehr.'
          : 'Hier sind ${_bruchName(z.n1, d)}.',
      'Jetzt nehmen wir ${_bruchName(z.n2, d)} weg. Sie fliegen heraus.',
      'Wie viele ${_stuecke(d)} bleiben übrig?',
    ];
    return _turn(speech, [
      B.step(1, 3, title: 'Stücke wegnehmen', clear: !retry),
      B.write('eq', B.text('${_bruch(z.n1, d)} − ${_bruch(z.n2, d)} = ?'),
          slot: 'title'),
      if (!retry) B.write('bruch-a', B.fraction(z.n1, d), slot: 'work'),
      B.write('bruch-a', B.fraction(z.n1, d, away: z.n2, label: false),
          slot: 'work', cue: 1),
      B.ask('q-ab-bruch', speech.last, 'number', expected: z.n1 - z.n2, cue: 2),
    ]);
  }

  LumoBoardTurn _bruchVergleich({bool retry = false}) {
    final z = _z..art = _AusbauArt.bruchVergleich;
    _topic = LumoBoardTopic.fractionOps;
    final a = _bruch(z.n1, z.d1), b = _bruch(z.n2, z.d2);
    final speech = [
      retry
          ? 'Schau, welche Farbe mehr vom Kreis bedeckt.'
          : 'Beide Kreise sind gleich groß. Jeder Kreis ist ein Ganzes.',
      'Links sind ${_bruchName(z.n1, z.d1)}, rechts ${_bruchName(z.n2, z.d2)}.',
      'Welcher Bruch ist größer?',
    ];
    return _turn(speech, [
      B.step(1, 2, title: 'Vergleichen', clear: !retry),
      B.write('eq', B.text('$a oder $b?'), slot: 'title'),
      B.write('bruch-a', B.fraction(z.n1, z.d1), slot: 'work'),
      B.write('bruch-b', B.fraction(z.n2, z.d2, color: 'orange'), slot: 'work'),
      B.point('bruch-a', cue: 1),
      B.point('bruch-b', cue: 1),
      B.ask('q-ab-bruch', speech.last, 'choice',
          choices: [a, b, 'gleich groß'], cue: 2),
    ]);
  }

  /// Kleiner Nenner (grob) und großer Nenner (fein); `k` passt hinein.
  (int ns, int ds, int nb, int db, int k) get _gleichPaar {
    final z = _z;
    final ersterGrob = z.d1 < z.d2;
    final ns = ersterGrob ? z.n1 : z.n2, ds = ersterGrob ? z.d1 : z.d2;
    final nb = ersterGrob ? z.n2 : z.n1, db = ersterGrob ? z.d2 : z.d1;
    final k = db % ds == 0 ? db ~/ ds : 0;
    return (ns, ds, nb, db, k);
  }

  LumoBoardTurn _bruchGleich({bool retry = false}) {
    final z = _z..art = _AusbauArt.bruchGleich;
    _topic = LumoBoardTopic.fractionOps;
    final (ns, ds, nb, db, k) = _gleichPaar;
    final schnitt = k >= 2 && k <= 4 && ds * k <= 24;
    final speech = [
      retry
          ? 'Schau auf die gestrichelten Linien im linken Kreis.'
          : 'Links sind ${_bruchName(ns, ds)}, rechts ${_bruchName(nb, db)}.',
      if (schnitt)
        'Ich schneide jedes ${_stuecke(ds)}-Stück in $k Teile.'
      else
        'Wir legen beide Kreise nebeneinander.',
      schnitt
          ? 'Wie viele ${_stuecke(db)} passen in ${_einStueck(ds)}?'
          : 'Bedecken beide gleich viel vom Kreis?',
    ];
    return _turn(speech, [
      B.step(1, 2, title: 'Gleich groß?', clear: !retry),
      B.write('eq', B.text('${_bruch(z.n1, z.d1)} = ${_bruch(z.n2, z.d2)}?'),
          slot: 'title'),
      B.write('bruch-a', B.fraction(ns, ds), slot: 'work'),
      B.write('bruch-b', B.fraction(nb, db, color: 'orange'), slot: 'work'),
      if (schnitt)
        B.write('bruch-a', B.fraction(ns, ds, cut: k), slot: 'work', cue: 1),
      if (schnitt)
        B.ask('q-ab-bruch', speech.last, 'number', expected: k, cue: 2)
      else
        B.ask('q-ab-bruch', speech.last, 'yesNo', cue: 2),
    ]);
  }

  LumoBoardTurn _bruchKuerzen(int n, int d) {
    final z = _z
      ..art = _AusbauArt.bruchKuerzen
      ..schritt = 0
      ..fehler = 0;
    _topic = LumoBoardTopic.fractionOps;
    final g = _ggT(n, d);
    if (g == 1) {
      return _turn([
        '${_bruchName(n, d)} kann man nicht kürzen.',
        'Es gibt keine Zahl außer 1, durch die man oben und unten teilen kann.',
      ], [
        B.step(1, 1, title: 'Kürzen', clear: true),
        B.write('eq', B.text('${_bruch(n, d)} bleibt ${_bruch(n, d)}'),
            slot: 'title'),
        B.write('bruch-b', B.fraction(n, d), slot: 'work'),
      ], finished: true);
    }
    z
      ..n1 = n
      ..d1 = d
      ..n2 = n ~/ g
      ..d2 = d ~/ g
      ..faktor = g;
    final schnitt = g <= 4;
    final speech = [
      'Kürzen heißt: kleine Stücke zu größeren zusammenlegen.',
      '${_stuecke(d)} sind klein. Je $g ${_stuecke(d)} ergeben ${_einStueck(d ~/ g)}.',
      'Wie viele ${_stuecke(d ~/ g)} sind blau?',
    ];
    return _turn(speech, [
      B.step(1, 2, title: 'Kürzen', clear: true),
      B.write('eq', B.text('${_bruch(n, d)} = ?/${d ~/ g}'), slot: 'title'),
      B.write('bruch-b', B.fraction(n, d, color: 'orange'), slot: 'work'),
      B.write('bruch-a',
          B.fraction(n ~/ g, d ~/ g, cut: schnitt ? g : 1, label: false),
          slot: 'work', cue: 1),
      B.ask('q-ab-bruch', speech.last, 'number', expected: n ~/ g, cue: 2),
    ]);
  }

  LumoBoardTurn _bruchErweitern(int n, int d, int k) {
    final z = _z
      ..art = _AusbauArt.bruchErweitern
      ..n1 = n
      ..d1 = d
      ..n2 = n * k
      ..d2 = d * k
      ..faktor = k
      ..schritt = 0
      ..fehler = 0;
    _topic = LumoBoardTopic.fractionOps;
    final speech = [
      'Erweitern heißt: jedes Stück in gleich viele kleinere Stücke schneiden.',
      'Ich schneide jedes ${_stuecke(d)}-Stück in $k Teile.',
      'Wie viele kleine Stücke sind jetzt blau?',
    ];
    return _turn(speech, [
      B.step(1, 2, title: 'Erweitern mit $k', clear: true),
      B.write('eq', B.text('${_bruch(n, d)} = ?/${z.d2}'), slot: 'title'),
      B.write('bruch-a', B.fraction(n, d), slot: 'work'),
      B.write('bruch-a', B.fraction(n, d, cut: k), slot: 'work', cue: 1),
      B.ask('q-ab-bruch', speech.last, 'number', expected: n * k, cue: 2),
    ]);
  }

  /// Das Kind färbt selbst: Stücke antippen, „Fertig“ (oder Zahl sagen).
  LumoBoardTurn _bruchBauen(int n, int d,
      {bool intro = false, String? vorher, int schritt = 1, int von = 1}) {
    final z = _z
      ..art = _AusbauArt.bruchBauen
      ..bauZiel = n
      ..bauNenner = d
      ..fehler = intro ? 0 : _z.fehler;
    _topic = LumoBoardTopic.fractionOps;
    final speech = [
      if (vorher != null) vorher,
      if (intro) 'Du baust den Bruch selbst.',
      'Der Kreis ist in ${d == 2 ? 2 : d} gleich große Stücke geteilt.',
      'Färbe ${_bruchName(n, d)}: Tippe die Stücke an und dann auf Fertig.',
    ];
    return _turn(speech, [
      B.step(schritt, von, title: 'Selbst bauen', clear: true),
      B.write('eq', B.text('Baue ${_bruch(n, d)}'), slot: 'title'),
      B.write('bau', B.fraction(0, d, pick: true, label: false), slot: 'work'),
      B.ask('q-ab-bau', 'Wie viele Stücke hast du gefärbt?', 'number',
          expected: z.bauZiel, cue: speech.length - 1),
    ]);
  }

  /// Zweite Übung nach einer Rechnung: das Kind baut eine neue Zahl.
  (int, int) get _bauUebung {
    final d = _z.d1 >= 3 ? _z.d1 : 4;
    final n = (d + 1) ~/ 2 >= d ? d - 1 : (d + 1) ~/ 2;
    return (n == _z.n1 && n > 1 ? n - 1 : n, d);
  }

  LumoBoardTurn _bruchAntwort(LumoBoardAnswer answer) {
    final z = _z;
    if (answer.questionId == 'q-ab-weiter') {
      final ja = answer.value == true ||
          RegExp(r'^\s*(ja|jo|gern|klar|okay|ok)\b', caseSensitive: false)
              .hasMatch('${answer.value}');
      if (!ja) {
        return _turn(['Alles klar. Das Ergebnis bleibt an der Tafel.'], [
          B.step(3, 3, title: 'Geschafft'),
        ], finished: true);
      }
      final (bn, bd) = _bauUebung;
      return _bruchBauen(bn, bd, schritt: 3, von: 3);
    }
    if (answer.questionId == 'q-ab-bau') {
      final n = lumoParseChildNumber(answer.value);
      if (n == z.bauZiel) {
        return _turn([
          'Super gebaut! Das sind ${_bruchName(z.bauZiel, z.bauNenner)}.',
          'Oben steht, wie viele Stücke gefärbt sind, unten, wie viele es insgesamt sind.',
        ], [
          B.write('bau', B.fraction(z.bauZiel, z.bauNenner, color: 'green'),
              slot: 'work'),
          B.write('eq', B.text('${_bruch(z.bauZiel, z.bauNenner)} gebaut'),
              slot: 'title', cue: 1),
          B.highlight('eq', color: 'green', cue: 1),
        ], finished: true);
      }
      z.fehler++;
      if (z.fehler >= 2) {
        return _turn([
          'Wir machen es gemeinsam: ${_bruchName(z.bauZiel, z.bauNenner)} heißt ${z.bauZiel} von ${z.bauNenner} Stücken.',
        ], [
          B.write('bau', B.fraction(z.bauZiel, z.bauNenner, color: 'green'),
              slot: 'work'),
          B.write('eq', B.text('${_bruch(z.bauZiel, z.bauNenner)} gebaut'),
              slot: 'title'),
        ], finished: true);
      }
      return _bruchBauen(z.bauZiel, z.bauNenner,
          vorher: n == null
              ? 'Ich habe keine Zahl verstanden.'
              : 'Du hast $n Stücke gefärbt. Wir brauchen ${z.bauZiel}. Probier es noch einmal.');
    }
    final got = lumoParseChildNumber(answer.value);
    switch (z.art) {
      case _AusbauArt.bruchPlus:
        final soll = z.n1 + z.n2;
        if (got == soll) {
          return _bruchErgebnis(
              'Genau: ${_bruchName(z.n1, z.d1)} und ${_bruchName(z.n2, z.d1)} sind ${_bruchName(soll, z.d1)}.',
              'Der Nenner bleibt ${z.d1}, weil die Stücke gleich groß bleiben.');
        }
        z.fehler++;
        if (got == z.d1 + z.d2 || got == soll + z.d1) {
          return _turn([
            'Der Nenner wird nicht zusammengezählt. Er sagt nur, wie groß die Stücke sind.',
            'Zähl die farbigen Stücke.'
          ], [
            B.highlight('bruch-a', color: 'blue'),
            B.highlight('bruch-b', color: 'orange'),
            B.ask('q-ab-bruch', 'Wie viele ${_stuecke(z.d1)} sind es zusammen?',
                'number', expected: soll, cue: 1),
          ]);
        }
        if (z.fehler >= 2) return _bruchZeigen();
        return _bruchPlus(retry: true);
      case _AusbauArt.bruchMinus:
        final soll = z.n1 - z.n2;
        if (got == soll) {
          return _bruchErgebnis(
              'Richtig: ${_bruchName(z.n1, z.d1)} weniger ${_bruchName(z.n2, z.d1)} sind ${_bruchName(soll, z.d1)}.',
              'Der Nenner bleibt ${z.d1}. Nur die Zahl oben wird kleiner.');
        }
        z.fehler++;
        if (z.fehler >= 2) return _bruchZeigen();
        return _bruchMinus(retry: true);
      case _AusbauArt.bruchVergleich:
        final a = z.n1 * z.d2, b = z.n2 * z.d1;
        final soll = a == b
            ? 'gleich groß'
            : a > b
                ? _bruch(z.n1, z.d1)
                : _bruch(z.n2, z.d2);
        final raw = '${answer.value}'.toLowerCase();
        final v = raw.contains('link') || raw.contains('erste')
            ? _bruch(z.n1, z.d1)
            : raw.contains('recht') || raw.contains('zweite')
                ? _bruch(z.n2, z.d2)
                : raw.replaceAll(' ', '');
        final ok = v == soll.replaceAll(' ', '') ||
            (soll == 'gleich groß' && v.contains('gleich')) ||
            _bruchZiffern('${answer.value}'.toLowerCase()).replaceAll(' ', '') ==
                soll;
        if (ok || z.fehler >= 1) {
          final warum = z.d1 == z.d2
              ? 'Die Stücke sind gleich groß, also gewinnt, wer mehr Stücke hat.'
              : z.n1 == z.n2
                  ? 'Gleich viele Stücke: Es gewinnen die größeren Stücke. Je kleiner die Zahl unten, desto größer das Stück.'
                  : 'Man sieht es am Kreis: Die größere Fläche ist der größere Bruch.';
          return _turn([
            ok ? 'Richtig!' : 'Schau genau: $soll ist größer.',
            if (soll == 'gleich groß') 'Beide bedecken gleich viel.' else warum,
          ], [
            if (soll != 'gleich groß')
              B.highlight(a > b ? 'bruch-a' : 'bruch-b', color: 'green'),
            B.write('eq',
                B.text(a == b
                    ? '${_bruch(z.n1, z.d1)} = ${_bruch(z.n2, z.d2)}'
                    : a > b
                        ? '${_bruch(z.n1, z.d1)} größer als ${_bruch(z.n2, z.d2)}'
                        : '${_bruch(z.n1, z.d1)} kleiner als ${_bruch(z.n2, z.d2)}'),
                slot: 'title',
                cue: 1),
            B.step(2, 2, title: 'Verglichen', cue: 1),
          ], finished: true);
        }
        z.fehler++;
        return _bruchVergleich(retry: true);
      case _AusbauArt.bruchGleich:
        final (_, ds, _, db, k) = _gleichPaar;
        final schnitt = k >= 2 && k <= 4 && ds * k <= 24;
        final ok = schnitt
            ? got == k
            : answer.value == true || '${answer.value}'.toLowerCase().startsWith('j');
        if (ok || z.fehler >= 1) {
          return _turn([
            ok
                ? 'Genau!'
                : schnitt
                    ? 'In ${_einStueck(ds)} passen $k ${_stuecke(db)}.'
                    : 'Beide bedecken gleich viel.',
            'Also sind ${_bruch(z.n1, z.d1)} und ${_bruch(z.n2, z.d2)} gleich groß.',
          ], [
            B.write('eq', B.text('${_bruch(z.n1, z.d1)} = ${_bruch(z.n2, z.d2)}'),
                slot: 'title', cue: 1),
            B.highlight('eq', color: 'green', cue: 1),
            B.step(2, 2, title: 'Gleich groß', cue: 1),
          ], finished: true);
        }
        z.fehler++;
        return _bruchGleich(retry: true);
      case _AusbauArt.bruchKuerzen || _AusbauArt.bruchErweitern:
        final kuerzen = z.art == _AusbauArt.bruchKuerzen;
        final soll = z.n2;
        final ok = got == soll;
        if (ok || z.fehler >= 1) {
          return _turn([
            ok ? 'Richtig!' : 'Es sind ${_bruchName(soll, z.d2)}.',
            kuerzen
                ? '${_bruch(z.n1, z.d1)} gekürzt durch ${z.faktor} ist ${_bruch(z.n2, z.d2)}. Oben und unten durch ${z.faktor} teilen.'
                : '${_bruch(z.n1, z.d1)} erweitert mit ${z.faktor} ist ${_bruch(z.n2, z.d2)}. Oben und unten mal ${z.faktor}.',
          ], [
            B.write('eq', B.text('${_bruch(z.n1, z.d1)} = ${_bruch(z.n2, z.d2)}'),
                slot: 'title', cue: 1),
            B.highlight('eq', color: 'green', cue: 1),
            B.step(2, 2, title: kuerzen ? 'Gekürzt' : 'Erweitert', cue: 1),
          ], finished: true);
        }
        z.fehler++;
        return _turn([
          kuerzen
              ? 'Zähl die großen Stücke, nicht die kleinen Striche.'
              : 'Zähl auch die kleinen Stücke zwischen den Strichen.',
        ], [
          B.point('bruch-a', part: 0),
          B.ask('q-ab-bruch', kuerzen
              ? 'Wie viele ${_stuecke(z.d2)} sind blau?'
              : 'Wie viele kleine Stücke sind jetzt blau?', 'number',
              expected: soll),
        ]);
      default:
        return _turn(['Lass uns die Aufgabe noch einmal anschauen.'], [_reask()]);
    }
  }

  /// Ergebnis an der Tafel lassen, dann anbieten, selbst einen Bruch zu bauen.
  LumoBoardTurn _bruchErgebnis(String lob, String warum) {
    final z = _z;
    final d = z.d1;
    final plus = z.art == _AusbauArt.bruchPlus;
    final soll = plus ? z.n1 + z.n2 : z.n1 - z.n2;
    const frage = 'Magst du jetzt selbst einen Bruch bauen?';
    return _turn([lob, warum, frage], [
      B.step(2, 3, title: 'Ergebnis'),
      B.write('eq',
          B.text('${_bruch(z.n1, d)} ${plus ? '+' : '−'} ${_bruch(z.n2, d)} = ${_bruch(soll, d)}'),
          slot: 'title'),
      B.highlight('eq', color: 'green'),
      B.write('bruch-c', B.fraction(soll, d, color: 'green'), slot: 'side', cue: 1),
      B.ask('q-ab-weiter', frage, 'yesNo', cue: 2),
    ]);
  }

  /// Nach zwei Fehlversuchen bei Plus/Minus: gemeinsam zeigen.
  LumoBoardTurn _bruchZeigen() {
    final z = _z;
    final d = z.d1;
    final plus = z.art == _AusbauArt.bruchPlus;
    final soll = plus ? z.n1 + z.n2 : z.n1 - z.n2;
    return _turn([
      'Wir machen es gemeinsam.',
      plus
          ? '${z.n1} Stücke und ${z.n2} Stücke sind $soll Stücke. Also ${_bruchName(soll, d)}.'
          : '${z.n1} Stücke, ${z.n2} fliegen weg, $soll bleiben. Also ${_bruchName(soll, d)}.',
    ], [
      B.write('bruch-c', B.fraction(soll, d, color: 'green'), slot: 'side', cue: 1),
      B.write('eq',
          B.text('${_bruch(z.n1, d)} ${plus ? '+' : '−'} ${_bruch(z.n2, d)} = ${_bruch(soll, d)}'),
          slot: 'title',
          cue: 1),
      B.highlight('eq', color: 'green', cue: 1),
      B.step(3, 3, title: 'Gemeinsam gelöst', cue: 1),
    ], finished: true);
  }

  LumoBoardTurn _bruchHilfe() {
    final z = _z;
    return switch (z.art) {
      _AusbauArt.bruchPlus => _bruchPlus(retry: true),
      _AusbauArt.bruchMinus => _bruchMinus(retry: true),
      _AusbauArt.bruchVergleich => _bruchVergleich(retry: true),
      _AusbauArt.bruchGleich => _bruchGleich(retry: true),
      _AusbauArt.bruchBauen => _bruchBauen(z.bauZiel, z.bauNenner,
          vorher:
              '${_bruchName(z.bauZiel, z.bauNenner)} heißt: ${z.bauZiel} Stücke färben.'),
      _ => _turn([
          'Schau auf die Striche im Kreis. Jedes Stück zählt einzeln.',
        ], [
          B.point('bruch-a', part: 0),
          _reask(),
        ]),
    };
  }

  // =========================================================== Zahlenstrahl

  LumoBoardTurn? _strahlStart(int a, bool minus, int b, {String? intro}) {
    if (b < 1 || a < 0) return null;
    if (!minus && a + b > 100) return null;
    if (minus && (b > a || a > 100)) return null;
    final hops = _strahlSpruenge(a, minus, b);
    if (hops.isEmpty || hops.length > LumoBoardLimits.maxLineHops) return null;
    final stops = <int>[a];
    for (final h in hops) {
      stops.add(stops.last + h);
    }
    final lo = stops.reduce((x, y) => x < y ? x : y) ~/ 10 * 10;
    var hi = (stops.reduce((x, y) => x > y ? x : y) + 9) ~/ 10 * 10;
    if (hi <= lo) hi = lo + 10;
    _z
      ..art = _AusbauArt.strahl
      ..a = a
      ..b = b
      ..minus = minus
      ..hops = hops
      ..von = lo
      ..bis = hi
      ..schritt = 0
      ..fehler = 0;
    _topic = LumoBoardTopic.numberLine;
    final op = minus ? '−' : '+';
    final teile = hops.map((h) => '${h.abs()}').join(' + ');
    final ueber = (minus && b % 10 > a % 10) || (!minus && a % 10 + b % 10 > 10);
    final speech = [
      if (intro != null) intro,
      'Wir rechnen $a ${minus ? 'minus' : 'plus'} $b am Zahlenstrahl.',
      hops.length == 1
          ? 'Wir springen in einem Schritt.'
          : ueber
              ? minus
                  ? 'Die $b zerlegen wir: zuerst zurück bis zum Zehner, dann die Zehner, dann der Rest.'
                  : 'Die $b zerlegen wir: zuerst bis zum nächsten Zehner, dann die Zehner, dann der Rest.'
              : 'Die $b zerlegen wir: erst die Zehner, dann die Einer.',
      _strahlFrage(0),
    ];
    final q = speech.length - 1;
    return _turn(speech, [
      B.step(1, hops.length + 1, title: 'Zerlegen', clear: true),
      B.write('eq', B.math('$a $op $b = ?'), slot: 'title'),
      B.write('strahl', B.numberLine(lo, hi, start: a)),
      B.point('strahl', part: 0, cue: q - 1),
      if (hops.length > 1)
        B.write('zerl', B.math('$b = $teile'), slot: 'side', cue: q - 1),
      B.write('teil', B.math(_strahlTeil(0)), slot: 'work', cue: q),
      B.ask('q-ab-strahl', _strahlFrage(0), 'number',
          expected: stops[1], cue: q),
    ]);
  }

  List<int> get _strahlStopps {
    final out = <int>[_z.a];
    for (final h in _z.hops) {
      out.add(out.last + h);
    }
    return out;
  }

  String _strahlTeil(int k) {
    final from = _strahlStopps[k], h = _z.hops[k];
    return '$from ${h < 0 ? '−' : '+'} ${h.abs()} = ?';
  }

  String _strahlFrage(int k) {
    final from = _strahlStopps[k], h = _z.hops[k];
    return 'Wo landen wir bei $from ${h < 0 ? 'minus' : 'plus'} ${h.abs()}?';
  }

  List<Map<String, Object?>> _strahlBild(int gezeigt, {int cue = 0}) => [
        B.write('strahl',
            B.numberLine(_z.von, _z.bis,
                start: _z.a, hops: _z.hops.sublist(0, gezeigt)),
            cue: cue),
        if (gezeigt > 0) B.point('strahl', part: gezeigt, cue: cue),
      ];

  LumoBoardTurn _strahlWeiter(String lob) {
    final z = _z;
    z
      ..schritt += 1
      ..fehler = 0;
    final stops = _strahlStopps;
    final op = z.minus ? '−' : '+';
    if (z.schritt >= z.hops.length) {
      final r = stops.last;
      return _turn([
        lob,
        'Wir sind bei $r gelandet. Also ist ${z.a} ${z.minus ? 'minus' : 'plus'} ${z.b} gleich $r.',
      ], [
        ..._strahlBild(z.hops.length),
        B.write('teil', B.math('${z.a} $op ${z.b} = $r'), slot: 'work', cue: 1),
        B.write('eq', B.math('${z.a} $op ${z.b} = $r'), slot: 'title', cue: 1),
        B.highlight('eq', color: 'green', cue: 1),
        B.step(z.hops.length + 1, z.hops.length + 1, title: 'Geschafft', cue: 1),
      ], finished: true);
    }
    final k = z.schritt;
    final h = z.hops[k];
    return _turn([
      lob,
      'Jetzt springen wir ${h.abs()} ${h < 0 ? 'zurück' : 'weiter'}.',
      _strahlFrage(k),
    ], [
      ..._strahlBild(k),
      B.step(k + 1, z.hops.length + 1, title: 'Sprung ${k + 1}', cue: 1),
      B.write('teil', B.math(_strahlTeil(k)), slot: 'work', cue: 2),
      B.ask('q-ab-strahl', _strahlFrage(k), 'number',
          expected: stops[k + 1], cue: 2),
    ]);
  }

  LumoBoardTurn _strahlAntwort(LumoBoardAnswer answer) {
    final z = _z;
    final got = lumoParseChildNumber(answer.value);
    final stops = _strahlStopps;
    final k = z.schritt;
    final soll = stops[k + 1];
    if (got == null) {
      return _turn(['Ich habe keine Zahl verstanden. Sag sie mir noch einmal.'],
          [_reask()]);
    }
    if (got == soll) return _strahlWeiter('Richtig, $soll!');
    z.fehler++;
    if (z.fehler >= 2) return _strahlZeigen();
    final h = z.hops[k];
    final from = stops[k];
    final tipp = h < 0 && got == from - h
        ? 'Achtung, beim Minus springen wir zurück, nach links.'
        : h > 0 && got == from - h
            ? 'Beim Plus springen wir nach vorne, nach rechts.'
            : (got - soll).abs() == 10
                ? 'Schau auf die Zehner. Zähl die Zehner noch einmal.'
                : (got - soll).abs() <= 2
                    ? 'Fast! Zähl vom Punkt aus noch einmal genau ${h.abs()} ${h < 0 ? 'zurück' : 'weiter'}.'
                    : 'Starte beim Punkt $from und spring ${h.abs()} ${h < 0 ? 'zurück' : 'weiter'}.';
    return _turn([tipp], [
      B.point('strahl', part: k),
      _reask(),
    ]);
  }

  /// Hilfe oder zweiter Fehlversuch: den Sprung gemeinsam zeigen.
  LumoBoardTurn _strahlZeigen() {
    final z = _z;
    final stops = _strahlStopps;
    final k = z.schritt;
    final h = z.hops[k];
    return _strahlWeiter(
        'Ich springe mit dir: ${stops[k]} ${h < 0 ? 'minus' : 'plus'} ${h.abs()} ist ${stops[k + 1]}.');
  }

  // ================================================================ Wissen

  List<_WSchritt> _wissensPlan(_WissenThema t) => switch (t) {
        _WissenThema.politik => [
            _WSchritt(
              titel: 'Die Grundidee',
              sagen: [
                'Politik heißt: Menschen entscheiden gemeinsam, welche Regeln für alle gelten.',
                'Erst sammelt man Ideen, dann redet man darüber, dann stimmt man ab.',
              ],
              tafel: [
                B.write('wissen', B.card('Gemeinsam entscheiden'), slot: 'title'),
                B.write('kette',
                    B.process(['Ideen sammeln', 'Darüber reden', 'Abstimmen', 'Regel gilt']),
                    cue: 1),
                B.point('kette', part: 2, cue: 1),
              ],
              frage: 'Worum geht es dabei?',
              art: 'choice',
              wahl: ['Regeln für alle', 'Fußball spielen', 'Kuchen backen'],
              richtig: 0,
              gut: 'Genau, es geht um Regeln, die für alle gelten.',
              korrektur: 'Es geht um Regeln, die für alle gelten.',
              hilfe: 'Stell dir vor, alle in einem Land überlegen gemeinsam, welche Regeln gut sind.',
            ),
            _WSchritt(
              titel: 'Wie in der Klasse',
              sagen: [
                'Das ist wie in deiner Klasse.',
                'Stell dir vor, ihr stimmt über einen Ausflug ab. So viele Kinder sind für jedes Ziel.',
              ],
              tafel: [
                B.write('wissen', B.card('Abstimmung in der Klasse'), slot: 'title'),
                B.write('balken', B.bars(['Zoo', 'Museum', 'Wald'], [12, 7, 5]),
                    cue: 1),
              ],
              frage: 'Welcher Ausflug gewinnt?',
              art: 'choice',
              wahl: ['Zoo', 'Museum', 'Wald'],
              richtig: 0,
              gut: 'Genau, der Zoo hat die meisten Stimmen. Das nennt man Mehrheit.',
              korrektur: 'Der Zoo hat die meisten Stimmen, 12. Die meisten Stimmen gewinnen. Das nennt man Mehrheit.',
              hilfe: 'Schau, welcher Balken am höchsten ist.',
            ),
            _WSchritt(
              titel: 'Deine Meinung',
              sagen: [
                'In einer Demokratie dürfen alle ihre Meinung sagen.',
                'Die Erwachsenen wählen Menschen, die für alle entscheiden.',
              ],
              tafel: [
                B.write('wissen', B.card('Meine Meinung zählt'), slot: 'title'),
                B.write('kette',
                    B.process(['Meinung sagen', 'Zuhören', 'Abstimmen']),
                    cue: 1),
              ],
              frage: 'Darfst du deine Meinung sagen?',
              art: 'yesNo',
              richtig: true,
              gut: 'Ja! Und gut zuhören gehört auch dazu.',
              korrektur: 'Doch, du darfst deine Meinung sagen. Und gut zuhören gehört auch dazu.',
              hilfe: 'Denk an deine Klasse: Darfst du dort sagen, was du denkst?',
            ),
          ],
        _WissenThema.wahl => [
            _WSchritt(
              titel: 'Abstimmen',
              sagen: [
                'Bei einer Wahl entscheiden viele Menschen gemeinsam.',
                'Stell dir vor, deine Klasse stimmt über den Ausflug ab.',
              ],
              tafel: [
                B.write('wissen', B.card('Wahl', 'gemeinsam entscheiden'), slot: 'title'),
                B.write('balken', B.bars(['Zoo', 'Museum', 'Wald'], [12, 7, 5]),
                    cue: 1),
              ],
              frage: 'Wohin geht der Ausflug?',
              art: 'choice',
              wahl: ['Zoo', 'Museum', 'Wald'],
              richtig: 0,
              gut: 'Genau, der Zoo hat die meisten Stimmen. Das nennt man Mehrheit.',
              korrektur: 'Der Zoo hat die meisten Stimmen. Die meisten Stimmen gewinnen.',
              hilfe: 'Schau, welcher Balken am höchsten ist.',
            ),
            _WSchritt(
              titel: 'Geheim wählen',
              sagen: [
                'Bei einer echten Wahl kreuzt jeder geheim auf einem Zettel an.',
                'Dann werden alle Zettel gezählt.',
              ],
              tafel: [
                B.write('wissen', B.card('Geheim wählen'), slot: 'title'),
                B.write('kette',
                    B.process(['Zettel ankreuzen', 'Einwerfen', 'Auszählen']),
                    cue: 1),
              ],
              frage: 'Muss man sagen, was man gewählt hat?',
              art: 'yesNo',
              richtig: false,
              gut: 'Richtig, das ist geheim. Niemand muss es sagen.',
              korrektur: 'Nein, die Wahl ist geheim. Niemand muss es sagen.',
              hilfe: 'Geheim heißt: Nur du weißt, was auf deinem Zettel steht.',
            ),
            _WSchritt(
              titel: 'Wer wählt?',
              sagen: [
                'Bei großen Wahlen wählen die Erwachsenen.',
                'Kinder dürfen trotzdem mitbestimmen, zum Beispiel bei der Klassensprecherwahl.',
              ],
              tafel: [
                B.write('wissen', B.card('Meine Stimme in der Klasse'), slot: 'title'),
              ],
              frage: 'Darfst du in deiner Klasse mitstimmen?',
              art: 'yesNo',
              richtig: true,
              gut: 'Ja! In der Klasse zählt deine Stimme.',
              korrektur: 'Doch, in der Klasse darfst du mitstimmen.',
              hilfe: 'Denk an die Klassensprecherwahl.',
            ),
          ],
        _WissenThema.gesetz => [
            _WSchritt(
              titel: 'Regeln für alle',
              sagen: [
                'Ein Gesetz ist eine Regel für ein ganzes Land.',
                'Viele Menschen beraten darüber und stimmen ab. Dann gilt es für alle.',
              ],
              tafel: [
                B.write('wissen', B.card('Gesetz', 'Regel für ein ganzes Land'), slot: 'title'),
                B.write('kette',
                    B.process(['Idee', 'Beraten', 'Abstimmen', 'Gilt für alle']),
                    cue: 1),
                B.point('kette', part: 3, cue: 1),
              ],
              frage: 'Für wen gilt ein Gesetz?',
              art: 'choice',
              wahl: ['Für alle', 'Nur für Kinder', 'Für niemanden'],
              richtig: 0,
              gut: 'Genau, ein Gesetz gilt für alle.',
              korrektur: 'Ein Gesetz gilt für alle, für Kinder und Erwachsene.',
              hilfe: 'Schau auf das letzte Kästchen.',
            ),
            _WSchritt(
              titel: 'Wozu Gesetze?',
              sagen: [
                'Gesetze schützen uns.',
                'Zum Beispiel: Bei Rot bleiben alle an der Ampel stehen.',
              ],
              tafel: [
                B.write('wissen', B.card('Bei Rot: stehen bleiben'), slot: 'title'),
              ],
              frage: 'Was macht man bei Rot an der Ampel?',
              art: 'choice',
              wahl: ['Stehen bleiben', 'Schnell laufen'],
              richtig: 0,
              gut: 'Richtig. So schützt die Regel alle.',
              korrektur: 'Bei Rot bleibt man stehen. So schützt die Regel alle.',
              hilfe: 'Rot heißt: Stopp.',
            ),
          ],
        _WissenThema.steuern => [
            _WSchritt(
              titel: 'Geld für alle',
              sagen: [
                'Steuern sind Geld, das Erwachsene und Firmen an den Staat zahlen.',
                'Das Geld kommt in eine gemeinsame Kasse.',
              ],
              tafel: [
                B.write('wissen', B.card('Steuern', 'Geld für alle'), slot: 'title'),
                B.write('kette',
                    B.process(['Alle zahlen ein', 'Gemeinsame Kasse', 'Für alle da']),
                    cue: 1),
                B.point('kette', part: 1, cue: 1),
              ],
              frage: 'Wer zahlt Steuern?',
              art: 'choice',
              wahl: ['Erwachsene, Firmen', 'Nur Kinder', 'Niemand'],
              richtig: 0,
              gut: 'Genau, Erwachsene und Firmen zahlen Steuern.',
              korrektur: 'Steuern zahlen Erwachsene und Firmen, nicht die Kinder.',
              hilfe: 'Denk an die Erwachsenen, die arbeiten gehen.',
            ),
            _WSchritt(
              titel: 'Wofür?',
              sagen: [
                'Von diesem Geld bezahlt der Staat Dinge, die allen gehören.',
                'Zum Beispiel Schulen, Straßen und Spitäler.',
              ],
              tafel: [
                B.write('wissen', B.card('Steuern', 'Geld für alle'), slot: 'title'),
                B.write('kette',
                    B.process(['Gemeinsame Kasse', 'Schulen', 'Straßen', 'Spitäler'])),
                B.highlight('kette', part: 1, color: 'green', cue: 1),
                B.highlight('kette', part: 2, color: 'green', cue: 1),
                B.highlight('kette', part: 3, color: 'green', cue: 1),
              ],
              frage: 'Was wird mit Steuern bezahlt?',
              art: 'choice',
              wahl: ['Schulen, Straßen', 'Dein Spielzeug', 'Süßigkeiten'],
              richtig: 0,
              gut: 'Richtig, Schulen und Straßen gehören allen.',
              korrektur: 'Dein Spielzeug kaufen deine Eltern. Mit Steuern bezahlt man Dinge für alle, wie Schulen und Straßen.',
              hilfe: 'Was benutzen alle Kinder gemeinsam?',
            ),
            _WSchritt(
              titel: 'Wie eine Klassenkasse',
              sagen: [
                'Stell dir eine Klassenkasse vor.',
                'Vier Kinder legen je 2 Euro hinein.',
              ],
              tafel: [
                B.write('wissen', B.card('Klassenkasse'), slot: 'title'),
                B.write('geld', B.money([200, 200, 200, 200]), cue: 1),
              ],
              frage: 'Wie viele Euro sind in der Klassenkasse?',
              art: 'number',
              richtig: 8,
              gut: 'Super, 8 Euro! Davon kauft die Klasse einen Ball für alle. So ähnlich funktionieren Steuern.',
              korrektur: 'Zähl die Münzen: 2, 4, 6, 8. Es sind 8 Euro. Davon kauft die Klasse einen Ball für alle.',
              hilfe: 'Zähl in Zweierschritten: 2, 4, …',
            ),
          ],
        _WissenThema.sparen => [
            _WSchritt(
              titel: 'Ins Sparschwein',
              sagen: [
                'Sparen heißt: Geld nicht gleich ausgeben, sondern aufheben.',
                'Jede Woche kommen 2 Euro ins Sparschwein.',
              ],
              tafel: [
                B.write('wissen', B.card('Sparen', 'jede Woche 2 Euro'), slot: 'title'),
                B.write('geld', B.money([200]), slot: 'side'),
                B.write('strahl', B.numberLine(0, 10, start: 0, hops: [2, 2]),
                    cue: 1),
              ],
              frage: 'Wie viele Euro sind nach 5 Wochen drin?',
              art: 'number',
              richtig: 10,
              gut: 'Richtig, 10 Euro! Jede Woche 2 Euro mehr.',
              korrektur: '2, 4, 6, 8, 10. Nach 5 Wochen sind es 10 Euro.',
              hilfe: 'Spring weiter in Zweierschritten: 2, 4, 6 …',
            ),
            _WSchritt(
              titel: 'Wofür sparen?',
              sagen: [
                'Mit gespartem Geld kann man sich später etwas Größeres kaufen.',
              ],
              tafel: [
                B.write('wissen', B.card('Gespart: 10 Euro'), slot: 'title'),
                B.write('strahl',
                    B.numberLine(0, 10, start: 0, hops: [2, 2, 2, 2, 2])),
              ],
              frage: 'Warum spart man?',
              art: 'choice',
              wahl: ['Für später', 'Damit es weg ist'],
              richtig: 0,
              gut: 'Genau, für etwas, das man sich später wünscht.',
              korrektur: 'Man spart für später, für etwas, das man sich wünscht.',
              hilfe: 'Gespartes Geld bleibt da, bis du es brauchst.',
            ),
          ],
        _WissenThema.wirtschaft => [
            _WSchritt(
              titel: 'Warum etwas kostet',
              sagen: [
                'Für ein Eis braucht man Milch, Zucker und Früchte.',
                'Menschen arbeiten, damit daraus Eis wird, und ein Laden verkauft es.',
              ],
              tafel: [
                B.write('wissen', B.card('Ein Eis', 'Was steckt drin?'), slot: 'title'),
                B.write('kette',
                    B.process(['Milch, Zucker', 'Arbeit', 'Laden', 'Eis']),
                    cue: 1),
              ],
              frage: 'Warum kostet ein Eis Geld?',
              art: 'choice',
              wahl: ['Zutaten und Arbeit', 'Weil es kalt ist', 'Es kostet nichts'],
              richtig: 0,
              gut: 'Genau, Zutaten und Arbeit kosten Geld.',
              korrektur: 'Zutaten und Arbeit kosten Geld, darum kostet auch das Eis.',
              hilfe: 'Schau, was alles nötig ist, bis das Eis fertig ist.',
            ),
            _WSchritt(
              titel: 'Viele wollen es',
              sagen: [
                'Stell dir einen Eisladen vor.',
                'An einem Wintertag verkauft er 5 Eis, an einem Sommertag 40.',
              ],
              tafel: [
                B.write('wissen', B.card('Beispiel: ein Eisladen'), slot: 'title'),
                B.write('balken', B.bars(['Wintertag', 'Sommertag'], [5, 40]),
                    cue: 1),
              ],
              frage: 'Wann wollen mehr Leute Eis?',
              art: 'choice',
              wahl: ['Sommertag', 'Wintertag'],
              richtig: 0,
              gut: 'Genau. Wenn viele etwas wollen, verkauft der Laden mehr.',
              korrektur: 'Am Sommertag. Wenn viele etwas wollen, verkauft der Laden mehr.',
              hilfe: 'Schau, welcher Balken höher ist.',
            ),
            _WSchritt(
              titel: 'Wirtschaft',
              sagen: [
                'Alle zusammen, die etwas herstellen, verkaufen und kaufen, nennt man Wirtschaft.',
              ],
              tafel: [
                B.write('wissen', B.card('Wirtschaft'), slot: 'title'),
                B.write('kette', B.process(['Herstellen', 'Verkaufen', 'Kaufen'])),
              ],
              frage: 'Was gehört zur Wirtschaft?',
              art: 'choice',
              wahl: ['Herstellen, kaufen', 'Nur schlafen'],
              richtig: 0,
              gut: 'Richtig! Auch du gehörst dazu, wenn du etwas kaufst.',
              korrektur: 'Herstellen, verkaufen und kaufen gehören zur Wirtschaft. Auch du, wenn du etwas kaufst.',
              hilfe: 'Schau auf die drei Kästchen.',
            ),
          ],
        _WissenThema.geld => [
            _WSchritt(
              titel: 'Tauschen',
              sagen: [
                'Früher haben die Menschen Dinge getauscht, zum Beispiel Eier gegen Brot.',
                'Heute nehmen wir Geld. Damit kann man fast alles bezahlen.',
              ],
              tafel: [
                B.write('wissen', B.card('Geld', 'zum Tauschen'), slot: 'title'),
                B.write('kette',
                    B.process(['Arbeiten', 'Geld bekommen', 'Einkaufen']),
                    cue: 1),
              ],
              frage: 'Wofür benutzt man Geld?',
              art: 'choice',
              wahl: ['Zum Bezahlen', 'Zum Essen', 'Zum Malen'],
              richtig: 0,
              gut: 'Genau, zum Bezahlen.',
              korrektur: 'Geld benutzt man zum Bezahlen.',
              hilfe: 'Was gibst du im Geschäft her, wenn du etwas kaufst?',
            ),
            _WSchritt(
              titel: 'Münzen und Scheine',
              sagen: [
                'Es gibt Münzen und Scheine.',
                'Hundert Cent sind ein Euro.',
              ],
              tafel: [
                B.write('wissen', B.card('Euro und Cent'), slot: 'title'),
                B.write('geld', B.money([1, 2, 5, 10, 20, 50, 100, 200, 500, 1000])),
                B.highlight('geld', part: 6, color: 'green', cue: 1),
              ],
              frage: 'Wie viele Cent sind 1 Euro?',
              art: 'number',
              richtig: 100,
              gut: 'Richtig, 100 Cent sind 1 Euro.',
              korrektur: '100 Cent sind 1 Euro.',
              hilfe: 'Hör noch einmal hin: Hundert Cent sind …',
            ),
            _WSchritt(
              titel: 'Zusammenzählen',
              sagen: [
                'Jetzt zählen wir Geld zusammen.',
                'Ein Euro, fünfzig Cent und zwanzig Cent.',
              ],
              tafel: [
                B.write('wissen', B.card('Zusammenzählen'), slot: 'title'),
                B.write('geld', B.money([100, 50, 20]), cue: 1),
              ],
              frage: 'Wie viele Cent sind das zusammen?',
              art: 'number',
              richtig: 170,
              gut: 'Richtig, 170 Cent, also 1 Euro 70.',
              korrektur: '100 und 50 sind 150, dazu 20 sind 170 Cent. Das ist 1 Euro 70.',
              hilfe: '1 Euro sind 100 Cent. Dazu 50, dann 20.',
            ),
          ],
      };

  LumoBoardTurn _wissenStart(_WissenThema t) {
    _z
      ..art = _AusbauArt.wissen
      ..thema = t
      ..schritt = 0
      ..fehler = 0;
    _topic = LumoBoardTopic.knowledge;
    return _wissenSchritt(0);
  }

  LumoBoardTurn _wissenSchritt(int i, {List<String> vorher = const []}) {
    final plan = _wissensPlan(_z.thema);
    final s = plan[i];
    final off = vorher.length;
    Map<String, Object?> verschoben(Map<String, Object?> a) =>
        {...a, 'cue': ((a['cue'] as int?) ?? 0) + off};
    final speech = [...vorher, ...s.sagen, s.frage];
    final q = speech.length - 1;
    return _turn(speech, [
      B.step(i + 1, plan.length, title: s.titel, clear: true, cue: off),
      ...s.tafel.map(verschoben),
      B.ask('q-ab-wissen', s.frage, s.art,
          choices: s.wahl,
          expected: s.art == 'number' ? s.richtig : null,
          cue: q),
    ]);
  }

  bool _wissenRichtig(_WSchritt s, Object? value) {
    switch (s.art) {
      case 'number':
        return lumoParseChildNumber(value) == s.richtig;
      case 'yesNo':
        final ja = value == true ||
            (value is String &&
                RegExp(r'^\s*(ja|jo|jep|doch|klar|sicher)', caseSensitive: false)
                    .hasMatch(value));
        final nein = value == false ||
            (value is String &&
                RegExp(r'^\s*(nein|nee|ne|nö|noe)\b', caseSensitive: false)
                    .hasMatch(value));
        return s.richtig == true ? ja : nein;
      default:
        final v = '$value'.toLowerCase().trim();
        final soll = s.wahl[s.richtig as int].toLowerCase();
        if (v == soll) return true;
        for (var i = 0; i < s.wahl.length; i++) {
          final w = s.wahl[i].toLowerCase();
          final kern = w.split(RegExp(r'[ ,]+')).where((t) => t.length > 3);
          if (kern.any(v.contains)) return i == s.richtig;
        }
        return false;
    }
  }

  LumoBoardTurn _wissenAntwort(LumoBoardAnswer answer) {
    final z = _z;
    final plan = _wissensPlan(z.thema);
    final s = plan[z.schritt];
    final ok = _wissenRichtig(s, answer.value);
    if (!ok && z.fehler == 0) {
      z.fehler = 1;
      return _turn([s.hilfe, s.frage], [
        if (s.tafel.length > 1) B.point(s.tafel[1]['id'] as String),
        B.ask('q-ab-wissen', s.frage, s.art,
            choices: s.wahl,
            expected: s.art == 'number' ? s.richtig : null,
            cue: 1),
      ]);
    }
    final satz = ok ? s.gut : s.korrektur;
    z
      ..fehler = 0
      ..schritt += 1;
    if (z.schritt >= plan.length) {
      return _turn([
        satz,
        'Das war die Tafel dazu. Frag mich gern noch etwas!',
      ], [
        B.highlight('wissen', color: 'green'),
      ], finished: true);
    }
    return _wissenSchritt(z.schritt, vorher: [satz]);
  }

  LumoBoardTurn _wissenHilfe() {
    final s = _wissensPlan(_z.thema)[_z.schritt];
    return _turn([s.hilfe, s.frage], [
      if (s.tafel.length > 1) B.point(s.tafel[1]['id'] as String),
      B.ask('q-ab-wissen', s.frage, s.art,
          choices: s.wahl,
          expected: s.art == 'number' ? s.richtig : null,
          cue: 1),
    ]);
  }
}
