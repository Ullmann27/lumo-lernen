import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/story/stellar_crystal_graph.dart';

void main() {
  const keys = <int, Map<String, String>>{
    2: {'first': '25 Sterne', 'math': '12', 'read': 'Den roten Schal', 'final_question': '12'},
    3: {'first': '233 Sterne', 'math': '48', 'read': 'Weil sie Regen erwartet', 'final_question': '235'},
    4: {'first': '2 223 Sterne', 'math': '288', 'read': 'Jemand könnte durch die Zaunlücke gekommen sein', 'final_question': '825'},
  };
  const success = {
    'first': 'first_success',
    'math': 'math_success',
    'read': 'read_success',
    'final_question': 'final_success',
  };

  void select(StellarCrystalSession s, String target) {
    final index = s.node.choices.indexWhere((c) => c.target == target);
    expect(index, greaterThanOrEqualTo(0));
    expect(s.choose(s.revision, index), isTrue);
  }

  for (final grade in keys.keys) {
    final nodes = stellarCrystalNodesForGrade(grade);
    test('grade $grade preserves topology and targeted answer keys', () {
      expect(nodes.length, 19);
      expect(nodes.values.fold<int>(0, (n, v) => n + v.choices.length), 27);
      for (final entry in nodes.entries) {
        final baseline = stellarCrystalNodes[entry.key]!;
        expect(entry.value.rewardSlot, baseline.rewardSlot);
        expect(entry.value.motionCue, baseline.motionCue);
        expect(entry.value.choices.map((c) => c.target).toSet(),
            baseline.choices.map((c) => c.target).toSet());
        expect(entry.value.choices.map((c) => c.label).toSet().length,
            entry.value.choices.length);
      }
      for (final entry in keys[grade]!.entries) {
        final choices = nodes[entry.key]!.choices;
        expect(choices.where((c) => c.target == success[entry.key]).single.label,
            entry.value);
      }
    });

    for (final route in ['math', 'read']) {
      test('grade $grade $route: every wrong answer, reward, reset', () {
        final s = StellarCrystalSession(grade: grade);
        expect(s.grade, grade);
        void answerQuestion(String id, int before, int after) {
          expect(s.nodeId, id);
          expect(s.crystals, before);
          final wrong = s.node.choices
              .where((c) => c.target != success[id]).map((c) => c.target).toList();
          expect(wrong.length, 2);
          for (final hint in wrong) {
            select(s, hint);
            expect(s.nodeId, hint);
            expect(s.crystals, before);
            expect(s.node.text, nodes[hint]!.text);
            select(s, id);
          }
          select(s, success[id]!);
          expect(s.crystals, after);
        }
        select(s, 'first');
        answerQuestion('first', 0, 1);
        select(s, 'choose');
        select(s, route);
        answerQuestion(route, 1, 2);
        select(s, 'final_question');
        answerQuestion('final_question', 2, 3);
        select(s, 'end');
        expect(s.completed, isTrue);
        final revision = s.revision;
        s.restart();
        expect(s.grade, grade);
        expect(s.crystals, 0);
        expect(s.choose(revision, 0), isFalse);
      });
    }
  }

  test('grade variants are immutable and invalid grades are bounded', () {
    for (final grade in [2, 3, 4]) {
      final nodes = stellarCrystalNodesForGrade(grade);
      expect(() => nodes.clear(), throwsUnsupportedError);
    }
    expect(StellarCrystalSession(grade: 1).grade, 2);
    expect(StellarCrystalSession(grade: 5).grade, 4);
  });
}
