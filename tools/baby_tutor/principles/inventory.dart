import 'dart:convert';
import 'dart:io';
import 'package:lumo_lernen/domain/tutoring/group_lesson.dart';
import 'package:lumo_lernen/domain/tutoring/bridge_rehearsal.dart';
import 'package:lumo_lernen/domain/tutoring/principle_lesson.dart';
import 'package:lumo_lernen/core/tutor_mouth_track.dart';

void main() {
  final lines = <String>{};
  void full(PrincipleLesson t) {
    lines.addAll([
      for (int i = 0; i < 3; i++) t.example.line(i),
      t.ask(0),
      'Genau! ${t.ask(1)}',
      t.handoff,
      t.repair(0, 2, 1),
      t.repair(0, 2, 2),
      t.repair(1, 4, 1),
      t.repair(1, 4, 2)
    ]);
  }

  full(GroupLesson.read('4 × 4', '16')!);
  full(GroupLesson.read('5 × 4', '20')!);
  full(BridgeRehearsal.read('8 + 5', '13')!);
  for (int w = 1; w <= 10; w++) {
    for (int r in [3, 4]) {
      for (int i = 0; i < 3; i++) {
        lines.add(GroupLesson.read('$r × $w', '${r * w}')!.example.line(i));
      }
    }
  }
  stdout.writeln(jsonEncode([
    for (final s in lines)
      {
        'text': s,
        'spoken_text': s.replaceAll('1 Kugel', 'eine Kugel').replaceAllMapped(
            RegExp(r'\d+'), (m) => TutorMouthTrack.number(int.parse(m[0]!)))
      }
  ]));
}
