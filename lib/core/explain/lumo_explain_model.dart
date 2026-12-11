import '../school_exercise_generator.dart' show LumoTask;

/// Eingabe für Lumos Erklärung: genau das, was das Kind an der Aufgabe sieht,
/// plus die geprüfte Lösung zum Schutz vor verratenen Antworten.
class ExplainInput {
  const ExplainInput({
    required this.grade,
    required this.subject,
    required this.unit,
    required this.prompt,
    required this.choices,
    required this.answer,
    this.visual = 'auto',
    this.solution = '',
    this.handwriting = false,
  });

  factory ExplainInput.of(LumoTask task) => ExplainInput(
        grade: task.grade,
        subject: task.subject,
        unit: task.unit,
        prompt: task.prompt,
        choices: task.choices,
        answer: task.answer,
        visual: task.visual,
        solution: task.explanation,
        handwriting: task.handwriting,
      );

  final int grade;

  /// „Mathematik“, „Deutsch“, „Lesen“, „Rechtschreibung“, „Schreiben“,
  /// „Sachunterricht“, „Englisch“ oder „Logik“.
  final String subject;
  final String unit;
  final String prompt;
  final List<String> choices;
  final String answer;
  final String visual;

  /// Erklärung, die nach dem Antworten gezeigt wird. Sie darf als Wissensquelle
  /// dienen, aber nie wörtlich in einen Tipp wandern, wenn sie die Antwort
  /// nennt.
  final String solution;
  final bool handwriting;
}

/// Lumos Erklärung zu genau einer Aufgabe. Alle Texte verwenden die Zahlen und
/// Wörter dieser Aufgabe und nennen die Lösung nicht.
class LumoTaskExplanation {
  const LumoTaskExplanation({
    required this.way,
    required this.goal,
    required this.steps,
    required this.check,
    required this.anchors,
    this.model,
  });

  /// Name des Lösungswegs, höchstens 44 Zeichen.
  final String way;

  /// Was in dieser Aufgabe gesucht ist, in einem Satz.
  final String goal;

  /// Genau drei Stufen: kleiner Tipp, anderer Blick, noch genauer.
  final List<String> steps;

  /// Wie das Kind seine Idee selbst prüft.
  final String check;

  /// Ein bis vier kurze Etiketten aus der Aufgabe, auf die Lumo zeigt.
  final List<String> anchors;

  /// Bild zur Aufgabe für die Holo-Tafel.
  final ExplainModel? model;

  String step(int level) => steps[(level.clamp(1, 3)) - 1];
}

/// Daten für ein Holo-Bild. Die Darstellung liegt in
/// `lib/widgets/holo/lumo_explain_holo.dart`.
sealed class ExplainModel {
  const ExplainModel();
}

/// Gegenstände in Gruppen: zählen, vergleichen, dazulegen, wegnehmen,
/// gleich große Gruppen.
class ObjectsModel extends ExplainModel {
  const ObjectsModel(this.groups, {this.relation = ObjectsRelation.compare});
  final List<ObjectGroup> groups;
  final ObjectsRelation relation;
}

enum ObjectsRelation { compare, join, take, equalGroups, share, pairs }

class ObjectGroup {
  const ObjectGroup(this.label, this.count,
      {this.symbol = '', this.crossed = 0});
  final String label;
  final int count;

  /// Emoji oder leer für leuchtende Kugeln.
  final String symbol;

  /// So viele Gegenstände dieser Gruppe sind durchgestrichen (weggenommen).
  final int crossed;
}

/// Streifenmodell: Teile und Ganzes. Ein Wert `null` ist die gesuchte Größe.
class BarModel extends ExplainModel {
  const BarModel(this.parts, {this.whole, this.unit = ''});
  final List<BarPart> parts;
  final BarPart? whole;
  final String unit;
}

class BarPart {
  const BarPart(this.label, this.value);
  final String label;
  final num? value;
}

class NumberLineModel extends ExplainModel {
  const NumberLineModel({
    required this.from,
    required this.to,
    required this.step,
    this.marks = const [],
    this.hidden = const [],
    this.jumps = const [],
  });
  final num from, to, step;

  /// Hervorgehobene Zahlen.
  final List<num> marks;

  /// Zahlen, an deren Stelle ein Fragezeichen steht.
  final List<num> hidden;
  final List<LineJump> jumps;
}

class LineJump {
  const LineJump(this.from, this.to, [this.label = '']);
  final num from, to;
  final String label;
}

/// Stellenwerte mit Würfeln, Stangen, Platten.
class PlaceValueModel extends ExplainModel {
  const PlaceValueModel(this.number, {this.focus});
  final int number;

  /// „E“, „Z“, „H“, „T“ oder null.
  final String? focus;
}

/// Schriftliches Rechnen: Zahlen stellengerecht untereinander.
class ColumnModel extends ExplainModel {
  const ColumnModel(this.rows, this.op, {this.activeColumn = 0});
  final List<String> rows;
  final String op;

  /// 0 = Einer, 1 = Zehner …
  final int activeColumn;
}

class ClockModel extends ExplainModel {
  const ClockModel(this.hour, this.minute, {this.focus = ClockFocus.both});
  final int hour, minute;
  final ClockFocus focus;
}

enum ClockFocus { hour, minute, both }

/// Münzen und Scheine in Cent.
class MoneyModel extends ExplainModel {
  const MoneyModel(this.pieces, {this.targetCents});
  final List<int> pieces;
  final int? targetCents;
}

class FractionModel extends ExplainModel {
  const FractionModel(this.numerator, this.denominator,
      {this.pizza = true, this.second = 0, this.split = 1});
  final int numerator, denominator;
  final bool pizza;

  /// Zweiter Zähler in anderer Farbe (Addition gleichnamiger Brüche).
  final int second;

  /// Jedes Stück wird zusätzlich in so viele Teile zerlegt (Erweitern).
  final int split;
}

/// Zwei Seiten, zwischen denen ein Zeichen gesucht ist.
class CompareModel extends ExplainModel {
  const CompareModel(this.left, this.right);
  final String left, right;
}

/// Zahlenmauer: unterste Reihe bekannt, darüber Fragezeichen.
class WallModel extends ExplainModel {
  const WallModel(this.bottom, {this.top});
  final List<int> bottom;

  /// Bekannter oberster Stein, wenn die Aufgabe ihn nennt.
  final int? top;
}

/// Mehrere benannte Formen nebeneinander, etwa die Antwortkarten.
class ShapesModel extends ExplainModel {
  const ShapesModel(this.names, {this.showCorners = true});

  /// „Kreis“, „Quadrat“, „Dreieck“, „Rechteck“, „Oval“ …
  final List<String> names;
  final bool showCorners;
}

enum ShapeKind { rectangle, square, triangle, circle, glyph }

enum ShapeMode { name, area, perimeter, symmetry, corners }

/// Ebene Figur mit Maßen: Flächeninhalt als Kästchen, Umfang als Weg,
/// Spiegelachsen als Faltlinien.
class ShapeModel extends ExplainModel {
  const ShapeModel(
    this.kind, {
    this.mode = ShapeMode.name,
    this.width = 1,
    this.height = 1,
    this.unit = '',
    this.glyph = '',
  });
  final ShapeKind kind;
  final ShapeMode mode;
  final num width, height;
  final String unit;

  /// Bei [ShapeKind.glyph]: der Buchstabe oder die Ziffer.
  final String glyph;
}

/// Ein Wort mit markierten Stellen und Antwortkärtchen.
class WordModel extends ExplainModel {
  const WordModel(this.word,
      {this.marks = const [], this.chips = const [], this.caption = ''});
  final String word;
  final List<WordMark> marks;
  final List<String> chips;
  final String caption;
}

enum WordRole { gap, stem, ending, sound, capital, syllable }

class WordMark {
  const WordMark(this.start, this.end, this.role);

  /// Zeichenbereich im Wort: von [start] bis vor [end].
  final int start, end;
  final WordRole role;
}

/// Ein Satz oder kurzer Text mit hervorgehobenen Stellen.
class SentenceModel extends ExplainModel {
  const SentenceModel(this.text, {this.focus = const [], this.question = ''});
  final String text;

  /// Wörtliche Ausschnitte aus [text], die leuchten.
  final List<String> focus;

  /// Frage, die Lumo an den Satz stellt, etwa „Wer oder was?“.
  final String question;
}

/// Antwortkarten zum Durchgehen unter einem Leitwort.
class CardsModel extends ExplainModel {
  const CardsModel(this.lens, this.cards, {this.note = ''});

  /// Das entscheidende Wort der Frage.
  final String lens;
  final List<String> cards;
  final String note;
}

/// Eine Reihenfolge oder ein Muster, wahlweise mit Lücke.
class SequenceModel extends ExplainModel {
  const SequenceModel(this.items, {this.gapIndex, this.connector = '→'});
  final List<String> items;
  final int? gapIndex;
  final String connector;
}
