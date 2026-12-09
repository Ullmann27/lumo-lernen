import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';
import 'baby_tutor_motion.dart';

/// Same bind-space pivots and skin groups as the website presenter.
/// Rotate the forearm around the elbow before lifting the entire arm.
/// Vertices on a rigid segment keep their distances throughout the arc.
class BoardRig {
  final _parts = List.generate(5, (_) => <(int, double)>[]);
  final _chalkParts = List.generate(5, (_) => <(int, double)>[]);
  final Set<int> seams = {};
  final _hands = List.generate(2, (_) => <(int, double)>[]);
  final _upper = List.generate(2, (_) => <(int, double)>[]);
  final _elbow = List.generate(2, (_) => <(int, double)>[]);
  BoardRig(BabyTutorMotion skin, Float32List rest, Int32List faces) {
    final arm = Float32List(skin.vertices);
    for (var i = 0; i < skin.vertices; i++) {
      final weights = List<double>.filled(5, 0);
      final paw = [0.0, 0.0];
      final upper = [0.0, 0.0], elbow = [0.0, 0.0];
      for (int k = i * 4; k < i * 4 + 4; k++) {
        final j = skin.bytes[k], w = skin.bytes[skin.weightsOffset + k] / 255;
        if (j == 3) upper[0] += w;
        if (j == 6) upper[1] += w;
        if (j == 4) elbow[0] += w;
        if (j == 7) elbow[1] += w;
        if (const {5, 17, 18, 19}.contains(j)) paw[0] += w;
        if (const {8, 22, 23, 24}.contains(j)) paw[1] += w;
        if (const {3, 4, 5, 17, 18, 19}.contains(j)) {
          weights[0] += w;
          if (j != 3) weights[1] += w;
        }
        if (const {6, 7, 8, 22, 23, 24}.contains(j)) {
          weights[2] += w;
          if (j != 6) weights[3] += w;
        }
        if (const {2, 20, 25}.contains(j)) weights[4] += w;
      }
      for (var side = 0; side < 2; side++) {
        if (paw[side] >= .55) _hands[side].add((i, paw[side]));
        if (upper[side] >= .32) _upper[side].add((i, upper[side]));
        if (elbow[side] >= .38) _elbow[side].add((i, elbow[side]));
      }
      arm[i] = weights[0] + weights[2];
      final x = rest[3 * i].abs(), y = rest[3 * i + 1];
      final sleeve = _fade((x - .245) / .16);
      final hood = _fade((y - .98) / .18);
      for (var k = 0; k < 5; k++) {
        if (weights[k] > 0) {
          _parts[k].add((3 * i, weights[k]));
          final mask = k == 4 ? hood : sleeve;
          if (mask > 0) _chalkParts[k].add((3 * i, weights[k] * mask));
        }
      }
    }
    for (int f = 0; f < faces.length; f += 4) {
      final a = faces[f], b = faces[f + 1], c = faces[f + 2];
      final y = (rest[3 * a + 1] + rest[3 * b + 1] + rest[3 * c + 1]) / 3;
      if (y > .50 &&
          y < .79 &&
          math.max(arm[a], math.max(arm[b], arm[c])) -
                  math.min(arm[a], math.min(arm[b], arm[c])) >
              .24) {
        seams.add(f);
      }
    }
  }

  static double _fade(double t) {
    final u = t.clamp(0, 1).toDouble();
    return u * u * (3 - 2 * u);
  }

  /// Palm anchor measured from the real, already posed paw vertices.
  (double, double)? projectedPaw(Float32List x, Float32List y, bool right) {
    final points = _hands[right ? 0 : 1];
    if (points.isEmpty) return null;
    var total = 0.0, sx = 0.0, sy = 0.0;
    for (final (i, weight) in points) {
      total += weight;
      sx += x[i] * weight;
      sy += y[i] * weight;
    }
    return (sx / total, sy / total);
  }

  Offset? _center(List<(int, double)> points, Float32List x, Float32List y) {
    if (points.isEmpty) return null;
    var total = 0.0, sx = 0.0, sy = 0.0;
    for (final (i, weight) in points) {
      total += weight;
      sx += x[i] * weight;
      sy += y[i] * weight;
    }
    return Offset(sx / total, sy / total);
  }

  /// Short chalk on the camera-facing board plane. Only the two arm
  /// segments rotate; the feet, pelvis and head are never moved by the pin.
  /// Clamp to reachable distance instead of extending the arm.
  void reachChalk(Float32List x, Float32List y, bool right, Offset requested,
      double weight) {
    final side = right ? 0 : 1;
    final s = _center(_upper[side], x, y);
    final e = _center(_elbow[side], x, y);
    final h = _center(_hands[side], x, y);
    if (s == null || e == null || h == null) return;
    final a = (e - s).distance, b = (h - e).distance;
    final ray = Offset.lerp(h, requested, weight)! - s;
    if (a < 2 || b < 2 || ray.distance < 1e-3) return;
    final distance = ray.distance.clamp((a - b).abs() + .2, a + b - .2);
    final angle = ray.direction;
    final bend = ((a * a + distance * distance - b * b) / (2 * a * distance))
        .clamp(-1.0, 1.0);
    // Keep a consistent elbow bend while the tip moves across the board.
    final bendSide = right ? -1 : 1;
    final direction = angle + bendSide * math.acos(bend);
    final nextElbow = s + Offset(math.cos(direction), math.sin(direction)) * a;
    final nextHand = s + ray / ray.distance * distance;
    final upperTurn = direction - (e - s).direction;
    _rotate2D(x, y, _chalkParts[side * 2], s, upperTurn);
    final lowerTurn =
        (nextHand - nextElbow).direction - (h - e).direction - upperTurn;
    _rotate2D(x, y, _chalkParts[side * 2 + 1], nextElbow, lowerTurn);
  }

  void _rotate2D(Float32List x, Float32List y, List<(int, double)> vertices,
      Offset center, double r) {
    final c = math.cos(r), s = math.sin(r);
    for (final (index, weight) in vertices) {
      final i = index ~/ 3;
      final dx = x[i] - center.dx, dy = y[i] - center.dy;
      x[i] += (dx * c - dy * s - dx) * weight;
      y[i] += (dx * s + dy * c - dy) * weight;
    }
  }

  void pose(Float32List p, double reach, double attention, bool right,
      {double pitch = 0, bool protectTorso = false}) {
    final side = right ? 1.0 : -1.0, arm = right ? 0 : 2;
    final tilt = (pitch * 180 / math.pi).clamp(-33.0, 40.0);
    _rotate(p, arm + 1, .325 * side, .755, right ? .29 : .24, -12 * reach, 0,
        19 * side * reach,
        protectTorso: protectTorso);
    _rotate(p, arm, .23 * side, .93, .25, -13 * reach, 0,
        (69 - tilt) * side * reach,
        protectTorso: protectTorso);
    _rotate(p, 4, 0, 1.15, .25, (1.5 + tilt * .23) * attention,
        15 * side * attention, -2 * side * attention,
        protectTorso: protectTorso);
  }

  void _rotate(Float32List p, int part, double px, double py, double pz,
      double x, double y, double z,
      {bool protectTorso = false}) {
    const rad = math.pi / 180;
    final cx = math.cos(x * rad),
        sx = math.sin(x * rad),
        cy = math.cos(y * rad),
        sy = math.sin(y * rad),
        cz = math.cos(z * rad),
        sz = math.sin(z * rad);
    for (final (i, w) in (protectTorso ? _chalkParts : _parts)[part]) {
      final a = p[i] - px, b = p[i + 1] - py, c = p[i + 2] - pz;
      final h = cx * b - sx * c, d = sx * b + cx * c, l = cy * a + sy * d;
      p[i] += w * (cz * l - sz * h - a);
      p[i + 1] += w * (sz * l + cz * h - b);
      p[i + 2] += w * (cy * d - sy * a - c);
    }
  }
}
