import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_scene.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_schema.dart';

Map<String, Object?> env(int seq, List<Object?> actions) =>
    {'schema': 'lumo.board.v1', 'turnId': 't-$seq', 'seq': seq, 'actions': actions};

void main() {
  final turn = env(1, [
    {'type': 'write', 'id': 'eq', 'content': {'kind': 'math', 'text': '5 × 4 = ?'}, 'cue': 0},
    {'type': 'group', 'id': 'g', 'groups': 5, 'perGroup': 4, 'cue': 1},
    {'type': 'pointAt', 'target': 'g', 'part': 0, 'cue': 2},
    {'type': 'ask', 'id': 'q', 'question': 'Wie viele?', 'answerKind': 'number', 'cue': 3},
  ]);

  test('Aktionen laufen synchron zu den Sprachsegmenten', () {
    final p = LumoBoardPlayer()..load(turn);
    expect(p.scene.elements, isEmpty);
    p.onSpeechCue(0);
    expect(p.scene.elements.keys, ['eq']);
    p.onSpeechCue(1);
    expect(p.scene.elements.keys, ['eq', 'g']);
    expect(p.scene.pointer, isNull);
    p.onSpeechCue(2);
    expect(p.scene.pointer!.target, 'g');
    expect(p.scene.ask, isNull);
    p.onSpeechDone();
    expect(p.scene.ask!.id, 'q');
    expect(p.state, LumoBoardPlayerState.idle);
  });

  test('Unterbrechung verwirft noch nicht gespielte Aktionen', () {
    final p = LumoBoardPlayer()..load(turn);
    p.onSpeechCue(0);
    p.interrupt();
    p.onSpeechDone();
    expect(p.scene.elements.keys, ['eq']);
    expect(p.state, LumoBoardPlayerState.interrupted);
    // Nächste Lieferung nach Unterbrechung wird angenommen.
    expect(p.load(env(2, [
      {'type': 'highlight', 'target': 'eq', 'color': 'green'}
    ])).status, LumoBoardBatchStatus.ok);
    p.playAll();
    expect(p.scene.markFor('eq')!.color, LumoBoardColor.green);
  });

  test('Sitzungsende: nichts mehr annehmen, Tafel bleibt sichtbar', () {
    final p = LumoBoardPlayer()..load(turn);
    p.onSpeechCue(1);
    p.endSession();
    p.onSpeechDone();
    expect(p.scene.elements.keys, ['eq', 'g'], reason: 'Tafel bleibt (Offline-Tafel)');
    expect(p.scene.ask, isNull, reason: 'keine weitere Frage nach Ende');
    final late = p.load(env(2, [
      {'type': 'write', 'id': 'x', 'content': {'kind': 'text', 'text': 'zu spät'}}
    ]));
    expect(late.status, LumoBoardBatchStatus.rejected);
    expect(late.issues.single.code, LumoBoardIssueCode.sessionEnded);
    expect(p.scene.elements.containsKey('x'), isFalse);
  });

  test('Wiederverbindung: gleiche Lieferung wird nicht doppelt gespielt', () {
    final p = LumoBoardPlayer()..load(turn);
    p.playAll();
    final rev = p.scene.revision;
    expect(p.load(turn).issues.single.code, LumoBoardIssueCode.duplicateTurn);
    expect(p.scene.revision, rev);
  });

  test('ungültige Lieferung lässt die Tafel unverändert', () {
    final p = LumoBoardPlayer()..load(turn);
    p.playAll();
    final before = p.scene;
    final r = p.load({'schema': 'lumo.board.v1', 'turnId': 't-9', 'seq': 9, 'actions': [
      {'type': 'eval', 'code': 'x'}
    ]});
    expect(r.status, LumoBoardBatchStatus.rejected);
    expect(identical(p.scene, before), isTrue);
  });

  test('step.clear mit keep räumt Pfeile und Markierungen mit auf', () {
    final p = LumoBoardPlayer()..load(turn);
    p.playAll();
    p.load(env(2, [
      {'type': 'arrow', 'from': 'eq', 'to': 'g'},
      {'type': 'highlight', 'target': 'g'},
      {'type': 'step', 'index': 2, 'total': 2, 'clear': true, 'keep': ['eq']},
    ]));
    p.playAll();
    expect(p.scene.elements.keys, ['eq']);
    expect(p.scene.arrows, isEmpty);
    expect(p.scene.marks, isEmpty);
    expect(p.scene.pointer, isNull);
  });
}
