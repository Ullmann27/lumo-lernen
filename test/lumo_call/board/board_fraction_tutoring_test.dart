import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_schema.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_tutor.dart';
import 'board_tutor_test.dart' show Call;

void main() {
  test('Anruftafel: 3/4, Zähler/Nenner nicht verwechseln und Transfer', () {
    final c = Call()..start('Kannst du mir erklären, was drei Viertel sind?');
    expect((c.content('eq') as LumoBoardWordCard).text, '3 von 4');
    expect(c.scene.ask?.expected, 4);
    c.answer(3);
    expect(c.said, contains('alle gleich großen Teile'));
    expect(c.scene.ask?.expected, 4);
    c.answer(4);
    expect(c.scene.ask?.expected, 3);
    c.answer(3);
    expect(c.scene.ask?.expected, 2);
    expect((c.content('eq') as LumoBoardWordCard).text, '2 von 4');
    c.answer(2);
    expect(c.turn.finished, isTrue);
  });

  test('Sachkunde: Nur Wasser ist noch keine vollständige Erklärung', () {
    final c = Call()..start('Wie wächst eine Pflanze?');
    c.says('nur Wasser');
    expect(c.scene.ask?.id, 'q-need');
    expect(c.said, contains('Wasser stimmt'));
    c.says('Wasser und Wärme');
    expect(c.scene.ask?.id, 'q-first');
  });

  test('Division unverändert, nullte und unechte Brüche nicht falsch erklären', () {
    expect((Call()..start('18 / 3')).scene.ask?.expected, 6);
    for (final q in ['Erklär mir den Bruch 5/4', 'Was ist der Bruch 1/0?']) {
      final c = Call()..start(q);
      expect(c.content('feld'), isNull, reason: q);
    }
  });
}
