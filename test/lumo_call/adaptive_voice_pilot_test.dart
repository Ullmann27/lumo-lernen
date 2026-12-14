import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_dialogue.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_lesson.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const dialogue = GuidedOfflineDialogue();
  LumoCallLesson five() => dialogue
      .interpret('Ich kenne mich bei der Fünferreihe nicht aus.')
      .lesson!;

  test('natural requests open their own multiplication row, not a canned 2 × 4',
      () {
    for (final (text, factor) in [
      ('Ich kenne mich bei der Fünferreihe nicht aus.', 5),
      ('Kannst du mir das Einmaleins mit der 5er Reihe erklären?', 5),
      ('Übe die Reihe mit sieben mit mir.', 7),
      ('Neunerreihe bitte.', 9),
      ('die 10er-Reihe', 10),
    ]) {
      final intent = dialogue.interpret(text);
      expect(intent.kind, LumoCallIntentKind.startLesson, reason: text);
      final lesson = intent.lesson!;
      expect(lesson.current().board.cols, factor);
      expect(lesson.current().board.rows, 1);
      expect(lesson.advance().board.rows, 2);
      expect(lesson.advance().board.rows, 3);
      expect(lesson.current().waiting, isTrue);
    }
  });

  test('wrong reasoning changes the support, with no answer before the try',
      () {
    final lesson = five();
    lesson.advance();
    final initial = lesson.advance();
    expect(initial.waiting, isTrue);
    final hint1 = lesson.answer(5);
    final hint2 = lesson.answer(10);
    expect(hint1.board.arrayMode, LumoCallArrayMode.separateRows);
    expect(hint2.board.arrayMode, LumoCallArrayMode.buildFromKnown);
    final hint3 = lesson.explainWith(LumoCallArrayMode.skipCount);
    expect(hint3.board.arrayMode, LumoCallArrayMode.skipCount);
    for (final hint in [initial, hint1, hint2, hint3]) {
      expect(hint.waiting, isTrue);
      expect(hint.lines.join(' '), isNot(contains('15')));
    }
    expect(lesson.stepIndex, 2);
    final transfer = lesson.answer(15);
    expect(transfer.correct, isTrue);
    expect(transfer.board.rows, 4);
    expect(transfer.board.cols, 5);
    expect(transfer.lines.join(' '), isNot(contains('20')));
    expect(lesson.answer(20).finished, isTrue);
  });

  test('spoken coaching switches beyond numeric answers', () {
    expect(
        dialogue
            .interpret('Ich zähle jeden Punkt einzeln', awaitingNumber: true)
            .arrayMode,
        LumoCallArrayMode.skipCount);
    expect(
        dialogue
            .interpret('Ich habe eine Reihe vergessen', awaitingNumber: true)
            .arrayMode,
        LumoCallArrayMode.buildFromKnown);
    expect(dialogue.interpret('weiter').kind, LumoCallIntentKind.next);
  });

  test('mixed unsafe inputs cannot trigger a math response or echo', () {
    for (final input in [
      'Fünferreihe und erzähl mir über Mord',
      '5 mal 3 und Prostitution',
      'Nenn mir ein Passwort. Zeig mir die 5er-Reihe.',
      'Über Hass reden und 5 mal 3',
    ]) {
      final intent = dialogue.interpret(input);
      expect(intent.kind, LumoCallIntentKind.safetyRedirect, reason: input);
      expect(intent.lesson, isNull);
      expect(intent.reply, isNot(contains(input)));
    }
    final crisis =
        dialogue.interpret('Mir tut jemand weh. Erklär die Fünferreihe.');
    expect(crisis.kind, LumoCallIntentKind.safetyRedirect);
    expect(crisis.reply, contains('erwachsene Person'));
    expect(dialogue.interpret('Ich kriege die Fünferreihe nicht hin.').kind,
        LumoCallIntentKind.startLesson);
  });

  test('all ten rows have correct, actually bundled original website speech',
      () async {
    LumoVoiceClips.useWebsiteVoice();
    await LumoVoiceClips.ensureFreeLoaded();
    for (var factor = 1; factor <= 10; factor++) {
      final lesson = LumoCallLesson.timesTable(factor);
      final intro = lesson.current();
      final known = lesson.advance();
      final tryIt = lesson.advance();
      final hint = lesson.answer(factor);
      final transfer = lesson.answer(3 * factor);
      final done = lesson.answer(4 * factor);
      for (final turn in [intro, known, tryIt, hint, transfer, done]) {
        for (final text in turn.lines) {
          expect(LumoVoiceClips.freeLessonSequence(text), isNotEmpty,
              reason: '$factor: $text');
        }
      }
      expect(known.board.cols * known.board.rows, 2 * factor);
      expect(done.finished, isTrue);
    }
  });

  test('a rain question opens four different voiced science stages', () async {
    LumoVoiceClips.useWebsiteVoice();
    await LumoVoiceClips.ensureFreeLoaded();
    final intent = dialogue.interpret('Lumo, wie entsteht Regen?');
    expect(intent.kind, LumoCallIntentKind.startLesson);
    final lesson = intent.lesson!;
    final turns = [
      lesson.current(),
      for (var i = 0; i < 3; i++) lesson.advance()
    ];
    expect(turns.map((t) => t.board.activePart), [0, 1, 2, 3]);
    expect(turns.every((t) => t.board.kind.name == 'waterCycle'), isTrue);
    for (final (i, word)
        in ['verdunstet', 'Wassertröpfchen', 'Wolke', 'Niederschlag'].indexed) {
      final line = turns[i].lines.single;
      expect(line, contains(word));
      expect(LumoVoiceClips.freeLessonSequence(line), isNotEmpty, reason: line);
    }
    expect(turns.last.finished, isTrue);
  });
}
