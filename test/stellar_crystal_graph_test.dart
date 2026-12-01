import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/story/stellar_crystal_graph.dart';

void main() {
  void tap(StellarCrystalSession session, String label) {
    final index = session.node.choices.indexWhere((c) => c.label == label);
    expect(index, greaterThanOrEqualTo(0));
    expect(session.choose(session.revision, index), isTrue);
  }

  test('all nodes are reachable, can finish, and all edges resolve', () {
    expect(stellarCrystalNodes.length, 19);
    expect(stellarCrystalNodes.values.fold<int>(0, (n, v) => n + v.choices.length), 27);
    Set<String> reachable(String start) {
      final seen = <String>{};
      final queue = <String>[start];
      while (queue.isNotEmpty) {
        final id = queue.removeLast();
        if (!seen.add(id)) continue;
        final node = stellarCrystalNodes[id];
        expect(node, isNotNull);
        queue.addAll(node!.choices.map((choice) => choice.target));
      }
      return seen;
    }
    expect(reachable('welcome').length, stellarCrystalNodes.length);
    for (final id in stellarCrystalNodes.keys) {
      expect(reachable(id), contains('end'));
    }
  });

  for (final math in [true, false]) {
    test(math ? 'math route and all six relevant hints' : 'reading route and all six relevant hints', () {
      final s = StellarCrystalSession();
      tap(s, 'Zum Portal');
      tap(s, '24 Sterne');
      expect(s.nodeId, 'first_hint_a');
      tap(s, 'Noch einmal versuchen');
      tap(s, '11 Sterne');
      expect(s.nodeId, 'first_hint_b');
      expect(s.crystals, 0);
      tap(s, 'Noch einmal versuchen');
      tap(s, '25 Sterne');
      expect(s.crystals, 1);
      tap(s, 'Weiter zum Wegweiser');
      if (math) {
        tap(s, 'Brücke der Zahlen');
        tap(s, '7');
        expect(s.nodeId, 'math_hint');
        tap(s, 'Ich versuche es');
        tap(s, '16');
        expect(s.nodeId, 'math_hint2');
        tap(s, 'Ich versuche es');
        tap(s, '12');
      } else {
        tap(s, 'Wald der Geschichten');
        tap(s, 'Die Bank');
        expect(s.nodeId, 'read_hint');
        tap(s, 'Noch einmal lesen');
        tap(s, 'Einen blauen Hut');
        expect(s.nodeId, 'read_hint2');
        tap(s, 'Noch einmal lesen');
        tap(s, 'Den roten Schal');
      }
      expect(s.crystals, 2);
      tap(s, 'Zum letzten Tor');
      tap(s, '28');
      expect(s.nodeId, 'final_hint_a');
      tap(s, 'Noch einmal versuchen');
      tap(s, '8');
      expect(s.nodeId, 'final_hint_b');
      tap(s, 'Noch einmal versuchen');
      tap(s, '12');
      expect(s.crystals, 3);
      tap(s, 'Abenteuer abschließen');
      expect(s.completed, isTrue);
      expect(s.choose(s.revision, 0), isFalse);
      final stale = s.revision;
      s.restart();
      expect(s.crystals, 0);
      expect(s.nodeId, 'welcome');
      expect(s.choose(stale, 0), isFalse);
    });
  }

  test('stale double tap and invalid index cannot advance or earn', () {
    final s = StellarCrystalSession();
    final rev = s.revision;
    expect(s.choose(rev, -1), isFalse);
    expect(s.choose(rev, 3), isFalse);
    expect(s.choose(rev, 0), isTrue);
    expect(s.choose(rev, 0), isFalse);
    expect(s.nodeId, 'first');
    expect(s.crystals, 0);
    final answerRevision = s.revision;
    expect(s.choose(answerRevision, 1), isTrue);
    expect(s.choose(answerRevision, 1), isFalse);
    expect(s.crystals, 1);
  });
}
