import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/adventure/adventure_word_data.dart';
import 'package:lumo_lernen/core/english_vocabulary_extensions.dart';
import 'package:lumo_lernen/core/explain/explain_english.dart';
import 'package:lumo_lernen/core/explain/explain_english_notes.dart';
import 'package:lumo_lernen/core/explain/explain_english_sentences.dart';
import 'package:lumo_lernen/core/explain/explain_logic.dart';
import 'package:lumo_lernen/core/explain/explain_science.dart';
import 'package:lumo_lernen/core/explain/explain_science_notes.dart';
import 'package:lumo_lernen/core/explain/explain_science_riddles.dart';
import 'package:lumo_lernen/core/explain/lumo_explain_guard.dart';
import 'package:lumo_lernen/core/explain/lumo_explain_model.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';
import 'package:lumo_lernen/core/science_quality_extension.dart';
import 'package:lumo_lernen/core/science_task_data.dart';
import 'package:lumo_lernen/core/science_variety_extension.dart';

import 'explain_catalog.dart';

/// Viele Ziehungen je Klasse und Einheit, damit auch die fest im Generator
/// eingebauten Fragen vorkommen (der Ziehstapel läuft dabei mehrmals durch).
final _wideCache = <String, List<ExplainInput>>{};

List<ExplainInput> _wide(String subject, {required int perUnit}) =>
    _wideCache.putIfAbsent('$subject/$perUnit', () => _draw(subject, perUnit));

List<ExplainInput> _draw(String subject, int perUnit) {
  final out = <String, ExplainInput>{};
  for (var grade = 1; grade <= 4; grade++) {
    if (!Curriculum.exerciseSubjectsForGrade(grade).contains(subject)) continue;
    final units = Curriculum.unitsForGrade(subject, grade);
    for (var u = 0; u < units.length; u++) {
      final factory = ExerciseFactory(seed: grade * 517 + u * 13 + 1);
      for (var n = 0; n < perUnit; n++) {
        final task = ExplainInput.of(
          factory.nextExact(grade: grade, subject: subject, unit: units[u]),
        );
        out.putIfAbsent(
          '${task.prompt}|${task.answer}|${task.choices.join('|')}',
          () => task,
        );
      }
    }
  }
  return out.values.toList();
}

/// Mit `EXPLAIN_WIDE_REPORT=/pfad/{subject}.json` schreibt der Test auch die
/// breite Stichprobe samt Erklärung zum Nachlesen heraus.
void _writeWide(
  String subject,
  List<ExplainInput> tasks,
  LumoTaskExplanation? Function(ExplainInput) explain,
) {
  final path = Platform.environment['EXPLAIN_WIDE_REPORT'];
  if (path == null || path.isEmpty) return;
  final rows = [
    for (final task in tasks)
      if (explain(task) case final e?)
        {
          'unit': 'Klasse ${task.grade} · ${task.unit}',
          'prompt': task.prompt,
          'answer': task.answer,
          'choices': task.choices,
          'way': e.way,
          'goal': e.goal,
          'steps': e.steps,
          'check': e.check,
          'anchors': e.anchors,
          'model': e.model?.runtimeType.toString(),
        },
  ];
  File(path.replaceAll('{subject}', subject))
      .writeAsStringSync(const JsonEncoder.withIndent(' ').convert(rows));
}

/// Aufgaben, die der Generator aus eigenen Angaben baut. Sie werden aus
/// diesen Angaben erklärt und brauchen keinen Tabelleneintrag.
final _generatedScience = <RegExp>[
  RegExp(r'^Heute ist \S+\. Welcher Tag ist (morgen|übermorgen)\?$'),
  RegExp(r'^Welcher Monat kommt nach \S+\?$'),
  RegExp(r'Geburtstag ist im \S+\. Pips Geburtstag ist \d+ Monate später'),
  RegExp(r'^In welcher Jahreszeit liegt der \S+ bei uns'),
  RegExp(r'^Lumo fliegt mit dem Ballon über .+ Landeshauptstadt\?$'),
  RegExp(r'^Lumo landet in .+\. In welchem Bundesland ist das\?$'),
];

final _riddleHead = RegExp(r'^(Wer|Was) bin ich\?\s*');

/// Zwei verschiedene Fragen derselben Einheit dürfen nicht dieselben drei
/// Stufen bekommen.
void _expectDistinct(
  List<ExplainInput> tasks,
  LumoTaskExplanation? Function(ExplainInput) explain,
) {
  final seen = <String, String>{};
  final same = <String>[];
  for (final task in tasks) {
    final e = explain(task);
    if (e == null) continue;
    final key = '${task.unit}\n${e.steps.join('\n')}';
    final other = seen.putIfAbsent(key, () => task.prompt);
    if (other != task.prompt) {
      same.add('${task.unit}: „$other“ und „${task.prompt}“');
    }
  }
  expect(same, isEmpty, reason: same.take(20).join('\n'));
}

final _englishSentence = RegExp(r'[.?!]$');
final _toGerman = RegExp(r'^Was bedeutet (?:dieser Satz\? )?„(.+)“\??$');

/// Das englische Wort oder der englische Satz einer Englischaufgabe.
String _englishOf(ExplainInput task) =>
    _toGerman.firstMatch(task.prompt.trim())?[1] ?? task.answer;

/// Stufe 1 und 3, die der Eintrag für diese Aufgabe vorsieht.
({String? first, String? third}) _englishEntry(ExplainInput task) {
  final english = _englishOf(task).trim();
  final toGerman = _toGerman.hasMatch(task.prompt.trim());
  if (_englishSentence.hasMatch(english)) {
    final note = englishSentenceFor(english);
    return toGerman
        ? (first: note?.key, third: note?.nudge)
        : (first: note?.backKey, third: note?.backNudge);
  }
  final note = englishNoteFor(english);
  return (first: null, third: toGerman ? note?.hook : note?.toEnglish);
}

void main() {
  test('Sachunterricht', () => checkSubject('Sachunterricht', explainScience));
  test('Englisch', () => checkSubject('Englisch', explainEnglish));
  test('Logik', () => checkSubject('Logik', explainLogic));

  group('Sachunterricht: eigene Einträge', () {
    test('jede Frage der Fragenbank hat einen Eintrag', () {
      final missing = <String>[
        for (final q in [
          ...scienceExtensionQuestions,
          ...scienceQualityExtensionQuestions,
          ...scienceVarietyQuestions,
        ])
          if (scienceNoteFor(q.prompt) == null &&
              !_generatedScience.any((r) => r.hasMatch(q.prompt)))
            '${q.unit}: ${q.prompt}',
        for (final fact in austriaFacts)
          if (scienceNoteFor(fact[0]) == null) 'Österreich-Reise: ${fact[0]}',
        for (final r in adventureRiddles)
          if (riddleNoteFor('${r[1]} ${r[2]} ${r[3]}') == null)
            'Wer bin ich?: ${r[0]}',
      ];
      expect(missing, isEmpty, reason: missing.join('\n'));
    });

    test('auch die im Generator eingebauten Fragen haben einen Eintrag', () {
      final missing = <String>{};
      for (final task in _wide('Sachunterricht', perUnit: 220)) {
        final p = task.prompt.trim();
        if (_generatedScience.any((r) => r.hasMatch(p))) continue;
        final head = _riddleHead.firstMatch(p);
        final found = head != null
            ? riddleNoteFor(p.substring(head.end)) != null
            : scienceNoteFor(p) != null;
        if (!found) missing.add('${task.unit}: $p');
      }
      expect(missing, isEmpty, reason: missing.join('\n'));
    });

    test('jeder Eintrag wird verwendet, sicher und ohne Rückfall', () {
      final faults = <String>[];
      final tasks = _wide('Sachunterricht', perUnit: 220);
      _writeWide('Sachunterricht', tasks, explainScience);
      for (final task in tasks) {
        final e = explainScience(task);
        if (e == null) {
          faults.add('keine Erklärung: ${task.prompt}');
          continue;
        }
        final problems = LumoExplainGuard.problems(task, e);
        if (problems.isNotEmpty) {
          faults.add('${task.prompt} (${task.answer}): ${problems.join('; ')}');
        }
        final p = task.prompt.trim();
        final head = _riddleHead.firstMatch(p);
        final nudge = head != null
            ? riddleNoteFor(p.substring(head.end))?.nudge
            : scienceNoteFor(p)?.nudge;
        if (nudge != null && e.steps[2] != nudge) {
          faults.add('Eintrag nicht verwendet: ${task.prompt} '
              '(${task.answer}) → ${e.steps[2]}');
        }
      }
      expect(faults, isEmpty, reason: faults.take(30).join('\n'));
    });

    test('verschiedene Fragen bekommen verschiedene Stufen', () {
      _expectDistinct(_wide('Sachunterricht', perUnit: 220), explainScience);
    });
  });

  group('Englisch: eigene Einträge', () {
    test('jedes Wort und jeder Satz des Wortschatzes hat einen Eintrag', () {
      final missing = <String>{};
      for (final units in englishVocabularyExtensions.values) {
        for (final unit in units.entries) {
          for (final pair in unit.value.entries) {
            // Gleich lautende Wörter (Hand, Tiger) werden nie gefragt.
            if (pair.key.toLowerCase() == pair.value.toLowerCase()) continue;
            final found = _englishSentence.hasMatch(pair.key)
                ? englishSentenceFor(pair.key) != null
                : englishNoteFor(pair.key) != null;
            if (!found) missing.add('${unit.key}: ${pair.key}');
          }
        }
      }
      // Der Grundwortschatz liegt privat im Generator: über Ziehungen prüfen.
      for (final task in _wide('Englisch', perUnit: 400)) {
        if (_englishEntry(task).third == null) {
          missing.add('${task.unit}: ${_englishOf(task)}');
        }
      }
      expect(missing, isEmpty, reason: missing.join('\n'));
    });

    test('jeder Eintrag wird verwendet, sicher und ohne Rückfall', () {
      final faults = <String>{};
      final used = <String>{};
      final tasks = _wide('Englisch', perUnit: 400);
      _writeWide('Englisch', tasks, explainEnglish);
      for (final task in tasks) {
        final e = explainEnglish(task);
        if (e == null) {
          faults.add('keine Erklärung: ${task.prompt}');
          continue;
        }
        final problems = LumoExplainGuard.problems(task, e);
        if (problems.isNotEmpty) {
          faults.add('${task.prompt} (${task.answer}): ${problems.join('; ')}');
        }
        used.add(_englishOf(task).trim());
        final entry = _englishEntry(task);
        if (entry.first != null && e.steps[0] != entry.first) {
          faults.add('Eintrag nicht verwendet (Stufe 1): ${task.prompt} '
              '(${task.answer}) → ${e.steps[0]}');
        }
        if (entry.third != null && e.steps[2] != entry.third) {
          faults.add('Eintrag nicht verwendet (Stufe 3): ${task.prompt} '
              '(${task.answer}) → ${e.steps[2]}');
        }
      }
      final unused = [
        ...englishNotes.keys,
        ...englishSentences.keys,
      ].where((key) => !used.contains(key)).toList();
      expect(faults, isEmpty, reason: faults.take(40).join('\n'));
      expect(unused, isEmpty, reason: 'Einträge ohne Aufgabe: $unused');
    });

    test('verschiedene Fragen bekommen verschiedene Stufen', () {
      _expectDistinct(_wide('Englisch', perUnit: 400), explainEnglish);
    });
  });

  group('Logik: eigener Denkweg je Aufgabenart', () {
    test('jede Aufgabe wird erkannt, sicher und ohne Rückfall', () {
      final faults = <String>{};
      final tasks = _wide('Logik', perUnit: 300);
      _writeWide('Logik', tasks, explainLogic);
      for (final task in tasks) {
        final e = explainLogic(task);
        if (e == null) {
          faults.add('keine Erklärung: ${task.prompt}');
          continue;
        }
        final problems = LumoExplainGuard.problems(task, e);
        if (problems.isNotEmpty) {
          faults.add('${task.prompt} (${task.answer}): ${problems.join('; ')}');
        }
        if (e.way == 'Angabe für Angabe prüfen') {
          faults.add('Rückfall: ${task.prompt}');
        }
        // „Was passt nicht?“: Jede Gruppe hat eine eigene Beschreibung.
        if (task.unit == 'Was passt nicht?' &&
            !e.steps[2].contains(RegExp(r'^(Mit drei|Drei) der '))) {
          faults.add('Gruppe ohne Beschreibung: ${task.prompt}');
        }
      }
      expect(faults, isEmpty, reason: faults.take(40).join('\n'));
    });

    test('jede Gruppe aus „Was passt nicht?“ ist bekannt', () {
      expect(adventureCategories.length, 10);
      final seen = <String>{};
      for (final task in _wide('Logik', perUnit: 300)) {
        if (task.unit != 'Was passt nicht?') continue;
        seen.add(explainLogic(task)!.steps[2].split('.').first);
      }
      expect(seen.length, adventureCategories.length);
    });

    test('verschiedene Fragen bekommen verschiedene Stufen', () {
      _expectDistinct(_wide('Logik', perUnit: 300), explainLogic);
    });
  });
}
