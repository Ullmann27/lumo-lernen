/// Smooth interpolation at both endpoints. A change of shape has no sudden
/// impulse at its first or last sampled frame.
double tutorEase(double t) {
  final u = t.clamp(0.0, 1.0);
  return u * u * (3 - 2 * u);
}

/// Amplify open vowels only in the front, central lip region of the existing
/// tutor mesh. Rest-coordinates make UV/normal splits at coincident vertices
/// get the same gain; the cheeks, eyes and collar receive no extra movement.
double tutorMouthGain(String shape, double x, double y, double z) {
  final extra = switch (shape) { 'A' => .26, 'O' => .19, 'E' => .13, _ => 0.0 };
  if (extra == 0) return 1;
  final center = 1 - tutorEase((x.abs() - .080) / .070);
  final bottom = tutorEase((y - 1.195) / .020);
  final top = 1 - tutorEase((y - 1.309) / .030);
  final front = tutorEase((z - .360) / .063);
  return 1 + extra * center * bottom * top * front;
}

/// A free-running, deterministic 24 s blink clock, independent of words and
/// gestures. Vary hold and reopen times; include one occasional double blink.
/// One longer opening is easier to read than snapping the lid at 24 fps.
double tutorBlinkAt(double seconds) {
  final t = seconds % 24;
  double blink(double start, double close, double hold, double open) {
    final age = t - start;
    if (age <= 0 || age >= close + hold + open) return 0;
    if (age < close) return tutorEase(age / close);
    if (age < close + hold) return 1;
    return 1 - tutorEase((age - close - hold) / open);
  }

  return blink(2.24, .085, .030, .135) +
      blink(5.73, .092, .035, .151) +
      blink(9.92, .082, .041, .120) +
      blink(10.23, .086, .028, .129) +
      blink(14.86, .092, .029, .153) +
      blink(18.14, .089, .034, .135) +
      blink(22.69, .086, .028, .146);
}
