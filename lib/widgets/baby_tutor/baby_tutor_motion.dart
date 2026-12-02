import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';

/// The GLB and this mobile cache are sampled from the same retargeted poses.
class BabyTutorMotion {
  BabyTutorMotion._(
      this.vertices, this.joints, this.weightsOffset, this.bytes, this.clips);

  final int vertices, joints, weightsOffset;
  final Uint8List bytes;
  final Map<String, ({int offset, int frames, double seconds, bool loop})>
      clips;
  late final Float32List _floats = Float32List.sublistView(bytes);
  late final Float32List _pose = Float32List(joints * 12);
  static Future<BabyTutorMotion>? _cached;
  static Future<BabyTutorMotion> load() => _cached ??= _read();

  static Future<BabyTutorMotion> _read() async {
    final meta = jsonDecode(
        await rootBundle.loadString('assets/baby_tutor/motion.json'));
    final bytes = Uint8List.sublistView(
        await rootBundle.load('assets/baby_tutor/motion.bin'));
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
    return BabyTutorMotion._(vertices, joints, weights, bytes, clips);
  }

  void deform(Float32List xyz, String clip, double phase) {
    final track = clips[clip];
    if (track == null || xyz.length != vertices * 3) return;
    final t = phase.clamp(0, 1) * (track.frames - 1);
    final lo = track.offset + t.floor() * _pose.length;
    final hi = track.offset + t.ceil() * _pose.length;
    final fraction = t - t.floor();
    for (var k = 0; k < _pose.length; k++) {
      _pose[k] =
          _floats[lo + k] + (_floats[hi + k] - _floats[lo + k]) * fraction;
    }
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
