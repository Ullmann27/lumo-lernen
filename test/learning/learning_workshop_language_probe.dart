import 'dart:convert';

import '../../lib/core/school_exercise_generator.dart';
import '../../lib/core/task_quality_guard.dart';
import '../../lib/features/learning/lab/learning_workshop_catalog.dart';
import '../../lib/features/learning/lab/learning_workshop_model_definitions.dart';

/// Pure-Dart semantic regression. It imports the actual product sources and
/// can run without Flutter. It neither writes profiles nor calls providers.
Map<String, Object> runLanguageWorkshopChecks() {
  var checks = 0;
  void check(bool passed, String label) {
    checks++;
    if (!passed) throw StateError(label);
  }

  final additions = WorkshopCatalog.guides
      .where((guide) => guide.id.contains('-language-'))
      .toList();
  check(additions.length == 36, 'exact 36-guide addition');
  check(WorkshopCatalog.guides.length == 164, 'exact 164-guide roster');
  check(WorkshopCatalog.guides.map((guide) => guide.id).toSet().length == 164,
      'unique guide identifiers');
  var covered = 0;
  for (var grade = 1; grade <= 4; grade++) {
    for (final subject in ['Lesen', 'Englisch', 'Logik']) {
      for (final unit
          in Curriculum.unitsForGrade(subject, grade, currentGradeOnly: true)) {
        final matches = WorkshopCatalog.guides.where((guide) =>
            guide.grade == grade &&
            guide.subject == subject &&
            guide.unit == unit);
        check(
            matches.length == 1, 'one reachable guide: $grade/$subject/$unit');
        for (var enrolledGrade = 1; enrolledGrade <= 4; enrolledGrade++) {
          final entries =
              WorkshopCatalog.forGrade(grade, enrolledGrade: enrolledGrade);
          check(
              entries.where((entry) => entry.id == matches.single.id).length ==
                  1,
              'cross-grade reachability ${matches.single.id}/$enrolledGrade');
        }
        covered++;
      }
    }
  }
  check(covered == 48, '48 actual reading/English/logic catalog combinations');
  for (final guide in additions) {
    check(guide.steps.length == 3, '${guide.id}: three worked steps');
    check(guide.alternativeSteps.length == 2,
        '${guide.id}: alternative strategy in two steps');
    for (final step in [...guide.steps, ...guide.alternativeSteps]) {
      check(
          step.title.trim().isNotEmpty &&
              step.text.trim().isNotEmpty &&
              step.model.isNotEmpty,
          '${guide.id}: visible step content');
    }
    check(
        guide.responseHints.isNotEmpty, '${guide.id}: specific error feedback');
    for (final accepted in guide.answers) {
      check(guide.accepts(accepted), '${guide.id}: accepts authored answer');
      check(guide.accepts('  ${accepted.toUpperCase()}!  '),
          '${guide.id}: vocabulary casing/punctuation accepted');
      check(guide.explanationForError(accepted) == null,
          '${guide.id}: no error explanation for correct answer');
    }
    for (final hint in guide.responseHints) {
      for (final rejected in hint.answers) {
        check(!guide.accepts(rejected), '${guide.id}: rejects misconception');
        check(guide.explanationForError(rejected) == hint.message,
            '${guide.id}: maps misconception to its explanation');
      }
    }
    for (final blank in ['', ' ', '\n\t', '.', '?!']) {
      check(!guide.accepts(blank), '${guide.id}: rejects empty/punctuation');
    }
    check(!guide.accepts('${guide.answers.first} zusätzlich falsch'),
        '${guide.id}: no substring acceptance');
    check(
        guide.explanationForError('eine andere Antwort 9081726354') ==
            guide.mistake,
        '${guide.id}: honest fallback feedback');
  }

  // Independently selected semantic checks: answers are not read from the
  // product's answer lists. Each tuple fixes a correct and an incorrect case.
  const cases = <(String, String, String)>[
    ('g1-read-words', 'Bett', 'Brett'),
    ('g1-read-meaning', 'im Garten', 'Lumo'),
    ('g1-read-picture', 'Katze', 'Tatze'),
    ('g1-read-sequence', 'den Apfel waschen', 'den Apfel essen'),
    ('g2-read-words', 'Regenschirm', 'Schirmregen'),
    ('g2-read-sentences', 'auf dem Tisch', 'im Korb'),
    ('g2-read-meaning', 'Wasser trinken', 'Saft trinken'),
    ('g2-read-picture', 'Banane', 'Bank'),
    ('g3-read-words', 'Zahnbürste', 'Zahnlücke'),
    ('g3-read-sentences', 'Ali', 'Lea'),
    ('g3-read-picture', 'Elefant', 'elegant'),
    ('g3-read-sequence', 'Briefmarke aufkleben', 'einwerfen'),
    ('g4-read-words', 'Regen', 'Tonne'),
    ('g4-read-sentences', 'ja', 'nein'),
    ('g4-read-picture', 'Karotte', 'Banane'),
    ('g4-read-sequence', 'den Brief verbessert', 'den Brief geschrieben'),
    ('g1-english-colours', 'blue', 'red'),
    ('g1-english-animals', 'cat', 'dog'),
    ('g1-english-family', 'sister', 'brother'),
    ('g1-english-numbers', 'four', 'for'),
    ('g1-english-body', 'nose', 'mouth'),
    ('g1-english-school', 'book', 'pencil'),
    ('g2-english-numbers', 'twelve', 'eleven'),
    ('g2-english-toys', 'ball', 'kite'),
    ('g2-english-animals', 'horse', 'rabbit'),
    ('g3-english-school', 'rubber', 'ruler'),
    ('g3-english-weather', 'It’s raining now.', 'It is rain.'),
    ('g3-english-food', 'bread', 'cheese'),
    ('g3-english-daytime', 'Good morning!', 'Good night!'),
    ('g4-english-verbs', 'swim', 'swims'),
    ('g4-english-hobbies', 'swimming', 'swims'),
    ('g4-english-countries', 'Austria', 'Australia'),
    ('g4-english-requests', 'help', 'you'),
    ('g1-logic-order', 'aufstehen', 'winken'),
    ('g1-logic-category', 'Tisch', 'Hund'),
    ('g2-logic-code', '3 1', '1 3'),
  ];
  for (final (key, good, bad) in cases) {
    final separator = key.indexOf('-');
    final id = 'guide-${key.substring(0, separator)}-language-'
        '${key.substring(separator + 1)}';
    final guide = additions.singleWhere((guide) => guide.id == id);
    check(guide.accepts(good), '$id: independent correct oracle $good');
    check(!guide.accepts(bad), '$id: independent incorrect oracle $bad');
  }
  final weather = additions
      .singleWhere((guide) => guide.id == 'guide-g3-language-english-weather');
  for (final correct in [
    "It's raining.",
    'It is raining now!',
    'It’s raining'
  ]) {
    check(weather.accepts(correct), 'rain: apostrophe/long-form alternatives');
  }
  for (final wrong in ['It is sunny.', 'It raining', 'It is rain', 'rain']) {
    check(!weather.accepts(wrong), 'rain: wrong meaning/grammar rejected');
  }
  final code = additions
      .singleWhere((guide) => guide.id == 'guide-g2-language-logic-code');
  check(code.accepts('3   1'), 'code: redundant spacing accepted');
  for (final wrong in ['31', '4', '3,1', '3 1 2']) {
    check(!code.accepts(wrong), 'code: only requested two-number sequence');
  }

  final models = additions
      .where((guide) => guide.model != null)
      .map((guide) => guide.model! as WorkshopTokensModel)
      .toList();
  check(models.length == 7, 'seven actual interactive models');
  check(models.map((model) => model.id).toSet().length == 7,
      'unique model identity');
  var arrangements = 0;
  Iterable<List<int>> permutations(List<int> values) sync* {
    if (values.isEmpty) {
      yield <int>[];
    } else {
      for (final first in values) {
        for (final rest
            in permutations(values.where((v) => v != first).toList())) {
          yield [first, ...rest];
        }
      }
    }
  }

  for (final model in models) {
    check(model.isValid, '${model.id}: valid model metadata');
    check(model.arrange(model.targetOrder) == model.target,
        '${model.id}: real tokens produce displayed target');
    check(!model.matches([]), '${model.id}: empty arrangement rejected');
    check(!model.matches([model.targetOrder.first]),
        '${model.id}: incomplete arrangement rejected');
    var accepted = 0;
    for (final permutation
        in permutations(List.generate(model.tokens.length, (index) => index))) {
      final actual = model.matches(permutation);
      check(actual == (model.arrange(permutation) == model.target),
          '${model.id}: arrangement/answer identity');
      if (actual) accepted++;
      arrangements++;
    }
    check(
        accepted == 1, '${model.id}: exactly one specified target arrangement');
  }
  check(arrangements == 74, 'all 74 possible arrangements checked');

  // Structural generator audit across the actual catalog. This does not claim
  // a complete human factual review of generated content.
  var combinations = 0;
  var generated = 0;
  var freeInputs = 0;
  const quality = TaskQualityGuard();
  for (var grade = 1; grade <= 4; grade++) {
    for (final subject in Curriculum.exerciseSubjectsForGrade(grade)) {
      for (final unit
          in Curriculum.unitsForGrade(subject, grade, currentGradeOnly: true)) {
        combinations++;
        for (final seed in [0, 1, 7, 23, 97]) {
          final factory = ExerciseFactory(seed: seed);
          for (var sample = 0; sample < 8; sample++) {
            final task = factory.nextExact(
                grade: grade,
                subject: subject,
                unit: unit,
                currentGradeOnly: true);
            check(
                task.grade == grade &&
                    task.subject == subject &&
                    task.unit == unit,
                'generator preserves requested identity');
            check(
                task.prompt.trim().isNotEmpty &&
                    task.answer.trim().isNotEmpty &&
                    task.explanation.trim().isNotEmpty,
                'generator has real content');
            final freeInput = task.handwriting || task.visual == 'shape_trace';
            if (freeInput) {
              freeInputs++;
            } else {
              check(task.choices.length >= 2,
                  'choice task provides alternatives');
              check(task.choices.toSet().length == task.choices.length,
                  'choice labels unique');
              check(
                  task.choices
                          .where(
                              (choice) => quality.matchesAnswer(task, choice))
                          .length ==
                      1,
                  'exactly one accepted answer card');
            }
            check(quality.validate(task),
                'existing quality guard: ${task.id}: ${quality.problems(task)}');
            generated++;
          }
        }
      }
    }
  }
  check(combinations == 238, 'entire actual catalog inventoried');
  check(generated == 9520, 'all requested seeded samples executed');
  return <String, Object>{
    'status': 'passed',
    'checks': checks,
    'new_guides': additions.length,
    'total_guides': WorkshopCatalog.guides.length,
    'covered_reading_english_logic_combinations': covered,
    'interactive_models': models.length,
    'model_arrangements': arrangements,
    'generator_combinations': combinations,
    'generated_samples': generated,
    'free_input_samples': freeInputs,
    'scope': 'pure Dart content, answer semantics and generator structure',
    'flutter_widget_runtime': false,
    'android_runtime': false,
    'complete_factual_or_curriculum_review': false,
  };
}

void main() => print(
    const JsonEncoder.withIndent('  ').convert(runLanguageWorkshopChecks()));
