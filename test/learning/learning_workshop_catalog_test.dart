import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/curriculum/primary_activity_catalog.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_catalog.dart';
import 'package:lumo_lernen/features/learning_modules/learning_module_registry.dart';

void main() {
  test(
    '164 authored guides retain complete examples and real exercise targets',
    () {
      expect(WorkshopCatalog.guides.length, 164);
      expect(WorkshopCatalog.guides.map((g) => g.id).toSet().length, 164);
      for (var grade = 1; grade <= 4; grade++) {
        final guides = WorkshopCatalog.guides
            .where((g) => g.grade == grade)
            .toList();
        expect(guides.length, const [50, 41, 35, 38][grade - 1]);
        expect(
          guides.map((g) => g.subject).toSet(),
          containsAll(Curriculum.exerciseSubjectsForGrade(grade)),
        );
        for (final guide in guides) {
          expect(
            Curriculum.unitsForGrade(
              guide.subject,
              grade,
              currentGradeOnly: true,
            ),
            contains(guide.unit),
            reason: guide.id,
          );
          expect(guide.steps.length, greaterThanOrEqualTo(3));
          for (final step in guide.steps) {
            expect(step.title.trim(), isNotEmpty);
            expect(step.text.trim(), isNotEmpty);
            expect(step.model, isNotEmpty);
          }
          expect(guide.mistake, isNotEmpty);
          expect(guide.challenge, isNotEmpty);
          expect(guide.answerExplanation, isNotEmpty);
          expect(guide.answers.every(guide.accepts), isTrue, reason: guide.id);
          expect(guide.accepts('  '), isFalse);
        }
      }
    },
  );

  test('all twenty direct module entries target existing builders', () {
    final ids = WorkshopCatalog.modules.map((e) => e.moduleId).toSet();
    expect(ids, LearningModuleRegistry.registeredTopicIds);
    expect(
      WorkshopCatalog.modules.every(
        (e) =>
            e.kind == WorkshopKind.interactive && e.grade >= 1 && e.grade <= 4,
      ),
      isTrue,
    );
  });

  test(
    'all sixty existing projects remain individually reachable in their own class',
    () {
      final activities = <String>{};
      for (var grade = 1; grade <= 4; grade++) {
        final entries = WorkshopCatalog.forGrade(grade, enrolledGrade: grade);
        expect(entries.map((e) => e.id).toSet().length, entries.length);
        for (final entry in entries.where(
          (e) => e.kind == WorkshopKind.activity,
        )) {
          expect(entry.activity!.grade, grade);
          expect(entry.subject, entry.activity!.subject);
          activities.add(entry.activity!.id);
        }
      }
      expect(activities, PrimaryActivityCatalog.all.map((a) => a.id).toSet());
      expect(activities.length, 60);
    },
  );

  test(
    'cross-grade browsing cannot launch profile-scoped native modules or locked labs',
    () {
      for (var grade = 1; grade <= 4; grade++) {
        final entries = WorkshopCatalog.forGrade(grade, enrolledGrade: 1);
        if (grade != 1) {
          expect(
            entries.where((e) => e.kind == WorkshopKind.interactive),
            isEmpty,
          );
        }
        expect(
          entries
              .where((e) => e.lab != null)
              .every((e) => e.lab!.minimumGrade <= 1),
          isTrue,
        );
        expect(
          entries
              .where((e) => e.kind == WorkshopKind.practice)
              .every((e) => e.grade == grade),
          isTrue,
        );
      }
      final fourth = WorkshopCatalog.forGrade(4, enrolledGrade: 1);
      expect(fourth.any((e) => e.id == 'guide-g4-fraction'), isTrue);
      expect(fourth.any((e) => e.id == 'lab-fractions'), isFalse);
    },
  );

  test(
    'search handles case, umlauts, multiple words and explicit empty results',
    () {
      final fourth = WorkshopCatalog.forGrade(4, enrolledGrade: 4);
      expect(
        WorkshopCatalog.search(fourth, query: 'BRUECHE').map((e) => e.id),
        contains('guide-g4-fraction'),
      );
      expect(
        WorkshopCatalog.search(
          fourth,
          query: 'mathematik teile',
          kind: WorkshopKind.explanation,
        ).map((e) => e.id),
        contains('guide-g4-fraction'),
      );
      expect(
        WorkshopCatalog.search(fourth, query: 'sicherlichkeinlernwort'),
        isEmpty,
      );
      final first = WorkshopCatalog.forGrade(1, enrolledGrade: 1);
      expect(
        WorkshopCatalog.search(first, query: 'zehnerbruecke').map((e) => e.id),
        contains('lab-bridge'),
      );
      expect(
        WorkshopCatalog.search(
          first,
          subject: 'Musik',
        ).every((e) => e.kind == WorkshopKind.activity),
        isTrue,
      );
    },
  );

  test(
    'spelling self-check preserves required capitals and decimals are marked as extension',
    () {
      final capitals = WorkshopCatalog.guides.singleWhere(
        (g) => g.id == 'guide-g1-capitals',
      );
      expect(capitals.accepts('Katze'), isTrue);
      expect(capitals.accepts('katze'), isFalse);
      final greeting = WorkshopCatalog.guides.singleWhere(
        (g) => g.id == 'guide-g1-english',
      );
      expect(greeting.accepts('Hello!'), isTrue);
      final punctuation = WorkshopCatalog.guides.singleWhere(
        (g) => g.id == 'guide-g4-spelling',
      );
      expect(punctuation.accepts('?'), isTrue);
      expect(punctuation.accepts('!'), isFalse);
      final decimal = WorkshopCatalog.guides.singleWhere(
        (g) => g.id == 'guide-g4-decimal',
      );
      expect(decimal.extension, isTrue);
      expect(decimal.accepts(' 150 Cent '), isTrue);
      expect(decimal.accepts('15'), isFalse);
      expect(
        WorkshopCatalog.forGrade(4, enrolledGrade: 4)
            .where((entry) => entry.unit == 'Dezimalzahlen')
            .every((entry) => entry.extension),
        isTrue,
      );
    },
  );
}
