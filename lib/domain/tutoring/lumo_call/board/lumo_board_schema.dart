import 'dart:convert';

import '../lumo_call_safety.dart';
import 'lumo_board_media_catalog.dart';

/// Universelle Anruf-Tafel, Schema `lumo.board.v1`.
///
/// Das Modell (oder die Offline-Logik) liefert nur DATEN in einem festen,
/// geschlossenen Schema. Nichts davon wird als Code, HTML, Markdown oder URL
/// ausgewertet. Der Vertrag steht in `SCHNITTSTELLEN.md`, Abschnitt
/// „boardActions (Bot 3)“; die Node-Kopie liegt in
/// `server/lumo-ai-proxy/src/boardActions.js`.
abstract final class LumoBoardLimits {
  static const schema = 'lumo.board.v1';
  static const maxPayloadBytes = 8192;
  static const maxActions = 24;
  static const maxElements = 32;
  static const maxText = 48;
  static const maxQuestion = 120;
  static const maxTextBudget = 600;
  static const maxCue = 15;
  static const maxSeq = 1000000;
  static const maxChoices = 4;
  static const maxChoiceText = 20;
  static const maxLabels = 6;
  static const maxSyllables = 8;
  static const maxSyllableLength = 12;
  static const maxProcessSteps = 6;
  static const maxProcessStepText = 20;
  static const maxGroups = 10;
  static const maxPerGroup = 10;
  static const maxPool = 100;
  static const maxDots = 100;
  static const maxTens = 10;
  static const maxOnes = 20;
  static const maxStep = 12;
  static const maxPart = 31;
  // Tafel-Nachhilfe (additiv, 8.12.2026): Stellenwerttafel, Einmaleins-Reihe,
  // Malpunktfeld und Wortarten-Markierung.
  static const maxColumnRows = 3;
  static const maxColumnWidth = 7;
  static const maxTimesFactor = 10;
  static const maxArray = 10;
  static const maxWords = 10;
  static const maxWordLength = 16;
  // Tafel-Ausbau (additiv, 14.12.2026): Bruchstücke, Zahlenstrahl, Geld und
  // Balken/Anteile.
  static const maxFractionParts = 12;
  static const maxFractionCut = 4;
  static const maxFractionPieces = 24;
  static const maxLineValue = 1000;
  static const maxLineSpan = 100;
  static const maxLineHops = 6;
  static const maxMoneyItems = 12;
  static const maxBars = 6;
  static const maxBarLabel = 12;
  static const maxBarValue = 1000;
  static const moneyCents = [
    1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000, 10000,
  ];
}

enum LumoBoardIssueCode {
  // Hülle: ganze Lieferung verworfen.
  notJson,
  payloadTooLarge,
  schemaVersion,
  tooManyActions,
  emptyActions,
  staleSeq,
  duplicateTurn,
  textBudget,
  sessionEnded,
  // Aktion: nur diese Aktion verworfen (einige auch in der Hülle).
  unknownType,
  unknownField,
  missingField,
  badType,
  outOfRange,
  textTooLong,
  forbiddenContent,
  badId,
  unknownTarget,
  duplicateId,
  mediaUnknown,
  mediaNotApproved,
  askNotLast,
  boardFull,
}

class LumoBoardIssue {
  const LumoBoardIssue(this.code, {this.actionIndex, this.field});

  final LumoBoardIssueCode code;

  /// null = Hüllenfehler.
  final int? actionIndex;
  final String? field;

  bool get rejectsEnvelope => actionIndex == null;

  /// Nur Codes und Feldnamen, nie Inhalte (für Telemetrie an Bot 2).
  Map<String, Object?> toJson() => {
        'code': code.name,
        if (actionIndex != null) 'action': actionIndex,
        if (field != null) 'field': field,
      };

  @override
  String toString() => 'LumoBoardIssue(${code.name}, '
      'action: $actionIndex, field: $field)';
}

enum LumoBoardColor { yellow, green, red, blue, orange, purple }

enum LumoBoardSlot { title, main, work, side }

enum LumoBoardAnswerKind { number, choice, syllables, yesNo, free }

// ---------------------------------------------------------------- Inhalte

sealed class LumoBoardContent {
  const LumoBoardContent();

  /// Zahl adressierbarer Teile (Silben, Prozessschritte …), für `part`.
  int get partCount;
  int get textLength;
}

final class LumoBoardText extends LumoBoardContent {
  const LumoBoardText(this.text);
  final String text;
  @override
  int get partCount => 1;
  @override
  int get textLength => text.length;
}

final class LumoBoardMath extends LumoBoardContent {
  const LumoBoardMath(this.text);
  final String text;

  /// Token des Ausdrucks (Zahlen und Zeichen), `part` adressiert ein Token.
  List<String> get tokens => RegExp(r'\d+|[^\s\d]')
      .allMatches(text)
      .map((m) => m.group(0)!)
      .toList(growable: false);
  @override
  int get partCount => tokens.length;
  @override
  int get textLength => text.length;
}

final class LumoBoardTens extends LumoBoardContent {
  const LumoBoardTens(this.tens, this.ones, this.color);
  final int tens, ones;
  final LumoBoardColor color;
  @override
  int get partCount => tens + ones;
  @override
  int get textLength => 0;
}

final class LumoBoardDots extends LumoBoardContent {
  const LumoBoardDots(this.count, this.color);
  final int count;
  final LumoBoardColor color;
  @override
  int get partCount => count;
  @override
  int get textLength => 0;
}

final class LumoBoardSyllables extends LumoBoardContent {
  const LumoBoardSyllables(this.parts);
  final List<String> parts;
  @override
  int get partCount => parts.length;
  @override
  int get textLength => parts.fold(0, (s, p) => s + p.length);
}

final class LumoBoardWordCard extends LumoBoardContent {
  const LumoBoardWordCard(this.text, {this.note});
  final String text;
  final String? note;
  @override
  int get partCount => 1;
  @override
  int get textLength => text.length + (note?.length ?? 0);
}

final class LumoBoardProcess extends LumoBoardContent {
  const LumoBoardProcess(this.steps);
  final List<String> steps;
  @override
  int get partCount => steps.length;
  @override
  int get textLength => steps.fold(0, (s, p) => s + p.length);
}

/// Stellenwerttafel bzw. schriftliches Rechnen. Alle Zeilen rechtsbündig;
/// `part` adressiert eine Stelle von rechts (0 = Einer, 1 = Zehner …).
/// [carry] und [result] sind rechtsbündig, `_` = leer, `?` = noch offen.
final class LumoBoardColumn extends LumoBoardContent {
  const LumoBoardColumn(this.rows, {this.op, this.carry, this.result});
  final List<String> rows;

  /// '+', '−', '×' oder null (reine Stellenwerttafel).
  final String? op;
  final String? carry;
  final String? result;

  int get width => [
        ...rows.map((r) => r.length),
        carry?.length ?? 0,
        result?.length ?? 0,
      ].reduce((a, b) => a > b ? a : b);
  @override
  int get partCount => width;
  @override
  int get textLength => 0;
}

/// Einmaleins-Reihe 1 · f … 10 · f; `part` = Multiplikator − 1.
final class LumoBoardTimesRow extends LumoBoardContent {
  const LumoBoardTimesRow(this.factor, {this.mark, this.hide = false});
  final int factor;

  /// Gesuchte Aufgabe (Multiplikator), wird hervorgehoben.
  final int? mark;

  /// Ergebnis der markierten Aufgabe verdecken („?“).
  final bool hide;
  @override
  int get partCount => 10;
  @override
  int get textLength => 0;
}

/// Malpunktfeld rows × cols; `part` = Zeile. [split] zeichnet eine
/// Trennlinie nach dieser Zeile (z. B. 5 für 5 · 8 + 2 · 8).
final class LumoBoardArray extends LumoBoardContent {
  const LumoBoardArray(this.rows, this.cols, {this.split, required this.color});
  final int rows, cols;
  final int? split;
  final LumoBoardColor color;
  @override
  int get partCount => rows;
  @override
  int get textLength => 0;
}

enum LumoBoardWordTag {
  none,
  nomen,
  verb,
  adjektiv,
  artikel,
  pronomen,
  subjekt,
  praedikat,
  andere,
}

/// Satz als Wortkarten mit farbiger Wortart-/Satzglied-Markierung;
/// `part` = Wort.
final class LumoBoardWords extends LumoBoardContent {
  const LumoBoardWords(this.parts, this.tags);
  final List<String> parts;
  final List<LumoBoardWordTag> tags;
  @override
  int get partCount => parts.length;
  @override
  int get textLength => parts.fold(0, (s, p) => s + p.length);
}

enum LumoBoardFractionShape { circle, bar }

/// Bruch als gleich große Stücke eines Ganzen; `part` = Stück (0 … den − 1).
/// Die ersten [num] Stücke sind gefärbt. [away] gefärbte Stücke sind
/// herausgehoben (z. B. beim Wegnehmen). [cut] unterteilt jedes Stück
/// zusätzlich (Erweitern/Kürzen sichtbar: 1/4 mit cut 2 = 2/8). Mit [pick]
/// darf das Kind Stücke antippen; die Zahl der gewählten Stücke ist dann die
/// Antwort auf eine offene Zahlenfrage.
final class LumoBoardFraction extends LumoBoardContent {
  const LumoBoardFraction(this.num, this.den,
      {this.shape = LumoBoardFractionShape.circle,
      this.away = 0,
      this.cut = 1,
      this.pick = false,
      this.label = true,
      required this.color});
  final int num, den, away, cut;
  final LumoBoardFractionShape shape;
  final bool pick;

  /// Zeigt den Bruch als Zahl neben dem Bild (aus, wenn danach gefragt wird).
  final bool label;
  final LumoBoardColor color;
  @override
  int get partCount => den;
  @override
  int get textLength => 0;
}

/// Zahlenstrahl von [from] bis [to] mit Sprüngen ab [start]; `part` 0 ist der
/// Startpunkt, `part` k der k-te Sprung (sein Zielpunkt).
final class LumoBoardNumberLine extends LumoBoardContent {
  const LumoBoardNumberLine(this.from, this.to,
      {this.start, this.hops = const [], required this.color});
  final int from, to;
  final int? start;
  final List<int> hops;
  final LumoBoardColor color;

  /// Start und alle Zwischenstände der Sprünge.
  List<int> get stops {
    final out = <int>[start ?? from];
    for (final h in hops) {
      out.add(out.last + h);
    }
    return out;
  }

  @override
  int get partCount => hops.length + 1;
  @override
  int get textLength => 0;
}

/// Münzen und Scheine in Cent (nur echte Euro-Werte); `part` = Stück.
final class LumoBoardMoney extends LumoBoardContent {
  const LumoBoardMoney(this.cents);
  final List<int> cents;
  int get total => cents.fold(0, (s, c) => s + c);
  @override
  int get partCount => cents.length;
  @override
  int get textLength => 0;
}

enum LumoBoardBarStyle { bars, pie }

/// Beschriftete Mengen als Balken oder als Anteile eines Ganzen; `part` =
/// Balken bzw. Anteil.
final class LumoBoardBars extends LumoBoardContent {
  const LumoBoardBars(this.labels, this.values,
      {this.unit, this.style = LumoBoardBarStyle.bars});
  final List<String> labels;
  final List<int> values;
  final String? unit;
  final LumoBoardBarStyle style;
  @override
  int get partCount => labels.length;
  @override
  int get textLength =>
      labels.fold(0, (s, l) => s + l.length) + (unit?.length ?? 0);
}

// ---------------------------------------------------------------- Aktionen

class LumoBoardLabel {
  const LumoBoardLabel(this.text, this.x, this.y);
  final String text;
  final double x, y;
}

sealed class LumoBoardAction {
  const LumoBoardAction({this.cue = 0});

  /// Index des Sprachsegments, bei dessen Beginn die Aktion gespielt wird.
  final int cue;
  int get textLength => 0;
}

final class LumoBoardWrite extends LumoBoardAction {
  const LumoBoardWrite(
      {required this.id,
      required this.content,
      this.slot = LumoBoardSlot.main,
      super.cue});
  final String id;
  final LumoBoardContent content;
  final LumoBoardSlot slot;
  @override
  int get textLength => content.textLength;
}

final class LumoBoardHighlight extends LumoBoardAction {
  const LumoBoardHighlight(
      {required this.target,
      this.part,
      this.color = LumoBoardColor.yellow,
      super.cue});
  final String target;
  final int? part;
  final LumoBoardColor color;
}

final class LumoBoardGroup extends LumoBoardAction {
  const LumoBoardGroup(
      {required this.id,
      required this.groups,
      required this.perGroup,
      this.pool = 0,
      this.label,
      super.cue});
  final String id;
  final int groups, perGroup, pool;
  final String? label;
  @override
  int get textLength => label?.length ?? 0;
}

final class LumoBoardArrow extends LumoBoardAction {
  const LumoBoardArrow(
      {required this.from,
      required this.to,
      this.fromPart,
      this.toPart,
      this.label,
      super.cue});
  final String from, to;
  final int? fromPart, toPart;
  final String? label;
  @override
  int get textLength => label?.length ?? 0;
}

final class LumoBoardPointAt extends LumoBoardAction {
  const LumoBoardPointAt({required this.target, this.part, super.cue});
  final String target;
  final int? part;
}

final class LumoBoardShowGraphic extends LumoBoardAction {
  const LumoBoardShowGraphic(
      {required this.id,
      required this.mediaId,
      this.labels = const [],
      super.cue});
  final String id;
  final String mediaId;
  final List<LumoBoardLabel> labels;
  @override
  int get textLength => labels.fold(0, (s, l) => s + l.text.length);
}

final class LumoBoardStep extends LumoBoardAction {
  const LumoBoardStep(
      {required this.index,
      required this.total,
      this.title,
      this.clear = false,
      this.keep = const [],
      super.cue});
  final int index, total;
  final String? title;
  final bool clear;
  final List<String> keep;
  @override
  int get textLength => title?.length ?? 0;
}

final class LumoBoardAsk extends LumoBoardAction {
  const LumoBoardAsk(
      {required this.id,
      required this.question,
      required this.answerKind,
      this.choices = const [],
      this.expected,
      super.cue});
  final String id;
  final String question;
  final LumoBoardAnswerKind answerKind;
  final List<String> choices;

  /// int, String, bool oder List<String> (Silben); nur zur lokalen Prüfung,
  /// wird dem Kind nie angezeigt.
  final Object? expected;
  @override
  int get textLength =>
      question.length + choices.fold(0, (s, c) => s + c.length);
}

class LumoBoardEnvelope {
  const LumoBoardEnvelope(
      {required this.turnId, required this.seq, required this.actions});
  final String turnId;
  final int seq;
  final List<LumoBoardAction> actions;

  /// Bot 2s `/call/session/turn` liefert nur `boardActions[]`; die App
  /// ergänzt `turnId` und den laufenden Turn-Zähler `seq`.
  static Map<String, Object?> fromTurn(
          {required String turnId,
          required int seq,
          required List<Object?> actions}) =>
      {
        'schema': LumoBoardLimits.schema,
        'turnId': turnId,
        'seq': seq,
        'actions': actions,
      };

  LumoBoardAsk? get ask {
    final last = actions.isEmpty ? null : actions.last;
    return last is LumoBoardAsk ? last : null;
  }
}

enum LumoBoardBatchStatus { ok, partial, rejected }

class LumoBoardParseResult {
  const LumoBoardParseResult(this.envelope, this.issues);
  final LumoBoardEnvelope? envelope;
  final List<LumoBoardIssue> issues;

  LumoBoardBatchStatus get status => envelope == null
      ? LumoBoardBatchStatus.rejected
      : issues.isEmpty
          ? LumoBoardBatchStatus.ok
          : LumoBoardBatchStatus.partial;
}

class _Reject implements Exception {
  const _Reject(this.code, [this.field]);
  final LumoBoardIssueCode code;
  final String? field;
}

/// Strenger Prüfer. Wirft nie, führt nie etwas aus. Ungültiges wird
/// verworfen und als [LumoBoardIssue] gemeldet.
class LumoBoardValidator {
  LumoBoardValidator({this.catalog = LumoBoardMediaCatalog.core});

  final LumoBoardMediaCatalog catalog;

  static final _idPattern = RegExp(r'^[a-z][a-z0-9_-]{0,23}$');
  static final _turnPattern = RegExp(r'^[A-Za-z0-9_-]{1,40}$');
  static final _mathPattern = RegExp(r'^[0-9 +\-−×·÷:=?()_]{1,32}$');
  static final _syllablePattern = RegExp(r'^[A-Za-zÄÖÜäöüß]{1,12}$');
  static final _forbidden = RegExp(
      r'://|www\.|javascript:|data:|file:|[<>]|\{\{|\$\{|\\u|\\x',
      caseSensitive: false);

  static const _envelopeKeys = {'schema', 'turnId', 'seq', 'actions'};
  static const _actionKeys = <String, Set<String>>{
    'write': {'type', 'cue', 'id', 'content', 'slot'},
    'highlight': {'type', 'cue', 'target', 'part', 'color'},
    'group': {'type', 'cue', 'id', 'groups', 'perGroup', 'pool', 'label'},
    'arrow': {
      'type',
      'cue',
      'from',
      'to',
      'fromPart',
      'toPart',
      'label'
    },
    'pointAt': {'type', 'cue', 'target', 'part'},
    'showGraphic': {'type', 'cue', 'id', 'mediaId', 'labels'},
    'step': {'type', 'cue', 'index', 'total', 'title', 'clear', 'keep'},
    'ask': {
      'type',
      'cue',
      'id',
      'question',
      'answerKind',
      'choices',
      'expected'
    },
  };
  static const _contentKeys = <String, Set<String>>{
    'text': {'kind', 'text'},
    'math': {'kind', 'text'},
    'tens': {'kind', 'tens', 'ones', 'color'},
    'dots': {'kind', 'count', 'color'},
    'syllables': {'kind', 'parts'},
    'wordCard': {'kind', 'text', 'note'},
    'process': {'kind', 'steps'},
    'column': {'kind', 'rows', 'op', 'carry', 'result'},
    'timesRow': {'kind', 'factor', 'mark', 'hide'},
    'array': {'kind', 'rows', 'cols', 'split', 'color'},
    'words': {'kind', 'parts', 'tags'},
    'fraction': {
      'kind', 'num', 'den', 'shape', 'away', 'cut', 'pick', 'label', 'color',
    },
    'numberLine': {'kind', 'from', 'to', 'start', 'hops', 'color'},
    'money': {'kind', 'cents'},
    'bars': {'kind', 'labels', 'values', 'unit', 'style'},
  };
  static final _unitPattern = RegExp(r'^[A-Za-zÄÖÜäöüß€%]{1,4}$');
  static final _columnRow = RegExp(r'^[0-9]{1,7}$');
  static final _columnMarks = RegExp(r'^[0-9_?]{1,7}$');
  static final _wordPattern = RegExp(r"^[A-Za-zÄÖÜäöüß0-9][A-Za-zÄÖÜäöüß0-9'-]{0,15}$");

  /// [json] darf ein JSON-String oder bereits dekodiert sein.
  /// [knownIds] sind die Element-IDs, die schon auf der Tafel stehen.
  LumoBoardParseResult parse(Object? json,
      {int? lastSeq,
      Set<String> seenTurns = const {},
      Set<String> knownIds = const {},
      bool sessionEnded = false}) {
    LumoBoardParseResult reject(LumoBoardIssueCode c, [String? f]) =>
        LumoBoardParseResult(null, [LumoBoardIssue(c, field: f)]);
    if (sessionEnded) return reject(LumoBoardIssueCode.sessionEnded);
    Object? data = json;
    if (json is String) {
      if (utf8.encode(json).length > LumoBoardLimits.maxPayloadBytes) {
        return reject(LumoBoardIssueCode.payloadTooLarge);
      }
      try {
        data = jsonDecode(json);
      } on FormatException {
        return reject(LumoBoardIssueCode.notJson);
      }
    } else {
      try {
        if (utf8.encode(jsonEncode(json)).length >
            LumoBoardLimits.maxPayloadBytes) {
          return reject(LumoBoardIssueCode.payloadTooLarge);
        }
      } on JsonUnsupportedObjectError {
        return reject(LumoBoardIssueCode.notJson);
      }
    }
    if (data is! Map) return reject(LumoBoardIssueCode.badType, 'envelope');
    for (final k in data.keys) {
      if (k is! String || !_envelopeKeys.contains(k)) {
        return reject(LumoBoardIssueCode.unknownField, '$k');
      }
    }
    if (data['schema'] != LumoBoardLimits.schema) {
      return reject(LumoBoardIssueCode.schemaVersion, 'schema');
    }
    final turnId = data['turnId'];
    if (turnId == null) return reject(LumoBoardIssueCode.missingField, 'turnId');
    if (turnId is! String || !_turnPattern.hasMatch(turnId)) {
      return reject(LumoBoardIssueCode.badType, 'turnId');
    }
    if (seenTurns.contains(turnId)) {
      return reject(LumoBoardIssueCode.duplicateTurn, 'turnId');
    }
    final seq = data['seq'];
    if (seq == null) return reject(LumoBoardIssueCode.missingField, 'seq');
    if (seq is! int) return reject(LumoBoardIssueCode.badType, 'seq');
    if (seq < 0 || seq > LumoBoardLimits.maxSeq) {
      return reject(LumoBoardIssueCode.outOfRange, 'seq');
    }
    if (lastSeq != null && seq <= lastSeq) {
      return reject(LumoBoardIssueCode.staleSeq, 'seq');
    }
    final raw = data['actions'];
    if (raw == null) return reject(LumoBoardIssueCode.missingField, 'actions');
    if (raw is! List) return reject(LumoBoardIssueCode.badType, 'actions');
    if (raw.isEmpty) return reject(LumoBoardIssueCode.emptyActions, 'actions');
    if (raw.length > LumoBoardLimits.maxActions) {
      return reject(LumoBoardIssueCode.tooManyActions, 'actions');
    }

    final issues = <LumoBoardIssue>[];
    final actions = <LumoBoardAction>[];
    final ids = {...knownIds};
    final createdBy = <String, Type>{};
    var budget = 0;
    for (var i = 0; i < raw.length; i++) {
      try {
        final action = _action(raw[i], ids, isLast: i == raw.length - 1);
        budget += action.textLength;
        if (budget > LumoBoardLimits.maxTextBudget) {
          return reject(LumoBoardIssueCode.textBudget, 'actions');
        }
        final newId = _createdId(action);
        if (newId != null) {
          final before = createdBy[newId];
          if (before != null && before != action.runtimeType) {
            throw const _Reject(LumoBoardIssueCode.duplicateId, 'id');
          }
          createdBy[newId] = action.runtimeType;
        }
        if (newId != null && !ids.contains(newId)) {
          if (ids.length >= LumoBoardLimits.maxElements) {
            throw const _Reject(LumoBoardIssueCode.boardFull);
          }
          ids.add(newId);
        }
        if (action is LumoBoardStep && action.clear) {
          ids.retainAll(action.keep);
          createdBy.removeWhere((k, _) => !action.keep.contains(k));
        }
        actions.add(action);
      } on _Reject catch (e) {
        issues.add(LumoBoardIssue(e.code, actionIndex: i, field: e.field));
      }
    }
    if (actions.isEmpty) {
      return LumoBoardParseResult(null, issues);
    }
    return LumoBoardParseResult(
        LumoBoardEnvelope(
            turnId: turnId, seq: seq, actions: List.unmodifiable(actions)),
        List.unmodifiable(issues));
  }

  static String? _createdId(LumoBoardAction a) => switch (a) {
        LumoBoardWrite(:final id) => id,
        LumoBoardGroup(:final id) => id,
        LumoBoardShowGraphic(:final id) => id,
        _ => null,
      };

  LumoBoardAction _action(Object? raw, Set<String> ids, {required bool isLast}) {
    if (raw is! Map) throw const _Reject(LumoBoardIssueCode.badType, 'action');
    final type = raw['type'];
    if (type == null) throw const _Reject(LumoBoardIssueCode.missingField, 'type');
    if (type is! String) throw const _Reject(LumoBoardIssueCode.badType, 'type');
    final allowed = _actionKeys[type];
    if (allowed == null) throw const _Reject(LumoBoardIssueCode.unknownType, 'type');
    for (final k in raw.keys) {
      if (k is! String || !allowed.contains(k)) {
        throw _Reject(LumoBoardIssueCode.unknownField, '$k');
      }
    }
    final m = raw.cast<String, Object?>();
    final cue = _int(m, 'cue', 0, LumoBoardLimits.maxCue, fallback: 0)!;
    switch (type) {
      case 'write':
        return LumoBoardWrite(
            id: _id(m, 'id'),
            content: _content(m['content']),
            slot: _enum(m, 'slot', LumoBoardSlot.values) ?? LumoBoardSlot.main,
            cue: cue);
      case 'highlight':
        final target = _target(m, 'target', ids);
        return LumoBoardHighlight(
            target: target,
            part: _int(m, 'part', 0, LumoBoardLimits.maxPart),
            color: _enum(m, 'color', LumoBoardColor.values) ??
                LumoBoardColor.yellow,
            cue: cue);
      case 'group':
        return LumoBoardGroup(
            id: _id(m, 'id'),
            groups: _int(m, 'groups', 1, LumoBoardLimits.maxGroups,
                required: true)!,
            perGroup: _int(m, 'perGroup', 0, LumoBoardLimits.maxPerGroup,
                required: true)!,
            pool: _int(m, 'pool', 0, LumoBoardLimits.maxPool, fallback: 0)!,
            label: _text(m, 'label', LumoBoardLimits.maxText),
            cue: cue);
      case 'arrow':
        return LumoBoardArrow(
            from: _target(m, 'from', ids),
            to: _target(m, 'to', ids),
            fromPart: _int(m, 'fromPart', 0, LumoBoardLimits.maxPart),
            toPart: _int(m, 'toPart', 0, LumoBoardLimits.maxPart),
            label: _text(m, 'label', LumoBoardLimits.maxText),
            cue: cue);
      case 'pointAt':
        return LumoBoardPointAt(
            target: _target(m, 'target', ids),
            part: _int(m, 'part', 0, LumoBoardLimits.maxPart),
            cue: cue);
      case 'showGraphic':
        final mediaId = _text(m, 'mediaId', 64, required: true)!;
        if (!LumoBoardMediaCatalog.idPattern.hasMatch(mediaId)) {
          throw const _Reject(LumoBoardIssueCode.badId, 'mediaId');
        }
        final entry = catalog.byId(mediaId);
        if (entry == null) {
          throw const _Reject(LumoBoardIssueCode.mediaUnknown, 'mediaId');
        }
        if (!entry.approved) {
          throw const _Reject(LumoBoardIssueCode.mediaNotApproved, 'mediaId');
        }
        return LumoBoardShowGraphic(
            id: _id(m, 'id'),
            mediaId: mediaId,
            labels: _labels(m['labels']),
            cue: cue);
      case 'step':
        final index = _int(m, 'index', 1, LumoBoardLimits.maxStep,
            required: true)!;
        final total = _int(m, 'total', 1, LumoBoardLimits.maxStep,
            required: true)!;
        if (index > total) throw const _Reject(LumoBoardIssueCode.outOfRange, 'index');
        final clear = m['clear'];
        if (clear != null && clear is! bool) {
          throw const _Reject(LumoBoardIssueCode.badType, 'clear');
        }
        final keep = m['keep'];
        final keepIds = <String>[];
        if (keep != null) {
          if (keep is! List || keep.length > LumoBoardLimits.maxElements) {
            throw const _Reject(LumoBoardIssueCode.badType, 'keep');
          }
          for (final k in keep) {
            if (k is! String || !_idPattern.hasMatch(k)) {
              throw const _Reject(LumoBoardIssueCode.badId, 'keep');
            }
            keepIds.add(k);
          }
        }
        return LumoBoardStep(
            index: index,
            total: total,
            title: _text(m, 'title', LumoBoardLimits.maxText),
            clear: clear == true,
            keep: List.unmodifiable(keepIds),
            cue: cue);
      case 'ask':
        if (!isLast) throw const _Reject(LumoBoardIssueCode.askNotLast);
        final kind = _enum(m, 'answerKind', LumoBoardAnswerKind.values);
        if (kind == null) {
          throw const _Reject(LumoBoardIssueCode.missingField, 'answerKind');
        }
        final choices = _strings(m['choices'], 'choices',
            LumoBoardLimits.maxChoices, LumoBoardLimits.maxChoiceText);
        if (kind == LumoBoardAnswerKind.choice && choices.length < 2) {
          throw const _Reject(LumoBoardIssueCode.missingField, 'choices');
        }
        return LumoBoardAsk(
            id: _id(m, 'id'),
            question: _text(m, 'question', LumoBoardLimits.maxQuestion,
                required: true)!,
            answerKind: kind,
            choices: choices,
            expected: _expected(m['expected']),
            cue: cue);
    }
    throw const _Reject(LumoBoardIssueCode.unknownType, 'type');
  }

  static Object? _expected(Object? v) {
    if (v == null || v is bool) return v;
    if (v is int) {
      if (v.abs() > 1000000) throw const _Reject(LumoBoardIssueCode.outOfRange, 'expected');
      return v;
    }
    if (v is String) {
      _checkText(v, 'expected', LumoBoardLimits.maxText);
      return v;
    }
    if (v is List) {
      return _strings(v, 'expected', LumoBoardLimits.maxSyllables,
          LumoBoardLimits.maxSyllableLength);
    }
    throw const _Reject(LumoBoardIssueCode.badType, 'expected');
  }

  static LumoBoardContent _content(Object? raw) {
    if (raw == null) throw const _Reject(LumoBoardIssueCode.missingField, 'content');
    if (raw is! Map) throw const _Reject(LumoBoardIssueCode.badType, 'content');
    final kind = raw['kind'];
    final allowed = kind is String ? _contentKeys[kind] : null;
    if (allowed == null) throw const _Reject(LumoBoardIssueCode.unknownType, 'content.kind');
    for (final k in raw.keys) {
      if (k is! String || !allowed.contains(k)) {
        throw _Reject(LumoBoardIssueCode.unknownField, 'content.$k');
      }
    }
    final m = raw.cast<String, Object?>();
    LumoBoardColor color(LumoBoardColor d) =>
        _enum(m, 'color', LumoBoardColor.values) ?? d;
    switch (kind) {
      case 'text':
        return LumoBoardText(_text(m, 'text', LumoBoardLimits.maxText, required: true)!);
      case 'math':
        final t = _text(m, 'text', LumoBoardLimits.maxText, required: true)!;
        if (!_mathPattern.hasMatch(t)) {
          throw const _Reject(LumoBoardIssueCode.forbiddenContent, 'content.text');
        }
        return LumoBoardMath(t);
      case 'tens':
        return LumoBoardTens(
            _int(m, 'tens', 0, LumoBoardLimits.maxTens, required: true)!,
            _int(m, 'ones', 0, LumoBoardLimits.maxOnes, required: true)!,
            color(LumoBoardColor.blue));
      case 'dots':
        return LumoBoardDots(
            _int(m, 'count', 0, LumoBoardLimits.maxDots, required: true)!,
            color(LumoBoardColor.blue));
      case 'syllables':
        final parts = _strings(m['parts'], 'content.parts',
            LumoBoardLimits.maxSyllables, LumoBoardLimits.maxSyllableLength);
        if (parts.isEmpty) throw const _Reject(LumoBoardIssueCode.missingField, 'content.parts');
        for (final p in parts) {
          if (!_syllablePattern.hasMatch(p)) {
            throw const _Reject(LumoBoardIssueCode.forbiddenContent, 'content.parts');
          }
        }
        return LumoBoardSyllables(parts);
      case 'wordCard':
        return LumoBoardWordCard(
            _text(m, 'text', LumoBoardLimits.maxText, required: true)!,
            note: _text(m, 'note', LumoBoardLimits.maxText));
      case 'process':
        final steps = _strings(m['steps'], 'content.steps',
            LumoBoardLimits.maxProcessSteps, LumoBoardLimits.maxProcessStepText);
        if (steps.length < 2) throw const _Reject(LumoBoardIssueCode.outOfRange, 'content.steps');
        return LumoBoardProcess(steps);
      case 'column':
        final rows = _strings(m['rows'], 'content.rows',
            LumoBoardLimits.maxColumnRows, LumoBoardLimits.maxColumnWidth);
        if (rows.isEmpty) throw const _Reject(LumoBoardIssueCode.missingField, 'content.rows');
        if (!rows.every(_columnRow.hasMatch)) {
          throw const _Reject(LumoBoardIssueCode.forbiddenContent, 'content.rows');
        }
        final op = m['op'];
        if (op != null && op != '+' && op != '−' && op != '×') {
          throw const _Reject(LumoBoardIssueCode.outOfRange, 'op');
        }
        String? marks(String k) {
          final v = _text(m, k, LumoBoardLimits.maxColumnWidth);
          if (v != null && !_columnMarks.hasMatch(v)) {
            throw _Reject(LumoBoardIssueCode.forbiddenContent, 'content.$k');
          }
          return v;
        }
        return LumoBoardColumn(rows,
            op: op as String?, carry: marks('carry'), result: marks('result'));
      case 'timesRow':
        final f = _int(m, 'factor', 1, LumoBoardLimits.maxTimesFactor, required: true)!;
        final mark = _int(m, 'mark', 1, 10);
        final hide = m['hide'];
        if (hide != null && hide is! bool) throw const _Reject(LumoBoardIssueCode.badType, 'hide');
        return LumoBoardTimesRow(f, mark: mark, hide: hide == true);
      case 'array':
        final rows = _int(m, 'rows', 1, LumoBoardLimits.maxArray, required: true)!;
        final cols = _int(m, 'cols', 1, LumoBoardLimits.maxArray, required: true)!;
        final split = _int(m, 'split', 1, LumoBoardLimits.maxArray);
        if (split != null && split >= rows) throw const _Reject(LumoBoardIssueCode.outOfRange, 'split');
        return LumoBoardArray(rows, cols, split: split, color: color(LumoBoardColor.blue));
      case 'words':
        final parts = _strings(m['parts'], 'content.parts',
            LumoBoardLimits.maxWords, LumoBoardLimits.maxWordLength);
        if (parts.isEmpty) throw const _Reject(LumoBoardIssueCode.missingField, 'content.parts');
        if (!parts.every(_wordPattern.hasMatch)) {
          throw const _Reject(LumoBoardIssueCode.forbiddenContent, 'content.parts');
        }
        final rawTags = m['tags'];
        if (rawTags is! List || rawTags.length != parts.length) {
          throw const _Reject(LumoBoardIssueCode.badType, 'content.tags');
        }
        final tags = <LumoBoardWordTag>[];
        for (final t in rawTags) {
          final tag = LumoBoardWordTag.values.where((e) => e.name == t);
          if (tag.isEmpty) throw const _Reject(LumoBoardIssueCode.outOfRange, 'content.tags');
          tags.add(tag.first);
        }
        return LumoBoardWords(parts, List.unmodifiable(tags));
      case 'fraction':
        final den = _int(m, 'den', 1, LumoBoardLimits.maxFractionParts,
            required: true)!;
        final num = _int(m, 'num', 0, den, required: true)!;
        final away = _int(m, 'away', 0, num, fallback: 0)!;
        final cut =
            _int(m, 'cut', 1, LumoBoardLimits.maxFractionCut, fallback: 1)!;
        if (den * cut > LumoBoardLimits.maxFractionPieces) {
          throw const _Reject(LumoBoardIssueCode.outOfRange, 'cut');
        }
        final pick = m['pick'];
        if (pick != null && pick is! bool) {
          throw const _Reject(LumoBoardIssueCode.badType, 'pick');
        }
        final label = m['label'];
        if (label != null && label is! bool) {
          throw const _Reject(LumoBoardIssueCode.badType, 'label');
        }
        return LumoBoardFraction(num, den,
            shape: _enum(m, 'shape', LumoBoardFractionShape.values) ??
                LumoBoardFractionShape.circle,
            away: away,
            cut: cut,
            pick: pick == true,
            label: label != false,
            color: color(LumoBoardColor.blue));
      case 'numberLine':
        final from =
            _int(m, 'from', 0, LumoBoardLimits.maxLineValue, required: true)!;
        final to =
            _int(m, 'to', 0, LumoBoardLimits.maxLineValue, required: true)!;
        if (to <= from || to - from > LumoBoardLimits.maxLineSpan) {
          throw const _Reject(LumoBoardIssueCode.outOfRange, 'to');
        }
        final start = _int(m, 'start', from, to);
        final rawHops = m['hops'];
        final hops = <int>[];
        if (rawHops != null) {
          if (rawHops is! List) {
            throw const _Reject(LumoBoardIssueCode.badType, 'content.hops');
          }
          if (rawHops.length > LumoBoardLimits.maxLineHops) {
            throw const _Reject(LumoBoardIssueCode.outOfRange, 'content.hops');
          }
          var at = start ?? from;
          for (final h in rawHops) {
            if (h is! int) {
              throw const _Reject(LumoBoardIssueCode.badType, 'content.hops');
            }
            at += h;
            if (h == 0 || at < from || at > to) {
              throw const _Reject(
                  LumoBoardIssueCode.outOfRange, 'content.hops');
            }
            hops.add(h);
          }
        }
        return LumoBoardNumberLine(from, to,
            start: start,
            hops: List.unmodifiable(hops),
            color: color(LumoBoardColor.orange));
      case 'money':
        final raw = m['cents'];
        if (raw == null) {
          throw const _Reject(LumoBoardIssueCode.missingField, 'content.cents');
        }
        if (raw is! List) {
          throw const _Reject(LumoBoardIssueCode.badType, 'content.cents');
        }
        if (raw.isEmpty || raw.length > LumoBoardLimits.maxMoneyItems) {
          throw const _Reject(LumoBoardIssueCode.outOfRange, 'content.cents');
        }
        final cents = <int>[];
        for (final c in raw) {
          if (c is! int) {
            throw const _Reject(LumoBoardIssueCode.badType, 'content.cents');
          }
          if (!LumoBoardLimits.moneyCents.contains(c)) {
            throw const _Reject(
                LumoBoardIssueCode.outOfRange, 'content.cents');
          }
          cents.add(c);
        }
        return LumoBoardMoney(List.unmodifiable(cents));
      case 'bars':
        final labels = _strings(m['labels'], 'content.labels',
            LumoBoardLimits.maxBars, LumoBoardLimits.maxBarLabel);
        if (labels.length < 2) {
          throw const _Reject(LumoBoardIssueCode.outOfRange, 'content.labels');
        }
        final raw = m['values'];
        if (raw is! List || raw.length != labels.length) {
          throw const _Reject(LumoBoardIssueCode.badType, 'content.values');
        }
        final values = <int>[];
        for (final v in raw) {
          if (v is! int) {
            throw const _Reject(LumoBoardIssueCode.badType, 'content.values');
          }
          if (v < 0 || v > LumoBoardLimits.maxBarValue) {
            throw const _Reject(
                LumoBoardIssueCode.outOfRange, 'content.values');
          }
          values.add(v);
        }
        if (values.every((v) => v == 0)) {
          throw const _Reject(LumoBoardIssueCode.outOfRange, 'content.values');
        }
        final unit = _text(m, 'unit', 4);
        if (unit != null && !_unitPattern.hasMatch(unit)) {
          throw const _Reject(LumoBoardIssueCode.forbiddenContent, 'content.unit');
        }
        return LumoBoardBars(labels, List.unmodifiable(values),
            unit: unit,
            style: _enum(m, 'style', LumoBoardBarStyle.values) ??
                LumoBoardBarStyle.bars);
    }
    throw const _Reject(LumoBoardIssueCode.unknownType, 'content.kind');
  }

  static List<LumoBoardLabel> _labels(Object? raw) {
    if (raw == null) return const [];
    if (raw is! List) throw const _Reject(LumoBoardIssueCode.badType, 'labels');
    if (raw.length > LumoBoardLimits.maxLabels) {
      throw const _Reject(LumoBoardIssueCode.outOfRange, 'labels');
    }
    final out = <LumoBoardLabel>[];
    for (final l in raw) {
      if (l is! Map) throw const _Reject(LumoBoardIssueCode.badType, 'labels');
      for (final k in l.keys) {
        if (k != 'text' && k != 'x' && k != 'y') {
          throw _Reject(LumoBoardIssueCode.unknownField, 'labels.$k');
        }
      }
      final m = l.cast<String, Object?>();
      final text = _text(m, 'text', LumoBoardLimits.maxChoiceText, required: true)!;
      double coord(String k) {
        final v = m[k];
        if (v is! num) throw _Reject(LumoBoardIssueCode.badType, 'labels.$k');
        if (v.isNaN || v < 0 || v > 1) {
          throw _Reject(LumoBoardIssueCode.outOfRange, 'labels.$k');
        }
        return v.toDouble();
      }

      out.add(LumoBoardLabel(text, coord('x'), coord('y')));
    }
    return List.unmodifiable(out);
  }

  static List<String> _strings(Object? raw, String field, int maxCount, int maxLen) {
    if (raw == null) return const [];
    if (raw is! List) throw _Reject(LumoBoardIssueCode.badType, field);
    if (raw.length > maxCount) throw _Reject(LumoBoardIssueCode.outOfRange, field);
    final out = <String>[];
    for (final s in raw) {
      if (s is! String) throw _Reject(LumoBoardIssueCode.badType, field);
      _checkText(s, field, maxLen);
      out.add(s);
    }
    return List.unmodifiable(out);
  }

  static void _checkText(String s, String field, int max) {
    if (s.trim().isEmpty) throw _Reject(LumoBoardIssueCode.missingField, field);
    if (s.length > max) throw _Reject(LumoBoardIssueCode.textTooLong, field);
    if (_forbidden.hasMatch(s) ||
        s.runes.any((r) => r < 0x20) ||
        LumoCallSafety.redirectProviderReply(s) != null) {
      throw _Reject(LumoBoardIssueCode.forbiddenContent, field);
    }
  }

  static String? _text(Map<String, Object?> m, String k, int max,
      {bool required = false}) {
    final v = m[k];
    if (v == null) {
      if (required) throw _Reject(LumoBoardIssueCode.missingField, k);
      return null;
    }
    if (v is! String) throw _Reject(LumoBoardIssueCode.badType, k);
    _checkText(v, k, max);
    return v;
  }

  static int? _int(Map<String, Object?> m, String k, int min, int max,
      {bool required = false, int? fallback}) {
    final v = m[k];
    if (v == null) {
      if (required) throw _Reject(LumoBoardIssueCode.missingField, k);
      return fallback;
    }
    if (v is! int) throw _Reject(LumoBoardIssueCode.badType, k);
    if (v < min || v > max) throw _Reject(LumoBoardIssueCode.outOfRange, k);
    return v;
  }

  static T? _enum<T extends Enum>(Map<String, Object?> m, String k, List<T> values) {
    final v = m[k];
    if (v == null) return null;
    if (v is! String) throw _Reject(LumoBoardIssueCode.badType, k);
    for (final e in values) {
      if (e.name == v) return e;
    }
    throw _Reject(LumoBoardIssueCode.outOfRange, k);
  }

  static String _id(Map<String, Object?> m, String k) {
    final v = m[k];
    if (v == null) throw _Reject(LumoBoardIssueCode.missingField, k);
    if (v is! String || !_idPattern.hasMatch(v)) {
      throw _Reject(LumoBoardIssueCode.badId, k);
    }
    return v;
  }

  static String _target(Map<String, Object?> m, String k, Set<String> ids) {
    final id = _id(m, k);
    if (!ids.contains(id)) throw _Reject(LumoBoardIssueCode.unknownTarget, k);
    return id;
  }
}
