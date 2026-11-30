import 'dart:io';

import '../../lib/core/lumo_brain.dart';
import '../../lib/domain/learning/local_teacher_math.dart';
import '../../lib/features/teacher_mode/local_teacher_picture.dart';

/// A real local tutor regression. Run directly with the pinned Dart SDK.
void main() {
  var checks = 0;
  final failures = <String>[];
  void check(String name, bool pass) {
    checks++;
    if (!pass) failures.add(name);
  }

  final brain = LumoBrain.instance;
  for (final entry in <String, String>{
    'Was ist 3 plus 5?': '8',
    'Sag mir die Antwort auf 3 plus 5': '8',
    '12 : 3': '4',
    '8 - 3': '5',
    '4 mal 6': '24',
  }.entries) {
    final reply = brain.ask(entry.key, topicId: 'm1_plus10');
    check('supported: ${entry.key}',
        reply.confident && reply.text.contains(entry.value));
  }
  for (final question in [
    '1,5 + 2',
    '1.5 + 2',
    '-3 + 5',
    '−3 + 5',
    '2 + 3 * 4',
    '2 + 3 = 9',
    '1/2 + 3/4',
    '12 : 3 : 2',
    '3 + 2 Äpfel',
    '12 + 7 Uhr',
    '3 + 5 und 4 + 2',
    '999999999999999999999999 + 1',
  ]) {
    try {
      final reply = brain.ask(question, topicId: 'm1_plus10');
      check('does not silently solve a substring: $question', !reply.confident);
    } catch (error) {
      check('does not throw on input: $question ($error)', false);
    }
  }
  for (final entry in <String, String>{
    'Umfang Quadrat Seite 5': '20 Längeneinheiten',
    'Was ist der Umfang eines Quadrats mit Seitenlänge 5 cm?': '20 cm',
    'Fläche Quadrat Seite 5 cm': '25 cm²',
    'Umfang Rechteck Seiten 3 cm und 5 cm': '16 cm',
    'Umfang Rechteck Seiten 3 cm und 3 cm': '12 cm',
    'Flächeninhalt Rechteck 3 und 5 m': '15 m²',
    'Die Hälfte von 5': '2,5 + 2,5 = 5',
    'Halbiere 8': '4 + 4 = 8',
    'Das Doppelte von 7': '7 + 7 = 14',
    '7 : 3': '2 Rest 1',
    '5 : 0': 'Durch 0 können wir nicht teilen',
    '2 - 7': '−5',
  }.entries) {
    final actual =
        LocalTeacherMath.explain(entry.key)?.replaceAll('= -', '= −');
    check('exact local explanation: ${entry.key}',
        actual != null && actual.contains(entry.value));
  }
  check(
      'square-shaped rectangle has no false long/short-side claim',
      LocalTeacherMath.explain('Umfang Rechteck Seiten 3 cm und 3 cm')!
          .contains('gegenüberliegende Seiten gleich lang'));
  for (final question in [
    'Umfang Quadrat Seite 2,5 cm',
    'Fläche Quadrat Seite -5',
    'Umfang Rechteck Seiten 3 cm und 5 m',
    'Fläche Rechteck 3 und 5 und 7',
    'Umfang Quadrat Seite 5 Fläche 25',
    'Die Hälfte von 5,5',
    'Das Doppelte von -5',
    'Fläche Quadrat Seite 0',
    'Diagonale Quadrat Seite 5',
    '3 + 5 = 9',
  ]) {
    check('unsupported geometry or arithmetic is not guessed: $question',
        LocalTeacherMath.explain(question) == null);
  }
  for (final entry in LocalTeacherPicture.pictures.entries) {
    final picture = LocalTeacherPicture.forPrompt('Zeig mir ${entry.key}');
    check('local topic is actually reachable: ${entry.key}',
        picture != null && picture.asset == entry.value.asset);
    check('original picture exists: ${entry.key}',
        File(entry.value.asset).existsSync());
    check('picture never uses a network URI: ${entry.key}',
        !entry.value.asset.contains('://'));
  }
  check('unavailable pictures are not replaced with the wrong motif',
      LocalTeacherPicture.forPrompt('Zeig mir einen Gletscher') == null);
  check(
      'a personal phrase never becomes an image URL',
      LocalTeacherPicture.forPrompt('Ich heiße Frida. Zeig mir eine Katze')
              ?.asset ==
          'assets/lumo_design/task_objects/katze.webp');
  for (final failure in failures) {
    stderr.writeln('FAIL: $failure');
  }
  stdout.writeln('Local tutor arithmetic: $checks checks, '
      '${failures.length} failures.');
  if (failures.isNotEmpty) exitCode = 1;
}
