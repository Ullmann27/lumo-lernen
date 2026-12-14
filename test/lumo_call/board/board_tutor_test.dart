import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_scene.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_schema.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_tutor.dart';

/// Abnahmefälle Bot 3 (Heinz' Auftrag t222u): jeder Turn läuft durch
/// Validator + Player wie eine Server-Lieferung.
class Call {
  final tutor = LumoBoardTutor();
  final player = LumoBoardPlayer();
  late LumoBoardTurn turn;

  LumoBoardScene get scene => player.scene;

  void _play(LumoBoardTurn t) {
    turn = t;
    final r = player.load(t.board);
    expect(r.status, LumoBoardBatchStatus.ok, reason: '${r.issues}');
    // Sprachsynchron: Segment für Segment.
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
    _play(tutor.respond(LumoBoardAnswer(questionId: ask!.id, kind: ask.answerKind, value: value)));
  }

  String get said => turn.speech.join(' ');
  LumoBoardContent? content(String id) =>
      (scene.elements[id] as LumoBoardContentElement?)?.content;
  LumoBoardGroup? group(String id) => (scene.elements[id] as LumoBoardGroupElement?)?.group;
}

void main() {
  test('8+7 mit Zerlegung, Antworten des Kindes steuern den nächsten Schritt', () {
    final c = Call()..start('8 + 7');
    expect((c.content('eq') as LumoBoardMath).text, '8 + 7 = ?');
    expect((c.content('a') as LumoBoardDots).count, 8);
    expect((c.content('b') as LumoBoardDots).count, 7);
    expect(c.scene.ask!.id, 'q-gap');
    expect(c.scene.ask!.expected, 2);

    c.answer(3); // knapp daneben → leere Plätze zählen
    final nah = c.said;
    expect(nah, contains('leeren Plätze'));
    expect(c.scene.pointer!.target, 'a');
    expect(c.scene.pointer!.part, 8, reason: 'zeigt auf den ersten leeren Platz');

    c.answer(7); // Zahl aus der Aufgabe → anderer Hinweis
    expect(c.said, isNot(nah));
    expect(c.said, contains('Zahl aus der Aufgabe'));

    c.answer('zwei'); // Zahlwort aus Spracherkennung
    expect((c.content('split') as LumoBoardMath).text, '7 = 2 + 5');
    expect((c.content('a') as LumoBoardDots).count, 10);
    expect((c.content('b') as LumoBoardDots).count, 5);
    expect(c.scene.arrows.single.from, 'b');
    expect(c.scene.ask!.id, 'q-ten');

    c.answer(14);
    expect(c.said, contains('11, 12, 13, 14, 15'));
    c.answer(15);
    expect((c.content('eq') as LumoBoardMath).text, '8 + 7 = 15');
    expect(c.scene.markFor('eq')!.color, LumoBoardColor.green);
    expect(c.scene.ask!.id, 'q-transfer');
    c.answer(15); // 9 + 6
    expect(c.turn.finished, isTrue);
  });

  test('8+7: direkte richtige Antwort wird gelobt, nicht ignoriert', () {
    final c = Call()..start('Was ist 8+7?');
    c.answer(15);
    expect(c.said, contains('Stimmt'));
    expect(c.scene.ask!.id, 'q-transfer');
  });

  test('5×4 mit Gruppen und Fehlermuster plus/Sprünge', () {
    final c = Call()..start('5 × 4');
    expect(c.group('groups')!.groups, 5);
    expect(c.group('groups')!.perGroup, 4);
    c.answer(9);
    expect(c.said, contains('5 plus 4'));
    c.answer(16);
    expect((c.content('skip') as LumoBoardText).text, '4, 8, 12, 16, 20');
    expect(c.turn.finished, isTrue, reason: 'nach zwei Fehlversuchen gemeinsam gezeigt');
    expect((c.content('eq') as LumoBoardMath).text, '5 × 4 = 20');

    final ok = Call()..start('5x4');
    ok.answer(20);
    expect(ok.turn.finished, isTrue);
    expect(ok.said, contains('Richtig'));
  });

  test('18÷3 mit Verteilung', () {
    final c = Call()..start('18 ÷ 3');
    final g = c.group('groups')!;
    expect((g.groups, g.perGroup, g.pool), (3, 6, 0));
    // Die Verteilung kommt Runde für Runde synchron zur Sprache.
    final p = LumoBoardPlayer()..load(LumoBoardTutor().start('18 : 3').board);
    p.onSpeechCue(0);
    final first = (p.scene.elements['groups'] as LumoBoardGroupElement).group;
    expect((first.perGroup, first.pool), (0, 18));
    p.onSpeechCue(1);
    final mid = (p.scene.elements['groups'] as LumoBoardGroupElement).group;
    expect((mid.perGroup, mid.pool), (3, 9));
    c.answer(15);
    expect(c.said, contains('minus'));
    c.answer(6);
    expect(c.turn.finished, isTrue);
  });

  test('unbekanntes Rechenbeispiel 34+27 mit Zehnerstangen', () {
    final c = Call()..start('34 + 27');
    final a = c.content('a') as LumoBoardTens;
    expect((a.tens, a.ones), (3, 4));
    c.answer(51); // Zehner vergessen
    expect(c.said, contains('Zehner'));
    c.answer(61);
    expect(c.turn.finished, isTrue);
  });

  test('unbekanntes Beispiel mit Rest und zu große Zahlen ehrlich', () {
    final r = Call()..start('17 ÷ 3');
    expect(r.group('groups')!.pool, 2);
    r.answer(5);
    expect(r.said, contains('Rest'));
    expect((r.content('eq') as LumoBoardText).text, '17 ÷ 3 = 5 Rest 2');

    final big = Call()..start('345 × 12');
    expect(big.tutor.topic, LumoBoardTopic.outOfRange);
    expect(big.said, contains('kein Legebild'));
    expect(big.scene.ask!.answerKind, LumoBoardAnswerKind.yesNo);
  });

  test('falsch getrennte Silbe: To-ma-te statt Tom-a-te', () {
    final c = Call()..start('Wie trennt man Tomate?');
    expect(c.scene.ask!.answerKind, LumoBoardAnswerKind.syllables);
    c.answer('Tom-a-te');
    expect((c.content('child') as LumoBoardSyllables).parts, ['Tom', 'a', 'te']);
    expect((c.content('right') as LumoBoardSyllables).parts, ['To', 'ma', 'te']);
    expect(c.scene.markFor('child', 0)!.color, LumoBoardColor.red);
    expect(c.scene.markFor('child', 1)!.color, LumoBoardColor.red);
    expect(c.scene.markFor('child', 2), isNull, reason: '„te“ ist richtig');
    expect(c.said, contains('Grenze'));
    expect(c.scene.arrows.single.from, 'child');
    c.answer(3);
    expect(c.turn.finished, isTrue);
  });

  test('Silbe ohne Selbstlaut wird erklärt, ungeprüftes Wort nicht geraten', () {
    final c = Call()..start('Trenn Banane');
    c.answer(['Ban', 'an', 'e']);
    expect(c.said, contains('Silben'));
    final u = Call()..start('Trenn Quastenflosser');
    expect(u.said, contains('keine geprüfte Silbentrennung'));
  });

  test('Wie wächst eine Pflanze? mit spontaner Kastanien-Rückfrage', () {
    final c = Call()..start('Wie wächst eine Pflanze?');
    expect((c.content('proc') as LumoBoardProcess).steps.first, 'Samen');
    expect((c.scene.elements['pic'] as LumoBoardGraphicElement).graphic.mediaId,
        'sachkunde.pflanze.keimung');
    expect(c.scene.ask!.id, 'q-need');

    c.says('Ist eine Kastanie auch ein Samen?');
    expect(c.said, contains('Kastanie ist ein Samen'));
    expect((c.scene.elements['kastanie'] as LumoBoardGraphicElement).graphic.mediaId,
        'sachkunde.baum.rosskastanie');
    final arrow = c.scene.arrows.last;
    expect((arrow.from, arrow.to, arrow.toPart), ('kcard', 'proc', 0));
    expect(c.scene.elements.containsKey('proc'), isTrue, reason: 'Pflanze bleibt an der Tafel');
    expect(c.scene.ask!.id, 'q-resume');

    c.answer(true);
    expect(c.scene.ask!.id, 'q-need', reason: 'zurück zur offenen Frage');
    c.answer('Zucker');
    expect(c.said, contains('Zucker braucht der Samen nicht'));
    c.answer('Wasser und Wärme');
    expect(c.scene.ask!.id, 'q-first');
    c.answer('Die Wurzel');
    c.answer('Frucht mit Samen');
    expect(c.turn.finished, isTrue);
  });

  test('Welche Bäume tragen Früchte? Nachfragen, Alltag und Botanik getrennt', () {
    final c = Call()..start('Welche Bäume tragen Früchte?');
    expect(c.scene.ask!.id, 'q-meaning');
    expect(c.scene.ask!.expected, isNull, reason: 'keine richtige Antwort, nur Klärung');

    c.says('weiß nicht');
    expect(c.said, contains('nicht sicher'));
    expect(c.scene.ask!.id, 'q-meaning');

    c.answer('Obst zum Essen');
    expect(c.said, contains('Marille'));
    expect((c.scene.elements['baum'] as LumoBoardGraphicElement).graphic.mediaId,
        'sachkunde.baum.apfelbaum');
    c.answer(true);
    expect(c.said, contains('aus der Blüte'));
    expect(c.said, contains('Nadelbäume'));
    expect(c.scene.elements.containsKey('nadel'), isTrue);
    c.answer(true); // falsch
    expect(c.said, contains('Nicht ganz'));
    c.answer(false);
    expect(c.turn.finished, isTrue);

    final bot = Call()..start('Welche Bäume tragen Früchte?');
    bot.answer('Wie Forscher');
    expect(bot.said, contains('Eiche, Ahorn'));
  });

  test('unbekannte Frage: ehrlich, keine Websuche, Rückfrage', () {
    final c = Call()..start('Warum ist der Himmel blau?');
    expect(c.said, contains('kein geprüftes Tafelbild'));
    expect(c.scene.ask!.choices, ['Rechnen', 'Wörter', 'Natur']);
  });

  test('Zahlwörter aus der Spracherkennung', () {
    expect(lumoParseChildNumber('fünfzehn'), 15);
    expect(lumoParseChildNumber('einundzwanzig'), 21);
    expect(lumoParseChildNumber('Ich glaube 20'), 20);
    expect(lumoParseChildNumber('vielleicht'), isNull);
  });
}
