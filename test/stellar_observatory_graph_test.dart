import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/story/stellar_crystal_graph.dart';
import 'package:lumo_lernen/features/story/stellar_observatory_graph.dart';

/// Graph checks required by Masterauftrag §9 for every local mission:
/// reachability, cycles with exit, valid start/end, no duplicate crystals.
void main() {
  Set<String> reachable(Map<String, StellarNode> nodes, String start) {
    final seen = <String>{};
    final queue = <String>[start];
    while (queue.isNotEmpty) {
      final id = queue.removeLast();
      if (!seen.add(id)) continue;
      queue.addAll(nodes[id]!.choices.map((c) => c.target));
    }
    return seen;
  }

  /// All crystal masks collected on any path that reaches the end node.
  Set<int> terminalMasks(StellarMission mission, Map<String, StellarNode> nodes) {
    final masks = <int>{};
    final seen = <String>{};
    final queue = <(String, int)>[(mission.startId, 0)];
    while (queue.isNotEmpty) {
      final (id, mask) = queue.removeLast();
      if (!seen.add('$id|$mask')) continue;
      if (id == mission.endId) {
        masks.add(mask);
        continue;
      }
      for (final choice in nodes[id]!.choices) {
        final next = nodes[choice.target]!;
        if (choice.target == mission.endId &&
            mask != (1 << mission.crystalCount) - 1) {
          continue;
        }
        final slot = next.rewardSlot;
        expect(slot == 0 || (mask & (1 << (slot - 1))) == 0, isTrue,
            reason: 'duplicate crystal $slot at ${choice.target}');
        queue.add((choice.target, slot > 0 ? mask | (1 << (slot - 1)) : mask));
      }
    }
    return masks;
  }

  for (final mission in stellarMissions) {
    for (final grade in [2, 3, 4]) {
      final nodes = mission.nodesForGrade(grade);
      test('${mission.id} grade $grade: valid, reachable, finishable graph', () {
        expect(nodes.containsKey(mission.startId), isTrue);
        expect(nodes[mission.endId]!.choices, isEmpty);
        for (final node in nodes.values) {
          for (final choice in node.choices) {
            expect(nodes.containsKey(choice.target), isTrue,
                reason: '${node.title} -> ${choice.target}');
          }
          expect(node.choices.map((c) => c.label).toSet().length,
              node.choices.length);
          expect(node.title.trim(), isNotEmpty);
          expect(node.text.trim(), isNotEmpty);
        }
        expect(reachable(nodes, mission.startId).length, nodes.length);
        for (final id in nodes.keys) {
          expect(reachable(nodes, id), contains(mission.endId), reason: id);
        }
        final slots = nodes.values.map((n) => n.rewardSlot).where((s) => s > 0).toSet();
        expect(slots, {1, 2, 3});
        expect(terminalMasks(mission, nodes), {7});
      });
    }
  }

  test('observatory keeps one topology across grades with distinct content', () {
    final base = stellarObservatoryNodesForGrade(2);
    expect(base.length, 19);
    expect(base.values.fold<int>(0, (n, v) => n + v.choices.length), 27);
    for (final grade in [3, 4]) {
      final nodes = stellarObservatoryNodesForGrade(grade);
      expect(nodes.keys.toSet(), base.keys.toSet());
      for (final entry in nodes.entries) {
        final b = base[entry.key]!;
        expect(entry.value.rewardSlot, b.rewardSlot);
        expect(entry.value.motionCue, b.motionCue);
        expect(entry.value.choices.map((c) => c.target).toSet(),
            b.choices.map((c) => c.target).toSet());
      }
      for (final id in ['first', 'shape', 'time', 'final_question']) {
        expect(nodes[id]!.text, isNot(base[id]!.text), reason: '$grade/$id');
      }
      expect(() => nodes.clear(), throwsUnsupportedError);
    }
    expect(stellarObservatoryNodesForGrade(1), same(stellarObservatoryNodes));
    expect(stellarObservatoryNodesForGrade(9), same(stellarObservatoryNodesForGrade(4)));
  });

  const keys = <int, Map<String, String>>{
    2: {'first': '15', 'shape': 'Ein Quadrat', 'time': 'Um halb 8', 'final_question': 'Der gelbe Stern'},
    3: {'first': '35', 'shape': '24 cm', 'time': 'Um 19:20 Uhr', 'final_question': 'Den Jupiter'},
    4: {'first': '32', 'shape': '40 cm²', 'time': 'Um 22:15 Uhr', 'final_question': 'Auf Platz 4'},
  };

  for (final grade in keys.keys) {
    for (final route in ['shape', 'time']) {
      test('observatory grade $grade $route: all hints, rewards, end and restart', () {
        final s = StellarCrystalSession(grade: grade, mission: stellarObservatoryMission);
        void go(String target) {
          final i = s.node.choices.indexWhere((c) => c.target == target);
          expect(i, greaterThanOrEqualTo(0), reason: '${s.nodeId} -> $target');
          expect(s.choose(s.revision, i), isTrue);
        }
        void solve(String id, int before) {
          expect(s.nodeId, id);
          final correct = s.node.choices.singleWhere((c) => c.target == '${id}_success' || (id == 'final_question' && c.target == 'final_success'));
          expect(correct.label, keys[grade]![id]);
          for (final wrong in s.node.choices.where((c) => c != correct).toList()) {
            go(wrong.target);
            expect(s.crystals, before);
            go(id);
          }
          go(correct.target);
          expect(s.crystals, before + 1);
        }
        go('first');
        solve('first', 0);
        go('choose');
        go(route);
        solve(route, 1);
        go('final_question');
        solve('final_question', 2);
        go('end');
        expect(s.completed, isTrue);
        final stale = s.revision;
        s.restart();
        expect(s.nodeId, 'welcome');
        expect(s.crystals, 0);
        expect(s.choose(stale, 0), isFalse);
      });
    }
  }

  test('end is locked without all crystals and stale taps are rejected', () {
    final s = StellarCrystalSession(mission: stellarObservatoryMission);
    final rev = s.revision;
    expect(s.choose(rev, 0), isTrue);
    expect(s.choose(rev, 0), isFalse);
    expect(s.crystals, 0);
    expect(s.completed, isFalse);
  });

  // Writes the articy:draft X handoff candidate only when explicitly asked.
  // This is NOT an articy export; it is the graph from the Dart data model.
  test('optional graph handoff export', () {
    final dir = Platform.environment['LUMO_B_GRAPH_EXPORT_DIR'];
    if (dir == null || dir.isEmpty) return;
    final out = <String, Object>{
      'schema': 'lumo-stellar-graph/1',
      'source': 'lib/features/story/stellar_crystal_graph.dart + stellar_observatory_graph.dart',
      'note': 'Generated from the Dart data model by test/stellar_observatory_graph_test.dart. Not an articy:draft export or import.',
      'missions': [
        for (final mission in stellarMissions)
          {
            'id': mission.id,
            'title': mission.title,
            'start': mission.startId,
            'end': mission.endId,
            'crystals': mission.crystalCount,
            'grades': {
              for (final grade in [2, 3, 4])
                '$grade': {
                  for (final e in mission.nodesForGrade(grade).entries)
                    e.key: {
                      'stableId': '${mission.id}.${e.key}',
                      'title': e.value.title,
                      'text': e.value.text,
                      'rewardSlot': e.value.rewardSlot,
                      'motionCue': e.value.motionCue,
                      'choices': [
                        for (final c in e.value.choices)
                          {'label': c.label, 'target': '${mission.id}.${c.target}'},
                      ],
                    },
                },
            },
          },
      ],
    };
    final file = File('$dir/lumo-b-stellar-graphs.json');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(out)}\n');
  });
}
