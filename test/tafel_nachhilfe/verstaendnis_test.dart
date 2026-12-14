// Verständnistest: freie Kindersätze durch den echten Weg des Anrufs
// (GuidedOfflineDialogue → lumoTafelPruefen → LumoBoardTutor.start).
// Schreibt mit LUMO_VT_OUT=/pfad/datei.md die Bewertungstabelle.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_scene.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_schema.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_tutor.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_dialogue.dart';
import 'package:lumo_lernen/domain/tutoring/tafel/lumo_tafel_routing.dart';

typedef Fall = ({String satz, Set<String> soll, String gebiet, bool luecke});

Fall f(String satz, String gebiet, Set<String> soll, {bool luecke = false}) =>
    (satz: satz, soll: soll, gebiet: gebiet, luecke: luecke);

const keine = <String>{'keine'};
const rechnen = {
  'altlektion',
  'bridgeTen',
  'addition',
  'subtraction',
  'multiplication',
  'division',
  'written',
  'timesTrick'
};

final faelle = <Fall>[
  f('sieben mal acht', 'Einmaleins',
      {'altlektion', 'multiplication', 'timesTrick'}),
  f('wie geht 23 mal 4 ich check des ned', 'schriftlich ×', {'written'}),
  f('was is a Nomen', 'Wortarten', {'wordClass'}),
  f('3/4 plus 1/2', 'Brüche (Lücke)', {'outOfRange'}, luecke: true),
  f('ich weiß ned wie man Rakete trennt', 'Silben', {'syllables'}),
  f('wie viel ist 8 plus 5', 'Zehnerübergang', {'altlektion', 'bridgeTen'}),
  f('zwölf minus sieben', 'Minus', {'altlektion', 'subtraction'}),
  f('was ist dreizehn minus fünf', 'Minus', {'altlektion', 'subtraction'}),
  f('347 + 285 kann i ned', 'schriftlich +', {'written'}),
  f('wie rechnet man 503 minus 278', 'schriftlich −', {'written'}),
  f('kannst du mir die Siebenerreihe zeigen', 'Reihe',
      {'timesRow', 'altlektion'}),
  f('wie lernt man das kleine Einmaleins', 'Einmaleins allgemein',
      {'timesRow', 'clarify'}),
  f('6 mal 7 merk ich mir nie', 'Merkhilfe', {'timesTrick'}),
  f('was ist ein Adjektiv', 'Wortarten', {'wordClass'}),
  f('Was ist das Verb in: Der Hund läuft schnell', 'Wortarten', {'wordClass'}),
  f('wo ist das Subjekt im Satz Mama kocht Suppe', 'Satzglieder',
      {'sentencePart'}),
  f('Was ist das Prädikat: Die Katze schläft auf dem Sofa', 'Satzglieder',
      {'sentencePart'}),
  f('wie trennt man Schmetterling', 'Silben', {'syllables'}),
  f('Silben von Banane', 'Silben', {'syllables', 'altlektion'}),
  f('wie viele Silben hat Schokolade', 'Silben', {'syllables', 'altlektion'}),
  f('trenn mal Fußball', 'Silben', {'syllables'}),
  f('Lisa hat 12 Äpfel und gibt 5 weg. Wie viele hat sie noch?', 'Sachaufgabe',
      {'clarify', 'subtraction'}),
  f('Tom hat 7 Autos und bekommt 6 dazu', 'Sachaufgabe',
      {'clarify', 'addition', 'bridgeTen'}),
  f('In der Klasse sind 24 Kinder, immer 4 an einem Tisch, wie viele Tische sind das?',
      'Sachaufgabe ÷', {'clarify', 'division'}),
  f('84 durch 4', 'Dividieren', {'written', 'division', 'altlektion'}),
  f('56 geteilt durch 7', 'Dividieren', {'division', 'altlektion', 'written'}),
  f('wieviel is neun mal sechs', 'Einmaleins',
      {'altlektion', 'multiplication', 'timesTrick'}),
  f('was ist hundertzwanzig plus dreihundert', 'schriftlich +',
      {'written', 'addition'}),
  f('1000 minus 357', 'schriftlich −', {'written'}),
  f('ich versteh die Aufgabe 15 - 8 nicht', 'Minus',
      {'altlektion', 'subtraction', 'bridgeTen'}),
  f('wie geht Plusrechnen mit Zehnerübergang', 'ohne Zahlen',
      {'clarify', 'altlektion', 'bridgeTen'}),
  f("ich versteh's immer noch nicht", 'ohne Kontext', {'clarify'}),
  f('anders erklären', 'ohne Kontext', {'clarify', 'steuerung:different'}),
  f('ich brauch Hilfe bei Deutsch', 'Fach offen', {'clarify'}),
  f('Das Wort Auto, welche Wortart ist das', 'Wortarten', {'wordClass'}),
  f('4 mal 25 untereinander schreiben', 'schriftlich ×',
      {'written', 'multiplication'}),
  f('wieviel ist 2 hoch 3', 'Potenzen (Lücke)', {'outOfRange'}, luecke: true),
  f('15 Prozent von 80', 'Prozent (Lücke)', {'outOfRange'}, luecke: true),
  f('was ist die Mehrzahl von Haus', 'Rechtschreibung/Grammatik (Lücke)',
      {'outOfRange'},
      luecke: true),
  f('wie schreibt man Ferien', 'Rechtschreibung (Lücke)', {'outOfRange'},
      luecke: true),
  f('Hallo Lumo', 'kein Auftrag', keine),
  f('ich mag Fußball', 'kein Auftrag', keine),
  f('Lumo i hob des Rechnen ned verstanden 8 + 7', 'Dialekt',
      {'altlektion', 'bridgeTen'}),
  f('was is vier mal fünfzehn', 'schriftlich ×', {'written', 'multiplication'}),
  f('achtmal sieben', 'Einmaleins',
      {'altlektion', 'multiplication', 'timesTrick'}),
  f('wie viel is 100 geteilt durch 4', 'Dividieren',
      {'division', 'altlektion', 'written'}),
  f('Wortarten erklären', 'Wortarten', {'wordClass', 'clarify'}),
  f('welches Wort ist das Adjektiv: Die rote Rose blüht', 'Wortarten',
      {'wordClass'}),
  f('zähl die Silben von Elefant', 'Silben', {'syllables'}),
  f('dreimal vier', 'Einmaleins', {'altlektion', 'multiplication'}),
  f('Einmaleins üben', 'Einmaleins allgemein',
      {'timesRow', 'clarify', 'altlektion'}),
  f('wie geht des mit dem Malnehmen 36 mal 5', 'schriftlich ×', {'written'}),
  f('was bedeutet Tunwort', 'Wortarten', {'wordClass'}),
  f('sechsundvierzig plus siebenundzwanzig', 'schriftlich +',
      {'written', 'addition', 'altlektion'}),
];

/// Zweite Runde: erst NACH dem Tuning geschrieben, nicht angepasst (Stichprobe
/// ohne Trainingsvorteil).
final faelleNeu = <Fall>[
  f('wie viel sind sieben mal sechs', 'Einmaleins', {'altlektion', 'multiplication', 'timesTrick'}),
  f('Lumo kannst du mir bitte 18 plus 27 erklären', 'Plus', {'altlektion', 'written', 'addition'}),
  f('i kenn mi bei 432 minus 187 ned aus', 'schriftlich −', {'written'}),
  f('wie schreibt man 56 durch 4 hin', 'Dividieren', {'altlektion', 'division', 'written'}),
  f('was ist ein Verb', 'Wortarten', {'wordClass'}),
  f('Finde das Nomen: Der Vogel singt ein Lied', 'Wortarten', {'wordClass'}),
  f('wie viele Silben hat Krokodil', 'Silben', {'syllables', 'altlektion'}),
  f('trenn Kaugummi bitte', 'Silben', {'syllables'}),
  f('Mia hat 3 Schachteln mit je 6 Stiften, wie viele Stifte sind das', 'Sachaufgabe ×', {'clarify', 'multiplication'}),
  f('wer ist das Subjekt bei Der Hund frisst Knochen', 'Satzglieder', {'sentencePart'}),
  f('die Neunerreihe', 'Reihe', {'timesRow', 'altlektion'}),
  f('wie rechnet man geteilt', 'ohne Zahlen', {'clarify', 'altlektion'}),
  f('ich kann nicht lesen', 'kein Rechnen', {'clarify', 'keine'}),
  f('wie ist das Wetter heute', 'kein Auftrag', keine),
  f('2/3 von 12', 'Brüche (Lücke)', {'outOfRange'}, luecke: true),
  f('was ist 5 hoch 2', 'Potenzen (Lücke)', {'outOfRange'}, luecke: true),
  f('wie schreibt man Schmetterling richtig', 'Rechtschreibung (Lücke)', {'outOfRange'}, luecke: true),
  f('ich möchte was über Tiere wissen', 'Sachunterricht (Lücke)', {'keine'}, luecke: true),
];

String route(String satz, LumoBoardTutor tutor) {
  final intent = const GuidedOfflineDialogue().interpret(satz);
  if (intent.kind == LumoCallIntentKind.startLesson &&
      !lumoTafelPruefen(intent.kind, satz)) {
    return 'altlektion';
  }
  if (lumoTafelPruefen(intent.kind, satz)) {
    final t = tutor.start(satz);
    return t.topic == LumoBoardTopic.unknown ? 'keine' : t.topic.name;
  }
  return 'steuerung:${intent.kind.name}';
}

void main() {
  test('Verständnistest: Trefferquote', () {
    final zeilen = StringBuffer();
    var treffer = 0;
    final luecken = <String>[];
    for (final fall in faelle) {
      final tutor = LumoBoardTutor();
      final weg = route(fall.satz, tutor);
      final ok = fall.soll.contains(weg);
      if (ok) treffer++;
      if (!ok) luecken.add('${fall.satz} → $weg');
      zeilen.writeln(
          '| ${fall.satz.replaceAll('|', '/')} | ${fall.gebiet} | ${fall.soll.join(' / ')} | $weg | ${ok ? 'ja' : '**nein**'} |');
    }
    final quote = (100 * treffer / faelle.length).toStringAsFixed(1);
    final out = Platform.environment['LUMO_VT_OUT'];
    if (out != null) {
      File(out).writeAsStringSync(
          '| Satz | Gebiet | erwartet | Ergebnis | Treffer |\n|---|---|---|---|---|\n$zeilen\nTreffer: $treffer von ${faelle.length} ($quote %)\n');
    }
    var neuOk = 0;
    final neuZeilen = StringBuffer();
    final neuMiss = <String>[];
    for (final fall in faelleNeu) {
      final weg = route(fall.satz, LumoBoardTutor());
      final ok = fall.soll.contains(weg);
      if (ok) {
        neuOk++;
      } else {
        neuMiss.add('${fall.satz} → $weg');
      }
      neuZeilen.writeln(
          '| ${fall.satz} | ${fall.gebiet} | ${fall.soll.join(' / ')} | $weg | ${ok ? 'ja' : '**nein**'} |');
    }
    if (out != null) {
      File('$out.neu.md').writeAsStringSync(
          '| Satz | Gebiet | erwartet | Ergebnis | Treffer |\n|---|---|---|---|---|\n$neuZeilen\nTreffer: $neuOk von ${faelleNeu.length}\n');
    }
    // ignore: avoid_print
    print('VT_NEU $neuOk/${faelleNeu.length}\n${neuMiss.join('\n')}');
    // ignore: avoid_print
    print(
        'VT_TREFFER $treffer/${faelle.length} = $quote %\n${luecken.join('\n')}');
  });

  group(
      'Hilfe passt zur Schwierigkeit (Fehler, „versteh nicht“, „anders erklären“)',
      () {
    final player = LumoBoardPlayer();
    String sagt(LumoBoardTurn t) => t.speech.join(' ');
    LumoBoardTurn antwort(LumoBoardTutor tu, LumoBoardTurn t, Object v) {
      final ask = (t.board['actions'] as List)
          .cast<Map>()
          .lastWhere((a) => a['type'] == 'ask');
      return tu.respond(LumoBoardAnswer(
          questionId: ask['id'] as String,
          kind: LumoBoardAnswerKind.values
              .firstWhere((k) => k.name == ask['answerKind']),
          value: v));
    }

    test(
        'schriftlich: „versteh ich nicht“ → Stelle gemeinsam, nicht dieselbe Frage',
        () {
      final tu = LumoBoardTutor();
      final t0 = tu.start('347 + 285');
      final t1 = tu.childSays('ich versteh des ned');
      expect(sagt(t1), isNot(equals(sagt(t0))));
      expect(sagt(t1), contains('gemeinsam'));
    });
    test(
        'Einmaleins-Trick: falsche Antwort → Hinweis zur Ankerreihe, dann „versteh nicht“ → Hilfe',
        () {
      final tu = LumoBoardTutor();
      final t0 = tu.start('Wie merke ich mir 7 mal 8?');
      final t1 = antwort(tu, t0, 45);
      expect(sagt(t1), isNot(equals(sagt(t0))));
      final t2 = tu.childSays('i versteh des ned');
      expect(sagt(t2), isNot(equals(sagt(t1))));
    });
    test('Zehnerübergang: „versteh nicht“ → kleinere Schritte', () {
      final tu = LumoBoardTutor();
      tu.start('8 + 5');
      final t = tu.erklaereAnders()!;
      expect(sagt(t), contains('kleineren Schritten'));
    });
    test('Silben: „anders erklären“ wiederholt nicht stumpf, sondern langsamer',
        () {
      final tu = LumoBoardTutor();
      final t0 = tu.start('Wie trennt man Rakete?');
      final t1 = tu.erklaereAnders()!;
      expect(sagt(t1), contains('langsam'));
      expect(t1.board['actions'], isNotEmpty);
      expect(player.load(t0.board).envelope, isNotNull);
    });
    test(
        'Adjektiv: falsches Wort → Hinweis, „versteh nicht“ → zeigt das gesuchte Wort',
        () {
      final tu = LumoBoardTutor();
      final t0 = tu.start('Finde das Adjektiv: Der kleine Hund bellt.');
      final t1 = antwort(tu, t0, 'Hund');
      expect(sagt(t1), isNot(equals(sagt(t0))));
      final t2 = tu.childSays('ich check des ned');
      expect(sagt(t2), contains('kleine'));
    });
    test('ohne Aufgabe: nichts zu erklären', () {
      expect(LumoBoardTutor().erklaereAnders(), isNull);
    });
    test('Sachaufgabe: Rechenart wählen → passende Tafel', () {
      final tu = LumoBoardTutor();
      final t0 =
          tu.start('Lisa hat 12 Äpfel und gibt 5 weg. Wie viele hat sie noch?');
      final t1 = antwort(tu, t0, 'Es geht weg');
      expect(t1.topic,
          anyOf(LumoBoardTopic.subtraction, LumoBoardTopic.bridgeTen));
    });
  });
}
