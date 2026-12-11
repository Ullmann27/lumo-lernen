import 'package:flutter/foundation.dart';

import '../../core/explain/lumo_explain_model.dart';

/// Was Lumo in der Holo-Stunde erklärt.
enum ShapeLessonTopic { perimeter, area }

/// Was das Hologramm in einem Schritt zeigt.
enum ShapeLessonScene {
  /// Rand läuft einmal herum oder das Innere füllt sich.
  meaning,

  /// Zaun um das Beet oder Fliesen auf dem Boden.
  everyday,

  /// Ein einzelnes Kästchen als Maß.
  unit,

  /// Eine Seite nach der anderen abgehen.
  walk,

  /// Alle vier Seiten mit ihren Längen.
  total,

  /// Gleich lange Seiten gehören zusammen.
  pairs,

  /// Kästchen Reihe für Reihe zählen.
  count,

  /// Reihen als gleich große Gruppen.
  rows,

  /// Länge und Breite an der Form.
  formula,

  /// Dasselbe am Quadrat.
  square,

  /// Rand und Inneres nebeneinander.
  compare,

  /// Eigene kleine Aufgabe ohne Wertung.
  quiz,

  /// Merksatz zum Schluss.
  recap,
}

/// Ein Schritt der Holo-Stunde: ein Bild, ein kurzer Text, höchstens eine
/// Rechenzeile.
@immutable
class ShapeLessonStep {
  const ShapeLessonStep({
    required this.scene,
    required this.title,
    required this.text,
    this.term = '',
    this.rule = '',
    this.progress = 0,
  });

  final ShapeLessonScene scene;
  final String title;
  final String text;

  /// Rechenzeile unter dem Hologramm; leer, solange noch nicht gerechnet wird.
  final String term;

  /// Merkregel in Worten, zum Beispiel „Fläche = Länge · Breite“.
  final String rule;

  /// Bei [ShapeLessonScene.walk] die Zahl der abgegangenen Seiten, bei
  /// [ShapeLessonScene.count] die Zahl der gezählten Reihen.
  final int progress;
}

/// Eine Antwort der kleinen Aufgabe am Ende mit Lumos Rückmeldung.
@immutable
class ShapeLessonChoice {
  const ShapeLessonChoice(this.label, this.feedback, {this.correct = false});
  final String label;
  final String feedback;
  final bool correct;
}

/// Lumos Holo-Stunde zu Umfang oder Flächeninhalt.
///
/// Die Stunde rechnet an einem eigenen Beispiel vor, nie an der Aufgabe des
/// Kindes: Keine Zahl der Stunde ist die Lösung der Aufgabe. Erst wird
/// gezählt und abgegangen, die Formel kommt danach. Ohne Sterne und ohne
/// Lernfortschritt.
@immutable
class ShapeLesson {
  const ShapeLesson._({
    required this.topic,
    required this.width,
    required this.height,
    required this.side,
    required this.quizWidth,
    required this.quizHeight,
    required this.unit,
    required this.steps,
    required this.choices,
  });

  final ShapeLessonTopic topic;

  /// Beispielrechteck: Länge und Breite in Kästchen.
  final int width, height;

  /// Seitenlänge des Beispielquadrats.
  final int side;

  /// Rechteck der kleinen Aufgabe am Ende.
  final int quizWidth, quizHeight;
  final String unit;
  final List<ShapeLessonStep> steps;
  final List<ShapeLessonChoice> choices;

  String get title => topic == ShapeLessonTopic.perimeter
      ? 'Umfang verstehen'
      : 'Fläche verstehen';

  /// Die Stunde zu einem Holo-Bild einer Aufgabe, sonst null.
  static ShapeLesson? forModel(ExplainModel? model) {
    if (model is! ShapeModel) return null;
    if (model.kind != ShapeKind.rectangle && model.kind != ShapeKind.square) {
      return null;
    }
    final topic = switch (model.mode) {
      ShapeMode.perimeter => ShapeLessonTopic.perimeter,
      ShapeMode.area => ShapeLessonTopic.area,
      _ => null,
    };
    if (topic == null) return null;
    final w = model.width.round(), h = model.height.round();
    final unit = _units.containsKey(model.unit) ? model.unit : 'cm';
    return ShapeLesson(topic, unit: unit, avoid: {w * h, 2 * (w + h)});
  }

  /// [avoid] sind Zahlen, die in der Stunde nicht als Ergebnis vorkommen
  /// dürfen, weil sie die Lösung der Aufgabe des Kindes wären.
  factory ShapeLesson(ShapeLessonTopic topic,
      {String unit = 'cm', Set<int> avoid = const {}}) {
    bool free(int w, int h) =>
        !avoid.contains(w * h) && !avoid.contains(2 * (w + h));
    (int, int) pick(List<(int, int)> options, [(int, int)? not]) {
      for (final o in options) {
        if (o != not && free(o.$1, o.$2)) return o;
      }
      return options.firstWhere((o) => o != not);
    }

    final (w, h) = pick(const [(5, 3), (4, 3), (6, 2), (5, 2)]);
    // Fläche, Umfang und Summe der Seiten müssen verschieden sein, damit jede
    // falsche Antwort genau eine Verwechslung zeigt.
    final (qw, qh) = pick(const [(4, 2), (3, 2), (5, 4), (6, 4)], (w, h));
    final side = const [3, 2, 5].firstWhere((s) => free(s, s), orElse: () => 3);
    final u = unit;
    final square = '$u²';
    final squareName = _units[u] ?? 'Quadratzentimeter';
    final perimeter = 2 * (w + h), area = w * h;
    final qPerimeter = 2 * (qw + qh), qArea = qw * qh;
    // Die richtige Antwort steht nicht immer an derselben Stelle.
    List<ShapeLessonChoice> mixed(List<ShapeLessonChoice> choices) {
      final shift = (w + qw) % choices.length;
      return [...choices.skip(shift), ...choices.take(shift)];
    }

    const compare = ShapeLessonStep(
      scene: ShapeLessonScene.compare,
      title: 'Nicht verwechseln',
      text: 'Umfang ist der Rand außen: Du zählst die Seiten zusammen. '
          'Fläche ist alles innen: Du nimmst mal.',
    );
    if (topic == ShapeLessonTopic.perimeter) {
      return ShapeLesson._(
        topic: topic,
        width: w,
        height: h,
        side: side,
        quizWidth: qw,
        quizHeight: qh,
        unit: u,
        steps: [
          const ShapeLessonStep(
            scene: ShapeLessonScene.meaning,
            title: 'Was ist der Umfang?',
            text: 'Der Umfang ist der Weg einmal außen um die Form herum. '
                'Schau: Das Licht läuft den ganzen Rand entlang.',
          ),
          const ShapeLessonStep(
            scene: ShapeLessonScene.everyday,
            title: 'Wozu brauchst du das?',
            text: 'Mit dem Umfang weißt du, wie lang ein Zaun um ein Beet '
                'sein muss. Oder wie viel Leiste um ein Bild passt.',
          ),
          ShapeLessonStep(
            scene: ShapeLessonScene.walk,
            progress: 1,
            title: 'Wir gehen los',
            text: 'Start ist oben links. Die obere Seite ist $w Kästchen '
                'lang. Ein Kästchen ist 1 $u lang, das sind $w $u.',
            term: '$w',
          ),
          ShapeLessonStep(
            scene: ShapeLessonScene.walk,
            progress: 2,
            title: 'Um die Ecke',
            text: 'Jetzt geht es die rechte Seite hinunter: $h $u.',
            term: '$w + $h',
          ),
          ShapeLessonStep(
            scene: ShapeLessonScene.walk,
            progress: 3,
            title: 'Unten zurück',
            text: 'Die untere Seite ist so lang wie die obere: '
                'wieder $w $u.',
            term: '$w + $h + $w',
          ),
          ShapeLessonStep(
            scene: ShapeLessonScene.walk,
            progress: 4,
            title: 'Wieder am Start',
            text: 'Die linke Seite hinauf: wieder $h $u. '
                'Jetzt sind wir einmal rundherum gegangen.',
            term: '$w + $h + $w + $h',
          ),
          ShapeLessonStep(
            scene: ShapeLessonScene.total,
            title: 'Alles zusammenzählen',
            text: 'Zähle alle vier Seiten zusammen. '
                'Der Umfang ist $perimeter $u.',
            term: '$w + $h + $w + $h = $perimeter $u',
          ),
          ShapeLessonStep(
            scene: ShapeLessonScene.pairs,
            title: 'Der schnelle Weg',
            text: 'Gegenüber liegen immer zwei gleich lange Seiten: '
                'zweimal $w und zweimal $h.',
            term: '2 · $w + 2 · $h = $perimeter $u',
            rule: 'Umfang = 2 · Länge + 2 · Breite',
          ),
          ShapeLessonStep(
            scene: ShapeLessonScene.square,
            title: 'Und beim Quadrat?',
            text: 'Beim Quadrat sind alle vier Seiten gleich lang. '
                'Darum reicht: viermal die Seite.',
            term: '4 · $side = ${4 * side} $u',
            rule: 'Umfang = 4 · Seite',
          ),
          compare,
          ShapeLessonStep(
            scene: ShapeLessonScene.quiz,
            title: 'Jetzt du!',
            text: 'Dieses Rechteck ist $qw $u lang und $qh $u breit. '
                'Wie lang ist der Weg einmal rundherum?',
          ),
          ShapeLessonStep(
            scene: ShapeLessonScene.recap,
            title: 'Das merkst du dir',
            text: 'Umfang heißt: der Rand rundherum. Du zählst alle Seiten '
                'zusammen. Das Ergebnis ist eine Länge, zum Beispiel in $u.',
          ),
        ],
        choices: mixed([
          ShapeLessonChoice('${qw + qh} $u',
              'Das sind erst zwei Seiten. Rundherum sind es vier.'),
          ShapeLessonChoice('$qPerimeter $u',
              'Genau! $qw + $qh + $qw + $qh = $qPerimeter $u.',
              correct: true),
          ShapeLessonChoice('$qArea $u',
              '$qArea Kästchen liegen innen. Gesucht ist der Rand außen.'),
        ]),
      );
    }
    return ShapeLesson._(
      topic: topic,
      width: w,
      height: h,
      side: side,
      quizWidth: qw,
      quizHeight: qh,
      unit: u,
      steps: [
        const ShapeLessonStep(
          scene: ShapeLessonScene.meaning,
          title: 'Was ist die Fläche?',
          text: 'Die Fläche ist alles, was innen liegt. '
              'Schau: Das Licht füllt die ganze Form aus.',
        ),
        const ShapeLessonStep(
          scene: ShapeLessonScene.everyday,
          title: 'Wozu brauchst du das?',
          text: 'Mit der Fläche weißt du, wie groß ein Teppich sein muss. '
              'Oder wie viele Fliesen auf den Boden passen.',
        ),
        ShapeLessonStep(
          scene: ShapeLessonScene.unit,
          title: 'Wir messen mit Kästchen',
          text: 'Ein Kästchen ist 1 $u lang und 1 $u breit. '
              'Es heißt 1 $squareName. Man schreibt 1 $square.',
          term: '1 Kästchen = 1 $square',
        ),
        ShapeLessonStep(
          scene: ShapeLessonScene.count,
          progress: 1,
          title: 'Kästchen zählen',
          text: 'Wir legen die Form mit Kästchen aus. '
              'In die erste Reihe passen $w Kästchen.',
          term: '$w',
        ),
        ShapeLessonStep(
          scene: ShapeLessonScene.count,
          progress: h,
          title: 'Reihe für Reihe',
          text: 'In jeder Reihe liegen gleich viele Kästchen. '
              'Zähle weiter bis zum letzten.',
          term: '${List.filled(h, '$w').join(' + ')} = $area',
        ),
        ShapeLessonStep(
          scene: ShapeLessonScene.rows,
          title: 'Der schnelle Weg',
          text: '$h Reihen mit je $w Kästchen. '
              'Das ist eine Malaufgabe.',
          term: '$h · $w = $area Kästchen',
        ),
        ShapeLessonStep(
          scene: ShapeLessonScene.formula,
          title: 'Die Formel',
          text: 'Du brauchst nur Länge und Breite: $w $u mal $h $u. '
              'Das sind $area $squareName.',
          term: '$w $u · $h $u = $area $square',
          rule: 'Fläche = Länge · Breite',
        ),
        ShapeLessonStep(
          scene: ShapeLessonScene.square,
          title: 'Und beim Quadrat?',
          text: 'Beim Quadrat sind Länge und Breite gleich. '
              'Darum rechnest du Seite mal Seite.',
          term: '$side · $side = ${side * side} $square',
          rule: 'Fläche = Seite · Seite',
        ),
        compare,
        ShapeLessonStep(
          scene: ShapeLessonScene.quiz,
          title: 'Jetzt du!',
          text: 'Dieses Rechteck ist $qw $u lang und $qh $u breit. '
              'Wie viele Kästchen passen hinein?',
        ),
        ShapeLessonStep(
          scene: ShapeLessonScene.recap,
          title: 'Das merkst du dir',
          text: 'Fläche heißt: alles, was innen liegt. Du rechnest Länge '
              'mal Breite. Das Ergebnis hat die Einheit $square.',
        ),
      ],
      choices: mixed([
        ShapeLessonChoice('$qPerimeter $square',
            '$qPerimeter $u ist der Rand außen herum. Gesucht ist, was innen liegt.'),
        ShapeLessonChoice('$qArea $square',
            'Genau! $qh Reihen mit je $qw Kästchen: $qh · $qw = $qArea $square.',
            correct: true),
        ShapeLessonChoice('${qw + qh} $square',
            '$qw + $qh ist zusammengezählt. Bei der Fläche nimmst du mal.'),
      ]),
    );
  }

  static const _units = {
    'cm': 'Quadratzentimeter',
    'm': 'Quadratmeter',
    'mm': 'Quadratmillimeter',
    'dm': 'Quadratdezimeter',
  };
}
