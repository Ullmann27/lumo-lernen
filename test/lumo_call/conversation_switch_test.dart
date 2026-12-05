import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_dialogue.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_session.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_board_view.dart';

void main() {
  const dialogue = GuidedOfflineDialogue();
  test('Zehnerbrücke, Rückfrage und Fachwechsel ohne Auflegen', () {
    final session = LumoCallSession();
    final first = session.begin();
    final minus = dialogue.interpret('Ich hänge bei 13 − 5').lesson!;
    expect(minus.current().board.moved, 0);
    for (var i = 0; i < 5; i++) {
      expect(minus.answer(4).correct, false);
    }
    expect(minus.repeat().board.moved, 0);
    expect(minus.answer(3).board.moved, 3);
    expect(dialogue.interpret('zwei oder drei', awaitingNumber: true).kind,
        LumoCallIntentKind.unclear);
    expect(minus.answer(2).board.moved, 5);
    expect(minus.answer(8).finished, true);
    final times = dialogue
        .interpret('Stopp, beim Malrechnen brauche ich auch Hilfe')
        .lesson!;
    session.begin();
    expect(session.accepts(first), false);
    expect(session.ended, false);
    expect(times.current().board.rows, 2);
    expect(times.current().board.cols, 4);
    expect(times.answer(7).finished, false);
    expect(times.answer(8).correct, true);
    final pending = session.begin();
    session.onBackground();
    expect(session.accepts(pending), false);
    expect(session.resume(), true);
    final last = session.begin();
    session.hangUp();
    expect(session.accepts(last), false);
    session.dispose();
  });
  for (final width in [320.0, 412.0, 720.0, 1024.0]) {
    testWidgets('Tafeln bei $width dp', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final task in ['13 − 5', '2 × 4']) {
        final board = dialogue.interpret(task).lesson!.current().board;
        await tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: Padding(
                    padding: const EdgeInsets.all(16),
                    child: LumoCallBoardView(board: board, quiet: true)))));
        expect(tester.takeException(), isNull);
      }
    });
  }
}
