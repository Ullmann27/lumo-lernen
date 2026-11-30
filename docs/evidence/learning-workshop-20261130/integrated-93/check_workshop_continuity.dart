import 'dart:convert';
import 'dart:io';

import 'base/lib/features/learning/lab/learning_workshop_catalog.dart'
    as original;
import 'candidate/lib/features/learning/lab/learning_workshop_catalog.dart'
    as candidate;
import 'candidate/lib/core/school_exercise_generator.dart' as curriculum;

final _checks = <Map<String, Object?>>[];

void check(String id, bool passed, [Object? details]) {
  _checks.add({
    'id': id,
    'passed': passed,
    if (details != null) 'details': details,
  });
}

void same(String id, Object? actual, Object? expected) {
  check(id, jsonEncode(actual) == jsonEncode(expected), {
    'actual': actual,
    'expected': expected,
  });
}

Map<String, Object?> originalFields(dynamic guide) => {
  'id': guide.id,
  'grade': guide.grade,
  'subject': guide.subject,
  'unit': guide.unit,
  'title': guide.title,
  'goal': guide.goal,
  'steps': [
    for (final step in guide.steps)
      {'title': step.title, 'text': step.text, 'model': step.model},
  ],
  'mistake': guide.mistake,
  'challenge': guide.challenge,
  'answers': guide.answers,
  'answerExplanation': guide.answerExplanation,
  'caseSensitive': guide.caseSensitive,
  'extension': guide.extension,
};

original.WorkshopGuide originalProbe(
  List<String> answers, {
  bool caseSensitive = false,
}) => original.WorkshopGuide(
  id: 'review-probe',
  grade: 2,
  subject: 'Mathematik',
  unit: 'Review',
  title: 'Antwortvertrag',
  goal: 'Den vorhandenen Antwortvergleich erhalten.',
  steps: const [original.WorkshopStep('Prüfen', 'Eingabe vergleichen.', [])],
  mistake: 'Allgemeiner Hinweis',
  challenge: 'Antworte.',
  answers: answers,
  answerExplanation: 'Erklärung',
  caseSensitive: caseSensitive,
);

candidate.WorkshopGuide candidateProbe(
  List<String> answers, {
  bool caseSensitive = false,
  List<candidate.WorkshopResponseHint> hints = const [],
}) => candidate.WorkshopGuide(
  id: 'review-probe',
  grade: 2,
  subject: 'Mathematik',
  unit: 'Review',
  title: 'Antwortvertrag',
  goal: 'Den vorhandenen Antwortvergleich erhalten.',
  steps: const [candidate.WorkshopStep('Prüfen', 'Eingabe vergleichen.', [])],
  mistake: 'Allgemeiner Hinweis',
  challenge: 'Antworte.',
  answers: answers,
  answerExplanation: 'Erklärung',
  caseSensitive: caseSensitive,
  responseHints: hints,
);

Set<String> answerCorpus(Iterable<String> answers) => {
  '',
  ' ',
  '\t\n',
  '.',
  '?!',
  'unbekannte Antwort 987654321',
  for (final answer in answers) ...{
    answer,
    ' \t$answer\n ',
    answer.toLowerCase(),
    answer.toUpperCase(),
    '$answer.',
    '$answer!?',
    '$answer,',
    '$answer\u2026',
    ' $answer ... ',
    answer.replaceAll(' ', ' \t\n '),
    answer.replaceAll('.', ''),
    answer.replaceAll(',', '.'),
    '$answer zusätzliche Wörter',
    'zusätzliche Wörter $answer',
  },
};

void verifyOriginalGuides() {
  final before = original.WorkshopCatalog.guides;
  final after = candidate.WorkshopCatalog.guides;
  final originalIds = before.map((guide) => guide.id).toList();
  final candidateIds = after.map((guide) => guide.id).toList();
  same('original-roster-has-40-guides', before.length, 40);
  same('original-ids-are-unique', originalIds.toSet().length, before.length);
  same('candidate-ids-are-unique', candidateIds.toSet().length, after.length);
  check(
    'candidate-retains-every-original-id',
    originalIds.every(candidateIds.contains),
    {
      'missing': originalIds.where((id) => !candidateIds.contains(id)).toList(),
      'added': candidateIds.where((id) => !originalIds.contains(id)).toList(),
    },
  );
  same(
    'original-relative-order',
    candidateIds.where(originalIds.contains).toList(),
    originalIds,
  );

  for (final old in before) {
    final matches = after.where((guide) => guide.id == old.id).toList();
    if (matches.length != 1) continue;
    final current = matches.single;
    same(
      '${old.id}/original-fields',
      originalFields(current),
      originalFields(old),
    );
    if (old.id != 'guide-g2-place') {
      same('${old.id}/original-model-id', current.model?.id, old.model?.id);
    } else {
      same(
        '${old.id}/explicit-place-value-model',
        current.model?.id,
        'place-value-thirty-four',
      );
    }
    for (final input in answerCorpus(old.answers)) {
      same(
        '${old.id}/accepts/${jsonEncode(input)}',
        current.accepts(input),
        old.accepts(input),
      );
    }
  }

  for (final guide in after) {
    check(
      '${guide.id}/nonempty-authored-content',
      guide.id.isNotEmpty &&
          guide.title.trim().isNotEmpty &&
          guide.challenge.trim().isNotEmpty &&
          guide.steps.isNotEmpty &&
          guide.answers.isNotEmpty,
    );
    for (final answer in guide.answers) {
      check(
        '${guide.id}/own-answer/${jsonEncode(answer)}',
        guide.accepts(answer),
      );
      same(
        '${guide.id}/right-answer-has-no-error/${jsonEncode(answer)}',
        guide.explanationForError(answer),
        null,
      );
    }
    for (final hint in guide.responseHints) {
      check(
        '${guide.id}/nonempty-response-hint',
        hint.answers.isNotEmpty && hint.message.trim().isNotEmpty,
      );
      for (final answer in hint.answers) {
        check(
          '${guide.id}/hint-does-not-reclassify-a-right-answer',
          !guide.accepts(answer),
          answer,
        );
        same(
          '${guide.id}/hint/${jsonEncode(answer)}',
          guide.explanationForError(answer),
          hint.message,
        );
      }
    }
  }
}

void verifyAcceptsContract() {
  final cases =
      <
        ({
          String id,
          List<String> answers,
          bool caseSensitive,
          List<(String, bool)> inputs,
        })
      >[
        (
          id: 'content-answer',
          answers: ['Die Katze'],
          caseSensitive: false,
          inputs: [
            ('Die Katze', true),
            (' \tDIE   KATZE.!?\n', true),
            ('die katze ...', true),
            ('die, katze', false),
            ('die katze,', false),
            ('die katze\u2026', false),
            ('die katze läuft', false),
            ('', false),
            (' \n\t ', false),
            ('...', false),
          ],
        ),
        (
          id: 'writing-answer',
          answers: ['Ich male.'],
          caseSensitive: true,
          inputs: [
            ('Ich male.', true),
            (' \tIch \n male. ', true),
            ('ich male.', false),
            ('ICH MALE.', false),
            ('Ich male', false),
            ('Ich male!', false),
            ('Ich male..', false),
            ('Ichmale.', false),
          ],
        ),
        (
          id: 'punctuation-only',
          answers: ['?'],
          caseSensitive: false,
          inputs: [('?', true), (' ? ', true), ('?!', false), ('', false)],
        ),
        (
          id: 'decimal-comma',
          answers: ['1,5'],
          caseSensitive: false,
          inputs: [('1,5!', true), ('1.5', false), ('15', false)],
        ),
        (
          id: 'diacritic-does-not-transliterate',
          answers: ['Straße'],
          caseSensitive: false,
          inputs: [('straße.', true), ('STRASSE', false), ('Strasse', false)],
        ),
      ];
  for (final test in cases) {
    final old = originalProbe(test.answers, caseSensitive: test.caseSensitive);
    final current = candidateProbe(
      test.answers,
      caseSensitive: test.caseSensitive,
    );
    for (final input in test.inputs) {
      same(
        '${test.id}/original/${jsonEncode(input.$1)}',
        old.accepts(input.$1),
        input.$2,
      );
      same(
        '${test.id}/candidate/${jsonEncode(input.$1)}',
        current.accepts(input.$1),
        input.$2,
      );
    }
  }
}

void verifyResponseHints() {
  final guide = candidate.WorkshopCatalog.guides.singleWhere(
    (guide) => guide.id == 'guide-g2-place',
  );
  const swapped =
      '25 hat zwei Zehner und fünf Einer. Gefragt sind fünf Zehner und zwei Einer. '
      'Prüfe, welche Ziffer zu welcher Stelle gehört.';
  const bundles =
      'Du hast fünf Bündel und zwei einzelne Teile. Jedes Zehnerbündel zählt aber '
      'zehn: fünf Zehner haben zusammen den Wert 50.';
  for (final input in ['25', ' 25!? ', 'FÜNFUNDZWANZIG.']) {
    same(
      'place-value/specific-swapped/${jsonEncode(input)}',
      guide.explanationForError(input),
      swapped,
    );
    check(
      'place-value/swapped-remains-wrong/${jsonEncode(input)}',
      !guide.accepts(input),
    );
  }
  for (final input in ['7', ' SIEBEN. ']) {
    same(
      'place-value/specific-bundle/${jsonEncode(input)}',
      guide.explanationForError(input),
      bundles,
    );
    check(
      'place-value/bundle-remains-wrong/${jsonEncode(input)}',
      !guide.accepts(input),
    );
  }
  for (final input in ['52', ' 52. ', 'ZWEIUNDFÜNFZIG!']) {
    check(
      'place-value/right-remains-right/${jsonEncode(input)}',
      guide.accepts(input),
    );
    same(
      'place-value/right-has-no-error/${jsonEncode(input)}',
      guide.explanationForError(input),
      null,
    );
  }
  for (final input in [
    '999',
    '25,',
    '25 zusätzliche Wörter',
    'siebzehn',
    '?',
  ]) {
    same(
      'place-value/unknown-fallback/${jsonEncode(input)}',
      guide.explanationForError(input),
      guide.mistake,
    );
  }
  same(
    'place-value/empty-feedback',
    guide.explanationForError(' \n\t '),
    'Schreibe zuerst deine Antwort. Du kannst vorher den Hinweis ansehen.',
  );
  same(
    'place-value/alternative-step-titles',
    guide.alternativeSteps.map((step) => step.title).toList(),
    ['Dasselbe mit losen Einern', 'Wieder bündeln und prüfen'],
  );

  final overlap = candidateProbe(
    ['52'],
    hints: const [
      candidate.WorkshopResponseHint(
        answers: ['52'],
        message: 'Nicht anzeigen',
      ),
      candidate.WorkshopResponseHint(
        answers: ['25'],
        message: 'Stellen prüfen',
      ),
    ],
  );
  same('hints/right-answer-priority', overlap.explanationForError('52!'), null);
  same(
    'hints/normalized-match',
    overlap.explanationForError(' 25. '),
    'Stellen prüfen',
  );
  same(
    'hints/no-substring-guess',
    overlap.explanationForError('125'),
    'Allgemeiner Hinweis',
  );

  final writing = candidateProbe(
    ['Richtig.'],
    caseSensitive: true,
    hints: const [
      candidate.WorkshopResponseHint(
        answers: ['Falsch.'],
        message: 'Genauer Hinweis',
      ),
    ],
  );
  same(
    'hints/writing-exact-match',
    writing.explanationForError(' Falsch. '),
    'Genauer Hinweis',
  );
  for (final input in ['falsch.', 'Falsch', 'Falsch!']) {
    same(
      'hints/writing-no-normalization/${jsonEncode(input)}',
      writing.explanationForError(input),
      'Allgemeiner Hinweis',
    );
  }
  same('hints/writing-right', writing.explanationForError('Richtig.'), null);
}

void verifyAddedMathematics() {
  final authored = jsonDecode(File('authored-math-oracle.json').readAsStringSync())
      as List<dynamic>;
  same('authored-math/expected-additions', authored.length, 53);
  same('catalog/expected-integrated-count', candidate.WorkshopCatalog.guides.length, 93);
  for (final raw in authored) {
    final data = raw as Map<String, dynamic>;
    final id = data['id'] as String;
    final matches = candidate.WorkshopCatalog.guides.where((guide) => guide.id == id).toList();
    same('$id/compiled-once', matches.length, 1);
    if (matches.length != 1) continue;
    final guide = matches.single;
    final compiled = <String, Object?>{
      'id': guide.id, 'grade': guide.grade, 'subject': guide.subject,
      'unit': guide.unit, 'title': guide.title, 'goal': guide.goal,
      'steps': [for (final step in guide.steps)
        {'title': step.title, 'text': step.text, 'model': step.model}],
      'alternativeSteps': [for (final step in guide.alternativeSteps)
        {'title': step.title, 'text': step.text, 'model': step.model}],
      'mistake': guide.mistake, 'challenge': guide.challenge,
      'answers': guide.answers, 'answerExplanation': guide.answerExplanation,
      'responseHints': [for (final hint in guide.responseHints)
        {'answers': hint.answers, 'message': hint.message}],
    };
    for (final key in compiled.keys) {
      same('$id/authored-field/$key', compiled[key], data[key]);
    }
    same('$id/main-step-count', guide.steps.length, 3);
    same('$id/alternative-step-count', guide.alternativeSteps.length, 2);
  }
  var totalUnits = 0;
  for (var grade = 1; grade <= 4; grade++) {
    same('grade-$grade/guide-count',
      candidate.WorkshopCatalog.guides.where((g) => g.grade == grade).length,
      const [27, 23, 20, 23][grade - 1]);
    final units = curriculum.Curriculum.unitsForGrade(
      'Mathematik', grade, currentGradeOnly: true);
    for (final unit in units) {
      final guides = candidate.WorkshopCatalog.guides.where((g) =>
        g.grade == grade && g.subject == 'Mathematik' && g.unit == unit).toList();
      check('grade-$grade/$unit/authored-guide-exists', guides.isNotEmpty);
      for (var enrolled = 1; enrolled <= 4; enrolled++) {
        final entries = candidate.WorkshopCatalog.forGrade(grade, enrolledGrade: enrolled);
        for (final guide in guides) {
          final matches = entries.where((e) => e.id == guide.id).toList();
          same('${guide.id}/reachable-from-grade-$enrolled', matches.length, 1);
          if (matches.length == 1) {
            check('${guide.id}/exact-guide-from-grade-$enrolled',
              identical(matches.single.guide, guide));
          }
        }
      }
      totalUnits++;
    }
    for (var enrolled = 1; enrolled <= 4; enrolled++) {
      final before = original.WorkshopCatalog.forGrade(grade, enrolledGrade: enrolled);
      final after = candidate.WorkshopCatalog.forGrade(grade, enrolledGrade: enrolled);
      final originalIds = before.map((e) => e.id).toSet();
      same('grade-$grade/enrolled-$enrolled/original-entry-order',
        after.where((e) => originalIds.contains(e.id)).map((e) => e.id).toList(),
        before.map((e) => e.id).toList());
      same('grade-$grade/enrolled-$enrolled/native-module-boundary',
        after.where((e) => e.moduleId != null).map((e) => e.id).toList(),
        before.where((e) => e.moduleId != null).map((e) => e.id).toList());
      same('grade-$grade/enrolled-$enrolled/lab-unlock-boundary',
        after.where((e) => e.lab != null).map((e) => e.id).toList(),
        before.where((e) => e.lab != null).map((e) => e.id).toList());
    }
  }
  same('catalog/current-mathematics-units', totalUnits, 65);
  final minutes = candidate.WorkshopCatalog.guides.singleWhere(
    (g) => g.id == 'guide-g4-continuity-zeit-dauer');
  for (final answer in ['105', '105 Minuten', 'hundertfünf', 'einhundertfünf']) {
    check('minutes/valid-variant/$answer', minutes.accepts(answer));
  }
  check('minutes/wrong-hour-conversion-rejected', !minutes.accepts('65'));
}

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln(
      'Usage: dart check_workshop_continuity.dart <fresh-result.json>',
    );
    exitCode = 64;
    return;
  }
  final output = File(args.single);
  if (output.existsSync()) {
    stderr.writeln('Refusing to replace a prior result: ${output.path}');
    exitCode = 73;
    return;
  }
  String? error;
  String? trace;
  try {
    verifyOriginalGuides();
    verifyAcceptsContract();
    verifyResponseHints();
    verifyAddedMathematics();
  } catch (exception, stack) {
    error = exception.toString();
    trace = stack.toString();
  }
  final failed = _checks.where((check) => check['passed'] != true).length;
  final passed = error == null && failed == 0 && _checks.isNotEmpty;
  final result = {
    'schema': 'lumo.workshop-pure-dart-regression/v1',
    'status': passed ? 'passed' : 'failed',
    'original_guides': original.WorkshopCatalog.guides.length,
    'candidate_guides': candidate.WorkshopCatalog.guides.length,
    'checks': _checks,
    'failure_count': failed + (error == null ? 0 : 1),
    'runtime_scope': 'pure Dart catalog and answer semantics only',
    'widget_runtime_checked': false,
    'apk_runtime_checked': false,
    if (error != null) 'error': error,
    if (trace != null) 'stack': trace,
  };
  output.writeAsStringSync(
    '${const JsonEncoder.withIndent('  ').convert(result)}\n',
  );
  stdout.writeln(
    '[WorkshopContinuity] ${passed ? 'PASS' : 'FAIL'} '
    'original=${original.WorkshopCatalog.guides.length} '
    'candidate=${candidate.WorkshopCatalog.guides.length} '
    'checks=${_checks.length} failures=${result['failure_count']}',
  );
  exitCode = passed ? 0 : 1;
}
