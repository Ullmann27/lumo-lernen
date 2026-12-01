/// Einmaleins verstehen (1er- bis 10er-Reihe) als Daten im Schrittmodell.
///
/// Inhalte:
/// - Mal als wiederholtes Plus: Reihe für Reihe kommt b dazu
///   ([EinmaleinsVerstehen.wiederholtesPlus], [EinmaleinsReihe.aufbau]),
/// - Felder/Arrays: „a · b“ heißt a Reihen mit je b Punkten ([FeldZeigen]),
/// - Tauschaufgaben: das Feld drehen (gedrehtes [FeldZeigen] wie in der
///   Nachhilfe, Weg [NachhilfeWeg.tauschen]),
/// - Kernaufgaben ·1, ·2, ·5, ·10 und daraus abgeleitet die schweren
///   Aufgaben – mit genau den Rechenwegen der Lumo-Nachhilfe
///   ([NachhilfeWeg.kernaufgabe], [NachhilfeWeg.punktefeld],
///   [NachhilfeWeg.tauschen], [NachhilfeWeg.malVerdoppeln],
///   [NachhilfeWeg.malZehnerMinus]).
///
/// Die Wege und ihre Reihenfolge kommen aus [LumoNachhilfe.wegeFuer]; die
/// Zwischenrechnungen, Mitmach-Antworten und Punktefelder entsprechen Schritt
/// für Schritt den Nachhilfe-Plänen (Test: einmaleins_verstehen_test.dart).
/// Die Nachhilfe selbst wird nicht verändert. Noch nicht in der UI.
///
/// Alle Erklärungen haben Stufe [NachhilfeStufe.vorzeigen]: sie rechnen bis
/// zum Ergebnis vor. Als Hilfe zu einer offenen Aufgabe gehören sie – wie in
/// der Nachhilfe – an eine Zwillingsaufgabe.
library;

import 'erklaer_schritte.dart';
import 'lumo_nachhilfe.dart';

const _plus = ErklaerRechenart.plus;
const _minus = ErklaerRechenart.minus;
const _mal = ErklaerRechenart.mal;
const _geteilt = ErklaerRechenart.geteilt;

/// Kernaufgaben-Faktoren.
const Set<int> einmaleinsKernzahlen = {1, 2, 5, 10};

String _reihen(int n) => n == 1 ? '1 Reihe' : '$n Reihen';
String _punkte(int n) => n == 1 ? '1 Punkt' : '$n Punkten';

/// Ein Schritt im Entstehen (Reihenfolge wird beim Zusammenbauen vergeben).
class _S {
  const _S(this.id, this.bild, this.text,
      {this.rechnung, this.frage, this.fehlerHilfe});
  final String id;
  final ErklaerBild bild;
  final String text;
  final Zwischenrechnung? rechnung;
  final String? frage;
  final String? fehlerHilfe;
}

/// Erklärfolge einer Reihe (b-Reihe: 1 · b bis 10 · b).
class EinmaleinsReihe {
  const EinmaleinsReihe({
    required this.zahl,
    required this.aufbau,
    required this.kernaufgaben,
    required this.abgeleitet,
    required this.tauschaufgaben,
  });

  /// b der b-Reihe (1 … 10).
  final int zahl;

  /// Einstieg: die Reihe als wiederholtes Plus, 1 · b bis 10 · b.
  final Erklaerung aufbau;

  /// 1 · b, 2 · b, 5 · b, 10 · b.
  final List<Erklaerung> kernaufgaben;

  /// 3, 4, 6, 7, 8, 9 · b: je Faktor alle Wege in Nachhilfe-Reihenfolge
  /// (der bisherige Standard zuerst).
  final Map<int, List<Erklaerung>> abgeleitet;

  /// Tauschaufgaben der Reihe (k · b, bei denen die Nachhilfe das Drehen
  /// anbietet).
  final List<Erklaerung> tauschaufgaben;

  List<Erklaerung> get alle => [
        aufbau,
        ...kernaufgaben,
        for (final k in abgeleitet.keys.toList()..sort()) ...abgeleitet[k]!,
        ...tauschaufgaben,
      ];

  @override
  bool operator ==(Object other) =>
      other is EinmaleinsReihe &&
      other.zahl == zahl &&
      _gleich(other.alle, alle);

  @override
  int get hashCode => Object.hash(zahl, Object.hashAll(alle));
}

bool _gleich(List<Object?> x, List<Object?> y) {
  if (x.length != y.length) return false;
  for (var i = 0; i < x.length; i++) {
    if (x[i] != y[i]) return false;
  }
  return true;
}

/// Baut die Erklärungen (rein, deterministisch).
class EinmaleinsVerstehen {
  const EinmaleinsVerstehen({this.nachhilfe = const LumoNachhilfe()});

  final LumoNachhilfe nachhilfe;

  NachhilfeAufgabe _aufgabe(int a, int b) {
    final x = NachhilfeAufgabe.mal(a, b);
    if (x == null) throw ArgumentError('$a · $b liegt nicht im kleinen 1·1');
    return x;
  }

  /// Wege für a · b genau in der Reihenfolge der Nachhilfe.
  List<NachhilfeWeg> wegeFuer(int a, int b) =>
      nachhilfe.wegeFuer(_aufgabe(a, b));

  /// Eine Erklärung je Weg, in Nachhilfe-Reihenfolge.
  List<Erklaerung> erklaerungen(int a, int b) =>
      [for (final w in wegeFuer(a, b)) erklaerung(a, b, w)];

  /// Erklärung für a · b auf dem Weg [weg]. Wirft [ArgumentError], wenn der
  /// Weg für a · b nicht passt.
  Erklaerung erklaerung(int a, int b, NachhilfeWeg weg) {
    final x = _aufgabe(a, b);
    final e = a * b;
    final List<_S> s;
    switch (weg) {
      case NachhilfeWeg.kernaufgabe:
        s = _anker(a, b, _feld(a, b), mitStart: true);
      case NachhilfeWeg.punktefeld:
        s = _reihenWeise(a, b);
      case NachhilfeWeg.tauschen when a != b:
        final gedreht = _feld(a, b, gedreht: true);
        s = [
          _S('start', _feld(a, b)(a, 0, 0),
              '$a · $b heißt: ${_reihen(a)} mit je ${_punkte(b)}.'),
          // Drehschritt: dasselbe Bild wie in der Nachhilfe (gedreht(b, 0, 0)),
          // also b sichtbare Reihen mit je a Punkten.
          _S(
              'drehen',
              gedreht(b, 0, 0),
              'Ich drehe das Feld. Jetzt sind es ${_reihen(b)} mit je ${_punkte(a)}. '
                  'Es sind gleich viele Punkte: $a · $b ist dasselbe wie $b · $a.'),
          ..._anker(b, a, gedreht, mitStart: false),
        ];
      case NachhilfeWeg.malVerdoppeln when a == 4 || a == 8:
        s = _verdoppeln(a, b);
      case NachhilfeWeg.malZehnerMinus when b == 9 && a >= 2 && a <= 9:
        s = _zehnerMinus(a, b);
      default:
        throw ArgumentError('Weg ${weg.name} passt nicht zu $a · $b');
    }
    return _bauen(
      id: 'mal_${a}_${b}_${weg.name}',
      aufgabe: x,
      weg: weg,
      einleitung: 'Wir rechnen $a · $b ${_womit(weg)}.',
      schritte: [
        ...s,
        _S('ergebnis', Hervorheben(ziel: 'ergebnis', wert: e),
            'Also ist $a · $b = $e.',
            rechnung: Zwischenrechnung(a, _mal, b, e)),
      ],
    );
  }

  /// Mal als wiederholtes Plus: a Reihen mit je b, Reihe für Reihe.
  Erklaerung wiederholtesPlus(int a, int b) {
    final x = _aufgabe(a, b);
    return _bauen(
      id: 'mal_${a}_${b}_plus',
      aufgabe: x,
      weg: NachhilfeWeg.punktefeld,
      einleitung: '$a · $b heißt: $a-mal die $b. Wir legen Reihe für Reihe.',
      schritte: [
        _S(
            'reihe1',
            FeldZeigen(zeilen: a, spalten: b, sichtbar: 1, markiert: 1),
            'In der ersten Reihe liegen ${b == 1 ? '1 Punkt' : '$b Punkte'}.',
            rechnung: Zwischenrechnung(1, _mal, b, b),
            frage: 'Wie viele Punkte sind in einer Reihe?',
            fehlerHilfe: 'Zähl die Punkte der ersten Reihe.'),
        for (var i = 2; i <= a; i++)
          _S('reihe$i', ReiheHinzufuegen(zeilenVorher: i - 1, spalten: b),
              'Reihe $i kommt dazu, wieder $b.',
              rechnung: Zwischenrechnung((i - 1) * b, _plus, b, i * b),
              frage: 'Wie viel ist ${(i - 1) * b} + $b?',
              fehlerHilfe: 'Zähl von ${(i - 1) * b} aus $b weiter.'),
        _S('ergebnis', Hervorheben(ziel: 'ergebnis', wert: a * b),
            '${a == 1 ? 'Einmal' : '$a-mal'} die $b: $a · $b = ${a * b}.',
            rechnung: Zwischenrechnung(a, _mal, b, a * b)),
      ],
    );
  }

  /// Tauschaufgabe a · b = b · a, falls die Nachhilfe das Drehen anbietet.
  Erklaerung? tauschaufgabe(int a, int b) =>
      wegeFuer(a, b).contains(NachhilfeWeg.tauschen)
          ? erklaerung(a, b, NachhilfeWeg.tauschen)
          : null;

  /// Erklärfolge der b-Reihe.
  EinmaleinsReihe reihe(int b) {
    if (b < 1 || b > 10) throw ArgumentError('Reihe $b gibt es nicht');
    return EinmaleinsReihe(
      zahl: b,
      aufbau: wiederholtesPlus(10, b),
      kernaufgaben: [
        for (final k in const [1, 2, 5, 10])
          erklaerung(k, b, NachhilfeWeg.kernaufgabe),
      ],
      abgeleitet: {
        for (final k in const [3, 4, 6, 7, 8, 9])
          k: [
            for (final w in wegeFuer(k, b))
              if (w != NachhilfeWeg.tauschen) erklaerung(k, b, w),
          ],
      },
      tauschaufgaben: [
        for (var k = 1; k <= 10; k++)
          if (tauschaufgabe(k, b) case final t?) t,
      ],
    );
  }

  /// Alle zehn Reihen.
  List<EinmaleinsReihe> get alleReihen =>
      [for (var b = 1; b <= 10; b++) reihe(b)];

  // -------------------------------------------------------------------

  String _womit(NachhilfeWeg w) => switch (w) {
        NachhilfeWeg.kernaufgabe => 'mit einer Kernaufgabe',
        NachhilfeWeg.punktefeld => 'Reihe für Reihe',
        NachhilfeWeg.tauschen => 'mit der Tauschaufgabe',
        NachhilfeWeg.malVerdoppeln => 'mit Verdoppeln',
        NachhilfeWeg.malZehnerMinus => 'mit der Zehnerreihe',
        _ => 'mit ${w.titel}',
      };

  /// Punktefeld der Aufgabe a · b (a Reihen zu je b) wie in der Nachhilfe:
  /// [s] sichtbare, [m] markierte, [g] gedachte Reihen.
  ErklaerBild Function(int s, int m, int g) _feld(int a, int b,
          {bool gedreht = false}) =>
      (s, m, g) => FeldZeigen(
          zeilen: a,
          spalten: b,
          sichtbar: s,
          markiert: m,
          geister: g,
          gedreht: gedreht);

  Erklaerung _bauen({
    required String id,
    required NachhilfeAufgabe aufgabe,
    required NachhilfeWeg weg,
    required String einleitung,
    required List<_S> schritte,
  }) =>
      Erklaerung(
        id: id,
        aufgabe: aufgabe,
        weg: weg,
        stufe: NachhilfeStufe.vorzeigen,
        einleitung: einleitung,
        schritte: List.unmodifiable([
          for (var i = 0; i < schritte.length; i++)
            ErklaerSchritt(
              id: schritte[i].id,
              reihenfolge: i + 1,
              bild: schritte[i].bild,
              sprechtext: schritte[i].text,
              akteur: schritte[i].frage == null
                  ? NachhilfeAkteur.lumo
                  : NachhilfeAkteur.kind,
              rechnung: schritte[i].rechnung,
              mitmachFrage: schritte[i].frage == null
                  ? null
                  : MitmachFrage(
                      frage: schritte[i].frage!,
                      erwartet: schritte[i].rechnung!.ergebnis,
                      rechnung: schritte[i].rechnung,
                      fehlerHilfe: schritte[i].fehlerHilfe,
                    ),
            ),
        ]),
      );

  /// Kernaufgaben-Weg für r Reihen zu je c – dieselben Schritte wie
  /// `_kernAnker` der Nachhilfe.
  List<_S> _anker(int r, int c, ErklaerBild Function(int, int, int) feld,
      {required bool mitStart}) {
    final fuenf = 5 * c, zehn = 10 * c, zwei = 2 * c;
    final k = <_S>[
      if (mitStart)
        _S('start', feld(r == 2 ? 1 : r, 0, 0),
            '$r · $c heißt: ${_reihen(r)} mit je ${_punkte(c)}.'),
    ];
    _S kern5(String id) =>
        _S(id, feld(r, 5, 0), 'Die ersten 5 Reihen kennst du: 5 · $c.',
            rechnung: Zwischenrechnung(5, _mal, c, fuenf),
            frage: 'Wie viel ist 5 · $c?',
            fehlerHilfe: '5 · $c ist die Hälfte von 10 · $c = $zehn.');
    _S kern10(int geister) => _S(
        'zehn',
        feld(r, 0, geister),
        geister == 1
            ? 'Stell dir eine Reihe mehr vor: 10 Reihen.'
            : 'Stell dir $geister Reihen mehr vor: 10 Reihen.',
        rechnung: Zwischenrechnung(10, _mal, c, zehn),
        frage: 'Wie viel ist 10 · $c?',
        fehlerHilfe: '10 · $c sind $c Zehner. Hänge an die $c eine 0 an.');
    switch (r) {
      case 1:
        k.add(_S('zaehlen', feld(1, 1, 0), 'Es gibt nur eine Reihe.',
            rechnung: Zwischenrechnung(1, _mal, c, c),
            frage: 'Wie viele Punkte sind in der einen Reihe?',
            fehlerHilfe: 'Tipp jeden Punkt mit dem Finger an und zähl mit.'));
      case 2:
        k.add(_S('doppel', feld(2, 2, 0),
            'Die zweite Reihe ist genauso lang: Das ist das Doppelte.',
            rechnung: Zwischenrechnung(c, _plus, c, zwei),
            frage: 'Wie viel ist $c + $c?',
            fehlerHilfe: c >= 6
                ? 'Mach zuerst die 10 voll: $c + ${10 - c} = 10. Dann kommen noch ${zwei - 10} dazu.'
                : 'Zähl von $c aus noch $c weiter.'));
      case 3:
        k.add(_S(
            'kern', feld(3, 2, 0), 'Die ersten 2 Reihen kennst du: 2 · $c.',
            rechnung: Zwischenrechnung(2, _mal, c, zwei),
            frage: 'Wie viel ist 2 · $c?',
            fehlerHilfe: '2 · $c ist das Doppelte: $c + $c.'));
        k.add(_S('dazu', feld(3, 3, 0), 'Eine Reihe mit $c Punkten kommt dazu.',
            rechnung: Zwischenrechnung(zwei, _plus, c, 3 * c),
            frage: 'Wie viel ist $zwei + $c?',
            fehlerHilfe: 'Zähl von $zwei aus $c weiter.'));
      case 4:
        k.add(_S('kern', feld(4, 0, 1),
            'Stell dir eine Reihe mehr vor: 5 Reihen sind 5 · $c.',
            rechnung: Zwischenrechnung(5, _mal, c, fuenf),
            frage: 'Wie viel ist 5 · $c?',
            fehlerHilfe: '5 · $c ist die Hälfte von 10 · $c = $zehn.'));
        k.add(_S(
            'weg', feld(4, 4, 0), 'Eine Reihe ist zu viel. Wir nehmen sie weg.',
            rechnung: Zwischenrechnung(fuenf, _minus, c, 4 * c),
            frage: 'Wie viel ist $fuenf − $c?',
            fehlerHilfe: 'Geh von $fuenf aus $c zurück.'));
      case 5:
        k.add(_S('zehn', feld(5, 0, 5),
            'Stell dir 10 Reihen vor. 10 · $c sind $c Zehner.',
            rechnung: Zwischenrechnung(10, _mal, c, zehn),
            frage: 'Wie viel ist 10 · $c?',
            fehlerHilfe: '$c Zehner: Hänge an die $c eine 0 an.'));
        k.add(_S(
            'haelfte', feld(5, 5, 0), '5 Reihen sind die Hälfte von 10 Reihen.',
            rechnung: Zwischenrechnung(zehn, _geteilt, 2, fuenf),
            frage: 'Was ist die Hälfte von $zehn?',
            fehlerHilfe: 'Teile $zehn in zwei gleich große Teile.'));
      case 6:
        k.add(kern5('kern'));
        k.add(_S('dazu', feld(6, 6, 0), 'Eine Reihe mit $c Punkten kommt dazu.',
            rechnung: Zwischenrechnung(fuenf, _plus, c, 6 * c),
            frage: 'Wie viel ist $fuenf + $c?',
            fehlerHilfe: 'Zähl von $fuenf aus $c weiter.'));
      case 7:
        k.add(kern5('kern'));
        k.add(_S('kern2', feld(7, 5, 0), 'Unten sind noch 2 Reihen: 2 · $c.',
            rechnung: Zwischenrechnung(2, _mal, c, zwei),
            frage: 'Wie viel ist 2 · $c?',
            fehlerHilfe: '2 · $c ist das Doppelte: $c + $c.'));
        k.add(_S(
            'zusammen', feld(7, 7, 0), 'Jetzt zählen wir beide Teile zusammen.',
            rechnung: Zwischenrechnung(fuenf, _plus, zwei, 7 * c),
            frage: 'Wie viel ist $fuenf + $zwei?',
            fehlerHilfe: 'Rechne erst die Zehner, dann die Einer.'));
      case 8:
        k.add(kern10(2));
        k.add(_S('zuviel', feld(8, 0, 2), '2 Reihen sind zu viel: 2 · $c.',
            rechnung: Zwischenrechnung(2, _mal, c, zwei),
            frage: 'Wie viel ist 2 · $c?',
            fehlerHilfe: '2 · $c ist das Doppelte: $c + $c.'));
        k.add(_S('weg', feld(8, 8, 0), 'Wir nehmen die 2 Reihen weg.',
            rechnung: Zwischenrechnung(zehn, _minus, zwei, 8 * c),
            frage: 'Wie viel ist $zehn − $zwei?',
            fehlerHilfe: 'Geh zuerst bis zum Zehner zurück, dann weiter.'));
      case 9:
        k.add(kern10(1));
        k.add(_S(
            'weg', feld(9, 9, 0), 'Eine Reihe ist zu viel. Wir nehmen sie weg.',
            rechnung: Zwischenrechnung(zehn, _minus, c, 9 * c),
            frage: 'Wie viel ist $zehn − $c?',
            fehlerHilfe: 'Geh von $zehn aus $c zurück.'));
      default:
        k.add(_S('zehner', feld(10, 10, 0),
            'Jede Reihe hat $c Punkte. 10 Reihen sind $c Zehner.',
            rechnung: Zwischenrechnung(10, _mal, c, zehn),
            frage: 'Wie viel ist 10 · $c?',
            fehlerHilfe: '$c Zehner: Hänge an die $c eine 0 an.'));
    }
    return k;
  }

  /// Punktefeld-Weg wie `_kernReihen` der Nachhilfe.
  List<_S> _reihenWeise(int r, int c) {
    final feld = _feld(r, c);
    return [
      _S('start', feld(1, 1, 0),
          '$r · $c heißt: ${_reihen(r)} mit je ${_punkte(c)}. In der ersten Reihe sind $c.'),
      for (var i = 2; i <= r; i++)
        _S('reihe$i', feld(i, i, 0), 'Reihe $i kommt dazu.',
            rechnung: Zwischenrechnung((i - 1) * c, _plus, c, i * c),
            frage: 'Wie viel ist ${(i - 1) * c} + $c?',
            fehlerHilfe: 'Zähl $c weiter: ${(i - 1) * c} + $c.'),
    ];
  }

  /// Verdoppeln-Weg wie `_kernVerdoppeln` der Nachhilfe.
  List<_S> _verdoppeln(int r, int c) {
    final feld = _feld(r, c);
    final zwei = 2 * c, vier = 4 * c, acht = 8 * c;
    String hilfe(int n) => n >= 10
        ? 'Verdopple zuerst die Zehner, dann die Einer.'
        : 'Zähl von $n aus noch $n weiter.';
    return [
      _S('start', feld(r, 0, 0),
          '$r · $c heißt: ${_reihen(r)} mit je ${_punkte(c)}.'),
      _S('kern', feld(r, 2, 0), 'Die ersten 2 Reihen kennst du: 2 · $c.',
          rechnung: Zwischenrechnung(2, _mal, c, zwei),
          frage: 'Wie viel ist 2 · $c?',
          fehlerHilfe: '2 · $c ist das Doppelte: $c + $c.'),
      _S('doppel', feld(r, 4, 0),
          'Die nächsten 2 Reihen sind genauso lang. Wir verdoppeln.',
          rechnung: Zwischenrechnung(zwei, _plus, zwei, vier),
          frage: 'Wie viel ist $zwei + $zwei?',
          fehlerHilfe: hilfe(zwei)),
      if (r == 8)
        _S('doppel2', feld(8, 8, 0),
            'Unten sind noch einmal 4 Reihen, genauso viele wie oben. Wir verdoppeln noch einmal.',
            rechnung: Zwischenrechnung(vier, _plus, vier, acht),
            frage: 'Wie viel ist $vier + $vier?',
            fehlerHilfe: hilfe(vier)),
    ];
  }

  /// Zehnerreihe-minus-Weg wie `_kernZehnerMinus` der Nachhilfe.
  List<_S> _zehnerMinus(int r, int c) {
    final feld = _feld(r, c);
    final zehn = 10 * r;
    return [
      _S('start', feld(r, 0, 0),
          '$r · $c heißt: ${_reihen(r)} mit je ${_punkte(c)}.'),
      _S('zehn', feld(r, 0, 0),
          'Stell dir vor, jede Reihe hätte einen Punkt mehr, also 10 Punkte.',
          rechnung: Zwischenrechnung(r, _mal, 10, zehn),
          frage: 'Wie viel ist $r · 10?',
          fehlerHilfe: '$r · 10 sind $r Zehner. Hänge an die $r eine 0 an.'),
      _S('zuviel', feld(r, 0, 0),
          'Jede Reihe hat aber nur $c Punkte. Wir haben in jeder Reihe einen zu viel gedacht.',
          rechnung: Zwischenrechnung(r, _mal, 1, r),
          frage: 'Wie viele Punkte sind das in ${_reihen(r)}?',
          fehlerHilfe: 'In jeder Reihe einer: Zähl die Reihen.'),
      _S('weg', feld(r, r, 0), 'Wir nehmen die gedachten Punkte wieder weg.',
          rechnung: Zwischenrechnung(zehn, _minus, r, r * c),
          frage: 'Wie viel ist $zehn − $r?',
          fehlerHilfe: 'Geh von $zehn aus $r zurück.'),
    ];
  }
}
