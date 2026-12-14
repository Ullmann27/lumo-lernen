import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/reading/reading_live_follow.dart';

void main() {
  const follower = ReadingLiveFollower();
  const sentence = <String>['Lumo', 'läuft', 'in', 'den', 'Garten.'];

  ReadingLivePosition follow(String transcript,
          [List<String> words = sentence]) =>
      follower.follow(words: words, transcript: transcript);

  test('Spur geht mit jedem gehörten Wort genau ein Wort weiter', () {
    final steps = <String>[
      '',
      'Lumo',
      'Lumo läuft',
      'Lumo läuft in',
      'Lumo läuft in den',
    ];
    for (final (index, transcript) in steps.indexed) {
      final position = follow(transcript);
      expect(position.readCount, index, reason: transcript);
      expect(position.activeIndex, index, reason: transcript);
      expect(position.complete, isFalse, reason: transcript);
    }
    final done = follow('Lumo läuft in den Garten');
    expect(done.readCount, 5);
    expect(done.activeIndex, 4);
    expect(done.complete, isTrue);
  });

  test('angefangenes Wort bleibt aktiv, ohne als gelesen zu zählen', () {
    final position = follow('Lumo lä');
    expect(position.readCount, 1);
    expect(position.activeIndex, 1);
    expect(position.wordStarted, isTrue);
  });

  test('ein unklarer Laut hält die Spur nicht mehr dauerhaft an', () {
    // Vorher brach die Spur beim ersten fremden Wort ab und blieb stehen.
    expect(follow('Lumo Banane läuft in den Garten').complete, isTrue);
    expect(follow('Lumo äh läuft in den Garten').complete, isTrue);
  });

  test('ein von der Erkennung verpasstes Wort wird übersprungen', () {
    final position = follow('Lumo in den Garten');
    expect(position.complete, isTrue);
    final missingLong = follow('Lumo läuft den Garten');
    expect(missingLong.complete, isTrue);
  });

  test('getrennt und zusammen erkannte Wörter werden zugeordnet', () {
    const words = <String>['Die', 'Sonnenblume', 'wächst', 'hoch.'];
    expect(follow('die Sonnen Blume wächst hoch', words).complete, isTrue);
    expect(follow('Lumo läuft inden Garten').complete, isTrue);
  });

  test('Ziffern der Erkennung passen zu Zahlwörtern', () {
    const words = <String>['Ich', 'habe', 'drei', 'Äpfel.'];
    expect(follow('ich habe 3 Äpfel', words).complete, isTrue);
  });

  test('kurze Wörter brauchen einen genauen Treffer', () {
    const words = <String>['der', 'Hund', 'bellt'];
    expect(follow('die', words).readCount, 0);
    expect(follow('der', words).readCount, 1);
  });

  test('fremde Sätze bewegen die Spur nicht', () {
    final position = follow('Hallo Mama wie geht es dir');
    expect(position.readCount, 0);
    expect(position.complete, isFalse);
  });

  test('Lumo-Varianten der Erkennung zählen als Lumo', () {
    expect(follow('Limo läuft').readCount, 2);
  });
}
