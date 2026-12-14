/// Wortarten und Satzglieder für die Volksschul-Tafel – kuratierte Regeln,
/// offline und deterministisch.
///
/// Grundsatz: Lieber ehrlich „nicht sicher“ als falsch markiert. Jede
/// Entscheidung trägt ein [LumoWortInfo.sicher]-Flag; unbekannte Wörter,
/// Fragesätze, Befehlssätze und Sätze mit Nebensatz werden als unsicher
/// gemeldet, damit LUMO nachfragt statt zu raten.
library;

enum LumoWortart {
  nomen,
  verb,
  adjektiv,
  artikel,
  pronomen,
  praeposition,
  konjunktion,
  adverb,
  zahlwort,
  andere,
}

enum LumoSatzglied { subjekt, praedikat, keins }

/// Kindgerechte Bezeichnung (österreichische Schulsprache, mit Fachwort).
String lumoWortartName(LumoWortart a) => switch (a) {
      LumoWortart.nomen => 'Nomen (Namenwort)',
      LumoWortart.verb => 'Verb (Tunwort)',
      LumoWortart.adjektiv => 'Adjektiv (Wiewort)',
      LumoWortart.artikel => 'Artikel (Begleiter)',
      LumoWortart.pronomen => 'Pronomen (Fürwort)',
      LumoWortart.praeposition => 'Präposition (Verhältniswort)',
      LumoWortart.konjunktion => 'Bindewort',
      LumoWortart.adverb => 'Umstandswort',
      LumoWortart.zahlwort => 'Zahlwort',
      LumoWortart.andere => 'anderes Wort',
    };

String lumoSatzgliedName(LumoSatzglied g) => switch (g) {
      LumoSatzglied.subjekt => 'Subjekt (Satzgegenstand)',
      LumoSatzglied.praedikat => 'Prädikat (Satzaussage)',
      LumoSatzglied.keins => '',
    };

class LumoWortInfo {
  const LumoWortInfo(this.wort, this.art, {required this.sicher});
  final String wort;
  final LumoWortart art;
  final bool sicher;
  @override
  String toString() => '$wort:${art.name}${sicher ? '' : '?'}';
}

class LumoSatzAnalyse {
  const LumoSatzAnalyse({
    required this.woerter,
    required this.arten,
    required this.glieder,
    required this.satzgliederSicher,
    this.unsicherGrund,
  });

  final List<String> woerter;
  final List<LumoWortInfo> arten;
  final List<LumoSatzglied> glieder;
  final bool satzgliederSicher;

  /// Kindgerechte Begründung, warum LUMO bei den Satzgliedern nachfragt.
  final String? unsicherGrund;

  List<int> indizesVon(LumoWortart a) =>
      [for (var i = 0; i < arten.length; i++) if (arten[i].art == a) i];
  List<int> indizesVonGlied(LumoSatzglied g) =>
      [for (var i = 0; i < glieder.length; i++) if (glieder[i] == g) i];

  /// Alle Wörter der gesuchten Art sicher erkannt?
  bool sicherFuer(LumoWortart a) {
    // Unsichere Wörter könnten zur gesuchten Art gehören.
    return arten.every((w) => w.sicher);
  }
}

// ------------------------------------------------------------ Lexikon

const _artikel = {
  'der', 'die', 'das', 'den', 'dem', 'des', 'ein', 'eine', 'einen', 'einem',
  'einer', 'eines',
};
const _pronomenNom = {'ich', 'du', 'er', 'sie', 'es', 'wir', 'ihr', 'man'};
const _pronomen = {
  ..._pronomenNom,
  'mich', 'dich', 'ihn', 'uns', 'euch', 'mir', 'dir', 'ihm', 'ihnen', 'sich',
  'mein', 'meine', 'meinen', 'meinem', 'meiner', 'dein', 'deine', 'deinen',
  'deinem', 'sein', 'seine', 'seinen', 'seinem', 'ihre', 'ihren', 'ihrem',
  'unser', 'unsere', 'unseren', 'euer', 'eure', 'jemand', 'niemand', 'alle',
  'dieser', 'diese', 'dieses', 'diesen',
};
const _possessiv = {
  'mein', 'meine', 'meinen', 'meinem', 'meiner', 'dein', 'deine', 'deinen',
  'deinem', 'sein', 'seine', 'seinen', 'seinem', 'ihr', 'ihre', 'ihren',
  'ihrem', 'unser', 'unsere', 'unseren', 'euer', 'eure', 'dieser', 'diese',
  'dieses', 'diesen',
};
const _nichtNominativ = {
  'den', 'dem', 'einen', 'einem', 'mich', 'dich', 'ihn', 'uns', 'euch', 'mir',
  'dir', 'ihm', 'ihnen', 'meinen', 'meinem', 'deinen', 'deinem', 'seinen',
  'seinem', 'ihren', 'ihrem', 'unseren', 'diesen',
};
const _praeposition = {
  'in', 'im', 'ins', 'an', 'am', 'ans', 'auf', 'aus', 'bei', 'beim', 'mit',
  'nach', 'von', 'vom', 'zu', 'zum', 'zur', 'unter', 'über', 'vor', 'hinter',
  'neben', 'zwischen', 'durch', 'für', 'gegen', 'ohne', 'um', 'bis', 'seit',
};
const _konjunktion = {'und', 'oder', 'aber', 'denn', 'sondern'};
const _nebensatz = {'weil', 'dass', 'wenn', 'ob', 'als', 'damit', 'obwohl', 'während'};
const _adverb = {
  'sehr', 'heute', 'morgen', 'gestern', 'dort', 'hier', 'oft', 'immer', 'nie',
  'gern', 'gerne', 'bald', 'jetzt', 'schon', 'noch', 'auch', 'nicht', 'dann',
  'da', 'wieder', 'sofort', 'ganz', 'zuerst', 'danach', 'leider', 'vielleicht',
  'draußen', 'drinnen', 'oben', 'unten', 'überall', 'manchmal', 'nachher',
  'vorher', 'abends', 'morgens', 'zusammen', 'allein', 'wirklich', 'so',
  'nur', 'viel', 'wenig', 'genau', 'endlich', 'plötzlich',
};
const _trennbar = {
  'weg', 'ab', 'an', 'auf', 'aus', 'ein', 'mit', 'vor', 'zu', 'zurück', 'los',
  'hin', 'her', 'heim', 'vorbei', 'nach', 'zusammen', 'fort', 'hinaus',
  'heraus', 'herein', 'hinein',
};

/// Infinitive häufiger Volksschulverben. Regelmäßige Formen werden
/// abgeleitet, unregelmäßige stehen in [_verbFormen].
const _verben = {
  'spielen', 'laufen', 'gehen', 'kommen', 'lesen', 'schreiben', 'rechnen',
  'malen', 'singen', 'tanzen', 'springen', 'schwimmen', 'essen', 'trinken',
  'schlafen', 'lachen', 'weinen', 'bellen', 'miauen', 'fliegen', 'fahren',
  'bauen', 'backen', 'kochen', 'helfen', 'sehen', 'hören', 'sagen', 'fragen',
  'antworten', 'lernen', 'wohnen', 'kaufen', 'holen', 'bringen', 'geben',
  'nehmen', 'finden', 'suchen', 'machen', 'arbeiten', 'klettern', 'rennen',
  'werfen', 'fangen', 'tragen', 'wachsen', 'blühen', 'regnen', 'scheinen',
  'leuchten', 'sitzen', 'stehen', 'liegen', 'lieben', 'mögen', 'haben',
  'sein', 'werden', 'können', 'müssen', 'wollen', 'dürfen', 'sollen',
  'träumen', 'zeichnen', 'basteln', 'putzen', 'waschen', 'öffnen',
  'schließen', 'gewinnen', 'verlieren', 'erzählen', 'besuchen', 'füttern',
  'pflücken', 'reiten', 'rufen', 'schauen', 'warten', 'zählen', 'wünschen',
  'freuen', 'ziehen', 'schieben', 'grüßen', 'kriechen', 'hüpfen', 'brummen',
  'summen', 'quaken', 'wiehern', 'schmecken', 'riechen', 'glänzen', 'turnen',
  'radeln', 'jausnen', 'üben', 'schenken', 'feiern', 'wandern',
  'graben', 'gießen', 'pflanzen', 'fressen', 'beißen', 'kitzeln',
  'streicheln', 'trösten', 'denken', 'wissen', 'heißen', 'leben', 'sterben',
  'scheint', 'kleben', 'schneiden', 'falten', 'räumen', 'aufräumen',
  'wegfahren', 'weglaufen', 'mitkommen', 'anrufen', 'einkaufen',
};

/// Unregelmäßige oder schwer ableitbare finite Formen und Partizipien.
const _verbFormen = {
  'bin', 'bist', 'ist', 'sind', 'seid', 'war', 'warst', 'waren', 'wart',
  'gewesen', 'habe', 'hast', 'hat', 'habt', 'hatte', 'hatten', 'gehabt',
  'werde', 'wirst', 'wird', 'werdet', 'wurde', 'wurden', 'geworden',
  'kann', 'kannst', 'könnt', 'konnte', 'muss', 'musst', 'müsst', 'musste',
  'will', 'willst', 'wollt', 'wollte', 'darf', 'darfst', 'durfte', 'soll',
  'sollst', 'sollte', 'mag', 'magst', 'mochte',
  'läuft', 'läufst', 'lief', 'liefen', 'gelaufen', 'ging', 'gingen',
  'gegangen', 'kam', 'kamen', 'gekommen', 'liest', 'las', 'gelesen',
  'schrieb', 'geschrieben', 'sang', 'gesungen', 'sprang', 'gesprungen',
  'schwamm', 'geschwommen', 'isst', 'aß', 'gegessen', 'trank', 'getrunken',
  'schläft', 'schläfst', 'schlief', 'geschlafen', 'flog', 'geflogen',
  'fährt', 'fährst', 'fuhr', 'gefahren', 'hilft', 'hilfst', 'half',
  'geholfen', 'sieht', 'siehst', 'sah', 'gesehen', 'brachte', 'gebracht',
  'gibt', 'gibst', 'gab', 'gegeben', 'nimmt', 'nimmst', 'nahm', 'genommen',
  'fand', 'gefunden', 'rannte', 'gerannt', 'wirft', 'wirfst', 'warf',
  'geworfen', 'fängt', 'fängst', 'fing', 'gefangen', 'trägt', 'trägst',
  'trug', 'getragen', 'wächst', 'wuchs', 'gewachsen', 'schien', 'geschienen',
  'saß', 'gesessen', 'stand', 'gestanden', 'lag', 'gelegen', 'wäscht',
  'wusch', 'gewaschen', 'schloss', 'geschlossen', 'gewann', 'gewonnen',
  'verlor', 'verloren', 'ritt', 'geritten', 'rief', 'gerufen', 'zog',
  'gezogen', 'schob', 'geschoben', 'kroch', 'gekrochen', 'roch', 'gerochen',
  'frisst', 'fraß', 'gefressen', 'biss', 'gebissen', 'dachte', 'gedacht',
  'weiß', 'weißt', 'wusste', 'heißt', 'hieß', 'starb', 'gestorben',
  'gräbt', 'grub', 'gegraben', 'gießt', 'goss', 'gegossen', 'schnitt',
  'geschnitten', 'tut', 'tust', 'tat', 'getan', 'tun',
};

const _adjektive = {
  'groß', 'klein', 'lang', 'kurz', 'schnell', 'langsam', 'laut', 'leise',
  'schön', 'hässlich', 'alt', 'jung', 'neu', 'rot', 'blau', 'grün', 'gelb',
  'weiß', 'schwarz', 'braun', 'rosa', 'lila', 'bunt', 'warm', 'kalt', 'heiß',
  'nass', 'trocken', 'hell', 'dunkel', 'lustig', 'traurig', 'fröhlich',
  'müde', 'wach', 'stark', 'schwach', 'dick', 'dünn', 'hoch', 'tief', 'süß',
  'sauer', 'salzig', 'bitter', 'weich', 'hart', 'leicht', 'schwer', 'klug',
  'dumm', 'lieb', 'böse', 'frech', 'brav', 'nett', 'freundlich', 'mutig',
  'ängstlich', 'fleißig', 'faul', 'gut', 'schlecht', 'toll', 'super',
  'ruhig', 'wild', 'glücklich', 'hungrig', 'durstig', 'sauber', 'schmutzig',
  'voll', 'leer', 'rund', 'eckig', 'spitz', 'breit', 'schmal', 'reich',
  'arm', 'gesund', 'krank', 'weit', 'nah', 'fest', 'früh', 'spät', 'flink',
  'tapfer', 'saftig', 'reif', 'frisch', 'knusprig', 'gemütlich', 'herrlich',
  'riesig', 'winzig', 'grau', 'orange', 'flauschig', 'gefährlich',
  'schlau', 'fein', 'grob', 'glatt', 'rau', 'eng', 'sonnig', 'windig',
  'neugierig', 'hilfsbereit', 'ehrlich', 'wütend', 'stolz', 'still',
};
const _steigerung = {
  'größer': 'groß', 'größte': 'groß', 'größten': 'groß', 'größter': 'groß',
  'größtes': 'groß', 'älter': 'alt', 'älteste': 'alt', 'jünger': 'jung',
  'jüngste': 'jung', 'länger': 'lang', 'längste': 'lang', 'kürzer': 'kurz',
  'kürzeste': 'kurz', 'wärmer': 'warm', 'kälter': 'kalt', 'stärker': 'stark',
  'stärkste': 'stark', 'schwächer': 'schwach', 'höher': 'hoch',
  'höchste': 'hoch', 'höchsten': 'hoch', 'hohe': 'hoch', 'hohen': 'hoch',
  'hoher': 'hoch', 'hohes': 'hoch', 'näher': 'nah', 'nächste': 'nah',
  'besser': 'gut', 'beste': 'gut', 'besten': 'gut', 'bester': 'gut',
  'bestes': 'gut', 'dunkle': 'dunkel', 'dunklen': 'dunkel',
  'dunkler': 'dunkel', 'dunkles': 'dunkel', 'saure': 'sauer',
  'sauren': 'sauer', 'teure': 'teuer', 'dümmer': 'dumm', 'klüger': 'klug',
  'gröber': 'grob', 'nässer': 'nass', 'röter': 'rot', 'härter': 'hart',
  'schärfer': 'scharf', 'lauter': 'laut',
};

/// Häufige Nomen (für klein geschriebene Spracheingabe und den Satzanfang).
const _nomen = {
  'hund', 'katze', 'maus', 'ball', 'haus', 'schule', 'kind', 'kinder', 'mama',
  'papa', 'oma', 'opa', 'baum', 'bäume', 'blume', 'blumen', 'sonne', 'mond',
  'auto', 'buch', 'bücher', 'tisch', 'apfel', 'äpfel', 'brot', 'wasser',
  'lehrerin', 'lehrer', 'freund', 'freundin', 'vogel', 'vögel', 'fisch',
  'pferd', 'kuh', 'hase', 'igel', 'fuchs', 'bär', 'wald', 'garten',
  'straße', 'stadt', 'dorf', 'berg', 'see', 'meer', 'schnee', 'regen',
  'wind', 'himmel', 'stern', 'sterne', 'tag', 'nacht', 'abend', 'woche',
  'jahr', 'bruder', 'schwester', 'bub', 'buben', 'mädchen', 'junge', 'ente',
  'frosch', 'biene', 'schmetterling', 'kuchen', 'torte', 'milch', 'suppe',
  'marille', 'marillen', 'semmel', 'jause', 'tür', 'fenster', 'zimmer',
  'bett', 'stuhl', 'heft', 'stift', 'tafel', 'tasche', 'rucksack',
  'fahrrad', 'zug', 'bus', 'fußball', 'spiel', 'lied', 'bild', 'farbe',
  'hand', 'fuß', 'kopf', 'auge', 'augen', 'ohr', 'nase', 'mund', 'zahn',
  'haar', 'schuh', 'schuhe', 'hose', 'jacke', 'mütze', 'eis', 'puppe',
  'bauer', 'bäuerin', 'tante', 'onkel', 'baby', 'arzt', 'ärztin', 'polizist',
  'eichhörnchen', 'kastanie', 'kastanien', 'blatt', 'blätter', 'gras',
  'wiese', 'feld', 'fluss', 'brücke', 'insel', 'nest', 'ei', 'eier', 'huhn',
  'hühner', 'schwein', 'schaf', 'ziege', 'katzen', 'hunde', 'mäuse',
  'geschenk', 'geburtstag', 'ferien', 'sommer', 'winter', 'frühling',
  'herbst', 'morgen', 'kakao', 'tee', 'palatschinke', 'palatschinken',
  'knödel', 'schnitzel', 'paradeiser', 'erdäpfel', 'lumo', 'tom', 'anna',
  'lena', 'max', 'paul', 'mia', 'lisa', 'ben', 'emma', 'leon', 'sophie',
};
const _nomenSuffix = [
  'ung', 'heit', 'keit', 'schaft', 'chen', 'lein', 'nis', 'tum', 'ling',
  'erin', 'ion', 'tät',
];
const _adjSuffix = ['ig', 'lich', 'isch', 'bar', 'sam', 'los', 'haft', 'voll'];

String _ohneUmlaut(String w) =>
    w.replaceAll('ä', 'a').replaceAll('ö', 'o').replaceAll('ü', 'u');

bool _istAdjektivForm(String w) {
  if (_adjektive.contains(w) || _steigerung.containsKey(w)) return true;
  for (final end in ['e', 'en', 'er', 'es', 'em']) {
    if (w.endsWith(end)) {
      final s = w.substring(0, w.length - end.length);
      if (_adjektive.contains(s) || _steigerung.containsKey(s)) return true;
      // Steigerung: schneller, schnellste, schnellsten
      for (final st in ['er', 'st', 'est']) {
        if (s.endsWith(st)) {
          final b = s.substring(0, s.length - st.length);
          if (_adjektive.contains(b) || _adjektive.contains(_ohneUmlaut(b))) {
            return true;
          }
        }
      }
    }
  }
  if (w.endsWith('er')) {
    final b = w.substring(0, w.length - 2);
    if (_adjektive.contains(b) || _adjektive.contains(_ohneUmlaut(b))) return true;
  }
  return false;
}

bool _adjektivSuffix(String w) {
  var s = w;
  for (final end in ['e', 'en', 'er', 'es', 'em']) {
    if (s.endsWith(end) && s.length > end.length + 4) {
      final c = s.substring(0, s.length - end.length);
      if (_adjSuffix.any(c.endsWith)) {
        s = c;
        break;
      }
    }
  }
  return s.length > 4 && _adjSuffix.any(s.endsWith);
}

/// Ist [w] (klein geschrieben) eine bekannte Verbform?
bool _istVerbForm(String w) {
  if (_verbFormen.contains(w) || _verben.contains(w)) return true;
  for (final inf in _verben) {
    final stamm = inf.endsWith('eln') || inf.endsWith('ern')
        ? inf.substring(0, inf.length - 1)
        : inf.substring(0, inf.length - 2);
    final formen = <String>{
      '${stamm}e', '${stamm}st', '${stamm}t', '${stamm}en', '${stamm}est',
      '${stamm}et', '${stamm}te', '${stamm}ten', '${stamm}test',
      'ge${stamm}t', 'ge${stamm}et', stamm,
    };
    if (stamm.endsWith('s') || stamm.endsWith('ß') || stamm.endsWith('z')) {
      formen.add('${stamm}t');
    }
    if (formen.contains(w)) return true;
  }
  return false;
}

bool _istPartizipOderInfinitiv(String w) =>
    (w.startsWith('ge') && (w.endsWith('t') || w.endsWith('en')) && _istVerbForm(w)) ||
    _verben.contains(w);

// ------------------------------------------------------------ Analyse

/// Zerlegt einen Satz in Wörter (ohne Satzzeichen).
List<String> lumoSatzWoerter(String satz) => RegExp(r"[A-Za-zÄÖÜäöüß][A-Za-zÄÖÜäöüß'-]*|\d+")
    .allMatches(satz)
    .map((m) => m[0]!)
    .toList(growable: false);

LumoSatzAnalyse lumoAnalysiereSatz(String satz) {
  final woerter = lumoSatzWoerter(satz);
  final arten = <LumoWortInfo>[];
  for (var i = 0; i < woerter.length; i++) {
    arten.add(_wortart(woerter, i, arten));
  }
  // Kontext: unbekannt nach Artikel/Adjektiv/Präposition → Nomen.
  for (var i = 0; i < arten.length; i++) {
    final a = arten[i];
    if (a.art == LumoWortart.andere && i > 0) {
      final prev = arten[i - 1].art;
      if (prev == LumoWortart.artikel || prev == LumoWortart.adjektiv ||
          prev == LumoWortart.praeposition ||
          _possessiv.contains(woerter[i - 1].toLowerCase())) {
        arten[i] = LumoWortInfo(a.wort, LumoWortart.nomen,
            sicher: _grossGeschrieben(a.wort));
      }
    }
  }
  final (glieder, sicher, grund) = _satzglieder(satz, woerter, arten);
  return LumoSatzAnalyse(
    woerter: woerter,
    arten: List.unmodifiable(arten),
    glieder: List.unmodifiable(glieder),
    satzgliederSicher: sicher,
    unsicherGrund: grund,
  );
}

bool _grossGeschrieben(String w) =>
    w.isNotEmpty && w[0] != w[0].toLowerCase() && w[0] == w[0].toUpperCase();

LumoWortInfo _wortart(List<String> woerter, int i, List<LumoWortInfo> bisher) {
  final w = woerter[i];
  final l = w.toLowerCase();
  LumoWortInfo s(LumoWortart a, [bool sicher = true]) => LumoWortInfo(w, a, sicher: sicher);
  if (RegExp(r'^\d+$').hasMatch(w)) return s(LumoWortart.zahlwort);
  if (_artikel.contains(l)) return s(LumoWortart.artikel);
  if (_pronomen.contains(l)) return s(LumoWortart.pronomen);
  if (_praeposition.contains(l)) {
    // Verbzusatz am Satzende („läuft weg“, „kommt mit“) zählt zum Verb.
    if (i == woerter.length - 1 && _trennbar.contains(l) && i > 0) {
      return s(LumoWortart.verb);
    }
    return s(LumoWortart.praeposition);
  }
  if (_konjunktion.contains(l) || _nebensatz.contains(l)) return s(LumoWortart.konjunktion);
  if (i == woerter.length - 1 && _trennbar.contains(l) && i > 0) return s(LumoWortart.verb);
  final gross = _grossGeschrieben(w);
  final satzanfang = i == 0;
  final allesKlein = woerter.every((x) => x == x.toLowerCase());
  if (gross && !satzanfang) return s(LumoWortart.nomen);
  if (_adverb.contains(l)) return s(LumoWortart.adverb);
  if (_nomenSuffix.any((x) => l.endsWith(x) && l.length > x.length + 2) && (gross || allesKlein)) {
    return s(LumoWortart.nomen, gross || allesKlein && !_istVerbForm(l));
  }
  final verb = _istVerbForm(l);
  final adj = _istAdjektivForm(l);
  final nomen = _nomen.contains(l);
  if (nomen && (gross || !verb && !adj)) return s(LumoWortart.nomen);
  if (verb && !adj) return s(LumoWortart.verb);
  if (adj && !verb) return s(LumoWortart.adjektiv);
  if (adj && verb) {
    // z. B. „weiß“: „der weiße Hase“ (Wiewort) oder „ich weiß“ (Tunwort).
    final prev = i > 0 ? bisher[i - 1] : null;
    const kopula = {'ist', 'sind', 'bin', 'bist', 'seid', 'war', 'waren', 'wird', 'werden', 'bleibt', 'wirkt', 'sehr', 'ganz', 'so'};
    if (prev?.art == LumoWortart.artikel || prev?.art == LumoWortart.adjektiv ||
        (prev != null && kopula.contains(prev.wort.toLowerCase()))) {
      return s(LumoWortart.adjektiv);
    }
    if (prev != null && _pronomenNom.contains(prev.wort.toLowerCase())) {
      return s(LumoWortart.verb);
    }
    return s(LumoWortart.adjektiv, false);
  }
  if (_adjektivSuffix(l) && !gross) return s(LumoWortart.adjektiv);
  if (satzanfang && gross) {
    // Unbekanntes großes Wort am Satzanfang, danach ein Verb: Name.
    if (woerter.length > 1 && _istVerbForm(woerter[1].toLowerCase())) {
      return s(LumoWortart.nomen);
    }
    return s(LumoWortart.andere, false);
  }
  return s(LumoWortart.andere, false);
}

(List<LumoSatzglied>, bool, String?) _satzglieder(
    String satz, List<String> w, List<LumoWortInfo> arten) {
  final keine = List<LumoSatzglied>.filled(w.length, LumoSatzglied.keins);
  if (w.length < 2) return (keine, false, 'Das ist noch kein ganzer Satz.');
  final t = satz.trim();
  if (t.endsWith('?')) {
    return (keine, false, 'Das ist ein Fragesatz. Sag mir lieber einen Aussagesatz mit Punkt.');
  }
  if (t.contains(',') || w.any((x) => _nebensatz.contains(x.toLowerCase()))) {
    return (keine, false, 'Der Satz hat einen Nebensatz. Nehmen wir zuerst einen kurzen Satz.');
  }
  if (w.where((x) => x.toLowerCase() == 'und' || x.toLowerCase() == 'oder').isNotEmpty) {
    return (keine, false, 'Im Satz stecken zwei Sätze mit „und“. Nehmen wir einen davon.');
  }
  // Finites Verb: erstes Verb nach dem ersten Satzglied.
  var v = -1;
  for (var i = 0; i < arten.length; i++) {
    if (arten[i].art == LumoWortart.verb && arten[i].sicher) {
      v = i;
      break;
    }
  }
  if (v < 0) {
    return (keine, false, 'Ich finde das Tunwort nicht sicher.');
  }
  if (v == 0) {
    return (keine, false,
        'Der Satz beginnt mit dem Tunwort. Das ist ein Befehl oder eine Frage.');
  }
  final g = List<LumoSatzglied>.of(keine);
  g[v] = LumoSatzglied.praedikat;
  // Mehrteiliges Prädikat am Satzende: Partizip, Infinitiv, Verbzusatz.
  final last = w.length - 1;
  if (last > v) {
    final l = w[last].toLowerCase();
    if (arten[last].art == LumoWortart.verb ||
        _istPartizipOderInfinitiv(l) ||
        _trennbar.contains(l)) {
      g[last] = LumoSatzglied.praedikat;
    }
  }
  // Vorfeld = Wörter vor dem Verb.
  final vorfeld = [for (var i = 0; i < v; i++) i];
  final erstes = w[0].toLowerCase();
  final vorfeldNominativ = !_nichtNominativ.contains(erstes) &&
      !_praeposition.contains(erstes) &&
      !_adverb.contains(erstes) &&
      arten[0].art != LumoWortart.adjektiv &&
      _endetMitNominalkern(arten, 0, v);
  if (vorfeldNominativ) {
    final sicher = vorfeld.every((i) => arten[i].sicher);
    for (final i in vorfeld) {
      g[i] = LumoSatzglied.subjekt;
    }
    return (g, sicher, sicher ? null : 'Ein Wort im Satz kenne ich nicht sicher.');
  }
  // Subjekt steht nach dem Verb („Heute spielt Tom Fußball.“).
  final kandidaten = <(int, int)>[];
  var i = v + 1;
  while (i < w.length) {
    if (g[i] == LumoSatzglied.praedikat) {
      i++;
      continue;
    }
    final l = w[i].toLowerCase();
    final start = i;
    if (_praeposition.contains(l)) {
      // Präpositionalgruppe überspringen.
      i = _nominalEnde(arten, i + 1, w.length) + 1;
      continue;
    }
    if (_artikel.contains(l) || _pronomen.contains(l) ||
        arten[i].art == LumoWortart.nomen || arten[i].art == LumoWortart.adjektiv) {
      final ende = (_pronomen.contains(l) && !_possessiv.contains(l)) ||
              (arten[i].art == LumoWortart.nomen)
          ? i
          : _nominalEnde(arten, i + 1, w.length);
      if (!_nichtNominativ.contains(l) &&
          !const {'dem', 'des', 'einem', 'einer', 'eines'}.contains(l)) {
        kandidaten.add((start, ende));
      }
      i = ende + 1;
      continue;
    }
    i++;
  }
  if (kandidaten.isEmpty) {
    return (g, false, 'Ich finde den Satzgegenstand nicht sicher.');
  }
  final (a, b) = kandidaten.first;
  for (var k = a; k <= b; k++) {
    g[k] = LumoSatzglied.subjekt;
  }
  final first = w[a].toLowerCase();
  final eindeutig = kandidaten.length == 1 ||
      _pronomenNom.contains(first) && first != 'sie' && first != 'es' ||
      first == 'der' || first == 'ein' ||
      (_grossGeschrieben(w[a]) && arten[a].art == LumoWortart.nomen && a == b);
  final sicher = eindeutig && arten.every((x) => x.sicher);
  return (g, sicher, sicher ? null : 'Hier könnte man den Satzgegenstand verwechseln.');
}

bool _endetMitNominalkern(List<LumoWortInfo> arten, int von, int bis) {
  if (bis - von == 1) {
    final a = arten[von].art;
    return a == LumoWortart.pronomen || a == LumoWortart.nomen;
  }
  final last = arten[bis - 1].art;
  if (last != LumoWortart.nomen) return false;
  for (var i = von; i < bis - 1; i++) {
    final a = arten[i].art;
    if (a != LumoWortart.artikel && a != LumoWortart.adjektiv &&
        a != LumoWortart.pronomen && a != LumoWortart.adverb &&
        a != LumoWortart.zahlwort && a != LumoWortart.nomen) {
      return false;
    }
  }
  return true;
}

int _nominalEnde(List<LumoWortInfo> arten, int von, int bis) {
  for (var i = von; i < bis; i++) {
    if (arten[i].art == LumoWortart.nomen) return i;
    final a = arten[i].art;
    if (a != LumoWortart.artikel && a != LumoWortart.adjektiv &&
        a != LumoWortart.adverb && a != LumoWortart.pronomen &&
        a != LumoWortart.zahlwort) {
      return i - 1 < von ? von : i - 1;
    }
  }
  return bis - 1;
}

// ------------------------------------------------------------ Merkhilfen

class LumoMerkhilfe {
  const LumoMerkhilfe({
    required this.frage,
    required this.eselsbruecke,
    required this.probe,
    required this.beispiele,
  });

  /// Die Frage, mit der man das Wort findet („Wie ist etwas?“).
  final String frage;
  final String eselsbruecke;

  /// Kurze Probe, die das Kind selbst machen kann.
  final String probe;

  /// Kuratierte Beispielsätze; die markierten Wörter stehen in `*…*`.
  final List<String> beispiele;
}

const lumoWortartMerkhilfen = <LumoWortart, LumoMerkhilfe>{
  LumoWortart.adjektiv: LumoMerkhilfe(
    frage: 'Wie ist etwas?',
    eselsbruecke: 'Das Wiewort sagt, WIE etwas ist. Es passt zwischen „der“ und das Namenwort.',
    probe: 'Steigern: groß, größer, am größten.',
    beispiele: [
      'Der *kleine* Igel schläft.',
      'Die Marillen sind *süß*.',
      'Lumo hat ein *buntes* Heft.',
    ],
  ),
  LumoWortart.nomen: LumoMerkhilfe(
    frage: 'Kann ich der, die oder das davor sagen?',
    eselsbruecke: 'Namenwörter haben einen Namen und einen Begleiter – und sie schreibt man groß.',
    probe: 'Artikelprobe: der Hund, die Katze, das Haus.',
    beispiele: [
      'Der *Hund* bellt im *Garten*.',
      'Die *Oma* backt einen *Kuchen*.',
      'Das *Kind* liest ein *Buch*.',
    ],
  ),
  LumoWortart.verb: LumoMerkhilfe(
    frage: 'Was tut jemand?',
    eselsbruecke: 'Das Tunwort sagt, was passiert. Man kann es mit „ich“ und „du“ sagen.',
    probe: 'Ich-Probe: ich laufe, du läufst, er läuft.',
    beispiele: [
      'Der Bub *läuft* zur Schule.',
      'Die Kinder *singen* ein Lied.',
      'Lumo *rechnet* an der Tafel.',
    ],
  ),
  LumoWortart.artikel: LumoMerkhilfe(
    frage: 'Welches Wort begleitet das Namenwort?',
    eselsbruecke: 'Der, die, das, ein, eine – der Begleiter geht vor dem Namenwort her.',
    probe: 'Steht direkt davor ein Namenwort?',
    beispiele: ['*Der* Hund bellt.', '*Eine* Biene summt.', '*Das* Auto ist rot.'],
  ),
  LumoWortart.pronomen: LumoMerkhilfe(
    frage: 'Welches Wort steht statt dem Namen?',
    eselsbruecke: 'Das Fürwort steht FÜR ein Namenwort: Tom → er, Anna → sie.',
    probe: 'Ersatzprobe: Setz den Namen wieder ein.',
    beispiele: ['*Er* spielt Fußball.', '*Wir* gehen heim.', '*Sie* malt ein Bild.'],
  ),
};

const lumoSatzgliedMerkhilfen = <LumoSatzglied, LumoMerkhilfe>{
  LumoSatzglied.subjekt: LumoMerkhilfe(
    frage: 'Wer oder was tut etwas?',
    eselsbruecke: 'Frag mit dem Tunwort: „Wer oder was bellt?“ – Die Antwort ist das Subjekt.',
    probe: 'Wer-oder-was-Frage stellen.',
    beispiele: [
      '*Der Hund* bellt.',
      '*Meine Schwester* liest ein Buch.',
      'Heute spielt *Tom* Fußball.',
    ],
  ),
  LumoSatzglied.praedikat: LumoMerkhilfe(
    frage: 'Was tut das Subjekt?',
    eselsbruecke: 'Das Prädikat ist das Tunwort. Im Aussagesatz steht es an zweiter Stelle.',
    probe: 'Umstellprobe: Das Prädikat bleibt immer an Platz 2.',
    beispiele: [
      'Der Hund *bellt*.',
      'Die Kinder *spielen* im Hof.',
      'Lisa *ist* müde.',
    ],
  ),
};
