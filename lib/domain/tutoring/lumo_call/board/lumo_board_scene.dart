import 'lumo_board_media_catalog.dart';
import 'lumo_board_schema.dart';

/// Ein Element auf der Tafel.
sealed class LumoBoardElement {
  const LumoBoardElement(this.id, this.slot, this.order);
  final String id;
  final LumoBoardSlot slot;

  /// Reihenfolge des ersten Erscheinens; bestimmt die Position im Slot.
  final int order;
  int get partCount;
}

final class LumoBoardContentElement extends LumoBoardElement {
  const LumoBoardContentElement(super.id, super.slot, super.order, this.content);
  final LumoBoardContent content;
  @override
  int get partCount => content.partCount;
}

final class LumoBoardGroupElement extends LumoBoardElement {
  const LumoBoardGroupElement(super.id, super.slot, super.order, this.group);
  final LumoBoardGroup group;
  @override
  int get partCount => group.groups;
}

final class LumoBoardGraphicElement extends LumoBoardElement {
  const LumoBoardGraphicElement(
      super.id, super.slot, super.order, this.graphic);
  final LumoBoardShowGraphic graphic;
  @override
  int get partCount => graphic.labels.length;
}

class LumoBoardMark {
  const LumoBoardMark(this.target, this.part, this.color);
  final String target;
  final int? part;
  final LumoBoardColor color;
}

class LumoBoardPointer {
  const LumoBoardPointer(this.target, this.part);
  final String target;
  final int? part;
}

/// Unveränderlicher Tafelzustand der universellen Tafel.
class LumoBoardScene {
  const LumoBoardScene({
    this.elements = const {},
    this.marks = const [],
    this.arrows = const [],
    this.pointer,
    this.step,
    this.ask,
    this.revision = 0,
  });

  static const empty = LumoBoardScene();

  final Map<String, LumoBoardElement> elements;
  final List<LumoBoardMark> marks;
  final List<LumoBoardArrow> arrows;
  final LumoBoardPointer? pointer;
  final LumoBoardStep? step;
  final LumoBoardAsk? ask;

  /// Zählt jede angewandte Aktion (für Animation/Keys).
  final int revision;

  Set<String> get ids => elements.keys.toSet();

  List<LumoBoardElement> inSlot(LumoBoardSlot slot) =>
      elements.values.where((e) => e.slot == slot).toList()
        ..sort((a, b) => a.order.compareTo(b.order));

  LumoBoardMark? markFor(String id, [int? part]) {
    for (final m in marks.reversed) {
      if (m.target == id && (m.part == null || m.part == part)) return m;
    }
    return null;
  }

  LumoBoardScene _copy({
    Map<String, LumoBoardElement>? elements,
    List<LumoBoardMark>? marks,
    List<LumoBoardArrow>? arrows,
    LumoBoardPointer? pointer,
    bool clearPointer = false,
    LumoBoardStep? step,
    LumoBoardAsk? ask,
    bool clearAsk = false,
  }) =>
      LumoBoardScene(
        elements: elements ?? this.elements,
        marks: marks ?? this.marks,
        arrows: arrows ?? this.arrows,
        pointer: clearPointer ? null : (pointer ?? this.pointer),
        step: step ?? this.step,
        ask: clearAsk ? null : (ask ?? this.ask),
        revision: revision + 1,
      );

  int get _nextOrder => elements.values
      .fold<int>(-1, (m, e) => e.order > m ? e.order : m) + 1;

  /// Wendet eine bereits validierte Aktion an. Ziele, die inzwischen fehlen
  /// (z. B. nach `step.clear`), werden still übergangen.
  LumoBoardScene apply(LumoBoardAction action) {
    int orderFor(String id) => elements[id]?.order ?? _nextOrder;
    switch (action) {
      case LumoBoardWrite(:final id, :final content, :final slot):
        return _copy(
            elements: {
              ...elements,
              id: LumoBoardContentElement(id, slot, orderFor(id), content)
            },
            marks: marks.where((m) => m.target != id).toList(),
            clearAsk: true);
      case LumoBoardGroup(:final id):
        return _copy(elements: {
          ...elements,
          id: LumoBoardGroupElement(id, elements[id]?.slot ?? LumoBoardSlot.work,
              orderFor(id), action)
        }, clearAsk: true);
      case LumoBoardShowGraphic(:final id):
        return _copy(elements: {
          ...elements,
          id: LumoBoardGraphicElement(
              id, elements[id]?.slot ?? LumoBoardSlot.side, orderFor(id), action)
        }, clearAsk: true);
      case LumoBoardHighlight(:final target, :final part, :final color):
        if (!elements.containsKey(target)) return this;
        return _copy(marks: [
          ...marks.where((m) => !(m.target == target && m.part == part)),
          LumoBoardMark(target, part, color)
        ]);
      case LumoBoardArrow(:final from, :final to):
        if (!elements.containsKey(from) || !elements.containsKey(to)) {
          return this;
        }
        return _copy(arrows: [...arrows, action]);
      case LumoBoardPointAt(:final target, :final part):
        if (!elements.containsKey(target)) return this;
        return _copy(pointer: LumoBoardPointer(target, part));
      case LumoBoardStep(:final clear, :final keep):
        if (!clear) return _copy(step: action, clearAsk: true);
        final kept = {
          for (final e in elements.entries)
            if (keep.contains(e.key)) e.key: e.value
        };
        return LumoBoardScene(
          elements: kept,
          marks: marks.where((m) => kept.containsKey(m.target)).toList(),
          arrows: arrows
              .where((a) => kept.containsKey(a.from) && kept.containsKey(a.to))
              .toList(),
          pointer: pointer != null && kept.containsKey(pointer!.target)
              ? pointer
              : null,
          step: action,
          revision: revision + 1,
        );
      case LumoBoardAsk():
        return _copy(ask: action);
    }
  }
}

enum LumoBoardPlayerState { idle, playing, interrupted, ended }

/// Spielt validierte Lieferungen synchron zur Sprache ab.
///
/// Bot 2 ruft [onSpeechCue] beim Start jedes Sprachsegments (TTS-Callback der
/// Fuchsstimme), [interrupt] wenn das Kind dazwischen spricht und
/// [endSession] bei `ended`/`balance_exhausted`.
class LumoBoardPlayer {
  LumoBoardPlayer({LumoBoardValidator? validator, LumoBoardScene? scene})
      : validator = validator ?? LumoBoardValidator(),
        _scene = scene ?? LumoBoardScene.empty;

  final LumoBoardValidator validator;
  LumoBoardScene _scene;
  LumoBoardEnvelope? _current;
  int _next = 0;
  int? _lastSeq;
  final _seenTurns = <String>{};
  LumoBoardPlayerState _state = LumoBoardPlayerState.idle;
  List<LumoBoardIssue> _lastIssues = const [];

  LumoBoardScene get scene => _scene;
  LumoBoardPlayerState get state => _state;
  List<LumoBoardIssue> get lastIssues => _lastIssues;
  bool get hasPending => _current != null && _next < _current!.actions.length;

  /// Die zuletzt geladene Lieferung (für die Antwortprüfung).
  LumoBoardEnvelope? get current => _current;

  /// Prüft und lädt eine Lieferung. Bei Hüllenfehlern bleibt die Tafel
  /// unverändert. Noch nicht gespielte Aktionen der vorigen Lieferung werden
  /// sofort angewandt (kein Verlust von Tafelinhalt beim schnellen Wechsel).
  LumoBoardParseResult load(Object? json) {
    final result = validator.parse(json,
        lastSeq: _lastSeq,
        seenTurns: _seenTurns,
        knownIds: _scene.ids,
        sessionEnded: _state == LumoBoardPlayerState.ended);
    _lastIssues = result.issues;
    final env = result.envelope;
    if (env == null) return result;
    _flush();
    _lastSeq = env.seq;
    _seenTurns.add(env.turnId);
    _current = env;
    _next = 0;
    _state = LumoBoardPlayerState.playing;
    return result;
  }

  void _flush() {
    final env = _current;
    if (env == null || _state == LumoBoardPlayerState.interrupted) return;
    while (_next < env.actions.length) {
      _scene = _scene.apply(env.actions[_next++]);
    }
  }

  /// Spielt alle Aktionen mit `cue ≤ index`. Gibt die neu angewandten zurück.
  List<LumoBoardAction> onSpeechCue(int index) {
    final env = _current;
    if (env == null || _state != LumoBoardPlayerState.playing) return const [];
    final applied = <LumoBoardAction>[];
    while (_next < env.actions.length && env.actions[_next].cue <= index) {
      final a = env.actions[_next++];
      _scene = _scene.apply(a);
      applied.add(a);
    }
    if (_next >= env.actions.length) _state = LumoBoardPlayerState.idle;
    return applied;
  }

  /// Letztes Sprachsegment ist zu Ende: Rest abspielen.
  List<LumoBoardAction> onSpeechDone() => onSpeechCue(LumoBoardLimits.maxCue);

  /// Ohne Ton (stumm/offline): alles sofort.
  void playAll() => onSpeechDone();

  /// Kind spricht dazwischen: nicht gespielte Aktionen verwerfen.
  void interrupt() {
    if (_state != LumoBoardPlayerState.playing) return;
    _current = null;
    _next = 0;
    _state = LumoBoardPlayerState.interrupted;
  }

  /// Sitzungsende (Bot 2): sofort nichts mehr annehmen oder abspielen.
  /// Die Tafel bleibt sichtbar (Offline-Tafel).
  void endSession() {
    _current = null;
    _next = 0;
    _state = LumoBoardPlayerState.ended;
  }

  /// Nach Unterbrechung wieder bereit für die nächste Lieferung.
  void resume() {
    if (_state == LumoBoardPlayerState.interrupted) {
      _state = LumoBoardPlayerState.idle;
    }
  }
}

/// Antwort des Kindes auf eine `ask`-Aktion. Nur diese Struktur geht an den
/// nächsten Turn (Bot 2) oder an die Offline-Logik.
class LumoBoardAnswer {
  const LumoBoardAnswer(
      {required this.questionId, required this.kind, required this.value});
  final String questionId;
  final LumoBoardAnswerKind kind;

  /// int, String, bool oder List<String>.
  final Object value;

  Map<String, Object?> toJson() =>
      {'questionId': questionId, 'answerKind': kind.name, 'value': value};
}

/// Für Medien in der Szene: aktuelle Auflösung (Vektor/Bytes/Ersatz).
typedef LumoBoardMediaResolver = LumoMediaResolution Function(String mediaId);
