import 'dart:convert';

import '../../lib/core/school_exercise_generator.dart';
import '../../lib/features/learning/lab/learning_workshop_catalog.dart';
import '../../lib/features/learning/lab/learning_workshop_model_definitions.dart';

/// Executes the actual catalog and science answer checks. Catalog coverage is
/// intentionally not described as official curriculum or learning mastery.
Map<String, Object> runScienceWorkshopChecks() {
  var checks = 0;
  void check(bool passed, String label) {
    checks++;
    if (!passed) throw StateError(label);
  }

  final additions = WorkshopCatalog.guides
      .where((guide) => guide.id.contains('-science-'))
      .toList();
  check(additions.length == 34, '34 newly authored science guides');
  check(WorkshopCatalog.guides.length == 238, '238 registered guide records');
  check(WorkshopCatalog.guides.map((guide) => guide.id).toSet().length == 238,
      'unique guide identifiers');
  var combinations = 0;
  var scienceCombinations = 0;
  final perGrade = <int>[];
  final perSubject = <String, int>{};
  final combinationsSeen = <String>{};
  for (var grade = 1; grade <= 4; grade++) {
    var gradeCount = 0;
    for (final subject in Curriculum.exerciseSubjectsForGrade(grade)) {
      for (final unit
          in Curriculum.unitsForGrade(subject, grade, currentGradeOnly: true)) {
        final matching = WorkshopCatalog.guides.where((guide) =>
            guide.grade == grade &&
            guide.subject == subject &&
            guide.unit == unit);
        check(matching.length == 1, 'one guide for $grade/$subject/$unit');
        final guide = matching.single;
        final key = '$grade|$subject|$unit';
        check(combinationsSeen.add(key), 'unique catalog combination');
        for (var enrolledGrade = 1; enrolledGrade <= 4; enrolledGrade++) {
          final entries =
              WorkshopCatalog.forGrade(grade, enrolledGrade: enrolledGrade);
          check(entries.where((entry) => entry.id == guide.id).length == 1,
              '${guide.id}: accessible at enrolled grade $enrolledGrade');
          check(
              entries
                      .where((entry) =>
                          entry.id == 'practice-$grade-$subject-$unit')
                      .length ==
                  1,
              '${guide.id}: original exact practice entry retained');
        }
        combinations++;
        gradeCount++;
        perSubject[subject] = (perSubject[subject] ?? 0) + 1;
        if (subject == 'Sachunterricht') scienceCombinations++;
      }
    }
    perGrade.add(gradeCount);
    check(gradeCount == const [70, 59, 56, 53][grade - 1],
        'actual catalog total for grade $grade');
  }
  check(combinations == 238, 'complete existing catalog coverage');
  check(scienceCombinations == 38, '38 existing science combinations');
  for (final guide in WorkshopCatalog.guides) {
    check(
        combinationsSeen
            .contains('${guide.grade}|${guide.subject}|${guide.unit}'),
        '${guide.id}: no invented or unreachable topic');
  }

  final baseline = WorkshopCatalog.guides.where((guide) =>
      !guide.id.contains('-language-') &&
      !guide.id.contains('-german-') &&
      !guide.id.contains('-writing-') &&
      !guide.id.contains('-science-'));
  check(baseline.length == 93, 'all 93 original guide records retained');
  final originalModels = WorkshopModels.all.map((model) => model.id).toSet();
  check(originalModels.length == 9, 'nine original model identities');
  check(
      WorkshopCatalog.guides
              .where((guide) =>
                  guide.model != null &&
                  originalModels.contains(guide.model!.id))
              .length ==
          9,
      'all original models remain bound');
  final models = WorkshopCatalog.guides
      .where((guide) => guide.model != null)
      .map((guide) => guide.model!)
      .toList();
  check(models.length == 21, 'nine original, seven language, two fraction, two number line and one precision clock model');
  check(models.every((model) => model.isValid), 'all model metadata valid');

  for (final guide in additions) {
    check(guide.steps.length == 3 && guide.alternativeSteps.length == 2,
        '${guide.id}: complete primary and alternative explanations');
    for (final step in [...guide.steps, ...guide.alternativeSteps]) {
      check(
          step.title.trim().isNotEmpty &&
              step.text.trim().isNotEmpty &&
              step.model.isNotEmpty,
          '${guide.id}: visible explanation');
    }
    for (final answer in guide.answers) {
      check(guide.accepts(answer), '${guide.id}: authored answer accepted');
      check(guide.accepts('  ${answer.toUpperCase()}!  '),
          '${guide.id}: non-orthographic case/punctuation tolerated');
      check(guide.explanationForError(answer) == null,
          '${guide.id}: no error feedback for accepted answer');
    }
    check(guide.responseHints.isNotEmpty, '${guide.id}: targeted feedback');
    for (final hint in guide.responseHints) {
      for (final wrong in hint.answers) {
        check(!guide.accepts(wrong), '${guide.id}: misconception rejected');
        check(guide.explanationForError(wrong) == hint.message,
            '${guide.id}: intended misconception explanation');
      }
    }
    check(!guide.accepts('  '), '${guide.id}: blank response rejected');
    check(!guide.accepts('${guide.answers.first} zusätzlich falsch'),
        '${guide.id}: no substring acceptance');
  }

  // Explicit solutions from a separate review of every displayed checkpoint.
  const cases = <(String, String, String)>[
    ('g1-traffic-stop', 'warten', 'losgehen'),
    ('g1-community-turn', 'Lumo', 'Nina'),
    ('g1-day-sequence', 'Abend', 'Mittag'),
    ('g1-body-senses', 'Ohr', 'Knie'),
    ('g1-day-night', 'Schattenseite', 'beleuchtete Seite'),
    ('g1-weather-observe', 'Regen', 'Schnee'),
    ('g1-season-cycle', 'Winter', 'Sommer'),
    ('g1-animal-feathers', 'Spatz', 'Katze'),
    ('g1-identity-interests', 'Blau', 'Grün'),
    ('g1-weekday-cycle', 'Samstag', 'Sonntag'),
    ('g2-calendar-grid', 'Freitag', 'Sonntag'),
    ('g2-traffic-visibility', 'B', 'A'),
    ('g2-jobs-bread', 'Bäckerin', 'Tischlerin'),
    ('g2-body-joint', 'Gelenk', 'Muskel'),
    ('g2-community-vote', 'Memory', 'Ballspielen'),
    ('g2-plant-parts', 'Wurzeln', 'Blätter'),
    ('g2-season-light', 'Sommer', 'Winter'),
    ('g2-animal-legs', '8', '6'),
    ('g3-food-origin', 'Haferflocken', 'Kuhmilch'),
    ('g3-federal-capital', 'St. Pölten', 'Wien'),
    ('g3-traffic-blindspot', 'nein', 'ja'),
    ('g3-plant-flower-fruit', 'Frucht', 'Stein'),
    ('g3-body-heart-lungs', 'Herz', 'Lunge'),
    ('g3-calendar-month-end', '1. Mai', '31. April'),
    ('g3-weather-table', 'Dienstag', 'Mittwoch'),
    ('g3-community-listen', 'A', 'B'),
    ('g3-jobs-chain', 'Mühle', 'Bäckerei'),
    ('g3-animal-metamorphosis', 'Puppe', 'Ei'),
    ('g3-austria-route', 'Oberösterreich', 'Niederösterreich'),
    ('g4-ecosystem', 'Sonnenlicht', 'Frosch'),
    ('g4-history-timeline', '1918', '1955'),
    ('g4-austria-geography', 'Deutschland', 'Niederösterreich'),
    ('g4-continents-oceans', 'Atlantik', 'Europa'),
    ('g4-diagram-key', '2', '1'),
  ];
  check(
      cases.length == 34, 'one independent answer pair per new science guide');
  check(cases.map((entry) => entry.$1).toSet().length == 34, 'unique oracles');
  for (final (key, correct, wrong) in cases) {
    final separator = key.indexOf('-');
    final id = 'guide-${key.substring(0, separator)}-science-'
        '${key.substring(separator + 1)}';
    final guide = additions.singleWhere((guide) => guide.id == id);
    check(guide.accepts(correct), '$id: reviewed correct answer');
    check(!guide.accepts(wrong), '$id: reviewed incorrect answer');
  }
  return <String, Object>{
    'status': 'passed',
    'checks': checks,
    'new_science_guides': additions.length,
    'independent_science_answer_pairs': cases.length,
    'covered_science_combinations': scienceCombinations,
    'catalog_combinations': combinations,
    'guide_records': WorkshopCatalog.guides.length,
    'missing_guides': 0,
    'duplicate_guide_combinations': 0,
    'guides_by_grade': perGrade,
    'guides_by_subject': perSubject,
    'retained_original_guide_records': baseline.length,
    'retained_original_models': originalModels.length,
    'interactive_models': models.length,
    'scope':
        'pure Dart catalog coverage, reachability and science answer checks',
    'flutter_widget_runtime': false,
    'android_runtime': false,
    'complete_factual_or_curriculum_review': false,
  };
}

void main() => print(
    const JsonEncoder.withIndent('  ').convert(runScienceWorkshopChecks()));
