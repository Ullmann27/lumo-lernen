// Stimme für „Rechnen visuell erklärt“ (Lumo B, 01.12.2026).
//
// Werkzeugentscheid der Leitung (01.12.2026, 15:24 Wien): KEIN Geräte-TTS,
// kein flutter_tts, keine LumoVoice-TTS für diese Erklärung. Die Sprechtexte
// sind Daten (`ErklaerSchritt.sprechtext`). Wiedergabe über das vorhandene
// audioplayers-Paket mit austauschbaren Audiodateien pro Schritt; ohne Datei
// fällt die Erklärung auf Text-only zurück (Text bleibt sichtbar).
//
// Die Schnittstelle ist bewusst schmal (sprich/stopp mit Schlüssel und Text),
// damit später ein Adapter auf `LumoVoice` passt, ohne den Player zu ändern.
import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import '../../../core/lumo_voice.dart';
import 'lumo_erklaer_aufnahmen.dart';

/// Austauschbare Sprachausgabe einer Erklärung.
abstract interface class LumoErklaerStimme {
  /// Spielt die Aufnahme zu [schluessel] (z. B. „erklaerung/schritt“) ab.
  /// `true` nur, wenn eine Aufnahme vollständig gespielt wurde; `false`
  /// bei fehlender Datei, Abbruch oder Fehler (dann: Text-only).
  Future<bool> sprich(String schluessel, String text);

  /// Bricht die laufende Wiedergabe ab (dispose, Schritt- oder Aufgabenwechsel).
  Future<void> stopp();
}

/// Text-only: keine Wiedergabe. Standard, solange keine Dateien geliefert sind.
class LumoErklaerStimmeStumm implements LumoErklaerStimme {
  const LumoErklaerStimmeStumm();

  @override
  Future<bool> sprich(String schluessel, String text) async => false;

  @override
  Future<void> stopp() async {}
}

/// Originalaufnahmen aus dem LUMO-Katalog; keine Ersatzstimme.
class LumoErklaerStimmeOriginal implements LumoErklaerStimme {
  LumoErklaerStimmeOriginal({LumoVoice? voice})
      : _voice = voice ?? LumoVoice.instance;

  final LumoVoice _voice;
  int? _eigeneAnfrage;

  @override
  Future<bool> sprich(String schluessel, String text) async {
    final vorher = _voice.requestRevision;
    final playback = _voice.speakBundledWebsiteRecording(text);
    final revision = _voice.requestRevision;
    if (revision == vorher) return playback;
    _eigeneAnfrage = revision;
    try {
      return await playback;
    } finally {
      if (_eigeneAnfrage == revision) _eigeneAnfrage = null;
    }
  }

  @override
  Future<void> stopp() async {
    final revision = _eigeneAnfrage;
    _eigeneAnfrage = null;
    // Beim Zurückwechseln kein neueres Audio auf einer anderen Seite stoppen.
    if (revision != null && revision == _voice.requestRevision) {
      await _voice.stop();
    }
  }
}

/// Wiedergabe vorab erzeugter Audiodateien aus den App-Assets.
///
/// [dateien] ordnet Schlüssel einem Asset-Pfad relativ zu `assets/` zu
/// (audioplayers-Konvention, z. B. `audio/voice/erklaer/plus_8_7_zehner/start.ogg`).
/// Fehlt ein Schlüssel, wird nichts gespielt (Text-only).
class LumoErklaerStimmeAssets implements LumoErklaerStimme {
  LumoErklaerStimmeAssets(this.dateien, {AudioPlayer? player, this.erwarteteTexte})
      : _playerVorgabe = player;

  /// Offline mit Piper (de_DE-thorsten-medium, CC0) erzeugte Aufnahmen zu
  /// A's Beispielen; Herkunft siehe docs/handover/…-AUDIO-HERKUNFT-….md.
  factory LumoErklaerStimmeAssets.beispiele({AudioPlayer? player}) =>
      LumoErklaerStimmeAssets(lumoErklaerBeispielAufnahmen,
          player: player, erwarteteTexte: lumoErklaerAufnahmeTexte);

  final Map<String, String> dateien;
  final Map<String, String>? erwarteteTexte;
  int _generation = 0;
  bool _disposed = false;
  final AudioPlayer? _playerVorgabe;
  AudioPlayer? _player;
  Completer<bool>? _laufend;
  StreamSubscription<void>? _ende;

  AudioPlayer get _p => _player ??= _playerVorgabe ?? AudioPlayer();

  bool hatAufnahme(String schluessel) => dateien.containsKey(schluessel);

  @override
  Future<bool> sprich(String schluessel, String text) async {
    final pfad = dateien[schluessel];
    if (_disposed || pfad == null ||
        (erwarteteTexte != null && erwarteteTexte![schluessel] != text)) {
      return false;
    }
    final stopping = stopp();
    final generation = _generation;
    await stopping;
    if (_disposed || generation != _generation) return false;
    final fertig = Completer<bool>();
    _laufend = fertig;
    try {
      _ende ??= _p.onPlayerComplete.listen((_) {
        final c = _laufend;
        _laufend = null;
        if (c != null && !c.isCompleted) c.complete(true);
      });
      await _p.play(AssetSource(pfad));
    } catch (_) {
      if (!fertig.isCompleted) fertig.complete(false);
    }
    return fertig.future.timeout(const Duration(seconds: 30), onTimeout: () {
      if (identical(_laufend, fertig)) unawaited(stopp());
      return false;
    });
  }

  @override
  Future<void> stopp() async {
    _generation++;
    final c = _laufend;
    _laufend = null;
    if (c != null && !c.isCompleted) c.complete(false);
    try {
      await _player?.stop();
    } catch (_) {}
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await stopp();
    await _ende?.cancel();
    _ende = null;
    await _player?.dispose();
    _player = null;
  }
}
