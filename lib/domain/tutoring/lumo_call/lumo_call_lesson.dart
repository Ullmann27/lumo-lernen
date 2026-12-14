import '../../../core/holo_lesson_catalog.dart';
import 'board/lumo_board_scene.dart';

/// Gesten, die der Tafel-LUMO für einen Schritt zeigt.
enum LumoCallGesture { explain, point, ask, cheer, think, listen }

/// Fokus auf einem Tafelobjekt; Blick und Pfoten folgen ihm.
enum LumoCallFocus { none, a, b, moved, rest, total, group, syllable }

enum LumoCallBoardKind {
  subtract,
  none,
  bridgeTen,
  placeValueSum,
  placeValueDifference,
  division,
  groups,
  array,
  syllables,
  waterCycle,

  /// Universelle Tafel aus geprüften `boardActions` (Schema lumo.board.v1).
  scene
}

enum LumoCallArrayMode { usual, separateRows, skipCount, buildFromKnown }

enum LumoWaterStage {
  lake('See'),
  vapor('Wasserdampf'),
  cloud('Wolke'),
  rain('Niederschlag');

  const LumoWaterStage(this.label);
  final String label;
}

enum LumoCallBoardActionKind { syllable, waterStage }

/// Nur geprüfte Tafelaktionen, weder Rohtext noch ausführbarer Code.
class LumoCallBoardAction {
  const LumoCallBoardAction.syllable(this.index)
      : kind = LumoCallBoardActionKind.syllable,
        correctSuction = false;
  LumoCallBoardAction.water(LumoWaterStage stage, {this.correctSuction = false})
      : kind = LumoCallBoardActionKind.waterStage,
        index = stage.index;

  final LumoCallBoardActionKind kind;
  final int index;
  final bool correctSuction;
}

/// Unveränderlicher Tafelzustand. Er enthält nur Daten; die Darstellung
/// übernimmt das Widget.
class LumoCallBoard {
  const LumoCallBoard.none()
      : kind = LumoCallBoardKind.none,
        a = 0,
        b = 0,
        moved = 0,
        rows = 0,
        cols = 0,
        rotated = false,
        parts = const [],
        activePart = -1,
        focus = LumoCallFocus.none,
        _arrayMode = LumoCallArrayMode.usual,
        boardScene = null;

  const LumoCallBoard.subtract(this.moved)
      : kind = LumoCallBoardKind.subtract,
        a = 13,
        b = 5,
        rows = 0,
        cols = 0,
        rotated = false,
        parts = const [],
        activePart = -1,
        focus = LumoCallFocus.rest,
        _arrayMode = LumoCallArrayMode.usual,
        boardScene = null;

  const LumoCallBoard.bridgeTen(
      {required this.a,
      required this.b,
      this.moved = 0,
      this.focus = LumoCallFocus.none})
      : kind = LumoCallBoardKind.bridgeTen,
        rows = 0,
        cols = 0,
        rotated = false,
        parts = const [],
        activePart = -1,
        _arrayMode = LumoCallArrayMode.usual,
        boardScene = null;

  LumoCallBoard.placeValue({
    required this.a,
    required this.b,
    required this.moved,
    required bool subtract,
  })  : kind = subtract
            ? LumoCallBoardKind.placeValueDifference
            : LumoCallBoardKind.placeValueSum,
        rows = 0,
        cols = 0,
        rotated = false,
        parts = const [],
        activePart = -1,
        focus = LumoCallFocus.moved,
        _arrayMode = LumoCallArrayMode.usual,
        boardScene = null {
    RangeError.checkValueInInterval(a, 0, 100, 'a');
    RangeError.checkValueInInterval(b, 0, subtract ? a : 100 - a, 'b');
    RangeError.checkValueInInterval(moved, 0, b, 'moved');
  }

  /// [a] Plättchen werden reihum auf [rows] Gruppen verteilt. [moved]
  /// ist die Zahl der bereits verteilten Plättchen, nicht der Quotient.
  LumoCallBoard.division({
    required this.a,
    required this.rows,
    required this.moved,
  })  : kind = LumoCallBoardKind.division,
        b = rows,
        cols = 0,
        rotated = false,
        parts = const [],
        activePart = -1,
        focus = LumoCallFocus.group,
        _arrayMode = LumoCallArrayMode.usual,
        boardScene = null {
    RangeError.checkValueInInterval(rows, 1, 10, 'rows');
    RangeError.checkValueInInterval(a, rows, 10 * rows, 'a');
    if (a % rows != 0) throw ArgumentError('Unvollständige Gruppen');
    RangeError.checkValueInInterval(moved, 0, a, 'moved');
  }

  /// [rows] Gruppen mit je [cols] Plättchen; [rotated] zeigt das gedrehte Feld.
  const LumoCallBoard.array(
      {required this.rows,
      required this.cols,
      this.rotated = false,
      this.focus = LumoCallFocus.none,
      LumoCallArrayMode mode = LumoCallArrayMode.usual})
      : kind = LumoCallBoardKind.array,
        a = 0,
        b = 0,
        moved = 0,
        parts = const [],
        activePart = -1,
        _arrayMode = mode,
        boardScene = null;

  const LumoCallBoard.syllables({required this.parts, this.activePart = -1})
      : kind = LumoCallBoardKind.syllables,
        a = 0,
        b = 0,
        moved = 0,
        rows = 0,
        cols = 0,
        rotated = false,
        focus = LumoCallFocus.syllable,
        _arrayMode = LumoCallArrayMode.usual,
        boardScene = null;

  LumoCallBoard.waterCycle(LumoWaterStage stage)
      : kind = LumoCallBoardKind.waterCycle,
        a = 0,
        b = 0,
        moved = 0,
        rows = 0,
        cols = 0,
        rotated = false,
        parts = const [],
        activePart = stage.index,
        focus = LumoCallFocus.none,
        _arrayMode = LumoCallArrayMode.usual,
        boardScene = null;

  /// Universelle Tafel: Zustand aus geprüften `boardActions` (Bot 3).
  const LumoCallBoard.scene(LumoBoardScene this.boardScene)
      : kind = LumoCallBoardKind.scene,
        a = 0,
        b = 0,
        moved = 0,
        rows = 0,
        cols = 0,
        rotated = false,
        parts = const [],
        activePart = -1,
        focus = LumoCallFocus.none,
        _arrayMode = LumoCallArrayMode.usual;

  final LumoBoardScene? boardScene;
  final LumoCallBoardKind kind;
  final int a, b, moved, rows, cols;
  final bool rotated;
  final List<String> parts;
  final int activePart;
  final LumoCallFocus focus;
  final LumoCallArrayMode _arrayMode;
  LumoCallArrayMode get arrayMode => _arrayMode;
}

/// Eine Wortmeldung von LUMO. [lines] werden Satz für Satz gesprochen.
class LumoCallTurn {
  const LumoCallTurn({
    required this.lines,
    this.board = const LumoCallBoard.none(),
    this.gesture = LumoCallGesture.explain,
    this.choices = const [],
    this.waiting = false,
    this.finished = false,
    this.correct,
    this.supported = false,
    this.asksQuestion,
  });

  final List<String> lines;
  final LumoCallBoard board;
  final LumoCallGesture gesture;

  /// Große Antwortkarten; leer bei reiner Erklärung.
  final List<int> choices;

  /// LUMO wartet danach mit geschlossenem Mund auf eine Antwort.
  final bool waiting;
  final bool finished;
  final bool? correct;

  /// true, wenn LUMO die Lösung gemeinsam mit dem Kind gezeigt hat.
  final bool supported;
  final String? asksQuestion;
}

enum LumoCallLessonKind {
  bridgeTen,
  placeValue,
  division,
  multiplication,
  timesTable,
  syllables,
  waterCycle
}

class _Step {
  const _Step({
    required this.lines,
    required this.board,
    required this.gesture,
    this.expected,
    this.choices = const [],
    this.hints = const [],
    this.hintBoards = const [],
    this.reveal = const [],
    this.finish = false,
  });

  final List<String> lines;
  final LumoCallBoard board;
  final LumoCallGesture gesture;
  final int? expected;
  final List<int> choices;
  final List<String> hints;
  final List<LumoCallBoard> hintBoards;
  final List<String> reveal;
  final bool finish;
}

/// Geführte, vollständig offline lauffähige Lektion mit lokal geprüften
/// Antworten. Sie nimmt die Lösung der ursprünglichen Aufgabe nie vorweg:
/// erst ein verwandtes Beispiel, dann handelt das Kind, dann Transfer.
class LumoCallLesson {
  LumoCallLesson._(this.kind, this.title, this._steps, this.originalTask);

  final LumoCallLessonKind kind;
  final String title;
  final String? originalTask;
  final List<_Step> _steps;
  int _index = 0;
  int _wrong = 0;
  bool _altUsed = false;
  LumoCallArrayMode? _lastTableMode;

  static const tableQuestion = 'Wie viele Kugeln habe ich jetzt zusammen?';

  static const _waterLines = {
    LumoWaterStage.lake:
        'Schau auf den See. Wenn Wasser verdunstet, gelangt es als unsichtbarer Wasserdampf in die Luft.',
    LumoWaterStage.vapor:
        'Hier ist Wasserdampf in der Luft. Kühlt die Luft ab, können winzige Wassertröpfchen entstehen.',
    LumoWaterStage.cloud:
        'Schau auf die Wolke. Kleine Tröpfchen können zusammenstoßen und zu größeren Tropfen werden.',
    LumoWaterStage.rain:
        'Hier fällt Niederschlag. Ein Teil des Wassers fließt über Bäche und Flüsse zurück in einen See.',
  };

  factory LumoCallLesson.waterCycle(
          {LumoWaterStage start = LumoWaterStage.lake}) =>
      LumoCallLesson._(
        LumoCallLessonKind.waterCycle,
        'Wasserkreislauf',
        [
          for (final stage in LumoWaterStage.values)
            _Step(
              lines: [_waterLines[stage]!],
              board: LumoCallBoard.waterCycle(stage),
              gesture: LumoCallGesture.point,
              finish: stage == LumoWaterStage.rain,
            ),
        ],
        'Wasserkreislauf',
      ).._index = start.index;

  /// Same authored recordings as the main practice UI. A worked one- and
  /// two-row example comes before the two independent questions.
  factory LumoCallLesson.timesTable(int factor) {
    RangeError.checkValueInInterval(factor, 1, 10, 'factor');
    LumoCallBoard board(int rows) => LumoCallBoard.array(
        rows: rows,
        cols: factor,
        focus: LumoCallFocus.group,
        mode: LumoCallArrayMode.separateRows);
    _Step practice(int rows) => _Step(
        lines: [tableQuestion],
        board: board(rows),
        gesture: LumoCallGesture.ask,
        expected: rows * factor,
        choices: _cards(rows * factor));
    final unit = factor == 1 ? 'Kugel' : 'Kugeln';
    return LumoCallLesson._(
        LumoCallLessonKind.timesTable,
        '${factor}er-Reihe',
        [
          _Step(lines: [
            'Eine Reihe mit $factor $unit. Einmal $factor ist $factor.'
          ], board: board(1), gesture: LumoCallGesture.point),
          _Step(lines: [
            'Siehst du die beiden Reihen? Zweimal $factor ist dasselbe wie '
                '$factor plus $factor. Zusammen sind es ${2 * factor}.'
          ], board: board(2), gesture: LumoCallGesture.point),
          practice(3),
          practice(4),
          _Step(
              lines: ['Super! Das hast du toll gemacht!'],
              board: board(4),
              gesture: LumoCallGesture.cheer,
              finish: true),
        ],
        '${factor}er-Reihe');
  }

  factory LumoCallLesson.callExample({required bool times}) {
    const array = LumoCallBoard.array(rows: 2, cols: 4);
    _Step ask(
            String question, LumoCallBoard board, int expected, String hint) =>
        _Step(
            lines: [question],
            board: board,
            gesture: LumoCallGesture.ask,
            expected: expected,
            choices: _cards(expected),
            hints: [hint]);
    return LumoCallLesson._(
        times
            ? LumoCallLessonKind.multiplication
            : LumoCallLessonKind.bridgeTen,
        times ? '2 × 4' : '13 − 5',
        [
          if (times)
            ask('Wie viele Kugeln habe ich jetzt zusammen?', array, 8,
                'Zähle alle Kugeln bei mir. Jede Kugel zählt genau einmal.')
          else ...[
            ask(
                'Schau auf die Steine über dem Zehner. Welche kannst du zuerst weglegen, damit zehn bleiben?',
                const LumoCallBoard.subtract(0),
                3,
                'Zähle die Punkte außerhalb des vollen Zehnerfelds.'),
            ask(
                '3 von 5 Steinen liegen schon auf der Seite. Wie viele sollst du noch wegnehmen?',
                const LumoCallBoard.subtract(3),
                2,
                'Zähle von drei bis fünf weiter.'),
            ask(
                '10 minus 2. Wie viele bleiben?',
                const LumoCallBoard.subtract(5),
                8,
                'Du hast alle 5 Steine weggelegt. Zähle die übrigen Steine.'),
          ],
          _Step(
              lines: [
                times
                    ? 'Noch eine gleiche Reihe. 4 plus 4 ist 8. Das ist zweimal 4.'
                    : 'Super! Das hast du toll gemacht!'
              ],
              board: times ? array : const LumoCallBoard.subtract(5),
              gesture: LumoCallGesture.cheer,
              finish: true)
        ],
        times ? '2 × 4' : '13 − 5');
  }

  static const _callWords = {
    'Banane': ['Ba', 'na', 'ne'],
    'Sonne': ['Son', 'ne'],
    'Schmetterling': ['Schmet', 'ter', 'ling'],
    'Fuchs': ['Fuchs'],
    'Kartoffel': ['Kar', 'tof', 'fel'],
    'Haus': ['Haus'],
    'Tiger': ['Ti', 'ger'],
    'Schule': ['Schu', 'le'],
    // Worttrennung: https://www.duden.de/deklination/substantive/Regenschirm
    'Regenschirm': ['Re', 'gen', 'schirm'],
  };

  // Use the same reviewed syllables as the learning room, never a guess.
  // Keep the original order and choices for the existing call lessons.
  static final _words = Map<String, List<String>>.unmodifiable({
    ..._callWords,
    for (final entry in HoloLessonCatalog.syllableWords)
      if (!_callWords.containsKey(entry.word))
        entry.word: List<String>.unmodifiable(entry.syllables),
  });

  static List<String>? syllablesOf(String word) {
    final lower = word.trim().toLowerCase();
    for (final e in _words.entries) {
      if (e.key.toLowerCase() == lower) return e.value;
    }
    return null;
  }

  static List<String> get knownWords => _words.keys.toList();

  static bool isBridgeTen(int a, int b) =>
      a >= 2 && a <= 9 && b >= 2 && b <= 9 && a + b > 10 && 10 - a < b;

  static (int, int) _transferPair(int a, int b) {
    for (final p in const [(8, 4), (9, 5), (7, 6), (6, 7), (9, 3)]) {
      if (p != (a, b) && isBridgeTen(p.$1, p.$2)) return p;
    }
    return (8, 4);
  }

  static List<int> _cards(int answer) {
    final set = <int>{answer};
    for (final d in const [1, -1, 2, -2, 3]) {
      if (answer + d >= 0 && set.length < 4) set.add(answer + d);
    }
    return set.toList()..sort();
  }

  /// Zehnerübergang. Gültig, wenn [isBridgeTen] erfüllt ist (z. B. 7 + 5).
  factory LumoCallLesson.bridgeTen(int a, int b,
      {String? task, bool direct = false}) {
    assert(isBridgeTen(a, b));
    final need = 10 - a, rest = b - need;
    final t = _transferPair(a, b);
    final tNeed = 10 - t.$1, tTotal = t.$1 + t.$2;
    LumoCallBoard board(int x, int y, int m, LumoCallFocus f) =>
        LumoCallBoard.bridgeTen(a: x, b: y, moved: m, focus: f);
    return LumoCallLesson._(
      LumoCallLessonKind.bridgeTen,
      'Zehnerübergang',
      [
        _Step(
          lines: [
            if (direct)
              'Wir rechnen $a plus $b. Unser Zwischenstopp ist 10.'
            else
              'Ich zeige dir eine ähnliche Aufgabe. Wir starten bei $a und rechnen plus $b. Unser Zwischenstopp ist 10.',
            'Schau auf das Zehnerfeld. Wie viele Plätze fehlen noch bis zehn?',
          ],
          board: board(a, b, 0, LumoCallFocus.a),
          gesture: LumoCallGesture.ask,
          expected: need,
          choices: _cards(need),
          hints: [
            'Schau noch einmal genau hin.',
            'Zähle die markierten freien Plätze bis 10.',
          ],
          hintBoards: [
            board(a, b, 0, LumoCallFocus.a),
            board(a, b, 0, LumoCallFocus.moved),
          ],
          reveal: [
            'Komm, wir machen das zusammen!',
            'Es fehlen $need Plätze bis zehn.',
          ],
        ),
        _Step(
          lines: [
            'Ich lege zuerst $need dazu. Jetzt ist der Zehner voll. Das sind 10.',
            'Wie viele bleiben von den $b übrig?',
          ],
          board: board(a, b, need, LumoCallFocus.rest),
          gesture: LumoCallGesture.point,
          expected: rest,
          choices: _cards(rest),
          hints: [
            'Von $b habe ich schon $need benutzt.',
            'Nimm $need von $b weg. Zähle die übrigen Plättchen.',
          ],
          hintBoards: [
            board(a, b, need, LumoCallFocus.moved),
            board(a, b, need, LumoCallFocus.rest),
          ],
          reveal: ['Komm, wir machen das zusammen!', 'Es bleiben $rest.'],
        ),
        _Step(
          lines: [
            'Von $b habe ich schon $need benutzt. Es bleiben $rest. 10 plus $rest ist ${a + b}.',
          ],
          board: board(a, b, need, LumoCallFocus.total),
          gesture: LumoCallGesture.cheer,
        ),
        _Step(
          lines: [
            'Jetzt du! Wie viele musst du dazulegen, um von ${t.$1} auf 10 zu kommen?',
          ],
          board: board(t.$1, t.$2, 0, LumoCallFocus.a),
          gesture: LumoCallGesture.ask,
          expected: tNeed,
          choices: _cards(tNeed),
          hints: [
            'Schau noch einmal genau hin.',
            'Zähle die markierten freien Plätze bis 10.',
          ],
          hintBoards: [
            board(t.$1, t.$2, 0, LumoCallFocus.a),
            board(t.$1, t.$2, 0, LumoCallFocus.moved),
          ],
          reveal: ['Komm, wir machen das zusammen!', 'Es sind $tNeed.'],
        ),
        _Step(
          lines: ['Genau! Wie viel ist ${t.$1} plus ${t.$2}?'],
          board: board(t.$1, t.$2, tNeed, LumoCallFocus.rest),
          gesture: LumoCallGesture.ask,
          expected: tTotal,
          choices: _cards(tTotal),
          hints: [
            'Zehn und ${t.$2 - tNeed} Rest. Rechne zehn plus ${t.$2 - tNeed}.',
          ],
          hintBoards: [board(t.$1, t.$2, tNeed, LumoCallFocus.total)],
          reveal: ['Komm, wir machen das zusammen!', 'Es sind $tTotal.'],
        ),
        _closing(task),
      ],
      task,
    );
  }

  factory LumoCallLesson.placeValue(int a, int b,
      {required bool subtract, required String task}) {
    final first = subtract ? (a % 10 < b ? a % 10 : b) : b ~/ 10 * 10;
    final total = subtract ? a - b : a + b;
    LumoCallBoard board(int moved) =>
        LumoCallBoard.placeValue(a: a, b: b, moved: moved, subtract: subtract);
    _Step question(String line, int answer, String hint, int moved) => _Step(
          lines: [line],
          board: board(moved),
          gesture: LumoCallGesture.ask,
          expected: answer,
          choices: _cards(answer),
          hints: [hint],
        );
    // Validate the full operation and every position before the lesson exists.
    final start = board(0);
    final end = board(b);
    return LumoCallLesson._(
      LumoCallLessonKind.placeValue,
      subtract ? 'Wegnehmen' : 'Zusammenlegen',
      [
        _Step(
          lines: [
            subtract
                ? 'Wir starten bei $a und nehmen $b weg. Schau auf die Zehnerstangen und Einer.'
                : 'Wir legen $a und $b zusammen. Schau auf die Zehnerstangen und Einer.',
          ],
          board: start,
          gesture: LumoCallGesture.point,
        ),
        if (first > 0 && first < b)
          question(
            subtract
                ? 'Ich habe $first weggenommen. Wie viele soll ich noch wegnehmen?'
                : 'Die Zehner von $b liegen schon dabei. Wie viele Einer fehlen noch?',
            b - first,
            subtract
                ? 'Du sollst insgesamt $b wegnehmen. $first liegen schon daneben.'
                : 'Zähle die Einer, die noch daneben liegen.',
            first,
          ),
        question(
          subtract ? 'Wie viele bleiben übrig?' : 'Wie viele sind es zusammen?',
          total,
          'Zähle jede Zehnerstange als zehn und jeden Punkt als eins.',
          b,
        ),
        _Step(
          lines: ['Super! Das hast du toll gemacht!'],
          board: end,
          gesture: LumoCallGesture.cheer,
          finish: true,
        ),
      ],
      task,
    );
  }

  factory LumoCallLesson.division(int a, int b, {required String task}) {
    LumoCallBoard board(int moved) =>
        LumoCallBoard.division(a: a, rows: b, moved: moved);
    _Step question(String line, int answer, String hint, int moved) => _Step(
          lines: [line],
          board: board(moved),
          gesture: LumoCallGesture.ask,
          expected: answer,
          choices: _cards(answer),
          hints: [hint],
        );
    return LumoCallLesson._(
      LumoCallLessonKind.division,
      'Gerecht verteilen',
      [
        question(
          'Wir verteilen $a Plättchen gerecht. Wie viele Gruppen siehst du?',
          b,
          'Zähle die leeren Schalen.',
          0,
        ),
        if (a > b)
          question(
            'Ich verteile reihum. Wie viele Plättchen liegen nach dieser Runde in jeder Gruppe?',
            1,
            'In jede Schale kommt pro Runde ein Plättchen.',
            b,
          ),
        question(
          'Jetzt sind alle verteilt. Wie viele liegen in einer Gruppe?',
          a ~/ b,
          'Zähle nur die Plättchen in einer Schale.',
          a,
        ),
        _Step(
          lines: ['Super! Das hast du toll gemacht!'],
          board: board(a),
          gesture: LumoCallGesture.cheer,
          finish: true,
        ),
      ],
      task,
    );
  }

  /// Malaufgabe a × b: a Gruppen mit je b Plättchen.
  factory LumoCallLesson.multiplication(int a, int b, {String? task}) {
    RangeError.checkValueInInterval(a, 1, 10, 'a');
    RangeError.checkValueInInterval(b, 1, 10, 'b');
    final product = a * b;
    final t = const [(2, 5), (3, 3), (4, 2), (5, 3)]
        .firstWhere((p) => p != (a, b) && p != (b, a));
    final tp = t.$1 * t.$2;
    final jumps = [for (var i = 1; i <= a; i++) i * b].join(', ');
    return LumoCallLesson._(
      LumoCallLessonKind.multiplication,
      'Einmaleins',
      [
        _Step(
          lines: [
            'Hier sind $a Gruppen. In jeder Gruppe liegen $b Plättchen. Wie viele Plättchen sind es zusammen?',
          ],
          board:
              LumoCallBoard.array(rows: a, cols: b, focus: LumoCallFocus.group),
          gesture: LumoCallGesture.ask,
          expected: product,
          choices: _cards(product),
          hints: [
            'Zähle jede Gruppe genau einmal.',
            'Zähle in Sprüngen mit mir. $jumps. Wo landest du?',
          ],
          hintBoards: [
            LumoCallBoard.array(rows: a, cols: b, focus: LumoCallFocus.group),
            LumoCallBoard.array(rows: a, cols: b, focus: LumoCallFocus.total),
          ],
          reveal: ['Komm, wir machen das zusammen!', 'Es sind $product.'],
        ),
        _Step(
          lines: [
            'Jetzt drehen wir das Punktefeld. Es sind $b Reihen mit je $a Plättchen. Wie viele sind es jetzt?',
          ],
          board: LumoCallBoard.array(
              rows: b, cols: a, rotated: true, focus: LumoCallFocus.total),
          gesture: LumoCallGesture.point,
          expected: product,
          choices: _cards(product),
          hints: ['Schau noch einmal genau hin. Sind es mehr oder weniger?'],
          hintBoards: [
            LumoCallBoard.array(
                rows: b, cols: a, rotated: true, focus: LumoCallFocus.group),
          ],
          reveal: ['Komm, wir machen das zusammen!', 'Es sind $product.'],
        ),
        _Step(
          lines: [
            'Das ist die Tauschaufgabe. $a mal $b ist genauso viel wie $b mal $a. Beide ergeben $product.',
            'Jetzt du! Wie viel ist ${t.$1} mal ${t.$2}?',
          ],
          board: LumoCallBoard.array(
              rows: t.$1, cols: t.$2, focus: LumoCallFocus.group),
          gesture: LumoCallGesture.ask,
          expected: tp,
          choices: _cards(tp),
          hints: [
            'Zähle jede Gruppe genau einmal.',
            'Zähle in Sprüngen mit mir. ${[
              for (var i = 1; i <= t.$1; i++) i * t.$2
            ].join(', ')}. Wo landest du?',
          ],
          hintBoards: [
            LumoCallBoard.array(
                rows: t.$1, cols: t.$2, focus: LumoCallFocus.group),
            LumoCallBoard.array(
                rows: t.$1, cols: t.$2, focus: LumoCallFocus.total),
          ],
          reveal: ['Komm, wir machen das zusammen!', 'Es sind $tp.'],
        ),
        _closing(task),
      ],
      task,
    );
  }

  /// Silbenlektion für ein geprüftes Wort aus [knownWords].
  factory LumoCallLesson.syllables(String word,
      {String? task, bool singleQuestion = false, bool direct = false}) {
    final parts = syllablesOf(word)!;
    final other = _words.entries.firstWhere((e) =>
        e.key.toLowerCase() != word.toLowerCase() &&
        e.value.length != parts.length);
    LumoCallBoard b(List<String> p, int active) =>
        LumoCallBoard.syllables(parts: p, activePart: active);
    return LumoCallLesson._(
      LumoCallLessonKind.syllables,
      'Silben',
      [
        if (!direct)
          for (var i = 0; i < parts.length; i++)
            _Step(
              lines: [
                i == 0
                    ? 'Wir sprechen $word in Silben. ${parts[i]}.'
                    : '${parts[i]}.'
              ],
              board: b(parts, i),
              gesture: LumoCallGesture.point,
            ),
        _Step(
          lines: ['Wie viele Silben hat das Wort $word?'],
          board: b(parts, -1),
          gesture: LumoCallGesture.ask,
          expected: parts.length,
          choices: [1, 2, 3, 4],
          hints: [
            'Sprich das Wort auf der Tafel langsam. Klatsche einmal für jede Silbe.',
            'Zähle die farbigen Teile auf der Tafel.',
          ],
          hintBoards: [b(parts, -1), b(parts, -1)],
          reveal: singleQuestion
              ? const []
              : [
                  'Komm, wir machen das zusammen!',
                  'Es sind ${parts.length} Silben.',
                ],
        ),
        if (!singleQuestion)
          _Step(
            lines: ['Jetzt du! Wie viele Silben hat ${other.key}?'],
            board: b(other.value, -1),
            gesture: LumoCallGesture.ask,
            expected: other.value.length,
            choices: [1, 2, 3, 4],
            hints: [
              'Sprich das Wort auf der Tafel langsam. Klatsche einmal für jede Silbe.',
            ],
            hintBoards: [b(other.value, -1)],
            reveal: [
              'Komm, wir machen das zusammen!',
              'Es sind ${other.value.length} Silben.',
            ],
          ),
        _closing(task),
      ],
      task,
    );
  }

  static _Step _closing(String? task) => _Step(
        lines: [
          task == null
              ? 'Das hast du toll gemacht!'
              : 'Jetzt gehst du zurück zu deiner Aufgabe: $task. Das schaffst du allein.',
        ],
        board: const LumoCallBoard.none(),
        gesture: LumoCallGesture.cheer,
        finish: true,
      );

  _Step get _step => _steps[_index];
  bool get finished => _done;
  bool _done = false;
  int get stepIndex => _index;
  int get stepCount => _steps.length;

  LumoCallTurn _turn(_Step s,
          {List<String>? lines,
          LumoCallBoard? board,
          bool? correct,
          bool supported = false}) =>
      LumoCallTurn(
        lines: lines ?? s.lines,
        board: board ?? s.board,
        gesture: s.expected != null ? LumoCallGesture.ask : s.gesture,
        choices: s.expected != null ? s.choices : const [],
        waiting: s.expected != null,
        finished: s.finish,
        correct: correct,
        supported: supported,
      );

  /// Aktueller Schritt (für Start und „noch einmal“).
  LumoCallTurn current() {
    final s = _step;
    if (s.finish) _done = true;
    return _turn(s);
  }

  LumoCallTurn repeat() => current();

  /// „Anders erklären“: wechselt einmal die Darstellung und fragt dann
  /// im selben Schritt weiter, ohne die Lösung zu nennen.
  LumoCallTurn explainDifferently() {
    final s = _step;
    if (s.expected == null) return current();
    if (kind == LumoCallLessonKind.timesTable) {
      return explainWith(
          _nextTableMode(_lastTableMode ?? LumoCallArrayMode.separateRows));
    }
    final board = s.hintBoards.isEmpty
        ? s.board
        : s.hintBoards[_altUsed ? s.hintBoards.length - 1 : 0];
    _altUsed = true;
    return _turn(s,
        lines: [
          'Ich zeige es dir anders. Schau auf die Tafel.',
          ...s.hints.isEmpty ? const <String>[] : [s.hints.first],
        ],
        board: board);
  }

  /// Validiert am sichtbaren aktuellen Inhalt und bindet die Antwort
  /// an denselben Schritt. Antippen einer Silbe bewertet keine Zahl.
  LumoCallTurn? applyBoardAction(
      LumoCallBoard shown, LumoCallBoardAction action) {
    switch (action.kind) {
      case LumoCallBoardActionKind.syllable:
        if (kind != LumoCallLessonKind.syllables ||
            shown.kind != LumoCallBoardKind.syllables ||
            shown.parts.join() != _step.board.parts.join() ||
            action.index < 0 ||
            action.index >= shown.parts.length) {
          return null;
        }
        final step = _step;
        return _turn(
          step,
          lines: [
            '${shown.parts[action.index]}.',
            if (step.expected != null) ...step.lines,
          ],
          board: LumoCallBoard.syllables(
            parts: shown.parts,
            activePart: action.index,
          ),
        );
      case LumoCallBoardActionKind.waterStage:
        if (kind != LumoCallLessonKind.waterCycle ||
            shown.kind != LumoCallBoardKind.waterCycle ||
            action.index < 0 ||
            action.index >= LumoWaterStage.values.length) {
          return null;
        }
        _index = action.index;
        final step = _step;
        _done = step.finish;
        if (!action.correctSuction) return current();
        return LumoCallTurn(
          lines: [
            'Die Wolke saugt das Wasser nicht hoch. Wärme lässt Wasser verdunsten. '
                'Der unsichtbare Wasserdampf steigt mit der warmen Luft auf.',
            'Was erwärmt das Wasser im See?',
          ],
          board: LumoCallBoard.waterCycle(LumoWaterStage.lake),
          gesture: LumoCallGesture.point,
          waiting: true,
        );
    }
  }

  /// Work on the exact array on screen, without grading or advancing.
  LumoCallTurn? respondToAddedFactors(int a, int b) {
    final s = _step;
    final board = s.board;
    if (s.expected == null ||
        board.kind != LumoCallBoardKind.array ||
        !((a == board.rows && b == board.cols) ||
            (b == board.rows && a == board.cols))) {
      return null;
    }
    return LumoCallTurn(
      lines: [
        'Jetzt sehe ich, wie du gerechnet hast. Du hast die beiden Zahlen zusammengezählt.',
        'Schau auf die Tafel: Bei mal zählt jede Reihe mit allen ihren Plättchen. In jeder Reihe sind es ${board.cols}.',
        'Zähl die Reihen der Reihe nach. Wie viele Plättchen sind es zusammen?',
      ],
      board: LumoCallBoard.array(
          rows: board.rows,
          cols: board.cols,
          rotated: board.rotated,
          focus: LumoCallFocus.group,
          mode: LumoCallArrayMode.separateRows),
      gesture: LumoCallGesture.point,
      waiting: true,
      choices: s.choices,
    );
  }

  /// „Langsamer gruppieren“ ist dieselbe Hilfe wie der nächste Hinweis.
  LumoCallTurn answer(int value) {
    final s = _step;
    if (s.expected == null) return advance();
    if (value == s.expected) {
      _wrong = 0;
      _altUsed = false;
      _lastTableMode = null;
      final next = _steps[_cap(_index + 1, _steps.length - 1)];
      _index = _cap(_index + 1, _steps.length - 1);
      if (next.finish) _done = true;
      return _turn(next, correct: true, lines: [
        'Genau richtig!',
        ...next.lines,
      ]);
    }
    if (kind == LumoCallLessonKind.timesTable) {
      final factor = s.board.cols;
      final suggested = value == factor || value == s.board.rows
          ? LumoCallArrayMode.separateRows
          : (value - s.expected!).abs() == factor
              ? LumoCallArrayMode.buildFromKnown
              : LumoCallArrayMode.skipCount;
      final mode =
          suggested == _lastTableMode ? _nextTableMode(suggested) : suggested;
      return explainWith(mode, incorrect: true);
    }
    _wrong++;
    if (s.reveal.isEmpty && s.hints.isNotEmpty) _wrong = 1;
    if (_wrong <= s.hints.length) {
      final i = _wrong - 1;
      return LumoCallTurn(
        lines: ['Fast! Schau nochmal.', s.hints[i]],
        board: i < s.hintBoards.length ? s.hintBoards[i] : s.board,
        gesture: LumoCallGesture.think,
        choices: s.choices,
        waiting: true,
        correct: false,
      );
    }
    // Nach den Hinweisen zeigt LUMO den Weg gemeinsam mit dem Kind.
    _wrong = 0;
    final next = _steps[_cap(_index + 1, _steps.length - 1)];
    _index = _cap(_index + 1, _steps.length - 1);
    if (next.finish) _done = true;
    return _turn(next, correct: false, supported: true, lines: [
      ...s.reveal,
      ...next.lines,
    ]);
  }

  LumoCallTurn advance() {
    final s = _step;
    if (s.finish) {
      _done = true;
      return _turn(s);
    }
    _wrong = 0;
    _altUsed = false;
    _lastTableMode = null;
    _index = _cap(_index + 1, _steps.length - 1);
    return current();
  }

  static LumoCallArrayMode _nextTableMode(LumoCallArrayMode previous) =>
      switch (previous) {
        LumoCallArrayMode.usual ||
        LumoCallArrayMode.separateRows =>
          LumoCallArrayMode.skipCount,
        LumoCallArrayMode.skipCount => LumoCallArrayMode.buildFromKnown,
        LumoCallArrayMode.buildFromKnown => LumoCallArrayMode.separateRows,
      };

  /// Every strategy leaves the same question open. A learner can switch
  /// representations as often as needed without revealing the answer.
  LumoCallTurn explainWith(LumoCallArrayMode mode, {bool incorrect = false}) {
    final s = _step;
    if (kind != LumoCallLessonKind.timesTable || s.expected == null) {
      return explainDifferently();
    }
    final picked =
        mode == LumoCallArrayMode.usual ? LumoCallArrayMode.separateRows : mode;
    _lastTableMode = picked;
    final line = switch (picked) {
      LumoCallArrayMode.separateRows ||
      LumoCallArrayMode.usual =>
        'Zähle jede markierte Reihe genau einmal, von oben nach unten.',
      LumoCallArrayMode.skipCount =>
        'Schau auf die markierte Reihe. Zähle in gleich großen Schritten weiter.',
      LumoCallArrayMode.buildFromKnown => 'Schau noch einmal genau hin.',
    };
    return LumoCallTurn(
        lines: [line, tableQuestion],
        board: LumoCallBoard.array(
            rows: s.board.rows,
            cols: s.board.cols,
            mode: picked,
            focus: LumoCallFocus.group),
        gesture: LumoCallGesture.point,
        choices: s.choices,
        waiting: true,
        correct: incorrect ? false : null);
  }

  static int _cap(int v, int max) => v > max ? max : v;
}
