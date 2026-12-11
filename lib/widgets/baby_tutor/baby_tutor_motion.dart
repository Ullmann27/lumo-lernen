import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';

/// Mix two row-major, rigid skinning poses without shrinking the forearm
/// or shearing the chest. Interpolating raw 3×3 matrices shortens their axes
/// in the middle of a gesture. Translation still follows the original blend.
/// [out] may alias either input (the 12 source values are read before writing).
void blendTutorJoint(Float32List a, int i, Float32List b, int j, double t,
    Float32List out, int k) {
  double at(int q) => a[i + q] + (b[j + q] - a[i + q]) * t;
  final tx = at(3), ty = at(7), tz = at(11);
  var x = at(0), y = at(1), z = at(2);
  var u = at(4), v = at(5), w = at(6);
  var len = math.sqrt(x * x + y * y + z * z);
  if (len > 1e-5) {
    x /= len;
    y /= len;
    z /= len;
    final dot = u * x + v * y + w * z;
    u -= dot * x;
    v -= dot * y;
    w -= dot * z;
    len = math.sqrt(u * u + v * v + w * w);
  }
  if (len <= 1e-5) {
    // At an antipodal turn the policy is to keep a real authored rotation.
    // This leaves a stable silhouette instead of a zero-length matrix axis.
    final nearest = t < .5 ? a : b;
    final start = t < .5 ? i : j;
    out.setRange(k, k + 12, nearest, start);
  } else {
    u /= len;
    v /= len;
    w /= len;
    out[k] = x;
    out[k + 1] = y;
    out[k + 2] = z;
    out[k + 4] = u;
    out[k + 5] = v;
    out[k + 6] = w;
    out[k + 8] = y * w - z * v;
    out[k + 9] = z * u - x * w;
    out[k + 10] = x * v - y * u;
  }
  out[k + 3] = tx;
  out[k + 7] = ty;
  out[k + 11] = tz;
}

/// Mix two whole poses of [out].length ~/ 12 joints. Each rotation is mixed
/// by [blendTutorJoint]. With [pivots] (rest position of every joint) and
/// [parents] (index of its parent bone, -1 for the root, parents first) every
/// joint is then hung back onto its parent: mixing translations linearly
/// moved the pivot and lifted the shoulder off the trunk during a hand-over.
/// [out] may alias either input. [anchors] is scratch space of 3 per joint.
void blendTutorPose(
    Float32List a, int i, Float32List b, int j, double t, Float32List out,
    {Float32List? pivots, Int32List? parents, Float32List? anchors}) {
  final count = out.length ~/ 12;
  if (pivots == null || parents == null) {
    for (var k = 0; k < count * 12; k += 12) {
      blendTutorJoint(a, i + k, b, j + k, t, out, k);
    }
    return;
  }
  final anchor = anchors ?? Float32List(count * 3);
  // Where each pivot sits relative to its parent in both poses. The root
  // keeps the mixed position of its own pivot.
  for (var n = 0; n < count; n++) {
    final x = pivots[n * 3], y = pivots[n * 3 + 1], z = pivots[n * 3 + 2];
    final k = n * 12, p = parents[n] * 12;
    for (var row = 0; row < 12; row += 4) {
      var from = a[i + k + row] * x +
          a[i + k + row + 1] * y +
          a[i + k + row + 2] * z +
          a[i + k + row + 3];
      var to = b[j + k + row] * x +
          b[j + k + row + 1] * y +
          b[j + k + row + 2] * z +
          b[j + k + row + 3];
      if (p >= 0) {
        from -= a[i + p + row] * x +
            a[i + p + row + 1] * y +
            a[i + p + row + 2] * z +
            a[i + p + row + 3];
        to -= b[j + p + row] * x +
            b[j + p + row + 1] * y +
            b[j + p + row + 2] * z +
            b[j + p + row + 3];
      }
      anchor[n * 3 + row ~/ 4] = from + (to - from) * t;
    }
  }
  for (var k = 0; k < count * 12; k += 12) {
    blendTutorJoint(a, i + k, b, j + k, t, out, k);
  }
  for (var n = 0; n < count; n++) {
    final x = pivots[n * 3], y = pivots[n * 3 + 1], z = pivots[n * 3 + 2];
    final k = n * 12, p = parents[n] * 12;
    for (var row = 0; row < 12; row += 4) {
      var target = anchor[n * 3 + row ~/ 4];
      if (p >= 0) {
        target += out[p + row] * x +
            out[p + row + 1] * y +
            out[p + row + 2] * z +
            out[p + row + 3];
      }
      out[k + row + 3] = target -
          (out[k + row] * x + out[k + row + 1] * y + out[k + row + 2] * z);
    }
  }
}

/// The GLB and this mobile cache are sampled from the same retargeted poses.
class BabyTutorMotion {
  BabyTutorMotion._(this.vertices, this.joints, this.weightsOffset, this.bytes,
      this.clips, this.pivots, this.parents);

  final int vertices, joints, weightsOffset;
  final Uint8List bytes;
  final Map<String, ({int offset, int frames, double seconds, bool loop})>
      clips;
  late final Float32List _floats = Float32List.sublistView(bytes);
  late final Float32List _pose = Float32List(joints * 12);
  late final Float32List _previous = Float32List(joints * 12);
  late final Float32List _anchors = Float32List(joints * 3);

  /// Rest position and parent of every joint, when the set provides them.
  final Float32List? pivots;
  final Int32List? parents;
  static final _cached = <String, Future<BabyTutorMotion>>{};

  /// `motion` holds the first lesson gestures. `meshy_motion` holds the
  /// Meshy rig with its walk, board and reaction clips.
  static Future<BabyTutorMotion> load([String set = 'motion']) =>
      _cached[set] ??= _read(set);

  static Future<BabyTutorMotion> _read(String set) async {
    final meta =
        jsonDecode(await rootBundle.loadString('assets/baby_tutor/$set.json'));
    final bytes = Uint8List.sublistView(
        await rootBundle.load('assets/baby_tutor/$set.bin'));
    final vertices = meta['vertices'] as int, joints = meta['joints'] as int;
    final weights = meta['weightsOffset'] as int;
    if (weights != 4 * vertices || joints <= 0 || bytes.length < weights * 2) {
      throw const FormatException('Ungültige Skelettgewichte');
    }
    final clips =
        <String, ({int offset, int frames, double seconds, bool loop})>{};
    for (final entry in (meta['clips'] as Map).entries) {
      final raw = entry.value;
      final offset = raw['offset'] as int, frames = raw['frames'] as int;
      if (offset % 4 != 0 ||
          offset < weights * 2 ||
          frames < 2 ||
          offset + frames * joints * 48 > bytes.length) {
        throw const FormatException('Ungültige Skelettbewegung');
      }
      clips[entry.key as String] = (
        offset: offset ~/ 4,
        frames: frames,
        seconds: (raw['seconds'] as num).toDouble(),
        loop: raw['loop'] as bool
      );
    }
    Float32List? pivots;
    Int32List? parents;
    if (meta['pivots'] != null && meta['parents'] != null) {
      pivots = Float32List.fromList([
        for (final pivot in meta['pivots'] as List)
          for (final value in pivot as List) (value as num).toDouble()
      ]);
      parents = Int32List.fromList((meta['parents'] as List).cast<int>());
      var ordered = pivots.length == joints * 3 && parents.length == joints;
      for (var k = 0; ordered && k < joints; k++) {
        ordered = parents[k] >= -1 && parents[k] < k;
      }
      if (!ordered) throw const FormatException('Ungültige Gelenkpunkte');
    }
    return BabyTutorMotion._(
        vertices, joints, weights, bytes, clips, pivots, parents);
  }

  void _sample(
      Float32List pose,
      ({int offset, int frames, double seconds, bool loop}) track,
      double phase) {
    final t = phase.clamp(0.0, 1.0) * (track.frames - 1);
    final lo = track.offset + t.floor() * pose.length;
    final hi = track.offset + t.ceil() * pose.length;
    final fraction = t - t.floor();
    if (lo == hi) {
      pose.setRange(0, pose.length, _floats, lo);
      return;
    }
    blendTutorPose(_floats, lo, _floats, hi, fraction, pose,
        pivots: pivots, parents: parents, anchors: _anchors);
  }

  void _bindPose(Float32List pose) {
    pose.fillRange(0, pose.length, 0);
    for (var i = 0; i < pose.length; i += 12) {
      pose[i] = pose[i + 5] = pose[i + 10] = 1;
    }
  }

  /// Copy the effective skinned pose, including any interrupted blend.
  /// The next gesture can start exactly where the previous frame was.
  Float32List capturePose(String clip, double phase,
      {String? from,
      double fromPhase = 0,
      double mix = 1,
      bool bindPose = false,
      bool fromBindPose = false,
      Float32List? fromPose}) {
    _compose(
        clip, phase, from, fromPhase, mix, bindPose, fromBindPose, fromPose);
    return Float32List.fromList(_pose);
  }

  void _compose(String clip, double phase, String? from, double fromPhase,
      double mix, bool bindPose, bool fromBindPose, Float32List? fromPose) {
    final track = clips[clip];
    if (track == null || bindPose) {
      _bindPose(_pose);
    } else {
      _sample(_pose, track, phase);
    }
    if (mix >= 1) return;
    final captured = fromPose != null && fromPose.length == _pose.length;
    final before = from == null ? null : clips[from];
    if (!captured && before == null) return;
    if (captured) {
      _previous.setAll(0, fromPose);
    } else if (fromBindPose) {
      _bindPose(_previous);
    } else {
      _sample(_previous, before!, fromPhase);
    }
    if (mix <= 0) {
      _pose.setAll(0, _previous);
      return;
    }
    blendTutorPose(_pose, 0, _previous, 0, 1 - mix, _pose,
        pivots: pivots, parents: parents, anchors: _anchors);
  }

  /// Moves [xyz] into the pose of [clip] at [phase], optionally mixed with
  /// a prior clip or a captured pose from a transition already under way.
  void deform(Float32List xyz, String clip, double phase,
      {String? from,
      double fromPhase = 0,
      double mix = 1,
      bool bindPose = false,
      bool fromBindPose = false,
      Float32List? fromPose}) {
    if (!clips.containsKey(clip) || xyz.length != vertices * 3) return;
    if (bindPose &&
        (mix >= 1 || (fromPose == null && (from == null || fromBindPose))))
      return;
    _compose(
        clip, phase, from, fromPhase, mix, bindPose, fromBindPose, fromPose);
    for (var i = 0; i < vertices; i++) {
      final v = i * 3;
      final x = xyz[v], y = xyz[v + 1], z = xyz[v + 2];
      double dx = 0, dy = 0, dz = 0;
      for (var j = i * 4; j < i * 4 + 4; j++) {
        final w = bytes[weightsOffset + j];
        if (w == 0) continue;
        final b = bytes[j] * 12;
        dx += w *
            (_pose[b] * x + _pose[b + 1] * y + _pose[b + 2] * z + _pose[b + 3]);
        dy += w *
            (_pose[b + 4] * x +
                _pose[b + 5] * y +
                _pose[b + 6] * z +
                _pose[b + 7]);
        dz += w *
            (_pose[b + 8] * x +
                _pose[b + 9] * y +
                _pose[b + 10] * z +
                _pose[b + 11]);
      }
      xyz[v] = dx / 255;
      xyz[v + 1] = dy / 255;
      xyz[v + 2] = dz / 255;
    }
  }
}
