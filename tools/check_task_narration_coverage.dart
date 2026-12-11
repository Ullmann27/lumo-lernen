import 'dart:convert';
import 'dart:io';
import '../lib/core/school_exercise_generator.dart';
import '../lib/features/learning/lumo_task_narration.dart';

String key(String text) =>
    text.toLowerCase().replaceAll(RegExp(r'[^a-z0-9äöüß]+'), ' ').trim();

bool covered(String text, Map<String, String> catalog) {
  final exact = catalog[key(text)];
  if (exact != null && LumoTaskNarration.matchesRecording(text, [exact])) {
    return true;
  }
  final parts = text.trim().split(RegExp(r'(?<=[.!?])\s+'));
  if (parts.length < 2 || parts.length > 8) return false;
  final ok = {parts.length};
  for (var i = parts.length - 1; i >= 0; i--) {
    for (var end = i + 1; end <= parts.length; end++) {
      final candidate = parts.sublist(i, end).join(' ');
      final clip = catalog[key(candidate)];
      if (ok.contains(end) &&
          clip != null &&
          LumoTaskNarration.matchesRecording(candidate, [clip])) {
        ok.add(i);
        break;
      }
    }
  }
  return ok.contains(0);
}

void main(List<String> args) {
  if (args.isEmpty || args.length > 2) {
    throw ArgumentError(
        'Pass the lumo_free asset directory and optional recording queue JSON path.');
  }
  final queue = <String, Map<String, Object>>{};
  final spoken = <String, String>{};
  for (final name in ['website', 'website_lessons']) {
    final catalog =
        jsonDecode(File('${args.first}/$name.json').readAsStringSync())
            as Map<String, dynamic>;
    for (final row in (catalog['clips'] as Map).values) {
      final audio = File('${args.first}/${row['id']}.m4a');
      if (row['id'].toString().startsWith('web_') &&
          audio.existsSync() &&
          audio.lengthSync() > 0) {
        spoken[key(row['text'] as String)] = row['text'] as String;
      }
    }
  }
  final matrix = <Object>[], broken = <Object>[];
  for (var grade = 1; grade <= 4; grade++) {
    for (final subject in Curriculum.exerciseSubjectsForGrade(grade)) {
      final units = Curriculum.unitsForGrade(subject, grade)
          .where((unit) => unit != 'Alle')
          .toList();
      var samples = 0, originals = 0, originalOrEquivalent = 0;
      final gaps = <String>[];
      for (final unit in units) {
        final factory = ExerciseFactory(seed: grade * 7939 + subject.length);
        var unitSamples = 0, unitOriginals = 0;
        for (var n = 0; n < 8; n++) {
          try {
            final task =
                factory.nextExact(grade: grade, subject: subject, unit: unit);
            final prompt = LumoTaskNarration.read(task.prompt);
            if (prompt.isEmpty) throw StateError('Leerer Aufgabentext');
            if (prompt != task.prompt.trim())
              throw StateError('Abweichender Aufgabentext');
            unitSamples++;
            if (covered(prompt, spoken)) unitOriginals++;
            final alternatives =
                LumoTaskNarration.recordingAlternatives(prompt);
            if (alternatives.any((candidate) => covered(candidate, spoken))) {
              originalOrEquivalent++;
            } else if (args.length == 2) {
              // No profile, input, recordings or answers ever enter this list.
              // Only queue prompts authored/generated locally by ExerciseFactory.
              final spokenText = alternatives.last;
              queue.putIfAbsent(
                  spokenText,
                  () => {
                        'grade': grade,
                        'subject': subject,
                        'unit': unit,
                        'text': prompt,
                        'spoken_text': spokenText,
                      });
            }
          } catch (e) {
            broken.add({
              'grade': grade,
              'subject': subject,
              'unit': unit,
              'sample': n,
              'error': '$e'
            });
          }
        }
        samples += unitSamples;
        originals += unitOriginals;
        if (unitOriginals < unitSamples) gaps.add(unit);
      }
      matrix.add({
        'grade': grade,
        'subject': subject,
        'units': units.length,
        'samples': samples,
        'originals': originals,
        'withSafeAliases': originalOrEquivalent,
        'unitsWithGaps': gaps
      });
    }
  }
  if (args.length == 2) {
    File(args[1]).writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert(queue.values.toList()));
  }
  print(const JsonEncoder.withIndent('  ').convert({
    'voiceClipsWithAudio': spoken.length,
    'matrix': matrix,
    'generatorErrors': broken
  }));
}
