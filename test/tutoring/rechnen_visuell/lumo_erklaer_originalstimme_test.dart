import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/features/tutoring/rechnen_visuell/lumo_erklaer_audio.dart';

class _Voice extends Fake implements LumoVoice {
  @override
  int requestRevision = 0;
  bool disabled = false;
  int stops = 0;
  final played = <String>[];
  final completion = Completer<bool>();

  @override
  Future<bool> speakBundledWebsiteRecording(String text,
      {double speedFactor = 1}) {
    if (disabled) return Future.value(false);
    requestRevision++;
    played.add(text);
    return completion.future;
  }

  @override
  Future<void> stop() async {
    stops++;
    requestRevision++;
    completion.complete(false);
  }
}

void main() {
  test('visueller Rechenweg nutzt nur den Originalkatalog', () async {
    final backend = _Voice();
    final adapter = LumoErklaerStimmeOriginal(voice: backend);
    final played = adapter.sprich('beispiel/start', 'Ein Satz.');
    expect(backend.played, ['Ein Satz.']);
    backend.completion.complete(true);
    expect(await played, isTrue);
    await adapter.stopp();
    expect(backend.stops, 0);
  });

  test('Wechsel stoppt die eigene und nie eine neuere Anfrage', () async {
    final own = _Voice();
    final ownAdapter = LumoErklaerStimmeOriginal(voice: own);
    final ownPlayback = ownAdapter.sprich('beispiel/start', 'Ein Satz.');
    await ownAdapter.stopp();
    expect(await ownPlayback, isFalse);
    expect(own.stops, 1);

    final newer = _Voice();
    final newerAdapter = LumoErklaerStimmeOriginal(voice: newer);
    final oldPlayback = newerAdapter.sprich('beispiel/start', 'Ein Satz.');
    newer.requestRevision++;
    await newerAdapter.stopp();
    expect(newer.stops, 0);
    newer.completion.complete(false);
    expect(await oldPlayback, isFalse);
  });

  test('stumm gestartete Anfrage übernimmt kein laufendes Audio', () async {
    final backend = _Voice()
      ..disabled = true
      ..requestRevision = 3;
    final adapter = LumoErklaerStimmeOriginal(voice: backend);
    expect(await adapter.sprich('beispiel/start', 'Ein Satz.'), isFalse);
    await adapter.stopp();
    expect(backend.stops, 0);
    expect(backend.played, isEmpty);
  });
}
