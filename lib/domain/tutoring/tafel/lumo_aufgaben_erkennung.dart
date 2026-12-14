/// Aufgabenerkennung für die LUMO-Tafel: Was meint das Kind?
///
/// Offline und deterministisch. Erkennt Rechenaufgaben aller Grundrechenarten
/// (mit Zahlwörtern), Einmaleins- und Merkhilfe-Fragen, Silbentrennung,
/// Wortarten und Satzglieder. Ist etwas nicht eindeutig (z. B. eine
/// Sachaufgabe ohne Rechenzeichen, mehrere Rechnungen, fehlender Satz),
/// liefert sie [LumoUnsicher] mit einer kindgerechten Rückfrage – LUMO rät
/// nicht.
///
/// Kein Netz, keine Speicherung, keine Weitergabe des Kindertexts.
library;

import 'lumo_wortarten.dart';
import 'lumo_zahlwoerter.dart';

enum LumoRechenart { plus, minus, mal, geteilt }

String lumoRechenzeichen(LumoRechenart r) => switch (r) {
      LumoRechenart.plus => '+',
      LumoRechenart.minus => '−',
      LumoRechenart.mal => '×',
      LumoRechenart.geteilt => ':',
    };

/// Wie die Tafel die Aufgabe zeigt.
enum LumoRechenweg {
  /// Plus mit Zehnerübergang bis 20 (Zehnerfeld).
  zehnerUebergang,

  /// Zehnerstangen und Einer bis 100.
  kopfrechnen,

  /// Kleines Einmaleins (Gruppen, Punktefeld, Merkhilfe).
  einmaleins,

  /// Gerecht verteilen (Division im kleinen Einmaleins).
  verteilen,

  /// Schriftliches Verfahren in der Stellenwerttafel.
  schriftlich,

  /// Zu groß oder (noch) nicht in der Volksschule (z. B. negatives Ergebnis).
  ausserhalb,
}

sealed class LumoErkannteAufgabe {
  const LumoErkannteAufgabe();

  /// 'mathe' oder 'deutsch'.
  String get gebiet;

  /// Ungefähre Schulstufe (1–4), nur zur Anpassung der Sprache.
  int get schulstufe;
}

final class LumoRechenAufgabe extends LumoErkannteAufgabe {
  const LumoRechenAufgabe(this.a, this.art, this.b, {this.merkhilfe = false});
  final int a, b;
  final LumoRechenart art;

  /// Das Kind fragt ausdrücklich nach einem Trick zum Merken.
  final bool merkhilfe;

  @override
  String get gebiet => 'mathe';

  LumoRechenweg get weg {
    switch (art) {
      case LumoRechenart.plus:
        if (a >= 2 && a <= 9 && b >= 2 && b <= 9 && a + b > 10) {
          return LumoRechenweg.zehnerUebergang;
        }
        if (a + b <= 100) return LumoRechenweg.kopfrechnen;
        return a + b <= 999999 ? LumoRechenweg.schriftlich : LumoRechenweg.ausserhalb;
      case LumoRechenart.minus:
        if (b > a) return LumoRechenweg.ausserhalb;
        if (a <= 100) return LumoRechenweg.kopfrechnen;
        return LumoRechenweg.schriftlich;
      case LumoRechenart.mal:
        if (a >= 1 && a <= 10 && b >= 0 && b <= 10) return LumoRechenweg.einmaleins;
        if ((b >= 1 && b <= 9 && a <= 99999) || (a >= 1 && a <= 9 && b <= 99999)) {
          return LumoRechenweg.schriftlich;
        }
        return LumoRechenweg.ausserhalb;
      case LumoRechenart.geteilt:
        if (b == 0) return LumoRechenweg.ausserhalb;
        if (b <= 10 && a <= 10 * b && a ~/ b <= 10) return LumoRechenweg.verteilen;
        if (b >= 2 && b <= 9 && a <= 99999) return LumoRechenweg.schriftlich;
        return LumoRechenweg.ausserhalb;
    }
  }

  @override
  int get schulstufe {
    final max = [a, b, if (art == LumoRechenart.plus) a + b].reduce((x, y) => x > y ? x : y);
    if (weg == LumoRechenweg.einmaleins || weg == LumoRechenweg.verteilen) return 2;
    if (max <= 20) return 1;
    if (max <= 100) return 2;
    if (max <= 1000) return 3;
    return 4;
  }

  @override
  String toString() => '$a ${lumoRechenzeichen(art)} $b (${weg.name})';
}

/// „Die Siebenerreihe“, „Wie lerne ich das Einmaleins mit 8?“
final class LumoEinmaleinsReihe extends LumoErkannteAufgabe {
  const LumoEinmaleinsReihe(this.reihe);
  final int reihe;
  @override
  String get gebiet => 'mathe';
  @override
  int get schulstufe => 2;
}

final class LumoSilbenAufgabe extends LumoErkannteAufgabe {
  const LumoSilbenAufgabe(this.wort);
  final String wort;
  @override
  String get gebiet => 'deutsch';
  @override
  int get schulstufe => 1;
}

/// Wortart in einem Satz finden (oder, ohne Satz, den Begriff erklären).
final class LumoWortartAufgabe extends LumoErkannteAufgabe {
  const LumoWortartAufgabe(this.ziel, this.satz, {this.wort});

  /// Einzelnes Wort, nach dessen Wortart das Kind gefragt hat („Das Wort Auto …“).
  final String? wort;
  final LumoWortart ziel;

  /// null = Begriff erklären („Was ist ein Adjektiv?“).
  final String? satz;
  @override
  String get gebiet => 'deutsch';
  @override
  int get schulstufe => ziel == LumoWortart.pronomen ? 3 : 2;
}

final class LumoSatzgliedAufgabe extends LumoErkannteAufgabe {
  const LumoSatzgliedAufgabe(this.ziel, this.satz);
  final LumoSatzglied ziel;
  final String? satz;
  @override
  String get gebiet => 'deutsch';
  @override
  int get schulstufe => 3;
}

/// Anfrage zu Wortart und Satzglied im selben Beispiel.
final class LumoPraedikatAdjektivVergleich extends LumoErkannteAufgabe {
  const LumoPraedikatAdjektivVergleich(this.satz);
  final String? satz;

  @override
  String get gebiet => 'deutsch';
  @override
  int get schulstufe => 3;
}

/// Gründe, aus denen LUMO nachfragt.
enum LumoUnsicherGrund {
  /// Zahlen ohne Rechenzeichen (Sachaufgabe): Welche Rechenart?
  rechenartFehlt,

  /// Mehr als eine Rechnung im Satz.
  mehrereRechnungen,

  /// Wort für die Silben fehlt.
  wortFehlt,

  /// Gebiet nicht erkannt.
  unbekannt,

  /// Gebiet erkannt, aber dafür gibt es (noch) keine Tafel (Brüche, Prozent,
  /// Potenzen, Rechtschreibung …): ehrlich sagen statt raten.
  nochNichtMoeglich,
}

final class LumoUnsicher extends LumoErkannteAufgabe {
  const LumoUnsicher(this.grund, this.rueckfrage,
      {this.auswahl = const [], this.zahlen = const []});
  final LumoUnsicherGrund grund;
  final String rueckfrage;
  final List<String> auswahl;

  /// Bei Sachaufgaben: die gehörten Zahlen in Reihenfolge.
  final List<int> zahlen;
  @override
  String get gebiet => 'unklar';
  @override
  int get schulstufe => 0;
}

// ------------------------------------------------------------ Erkennung

final _rechenwoerter = <RegExp, String>{
  RegExp(r'\bgeteilt\s+durch\b|\bdividiert\s+durch\b|\bdurch\b|\bgeteilt\b'): ' : ',
  RegExp(r'\bmultipliziert\s+mit\b|\bmal\b|\bx\b'): ' × ',
  RegExp(r'\bplus\b|\baddiert\s+mit\b|\bund\b'): ' + ',
  RegExp(r'\bminus\b|\bweniger\b|\bsubtrahiert\b'): ' − ',
};

/// Erkennt die Aufgabe im Kindertext. `null`, wenn es keine Lernaufgabe ist
/// (z. B. Smalltalk) – dann bleibt das bisherige Gesprächsverhalten.
LumoErkannteAufgabe? lumoErkenneAufgabe(String text) {
  final raw = text.trim();
  if (raw.isEmpty || raw.length > 240) return null;
  final lower = raw.toLowerCase();

  final spaeter = _nochNicht(lower);
  if (spaeter != null) return spaeter;

  final deutsch = _deutsch(raw, lower);
  if (deutsch != null) return deutsch;

  final reihe = _einmaleinsReihe(lower);
  if (reihe != null) return reihe;

  return _rechnen(raw, lower) ?? _allgemein(raw, lower);
}

LumoErkannteAufgabe? _rechnen(String raw, String lower) {
  var t = lumoZahlwoerterZuZiffern(lower)
      .replaceAll(RegExp(r'(?<=\d)\.(?=\d{3}\b)'), '')
      .replaceAll('÷', ' : ')
      .replaceAll('/', ' : ')
      .replaceAll(RegExp(r'[×*·]'), ' × ')
      .replaceAll('−', ' − ')
      .replaceAll('–', ' − ');
  // Bindestrich nur zwischen Zahlen als Minus werten (nicht in Wörtern).
  t = t.replaceAllMapped(RegExp(r'(\d)\s*-\s*(\d)'), (m) => '${m[1]} − ${m[2]}');
  t = t.replaceAllMapped(RegExp(r'(\d)\s*\+\s*(\d)'), (m) => '${m[1]} + ${m[2]}');
  t = t.replaceAllMapped(RegExp(r'(\d)\s*:\s*(\d)'), (m) => '${m[1]} : ${m[2]}');
  t = t.replaceAllMapped(RegExp(r'(\d)\s*x\s*(\d)'), (m) => '${m[1]} × ${m[2]}');
  for (final e in _rechenwoerter.entries) {
    t = t.replaceAll(e.key, e.value);
  }
  final zahlen = RegExp(r'\d+').allMatches(t).map((m) => int.parse(m[0]!)).toList();
  if (zahlen.isEmpty) return null;
  final merk = RegExp(r'merk|eselsbr|trick|leicht(er|este)?\s+(lernen|rechnen)|wie lern').hasMatch(lower);
  // Zahl Zeichen Zahl, direkt hintereinander.
  final paare = RegExp(r'(\d+)\s*([+−×:])\s*(\d+)').allMatches(t).toList();
  final zeichen = RegExp(r'[+−×:]').allMatches(t).length;
  if (paare.length == 1 && zeichen == 1 && zahlen.length == 2) {
    final m = paare.single;
    final a = int.parse(m[1]!), b = int.parse(m[3]!);
    if (a > 999999 || b > 999999) return null;
    final art = switch (m[2]) {
      '+' => LumoRechenart.plus,
      '−' => LumoRechenart.minus,
      '×' => LumoRechenart.mal,
      _ => LumoRechenart.geteilt,
    };
    return LumoRechenAufgabe(a, art, b, merkhilfe: merk);
  }
  if (zeichen >= 2 && zahlen.length >= 3) {
    return const LumoUnsicher(
      LumoUnsicherGrund.mehrereRechnungen,
      'Da stecken mehrere Rechnungen drin. Welche rechnen wir zuerst? Sag mir eine, zum Beispiel 8 plus 7.',
    );
  }
  // Sachaufgabe: mindestens zwei Zahlen und Wörter, aber kein Rechenzeichen.
  final woerter = RegExp(r'[a-zäöüß]{3,}').allMatches(t).length;
  if (zahlen.length == 2 && paare.isEmpty && woerter >= 2) {
    return LumoUnsicher(
      LumoUnsicherGrund.rechenartFehlt,
      'Ich höre die Zahlen ${zahlen[0]} und ${zahlen[1]}. Was passiert in der Geschichte?',
      auswahl: const ['Es kommt dazu', 'Es geht weg', 'Gleiche Gruppen', 'Verteilen'],
      zahlen: zahlen,
    );
  }
  return null;
}

LumoEinmaleinsReihe? _einmaleinsReihe(String lower) {
  if (!RegExp(r'einmaleins|einmal eins|1\s*[x×]\s*1|reihe').hasMatch(lower)) return null;
  final t = lumoZahlwoerterZuZiffern(lower);
  final reihe = RegExp(r'(\d+)\s*er[\s-]*reihe').firstMatch(t) ??
      RegExp(r'reihe\s+(?:von\s+|mit\s+)?(?:der\s+)?(\d+)').firstMatch(t) ??
      RegExp(r'einmaleins\s+(?:mit|von)\s+(?:der\s+)?(\d+)').firstMatch(t);
  final w = RegExp(r'(zweier|dreier|vierer|fünfer|sechser|siebener|achter|neuner|zehner)').firstMatch(lower);
  int? n = reihe == null ? null : int.tryParse(reihe[1]!);
  n ??= switch (w?[1]) {
    'zweier' => 2,
    'dreier' => 3,
    'vierer' => 4,
    'fünfer' => 5,
    'sechser' => 6,
    'siebener' => 7,
    'achter' => 8,
    'neuner' => 9,
    'zehner' => 10,
    _ => null,
  };
  if (n == null || n < 1 || n > 10) return null;
  return LumoEinmaleinsReihe(n);
}

const _wortartBegriffe = <String, LumoWortart>{
  'adjektiv': LumoWortart.adjektiv,
  'eigenschaftswort': LumoWortart.adjektiv,
  'wiewort': LumoWortart.adjektiv,
  'wie-wort': LumoWortart.adjektiv,
  'nomen': LumoWortart.nomen,
  'namenwort': LumoWortart.nomen,
  'namenswort': LumoWortart.nomen,
  'hauptwort': LumoWortart.nomen,
  'substantiv': LumoWortart.nomen,
  'verb': LumoWortart.verb,
  'zeitwort': LumoWortart.verb,
  'tunwort': LumoWortart.verb,
  'tuwort': LumoWortart.verb,
  'tu-wort': LumoWortart.verb,
  'artikel': LumoWortart.artikel,
  'begleiter': LumoWortart.artikel,
  'pronomen': LumoWortart.pronomen,
  'fürwort': LumoWortart.pronomen,
};
const _satzgliedBegriffe = <String, LumoSatzglied>{
  'subjekt': LumoSatzglied.subjekt,
  'satzgegenstand': LumoSatzglied.subjekt,
  'prädikat': LumoSatzglied.praedikat,
  'praedikat': LumoSatzglied.praedikat,
  'satzaussage': LumoSatzglied.praedikat,
};

LumoErkannteAufgabe? _deutsch(String raw, String lower) {
  // Silben
  if (RegExp(r'trenn|silbe|klatsch').hasMatch(lower)) {
    const filler = {
      'wie', 'trennt', 'trenne', 'trennen', 'trenn', 'man', 'du', 'ich',
      'das', 'wort', 'die', 'silben', 'silbe', 'von', 'bei', 'in', 'hat',
      'viele', 'wieviele', 'mir', 'bitte', 'zeig', 'mal', 'kannst', 'wir',
      'klatschen', 'klatsch', 'klatsche', 'kann', 'ein', 'den', 'der', 'soll',
      'zerlegen', 'auf', 'was', 'sind',
    };
    final words = RegExp(r'[A-Za-zÄÖÜäöüß]{2,24}')
        .allMatches(raw)
        .map((m) => m[0]!)
        .where((w) => !filler.contains(w.toLowerCase()))
        .toList();
    if (words.isEmpty) {
      return const LumoUnsicher(LumoUnsicherGrund.wortFehlt,
          'Welches Wort sollen wir in Silben klatschen?');
    }
    return LumoSilbenAufgabe(words.last);
  }
  final satz = _satzAus(raw);
  if (RegExp(r'(?:^|[^a-zäöüß])(?:prädikat|praedikat)(?:e|en|s)?(?![a-zäöüß])')
          .hasMatch(lower) &&
      RegExp(r'(?:^|[^a-zäöüß])(?:adjektiv|wiewort)(?:e|en|s)?(?![a-zäöüß])')
          .hasMatch(lower)) {
    return LumoPraedikatAdjektivVergleich(satz);
  }
  for (final e in _satzgliedBegriffe.entries) {
    if (lower.contains(e.key)) return LumoSatzgliedAufgabe(e.value, satz);
  }
  // Längere Begriffe zuerst, damit „wiewort“ nicht als „wort“ endet.
  final begriffe = _wortartBegriffe.keys.toList()..sort((a, b) => b.length - a.length);
  final einzahl = lower.replaceAll('wörter', 'wort');
  for (final k in begriffe) {
    if (RegExp('(?<![a-zäöüß])$k(e|en|s|er)?(?![a-zäöüß])').hasMatch(einzahl)) {
      return LumoWortartAufgabe(_wortartBegriffe[k]!, satz);
    }
  }
  // „Das Wort Auto, welche Wortart ist das?“ → Wortart des Wortes, wenn sicher.
  if (RegExp(r'wortart').hasMatch(lower)) {
    final m = RegExp(r'\b[Ww]ort\s+[„"]?([A-Za-zÄÖÜäöüß]{2,24})').firstMatch(raw);
    final wort = m?[1];
    if (wort != null) {
      final a = lumoAnalysiereSatz(wort);
      if (a.arten.length == 1 && a.arten.single.sicher) {
        final art = a.arten.single.art;
        if (art == LumoWortart.nomen ||
            art == LumoWortart.verb ||
            art == LumoWortart.adjektiv) {
          return LumoWortartAufgabe(art, satz, wort: wort);
        }
      }
    }
    // Großgeschrieben getippt = Nomen (Spracherkennung liefert das nicht).
    if (wort != null && RegExp(r'^[A-ZÄÖÜ]').hasMatch(wort)) {
      return LumoWortartAufgabe(LumoWortart.nomen, satz, wort: wort);
    }
    return const LumoUnsicher(LumoUnsicherGrund.unbekannt,
        'Welche Wortart meinst du: Nomen, Verb oder Adjektiv? Oder gib mir einen Satz, dann suchen wir sie gemeinsam.');
  }
  return null;
}

/// Gebiete, für die es (noch) keine Tafel gibt. LUMO sagt es ehrlich, statt
/// Zahlen oder Wörter falsch zu deuten.
LumoUnsicher? _nochNicht(String lower) {
  String? was;
  final bruchBeleg = RegExp(r'(\d+)/(\d+)').allMatches(lower).toList();
  final echterBruch = bruchBeleg.length >= 2 ||
      bruchBeleg.any((m) => int.parse(m[1]!) < int.parse(m[2]!));
  if (echterBruch ||
      RegExp(r'\bbruch|\bbrüche|\bbrueche|\bnenner|\bzähler\b').hasMatch(lower)) {
    was = 'Brüche';
  } else if (RegExp(r'prozent|%').hasMatch(lower)) {
    was = 'Prozent';
  } else if (RegExp(r'\bhoch\b|wurzel|quadrat|potenz').hasMatch(lower)) {
    was = 'Potenzen und Wurzeln';
  } else if (RegExp(
          r'mehrzahl|einzahl|plural|wie schreibt man(?!.*\d)|rechtschreib|großschreib|kleinschreib|groß oder klein|das oder dass|ie oder i')
      .hasMatch(lower)) {
    was = 'Rechtschreibung und Mehrzahl';
  }
  if (was == null) return null;
  return LumoUnsicher(LumoUnsicherGrund.nochNichtMoeglich,
      '$was kann ich noch nicht an der Tafel zeichnen. Das sage ich dir ehrlich, damit ich nichts Falsches zeige. Frag deine Lehrerin oder deine Eltern, und zeig mir gern eine andere Aufgabe.');
}

/// Lernwunsch ohne konkrete Aufgabe: nachfragen statt raten.
LumoUnsicher? _allgemein(String raw, String lower) {
  if (RegExp(r'einmaleins|einmal eins').hasMatch(lower)) {
    return const LumoUnsicher(LumoUnsicherGrund.unbekannt,
        'Welche Reihe möchtest du üben? Sag zum Beispiel: Siebenerreihe. Oder eine Aufgabe wie 7 mal 8.');
  }
  if (RegExp(r'(plus|minus|mal|malnehmen|geteilt|dividier|zehnerübergang|zehnerueber|rechnen)')
          .hasMatch(lower) &&
      RegExp(r'wie geht|wie funktioniert|wie rechne|erkläre|erklär|versteh|kann ich nicht|kann i ned|hilf|zeig')
          .hasMatch(lower)) {
    return const LumoUnsicher(LumoUnsicherGrund.unbekannt,
        'Dabei helfe ich dir gern. Sag mir eine Aufgabe, zum Beispiel 8 plus 5, dann zeichne ich sie dir auf.');
  }
  if (RegExp(r'deutsch|wörter|woerter|satz|sätze|silben|lesen')
          .hasMatch(lower) &&
      RegExp(r'hilf|versteh|kapier|schwer|weiß nicht|weiss nicht|ned|nicht')
          .hasMatch(lower)) {
    return const LumoUnsicher(LumoUnsicherGrund.unbekannt,
        'Gern! Geht es um Silben, Wortarten wie Nomen und Verb, oder um Satzglieder? Oder gib mir ein Wort oder einen Satz.');
  }
  if (RegExp(r'mathe|rechnen|zahlen').hasMatch(lower) &&
      RegExp(r'hilf|versteh|kapier|schwer|weiß nicht|weiss nicht|ned|nicht')
          .hasMatch(lower)) {
    return const LumoUnsicher(LumoUnsicherGrund.unbekannt,
        'Gern! Sag mir die Aufgabe, zum Beispiel 8 plus 5 oder 7 mal 8, dann zeichne ich sie dir auf.');
  }
  if (RegExp(r"versteh|verstehe|kapier|check|weiß nicht|weiss nicht|hilf|anders erkl|zu schwer|keine ahnung|ned|nicht")
          .hasMatch(lower) &&
      RegExp(r'versteh|kapier|hilf|anders|schwer|keine ahnung|check|weiß|weiss')
          .hasMatch(lower)) {
    return const LumoUnsicher(LumoUnsicherGrund.unbekannt,
        'Ich helfe dir gern! Sag oder schreib mir die Aufgabe, die dir schwerfällt, dann zeichne ich sie dir Schritt für Schritt auf.');
  }
  return null;
}

/// Der Übungssatz: nach einem Doppelpunkt, in Anführungszeichen oder nach
/// „im Satz“ / „in dem Satz“.
String? _satzAus(String raw) {
  final quote = RegExp(r'[„"“»]([^„"“”»«]{3,160})[“”"«]').firstMatch(raw);
  String? s = quote?[1];
  if (s == null) {
    final colon = raw.indexOf(':');
    if (colon >= 0 && colon < raw.length - 3) s = raw.substring(colon + 1);
  }
  if (s == null) {
    final m = RegExp(r'(?:im|in dem|in diesem|bei dem)\s+satz\s+(.{3,160})$', caseSensitive: false)
        .firstMatch(raw);
    s = m?[1];
  }
  if (s == null) return null;
  s = s.trim();
  if (lumoSatzWoerter(s).length < 2) return null;
  return s;
}

/// Ausdrückliche Bitte, eine Rechnung zerlegt Schritt für Schritt (am
/// Zahlenstrahl) zu zeigen – z. B. „zeig mir 37 + 25 am Zahlenstrahl“.
/// Tafel-Ausbau 14.12.2026; ergänzt die feste Übungsstunde, ersetzt sie nicht.
final lumoSchrittBitte = RegExp(
    r'zahlenstrahl|schritt f(?:ü|ue)r schritt|in schritten|zerleg',
    caseSensitive: false);
