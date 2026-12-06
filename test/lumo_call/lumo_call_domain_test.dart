import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_dialogue.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_lesson.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_parent_policy.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('LumoCallSession', () {
    test('verwirft verspätete Antworten nach Unterbrechen und Auflegen', () {
      final s = LumoCallSession();
      final t1 = s.begin();
      expect(s.moveTo(LumoCallPhase.processing), isTrue);
      s.interrupt();
      expect(s.accepts(t1), isFalse);
      expect(s.phase, LumoCallPhase.ready);
      final t2 = s.begin();
      s.hangUp();
      expect(s.accepts(t2), isFalse);
      expect(s.moveTo(LumoCallPhase.ready), isFalse);
      expect(s.ended, isTrue);
    });

    test('Hintergrund stoppt Aufnahme und Fortsetzen startet sie nie', () {
      final s = LumoCallSession();
      s.moveTo(LumoCallPhase.listening);
      s.onBackground();
      expect(s.phase, LumoCallPhase.paused);
      expect(s.resume(), isTrue);
      expect(s.phase, LumoCallPhase.ready);
    });

    test('Pause merkt sich das Warten auf eine Antwort', () {
      final s = LumoCallSession();
      s.moveTo(LumoCallPhase.awaitingAnswer);
      s.onBackground();
      s.resume();
      expect(s.phase, LumoCallPhase.awaitingAnswer);
    });

    test('ungültige Übergänge ändern nichts', () {
      final s = LumoCallSession();
      s.moveTo(LumoCallPhase.paused);
      expect(s.moveTo(LumoCallPhase.listening), isFalse);
      expect(s.phase, LumoCallPhase.paused);
    });
  });

  group('LumoCallParentPolicy', () {
    test('ist standardmäßig nicht freigegeben', () {
      const p = LumoCallParentPolicy();
      expect(p.canStart(Duration.zero), isFalse);
      expect(p.micApproved, isFalse);
      expect(p.externalProcessingApproved, isFalse);
    });

    test('Restzeit und Zeitlimit', () {
      const p = LumoCallParentPolicy(
          approved: true,
          maxSession: Duration(minutes: 10),
          dailyLimit: Duration(minutes: 15));
      expect(p.allowanceFor(Duration.zero), const Duration(minutes: 10));
      expect(p.allowanceFor(const Duration(minutes: 10)),
          const Duration(minutes: 5));
      expect(p.canStart(const Duration(minutes: 15)), isFalse);
      expect(p.remainingToday(const Duration(minutes: 99)), Duration.zero);
    });

    test('Speicherung je Profil, Abschaltung und Nutzung', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = LumoCallPolicyRepository(clock: () => DateTime(2026, 12, 4));
      await repo.save('a', const LumoCallParentPolicy(approved: true));
      expect((await repo.load('a')).approved, isTrue);
      expect((await repo.load('b')).approved, isFalse);
      await repo.addUsage('a', const Duration(seconds: 90));
      await repo.addUsage('a', const Duration(seconds: 30));
      expect(await repo.usedToday('a'), const Duration(seconds: 120));
      expect(await repo.usedToday('b'), Duration.zero);
      await repo.save('a', (await repo.load('a')).copyWith(approved: false));
      expect((await repo.load('a')).approved, isFalse);
    });

    test('beschädigte Daten fallen auf gesperrt zurück', () {
      expect(LumoCallParentPolicy.fromJson('x').approved, isFalse);
      expect(
          LumoCallParentPolicy.fromJson({'approved': 'ja'}).approved, isFalse);
    });
  });

  group('LumoCallLesson', () {
    test('7 + 5: erst Zehner füllen, dann Rest, Transfer 8 + 4', () {
      final l = LumoCallLesson.bridgeTen(7, 5, task: '7 plus 5');
      var turn = l.current();
      expect(turn.waiting, isTrue);
      expect(turn.board.a, 7);
      expect(turn.board.b, 5);
      expect(turn.lines.join(' '), isNot(contains('12')));
      turn = l.answer(3);
      expect(turn.correct, isTrue);
      expect(turn.board.moved, 3);
      expect(turn.board.focus, LumoCallFocus.rest);
      turn = l.answer(2);
      expect(turn.correct, isTrue);
      expect(turn.lines.join(' '), contains('10 plus 2 ist 12'));
      turn = l.advance();
      expect(turn.lines.join(' '), contains('von 8 auf 10'));
      expect(turn.board.a, 8);
      expect(turn.board.b, 4);
      l.answer(2);
      turn = l.answer(12);
      expect(turn.correct, isTrue);
      expect(turn.finished, isTrue);
      expect(turn.lines.last, contains('7 plus 5'));
      expect(l.finished, isTrue);
    });

    test('Fehler führen über Hinweise zum gemeinsamen Weg', () {
      final l = LumoCallLesson.bridgeTen(7, 5);
      l.current();
      var turn = l.answer(9);
      expect(turn.correct, isFalse);
      expect(turn.waiting, isTrue);
      turn = l.answer(9);
      expect(turn.waiting, isTrue);
      turn = l.answer(9);
      expect(turn.supported, isTrue);
      expect(turn.board.moved, 3);
    });

    test('3 × 4: Gruppen, gedrehtes Feld, Tauschaufgabe, Transfer', () {
      final l = LumoCallLesson.multiplication(3, 4);
      var turn = l.current();
      expect(turn.board.rows, 3);
      expect(turn.board.cols, 4);
      turn = l.answer(12);
      expect(turn.board.rotated, isTrue);
      expect(turn.board.rows, 4);
      turn = l.answer(12);
      expect(turn.lines.join(' '), contains('Tauschaufgabe'));
      expect(turn.waiting, isTrue);
    });

    test('Silben nacheinander markiert, danach Zählfrage', () {
      final l = LumoCallLesson.syllables('Banane');
      expect(l.current().board.activePart, 0);
      expect(l.advance().board.activePart, 1);
      expect(l.advance().board.activePart, 2);
      final ask = l.advance();
      expect(ask.waiting, isTrue);
      expect(l.answer(3).correct, isTrue);
    });

    test('Lernraum-Wörter kommen unverändert auf die Anruftafel', () {
      final lesson = LumoCallLesson.syllables('Regenbogen');
      final first = lesson.current();
      expect(first.board.parts, ['Re', 'gen', 'bo', 'gen']);
      expect(first.board.activePart, 0);
      expect(lesson.advance().board.activePart, 1);
      expect(lesson.advance().board.activePart, 2);
      expect(lesson.advance().board.activePart, 3);
      expect(lesson.advance().waiting, isTrue);
      expect(lesson.answer(4).correct, isTrue);
      expect(LumoCallLesson.syllablesOf('Xylophon'), isNull);
    });

    test('Anders erklären gibt die Lösung nicht preis', () {
      final l = LumoCallLesson.bridgeTen(7, 5);
      l.current();
      final turn = l.explainDifferently();
      expect(turn.waiting, isTrue);
      expect(turn.lines.join(' '), isNot(contains('3 Plätze')));
    });
  });

  group('GuidedOfflineDialogue', () {
    const d = GuidedOfflineDialogue();

    test('erkennt Rechenaufgaben auch als Zahlwörter', () {
      final i = d.interpret('sieben plus fünf');
      expect(i.kind, LumoCallIntentKind.startLesson);
      expect(i.lesson!.kind, LumoCallLessonKind.bridgeTen);
      expect(d.interpret('3 x 4').kind, LumoCallIntentKind.unclear);
      expect(d.interpret('3 mal 4').lesson!.kind,
          LumoCallLessonKind.multiplication);
    });

    test('rechnet Behauptungen lokal nach', () {
      expect(d.interpret('7 plus 5 ist 12').claimCorrect, isTrue);
      expect(d.interpret('7 + 5 = 11').claimCorrect, isFalse);
    });

    test('erkennt die Rechenidee, korrigiert an der aktiven Tafel, ohne Lösung',
        () {
      final draft = d.interpret('Ich rechne fünf plus vier, das sind neun',
          awaitingNumber: true);
      expect(draft.kind, isNot(LumoCallIntentKind.addingFactors));
      expect(
          d.interpret('Ich rechne fünf plus vier?', awaitingNumber: true).kind,
          isNot(LumoCallIntentKind.addingFactors));
      final intent = d.interpret('Ich rechne fünf plus vier ist neun',
          awaitingNumber: true);
      expect(intent.kind, LumoCallIntentKind.addingFactors);
      expect(intent.factors, (5, 4));
      final lesson = LumoCallLesson.multiplication(5, 4);
      final original = lesson.current();
      expect(lesson.respondToAddedFactors(2, 4), isNull);
      final help = lesson.respondToAddedFactors(5, 4)!;
      expect((help.board.rows, help.board.cols), (5, 4));
      expect(help.board.arrayMode, LumoCallArrayMode.separateRows);
      expect(help.gesture, LumoCallGesture.point);
      expect(help.waiting, isTrue);
      expect(help.choices, original.choices);
      expect(help.correct, isNull);
      expect(help.lines.last, endsWith('?'));
      expect(help.lines.join(' '), isNot(contains('20')));
      expect(lesson.answer(20).correct, isTrue);
    });

    test('Steuerbefehle', () {
      expect(d.interpret('noch einmal').kind, LumoCallIntentKind.repeat);
      expect(d.interpret('langsamer bitte').kind, LumoCallIntentKind.slower);
      expect(d.interpret('anders erklären').kind, LumoCallIntentKind.different);
      expect(d.interpret('stopp').kind, LumoCallIntentKind.interrupt);
      expect(d.interpret('auflegen').kind, LumoCallIntentKind.hangUp);
    });

    test('Antwort als Zahl, Nachfrage und ehrliche Grenze', () {
      expect(d.interpret('zwölf', awaitingNumber: true).number, 12);
      expect(d.interpret('hmm', awaitingNumber: true).kind,
          LumoCallIntentKind.unclear);
      expect(d.interpret('').kind, LumoCallIntentKind.unclear);
      final unknown = d.interpret('Wie hoch ist der Mond?');
      expect(unknown.kind, LumoCallIntentKind.unknown);
      expect(d.interpret('1000 plus 5').reply, isNotNull);
    });

    test('Silben nur für geprüfte Wörter', () {
      expect(d.interpret('Silben von Banane').kind,
          LumoCallIntentKind.startLesson);
      expect(
          d.interpret('Silben von Xylophon').kind, LumoCallIntentKind.unknown);
    });

    test('freie KI nur wenn verfügbar, geprüft und freigegeben', () {
      expect(chooseLumoCallDialogue(externalApproved: true),
          isA<GuidedOfflineDialogue>());
      expect(
          chooseLumoCallDialogue(
              freeAi: const _FakeAi(available: true, verified: false),
              externalApproved: true),
          isA<GuidedOfflineDialogue>());
      expect(
          chooseLumoCallDialogue(
              freeAi: const _FakeAi(available: true, verified: true),
              externalApproved: false),
          isA<GuidedOfflineDialogue>());
      expect(
          chooseLumoCallDialogue(
              freeAi: const _FakeAi(available: true, verified: true),
              externalApproved: true),
          isA<_FakeAi>());
    });
  });
}

class _FakeAi extends LumoCallDialogue {
  const _FakeAi({required this.available, required this.verified});
  @override
  final bool available;
  @override
  final bool verified;
  @override
  String get label => 'KI';
  @override
  bool get isFreeAi => true;
  @override
  LumoCallIntent interpret(String input, {bool awaitingNumber = false}) =>
      const LumoCallIntent(LumoCallIntentKind.unknown);
}
