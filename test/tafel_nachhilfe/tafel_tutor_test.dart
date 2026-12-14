// Ablauf der Tafel-Nachhilfe im Offline-Tutor (lumo.board.v1): jede Lieferung
// wird vom Validator geprüft (assert in LumoBoardTutor._turn) und auf eine
// echte Szene angewendet.
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_scene.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_schema.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_tutor.dart';

class Call {
  final tutor = LumoBoardTutor();
  final player = LumoBoardPlayer();
  late LumoBoardTurn turn;
  LumoBoardScene get scene => player.scene;
  String get said => turn.speech.join(' ');

  void start(String q) => _apply(tutor.start(q));
  void says(String s) => _apply(tutor.childSays(s));
  void answer(Object v) {
    final ask = scene.ask!;
    _apply(tutor.respond(LumoBoardAnswer(questionId: ask.id, kind: ask.answerKind, value: v)));
  }

  void _apply(LumoBoardTurn t) {
    turn = t;
    final r = player.load(t.board);
    expect(r.issues, isEmpty, reason: '${t.speech}');
    player.playAll();
  }

  LumoBoardContent? content(String id) {
    final e = scene.elements[id];
    return e is LumoBoardContentElement ? e.content : null;
  }
}

void main() {
  group('Schriftliches Rechnen (3./4. Schulstufe)', () {
    test('347 + 285 Spalte für Spalte mit Merkzahl', () {
      final c = Call()..start('347 + 285');
      expect(c.tutor.topic, LumoBoardTopic.written);
      var col = c.content('col')! as LumoBoardColumn;
      expect(col.rows, ['347', '285']);
      expect(col.op, '+');
      expect(col.result, '__?');
      expect(c.scene.ask!.question, 'Was ist 7 + 5?');
      c.answer(12);
      col = c.content('col')! as LumoBoardColumn;
      expect(col.result, '_?2');
      expect(col.carry, '_1_');
      expect(c.said, contains('merken uns 1 bei den Zehner'));
      expect(c.scene.ask!.question, 'Was ist 4 + 8 + 1?');
      c.answer(12); // Merkzahl vergessen? 4+8 = 12 ≠ 13
      expect(c.said, contains('Merkzahl'));
      c.answer(13);
      expect((c.content('col')! as LumoBoardColumn).result, '?32');
      c.answer(6);
      expect(c.turn.finished, isTrue);
      expect((c.content('col')! as LumoBoardColumn).result, '632');
      expect(c.said, contains('347 plus 285 ist 632'));
      expect(c.said, contains('Probe'));
    });

    test('Zahlwörter und vierstellige Zahlen', () {
      final c = Call()..start('viertausendfünfhundertachtundzwanzig plus dreitausendneunhundertsechsundsiebzig');
      final col = c.content('col')! as LumoBoardColumn;
      expect(col.rows, ['4528', '3976']);
      for (final n in [14, 10, 15, 8]) {
        c.answer(n);
      }
      expect(c.turn.finished, isTrue);
      expect((c.content('col')! as LumoBoardColumn).result, '8504');
    });

    test('Minus mit Ergänzen (österreichisches Verfahren): 702 − 358', () {
      final c = Call()..start('702 - 358');
      expect(c.scene.ask!.question, 'Von 8 auf 12?');
      c.answer(4);
      expect(c.said, contains('merken uns 1'));
      expect(c.scene.ask!.question, 'Von 6 auf 10?');
      c.answer(4);
      expect(c.scene.ask!.question, 'Von 4 auf 7?');
      c.answer(3);
      expect(c.turn.finished, isTrue);
      expect((c.content('col')! as LumoBoardColumn).result, '344');
    });

    test('führende Nullen werden nicht geschrieben: 702 − 698', () {
      final c = Call()..start('702 − 698');
      for (final n in [4, 0, 0]) {
        c.answer(n);
      }
      expect((c.content('col')! as LumoBoardColumn).result, '__4');
    });

    test('Mal mit einstelligem Faktor: 347 · 6', () {
      final c = Call()..start('347 mal 6');
      expect(c.scene.ask!.question, 'Was ist 6 · 7?');
      c.answer(42);
      expect(c.scene.ask!.question, 'Was ist 6 · 4 + 4?');
      c.answer(28);
      expect(c.scene.ask!.question, 'Was ist 6 · 3 + 2?');
      c.answer(20);
      expect(c.turn.finished, isTrue);
      expect((c.content('col')! as LumoBoardColumn).result, '2082');
      expect(c.said, contains('2082'));
    });

    test('Teilen: 852 : 4 von vorne', () {
      final c = Call()..start('852 geteilt durch 4');
      expect(c.scene.ask!.question, 'Wie oft passt 4 in 8?');
      c.answer(2);
      expect(c.scene.ask!.question, 'Wie oft passt 4 in 5?');
      c.answer(3); // zu viel
      expect(c.said, contains('mehr als 5'));
      c.answer(1);
      expect(c.scene.ask!.question, 'Wie oft passt 4 in 12?');
      c.answer(3);
      expect(c.turn.finished, isTrue);
      expect(c.said, contains('852 durch 4 ist 213'));
    });

    test('Teilen mit Rest und erster Teilzahl aus zwei Ziffern', () {
      final c = Call()..start('175 : 8');
      expect(c.scene.ask!.question, 'Wie oft passt 8 in 17?');
      c.answer(2);
      c.answer(1);
      expect(c.said, contains('21, Rest 7'));
    });

    test('Wer sich schwer tut, bekommt die Stelle gemeinsam gezeigt', () {
      final c = Call()..start('347 + 285');
      c.answer(3);
      c.answer(4);
      expect(c.said, contains('Ich zeig es dir'));
      expect((c.content('col')! as LumoBoardColumn).result, '_?2');
      c.says('Das ist zu schwer');
      expect(c.said, contains('gemeinsam'));
      expect((c.content('col')! as LumoBoardColumn).result, '?32');
    });

    test('ehrlich außerhalb: 3 − 7 und 345 × 12', () {
      final c = Call()..start('3 minus 7');
      expect(c.said, contains('unter null'));
      final big = Call()..start('345 × 12');
      expect(big.tutor.topic, LumoBoardTopic.outOfRange);
    });
  });

  group('Einmaleins mit Merkhilfe', () {
    test('7 · 8 über den Anker 5 · 8 und das Punktefeld', () {
      final c = Call()..start('Wie merke ich mir 7 mal 8?');
      expect(c.tutor.topic, LumoBoardTopic.timesTrick);
      final row = c.content('reihe')! as LumoBoardTimesRow;
      expect((row.factor, row.mark, row.hide), (8, 7, true));
      expect(c.scene.ask!.question, 'Was ist 5 · 8?');
      c.answer(40);
      final feld = c.content('feld')! as LumoBoardArray;
      expect((feld.rows, feld.cols, feld.split), (7, 8, 5));
      expect(c.scene.ask!.question, 'Was ist 2 · 8?');
      c.answer(16);
      expect(c.scene.ask!.question, 'Was ist 40 + 16?');
      c.answer(56);
      expect(c.turn.finished, isTrue);
      expect(c.said, contains('56'));
      expect(c.said, contains('Tauschaufgabe'));
      expect((c.content('reihe')! as LumoBoardTimesRow).hide, isFalse);
    });

    test('9 · 7 über 10 · 7 minus 1 · 7', () {
      final c = Call()..start('Trick für 9 mal 7');
      expect(c.scene.ask!.question, 'Was ist 10 · 7?');
      c.answer(70);
      final feld = c.content('feld')! as LumoBoardArray;
      expect((feld.rows, feld.split), (10, 9));
      c.answer(7);
      expect(c.scene.ask!.question, 'Was ist 70 − 7?');
      c.answer(63);
      expect(c.turn.finished, isTrue);
    });

    test('„zu schwer“ bei einer Malaufgabe öffnet die Merkhilfe', () {
      final c = Call()..start('6 × 7');
      expect(c.tutor.topic, LumoBoardTopic.multiplication);
      c.says('Ich versteh das nicht');
      expect(c.tutor.topic, LumoBoardTopic.timesTrick);
      expect(c.turn.speech.first, contains('Trick'));
    });

    test('Fehler beim Anker: Tipp, dann gemeinsam', () {
      final c = Call()..start('Wie merke ich mir 7 mal 8?');
      c.answer(45);
      expect(c.said, contains('Hälfte von mal 10'));
      c.answer(44);
      expect(c.said, contains('ich helfe dir'));
      expect(c.scene.ask!.question, 'Was ist 2 · 8?');
    });

    test('Reihe lernen', () {
      final c = Call()..start('Wie lerne ich die Siebenerreihe?');
      expect(c.tutor.topic, LumoBoardTopic.timesRow);
      expect(c.scene.ask!.question, 'Was ist 6 · 7?');
      c.answer(42);
      expect(c.turn.finished, isTrue);
      final d = Call()..start('die 8er reihe');
      d.answer(50);
      expect(d.tutor.topic, LumoBoardTopic.timesTrick);
    });
  });

  group('Silben', () {
    test('Wort ohne geprüfte Liste über die Schulregel', () {
      final c = Call()..start('Wie trennt man Rakete?');
      expect(c.scene.ask!.answerKind, LumoBoardAnswerKind.syllables);
      c.answer('Ra-ke-te');
      expect((c.content('right')! as LumoBoardSyllables).parts, ['Ra', 'ke', 'te']);
      expect(c.turn.finished, isTrue);
    });
    test('unsicheres Wort: gemeinsam klatschen statt raten', () {
      final c = Call()..start('Silben von Spielplatzecke');
      expect(c.said, contains('keine geprüfte Silbentrennung'));
    });
  });

  group('Wortarten', () {
    test('Adjektiv finden mit Fehler und Erklärung', () {
      final c = Call()..start('Finde das Adjektiv: Der kleine Hund bellt.');
      expect(c.tutor.topic, LumoBoardTopic.wordClass);
      final w = c.content('satz')! as LumoBoardWords;
      expect(w.parts, ['Der', 'kleine', 'Hund', 'bellt']);
      expect(c.said, contains('Wie ist etwas?'));
      c.answer('bellt');
      expect(c.said, contains('„bellt“ ist ein Verb'));
      expect(c.scene.markFor('satz', 3)!.color, LumoBoardColor.red);
      c.answer('kleine');
      expect(c.turn.finished, isTrue);
      final fertig = c.content('satz')! as LumoBoardWords;
      expect(fertig.tags[1], LumoBoardWordTag.adjektiv);
    });
    test('mehrere Nomen nacheinander', () {
      final c = Call()..start('Welche Nomen sind im Satz „Die Oma backt einen Kuchen.“');
      c.answer('Oma');
      expect(c.said, contains('noch eines'));
      c.answer('Kuchen');
      expect(c.turn.finished, isTrue);
    });
    test('Begriff erklären mit Beispielsatz und dann eigener Satz', () {
      final c = Call()..start('Was ist ein Adjektiv?');
      expect(c.said, contains('Wiewort'));
      final bsp = c.content('bsp')! as LumoBoardWords;
      expect(bsp.tags.where((t) => t == LumoBoardWordTag.adjektiv), hasLength(1));
      c.says('Die Katze ist müde.');
      expect(c.content('satz'), isA<LumoBoardWords>());
      c.answer('müde');
      expect(c.turn.finished, isTrue);
    });
    test('gemeinsam zeigen nach zwei Fehlversuchen', () {
      final c = Call()..start('Finde das Verb: Die Kinder singen ein Lied.');
      c.answer('Kinder');
      c.answer('Lied');
      expect(c.turn.finished, isTrue);
      expect(c.said, contains('„singen“'));
    });
  });

  group('Satzglieder', () {
    test('Subjekt mit der Wer-oder-was-Frage', () {
      final c = Call()..start('Finde das Subjekt: Der Hund bellt laut.');
      expect(c.said, contains('Wer oder was bellt?'));
      c.answer('laut');
      final hilfe = c.content('satz')! as LumoBoardWords;
      expect(hilfe.tags[2], LumoBoardWordTag.praedikat, reason: 'Prädikat als Hilfe rot');
      c.answer('der Hund');
      expect(c.turn.finished, isTrue);
      final w = c.content('satz')! as LumoBoardWords;
      expect(w.tags.take(2), everyElement(LumoBoardWordTag.subjekt));
    });
    test('Prädikat mehrteilig', () {
      final c = Call()..start('Was ist das Prädikat in „Tom hat Fußball gespielt.“');
      c.answer('hat gespielt');
      expect(c.turn.finished, isTrue);
    });
    test('Fragesatz: LUMO fragt nach statt zu raten', () {
      final c = Call()..start('Finde das Subjekt: Spielst du mit mir?');
      expect(c.said, contains('Fragesatz'));
      expect(c.scene.ask!.answerKind, LumoBoardAnswerKind.free);
      c.says('Die Katze schläft.');
      expect(c.tutor.topic, LumoBoardTopic.sentencePart);
      c.answer('Die Katze');
      expect(c.turn.finished, isTrue);
    });
  });

  group('Nachfragen statt raten', () {
    test('Sachaufgabe: Rechenart wählen, dann Tafel', () {
      final c = Call()..start('Im Bus sitzen 12 Kinder, 4 steigen aus. Wie viele bleiben?');
      expect(c.tutor.topic, LumoBoardTopic.clarify);
      expect(c.scene.ask!.answerKind, LumoBoardAnswerKind.choice);
      c.answer('Es geht weg');
      expect(c.turn.speech.first, contains('minus'));
      expect(c.tutor.topic, LumoBoardTopic.subtraction);
      expect(c.scene.ask!.question, contains('bleiben'));
    });
    test('mehrere Rechnungen', () {
      final c = Call()..start('3 + 4 + 5');
      expect(c.said, contains('mehrere Rechnungen'));
      c.says('3 plus 4');
      expect(c.tutor.topic, LumoBoardTopic.addition);
    });
  });
}
