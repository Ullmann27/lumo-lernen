import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/tests/school/school_grade.dart';

SchoolMark _mark(int points, int max) =>
    SchoolGradeKey.markFor(points: points, maxPoints: max);

void main() {
  test('Fünf Noten in Ziffer und Wort wie in der LBVO § 14 Abs. 1', () {
    expect([for (final mark in SchoolMark.values) mark.number], [1, 2, 3, 4, 5]);
    expect([for (final mark in SchoolMark.values) mark.label], [
      'Sehr gut',
      'Gut',
      'Befriedigend',
      'Genügend',
      'Nicht genügend',
    ]);
    expect(SchoolMark.fromNumber(3), SchoolMark.befriedigend);
    expect(SchoolMark.fromNumber(0), isNull);
    expect(SchoolMark.fromNumber(6), isNull);
    expect(SchoolMark.fromNumber('1'), isNull);
  });

  test('Notengrenzen: 0 %, 49/50 %, 64/65 %, 79/80 %, 89/90 %, 100 %', () {
    expect(_mark(0, 100), SchoolMark.nichtGenuegend);
    expect(_mark(49, 100), SchoolMark.nichtGenuegend);
    expect(_mark(50, 100), SchoolMark.genuegend);
    expect(_mark(64, 100), SchoolMark.genuegend);
    expect(_mark(65, 100), SchoolMark.befriedigend);
    expect(_mark(79, 100), SchoolMark.befriedigend);
    expect(_mark(80, 100), SchoolMark.gut);
    expect(_mark(89, 100), SchoolMark.gut);
    expect(_mark(90, 100), SchoolMark.sehrGut);
    expect(_mark(100, 100), SchoolMark.sehrGut);
  });

  test('Grenzen halten auch bei den echten Aufgabenzahlen der Tests', () {
    // 10 Aufgaben: 9 = 90 %, 8 = 80 %, 7 = 70 %, 5 = 50 %, 4 = 40 %.
    expect([for (var p = 0; p <= 10; p++) _mark(p, 10).number],
        [5, 5, 5, 5, 5, 4, 4, 3, 2, 1, 1]);
    // 12 Aufgaben: 11 = 91,6 %, 10 = 83,3 %, 8 = 66,6 %, 7 = 58,3 %, 6 = 50 %.
    expect([for (var p = 0; p <= 12; p++) _mark(p, 12).number],
        [5, 5, 5, 5, 5, 5, 4, 4, 3, 3, 2, 1, 1]);
    // 15 Aufgaben: 14 = 93,3 %, 13 = 86,6 %, 12 = 80 %, 10 = 66,6 %,
    // 9 = 60 %, 8 = 53,3 %, 7 = 46,6 %.
    expect([for (var p = 0; p <= 15; p++) _mark(p, 15).number],
        [5, 5, 5, 5, 5, 5, 5, 5, 4, 4, 3, 3, 2, 2, 1, 1]);
  });

  test('Knapp unter einer Grenze wird nie aufgerundet', () {
    // 899 von 1000 sind 89,9 %: Gut, nicht Sehr gut.
    expect(_mark(899, 1000), SchoolMark.gut);
    expect(_mark(900, 1000), SchoolMark.sehrGut);
    expect(_mark(499, 1000), SchoolMark.nichtGenuegend);
    expect(_mark(500, 1000), SchoolMark.genuegend);
    expect(SchoolGradeKey.percentOf(points: 899, maxPoints: 1000), 89);
    expect(SchoolGradeKey.percentOf(points: 14, maxPoints: 15), 93);
  });

  test('Ungültige Eingaben: Punkte werden begrenzt, null Aufgaben abgelehnt', () {
    expect(_mark(-3, 10), SchoolMark.nichtGenuegend);
    expect(_mark(99, 10), SchoolMark.sehrGut);
    expect(() => _mark(0, 0), throwsArgumentError);
    expect(SchoolGradeKey.percentOf(points: 3, maxPoints: 0), 0);
  });

  test('Mindestpunkte je Note passen zur Vergabe', () {
    for (final max in [10, 12, 15, 20, 37]) {
      for (final step in SchoolGradeKey.steps) {
        final min = SchoolGradeKey.minPointsFor(step.mark, max);
        expect(_mark(min, max).number, lessThanOrEqualTo(step.mark.number));
        if (min > 0) {
          expect(_mark(min - 1, max).number, greaterThan(step.mark.number),
              reason: '$max Aufgaben, ${step.mark.label}');
        }
      }
    }
  });

  test('Der Schlüssel ist dokumentiert und ehrlich eingeordnet', () {
    expect([for (final step in SchoolGradeKey.steps) step.minPercent],
        [90, 80, 65, 50, 0]);
    expect(SchoolGradeKey.id, isNotEmpty);
    expect(SchoolGradeKey.parentNotice, contains('Orientierungsnote'));
    expect(SchoolGradeKey.parentNotice,
        contains('keine schulische Leistungsbeurteilung'));
    // Die App behauptet keinen gesetzlichen Prozentschlüssel.
    expect(SchoolGradeKey.parentNotice, isNot(contains('gesetzlich')));
    expect(SchoolGradeKey.parentNotice, isNot(contains('LBVO')));
  });
}
