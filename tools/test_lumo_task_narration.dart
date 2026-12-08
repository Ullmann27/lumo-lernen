import '../lib/features/learning/lumo_task_narration.dart';

void check(Object actual, Object expected) {
  if (actual != expected)
    throw StateError('Expected <$expected>, got <$actual>');
}

void main() {
  check(
    LumoTaskNarration.retry('8 + 7 = ?', unit: 'Plus bis 20', attempt: 1),
    'Wenn du zu 8 noch 7 dazuzählst, wie viele sind es zusammen?',
  );
  check(
    LumoTaskNarration.retry('13 − 5 = ?', unit: 'Minus bis 20', attempt: 1),
    'Wenn du von 13 genau 5 wegnimmst, wie viele bleiben übrig?',
  );
  check(
    LumoTaskNarration.retry('5 × 4 = ?', unit: 'Einmaleins', attempt: 1),
    'Stell dir 5 Gruppen mit je 4 vor. Wie viele sind es zusammen?',
  );
  check(
    LumoTaskNarration.retry('24 : 6 = ?', unit: 'Division', attempt: 1),
    'Verteile 24 gleichmäßig auf 6 Gruppen. Wie viele kommen in jede Gruppe?',
  );
  const story =
      'Mira hat 8 Äpfel. Sie bekommt 7 dazu. Wie viele hat sie jetzt?';
  check(
    LumoTaskNarration.retry(story, unit: 'Textaufgaben', attempt: 1),
    'Welche Angaben brauchst du für die Rechnung? $story',
  );
  check(
    LumoTaskNarration.retry(story, unit: 'Textaufgaben', attempt: 2),
    'Was sollst du am Ende herausfinden? $story',
  );
  const syllables = 'Sprich Banane. Wie viele Silben hörst du?';
  check(
    LumoTaskNarration.retry(syllables, unit: 'Silben', attempt: 1),
    'Sprich das Wort langsam und klatsche bei jeder Silbe. $syllables',
  );
  check(
    LumoTaskNarration.praise(unit: 'Silben', alone: true),
    'Richtig! Du hast die Silben erkannt.',
  );
  check(LumoTaskNarration.praise(unit: 'Silben', alone: false), '');
  check(LumoTaskNarration.praise(unit: 'Unbekannt', alone: true), '');
  check(LumoTaskNarration.read(story), story);
  check(
    LumoTaskNarration.read('Welche Form hat der Würfel?', twin: true),
    'Jetzt probierst du eine ähnliche Aufgabe allein. Welche Form hat der Würfel?',
  );
  check(LumoTaskNarration.matchesRecording('5 + 2 = ?', ['5 - 2 = ?']), false);
  check(LumoTaskNarration.matchesRecording('1,5 Euro', ['15 Euro']), false);
  check(LumoTaskNarration.matchesRecording('13 − 5 = ?', ['13 - 5 = ?']), true);
  check(
      LumoTaskNarration.matchesRecording(
          'Mira hat 8 Äpfel. Wie viele?', ['Mira hat 8 Äpfel.', 'Wie viele?']),
      true);
  check(LumoTaskNarration.recordingAlternatives('5 + 2 = ?').last,
      '5 plus 2 - wie viel ist das?');
  check(LumoTaskNarration.recordingAlternatives(story).length, 1);
  print('18 Aufgabensprach-Prüfungen bestanden.');
}
