import 'lumo_wav_audio.dart';

/// Approximation for synthesized German without phoneme timestamps.
/// Allocate vowel and lip gestures only to audible frames of this fragment.
/// Recorded visemes always take priority. No transcript or audio is persisted.
class TutorMouthTrack {
  final List<String> frames;
  final int fps;
  TutorMouthTrack._(this.frames, this.fps);
  static String number(int n) {
    const small = [
      'null',
      'eins',
      'zwei',
      'drei',
      'vier',
      'fünf',
      'sechs',
      'sieben',
      'acht',
      'neun',
      'zehn',
      'elf',
      'zwölf',
      'dreizehn',
      'vierzehn',
      'fünfzehn',
      'sechzehn',
      'siebzehn',
      'achtzehn',
      'neunzehn'
    ];
    const tens = [
      '',
      '',
      'zwanzig',
      'dreißig',
      'vierzig',
      'fünfzig',
      'sechzig',
      'siebzig',
      'achtzig',
      'neunzig'
    ];
    if (n < 20) return small[n];
    if (n == 100) return 'hundert';
    if (n > 100) return '';
    return '${n % 10 == 0 ? "" : n % 10 == 1 ? "einund" : "${small[n % 10]}und"}${tens[n ~/ 10]}';
  }

  factory TutorMouthTrack.estimate(String text, List<double> energy, int fps) {
    final spoken = text.toLowerCase().replaceAllMapped(
        RegExp(r'[0-9]+'), (m) => number(int.tryParse(m[0]!) ?? 101));
    final gestures = <String>[];
    for (final c in spoken
        .replaceAll('sch', 'o')
        .replaceAll('ie', 'i')
        .replaceAll('eu', 'oi')
        .split('')) {
      final shape = switch (c) {
        'm' || 'p' || 'b' => 'M',
        'f' || 'v' || 'w' => 'F',
        'o' || 'ö' || 'u' || 'ü' => 'O',
        'a' => 'A',
        'e' || 'ä' || 'i' || 'y' => 'E',
        _ => null
      };
      if (shape != null) {
        gestures.add(shape);
        if (shape != 'M' && shape != 'F') gestures.add(shape);
      }
    }
    final weights = [
      for (final v in energy) v < .035 ? 0.0 : .45 + v.clamp(0.0, 1.0) * .55
    ];
    final total = weights.fold<double>(0, (a, b) => a + b);
    var at = 0.0;
    final frames = <String>[];
    for (final w in weights) {
      if (w == 0) {
        frames.add('rest');
        continue;
      }
      frames.add(gestures.isEmpty
          ? 'A'
          : gestures[((at + w / 2) * gestures.length / total)
              .floor()
              .clamp(0, gestures.length - 1)]);
      at += w;
    }
    return TutorMouthTrack._(frames, fps);
  }
  factory TutorMouthTrack.audio(String text, LumoWavAudio pcm) =>
      TutorMouthTrack.estimate(text, pcm.envelope, pcm.framesPerSecond);
  String at(Duration position) {
    final i = position.inMicroseconds * fps ~/ 1000000;
    if (i < 0 || i >= frames.length || frames[i] == 'rest') return 'rest';
    // Anticipate the next audible shape while the mesh eases into it.
    return i + 1 < frames.length && frames[i + 1] != 'rest'
        ? frames[i + 1]
        : frames[i];
  }
}
