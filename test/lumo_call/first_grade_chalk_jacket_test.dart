import 'dart:typed_data';
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_mesh.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('writing arm moves without dragging actual center hoodie vertices',
      () async {
    final mesh = await BabyTutorMesh.load();
    final rig = mesh.rig!;
    final x = Float32List.fromList(
        List.generate(mesh.vertexCount, (i) => 100 * mesh.xyz[i * 3]));
    final y = Float32List.fromList(
        List.generate(mesh.vertexCount, (i) => -100 * mesh.xyz[i * 3 + 1]));
    final beforeX = Float32List.fromList(x), beforeY = Float32List.fromList(y);
    rig.reachChalk(x, y, true, const Offset(51, -102), 1);
    var checked = 0, moved = 0;
    for (var i = 0; i < mesh.vertexCount; i++) {
      final dx = (x[i] - beforeX[i]).abs(), dy = (y[i] - beforeY[i]).abs();
      if (beforeX[i].abs() < 24 && beforeY[i] < -47 && beforeY[i] > -106) {
        expect(dx + dy, lessThan(.001), reason: 'protected hoodie vertex $i');
        checked++;
      }
      if (dx + dy > 2) moved++;
    }
    expect(checked, greaterThan(50));
    expect(moved, greaterThan(10));
  });
}
