part of 'lumo_board_tutor.dart';

// Tafel-Nachhilfe (Auftrag Heinz, 8.12.2026): LUMO erkennt die Aufgabe des
// Kindes und zeichnet sie Schritt für Schritt auf die Tafel – schriftliches
// Rechnen in der Stellenwerttafel, Einmaleins mit Merkhilfe (Anker +
// Malpunktfeld), Silbenbögen, Wortarten und Satzglieder. Das Kind rechnet
// bzw. sucht jeden Schritt selbst; erst wenn es sich schwer tut, zeigt LUMO
// den Schritt gemeinsam. Alles offline und im Schema `lumo.board.v1`.

class _TafelZustand {
  // Schriftlich
  String op = '+';
  int a = 0, b = 0;
  int stellen = 0;
  int place = 0;
  int carryIn = 0;
  List<String> result = const [];
  List<String> carry = const [];
  int wrong = 0;
  // Division
  int divRest = 0;
  int divPos = 0;
  String quot = '';
  // Einmaleins
  LumoEinmaleinsWeg? weg;
  int origA = 0, origB = 0;
  int reihe = 0, reiheFrage = 0;
  // Deutsch
  LumoSatzAnalyse? satz;
  LumoWortart? wortart;
  LumoSatzglied? glied;
  Set<int> gesucht = const {};
  Set<int> gefunden = {};
  // Klären
  List<int> zahlen = const [];
}

const _helpPattern =
    r'zu schwer|versteh|weiß nicht|weiss nicht|keine ahnung|hilf|kapier|merk|ich kann das nicht|zeig';

const _stellenNamen = [
  'Einer', 'Zehner', 'Hunderter', 'Tausender', 'Zehntausender',
  'Hunderttausender', 'Millionen',
];

String _kurz(LumoWortart a) => switch (a) {
      LumoWortart.nomen => 'Nomen',
      LumoWortart.verb => 'Verb',
      LumoWortart.adjektiv => 'Adjektiv',
      LumoWortart.artikel => 'Artikel',
      LumoWortart.pronomen => 'Pronomen',
      _ => 'Wort',
    };

String _deutschName(LumoWortart a) => switch (a) {
      LumoWortart.nomen => 'Namenwort',
      LumoWortart.verb => 'Tunwort',
      LumoWortart.adjektiv => 'Wiewort',
      LumoWortart.artikel => 'Begleiter',
      LumoWortart.pronomen => 'Fürwort',
      _ => 'Wort',
    };

String _tag(LumoWortart a) => switch (a) {
      LumoWortart.nomen => 'nomen',
      LumoWortart.verb => 'verb',
      LumoWortart.adjektiv => 'adjektiv',
      LumoWortart.artikel => 'artikel',
      LumoWortart.pronomen => 'pronomen',
      _ => 'none',
    };

extension _TafelPlaene on LumoBoardTutor {
  _TafelZustand get z => _tafel;

  /// Neue Erkennung für alles, was die bisherige Offline-Tafel nicht kennt.
  /// `null` = kein Lernthema erkannt.
  LumoBoardTurn? _tafelStart(String question) {
    final e = lumoErkenneAufgabe(question);
    return switch (e) {
      null => null,
      LumoRechenAufgabe r => _tafelRechnen(r),
      LumoEinmaleinsReihe(:final reihe) => _startReihe(reihe),
      LumoSilbenAufgabe(:final wort) => startSyllables(wort),
      LumoWortartAufgabe(:final ziel, :final satz, :final wort) => wort == null
          ? _startWortart(ziel, satz)
          : _startWortart(ziel, satz)._mitIntro(
              '„$wort“ ist ${ziel == LumoWortart.verb ? 'ein Verb' : ziel == LumoWortart.adjektiv ? 'ein Adjektiv' : 'ein Nomen'} – ${ziel == LumoWortart.verb ? 'ein Tunwort' : ziel == LumoWortart.adjektiv ? 'ein Wiewort' : 'ein Namenwort'}.'),
      LumoSatzgliedAufgabe(:final ziel, :final satz) => _startSatzglied(ziel, satz),
      LumoPraedikatAdjektivVergleich(:final satz) => _vergleicheGrammatik(satz),
      LumoUnsicher u => _klaeren(u),
    };
  }

  LumoBoardTurn _tafelRechnen(LumoRechenAufgabe r) {
    final op = lumoRechenzeichen(r.art);
    if (r.merkhilfe && r.art == LumoRechenart.mal && r.a >= 1 && r.a <= 10 &&
        r.b >= 1 && r.b <= 10) {
      return _startEinmaleins(r.a, r.b);
    }
    switch (r.weg) {
      case LumoRechenweg.schriftlich:
        return _startSchriftlich(r.a, op, r.b);
      case LumoRechenweg.ausserhalb when r.art == LumoRechenart.minus:
        _topic = LumoBoardTopic.outOfRange;
        return _turn([
          '${r.a} minus ${r.b}: Da müssten wir mehr wegnehmen, als da ist.',
          'Solche Zahlen unter null lernst du erst später. Schau noch einmal in die Angabe – vielleicht ist es ${r.b} minus ${r.a}?'
        ], [
          B.step(1, 1, title: 'Mehr weg als da ist', clear: true),
          B.write('eq', B.math('${r.a} − ${r.b} = ?'), slot: 'title'),
          B.write('note', B.text('Unter null: erst später'), slot: 'side', cue: 1),
          B.ask('q-neu', 'Wie heißt die Aufgabe genau?', 'free', cue: 1),
        ]);
      case LumoRechenweg.ausserhalb when r.art == LumoRechenart.geteilt && r.b == 0:
        _topic = LumoBoardTopic.outOfRange;
        return _turn([
          'Durch null kann man nicht teilen – es gibt keine null Gruppen.',
          'Sag mir eine andere Aufgabe.'
        ], [
          B.step(1, 1, title: 'Durch null geht nicht', clear: true),
          B.write('eq', B.math('${r.a} : 0'), slot: 'title'),
          B.ask('q-neu', 'Welche Aufgabe rechnen wir?', 'free', cue: 1),
        ]);
      default:
        return _startArithmetic(r.a, switch (r.art) {
          LumoRechenart.plus => '+',
          LumoRechenart.minus => '−',
          LumoRechenart.mal => '×',
          LumoRechenart.geteilt => '÷',
        }, r.b);
    }
  }

  // ------------------------------------------------------------ Schriftlich

  String _resultString() => [for (final c in z.result.reversed) c].join();
  String _carryString() => [for (final c in z.carry.reversed) c].join();

  int _digit(int n, int place) => (n ~/ _pow10(place)) % 10;
  static int _pow10(int p) {
    var r = 1;
    for (var i = 0; i < p; i++) {
      r *= 10;
    }
    return r;
  }

  LumoBoardTurn _startSchriftlich(int a, String op, int b) {
    _topic = LumoBoardTopic.written;
    _wrong = 0;
    final t = z
      ..op = op
      ..wrong = 0
      ..carryIn = 0
      ..place = 0;
    if (op == '×' && a < 10 && b >= 10) {
      // Die große Zahl steht oben, der einstellige Faktor unten.
      t
        ..a = b
        ..b = a;
    } else {
      t
        ..a = a
        ..b = b;
    }
    if (op == ':') return _startDivision();
    final ergebnis = switch (op) {
      '+' => t.a + t.b,
      '−' => t.a - t.b,
      _ => t.a * t.b,
    };
    final w = [
      '${t.a}'.length,
      '${t.b}'.length,
      '$ergebnis'.length,
    ].reduce((x, y) => x > y ? x : y);
    t
      ..stellen = w
      ..result = List.filled(w, '_')
      ..carry = List.filled(w, '_');
    t.result[0] = '?';
    final name = switch (op) { '+' => 'plus', '−' => 'minus', _ => 'mal' };
    final speech = <String>[
      'Wir rechnen ${t.a} $name ${t.b} schriftlich.',
      if (op != '×')
        'Wir schreiben die Zahlen genau untereinander: Einer unter Einer, Zehner unter Zehner.'
      else
        'Wir rechnen von hinten nach vorne: zuerst die Einer.',
      'Wir beginnen hinten bei den Einern.',
      _spaltenFrage(),
    ];
    return _turn(speech, [
      B.step(1, w + 1, title: 'Schriftlich $name', clear: true),
      B.write('eq', B.math('$a $op $b = ?'), slot: 'title'),
      B.write('col', _colContent(), slot: 'work', cue: 1),
      B.highlight('col', part: 0, cue: 2),
      B.point('col', part: 0, cue: 2),
      B.ask('q-col', _spaltenFrage(kurz: true), 'number', expected: _spaltenSoll(), cue: 3),
    ]);
  }

  Map<String, Object?> _colContent() => B.column(
        ['${z.a}', '${z.b}'],
        op: z.op,
        carry: z.carry.any((c) => c != '_') ? _carryString() : null,
        result: _resultString(),
      );

  /// Soll-Wert der aktuellen Spalte (was das Kind sagen soll).
  int _spaltenSoll() {
    final p = z.place;
    switch (z.op) {
      case '+':
        return _digit(z.a, p) + _digit(z.b, p) + z.carryIn;
      case '−':
        final oben = _digit(z.a, p);
        final unten = _digit(z.b, p) + z.carryIn;
        return oben >= unten ? oben - unten : 10 + oben - unten;
      default:
        return _digit(z.a, p) * z.b + z.carryIn;
    }
  }

  String _spaltenFrage({bool kurz = false}) {
    final p = z.place;
    final stelle = _stellenNamen[p];
    final c = z.carryIn;
    switch (z.op) {
      case '+':
        final rech = '${_digit(z.a, p)} + ${_digit(z.b, p)}${c > 0 ? ' + $c' : ''}';
        return kurz ? 'Was ist $rech?' : 'Bei den $stelle: Was ist $rech${c > 0 ? ' (mit der Merkzahl)' : ''}?';
      case '−':
        final oben = _digit(z.a, p);
        final unten = _digit(z.b, p) + c;
        final ziel = oben >= unten ? oben : 10 + oben;
        return kurz
            ? 'Von $unten auf $ziel?'
            : 'Bei den $stelle ergänzen wir: Von $unten auf $ziel – wie viel fehlt?';
      default:
        final rech = '${z.b} · ${_digit(z.a, p)}${c > 0 ? ' + $c' : ''}';
        return kurz ? 'Was ist $rech?' : 'Bei den $stelle: Was ist $rech${c > 0 ? ' (mit der Merkzahl)' : ''}?';
    }
  }

  bool _spaltenFertig() {
    final p = z.place;
    final hoechste = '${z.a}'.length > '${z.b}'.length || z.op == '×'
        ? '${z.a}'.length
        : '${z.b}'.length;
    return p >= hoechste && z.carryIn == 0;
  }

  LumoBoardTurn _schriftlichAntwort(LumoBoardAnswer answer) {
    if (z.op == ':') return _divisionAntwort(answer);
    final n = lumoParseChildNumber(answer.value);
    if (n == null) {
      return _turn(['Ich habe keine Zahl verstanden. Sag sie mir noch einmal.'], [_reask()]);
    }
    final soll = _spaltenSoll();
    final p = z.place;
    final stelle = _stellenNamen[p];
    final digit = soll % 10;
    final ueber = soll ~/ 10;
    final nurZiffer = soll >= 10 && n == digit && z.op != '−';
    if (n == soll || nurZiffer) {
      return _spalteSchreiben(
          supported: false,
          lob: nurZiffer
              ? 'Genau, $digit schreiben wir hin! Die ganze Spalte ergibt $soll – die $ueber merken wir uns.'
              : 'Passt genau, $soll!');
    }
    z.wrong++;
    final speech = <String>[];
    final actions = <Map<String, Object?>>[];
    if (z.carryIn > 0 && (n == soll - z.carryIn || (z.op == '−' && n == soll + z.carryIn))) {
      speech.add('Fast! Denk an die Merkzahl ${z.carryIn} bei den $stelle.');
      actions.add(B.highlight('col', part: p, color: 'orange'));
    } else if (z.op == '−' && n == _digit(z.b, p) + z.carryIn - _digit(z.a, p) && n > 0) {
      speech.add('Achtung: Wir ergänzen immer von unten nach oben. Die obere Zahl ist kleiner, darum nehmen wir 1 Zehner dazu.');
      actions.add(B.highlight('col', part: p, color: 'orange'));
    } else if ((n - soll).abs() == 1) {
      speech.add('Fast! Rechne die Spalte noch einmal ganz langsam.');
      actions.add(B.point('col', part: p));
    } else {
      speech.add(switch (z.op) {
        '+' => 'Schau nur auf die $stelle: Die Ziffern übereinander zählen wir zusammen.',
        '−' => 'Schau nur auf die $stelle: Wie viel fehlt von der unteren zur oberen Zahl?',
        _ => 'Schau nur auf die $stelle: Wir rechnen ${z.b} mal ${_digit(z.a, p)}.',
      });
      actions.add(B.point('col', part: p));
    }
    if (z.wrong >= 2) {
      return _spalteSchreiben(supported: true, lob: speech.first);
    }
    actions.add(_reask(cue: speech.length - 1));
    return _turn(speech, actions);
  }

  /// Ziffer der aktuellen Spalte eintragen, Merkzahl setzen, weiter.
  LumoBoardTurn _spalteSchreiben({required bool supported, required String lob}) {
    final soll = _spaltenSoll();
    final p = z.place;
    final digit = soll % 10;
    final ueber = z.op == '−'
        ? (_digit(z.a, p) < _digit(z.b, p) + z.carryIn ? 1 : 0)
        : soll ~/ 10;
    final speech = <String>[lob];
    if (supported) {
      speech.add(switch (z.op) {
        '−' => 'Ich zeig es dir: Von ${_digit(z.b, p) + z.carryIn} auf ${soll + _digit(z.b, p) + z.carryIn} fehlen $soll.',
        '+' => 'Ich zeig es dir: Das ergibt $soll.',
        _ => 'Ich zeig es dir: Das ergibt $soll.',
      });
    }
    if (ueber > 0) {
      speech.add(z.op == '−'
          ? 'Wir schreiben $digit und merken uns 1 – die kommt unten bei den ${_stellenNamen[p + 1]} dazu.'
          : 'Wir schreiben $digit und merken uns $ueber bei den ${_stellenNamen[p + 1]}.');
    } else {
      speech.add('Wir schreiben $digit.');
    }
    z.result[p] = '$digit';
    if (p + 1 < z.stellen) z.carry[p + 1] = ueber > 0 ? '$ueber' : '_';
    z
      ..carryIn = ueber
      ..place = p + 1
      ..wrong = 0;
    // Bei Mal: übrig gebliebene Merkzahl vorne hinschreiben.
    if (z.op == '×' && z.place >= '${z.a}'.length && z.carryIn > 0) {
      final rest = '${z.carryIn}';
      for (var i = 0; i < rest.length && z.place + i < z.stellen; i++) {
        z.result[z.place + i] = rest[rest.length - 1 - i];
      }
      speech.add('Die Merkzahl ${z.carryIn} schreiben wir ganz vorne hin.');
      z
        ..place = z.stellen
        ..carryIn = 0;
    }
    if (_spaltenFertig() || z.place >= z.stellen) {
      return _schriftlichFertig(speech);
    }
    z.result[z.place] = '?';
    speech.add(_spaltenFrage());
    final cue = speech.length - 1;
    return _turn(speech, [
      B.step(z.place + 1, z.stellen + 1, title: 'Jetzt die ${_stellenNamen[z.place]}'),
      B.write('col', _colContent(), slot: 'work', cue: 1),
      B.highlight('col', part: p, color: 'green', cue: 1),
      B.highlight('col', part: z.place, cue: cue),
      B.point('col', part: z.place, cue: cue),
      B.ask('q-col', _spaltenFrage(kurz: true), 'number', expected: _spaltenSoll(), cue: cue),
    ]);
  }

  LumoBoardTurn _schriftlichFertig(List<String> speech) {
    final erg = switch (z.op) { '+' => z.a + z.b, '−' => z.a - z.b, _ => z.a * z.b };
    // Führende Nullen (z. B. 702 − 698) werden nicht geschrieben.
    final s = '$erg';
    z.result = List.filled(z.stellen, '_');
    for (var i = 0; i < s.length; i++) {
      z.result[i] = s[s.length - 1 - i];
    }
    final name = switch (z.op) { '+' => 'plus', '−' => 'minus', _ => 'mal' };
    speech.add('Fertig! ${z.a} $name ${z.b} ist $erg.');
    final probe = switch (z.op) {
      '+' => 'Probe: $erg minus ${z.b} muss wieder ${z.a} ergeben.',
      '−' => 'Probe: $erg plus ${z.b} muss wieder ${z.a} ergeben.',
      _ => 'Überschlag: ${_runden(z.a)} mal ${z.b} ist ungefähr ${_runden(z.a) * z.b}.',
    };
    speech.add(probe);
    final cue = speech.length - 2;
    final eq = '${z.a} ${z.op} ${z.b} = $erg';
    return _turn(speech, [
      B.step(z.stellen + 1, z.stellen + 1, title: 'Geschafft'),
      B.write('col', _colContent(), slot: 'work'),
      for (var i = 0; i < z.stellen && i < 7; i++) B.highlight('col', part: i, color: 'green', cue: cue),
      B.write('eq', eq.length <= 32 ? B.math(eq) : B.text('Ergebnis: $erg'), slot: 'title', cue: cue),
      B.highlight('eq', color: 'green', cue: cue),
      B.write('probe', B.text(_kuerzen(probe.split(':').first)), slot: 'side', cue: cue + 1),
    ], finished: true);
  }

  static int _runden(int n) {
    if (n < 10) return n;
    final p = _pow10('$n'.length - 1);
    return ((n + p ~/ 2) ~/ p) * p;
  }

  static String _kuerzen(String s) => s.length <= 48 ? s : '${s.substring(0, 45)}…';

  // ------------------------------------------------------------ Division

  LumoBoardTurn _startDivision() {
    final a = '${z.a}';
    z
      ..divRest = 0
      ..divPos = 0
      ..quot = ''
      ..stellen = a.length;
    // Erste Teilzahl: so viele Ziffern, bis der Teiler hineinpasst.
    var teil = 0;
    while (z.divPos < a.length) {
      teil = teil * 10 + int.parse(a[z.divPos]);
      z.divPos++;
      if (teil >= z.b) break;
    }
    z.divRest = teil;
    return _turn([
      'Wir teilen ${z.a} durch ${z.b} schriftlich.',
      'Wir beginnen vorne bei der größten Stelle.',
      'Wie oft passt ${z.b} in $teil?'
    ], [
      B.step(1, a.length + 1, title: 'Schriftlich teilen', clear: true),
      B.write('eq', B.math('${z.a} : ${z.b} = ?'), slot: 'title'),
      B.write('col', B.column([a]), slot: 'work', cue: 1),
      for (var i = 0; i < z.divPos && i < 7; i++)
        B.highlight('col', part: a.length - 1 - i, cue: 1),
      B.ask('q-col', 'Wie oft passt ${z.b} in $teil?', 'number', expected: teil ~/ z.b, cue: 2),
    ]);
  }

  LumoBoardTurn _divisionAntwort(LumoBoardAnswer answer) {
    final n = lumoParseChildNumber(answer.value);
    if (n == null) {
      return _turn(['Ich habe keine Zahl verstanden. Sag sie mir noch einmal.'], [_reask()]);
    }
    final teil = z.divRest;
    final q = teil ~/ z.b;
    final speech = <String>[];
    if (n != q) {
      z.wrong++;
      if (n * z.b > teil) {
        speech.add('$n mal ${z.b} ist ${n * z.b} – das ist mehr als $teil. Es passt weniger oft.');
      } else if ((n + 1) * z.b <= teil) {
        speech.add('$n mal ${z.b} ist ${n * z.b}. Da passt noch einmal ${z.b} hinein.');
      } else {
        speech.add('Denk an die ${z.b}er-Reihe.');
      }
      if (z.wrong < 2) {
        return _turn(speech, [
          B.write('rest', B.text('Tipp: ${z.b}er-Reihe'), slot: 'side'),
          _reask(cue: 0),
        ]);
      }
      speech.add('Ich zeig es dir: ${z.b} passt $q-mal in $teil.');
    } else {
      speech.add('Richtig, $q-mal!');
    }
    z.wrong = 0;
    final rest = teil - q * z.b;
    z.quot += '$q';
    speech.add('$q mal ${z.b} ist ${q * z.b}. Von ${q * z.b} auf $teil fehlen $rest – das ist der Rest.');
    final a = '${z.a}';
    if (z.divPos >= a.length) {
      final erg = z.a ~/ z.b, r = z.a % z.b;
      speech.add(r == 0
          ? 'Fertig! ${z.a} durch ${z.b} ist $erg.'
          : 'Fertig! ${z.a} durch ${z.b} ist $erg, Rest $r.');
      speech.add('Probe: $erg mal ${z.b}${r > 0 ? ' plus $r' : ''} ergibt wieder ${z.a}.');
      final eq = r == 0 ? '${z.a} : ${z.b} = $erg' : '${z.a} : ${z.b} = $erg Rest $r';
      final cue = speech.length - 2;
      return _turn(speech, [
        B.step(a.length + 1, a.length + 1, title: 'Geschafft'),
        B.write('eq', r == 0 ? B.math(eq) : B.text(eq), slot: 'title', cue: cue),
        B.highlight('eq', color: 'green', cue: cue),
        B.write('rest', B.text('Probe: $erg · ${z.b}${r > 0 ? ' + $r' : ''} = ${z.a}'), slot: 'side', cue: cue + 1),
      ], finished: true);
    }
    // Nächste Ziffer herunterholen.
    final next = int.parse(a[z.divPos]);
    final neu = rest * 10 + next;
    final stelle = _stellenNamen[a.length - 1 - z.divPos];
    z
      ..divPos = z.divPos + 1
      ..divRest = neu;
    speech.add('Jetzt holen wir die $next von den $stelle herunter: Das sind $neu.');
    speech.add('Wie oft passt ${z.b} in $neu?');
    final cue = speech.length - 2;
    return _turn(speech, [
      B.step(z.divPos, a.length + 1, title: 'Nächste Stelle: $stelle'),
      B.write('eq', B.math('${z.a} : ${z.b} = ${z.quot}?'), slot: 'title', cue: 0),
      B.write('rest', B.text('Rest $rest, dazu die $next → $neu'), slot: 'side', cue: cue),
      B.highlight('col', part: a.length - z.divPos, cue: cue),
      B.point('col', part: a.length - z.divPos, cue: cue),
      B.ask('q-col', 'Wie oft passt ${z.b} in $neu?', 'number', expected: neu ~/ z.b, cue: cue + 1),
    ]);
  }

  // ------------------------------------------------------------ Einmaleins

  LumoBoardTurn _startEinmaleins(int a, int b) {
    _topic = LumoBoardTopic.timesTrick;
    final w = lumoEinmaleinsWeg(a, b);
    z
      ..weg = w
      ..origA = a
      ..origB = b
      ..wrong = 0;
    final speech = <String>[
      '$a mal $b – dafür gibt es einen Trick.',
      w.reihenTipp,
    ];
    if (w.rest == 0) {
      final frage = switch (w.anker) {
        1 => 'Was ist 1 · ${w.b}?',
        2 => 'Was ist ${w.b} + ${w.b}?',
        5 => 'Was ist 10 · ${w.b}? Davon nehmen wir dann die Hälfte.',
        _ => 'Was ist 10 · ${w.b}?',
      };
      final soll = switch (w.anker) { 5 => 10 * w.b, 2 => 2 * w.b, _ => w.ergebnis };
      speech.add(frage);
      return _turn(speech, [
        B.step(1, 2, title: 'Einmaleins mit Trick', clear: true),
        B.write('eq', B.math('$a × $b = ?'), slot: 'title'),
        B.write('reihe', B.timesRow(w.b, mark: w.a, hide: true), slot: 'work', cue: 1),
        B.point('reihe', part: w.a - 1, cue: 1),
        B.ask('q-anker', '${frage.split('?').first}?', 'number', expected: soll, cue: 2),
      ]);
    }
    speech
      ..add('Die Anker 1-mal, 2-mal, 5-mal und 10-mal kennst du sicher. Von dort aus rechnen wir weiter.')
      ..add('Was ist ${w.anker} · ${w.b}?');
    return _turn(speech, [
      B.step(1, 3, title: 'Vom Anker aus: ${w.zerlegung}', clear: true),
      B.write('eq', B.math('$a × $b = ?'), slot: 'title'),
      B.write('reihe', B.timesRow(w.b, mark: w.a, hide: true), slot: 'work', cue: 1),
      B.highlight('reihe', part: w.anker - 1, color: 'green', cue: 2),
      B.point('reihe', part: w.anker - 1, cue: 3),
      B.ask('q-anker', 'Was ist ${w.anker} · ${w.b}?', 'number', expected: w.ankerWert, cue: 3),
    ]);
  }

  LumoBoardTurn _einmaleinsAntwort(LumoBoardAnswer answer) {
    final w = z.weg!;
    final n = lumoParseChildNumber(answer.value);
    if (n == null) {
      return _turn(['Ich habe keine Zahl verstanden. Sag sie mir noch einmal.'], [_reask()]);
    }
    switch (answer.questionId) {
      case 'q-anker':
        if (w.rest == 0) {
          final soll = switch (w.anker) { 5 => 10 * w.b, 2 => 2 * w.b, _ => w.ergebnis };
          if (n == soll || n == w.ergebnis) {
            if (w.anker == 5 && n == soll) {
              return _turn([
                'Genau, 10 mal ${w.b} ist $soll.',
                '5-mal ist die Hälfte davon. Was ist die Hälfte von $soll?'
              ], [
                B.step(2, 2, title: 'Die Hälfte von $soll'),
                B.write('feld', B.array(10, w.b, split: 5), slot: 'side', cue: 1),
                B.ask('q-ganz', 'Die Hälfte von $soll?', 'number', expected: w.ergebnis, cue: 1),
              ]);
            }
            return _einmaleinsFertig();
          }
          return _einmaleinsFehler(soll, 'q-anker');
        }
        if (n != w.ankerWert) return _einmaleinsFehler(w.ankerWert, 'q-anker');
        z.wrong = 0;
        final wort = w.minus ? 'weg' : 'dazu';
        return _turn([
          'Genau, ${w.anker} mal ${w.b} ist ${w.ankerWert}.',
          'Im Punktefeld siehst du: ${w.a} Reihen sind ${w.anker} Reihen ${w.minus ? 'weniger' : 'und'} ${w.rest} ${w.rest == 1 ? 'Reihe' : 'Reihen'}.',
          'Jetzt noch ${w.rest} · ${w.b} $wort. Was ist ${w.rest} · ${w.b}?'
        ], [
          B.step(2, 3, title: '${w.rest} · ${w.b} $wort'),
          B.write('feld',
              w.minus ? B.array(w.anker, w.b, split: w.a) : B.array(w.a, w.b, split: w.anker),
              slot: 'side', cue: 1),
          B.write('teil', B.math('${w.anker} · ${w.b} = ${w.ankerWert}'), slot: 'work', cue: 0),
          B.highlight('teil', color: 'green'),
          B.ask('q-rest', 'Was ist ${w.rest} · ${w.b}?', 'number', expected: w.restWert, cue: 2),
        ]);
      case 'q-rest':
        if (n != w.restWert) return _einmaleinsFehler(w.restWert, 'q-rest');
        z.wrong = 0;
        final zeichen = w.minus ? '−' : '+';
        return _turn([
          'Super, ${w.rest} mal ${w.b} ist ${w.restWert}.',
          'Jetzt ${w.ankerWert} $zeichen ${w.restWert}. Wie viel ist das?'
        ], [
          B.step(3, 3, title: 'Zusammenrechnen'),
          B.write('teil', B.math('${w.ankerWert} $zeichen ${w.restWert} = ?'), slot: 'work', cue: 1),
          B.ask('q-ganz', 'Was ist ${w.ankerWert} $zeichen ${w.restWert}?', 'number',
              expected: w.ergebnis, cue: 1),
        ]);
      default: // q-ganz
        if (n != w.ergebnis) return _einmaleinsFehler(w.ergebnis, 'q-ganz');
        return _einmaleinsFertig();
    }
  }

  LumoBoardTurn _einmaleinsFehler(int soll, String frage) {
    final w = z.weg!;
    z.wrong++;
    final tipp = switch (frage) {
      'q-anker' => switch (w.anker) {
          10 => 'Bei mal 10 bekommt die Zahl eine Null hinten dran.',
          5 => 'Mal 5 ist die Hälfte von mal 10.',
          2 => 'Mal 2 heißt verdoppeln: ${w.b} und noch einmal ${w.b}.',
          _ => 'Mal 1 bleibt die Zahl gleich.',
        },
      'q-rest' => w.rest == 1
          ? 'Einmal ${w.b} ist einfach ${w.b}.'
          : 'Zweimal ${w.b} heißt verdoppeln: ${w.b} + ${w.b}.',
      _ => 'Rechne in zwei Schritten: erst bis zum Zehner, dann weiter.',
    };
    if (z.wrong >= 2) {
      z.wrong = 0;
      final speech = ['Das ist schwer, ich helfe dir: Es sind $soll.'];
      if (frage == 'q-ganz' || (frage == 'q-anker' && w.rest == 0 && w.anker != 5)) {
        return _einmaleinsFertig(intro: speech.first);
      }
      return _einmaleinsAntwort(LumoBoardAnswer(
          questionId: frage, kind: LumoBoardAnswerKind.number, value: soll))
          ._mitIntro(speech.first);
    }
    return _turn([tipp], [
      B.point('reihe', part: frage == 'q-anker' ? w.anker - 1 : w.a - 1),
      _reask(),
    ]);
  }

  LumoBoardTurn _einmaleinsFertig({String? intro}) {
    final w = z.weg!;
    final a = z.origA, b = z.origB;
    final speech = <String>[
      if (intro != null) intro,
      'Richtig: $a mal $b ist ${w.ergebnis}!',
      if (w.spruch != null) 'Merkspruch: ${w.spruch}',
      if (a != b) 'Und die Tauschaufgabe $b mal $a ist genauso viel.',
    ];
    return _turn(speech, [
      B.write('eq', B.math('$a × $b = ${w.ergebnis}'), slot: 'title'),
      B.highlight('eq', color: 'green'),
      B.write('reihe', B.timesRow(w.b, mark: w.a), slot: 'work'),
      B.highlight('reihe', part: w.a - 1, color: 'green'),
      if (w.spruch != null)
        B.write('merk', B.text(_kuerzen(w.spruch!)), slot: 'side', cue: speech.length - (a != b ? 2 : 1)),
    ], finished: true);
  }

  LumoBoardTurn _startReihe(int n) {
    _topic = LumoBoardTopic.timesRow;
    final frage = switch (n) { 1 || 2 || 10 => 7, 5 => 6, _ => 6 };
    z
      ..reihe = n
      ..reiheFrage = frage
      ..wrong = 0;
    final w = lumoEinmaleinsWeg(frage, n);
    return _turn([
      'Die ${n}er-Reihe! ${lumoEinmaleinsWeg(1, n).reihenTipp}',
      'Zuerst merkst du dir die Anker: 1-mal, 2-mal, 5-mal und 10-mal $n.',
      'Von einem Anker gehst du einen Schritt weiter. Zum Beispiel ${w.zerlegung}.',
      'Was ist $frage · $n?'
    ], [
      B.step(1, 2, title: 'Die ${n}er-Reihe', clear: true),
      B.write('reihe', B.timesRow(n), slot: 'work'),
      for (final k in const [1, 2, 5, 10]) B.highlight('reihe', part: k - 1, color: 'green', cue: 1),
      B.write('teil', B.math(w.zerlegung.replaceAll('·', '×')), slot: 'side', cue: 2),
      B.write('reihe', B.timesRow(n, mark: frage, hide: true), slot: 'work', cue: 3),
      B.ask('q-reihe', 'Was ist $frage · $n?', 'number', expected: frage * n, cue: 3),
    ]);
  }

  LumoBoardTurn _reiheAntwort(LumoBoardAnswer answer) {
    final n = lumoParseChildNumber(answer.value);
    final soll = z.reihe * z.reiheFrage;
    if (n == soll) {
      return _turn([
        'Passt genau, ${z.reiheFrage} mal ${z.reihe} ist $soll!',
        'So findest du jede Aufgabe der Reihe: vom nächsten Anker aus.'
      ], [
        B.write('reihe', B.timesRow(z.reihe, mark: z.reiheFrage), slot: 'work'),
        B.highlight('reihe', part: z.reiheFrage - 1, color: 'green'),
        B.step(2, 2, title: 'Geschafft'),
      ], finished: true);
    }
    // Schwer: gemeinsam mit Anker und Punktefeld.
    return _startEinmaleins(z.reiheFrage, z.reihe);
  }

  // ------------------------------------------------------------ Silben

  /// Silben für Wörter ohne geprüfte Liste: kuratierte Ausnahmen bzw. die
  /// Schulregel – nur wenn sicher, sonst `null`.
  List<String>? _silbenRegel(String word) {
    final s = lumoSilbentrennung(word);
    if (s == null || !s.sicher) return null;
    if (s.teile.length > LumoBoardLimits.maxSyllables ||
        s.teile.any((t) => t.length > LumoBoardLimits.maxSyllableLength)) {
      return null;
    }
    return s.teile;
  }

  // ------------------------------------------------------------ Wortarten

  List<String> _plainTags(int n) => List.filled(n, 'none');

  LumoBoardTurn? _satzZuLang(LumoSatzAnalyse a) {
    if (a.woerter.length <= LumoBoardLimits.maxWords &&
        a.woerter.every((w) => w.length <= LumoBoardLimits.maxWordLength &&
            RegExp(r"^[A-Za-zÄÖÜäöüß0-9][A-Za-zÄÖÜäöüß0-9'-]{0,15}$").hasMatch(w))) {
      return null;
    }
    return _turn([
      'Der Satz ist mir zu lang für die Tafel.',
      'Sag mir einen kürzeren Satz mit höchstens zehn Wörtern.'
    ], [
      B.write('note', B.text('Bitte einen kürzeren Satz'), slot: 'title'),
      B.ask('q-satz', 'Wie heißt der kürzere Satz?', 'free', cue: 1),
    ]);
  }

  LumoBoardTurn _startWortart(LumoWortart ziel, String? satz) {
    _topic = LumoBoardTopic.wordClass;
    z
      ..wortart = ziel
      ..glied = null
      ..wrong = 0
      ..gefunden = {};
    final m = lumoWortartMerkhilfen[ziel] ?? lumoWortartMerkhilfen[LumoWortart.nomen]!;
    if (satz == null) return _erklaeren(_kurz(ziel), _deutschName(ziel), m, _tag(ziel));
    final a = lumoAnalysiereSatz(satz);
    z.satz = a;
    final lang = _satzZuLang(a);
    if (lang != null) return lang;
    z.gesucht = a.indizesVon(ziel).toSet();
    final unsicher = [for (final w in a.arten) if (!w.sicher) w.wort];
    if (z.gesucht.isEmpty) {
      return _turn([
        unsicher.isEmpty
            ? 'In diesem Satz finde ich kein ${_kurz(ziel)}.'
            : 'In diesem Satz finde ich kein ${_kurz(ziel)}, aber „${unsicher.first}“ kenne ich nicht sicher.',
        'Hier ist ein Beispiel: ${m.beispiele.first.replaceAll('*', '')}',
      ], [
        B.step(1, 1, title: 'Kein ${_kurz(ziel)} gefunden', clear: true),
        B.write('satz', B.words(a.woerter, _plainTags(a.woerter.length)), slot: 'work'),
        ..._beispielAktionen(m, _tag(ziel), cue: 1),
      ], finished: true);
    }
    return _turn([
      'Wir suchen ${z.gesucht.length == 1 ? 'das' : 'die'} ${_kurz(ziel)} in diesem Satz.',
      'Frag dich: ${m.frage}',
      if (unsicher.isNotEmpty) 'Bei „${unsicher.first}“ bin ich mir selbst nicht ganz sicher.',
      'Welches Wort ist ein ${_kurz(ziel)}?'
    ], [
      B.step(1, 3, title: 'Wo ist das ${_kurz(ziel)}?', clear: true),
      B.write('satz', B.words(a.woerter, _plainTags(a.woerter.length)), slot: 'work'),
      B.write('frage', B.card(m.frage, _deutschName(ziel)), slot: 'side', cue: 1),
      B.ask('q-wort', 'Welches Wort ist ein ${_kurz(ziel)}?', 'free',
          cue: unsicher.isEmpty ? 2 : 3),
    ]);
  }

  List<Map<String, Object?>> _beispielAktionen(LumoMerkhilfe m, String tag, {int cue = 0}) {
    final b = m.beispiele.first;
    final markiert = RegExp(r'\*([^*]+)\*').allMatches(b).map((x) => x[1]!).toList();
    final woerter = lumoSatzWoerter(b.replaceAll('*', ''));
    final tags = <String>[];
    var gruppe = markiert.expand(lumoSatzWoerter).toList();
    for (final w in woerter) {
      if (gruppe.isNotEmpty && gruppe.first == w) {
        tags.add(tag);
        gruppe = gruppe.sublist(1);
      } else {
        tags.add('none');
      }
    }
    return [B.write('bsp', B.words(woerter, tags), slot: 'side', cue: cue)];
  }

  LumoBoardTurn _erklaeren(String kurz, String deutsch, LumoMerkhilfe m, String tag) {
    return _turn([
      'Ein $kurz heißt auch $deutsch.',
      m.eselsbruecke,
      'Zum Beispiel: ${m.beispiele.first.replaceAll('*', '')}',
      m.probe,
      'Sag mir einen Satz, dann suchen wir das $kurz gemeinsam.'
    ], [
      B.step(1, 2, title: '$kurz – $deutsch', clear: true),
      B.write('frage', B.card(m.frage, deutsch), slot: 'title', cue: 1),
      ..._beispielAktionen(m, tag, cue: 2),
      B.write('probe', B.text(_kuerzen(m.probe)), slot: 'side', cue: 3),
      B.ask('q-satz', 'Sag mir einen Satz.', 'free', cue: 4),
    ]);
  }

  int? _wortIndex(String antwort, LumoSatzAnalyse a) {
    final w = lumoSatzWoerter(antwort).map((x) => x.toLowerCase()).toList();
    for (final cand in w.reversed) {
      for (var i = 0; i < a.woerter.length; i++) {
        if (a.woerter[i].toLowerCase() == cand) return i;
      }
    }
    return null;
  }

  LumoBoardTurn _wortartAntwort(LumoBoardAnswer answer) {
    final a = z.satz!;
    final ziel = z.wortart!;
    final m = lumoWortartMerkhilfen[ziel]!;
    final i = _wortIndex('${answer.value}', a);
    if (i == null) {
      return _turn([
        'Das Wort habe ich im Satz nicht gefunden.',
        'Sag mir ein Wort aus dem Satz an der Tafel.'
      ], [_reask(cue: 1)]);
    }
    if (z.gesucht.contains(i)) {
      z.gefunden.add(i);
      final offen = z.gesucht.difference(z.gefunden);
      final tags = [
        for (var k = 0; k < a.woerter.length; k++) z.gefunden.contains(k) ? _tag(ziel) : 'none'
      ];
      if (offen.isNotEmpty) {
        return _turn([
          'Super, „${a.woerter[i]}“ ist ein ${_kurz(ziel)}!',
          'Es gibt noch ${offen.length == 1 ? 'eines' : '${offen.length}'}. Welches?'
        ], [
          B.step(2, 3, title: 'Noch ${offen.length} finden'),
          B.write('satz', B.words(a.woerter, tags), slot: 'work'),
          B.highlight('satz', part: i, color: 'green'),
          B.ask('q-wort', 'Welches Wort ist noch ein ${_kurz(ziel)}?', 'free', cue: 1),
        ]);
      }
      return _turn([
        'Richtig, „${a.woerter[i]}“ ist ein ${_kurz(ziel)}!',
        m.probe,
      ], [
        B.step(3, 3, title: 'Geschafft'),
        B.write('satz', B.words(a.woerter, tags), slot: 'work'),
        for (final k in z.gefunden) B.highlight('satz', part: k, color: 'green'),
        B.write('probe', B.text(_kuerzen(m.probe)), slot: 'side', cue: 1),
      ], finished: true);
    }
    z.wrong++;
    final ist = a.arten[i];
    final warum = ist.sicher && ist.art != LumoWortart.andere
        ? '„${a.woerter[i]}“ ist ein ${_kurz(ist.art)} – ${_warum(ist.art)}'
        : '„${a.woerter[i]}“ ist hier kein ${_kurz(ziel)}.';
    if (z.wrong >= 2) {
      final tags = [
        for (var k = 0; k < a.woerter.length; k++) z.gesucht.contains(k) ? _tag(ziel) : 'none'
      ];
      final first = z.gesucht.first;
      return _turn([
        warum,
        'Ich zeig es dir: ${z.gesucht.map((k) => '„${a.woerter[k]}“').join(' und ')}.',
        m.eselsbruecke,
      ], [
        B.step(3, 3, title: 'Gemeinsam gefunden'),
        B.write('satz', B.words(a.woerter, tags), slot: 'work', cue: 1),
        B.point('satz', part: first, cue: 1),
        B.write('probe', B.text(_kuerzen(m.probe)), slot: 'side', cue: 2),
      ], finished: true);
    }
    return _turn([
      warum,
      'Frag noch einmal: ${m.frage}'
    ], [
      B.highlight('satz', part: i, color: 'red'),
      _reask(cue: 1),
    ]);
  }

  static String _warum(LumoWortart a) => switch (a) {
        LumoWortart.nomen => 'man kann der, die oder das davor sagen.',
        LumoWortart.verb => 'es sagt, was jemand tut.',
        LumoWortart.adjektiv => 'es sagt, wie etwas ist.',
        LumoWortart.artikel => 'es begleitet das Namenwort.',
        LumoWortart.pronomen => 'es steht für einen Namen.',
        _ => 'es gehört zu einer anderen Wortart.',
      };

  // ------------------------------------------------------------ Satzglieder

  LumoBoardTurn _vergleicheGrammatik(String? vorgeschlagen) {
    _topic = LumoBoardTopic.sentencePart;
    const beispiel = 'Der kleine Hund bellt.';
    var satz = vorgeschlagen ?? beispiel;
    var analyse = lumoAnalysiereSatz(satz);

    bool verwendbar(LumoSatzAnalyse a) =>
        a.satzgliederSicher &&
        a.woerter.length <= LumoBoardLimits.maxWords &&
        a.woerter.every((w) => w.length <= LumoBoardLimits.maxWordLength) &&
        a.arten.any((w) => w.sicher && w.art == LumoWortart.adjektiv);
    if (!verwendbar(analyse)) {
      satz = beispiel;
      analyse = lumoAnalysiereSatz(satz);
    }

    final praedikat = analyse.indizesVonGlied(LumoSatzglied.praedikat).toSet();
    final tags = [
      for (var i = 0; i < analyse.woerter.length; i++)
        if (praedikat.contains(i))
          'praedikat'
        else if (analyse.arten[i].sicher &&
            analyse.arten[i].art == LumoWortart.adjektiv)
          'adjektiv'
        else
          'none',
    ];
    return _turn([
      'Das Prädikat ist ein Satzglied. Es enthält das Verb und sagt, was im Satz passiert.',
      'Das Adjektiv ist eine Wortart. Es beschreibt, wie jemand oder etwas ist.',
      if (vorgeschlagen != null && vorgeschlagen != satz)
        'Bei deinem Satz bin ich mir nicht sicher. Schauen wir ein einfaches Beispiel an.',
      'Auf der Tafel siehst du: $satz',
      if (satz == beispiel)
        '„Bellt“ ist das Prädikat. „Kleine“ ist das Adjektiv und beschreibt den Hund.',
      'Sag mir einen Satz, dann können wir die Wörter darin suchen.',
    ], [
      B.step(1, 1, title: 'Prädikat und Adjektiv', clear: true),
      B.write('satz', B.words(analyse.woerter, tags), slot: 'work'),
      B.write('frage', B.text('Prädikat: Was passiert?'), slot: 'side'),
      B.write('merk', B.text('Adjektiv: Wie ist etwas?'), slot: 'side'),
    ], finished: true);
  }

  LumoBoardTurn _startSatzglied(LumoSatzglied ziel, String? satz) {
    _topic = LumoBoardTopic.sentencePart;
    z
      ..glied = ziel
      ..wortart = null
      ..wrong = 0;
    final m = lumoSatzgliedMerkhilfen[ziel]!;
    final kurz = ziel == LumoSatzglied.subjekt ? 'Subjekt' : 'Prädikat';
    final deutsch = ziel == LumoSatzglied.subjekt ? 'Satzgegenstand' : 'Satzaussage';
    final tag = ziel == LumoSatzglied.subjekt ? 'subjekt' : 'praedikat';
    if (satz == null) return _erklaeren(kurz, deutsch, m, tag);
    final a = lumoAnalysiereSatz(satz);
    z.satz = a;
    final lang = _satzZuLang(a);
    if (lang != null) return lang;
    if (!a.satzgliederSicher) {
      return _turn([
        a.unsicherGrund ?? 'Bei diesem Satz bin ich mir nicht sicher.',
        'Sag mir einen einfachen Satz, zum Beispiel: Der Hund bellt.'
      ], [
        B.step(1, 1, title: 'Lieber nachfragen', clear: true),
        B.write('satz', B.words(a.woerter, _plainTags(a.woerter.length)), slot: 'work'),
        B.ask('q-satz', 'Wie heißt ein einfacher Satz?', 'free', cue: 1),
      ]);
    }
    z.gesucht = a.indizesVonGlied(ziel).toSet();
    final verb = a.indizesVonGlied(LumoSatzglied.praedikat).map((i) => a.woerter[i]).join(' … ');
    return _turn([
      'Wir suchen das $kurz, den $deutsch.',
      ziel == LumoSatzglied.subjekt
          ? 'Frag mit dem Tunwort: Wer oder was $verb?'
          : 'Frag dich: Was tut jemand in diesem Satz?',
      'Welche Wörter sind das $kurz?'
    ], [
      B.step(1, 3, title: 'Wo ist das $kurz?', clear: true),
      B.write('satz', B.words(a.woerter, _plainTags(a.woerter.length)), slot: 'work'),
      B.write('frage', B.card(m.frage, deutsch), slot: 'side', cue: 1),
      B.ask('q-glied', 'Was ist das $kurz?', 'free', cue: 2),
    ]);
  }

  LumoBoardTurn _satzgliedAntwort(LumoBoardAnswer answer) {
    final a = z.satz!;
    final ziel = z.glied!;
    final m = lumoSatzgliedMerkhilfen[ziel]!;
    final kurz = ziel == LumoSatzglied.subjekt ? 'Subjekt' : 'Prädikat';
    final tag = ziel == LumoSatzglied.subjekt ? 'subjekt' : 'praedikat';
    final antwort = lumoSatzWoerter('${answer.value}').map((w) => w.toLowerCase()).toSet();
    final kern = z.gesucht.where((i) => a.arten[i].art != LumoWortart.artikel &&
        a.arten[i].art != LumoWortart.adjektiv).map((i) => a.woerter[i].toLowerCase());
    final getroffen = kern.isNotEmpty && kern.every(antwort.contains) ||
        kern.isEmpty && z.gesucht.map((i) => a.woerter[i].toLowerCase()).any(antwort.contains);
    final fremd = antwort.where((w) => a.woerter.map((x) => x.toLowerCase()).contains(w) &&
        !z.gesucht.map((i) => a.woerter[i].toLowerCase()).contains(w));
    final tags = [
      for (var k = 0; k < a.woerter.length; k++) z.gesucht.contains(k) ? tag : 'none'
    ];
    final glied = z.gesucht.toList()..sort();
    final gliedText = glied.map((i) => a.woerter[i]).join(' ');
    if (getroffen && fremd.isEmpty) {
      return _turn([
        'Richtig! „$gliedText“ ist das $kurz.',
        m.probe,
      ], [
        B.step(3, 3, title: 'Geschafft'),
        B.write('satz', B.words(a.woerter, tags), slot: 'work'),
        for (final k in glied.take(6)) B.highlight('satz', part: k, color: 'green'),
        B.write('probe', B.text(_kuerzen(m.probe)), slot: 'side', cue: 1),
      ], finished: true);
    }
    z.wrong++;
    final praed = a.indizesVonGlied(LumoSatzglied.praedikat);
    final verb = praed.map((i) => a.woerter[i]).join(' … ');
    if (z.wrong >= 2) {
      return _turn([
        'Ich zeig es dir: „$gliedText“ ist das $kurz.',
        m.eselsbruecke,
      ], [
        B.step(3, 3, title: 'Gemeinsam gefunden'),
        B.write('satz', B.words(a.woerter, tags), slot: 'work'),
        B.point('satz', part: glied.first),
        B.write('probe', B.text(_kuerzen(m.probe)), slot: 'side', cue: 1),
      ], finished: true);
    }
    final hilfeTags = [
      for (var k = 0; k < a.woerter.length; k++)
        ziel == LumoSatzglied.subjekt && praed.contains(k) ? 'praedikat' : 'none'
    ];
    return _turn([
      getroffen ? 'Fast! Da ist ein Wort zu viel dabei.' : 'Das ist nicht ganz das $kurz.',
      ziel == LumoSatzglied.subjekt
          ? 'Das Tunwort ist schon rot markiert. Frag: Wer oder was $verb?'
          : 'Das Prädikat ist das Tunwort. Was tut jemand im Satz?',
    ], [
      B.step(2, 3, title: 'Mit der Frage suchen'),
      B.write('satz', B.words(a.woerter, hilfeTags), slot: 'work', cue: 1),
      _reask(cue: 1),
    ]);
  }

  // ------------------------------------------------------------ Klären

  LumoBoardTurn _klaeren(LumoUnsicher u) {
    if (u.grund == LumoUnsicherGrund.nochNichtMoeglich) {
      _topic = LumoBoardTopic.outOfRange;
      return _turn([u.rueckfrage], [
        B.step(1, 1, title: 'Dafür habe ich noch keine Tafel', clear: true),
        B.write('note', B.text('Noch nicht an der Tafel'), slot: 'title'),
        B.ask('q-neu', 'Welche andere Aufgabe rechnen wir?', 'free'),
      ]);
    }
    _topic = LumoBoardTopic.clarify;
    z.zahlen = u.zahlen;
    if (u.grund == LumoUnsicherGrund.rechenartFehlt) {
      final (x, y) = (u.zahlen[0], u.zahlen[1]);
      return _turn([
        u.rueckfrage,
        'Kommt etwas dazu, geht etwas weg, sind es gleiche Gruppen oder wird verteilt?'
      ], [
        B.step(1, 1, title: 'Was passiert?', clear: true),
        B.write('zahlen', B.math('$x _ $y'), slot: 'title'),
        B.ask('q-art', 'Was passiert in der Geschichte?', 'choice', choices: u.auswahl, cue: 1),
      ]);
    }
    return _turn([u.rueckfrage], [
      B.step(1, 1, title: 'Nachgefragt', clear: true),
      B.write('note', B.text('Ich frage lieber nach'), slot: 'title'),
      B.ask('q-neu', u.rueckfrage.length <= 120 ? u.rueckfrage : 'Wie heißt die Aufgabe?',
          'free'),
    ]);
  }

  LumoBoardTurn _klaerAntwort(LumoBoardAnswer answer) {
    final v = '${answer.value}'.toLowerCase();
    final x = z.zahlen[0], y = z.zahlen[1];
    final gross = x >= y ? x : y, klein = x >= y ? y : x;
    final (art, a, b, satz) = v.contains('dazu')
        ? (LumoRechenart.plus, x, y, 'Es kommt etwas dazu – also rechnen wir plus.')
        : v.contains('weg')
            ? (LumoRechenart.minus, gross, klein, 'Es geht etwas weg – also rechnen wir minus.')
            : v.contains('gruppe')
                ? (LumoRechenart.mal, x, y, 'Gleiche Gruppen – also rechnen wir mal.')
                : (LumoRechenart.geteilt, gross, klein, 'Es wird verteilt – also rechnen wir geteilt.');
    final next = _tafelRechnen(LumoRechenAufgabe(a, art, b));
    return next._mitIntro(satz);
  }

  // ------------------------------------------------------------ Dispatcher

  /// Antworten für die neuen Themen; `null` = nicht zuständig.
  LumoBoardTurn? _tafelRespond(LumoBoardAnswer answer) {
    if (answer.questionId == 'q-neu') return start('${answer.value}');
    if (answer.questionId == 'q-satz') {
      final s = '${answer.value}';
      if (z.glied != null) return _startSatzglied(z.glied!, s);
      return _startWortart(z.wortart ?? LumoWortart.nomen, s);
    }
    return switch (_topic) {
      LumoBoardTopic.written => _schriftlichAntwort(answer),
      LumoBoardTopic.timesTrick => _einmaleinsAntwort(answer),
      LumoBoardTopic.timesRow => _reiheAntwort(answer),
      LumoBoardTopic.wordClass => _wortartAntwort(answer),
      LumoBoardTopic.sentencePart => _satzgliedAntwort(answer),
      LumoBoardTopic.clarify when answer.questionId == 'q-art' => _klaerAntwort(answer),
      _ => null,
    };
  }

  /// „Das ist zu schwer“, „Wie merk ich mir das?“ mitten in der Aufgabe.
  LumoBoardTurn? _tafelHilfe(String utterance) {
    final lower = utterance.toLowerCase();
    if (!RegExp(_helpPattern).hasMatch(lower)) return null;
    if (lumoParseChildNumber(utterance) != null) return null;
    switch (_topic) {
      case LumoBoardTopic.multiplication when _a >= 1 && _a <= 10 && _b >= 1 && _b <= 10:
        return _startEinmaleins(_a, _b)._mitIntro('Kein Problem, ich zeig dir einen Trick.');
      case LumoBoardTopic.written when z.op != ':':
        return _spalteSchreiben(supported: true, lob: 'Kein Problem, wir machen diese Stelle gemeinsam.');
      case LumoBoardTopic.timesTrick:
        z.wrong = 1;
        final q = _pendingAsk;
        final w = z.weg!;
        final soll = switch (q) {
          'q-rest' => w.restWert,
          'q-ganz' => w.ergebnis,
          _ => w.rest == 0 ? switch (w.anker) { 5 => 10 * w.b, 2 => 2 * w.b, _ => w.ergebnis } : w.ankerWert,
        };
        return _einmaleinsFehler(soll, q ?? 'q-anker');
      case LumoBoardTopic.wordClass:
      case LumoBoardTopic.sentencePart:
        if (z.satz == null || z.gesucht.isEmpty) return null;
        z.wrong = 1;
        final a = z.satz!;
        final falsch = [for (var i = 0; i < a.woerter.length; i++) if (!z.gesucht.contains(i)) i];
        if (falsch.isEmpty) return null;
        return respond(LumoBoardAnswer(
            questionId: _pendingAsk ?? 'q-wort',
            kind: LumoBoardAnswerKind.free,
            value: a.woerter[falsch.first]));
      default:
        return null;
    }
  }
}

extension _TafelAnders on LumoBoardTutor {
  /// „Anders erklären“ / „ich versteh es nicht“: ein einfacherer oder anderer
  /// Weg zur SELBEN Aufgabe, nie dieselbe Wiederholung.
  LumoBoardTurn? tafelAnders() {
    final h = _tafelHilfe('ich brauche hilfe');
    if (h != null) return h;
    if (_topic == LumoBoardTopic.bridgeTen && _a > 0) {
      return _bridgeSplit(supported: true)
          ._mitIntro('Kein Problem, ich zeig es dir in kleineren Schritten.');
    }
    final last = _last;
    if (last == null) return null;
    final actions = (last.board['actions'] as List).cast<Map<String, Object?>>();
    // Gleiche Tafel, aber langsamer und mit Einstiegssatz; Fragen bleiben offen.
    return _turn([
      'Ich erkläre es noch einmal ganz langsam.',
      ...last.speech,
    ], [
      for (final a in actions)
        {...a, 'cue': ((a['cue'] as int? ?? 0) + 1).clamp(0, LumoBoardLimits.maxCue)}
    ], finished: last.finished);
  }
}

extension on LumoBoardTurn {
  /// Stellt einen Satz voran (z. B. „Gut erkannt …“), ohne die Tafelaktionen
  /// zu verändern; Cues werden um eins verschoben.
  LumoBoardTurn _mitIntro(String intro) {
    final actions = [
      for (final a in (board['actions'] as List).cast<Map<String, Object?>>())
        {...a, 'cue': ((a['cue'] as int? ?? 0) + 1).clamp(0, LumoBoardLimits.maxCue)}
    ];
    return LumoBoardTurn([intro, ...speech],
        {...board, 'actions': actions}, topic, finished: finished);
  }
}
