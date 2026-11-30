import 'dart:io';

import '../../lib/core/lumo_brain.dart';

/// The original 17-case regression, with its exact questions and assertions.
/// Imports only the Brain from the app so both the original and fixed source
/// can be tested using this identical standalone Dart file.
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
  for (final failure in failures) {
    stderr.writeln('FAIL: $failure');
  }
  stdout.writeln('Local tutor arithmetic: $checks checks, '
      '${failures.length} failures.');
  if (failures.isNotEmpty) exitCode = 1;
}
