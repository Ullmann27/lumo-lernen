import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/explain/lumo_explain_guard.dart';
import 'package:lumo_lernen/core/explain/lumo_explain_model.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';

/// Feste Stichprobe aus dem ganzen Aufgabenkatalog: jede Klasse, jede Einheit
/// des Fachs, [perUnit] Aufgaben mit festem Startwert.
List<ExplainInput> catalogSample(String subject, {int perUnit = 12}) {
  final out = <ExplainInput>[];
  for (var grade = 1; grade <= 4; grade++) {
    if (!Curriculum.exerciseSubjectsForGrade(grade).contains(subject)) continue;
    final units = Curriculum.unitsForGrade(subject, grade);
    for (var u = 0; u < units.length; u++) {
      final factory = ExerciseFactory(seed: grade * 1000 + u * 7 + 3);
      for (var n = 0; n < perUnit; n++) {
        out.add(ExplainInput.of(
          factory.nextExact(grade: grade, subject: subject, unit: units[u]),
        ));
      }
    }
  }
  return out;
}

/// Gemeinsamer Vertrag für alle Fächer:
/// 1. Jede Aufgabe der Stichprobe bekommt eine eigene Erklärung.
/// 2. Jede Erklärung besteht [LumoExplainGuard.problems] ohne Befund.
///
/// Mit der Umgebungsvariable `EXPLAIN_REPORT=/pfad/datei.json` schreibt der
/// Test alle Aufgaben samt Erklärung zum Nachlesen heraus.
void checkSubject(
  String subject,
  LumoTaskExplanation? Function(ExplainInput) explain,
) {
  final sample = catalogSample(subject);
  final missing = <String, String>{};
  final faults = <String>[];
  final report = <Map<String, Object?>>[];
  for (final task in sample) {
    final key = 'Klasse ${task.grade} · ${task.unit}';
    final e = explain(task);
    if (e == null) {
      missing.putIfAbsent(key, () => task.prompt);
      report.add({'unit': key, 'prompt': task.prompt, 'explanation': null});
      continue;
    }
    final problems = LumoExplainGuard.problems(task, e);
    if (problems.isNotEmpty) {
      faults.add('$key · „${task.prompt}“ (Lösung ${task.answer}): '
          '${problems.join('; ')}');
    }
    report.add({
      'unit': key,
      'prompt': task.prompt,
      'answer': task.answer,
      'choices': task.choices,
      'way': e.way,
      'goal': e.goal,
      'steps': e.steps,
      'check': e.check,
      'anchors': e.anchors,
      'model': e.model?.runtimeType.toString(),
      'problems': problems,
    });
  }
  final path = Platform.environment['EXPLAIN_REPORT'];
  if (path != null && path.isNotEmpty) {
    File(path.replaceAll('{subject}', subject)).writeAsStringSync(
        const JsonEncoder.withIndent(' ').convert(report));
  }
  expect(faults, isEmpty, reason: faults.take(25).join('\n'));
  expect(
    missing,
    isEmpty,
    reason: 'Ohne eigene Erklärung (${missing.length} Einheiten):\n'
        '${missing.entries.map((e) => '${e.key}: ${e.value}').join('\n')}',
  );
}
