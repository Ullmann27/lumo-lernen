// Gemeinsame Fixture der neuen Tafelbausteine (Bruch, Zahlenstrahl, Geld,
// Balken; 14.12.2026). Der Node-Spiegel prüft dieselbe Datei in
// server/lumo-ai-proxy/test/boardBausteine.test.js – beide Prüfer müssen
// Status, Zahl der angenommenen Aktionen und Befunde gleich sehen.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_schema.dart';

const _path = 'test/lumo_call/board/fixtures/bausteine_turns.json';

void main() {
  test('Dart-Prüfer stimmt mit der gemeinsamen Bausteine-Fixture überein', () {
    final cases = jsonDecode(File(_path).readAsStringSync()) as List;
    expect(cases, isNotEmpty);
    final v = LumoBoardValidator();
    var turns = 0;
    for (final c in cases.cast<Map>()) {
      final known = <String>{};
      final seen = <String>{};
      int? lastSeq;
      for (final t in (c['turns'] as List).cast<Map>()) {
        turns++;
        final board = t['board'] as Map;
        final r = v.parse(jsonEncode(board),
            lastSeq: lastSeq, seenTurns: seen, knownIds: known);
        final want = t['expect'] as Map;
        final where = '${c['case']} / ${board['turnId']}';
        expect(r.status.name, want['status'], reason: where);
        expect(r.envelope?.actions.length ?? 0, want['accepted'], reason: where);
        expect(jsonEncode(r.issues.map((i) => i.toJson()).toList()),
            jsonEncode(want['issues']),
            reason: where);
        final env = r.envelope;
        if (env == null) continue;
        lastSeq = env.seq;
        seen.add(env.turnId);
        for (final a in env.actions) {
          if (a is LumoBoardStep && a.clear) known.retainAll(a.keep);
          if (a is LumoBoardWrite) known.add(a.id);
          if (a is LumoBoardGroup) known.add(a.id);
          if (a is LumoBoardShowGraphic) known.add(a.id);
        }
      }
    }
    expect(turns, greaterThanOrEqualTo(18));
  });
}
