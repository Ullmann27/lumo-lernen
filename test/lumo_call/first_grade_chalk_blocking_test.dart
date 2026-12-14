import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_trace_coach.dart';

void main() {
  test('face child, take a side step, write facing the board, turn back', () {
    final start = lumoChalkBlocking(0, first: true);
    final walk = lumoChalkBlocking(.20, first: true);
    final pen = lumoChalkBlocking(.53, first: true);
    final child = lumoChalkBlocking(1, first: true);
    expect(start.yaw, 0);
    expect(start.reach, 0);
    expect(walk.walking, isTrue);
    expect(walk.yaw, closeTo(math.pi / 2, .28));
    expect(pen.yaw.abs(), greaterThan(2.4));
    expect(pen.reach, 1);
    expect(pen.walking, isFalse);
    expect(child.yaw, 0);
    expect(child.reach, 0);
    expect(child.walking, isFalse);
    expect(child.travel, 1, reason: 'Wartet an der Tafel statt zurückzurutschen');
  });
}
