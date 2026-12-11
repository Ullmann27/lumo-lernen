import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/explain/lumo_explain_guard.dart';
import 'package:lumo_lernen/core/explain/lumo_explain_model.dart';

const _task = ExplainInput(
  grade: 1,
  subject: 'Sachunterricht',
  unit: 'Tiere',
  prompt: 'Welches Tier hat ein Fell?',
  choices: ['Forelle', 'Hund', 'Ente', 'Käfer'],
  answer: 'Hund',
);

LumoTaskExplanation _e({
  List<String>? steps,
  String goal = 'Du suchst das Tier, das ein Fell trägt.',
  String check = 'Stell dir jedes Tier vor: Kannst du sein Fell streicheln?',
  List<String> anchors = const ['Fell'],
}) =>
    LumoTaskExplanation(
      way: 'Womit ist das Tier bedeckt?',
      goal: goal,
      steps: steps ??
          const [
            'Das wichtige Wort ist „Fell“. Fell sind weiche Haare am Körper.',
            'Geh alle vier durch: Forelle, Hund, Ente, Käfer. Womit ist '
                'jedes Tier bedeckt?',
            'Schuppen, Federn und ein harter Panzer sind kein Fell. Welches '
                'Tier bleibt übrig?',
          ],
      check: check,
      anchors: anchors,
    );

void main() {
  test('eine saubere Erklärung besteht', () {
    expect(LumoExplainGuard.problems(_task, _e()), isEmpty);
  });

  test('die Lösung allein zu nennen fällt auf', () {
    final leak = _e(steps: const [
      'Das wichtige Wort ist „Fell“. Fell sind weiche Haare am Körper.',
      'Ein Hund hat weiche Haare am ganzen Körper.',
      'Schuppen und Federn sind kein Fell. Welches Tier bleibt übrig?',
    ]);
    expect(LumoExplainGuard.problems(_task, leak).join(),
        contains('nennt die Lösung'));
    expect(LumoExplainGuard.safe(_task, leak), isFalse);
  });

  test('eine Zahl als Lösung fällt auf, Zahlen der Aufgabe nicht', () {
    const sum = ExplainInput(
      grade: 3,
      subject: 'Mathematik',
      unit: 'Schriftliche Addition',
      prompt: 'Schriftlich: 283 + 165 = ?',
      choices: ['118', '548', '448', '458'],
      answer: '448',
    );
    LumoTaskExplanation make(String third) => LumoTaskExplanation(
          way: 'Stelle für Stelle',
          goal: 'Du suchst die Summe von 283 und 165.',
          steps: [
            'Schreib 283 und 165 untereinander, Einer unter Einer.',
            'Beginne rechts: 3 Einer und 5 Einer.',
            third,
          ],
          check: 'Überschlage: 300 und 150 liegen in der Nähe.',
          anchors: const ['283', '165'],
        );
    expect(
        LumoExplainGuard.problems(
            sum, make('Bei den Zehnern entsteht ein Übertrag.')),
        isEmpty);
    expect(
        LumoExplainGuard.problems(sum, make('Am Ende steht dort 448.')).join(),
        contains('nennt die Lösung 448'));
  });

  test('Floskeln, Wiederholungen und fehlender Bezug fallen auf', () {
    final generic = _e(
      goal: 'Du suchst die passende Karte in dieser Runde.',
      check: 'Denk noch einmal in Ruhe über alles nach.',
      anchors: const ['Frage'],
      steps: const [
        'Überlege in Ruhe und denke gut nach.',
        'Überlege in Ruhe und denke gut nach. Probiere jede Antwort einzeln.',
        'Denke an das, was du schon gelernt hast.',
      ],
    );
    final found = LumoExplainGuard.problems(_task, generic).join('\n');
    expect(found, contains('Floskel'));
    expect(found, contains('keine neue Stufe'));
    expect(found, contains('bezug'));
  });
}
