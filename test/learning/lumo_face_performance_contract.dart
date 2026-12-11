import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import '../../lib/widgets/baby_tutor/baby_tutor_face_performance.dart';

void check(bool value, String message) {
  if (!value) throw StateError(message);
}

void main() {
  final mesh =
      jsonDecode(File('assets/baby_tutor/mesh.json').readAsStringSync())
          as Map<String, dynamic>;
  final positions = mesh['positions'] as List;
  final groups = mesh['groups'] as List;
  final morphs = mesh['morphs'] as Map;
  for (final (shape, target) in [('A', 1.17), ('O', 1.12), ('E', 1.07)]) {
    final deltas = morphs[shape] as List;
    double gap(bool revised) {
      double lower = 0, upper = 0;
      for (final row in deltas) {
        final index = row[0] as int;
        final xyz = (positions[index] as List).cast<num>();
        final gain = revised
            ? tutorMouthGain(
                shape, xyz[0].toDouble(), xyz[1].toDouble(), xyz[2].toDouble())
            : 1.0;
        if (groups[index] == 'lipUpper') {
          upper = math.max(upper, gain * (row[2] as num));
        } else if (groups[index] == 'lipLower') {
          lower = math.min(lower, gain * (row[2] as num));
        } else if (groups[index] == 'body' ||
            groups[index] == 'eyeL' ||
            groups[index] == 'eyeR') {
          check(gain == 1, '$shape: new displacement outside the mouth');
        }
      }
      return upper - lower;
    }

    final ratio = gap(true) / gap(false);
    print(
        '$shape vertical lip motion: ${((ratio - 1) * 100).toStringAsFixed(1)}%');
    check(ratio >= target && ratio <= 1.3, '$shape: controlled extra opening');
  }
  for (final shape in ['M', 'F', 'rest', 'smile']) {
    check(tutorMouthGain(shape, .02, 1.24, .45) == 1,
        '$shape must retain its authored shape');
  }
  var previous = 0.0;
  final maxima = <double>[];
  var maxDelta = 0.0;
  for (var i = 0; i <= 2400; i++) {
    final strength = tutorBlinkAt(i / 100);
    check(strength >= 0 && strength <= 1, 'blink must be bounded');
    if (strength > .99 && previous <= .99) maxima.add(i / 100);
    maxDelta = math.max(maxDelta, (strength - previous).abs());
    previous = strength;
  }
  final intervals = [
    for (var i = 1; i < maxima.length; i++) maxima[i] - maxima[i - 1]
  ];
  print('Blink peaks: $maxima');
  check(
      maxima.length >= 5 &&
          intervals.any((d) => d < .4) &&
          intervals.any((d) => d > 3),
      'blinks should vary, including a double blink');
  check(maxDelta < .23 && tutorBlinkAt(0) == tutorBlinkAt(24),
      'blink frames and loop seam remain continuous');
  check(
      tutorEase(.01) < .001 &&
          tutorEase(.99) > .999 &&
          (tutorEase(.5) - .5).abs() < .000001,
      'blend softens both endpoints');
  print('Facial geometry and blink/transition contracts passed.');
}
