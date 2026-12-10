/// Katalog der Schultests: je Klasse und Fach feste Tests mit festen
/// Themenbereichen und fester Aufgabenzahl.
///
/// Reines Dart. Die Aufgaben selbst kommen aus dem vorhandenen
/// Aufgabenbestand der Klasse (`ExerciseFactory`); hier steht nur, welche
/// Themen in welchem Bereich geprüft werden.
library;

/// Schulfach eines Tests, wie es im Zeugnis heißt.
enum SchoolTestSubject {
  mathematik('Mathematik'),
  deutsch('Deutsch'),
  sachunterricht('Sachunterricht');

  const SchoolTestSubject(this.label);

  final String label;

  static SchoolTestSubject? named(Object? name) {
    for (final subject in values) {
      if (subject.name == name) return subject;
    }
    return null;
  }
}

/// Ein Themenbereich eines Tests.
class SchoolTestArea {
  const SchoolTestArea({
    required this.id,
    required this.title,
    required this.subject,
    required this.units,
    required this.count,
  });

  /// Stabile Kennung (für Speicherung und Verlauf).
  final String id;

  /// Name des Bereichs, wie ihn Kind und Eltern lesen.
  final String title;

  /// Lernbereich im Aufgabenbestand (z. B. „Mathematik“, „Lesen“).
  final String subject;

  /// Themen des Aufgabenbestands, aus denen der Bereich zieht.
  final List<String> units;

  /// Feste Aufgabenzahl des Bereichs.
  final int count;
}

/// Ein Schultest einer Klasse.
class SchoolTestDefinition {
  const SchoolTestDefinition({
    required this.id,
    required this.grade,
    required this.subject,
    required this.title,
    required this.kind,
    required this.description,
    required this.areas,
  });

  /// Stabile Kennung ohne Klasse, z. B. `mathe-lernzielkontrolle`.
  final String id;

  /// Klasse 1–4.
  final int grade;
  final SchoolTestSubject subject;

  /// Titel für Kind und Eltern.
  final String title;

  /// Art des Tests in Schulsprache.
  final String kind;

  /// Ein Satz: Was wird geprüft?
  final String description;
  final List<SchoolTestArea> areas;

  /// Feste Aufgabenzahl.
  int get total => areas.fold(0, (sum, area) => sum + area.count);

  /// Ein Punkt je Aufgabe.
  int get maxPoints => total;

  /// Grobe Dauer: etwa eine Minute je Aufgabe, auf fünf Minuten gerundet.
  int get minutes => ((total + 4) ~/ 5) * 5;

  /// Kennung mit Klasse, eindeutig im ganzen Katalog.
  String get key => 'k$grade-$id';
}

/// Alle Schultests.
abstract final class SchoolTestCatalog {
  /// Tests der [grade]. Klasse (1–4), in der Reihenfolge der Anzeige.
  static List<SchoolTestDefinition> forGrade(int grade) {
    final g = grade.clamp(1, 4).toInt();
    return List.unmodifiable(<SchoolTestDefinition>[
      _mathCheck(g),
      _mathArithmetic(g),
      _mathStories(g),
      _germanCheck(g),
      _reading(g),
      _spelling(g),
      _grammar(g),
      _science(g),
    ]);
  }

  static List<SchoolTestDefinition> get all => List.unmodifiable([
        for (var grade = 1; grade <= 4; grade++) ...forGrade(grade),
      ]);

  static SchoolTestDefinition? byKey(String key) {
    for (final test in all) {
      if (test.key == key) return test;
    }
    return null;
  }

  // ------------------------------------------------------------ Mathematik

  static const _mathNumbers = <int, List<String>>{
    1: ['Mengenvergleich', 'Zahl in Worten', 'Zahlenstrahl', 'Größer, kleiner, gleich'],
    2: ['Zehner und Einer', 'Gerade und ungerade', 'Größer, kleiner, gleich'],
    3: ['Größer, kleiner, gleich', 'Verdoppeln und Halbieren', 'Brüche Vorbereitung'],
    4: ['Vergleichen', 'Zahlenraum bis 1 Million', 'Dezimalzahlen'],
  };

  static const _mathPlusMinus = <int, List<String>>{
    1: ['Plus bis 10', 'Minus bis 10', 'Plus bis 20', 'Minus bis 20'],
    2: ['Plus bis 20', 'Minus bis 20', 'Plus bis 100', 'Minus bis 100'],
    3: ['Plus bis 1000', 'Minus bis 1000', 'Schriftliche Addition', 'Schriftliche Subtraktion'],
    4: ['Plus bis 10000', 'Minus bis 10000'],
  };

  static const _mathTimes = <int, List<String>>{
    2: ['Einmaleins Vorbereitung', 'Einmaleins', 'Verdoppeln und Halbieren'],
    3: ['Einmaleins', 'Division einstellig'],
    4: ['Schriftliche Multiplikation', 'Schriftliche Division'],
  };

  static const _mathSizes = <int, List<String>>{
    1: ['Geld', 'Marktstand', 'Zeit'],
    2: ['Geld wechseln', 'Uhr-Abenteuer', 'Längen', 'Zeit'],
    3: ['Geld bis 100 Euro', 'Massen Kilogramm und Gramm', 'Längen', 'Uhr-Abenteuer'],
    4: ['Zeit Minuten und Stunden', 'Hohlmaße Liter und Milliliter', 'Massen Kilogramm und Gramm'],
  };

  static const _mathShapes = <int, List<String>>{
    1: ['Geometrie Formen', 'Symmetrie'],
    2: ['Geometrie Formen', 'Symmetrie'],
    3: ['Umfang', 'Geometrie Formen', 'Symmetrie'],
    4: ['Flächeninhalt', 'Symmetrieachsen', 'Umfang'],
  };

  static const _mathStoryUnits = <int, List<String>>{
    1: ['Textaufgaben', 'Rechengeschichten', 'Platzhalter-Rätsel', 'Zahlenrätsel'],
    2: ['Textaufgaben', 'Rechengeschichten', 'Zahlenrätsel', 'Platzhalter-Rätsel'],
    3: ['Sachaufgaben zwei Schritte', 'Rechengeschichten', 'Zahlenrätsel'],
    4: ['Sachaufgaben drei Schritte', 'Diagramme lesen', 'Mittelwert'],
  };

  static const _mathFractions = ['Bruchrechnen einfach', 'Brüche erweitern'];

  static SchoolTestArea _math(String id, String title, List<String> units, int count) =>
      SchoolTestArea(
          id: id, title: title, subject: 'Mathematik', units: units, count: count);

  static SchoolTestDefinition _mathCheck(int g) => SchoolTestDefinition(
        id: 'mathe-lernzielkontrolle',
        grade: g,
        subject: SchoolTestSubject.mathematik,
        title: 'Mathematik',
        kind: 'Lernzielkontrolle',
        description: 'Zahlen, Rechnen, Größen, Formen und Sachaufgaben.',
        areas: switch (g) {
          1 => [
              _math('zahlen', 'Zahlen verstehen', _mathNumbers[1]!, 3),
              _math('plusminus', 'Plus und Minus', _mathPlusMinus[1]!, 5),
              _math('groessen', 'Geld und Zeit', _mathSizes[1]!, 2),
              _math('formen', 'Formen', _mathShapes[1]!, 2),
              _math('sachaufgaben', 'Sachaufgaben', _mathStoryUnits[1]!, 3),
            ],
          2 => [
              _math('zahlen', 'Zahlen verstehen', _mathNumbers[2]!, 2),
              _math('plusminus', 'Plus und Minus', _mathPlusMinus[2]!, 4),
              _math('malgeteilt', 'Einmaleins', _mathTimes[2]!, 3),
              _math('groessen', 'Geld, Zeit und Längen', _mathSizes[2]!, 2),
              _math('formen', 'Formen', _mathShapes[2]!, 2),
              _math('sachaufgaben', 'Sachaufgaben', _mathStoryUnits[2]!, 2),
            ],
          3 => [
              _math('zahlen', 'Zahlen verstehen', _mathNumbers[3]!, 2),
              _math('plusminus', 'Plus und Minus', _mathPlusMinus[3]!, 4),
              _math('malgeteilt', 'Mal und Geteilt', _mathTimes[3]!, 3),
              _math('groessen', 'Geld, Zeit und Größen', _mathSizes[3]!, 2),
              _math('formen', 'Formen und Umfang', _mathShapes[3]!, 2),
              _math('sachaufgaben', 'Sachaufgaben', _mathStoryUnits[3]!, 2),
            ],
          _ => [
              _math('zahlen', 'Große Zahlen und Kommazahlen', _mathNumbers[4]!, 3),
              _math('plusminus', 'Plus und Minus', _mathPlusMinus[4]!, 2),
              _math('malgeteilt', 'Schriftlich mal und geteilt', _mathTimes[4]!, 2),
              _math('brueche', 'Brüche', _mathFractions, 2),
              _math('groessen', 'Zeit und Größen', _mathSizes[4]!, 2),
              _math('formen', 'Fläche und Symmetrie', _mathShapes[4]!, 2),
              _math('sachaufgaben', 'Sachaufgaben', _mathStoryUnits[4]!, 2),
            ],
        },
      );

  static SchoolTestDefinition _mathArithmetic(int g) => SchoolTestDefinition(
        id: 'mathe-rechnen',
        grade: g,
        subject: SchoolTestSubject.mathematik,
        title: 'Rechnen',
        kind: 'Rechentest',
        description: 'Nur Rechnungen – so sicher rechnest du schon.',
        areas: switch (g) {
          1 => [
              _math('plus', 'Plus', const ['Plus bis 10', 'Plus bis 20'], 5),
              _math('minus', 'Minus', const ['Minus bis 10', 'Minus bis 20'], 5),
            ],
          2 => [
              _math('plus', 'Plus', const ['Plus bis 20', 'Plus bis 100'], 4),
              _math('minus', 'Minus', const ['Minus bis 20', 'Minus bis 100'], 4),
              _math('malgeteilt', 'Einmaleins', _mathTimes[2]!, 4),
            ],
          3 => [
              _math('plus', 'Plus', const ['Plus bis 1000', 'Schriftliche Addition'], 3),
              _math('minus', 'Minus', const ['Minus bis 1000', 'Schriftliche Subtraktion'], 3),
              _math('mal', 'Mal', const ['Einmaleins'], 3),
              _math('geteilt', 'Geteilt', const ['Division einstellig'], 3),
            ],
          _ => [
              _math('plus', 'Plus', const ['Plus bis 10000'], 3),
              _math('minus', 'Minus', const ['Minus bis 10000'], 3),
              _math('mal', 'Schriftlich mal', const ['Schriftliche Multiplikation'], 3),
              _math('geteilt', 'Schriftlich geteilt', const ['Schriftliche Division'], 3),
            ],
        },
      );

  static SchoolTestDefinition _mathStories(int g) => SchoolTestDefinition(
        id: 'mathe-sachrechnen',
        grade: g,
        subject: SchoolTestSubject.mathematik,
        title: 'Sachrechnen und Größen',
        kind: 'Sachrechentest',
        description: 'Rechengeschichten lesen, verstehen und lösen.',
        areas: [
          _math('sachaufgaben', 'Sachaufgaben', _mathStoryUnits[g]!, 6),
          _math(
              'groessen',
              switch (g) {
                1 => 'Geld und Zeit',
                2 => 'Geld, Zeit und Längen',
                3 => 'Geld, Zeit und Größen',
                _ => 'Zeit und Größen',
              },
              _mathSizes[g]!,
              4),
        ],
      );

  // --------------------------------------------------------------- Deutsch

  static const _spellingAll = [
    'Haeufige Woerter', 'Gross und klein', 'Doppelmitlaut', 'Dehnungen',
    'Satzzeichen', 'Wortende', 'St oder Sp',
  ];

  static const _grammarUnits = <int, List<(String, String, List<String>, int)>>{
    1: [
      ('laute', 'Laute und Buchstaben', ['Buchstaben-Lautierung', 'Anfangslaute', 'Endlaute'], 4),
      ('silben', 'Silben und Reime', ['Silben', 'Reime', 'Silbenrätsel'], 3),
      ('begleiter', 'Wörter und Begleiter', ['Artikel', 'Begleiter-Rätsel', 'Wortdetektiv'], 3),
      ('saetze', 'Erste Sätze', ['Erste Sätze', 'Gegenteil-Geschichten'], 2),
    ],
    2: [
      ('wortarten', 'Wortarten', ['Namenwoerter', 'Tunwoerter', 'Wiewoerter', 'Wortarten-Jagd'], 4),
      ('mehrzahl', 'Einzahl, Mehrzahl und Verkleinerung', ['Einzahl und Mehrzahl', 'Verkleinerungsform'], 3),
      ('wortschatz', 'Wortschatz', ['Wortfamilien', 'Gegenteile', 'Oberbegriffe', 'Wörter zusammensetzen'], 3),
      ('saetze', 'Sätze bauen', ['Satzbaustelle', 'Artikel'], 2),
    ],
    3: [
      ('wortarten', 'Wortarten', ['Wortarten'], 3),
      ('zeitformen', 'Zeitformen und Verben', ['Zeitformen', 'Verbformen'], 3),
      ('faelle', 'Fälle und Steigerung', ['Wer-Fall und Wen-Fall', 'Steigerung'], 3),
      ('woerter', 'Wortschatz und Schreibung', ['Synonyme', 'Großschreibung', 'ie oder i'], 3),
    ],
    4: [
      ('satzglieder', 'Satzglieder und Fälle', ['Satzglieder', 'Die 4 Fälle'], 4),
      ('zeitformen', 'Zeitformen', ['Vorvergangenheit', 'Zeitformen'], 2),
      ('rede', 'Wörtliche Rede und Beistriche', ['Direkte Rede', 'Kommas in Aufzählungen'], 3),
      ('woerter', 'Wörter genau verwenden', ['Zusammensetzungen', 'dass oder das', 'Umstandswörter'], 3),
    ],
  };

  static List<SchoolTestArea> _readingAreas(int g, {required bool short}) {
    SchoolTestArea area(String id, String title, List<String> units, int count) =>
        SchoolTestArea(id: id, title: title, subject: 'Lesen', units: units, count: count);
    if (short) {
      return [
        area(
            'lesen',
            'Lesen und verstehen',
            g <= 2
                ? const ['Woerter lesen', 'Sätze lesen', 'Lesesinn']
                : const ['Sätze lesen', 'Lesesinn', 'Reihenfolge'],
            5),
      ];
    }
    return g <= 2
        ? [
            area('woerter', 'Wörter lesen', const ['Woerter lesen', 'Bild und Wort'], 3),
            area('saetze', 'Sätze lesen', const ['Sätze lesen'], 3),
            area('sinn', 'Den Sinn verstehen', const ['Lesesinn'], 2),
            area('reihenfolge', 'Reihenfolge erkennen', const ['Reihenfolge'], 2),
          ]
        : [
            area('saetze', 'Texte genau lesen', const ['Sätze lesen'], 4),
            area('sinn', 'Den Sinn verstehen', const ['Lesesinn'], 4),
            area('reihenfolge', 'Reihenfolge erkennen', const ['Reihenfolge'], 2),
          ];
  }

  static List<SchoolTestArea> _spellingAreas({required bool short}) {
    SchoolTestArea area(String id, String title, List<String> units, int count) =>
        SchoolTestArea(
            id: id, title: title, subject: 'Rechtschreibung', units: units, count: count);
    if (short) return [area('rechtschreiben', 'Rechtschreiben', _spellingAll, 5)];
    return [
      area('grossklein', 'Groß und klein', const ['Gross und klein'], 2),
      area('mitlaute', 'Doppelte Mitlaute', const ['Doppelmitlaut'], 2),
      area('dehnung', 'Lange Laute', const ['Dehnungen'], 2),
      area('wortende', 'Wortanfang und Wortende', const ['Wortende', 'St oder Sp'], 2),
      area('haeufig', 'Häufige Wörter', const ['Haeufige Woerter'], 2),
      area('satzzeichen', 'Satzzeichen', const ['Satzzeichen'], 2),
    ];
  }

  static List<SchoolTestArea> _grammarAreas(int g, {required bool short}) {
    final parts = _grammarUnits[g]!;
    if (short) {
      return [
        SchoolTestArea(
          id: 'sprache',
          title: 'Sprache untersuchen',
          subject: 'Deutsch',
          units: [for (final part in parts) ...part.$3],
          count: 5,
        ),
      ];
    }
    return [
      for (final part in parts)
        SchoolTestArea(
            id: part.$1, title: part.$2, subject: 'Deutsch', units: part.$3, count: part.$4),
    ];
  }

  static SchoolTestDefinition _germanCheck(int g) => SchoolTestDefinition(
        id: 'deutsch-lernzielkontrolle',
        grade: g,
        subject: SchoolTestSubject.deutsch,
        title: 'Deutsch',
        kind: 'Lernzielkontrolle',
        description: 'Lesen, Rechtschreiben und Sprache untersuchen.',
        areas: [
          ..._readingAreas(g, short: true),
          ..._spellingAreas(short: true),
          ..._grammarAreas(g, short: true),
        ],
      );

  static SchoolTestDefinition _reading(int g) => SchoolTestDefinition(
        id: 'deutsch-lesen',
        grade: g,
        subject: SchoolTestSubject.deutsch,
        title: 'Lesen',
        kind: 'Lesetest',
        description: 'Leise lesen und zeigen, was du verstanden hast.',
        areas: _readingAreas(g, short: false),
      );

  static SchoolTestDefinition _spelling(int g) => SchoolTestDefinition(
        id: 'deutsch-rechtschreiben',
        grade: g,
        subject: SchoolTestSubject.deutsch,
        title: 'Rechtschreiben',
        kind: 'Rechtschreibtest',
        description: 'Die richtige Schreibweise finden.',
        areas: _spellingAreas(short: false),
      );

  static SchoolTestDefinition _grammar(int g) => SchoolTestDefinition(
        id: 'deutsch-sprachbetrachtung',
        grade: g,
        subject: SchoolTestSubject.deutsch,
        title: 'Sprachbetrachtung',
        kind: 'Sprachtest',
        description: 'Wörter und Sätze untersuchen.',
        areas: _grammarAreas(g, short: false),
      );

  // --------------------------------------------------------- Sachunterricht

  static SchoolTestDefinition _science(int g) {
    SchoolTestArea area(String id, String title, List<String> units, int count) =>
        SchoolTestArea(
            id: id, title: title, subject: 'Sachunterricht', units: units, count: count);
    return SchoolTestDefinition(
      id: 'sachunterricht-test',
      grade: g,
      subject: SchoolTestSubject.sachunterricht,
      title: 'Sachunterricht',
      kind: 'Sachunterricht-Test',
      description: 'Natur, Menschen, Zeit und unsere Welt.',
      areas: switch (g) {
        1 => [
            area('natur', 'Tiere, Pflanzen und Wetter',
                const ['Tiere', 'Pflanzen', 'Wetter', 'Jahreszeiten', 'Tag und Nacht'], 4),
            area('gemeinschaft', 'Ich und die anderen',
                const ['Körper', 'Familie und Gemeinschaft', 'Verkehr'], 4),
            area('zeit', 'Zeit und Kalender',
                const ['Zeit und Kalender', 'Monate und Wochentage'], 4),
          ],
        2 => [
            area('natur', 'Tiere, Pflanzen und Wetter',
                const ['Tiere', 'Pflanzen', 'Wetter', 'Jahreszeiten'], 4),
            area('gemeinschaft', 'Menschen und Berufe',
                const ['Körper', 'Familie und Gemeinschaft', 'Berufe', 'Verkehr'], 4),
            area('zeit', 'Zeit und Kalender',
                const ['Zeit und Kalender', 'Monate und Wochentage'], 4),
          ],
        3 => [
            area('natur', 'Natur und Wasser',
                const ['Tiere', 'Pflanzen', 'Wetter', 'Wasserkreislauf'], 4),
            area('gesundheit', 'Körper und Ernährung',
                const ['Körper', 'Ernährung', 'Berufe', 'Verkehr'], 4),
            area('oesterreich', 'Österreich',
                const ['Bundesländer Österreichs', 'Österreich-Reise'], 4),
          ],
        _ => [
            area('natur', 'Natur und Technik', const ['Ökosysteme', 'Stromkreise'], 4),
            area('raum', 'Österreich und die Welt',
                const ['Geografie Österreich', 'Kontinente und Ozeane'], 4),
            area('zeit', 'Geschichte', const ['Geschichte'], 2),
            area('daten', 'Diagramme lesen', const ['Diagramme lesen'], 2),
          ],
      },
    );
  }
}
