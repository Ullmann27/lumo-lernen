// Grok-Abnahme 2026-12-01: schreibt alle generierbaren Aufgaben als JSONL,
// damit sie unabhaengig (Python) gegengerechnet werden koennen.
// Laeuft nur mit LUMO_AUDIT_OUT=<pfad>; sonst uebersprungen, damit die
// normale Suite unveraendert bleibt.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';
import 'package:lumo_lernen/domain/quiz/quiz_question_bank.dart';

void main() {
  final out = Platform.environment['LUMO_AUDIT_OUT'];
  final seedsPerUnit =
      int.tryParse(Platform.environment['LUMO_AUDIT_SEEDS'] ?? '') ?? 40;
  test('Abnahme-Dump aller Generator- und Quizaufgaben', () async {
    final sink = File(out!).openWrite();
    final errors = <String>[];
    for (var grade = 1; grade <= 4; grade++) {
      for (final subject in Curriculum.exerciseSubjectsForGrade(grade)) {
        final units = <String>{
          ...Curriculum.unitsForGrade(subject, grade),
          ...Curriculum.unitsForGrade(subject, grade, currentGradeOnly: true),
        };
        for (final unit in units) {
          final factory = ExerciseFactory(seed: grade * 7919 + unit.hashCode);
          for (var i = 0; i < seedsPerUnit; i++) {
            try {
              final t = factory.nextExact(
                  grade: grade, subject: subject, unit: unit);
              sink.writeln(jsonEncode(<String, Object?>{
                'src': 'factory',
                'grade': grade,
                'subject': subject,
                'unit': unit,
                'prompt': t.prompt,
                'choices': t.choices,
                'answer': t.answer,
                'explanation': t.explanation,
                'visual': t.visual,
                'handwriting': t.handwriting,
              }));
            } catch (e) {
              errors.add('$grade/$subject/$unit: $e');
              sink.writeln(jsonEncode(<String, Object?>{
                'src': 'factory-error',
                'grade': grade,
                'subject': subject,
                'unit': unit,
                'error': '$e',
              }));
              break;
            }
          }
        }
      }
      const bank = QuizQuestionBank();
      for (var r = 0; r < 120; r++) {
        for (final q in bank.generateGameQuestions(
            grade: grade, random: math.Random(r * 31 + grade))) {
          sink.writeln(jsonEncode(<String, Object?>{
            'src': 'quiz',
            'grade': grade,
            'subject': q.subject,
            'id': q.id,
            'prompt': q.prompt,
            'choices': q.options,
            'answer': q.correctAnswer,
            'explanation': q.explanation,
            'hint': q.hint,
          }));
        }
      }
    }
    await sink.flush();
    await sink.close();
    // ignore: avoid_print
    print('DUMP_ERRORS=${errors.length}\n${errors.join('\n')}');
  }, skip: out == null ? 'nur fuer die Abnahme (LUMO_AUDIT_OUT setzen)' : false,
      timeout: const Timeout(Duration(minutes: 30)));
}
