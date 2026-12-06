// Run without Flutter: dart test/lumo_call/check_adult_syllable_trial.dart
import 'dart:async';

import '../../lib/domain/tutoring/lumo_call/lumo_call_syllable_trial.dart';

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

Future<void> main() async {
  const activeId = 'guided-7-2';
  const checked = ['Re', 'gen', 'bo', 'gen'];
  final task = LumoCallSyllableTask.capture(
    taskId: activeId,
    word: 'regenbogen',
    parts: checked,
  )!;
  check(task.word == 'Regenbogen', 'Canonical word not preserved');
  check(
    LumoCallSyllableTask.capture(
          taskId: activeId,
          word: 'Regenbogen',
          parts: ['Regen', 'bogen'],
        ) ==
        null,
    'Unchecked split accepted',
  );
  check(
    LumoCallSyllableTask.capture(
          taskId: '',
          word: 'Regenbogen',
          parts: checked,
        ) ==
        null,
    'Missing active ID accepted',
  );
  check(
    await task.prepare(
          verify: (_) async => 'guided-7-1',
          isCurrent: () => true,
        ) ==
        null,
    'Previous task acknowledgement accepted',
  );

  final lateResponse = Completer<String?>();
  var current = true;
  final pending = task.prepare(
    verify: (_) => lateResponse.future,
    isCurrent: () => current,
  );
  current = false;
  lateResponse.complete(activeId);
  check(await pending == null, 'Interrupted acknowledgement presented');

  final lesson = (await task.prepare(
    verify: (request) async {
      check(identical(request, task), 'Active task not sent to fake');
      return request.taskId;
    },
    isCurrent: () => true,
  ))!;
  var turn = lesson.current();
  for (var part = 0; part < checked.length; part++) {
    check(turn.board.parts.join('-') == checked.join('-'), 'Wrong board');
    check(turn.board.activePart == part, 'Wrong syllable highlighted');
    check(!turn.waiting, 'Question opened during the explanation');
    turn = lesson.advance();
  }
  check(turn.waiting && turn.board.activePart == -1, 'Not awaiting answer');
  for (var wrong = 0; wrong < 6; wrong++) {
    turn = lesson.answer(2);
    check(turn.waiting && !turn.supported, 'Wrong answer revealed solution');
    check(
      turn.lines.every((line) => !line.contains('Es sind 4')),
      'Answer announced before correct input',
    );
  }
  turn = lesson.answer(4);
  check(
    turn.correct == true && turn.finished && !turn.waiting,
    'The one question did not finish',
  );
  print(
    'PASS: exact active ID, invalid and stale acknowledgements, '
    'interrupt, four reviewed syllables, answer wait and completion.',
  );
}
