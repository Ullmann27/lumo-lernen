import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum TutorLine { intro, bridge, rest, wrong, right }

class TutorRecording {
  TutorRecording(Map<String, dynamic> data)
      : text = data['text'] as String,
        duration = data['durationMs'] as int,
        mark = data['markMs'] as int?,
        cues = [
          for (final cue in data['cues'] as List)
            (cue['ms'] as int, cue['shape'] as String),
        ];
  const TutorRecording.caption(this.text)
      : duration = 0,
        mark = null,
        cues = const [];

  static const captions = {
    TutorLine.intro: TutorRecording.caption(
        'Schau, hier liegen sieben und fünf Steine. Zusammen schaffen wir einen Zehner.'),
    TutorLine.bridge: TutorRecording.caption(
        'Von sieben bis zehn sind es drei. Dafür nimmst du drei von den fünf Steinen.'),
    TutorLine.rest: TutorRecording.caption(
        'Mit drei Steinen ist der Zehner voll. Zwei Steine sind noch übrig. Zähl von zehn weiter.'),
    TutorLine.wrong: TutorRecording.caption(
        'Schau, wie du die fünf Steine aufteilst. Wie viele brauchst du von sieben bis zehn?'),
    TutorLine.right: TutorRecording.caption(
        'Genau. Zehn und zwei sind zwölf. Gut gerechnet!'),
  };

  final String text;
  final int duration;
  final int? mark;
  final List<(int, String)> cues;

  String mouthAt(int milliseconds) {
    if (milliseconds <= 0 || milliseconds >= duration) return 'rest';
    for (final cue in cues.reversed) {
      if (cue.$1 <= milliseconds) return cue.$2;
    }
    return 'rest';
  }

  static Future<Map<TutorLine, TutorRecording>> load() async {
    final json =
        jsonDecode(await rootBundle.loadString('assets/baby_tutor/cues.json'));
    return {
      for (final line in TutorLine.values) line: TutorRecording(json[line.name])
    };
  }
}

/// One transport owns one utterance. Late positions from a replaced player
/// can never move the next utterance's mouth or highlight its material.
abstract interface class TutorClip {
  Stream<Duration> get positions;
  Stream<void> get completions;
  Future<bool> audible();
  Future<void> start(TutorLine line, double rate);
  Future<void> close();
}

class LocalTutorClip implements TutorClip {
  final _player = AudioPlayer();
  bool _closed = false;
  @override
  Stream<Duration> get positions => _player.onPositionChanged;
  @override
  Stream<void> get completions => _player.onPlayerComplete;
  @override
  Future<bool> audible() async =>
      await const MethodChannel('lumo_lernen/diagnostics')
          .invokeMethod<bool>('mediaAudible')
          .timeout(const Duration(milliseconds: 650)) ==
      true;

  @override
  Future<void> start(TutorLine line, double rate) async {
    await _player.setSource(AssetSource('baby_tutor/${line.name}.m4a'));
    if (_closed) return;
    await _player.setPlaybackRate(rate);
    if (!_closed) await _player.resume();
  }

  @override
  Future<void> close() async {
    _closed = true;
    await _player.dispose();
  }
}

class BabyTutorSpeech extends ChangeNotifier {
  BabyTutorSpeech(this.recordings, {TutorClip Function()? createClip})
      : _createClip = createClip ?? LocalTutorClip.new;
  final Map<TutorLine, TutorRecording> recordings;
  final TutorClip Function() _createClip;
  TutorClip? _clip;
  final List<StreamSubscription<dynamic>> _listeners = [];
  int _revision = 0;
  bool _disposed = false;
  TutorLine line = TutorLine.intro;
  bool marked = false, playing = false, unavailable = false;
  String mouth = 'rest';
  String get caption => recordings[line]!.text;
  int positionMs = 0;
  double writing = 0;
  Timer? _stall;
  Future<void> _release = Future<void>.value();

  Future<void> _retire() {
    ++_revision;
    _stall?.cancel();
    final old = _clip;
    _clip = null;
    final subscriptions = List.of(_listeners);
    _listeners.clear();
    mouth = 'rest';
    playing = false;
    positionMs = 0;
    final previous = _release;
    return _release = () async {
      await previous;
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
      try {
        await old?.close();
      } catch (_) {
        // A missing native transport must still release UI ownership.
      }
    }();
  }

  Future<void> speak(TutorLine next,
      {required bool enabled, double rate = 1}) async {
    final stopping = _retire();
    final revision = _revision;
    line = next;
    marked = !enabled || recordings[next]!.mark == null;
    writing = enabled ? 0 : 1;
    unavailable = false;
    notifyListeners();
    await stopping;
    if (_disposed || revision != _revision || !enabled) return;
    bool current() => !_disposed && revision == _revision;
    var confirmed = false;
    var lastProbe = -1000;
    var probing = false;
    void finish({bool failed = false}) {
      if (!current()) return;
      unawaited(_retire());
      marked = true;
      writing = 1;
      unavailable = failed;
      notifyListeners();
    }

    try {
      final clip = _clip = _createClip();
      final recording = recordings[next]!;
      Future<void> sample(Duration position) async {
        if (!current() || !playing) return;
        final nextPosition = position.inMilliseconds;
        if (nextPosition <= positionMs) return;
        positionMs = nextPosition;
        _stall?.cancel();
        // A stalled native clock supplies no continuing viseme evidence.
        _stall = Timer(const Duration(milliseconds: 450), () {
          if (current() && mouth != 'rest') {
            mouth = 'rest';
            notifyListeners();
          }
        });
        if (!probing && positionMs - lastProbe >= 160) {
          lastProbe = positionMs;
          probing = true;
          try {
            confirmed = await clip.audible();
          } catch (_) {
            confirmed = false;
          } finally {
            probing = false;
          }
        }
        if (!current() || !playing) return;
        final shape = confirmed ? recording.mouthAt(positionMs) : 'rest';
        final highlight = positionMs >= (recording.mark ?? 0);
        final onset = recording.mark ?? 0;
        final duration = (recording.duration - onset).clamp(1, 2400);
        final chalk = ((positionMs - onset) / duration).clamp(0, 1);
        final quantized = (chalk * 36).round() / 36;
        if (shape != mouth || marked != highlight || writing != quantized) {
          writing = quantized;
          mouth = shape;
          marked = highlight;
          notifyListeners();
        }
      }

      _listeners.add(clip.positions
          .listen(sample, onError: (Object _) => finish(failed: true)));
      _listeners.add(clip.completions.listen((_) => finish(),
          onError: (Object _) => finish(failed: true)));
      await clip.start(next, rate).timeout(const Duration(seconds: 6));
      if (current()) {
        playing = true;
        notifyListeners();
      }
    } catch (_) {
      finish(failed: true);
    }
  }

  Future<void> stop() {
    final result = _retire();
    marked = true;
    writing = 1;
    if (!_disposed) notifyListeners();
    return result;
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_retire());
    super.dispose();
  }
}
