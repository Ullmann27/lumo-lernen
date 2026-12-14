// Neue Tafel-Inhalte in lumo.board.v1 – gleiche Fälle wie der Server-Test
// (server/lumo-ai-proxy/test/boardActions.test.js), damit App und Server
// dieselben Regeln haben.
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_schema.dart';

Map<String, Object?> env(List<Object?> actions) =>
    {'schema': 'lumo.board.v1', 'turnId': 't-1', 'seq': 1, 'actions': actions};
Map<String, Object?> w(String id, Map<String, Object?> content) =>
    {'type': 'write', 'id': id, 'content': content};

void main() {
  final v = LumoBoardValidator();

  test('gültige neue Inhalte', () {
    final r = v.parse(env([
      w('col', {'kind': 'column', 'rows': ['347', '285'], 'op': '+', 'carry': '_1_', 'result': '_?2'}),
      w('stellen', {'kind': 'column', 'rows': ['852']}),
      w('reihe', {'kind': 'timesRow', 'factor': 8, 'mark': 7, 'hide': true}),
      w('feld', {'kind': 'array', 'rows': 7, 'cols': 8, 'split': 5, 'color': 'blue'}),
      w('satz', {'kind': 'words', 'parts': ['Der', 'kleine', 'Hund', 'bellt'], 'tags': ['none', 'adjektiv', 'nomen', 'verb']}),
    ]));
    expect(r.issues, isEmpty);
    final acts = r.envelope!.actions.cast<LumoBoardWrite>();
    final col = acts[0].content as LumoBoardColumn;
    expect((col.width, col.partCount, col.op), (3, 3, '+'));
    final row = acts[2].content as LumoBoardTimesRow;
    expect((row.factor, row.mark, row.hide, row.partCount), (8, 7, true, 10));
    final feld = acts[3].content as LumoBoardArray;
    expect((feld.rows, feld.cols, feld.split, feld.partCount), (7, 8, 5, 7));
    final satz = acts[4].content as LumoBoardWords;
    expect(satz.tags[1], LumoBoardWordTag.adjektiv);
    expect(satz.textLength, 'DerkleineHundbellt'.length);
  });

  test('ungültige neue Inhalte werden einzeln verworfen (wie am Server)', () {
    final r = v.parse(env([
      w('ok', {'kind': 'text', 'text': 'ok'}),
      w('a', {'kind': 'column', 'rows': ['12a']}),
      w('b', {'kind': 'column', 'rows': ['1', '2', '3', '4']}),
      w('c', {'kind': 'column', 'rows': ['12'], 'op': '/'}),
      w('d', {'kind': 'column', 'rows': ['12'], 'result': '<b>'}),
      w('e', {'kind': 'timesRow', 'factor': 11}),
      w('f', {'kind': 'timesRow', 'factor': 3, 'hide': 'ja'}),
      w('g', {'kind': 'array', 'rows': 5, 'cols': 4, 'split': 5}),
      w('h', {'kind': 'words', 'parts': ['Der', 'Hund'], 'tags': ['none']}),
      w('i', {'kind': 'words', 'parts': ['Der', 'Hund'], 'tags': ['none', 'boese']}),
      w('j', {'kind': 'words', 'parts': ['https://x'], 'tags': ['none']}),
    ]));
    expect(r.envelope!.actions, hasLength(1));
    expect(r.issues.map((i) => i.code.name).toList(), [
      'forbiddenContent', 'outOfRange', 'outOfRange', 'forbiddenContent', 'outOfRange',
      'badType', 'outOfRange', 'badType', 'outOfRange', 'forbiddenContent',
    ]);
  });
}
