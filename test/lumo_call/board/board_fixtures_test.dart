// Fixtures der Abnahmefälle: alle Offline-Turns als JSON, damit der
// Server-Validator (server/lumo-ai-proxy/test/boardActions.test.js) und
// Bot 2/Bot 4 dieselben Lieferungen prüfen können.
// Neu schreiben: LUMO_BOARD_FIXTURES=1 flutter test test/lumo_call/board/board_fixtures_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_scene.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_tutor.dart';

const _path = 'test/lumo_call/board/fixtures/abnahme_turns.json';

Map<String, Object?> _case(String name, String question, List<Object> steps) {
  final tutor = LumoBoardTutor();
  final player = LumoBoardPlayer();
  final turns = <Map<String, Object?>>[];
  void add(String? child, LumoBoardTurn t) {
    turns.add({'child': child, 'speech': t.speech, 'board': t.board, 'finished': t.finished});
    lumoApplyTurn(player, t);
  }

  add(question, tutor.start(question));
  for (final s in steps) {
    if (s is String && s.startsWith('!')) {
      add(s.substring(1), tutor.childSays(s.substring(1)));
    } else {
      final ask = player.scene.ask!;
      add('$s', tutor.respond(LumoBoardAnswer(questionId: ask.id, kind: ask.answerKind, value: s)));
    }
  }
  return {'case': name, 'turns': turns};
}

List<Map<String, Object?>> buildFixtures() => [
      _case('8+7 mit Zerlegung', '8 + 7', [3, 7, 2, 14, 15, 15]),
      _case('Bruch: Drei Viertel', 'Was sind drei Viertel?', [3, 4, 3, 2]),
      _case('5×4 mit Gruppen', '5 × 4', [9, 16]),
      _case('18÷3 mit Verteilung', '18 ÷ 3', [15, 6]),
      _case('unbekanntes Rechenbeispiel 34+27', '34 + 27', [51, 61]),
      _case('unbekanntes Rechenbeispiel 17÷3 mit Rest', '17 ÷ 3', [5]),
      _case('falsch getrennte Silbe', 'Wie trennt man Tomate?', ['Tom-a-te', 3]),
      _case('Wie wächst eine Pflanze? + Kastanie', 'Wie wächst eine Pflanze?',
          ['!Ist eine Kastanie auch ein Samen?', true, '!nur Wasser', 'Wasser und Wärme', 'Die Wurzel', 'Frucht mit Samen']),
      _case('Welche Bäume tragen Früchte? (unklar → Alltag → Botanik)', 'Welche Bäume tragen Früchte?',
          ['!weiß nicht', 'Obst zum Essen', true, false]),
      // Tafel-Nachhilfe (8.12.2026): neue Inhalte column, timesRow, array, words.
      _case('Tafel: schriftlich 347 + 285', '347 + 285', [12, 12, 13, 6]),
      _case('Tafel: schriftlich 702 − 358 (Ergänzen)', '702 - 358', [4, 4, 3]),
      _case('Tafel: 852 : 4', '852 : 4', [2, 3, 1, 3]),
      _case('Tafel: Merkhilfe 7 × 8', 'Wie merke ich mir 7 mal 8?', [40, 16, 56]),
      _case('Tafel: Adjektiv finden', 'Finde das Adjektiv: Der kleine Hund bellt.', ['bellt', 'kleine']),
      _case('Tafel: Subjekt finden', 'Finde das Subjekt: Der Hund bellt laut.', ['laut', 'der Hund']),
      _case('Tafel: Sachaufgabe nachfragen', 'Im Bus sitzen 12 Kinder, 4 steigen aus.', ['Es geht weg', 8]),
    ];

void main() {
  test('Fixtures der Abnahmefälle sind aktuell', () {
    final json = '${const JsonEncoder.withIndent('  ').convert(buildFixtures())}\n';
    final file = File(_path);
    if (Platform.environment.containsKey('LUMO_BOARD_FIXTURES')) {
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(json);
    }
    expect(file.readAsStringSync(), json,
        reason: 'LUMO_BOARD_FIXTURES=1 flutter test $_path neu schreiben');
  });
}
