/// Merkhilfen fürs kleine Einmaleins: Kernaufgaben (1·, 2·, 5·, 10·) als
/// Anker und daraus abgeleitete Nachbaraufgaben – so wie es in der
/// österreichischen Volksschule geübt wird.
library;

class LumoEinmaleinsWeg {
  const LumoEinmaleinsWeg({
    required this.a,
    required this.b,
    required this.anker,
    required this.rest,
    required this.minus,
    required this.reihenTipp,
    this.spruch,
  });

  /// Aufgabe a · b: a Reihen (Zeilen) zu je b.
  final int a, b;

  /// Kernaufgabe: anker · b.
  final int anker;

  /// Restaufgabe: rest · b (wird addiert oder abgezogen).
  final int rest;
  final bool minus;
  final String reihenTipp;

  /// Kurzer Merkspruch für besonders schwierige Aufgaben.
  final String? spruch;

  int get ergebnis => a * b;
  int get ankerWert => anker * b;
  int get restWert => rest * b;

  /// „5 · 8 + 2 · 8“ bzw. „10 · 9 − 1 · 9“.
  String get zerlegung =>
      '$anker · $b ${minus ? '−' : '+'} $rest · $b';
}

const _reihenTipps = <int, String>{
  1: 'Mal 1 bleibt die Zahl gleich.',
  2: 'Mal 2 heißt verdoppeln.',
  3: 'Die Dreierreihe: 3, 6, 9 – dann geht es mit 12 weiter.',
  4: 'Mal 4 heißt doppelt verdoppeln.',
  5: 'Mal 5 ist die Hälfte von mal 10. Es endet immer auf 0 oder 5.',
  6: 'Mal 6 ist mal 5 und noch einmal dazu.',
  7: 'Mal 7 ist mal 5 und noch zweimal dazu.',
  8: 'Mal 8 heißt dreimal verdoppeln – oder mal 10 und zweimal weg.',
  9: 'Mal 9 ist mal 10 und einmal weg.',
  10: 'Mal 10: Die Zahl bekommt eine Null hinten dran.',
};

const _sprueche = <(int, int), String>{
  (7, 8): '5, 6, 7, 8: 56 ist 7 mal 8.',
  (8, 8): 'Acht mal acht: 64 Felder hat das Schachbrett.',
  (6, 8): '6 mal 8 ist 48 – das ist 50 minus 2.',
};

/// Der leichteste Weg für a · b (1 ≤ a, b ≤ 10). Die Zahl der Reihen [a]
/// wird zerlegt; ist die Tauschaufgabe leichter, wird getauscht.
LumoEinmaleinsWeg lumoEinmaleinsWeg(int a, int b) {
  assert(a >= 1 && a <= 10 && b >= 1 && b <= 10);
  // Tauschaufgabe: der Faktor, der näher an einem Anker liegt, wird zerlegt.
  int abstand(int x) =>
      [1, 2, 5, 10].map((k) => (x - k).abs()).reduce((p, q) => p < q ? p : q);
  var r = a, c = b;
  if (abstand(b) < abstand(a) || (abstand(b) == abstand(a) && b < a)) {
    r = b;
    c = a;
  }
  final spruch = _sprueche[(r, c)] ?? _sprueche[(c, r)];
  final (anker, rest, minus) = switch (r) {
    1 || 2 || 5 || 10 => (r, 0, false),
    3 => (2, 1, false),
    4 => (2, 2, false),
    6 => (5, 1, false),
    7 => (5, 2, false),
    8 => (10, 2, true),
    _ => (10, 1, true),
  };
  return LumoEinmaleinsWeg(
    a: r,
    b: c,
    anker: anker,
    rest: rest,
    minus: minus,
    reihenTipp: _reihenTipps[c]!,
    spruch: spruch,
  );
}
