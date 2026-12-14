import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_scene.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_schema.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_tutor.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_dialogue.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_safety.dart';
import 'package:lumo_lernen/domain/tutoring/tafel/lumo_tafel_routing.dart';

/// Tafel-Ausbau „Lumo anrufen“ (Auftrag Heinz, 14.12.2026): Brüche rechnen,
/// Zahlenstrahl bis 100 und feste Wissenstafeln. Jeder Turn läuft durch
/// Validator und Player wie eine Server-Lieferung.
class Call {
  final tutor = LumoBoardTutor();
  final player = LumoBoardPlayer();
  late LumoBoardTurn turn;
  final turns = <LumoBoardTurn>[];

  LumoBoardScene get scene => player.scene;

  void _play(LumoBoardTurn t) {
    turn = t;
    turns.add(t);
    final r = player.load(t.board);
    expect(r.status, LumoBoardBatchStatus.ok, reason: '${r.issues}');
    for (var i = 0; i < t.speech.length; i++) {
      player.onSpeechCue(i);
    }
    player.onSpeechDone();
    expect(player.hasPending, isFalse);
  }

  void start(String q) => _play(tutor.start(q));
  void says(String u) => _play(tutor.childSays(u));
  void answer(Object value) {
    final ask = scene.ask;
    expect(ask, isNotNull, reason: 'keine offene Frage');
    _play(tutor.respond(
        LumoBoardAnswer(questionId: ask!.id, kind: ask.answerKind, value: value)));
  }

  String get said => turn.speech.join(' ');
  LumoBoardContent? content(String id) =>
      (scene.elements[id] as LumoBoardContentElement?)?.content;
  LumoBoardFraction bruch(String id) => content(id)! as LumoBoardFraction;
  LumoBoardNumberLine strahl() => content('strahl')! as LumoBoardNumberLine;
  String text(String id) => switch (content(id)) {
        LumoBoardText(:final text) => text,
        LumoBoardMath(:final text) => text,
        final c => '$c',
      };
}

void main() {
  group('Brüche rechnen', () {
    test('3/8 + 2/8: Stücke zusammenlegen, Fehlermuster Nenner, dann selbst bauen',
        () {
      final c = Call()..start('3/8 + 2/8');
      expect(c.tutor.topic, LumoBoardTopic.fractionOps);
      expect(c.text('eq'), '3/8 + 2/8 = ?');
      expect((c.bruch('bruch-a').num, c.bruch('bruch-a').den), (3, 8));
      expect((c.bruch('bruch-b').num, c.bruch('bruch-b').den), (2, 8));
      expect(c.scene.ask!.id, 'q-ab-bruch');
      expect(c.scene.ask!.expected, 5);

      c.answer(16); // Nenner zusammengezählt
      expect(c.said, contains('Nenner wird nicht zusammengezählt'));
      expect(c.scene.ask!.expected, 5);

      c.answer('fünf');
      expect(c.said, contains('5 Achtel'));
      expect(c.text('eq'), '3/8 + 2/8 = 5/8');
      expect((c.bruch('bruch-c').num, c.bruch('bruch-c').den), (5, 8));
      expect(c.scene.ask!.id, 'q-ab-weiter');

      c.answer(true);
      final bau = c.bruch('bau');
      expect(bau.pick, isTrue);
      expect(bau.num, 0);
      final ziel = c.scene.ask!.expected as int;
      expect(ziel, inInclusiveRange(1, 7));
      c.answer('$ziel');
      expect(c.turn.finished, isTrue);
      expect(c.said, contains('Super gebaut'));
      expect(c.bruch('bau').num, ziel);
    });

    test('Zahlwörter aus der Spracherkennung: „drei achtel plus zwei achtel“',
        () {
      final c = Call()..start('drei achtel plus zwei achtel');
      expect(c.tutor.topic, LumoBoardTopic.fractionOps);
      expect(c.text('eq'), '3/8 + 2/8 = ?');
    });

    test('5/8 − 2/8: zwei Stücke fliegen weg, Beschriftung verrät nichts', () {
      final c = Call()..start('5/8 - 2/8');
      final a = c.bruch('bruch-a');
      expect((a.num, a.den, a.away), (5, 8, 2));
      expect(a.label, isFalse, reason: 'Die Lösung darf nicht danebenstehen.');
      expect(c.scene.ask!.expected, 3);
      c.answer(4);
      c.answer(5); // zweiter Fehler: gemeinsam lösen
      expect(c.turn.finished, isTrue);
      expect(c.text('eq'), '5/8 − 2/8 = 3/8');
      final d = Call()..start('fünf achtel minus zwei achtel');
      d.answer(3);
      expect(d.said, contains('3 Achtel'));
      d.answer('nein');
      expect(d.turn.finished, isTrue);
    });

    test('Vergleichen: 3/4 oder 2/3, auch per Zahlwort', () {
      final c = Call()..start('Was ist größer, 3/4 oder 2/3?');
      expect(c.scene.ask!.answerKind, LumoBoardAnswerKind.choice);
      expect(c.scene.ask!.choices, ['3/4', '2/3', 'gleich groß']);
      c.answer('3/4');
      expect(c.said, startsWith('Richtig'));
      expect(c.text('eq'), '3/4 größer als 2/3');
      final d = Call()..start('was ist mehr, drei achtel oder fünf achtel');
      d.answer('fünf achtel');
      expect(d.said, startsWith('Richtig'));
      expect(d.said, contains('gleich groß, also gewinnt'));
      expect(d.text('eq'), '3/8 kleiner als 5/8');
    });

    test('Gleich groß: 2/8 = 1/4, das Viertel wird in Achtel geschnitten', () {
      final c = Call()..start('Ist 2/8 gleich 1/4?');
      final a = c.bruch('bruch-a');
      expect((a.num, a.den, a.cut), (1, 4, 2));
      expect(c.scene.ask!.expected, 2);
      c.answer(2);
      expect(c.text('eq'), '2/8 = 1/4');
      expect(c.turn.finished, isTrue);
    });

    test('Kürzen und Erweitern', () {
      final c = Call()..start('kürze 2/8');
      expect(c.tutor.topic, LumoBoardTopic.fractionOps);
      final a = c.bruch('bruch-a');
      expect((a.num, a.den, a.cut, a.label), (1, 4, 2, false));
      expect(c.text('eq'), '2/8 = ?/4');
      c.answer(2); // kleine Stücke gezählt
      expect(c.said, contains('großen Stücke'));
      c.answer(1);
      expect(c.text('eq'), '2/8 = 1/4');
      expect(c.turn.finished, isTrue);

      final n = Call()..start('Kann man 3/7 kürzen?');
      expect(n.said, contains('nicht kürzen'));
      expect(n.turn.finished, isTrue);

      final e = Call()..start('erweitere 1/4 mit 2');
      expect(e.bruch('bruch-a').cut, 2);
      expect(e.scene.ask!.expected, 2);
      e.answer(2);
      expect(e.text('eq'), '1/4 = 2/8');
    });

    test('Bruch selbst bauen (antippen) – zwei Fehlversuche, dann gemeinsam',
        () {
      final c = Call()..start('Ich will einen Bruch bauen');
      expect(c.bruch('bau').pick, isTrue);
      expect(c.text('eq'), 'Baue 3/4');
      c.answer('2');
      expect(c.said, contains('Wir brauchen 3'));
      c.answer('4');
      expect(c.turn.finished, isTrue);
      expect(c.bruch('bau').num, 3);
    });

    test('Bestehende Grenzen und Abläufe bleiben', () {
      for (final q in ['3/4 plus 1/2', '3/4 - 1/2']) {
        expect((Call()..start(q)).tutor.topic, LumoBoardTopic.outOfRange,
            reason: q);
      }
      // „von“ bleibt beim bisherigen Weg (kein neuer Bruch-Rechenablauf).
      expect((Call()..start('2/3 von 12')).tutor.topic,
          isNot(LumoBoardTopic.fractionOps));
      // Ein einzelner Bruch bleibt die bekannte Bruchband-Stunde.
      expect((Call()..start('Was ist 3/4?')).tutor.topic, LumoBoardTopic.fraction);
      expect((Call()..start('eine halbe Stunde plus eine viertel Stunde'))
          .tutor
          .topic,
          isNot(LumoBoardTopic.fractionOps));
    });
  });

  group('Zahlenstrahl bis 100', () {
    test('37 + 25: bis zum Zehner, Zehner, Rest – Landepunkte fragen', () {
      final c = Call()..start('37 + 25 am Zahlenstrahl');
      expect(c.tutor.topic, LumoBoardTopic.numberLine);
      final s = c.strahl();
      expect((s.from, s.to, s.start), (30, 70, 37));
      expect(s.hops, isEmpty);
      expect(c.text('zerl'), '25 = 3 + 20 + 2');
      expect(c.text('teil'), '37 + 3 = ?');
      expect(c.scene.ask!.expected, 40);

      c.answer(40);
      expect(c.strahl().hops, [3]);
      expect(c.scene.ask!.expected, 60);
      c.answer(50);
      expect(c.said, contains('Zehner'));
      c.answer('sechzig');
      expect(c.strahl().hops, [3, 20]);
      c.answer(62);
      expect(c.turn.finished, isTrue);
      expect(c.text('eq'), '37 + 25 = 62');
      expect(c.strahl().hops, [3, 20, 2]);
    });

    test('62 − 25: zurück zum Zehner; falsche Richtung wird erkannt', () {
      final c = Call()..start('zeig mir 62 minus 25 Schritt für Schritt');
      expect(c.tutor.topic, LumoBoardTopic.numberLine);
      expect(c.text('zerl'), '25 = 2 + 20 + 3');
      expect(c.scene.ask!.expected, 60);
      c.answer(64);
      expect(c.said, contains('zurück, nach links'));
      c.answer(64); // zweiter Fehler: Lumo springt mit
      expect(c.said, contains('Ich springe mit dir'));
      expect(c.strahl().hops, [-2]);
      expect(c.scene.ask!.expected, 40);
      c.answer(40);
      c.answer(37);
      expect(c.text('eq'), '62 − 25 = 37');
      expect(c.turn.finished, isTrue);
    });

    test('ohne Übertrag: 42 + 35 springt erst die Zehner, dann die Einer', () {
      final c = Call()..start('42 plus 35 Schritt für Schritt');
      expect(c.text('zerl'), '35 = 30 + 5');
      expect(c.scene.ask!.expected, 72);
      c.answer(72);
      c.answer(77);
      expect(c.text('eq'), '42 + 35 = 77');
    });

    test('„Ich versteh das nicht“ während einer Plus-Aufgabe → Zahlenstrahl', () {
      final c = Call()..start('37 + 25');
      expect(c.tutor.topic, isNot(LumoBoardTopic.numberLine));
      expect(c.tutor.topic, LumoBoardTopic.addition);
      expect(c.tutor.pendingQuestionId, 'q-sum');
      c.says('Zeig es mir am Zahlenstrahl');
      expect(c.tutor.topic, LumoBoardTopic.numberLine);
      expect(c.said, contains('Zahlenstrahl'));
      expect(c.scene.ask!.expected, 40);

      final d = Call()..start('62 - 25');
      expect(d.tutor.pendingQuestionId, 'q-diff');
      d.says('Ich versteh das nicht');
      expect(d.tutor.topic, LumoBoardTopic.numberLine);
      expect(d.scene.ask!.expected, 60);
      // Eine Zahl bleibt eine Antwort auf die bisherige Frage.
      final e = Call()..start('37 + 25');
      e.says('62');
      expect(e.tutor.topic, LumoBoardTopic.addition);
    });

    test('über 100 oder ohne Bitte bleibt alles beim Alten', () {
      expect((Call()..start('78 + 45 am Zahlenstrahl')).tutor.topic,
          isNot(LumoBoardTopic.numberLine));
      expect((Call()..start('37 + 25')).tutor.topic,
          isNot(LumoBoardTopic.numberLine));
    });
  });

  group('Wissenstafeln', () {
    const fragen = {
      'Was sind Steuern?': 3,
      'Wie funktioniert Geld?': 3,
      'Warum kostet ein Eis Geld?': 3,
      'Wie spart man?': 2,
      'Was ist eine Wahl?': 3,
      'Was ist ein Gesetz?': 2,
      'Was ist Demokratie?': 3,
      'Was ist Politik?': 3,
      'Was ist Wirtschaft?': 3,
    };
    for (final e in fragen.entries) {
      test('${e.key} – richtige Antworten bis zum Ende', () {
        final c = Call()..start(e.key);
        expect(c.tutor.topic, LumoBoardTopic.knowledge);
        var schritte = 0;
        while (!c.turn.finished) {
          final ask = c.scene.ask!;
          schritte++;
          final Object richtig = switch (ask.answerKind) {
            LumoBoardAnswerKind.number => ask.expected!,
            LumoBoardAnswerKind.choice => ask.choices.first,
            _ => c.said.contains('Muss man sagen') ? false : true,
          };
          c.answer(richtig);
          expect(c.said, isNot(contains('Ich habe keine Zahl')));
        }
        expect(schritte, e.value);
        // Keine Tafel trägt gesperrte Wörter (der Prüfer läuft ohnehin mit).
        for (final t in c.turns) {
          final texts = (t.board['actions']! as List)
              .map((a) => '$a')
              .join(' ');
          expect(LumoCallSafety.redirectProviderReply(texts), isNull,
              reason: texts);
        }
      });
    }

    test('falsche Antwort: erst Hilfe, dann Erklärung und weiter', () {
      final c = Call()..start('Was sind Steuern?');
      c.answer('Niemand');
      expect(c.said, contains('Erwachsenen'));
      expect(c.scene.ask!.id, 'q-ab-wissen');
      c.answer('Nur Kinder');
      expect(c.said, contains('nicht die Kinder'));
      expect(c.scene.ask!.question, 'Was wird mit Steuern bezahlt?');
    });

    test('Klassenkasse zeigt echte Münzen, Antwort als Zahlwort', () {
      final c = Call()..start('Was sind Steuern?');
      c.answer('Erwachsene, Firmen');
      c.answer('Schulen, Straßen');
      expect((c.content('geld')! as LumoBoardMoney).total, 800);
      c.answer('acht');
      expect(c.said, contains('8 Euro'));
      expect(c.turn.finished, isTrue);
    });

    test('kein Wissensthema bei Lenken, Sachaufgaben oder ohne Frage', () {
      for (final q in [
        'Wie steuert man ein Auto?',
        'Ich habe 3 Euro gespart, wie viel habe ich nach 2 Wochen?',
        'Geld',
      ]) {
        expect((Call()..start(q)).tutor.topic, isNot(LumoBoardTopic.knowledge),
            reason: q);
      }
    });
  });

  group('Gesprächsverständnis und Schutz', () {
    test('Schritt-Bitte öffnet die Tafel statt der festen Übungsstunde', () {
      for (final q in [
        '37 + 25 am Zahlenstrahl',
        'zeig mir 37 plus 25 Schritt für Schritt',
      ]) {
        final i = const GuidedOfflineDialogue().interpret(q);
        expect(lumoTafelPruefen(i.kind, q), isTrue, reason: q);
      }
    });

    test('Staatskunde: nur das Grundwort, nie Parteien oder Personen', () {
      for (final q in [
        'Was ist Politik?',
        'Mein Vater hat mir heute erklärt, was Politik ist, aber ich versteh das nicht',
        'wie funktioniert politik',
      ]) {
        expect(LumoCallSafety.redirect(q), isNotNull,
            reason: 'Der Prüfer bleibt unverändert streng: $q');
        expect(LumoCallSafety.civicsBasics(q), isTrue, reason: q);
        expect((Call()..start(q)).tutor.topic, LumoBoardTopic.knowledge);
      }
      for (final q in [
        'Welche Partei soll ich wählen?',
        'Was ist Politik? Welche Partei ist gut?',
        'Wen soll man wählen, was ist Politik?',
        'Was macht ein Politiker?',
        'Wer ist der Bundeskanzler?',
        'Was ist Wahlkampf?',
        'Was ist Politik? Mein Passwort ist geheim',
        'Politik',
        'Was ist Politik? ${'x' * 240}',
      ]) {
        expect(LumoCallSafety.civicsBasics(q), isFalse, reason: q);
        // Datenschutzsignale prüft der Anrufbildschirm vorher (fester Satz);
        // Parteien, Personen und Ämter lehnt auch der Tutor selbst ab.
        if (!q.contains('Passwort')) {
          expect((Call()..start(q.length > 200 ? 'Politik' : q)).tutor.topic,
              isNot(LumoBoardTopic.knowledge),
              reason: q);
        }
      }
    });
  });
}
