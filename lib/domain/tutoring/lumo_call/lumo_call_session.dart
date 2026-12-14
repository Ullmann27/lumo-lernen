import 'package:flutter/foundation.dart';

/// Phasen eines „LUMO anrufen“-Gesprächs. Es ist kein echter Anruf, sondern
/// eine digitale Lernfigur in der App.
enum LumoCallPhase {
  ready,
  listening,
  processing,
  explaining,
  awaitingAnswer,
  paused,
  ended,
}

/// Zustandsautomat mit Generationszähler. Jede asynchrone Arbeit holt sich ein
/// Ticket und darf ihr Ergebnis nur abliefern, solange [accepts] gilt. Damit
/// werden verspätete Antworten nach Unterbrechen, Pause oder Auflegen verworfen.
class LumoCallSession extends ChangeNotifier {
  static const _allowed = <LumoCallPhase, Set<LumoCallPhase>>{
    LumoCallPhase.ready: {
      LumoCallPhase.listening,
      LumoCallPhase.processing,
      LumoCallPhase.explaining,
      LumoCallPhase.awaitingAnswer,
      LumoCallPhase.paused,
      LumoCallPhase.ended,
    },
    LumoCallPhase.listening: {
      LumoCallPhase.processing,
      LumoCallPhase.ready,
      LumoCallPhase.awaitingAnswer,
      LumoCallPhase.paused,
      LumoCallPhase.ended,
    },
    LumoCallPhase.processing: {
      LumoCallPhase.explaining,
      LumoCallPhase.awaitingAnswer,
      LumoCallPhase.ready,
      LumoCallPhase.paused,
      LumoCallPhase.ended,
    },
    LumoCallPhase.explaining: {
      LumoCallPhase.awaitingAnswer,
      LumoCallPhase.ready,
      LumoCallPhase.processing,
      LumoCallPhase.paused,
      LumoCallPhase.ended,
    },
    LumoCallPhase.awaitingAnswer: {
      LumoCallPhase.listening,
      LumoCallPhase.processing,
      LumoCallPhase.explaining,
      LumoCallPhase.ready,
      LumoCallPhase.paused,
      LumoCallPhase.ended,
    },
    LumoCallPhase.paused: {
      LumoCallPhase.ready,
      LumoCallPhase.explaining,
      LumoCallPhase.awaitingAnswer,
      LumoCallPhase.ended,
    },
    LumoCallPhase.ended: {},
  };

  LumoCallPhase _phase = LumoCallPhase.ready;
  LumoCallPhase _beforePause = LumoCallPhase.ready;
  int _epoch = 0;
  bool _muted = false;
  bool _slow = false;
  bool _disposed = false;

  LumoCallPhase get phase => _phase;
  bool get ended => _phase == LumoCallPhase.ended;
  bool get muted => _muted;
  bool get slow => _slow;
  int get epoch => _epoch;

  /// Neues Ticket; macht alle früheren Tickets ungültig.
  int begin() => ++_epoch;
  bool accepts(int ticket) => !ended && ticket == _epoch;

  bool canMoveTo(LumoCallPhase next) => _allowed[_phase]!.contains(next);

  /// Wechselt die Phase. Ungültige Übergänge ändern nichts und liefern false.
  bool moveTo(LumoCallPhase next) {
    if (_phase == next) return !ended;
    if (!canMoveTo(next)) return false;
    if (next == LumoCallPhase.paused) _beforePause = _phase;
    _phase = next;
    _notify();
    return true;
  }

  /// Unterbrechen: laufende Arbeit verwerfen, LUMO wartet wieder.
  void interrupt() {
    if (ended) return;
    _epoch++;
    _phase = LumoCallPhase.ready;
    _notify();
  }

  void setMuted(bool value) {
    if (_muted == value || ended) return;
    _muted = value;
    _notify();
  }

  void setSlow(bool value) {
    if (_slow == value || ended) return;
    _slow = value;
    _notify();
  }

  /// App im Hintergrund: Aufnahme beenden, Sprache anhalten.
  void onBackground() {
    if (ended) return;
    _epoch++;
    if (_phase == LumoCallPhase.paused) {
      _notify();
      return;
    }
    _beforePause = _phase == LumoCallPhase.awaitingAnswer
        ? LumoCallPhase.awaitingAnswer
        : LumoCallPhase.ready;
    _phase = LumoCallPhase.paused;
    _notify();
  }

  /// Fortsetzen aus der Pause. Aufnahme startet nie von selbst.
  bool resume() {
    if (_phase != LumoCallPhase.paused) return false;
    _epoch++;
    _phase = _beforePause;
    _notify();
    return true;
  }

  /// Auflegen. Endgültig; alle Tickets sind danach ungültig.
  void hangUp() {
    if (ended) return;
    _epoch++;
    _phase = LumoCallPhase.ended;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _epoch++;
    super.dispose();
  }
}
