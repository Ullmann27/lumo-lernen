/// Österreichische Schulnoten für die Schultests der App.
///
/// Reines Dart ohne Flutter: Notengrenzen, Speicherung und Rückmeldung
/// lassen sich ohne Oberfläche prüfen.
library;

/// Die fünf Beurteilungsstufen (Noten) nach § 14 Abs. 1 der
/// Leistungsbeurteilungsverordnung (LBVO): Sehr gut (1), Gut (2),
/// Befriedigend (3), Genügend (4), Nicht genügend (5).
///
/// Die Verordnung beschreibt die Stufen inhaltlich (wie weit die
/// Anforderungen erfüllt sind). Sie schreibt keinen Prozent- oder
/// Punkteschlüssel vor. Den Schlüssel der App legt [SchoolGradeKey] fest.
enum SchoolMark {
  sehrGut(1, 'Sehr gut'),
  gut(2, 'Gut'),
  befriedigend(3, 'Befriedigend'),
  genuegend(4, 'Genügend'),
  nichtGenuegend(5, 'Nicht genügend');

  const SchoolMark(this.number, this.label);

  /// Notenziffer 1–5.
  final int number;

  /// Note in Worten.
  final String label;

  static SchoolMark? fromNumber(Object? number) {
    for (final mark in values) {
      if (mark.number == number) return mark;
    }
    return null;
  }
}

/// Eine Stufe des Punkteschlüssels: Ab [minPercent] Prozent der erreichbaren
/// Punkte gilt [mark].
class SchoolGradeStep {
  const SchoolGradeStep(this.mark, this.minPercent);

  final SchoolMark mark;
  final int minPercent;
}

/// Punkteschlüssel der Lumo-Schultests.
///
/// Das ist eine Festlegung dieser App und keine Rechtsvorschrift: ein an
/// Schulen verbreiteter Schlüssel (ab 90 % Sehr gut, ab 80 % Gut, ab 65 %
/// Befriedigend, ab 50 % Genügend, darunter Nicht genügend). Lehrerinnen und
/// Lehrer legen ihren Schlüssel selbst fest und beurteilen nach der LBVO die
/// gesamte Leistung. Die App nennt ihr Ergebnis deshalb „Orientierungsnote“.
abstract final class SchoolGradeKey {
  /// Kennung des Schlüssels; wird mit jedem Ergebnis gespeichert, damit eine
  /// spätere Änderung alte Noten nicht stillschweigend umdeutet.
  static const String id = 'lumo-orientierung-90-80-65-50';

  static const int percentSehrGut = 90;
  static const int percentGut = 80;
  static const int percentBefriedigend = 65;
  static const int percentGenuegend = 50;

  /// Stufen von der besten zur schwächsten Note.
  static const List<SchoolGradeStep> steps = <SchoolGradeStep>[
    SchoolGradeStep(SchoolMark.sehrGut, percentSehrGut),
    SchoolGradeStep(SchoolMark.gut, percentGut),
    SchoolGradeStep(SchoolMark.befriedigend, percentBefriedigend),
    SchoolGradeStep(SchoolMark.genuegend, percentGenuegend),
    SchoolGradeStep(SchoolMark.nichtGenuegend, 0),
  ];

  /// Ehrliche Einordnung für Eltern.
  static const String parentNotice =
      'Orientierungsnote nach einem üblichen Punkteschlüssel '
      '(ab 90 % Sehr gut, ab 80 % Gut, ab 65 % Befriedigend, '
      'ab 50 % Genügend). Das ist keine schulische Leistungsbeurteilung: '
      'In der Schule beurteilt die Lehrerin oder der Lehrer die gesamte '
      'Leistung und legt den Schlüssel selbst fest.';

  /// Note für [points] von [maxPoints].
  ///
  /// Gerechnet wird mit ganzen Zahlen, damit die Grenzen exakt halten:
  /// 9 von 10 Punkten sind genau 90 % und damit „Sehr gut“.
  static SchoolMark markFor({required int points, required int maxPoints}) {
    if (maxPoints <= 0) {
      throw ArgumentError.value(maxPoints, 'maxPoints', 'Must be positive');
    }
    final earned = points.clamp(0, maxPoints);
    for (final step in steps) {
      if (earned * 100 >= step.minPercent * maxPoints) return step.mark;
    }
    return SchoolMark.nichtGenuegend;
  }

  /// Kleinste Punktezahl, mit der [mark] bei [maxPoints] erreicht wird.
  static int minPointsFor(SchoolMark mark, int maxPoints) {
    final percent = steps.firstWhere((step) => step.mark == mark).minPercent;
    return (percent * maxPoints + 99) ~/ 100;
  }

  /// Anteil in ganzen Prozent, abgerundet (59,9 % bleibt 59 %).
  static int percentOf({required int points, required int maxPoints}) =>
      maxPoints <= 0 ? 0 : points.clamp(0, maxPoints) * 100 ~/ maxPoints;
}
