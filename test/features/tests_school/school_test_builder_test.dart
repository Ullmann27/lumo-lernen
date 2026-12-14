import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';
import 'package:lumo_lernen/features/tests/school/school_test_builder.dart';
import 'package:lumo_lernen/features/tests/school/school_test_catalog.dart';

void main() {
  test('Jede Klasse hat Tests in Mathematik, Deutsch und Sachunterricht', () {
    for (var grade = 1; grade <= 4; grade++) {
      final tests = SchoolTestCatalog.forGrade(grade);
      expect(tests.length, 8);
      expect({for (final test in tests) test.subject},
          SchoolTestSubject.values.toSet());
      expect({for (final test in tests) test.key}.length, tests.length);
      for (final test in tests) {
        expect(test.grade, grade);
        expect(test.total, inInclusiveRange(10, 15), reason: test.key);
        expect(test.areas.length, greaterThanOrEqualTo(2), reason: test.key);
        expect({for (final area in test.areas) area.id}.length,
            test.areas.length,
            reason: 'Bereiche in ${test.key} sind eindeutig');
        expect(SchoolTestCatalog.byKey(test.key), isNotNull);
      }
    }
    expect(SchoolTestCatalog.all.length, 32);
    expect(SchoolTestCatalog.byKey('k9-nichts'), isNull);
  });

  test('Jedes Thema des Katalogs gibt es im Aufgabenbestand der Klasse', () {
    for (final test in SchoolTestCatalog.all) {
      for (final area in test.areas) {
        final offered =
            Curriculum.unitsForGrade(area.subject, test.grade).toSet();
        for (final unit in area.units) {
          expect(offered, contains(unit),
              reason: '${test.key}/${area.id}: $unit');
        }
      }
    }
  });

  test('Feste Aufgabenzahl, gemischte Themen, nur prüfbare Aufgaben', () {
    const builder = SchoolTestBuilder();
    for (final test in SchoolTestCatalog.all) {
      for (final seed in [1, 2, 3, 77, 2026]) {
        final paper = builder.build(test, seed: seed);
        expect(paper.items.length, test.total, reason: '${test.key} #$seed');
        for (final area in test.areas) {
          final items = paper.items.where((item) => item.area.id == area.id);
          expect(items.length, area.count, reason: '${test.key}/${area.id}');
          for (final item in items) {
            expect(area.units, contains(item.task.unit));
            expect(item.task.grade, test.grade);
            expect(item.task.subject, area.subject);
            expect(SchoolTestBuilder.usable(item.task), isTrue,
                reason: '${test.key}: ${item.task.prompt}');
            expect(item.question, isNotEmpty);
          }
          if (area.units.length > 1 && area.count > 1) {
            expect({for (final item in items) item.task.unit}.length,
                greaterThan(1),
                reason: '${test.key}/${area.id} mischt seine Themen');
          }
        }
        final prompts = [
          for (final item in paper.items)
            '${item.task.prompt}|${item.task.answer}',
        ];
        expect(prompts.toSet().length, prompts.length,
            reason: '${test.key} #$seed stellt keine Aufgabe doppelt');
      }
    }
  });

  test('Gleicher Startwert ergibt denselben Test', () {
    const builder = SchoolTestBuilder();
    final test = SchoolTestCatalog.forGrade(2).first;
    final a = builder.build(test, seed: 5);
    final b = builder.build(test, seed: 5);
    final c = builder.build(test, seed: 6);
    List<String> prompts(SchoolTestPaper paper) =>
        [for (final item in paper.items) item.task.prompt];
    expect(prompts(a), prompts(b));
    expect(prompts(a), isNot(prompts(c)));
  });

  test('Aufgaben, die ein eigenes Bild brauchen, kommen nicht in den Test', () {
    LumoTask task({
      String visual = 'auto',
      List<String> choices = const ['1', '2', '3'],
      String answer = '2',
      bool handwriting = false,
    }) =>
        LumoTask(
          id: 't',
          grade: 2,
          subject: 'Mathematik',
          unit: 'Uhrzeit',
          prompt: 'Wie spät ist es?',
          choices: choices,
          answer: answer,
          explanation: '',
          visual: visual,
          handwriting: handwriting,
        );
    expect(SchoolTestBuilder.usable(task()), isTrue);
    expect(SchoolTestBuilder.usable(task(visual: 'clock')), isFalse);
    expect(SchoolTestBuilder.usable(task(visual: 'shape_trace')), isFalse);
    expect(SchoolTestBuilder.usable(task(visual: 'data_chart_transfer')), isFalse);
    expect(SchoolTestBuilder.usable(task(handwriting: true)), isFalse);
    expect(SchoolTestBuilder.usable(task(choices: const [])), isFalse);
    expect(SchoolTestBuilder.usable(task(answer: '9')), isFalse,
        reason: 'die richtige Antwort muss unter den Karten sein');
    expect(SchoolTestBuilder.usable(task(choices: const ['2', '2', '3'])), isFalse);
  });

  test('Lesetext und Frage werden getrennt', () {
    const area = SchoolTestArea(
        id: 'a', title: 'A', subject: 'Lesen', units: ['Lesesinn'], count: 1);
    SchoolTestItem item(String prompt) => SchoolTestItem(
        area: area,
        task: LumoTask(
            id: 't',
            grade: 1,
            subject: 'Lesen',
            unit: 'Lesesinn',
            prompt: prompt,
            choices: const ['a', 'b'],
            answer: 'a',
            explanation: ''));
    final reading = item('Lea hat Farbe an den Händen.\nWas hat Lea gemacht?');
    expect(reading.passage, 'Lea hat Farbe an den Händen.');
    expect(reading.question, 'Was hat Lea gemacht?');
    final plain = item('4 + 4 = ?');
    expect(plain.passage, isEmpty);
    expect(plain.question, '4 + 4 = ?');
  });
}
