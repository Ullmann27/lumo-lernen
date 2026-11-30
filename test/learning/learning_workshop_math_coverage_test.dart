import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_catalog.dart';

void main() {
  test('the seven-o-clock question explicitly fixes the morning context', () {
    final guide = WorkshopCatalog.guides.singleWhere(
      (guide) => guide.id == 'guide-g1-continuity-zeit',
    );
    expect(guide.challenge, startsWith('Am Morgen'));
    expect(guide.accepts('7:00'), isTrue);
    expect(guide.accepts('07:00'), isTrue);
    expect(guide.accepts('19:00'), isFalse);
    expect(guide.answerExplanation, contains('am Abend wäre es 19 Uhr'));
  });

  test('each current mathematics unit has an authored reachable explanation', () {
    var unitsChecked = 0;
    for (var grade = 1; grade <= 4; grade++) {
      final units = Curriculum.unitsForGrade(
        'Mathematik',
        grade,
        currentGradeOnly: true,
      );
      for (final unit in units) {
        final guides = WorkshopCatalog.guides.where(
          (guide) =>
              guide.grade == grade &&
              guide.subject == 'Mathematik' &&
              guide.unit == unit,
        );
        expect(guides, isNotEmpty, reason: 'Klasse $grade: $unit');
        for (var enrolledGrade = 1; enrolledGrade <= 4; enrolledGrade++) {
          final entries = WorkshopCatalog.forGrade(
            grade,
            enrolledGrade: enrolledGrade,
          );
          for (final guide in guides) {
            final matches = entries.where((entry) => entry.id == guide.id);
            expect(matches, hasLength(1));
            expect(matches.single.guide, same(guide));
            expect(matches.single.kind, WorkshopKind.explanation);
          }
        }
        unitsChecked++;
      }
    }
    expect(unitsChecked, 65);
  });

  test('alternative reasoning and precise feedback are present in new guides', () {
    final added = WorkshopCatalog.guides.where(
      (guide) => RegExp(r'^guide-g[1-4]-continuity-').hasMatch(guide.id),
    );
    expect(added, hasLength(53));
    for (final guide in added) {
      expect(guide.steps, hasLength(3), reason: guide.id);
      expect(guide.alternativeSteps, hasLength(2), reason: guide.id);
      expect(guide.responseHints, isNotEmpty, reason: guide.id);
      for (final step in guide.alternativeSteps) {
        expect(step.title.trim(), isNotEmpty);
        expect(step.text.trim(), isNotEmpty);
        expect(step.model, isNotEmpty);
      }
      for (final answer in guide.answers) {
        expect(guide.accepts(answer), isTrue, reason: guide.id);
        expect(guide.explanationForError(answer), isNull, reason: guide.id);
      }
      for (final hint in guide.responseHints) {
        for (final wrong in hint.answers) {
          expect(guide.accepts(wrong), isFalse, reason: guide.id);
          expect(guide.explanationForError(wrong), hint.message);
        }
      }
      expect(
        guide.explanationForError('noch keine passende Antwort'),
        guide.mistake,
        reason: 'An unknown answer must keep the honest general explanation.',
      );
    }
  });

  test('105 minutes accepts both correct German number-word variants', () {
    final guide = WorkshopCatalog.guides.singleWhere(
      (guide) => guide.id == 'guide-g4-continuity-zeit-dauer',
    );
    expect(guide.accepts('105'), isTrue);
    expect(guide.accepts('hundertfünf'), isTrue);
    expect(guide.accepts('einhundertfünf'), isTrue);
    expect(guide.accepts('65'), isFalse);
  });
}
