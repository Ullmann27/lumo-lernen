import 'dart:convert';

import '../../lib/core/school_exercise_generator.dart';
import '../../lib/features/learning/lab/learning_workshop_catalog.dart';

/// Verifies actual local content and exact answer behavior without Flutter,
/// remote providers, stored profiles, or claims about handwriting assessment.
Map<String, Object> runGermanWritingWorkshopChecks() {
  var checks = 0;
  void check(bool passed, String label) {
    checks++;
    if (!passed) throw StateError(label);
  }

  final additions = WorkshopCatalog.guides
      .where((guide) =>
          guide.id.contains('-german-') || guide.id.contains('-writing-'))
      .toList();
  check(additions.length == 75, '35 German plus 40 spelling/writing guides');
  var covered = 0;
  for (var grade = 1; grade <= 4; grade++) {
    for (final subject in ['Deutsch', 'Rechtschreibung', 'Schreiben']) {
      for (final unit
          in Curriculum.unitsForGrade(subject, grade, currentGradeOnly: true)) {
        final matching = WorkshopCatalog.guides.where((guide) =>
            guide.grade == grade &&
            guide.subject == subject &&
            guide.unit == unit);
        check(matching.length == 1, 'unique guide: $grade/$subject/$unit');
        for (var enrolled = 1; enrolled <= 4; enrolled++) {
          check(
              WorkshopCatalog.forGrade(grade, enrolledGrade: enrolled)
                      .where((entry) => entry.id == matching.single.id)
                      .length ==
                  1,
              'guide is reachable from each enrolled class');
        }
        covered++;
      }
    }
  }
  check(covered == 87, 'all 87 existing German/spelling/writing combinations');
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
      check(guide.accepts(answer), '${guide.id}: authored answer is accepted');
      check(
          guide.accepts('  $answer  '), '${guide.id}: outside spaces ignored');
      check(guide.explanationForError(answer) == null,
          '${guide.id}: no error feedback for accepted answer');
      if (!guide.caseSensitive) {
        check(guide.accepts(answer.toUpperCase()),
            '${guide.id}: casing unrelated to checkpoint is tolerated');
      }
    }
    check(guide.responseHints.isNotEmpty, '${guide.id}: specific correction');
    for (final hint in guide.responseHints) {
      for (final wrong in hint.answers) {
        check(!guide.accepts(wrong), '${guide.id}: misconception is rejected');
        check(guide.explanationForError(wrong) == hint.message,
            '${guide.id}: misconception receives intended correction');
      }
    }
    for (final empty in ['', ' ', '\n\t']) {
      check(!guide.accepts(empty), '${guide.id}: blank response rejected');
    }
    check(!guide.accepts('${guide.answers.first} zusätzlich falsch'),
        '${guide.id}: no substring acceptance');
  }

  // Independent answer oracles, selected by solving the displayed checkpoint.
  // Deliberately separate from the product answer and response-hint lists.
  const cases = <(String, String, String)>[
    ('g1-german-letter-sound', 'M', 'S'),
    ('g1-german-rhymes', 'Maus', 'Hand'),
    ('g1-german-initial-sound', 'm', 'l'),
    ('g1-german-final-sound', 's', 'b'),
    ('g1-german-word-picture', 'Hund', 'Hand'),
    ('g1-german-first-sentence', 'bellt', 'Hund'),
    ('g1-german-article', 'das', 'die'),
    ('g1-german-word-detective', 'Maus', 'Blume'),
    ('g1-german-syllable-riddle', 'Banane', 'Bank'),
    ('g1-german-article-riddle', 'die', 'das'),
    ('g1-german-opposite-story', 'kalt', 'rund'),
    ('g2-german-plural', 'Bälle', 'Balle'),
    ('g2-german-diminutive', 'Häuschen', 'Hauschen'),
    ('g2-german-opposites', 'schmal', 'kurz'),
    ('g2-german-categories', 'Tiere', 'Möbel'),
    ('g2-german-nouns', 'Tisch', 'laufen'),
    ('g2-german-verbs', 'lesen', 'Buch'),
    ('g2-german-adjectives', 'weich', 'schlafen'),
    ('g2-german-compounds', 'Schultasche', 'Schul Tasche'),
    ('g2-german-word-class-hunt', 'springen', 'Katze'),
    ('g2-german-sentence-building', 'bellt', 'bellen'),
    ('g3-german-synonyms', 'glücklich', 'traurig'),
    ('g3-german-tenses', 'gespielt', 'spiele'),
    ('g3-german-comparison', 'höher', 'hocher'),
    ('g3-german-verb-forms', 'fährst', 'fahrst'),
    ('g3-german-nom-akk', 'Akkusativ', 'Nominativ'),
    ('g3-german-capitals', 'Hund', 'hund'),
    ('g3-german-ie-i', 'ie', 'i'),
    ('g4-german-sentence-parts', 'die Kinder', 'Kinder'),
    ('g4-german-direct-speech', ':', ';'),
    ('g4-german-commas', ',', '.'),
    ('g4-german-compounds', 'das', 'der'),
    ('g4-german-dass-das', 'dass', 'das'),
    ('g4-german-adverbs', 'Heute', 'hier'),
    ('g4-german-past-perfect', 'hatte', 'hat'),
    ('g1-writing-frequent', 'und', 'unt'),
    ('g1-writing-double', 'Ball', 'Bal'),
    ('g1-writing-length', 'Zahn', 'Zan'),
    ('g1-writing-punctuation', '.', '?'),
    ('g1-writing-word-end', 'd', 't'),
    ('g1-writing-st-sp', 'Sp', 'St'),
    ('g2-writing-frequent', 'heute', 'heite'),
    ('g2-writing-capital', 'Freund', 'freund'),
    ('g2-writing-double', 'Sonne', 'Sone'),
    ('g2-writing-length', 'fahren', 'faren'),
    ('g2-writing-punctuation', '?', '.'),
    ('g2-writing-st-sp', 'St', 'Sp'),
    ('g3-writing-frequent', 'vielleicht', 'vieleicht'),
    ('g3-writing-capital', 'Spielen', 'spielen'),
    ('g3-writing-length', 'Saal', 'Sal'),
    ('g3-writing-punctuation', '?', '!'),
    ('g3-writing-word-end', 'Rad', 'Rat'),
    ('g3-writing-st-sp', 'Sp', 'St'),
    ('g4-writing-frequent', 'nämlich', 'nähmlich'),
    ('g4-writing-capital', 'Schönes', 'schönes'),
    ('g4-writing-double', 'rennt', 'rent'),
    ('g4-writing-length', 'wieder', 'wider'),
    ('g4-writing-word-end', 'g', 'k'),
    ('g4-writing-st-sp', 'sp', 'st'),
    ('g1-writing-word', 'Maus', 'maus'),
    ('g1-writing-sentence', 'Mia malt.', 'Mia malt'),
    ('g1-writing-stroke', 'unten', 'oben'),
    ('g1-writing-numbers', '3', '4'),
    ('g2-writing-letters', 'B', 'b'),
    ('g2-writing-word', 'Bäume', 'Baume'),
    ('g2-writing-stroke', 'klein', 'groß'),
    ('g2-writing-numbers', '14', '41'),
    ('g3-writing-letters', 'Ö', 'O'),
    ('g3-writing-word', 'Haustür', 'HausTür'),
    ('g3-writing-stroke', 'rechts', 'links'),
    ('g3-writing-numbers', '205', '250'),
    ('g4-writing-letters', 'Ä', 'A'),
    (
      'g4-writing-sentence',
      'Mia kauft Äpfel, Birnen und Brot.',
      'Mia kauft Äpfel Birnen und Brot.'
    ),
    ('g4-writing-stroke', 'Abstände', 'Schreibtempo'),
    ('g4-writing-numbers', '12304', '12340'),
  ];
  check(cases.length == 75, 'every added guide has an independent oracle');
  check(cases.map((entry) => entry.$1).toSet().length == 75,
      'oracles are unique rather than repeated examples');
  for (final (key, correct, wrong) in cases) {
    final guide = additions.singleWhere((guide) => guide.id == 'guide-$key');
    check(guide.accepts(correct), '${guide.id}: independent correct oracle');
    check(!guide.accepts(wrong), '${guide.id}: independent incorrect oracle');
  }

  const exactCase = <String, String>{
    'g3-german-capitals': 'Hund',
    'g2-writing-capital': 'Freund',
    'g3-writing-capital': 'Spielen',
    'g4-writing-capital': 'Schönes',
    'g1-writing-word': 'Maus',
    'g1-writing-sentence': 'Mia malt.',
    'g2-writing-letters': 'B',
    'g2-writing-word': 'Bäume',
    'g3-writing-letters': 'Ö',
    'g3-writing-word': 'Haustür',
    'g4-writing-letters': 'Ä',
    'g4-writing-sentence': 'Mia kauft Äpfel, Birnen und Brot.',
  };
  for (final entry in exactCase.entries) {
    final guide =
        additions.singleWhere((guide) => guide.id == 'guide-${entry.key}');
    check(guide.caseSensitive, '${guide.id}: exact orthography enabled');
    check(!guide.accepts(entry.value.toLowerCase()),
        '${guide.id}: lower-case answer cannot pass uppercase checkpoint');
    check(!guide.accepts('${entry.value}!'),
        '${guide.id}: exact copying retains punctuation constraint');
  }
  final copy = WorkshopCatalog.guides
      .singleWhere((guide) => guide.id == 'guide-g4-writing-sentence');
  for (final wrong in [
    'Mia kauft Äpfel, Birnen und Brot',
    'Mia kauft Äpfel, Birnen, und Brot.',
    'Mia kauft Apfel, Birnen und Brot.',
    'Mia kauft Äpfel, birnen und Brot.'
  ]) {
    check(!copy.accepts(wrong),
        'copying: punctuation, umlaut, and case preserved');
  }
  final number = WorkshopCatalog.guides
      .singleWhere((guide) => guide.id == 'guide-g4-writing-numbers');
  for (final correct in ['12304', '12 304', '12.304']) {
    check(
        number.accepts(correct), 'number: advertised grouping format accepted');
  }
  for (final wrong in ['1234', '12,304', '12 34', '12304 5']) {
    check(
        !number.accepts(wrong), 'number: missing digit/decimal comma rejected');
  }
  return <String, Object>{
    'status': 'passed',
    'checks': checks,
    'added_german_guides': 35,
    'added_spelling_guides': 24,
    'added_writing_preparation_guides': 16,
    'independent_answer_pairs': cases.length,
    'case_sensitive_checkpoints': exactCase.length,
    'covered_german_spelling_writing_combinations': covered,
    'scope': 'pure Dart content and exact self-check behavior',
    'handwriting_quality_assessed': false,
    'flutter_widget_runtime': false,
    'android_runtime': false,
    'complete_factual_or_curriculum_review': false,
  };
}

void main() => print(const JsonEncoder.withIndent('  ')
    .convert(runGermanWritingWorkshopChecks()));
