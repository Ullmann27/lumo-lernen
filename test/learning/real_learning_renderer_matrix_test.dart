import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';
import 'package:lumo_lernen/features/learning/adapters/legacy_lumo_task_adapter.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_catalog.dart';
import 'package:lumo_lernen/features/learning/renderers/adaptive_task_renderer.dart';
import 'package:lumo_lernen/features/learning/renderers/pictogram_task_prompt.dart';
import 'package:lumo_lernen/features/learning/renderers/reading_passage_card.dart';
import 'package:lumo_lernen/features/learning/renderers/shape_trace_task_renderer.dart';
import 'package:lumo_lernen/features/learning/renderers/writing_task_renderer.dart';
import 'package:lumo_lernen/features/learning/widgets/data_chart_workbench.dart';
import 'package:lumo_lernen/features/learning/widgets/inquiry_workbench.dart';
import 'package:lumo_lernen/features/learning/widgets/interactive_task_workspace.dart';
import 'package:lumo_lernen/features/learning/widgets/language_example_board.dart';
import 'package:lumo_lernen/features/learning/widgets/math_explanation_film.dart';
import 'package:lumo_lernen/features/learning/widgets/story_math_workbench.dart';
import 'package:lumo_lernen/features/learning/widgets/symmetry_workbench.dart';

void main() {
  testWidgets('one narrow and one wide live renderer sample per exact topic',
      (tester) async {
    final outputPath = Platform.environment['LUMO_MATRIX_PATH'];
    const adapter = LegacyLumoTaskAdapter();
    final entries = <Map<String, Object?>>[];
    for (var grade = 1; grade <= 4; grade++) {
      for (final subject in Curriculum.exerciseSubjectsForGrade(grade)) {
        for (final unit in Curriculum.unitsForGrade(subject, grade,
            currentGradeOnly: true)) {
          final samples = <Map<String, Object?>>[];
          for (final (width, seed) in [(344.0, 0), (690.0, 17)]) {
            await tester.binding.setSurfaceSize(Size(width, 882));
            final entry = ExerciseFactory(seed: seed).nextExact(
                grade: grade,
                subject: subject,
                unit: unit,
                currentGradeOnly: true);
            final task = adapter.toTaskInstance(
                task: entry,
                childId: 'offline-qa',
                difficulty: grade,
                now: DateTime(2026, 12, 2));
            final events = <TaskWorkspaceInteraction>[];
            await tester.pumpWidget(MaterialApp(
              home: Scaffold(
                body: SingleChildScrollView(
                  child: AdaptiveTaskRenderer(
                    key: ValueKey('$grade/$subject/$unit/$seed'),
                    task: task,
                    reduceMotion: true,
                    onInteraction: events.add,
                  ),
                ),
              ),
            ));
            await tester.pump();
            final issue = tester.takeException();
            final descriptors = [
              if (find.byType(WritingTaskRenderer).evaluate().isNotEmpty)
                'writingCanvas',
              if (find.byType(ShapeTraceTaskRenderer).evaluate().isNotEmpty)
                'shapeTrace',
              if (find.byType(DataChartObservations).evaluate().isNotEmpty)
                'dataChart',
              if (find.byType(ReadingPassageCard).evaluate().isNotEmpty)
                'readingPassage',
              if (find.byType(PictogramTaskPrompt).evaluate().isNotEmpty)
                'pictogramPrompt',
              if (find.byType(StoryMathWorkbench).evaluate().isNotEmpty)
                'storyMath',
              if (find.byType(SymmetryWorkbench).evaluate().isNotEmpty)
                'symmetry',
              if (find.byType(InquiryWorkbench).evaluate().isNotEmpty)
                'inquiry',
              if (find.byType(LanguageExampleBoard).evaluate().isNotEmpty)
                'languageExample',
              if (find.byType(MathExplanationFilm).evaluate().isNotEmpty)
                'mathFilm',
            ];
            samples.add({
              'widthDp': width,
              'seed': seed,
              'generatorVisual': entry.visual,
              'adaptedVisual': task.visualPayload.type.name,
              'taskType': task.taskType.name,
              'workspaceKind': events.lastOrNull?.visibleState['kind'],
              'widgets': descriptors,
              if (issue != null) 'widgetException': '$issue',
            });
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
          }
          entries.add({
            'grade': grade,
            'subject': subject,
            'unit': unit,
            'samples': samples
          });
        }
      }
    }
    await tester.binding.setSurfaceSize(null);
    final guides = WorkshopCatalog.guides
        .map((guide) => {
              'id': guide.id,
              'grade': guide.grade,
              'subject': guide.subject,
              'unit': guide.unit,
              'title': guide.title,
              'model': guide.model?.runtimeType.toString(),
              'authoredSteps': guide.steps.length,
              'alternativeSteps': guide.alternativeSteps.length,
              'responseHints': guide.responseHints.length,
            })
        .toList();
    if (outputPath != null) {
      final directory = Directory(outputPath)..createSync(recursive: true);
      final out = File('${directory.path}/lumo-visual-matrix.json');
      out.writeAsStringSync(const JsonEncoder.withIndent('  ').convert({
        'scope':
            'Shared Flutter task renderer widget tests, not Android device runs. Workshop guides read from the registry, not individually opened.',
        'entries': entries,
        'workshopGuides': guides,
      }));
    }
    expect(entries, hasLength(238));
    expect(guides, hasLength(238));
    final samples = entries
        .expand((entry) => entry['samples']! as List<Map<String, Object?>>);
    expect(samples.where((row) => row.containsKey('widgetException')), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 4)));
}
