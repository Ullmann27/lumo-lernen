import 'explain_math.dart';
import 'explain_math_story.dart';
import 'explain_text.dart';
import 'lumo_explain_model.dart';

/// Mathematik im Alltag: Geld, Zeit, Formen, Flächen, Maße und Diagramme.
LumoTaskExplanation? explainMathWorld(MathBuild b, String p) {
  return _moneyCompare(b, p) ??
      _coins(b, p) ??
      _clockRead(b, p) ??
      _clockTrip(b, p) ??
      _timeFact(b, p) ??
      _hourShift(b, p) ??
      _hoursBetween(b, p) ??
      _durationCompare(b, p) ??
      _durationSense(b, p) ??
      _shapeQuiz(b, p) ??
      _trace(b, p) ??
      _fold(b, p) ??
      _axes(b, p) ??
      _tally(b, p) ??
      _wallMiddle(b, p) ??
      _starTimes(b, p) ??
      _riddleTimes(b, p) ??
      _lengthFact(b, p) ??
      _convert(b, p) ??
      _perimeter(b, p) ??
      _area(b, p) ??
      _chartPick(b, p) ??
      _pictureChart(b, p) ??
      _chartIdea(b, p) ??
      explainMathStory(b, p);
}

String _hours(int n) => n == 1 ? '1 Stunde' : '$n Stunden';

// ---------------------------------------------------------------- Geld

final _priceCompare = RegExp(
    r'^(Der|Das|Die) (\S+) kostet (\d+) €, (der|das|die) (\S+) kostet (\d+) €\. Was kostet mehr\?$');

LumoTaskExplanation? _moneyCompare(MathBuild b, String p) {
  final m = _priceCompare.firstMatch(p);
  if (m == null) return null;
  final first = '${m[1]!.toLowerCase()} ${m[2]}', second = '${m[4]} ${m[5]}';
  final x = int.parse(m[3]!), y = int.parse(m[6]!);
  return b.make(
    way: 'Preise vergleichen',
    goal: 'Du findest heraus, was mehr kostet: $first oder $second.',
    s1: 'Lies beide Preise: ${Ex.cap(first)} kostet $x €, $second kostet '
        '$y €.',
    s2: 'Leg für jeden Preis Ein-Euro-Münzen in eine Reihe: $x Münzen und '
        '$y Münzen. Ist eine Reihe länger?',
    s3: 'Vergleiche die Zahlen $x und $y. Die Zahl, die beim Zählen später '
        'kommt, ist der höhere Preis. Sind beide Zahlen gleich, kostet '
        'keines mehr.',
    check: 'Sag es als Satz mit beiden Preisen: „… kostet mehr als …“. '
        'Stimmt der Satz für $x € und $y €?',
    anchors: ['$x €', '$y €'],
    model: ObjectsModel([
      ObjectGroup('$x €', x, symbol: '€'),
      ObjectGroup('$y €', y, symbol: '€'),
    ]),
  );
}

final _coinPrompt =
    RegExp(r'^Wie viele (\d+)-€-(Münzen|Scheine) ergeben (\d+) €\?$');

LumoTaskExplanation? _coins(MathBuild b, String p) {
  final m = _coinPrompt.firstMatch(p);
  if (m == null) return null;
  final value = int.parse(m[1]!), total = int.parse(m[3]!);
  final piece = m[2] == 'Münzen' ? 'Münze' : 'Schein';
  final pieces = m[2]!;
  return b.make(
    way: 'In gleichen Schritten zählen',
    goal: 'Du suchst, wie viele $value-€-$pieces zusammen $total € ergeben.',
    s1: 'Leg in Gedanken so lange $value-€-$pieces hin, bis $total € '
        'beisammen sind.',
    s2: value == 1
        ? 'Jede 1-€-Münze ist genau einen Euro wert. Für jeden Euro '
            'brauchst du also eine Münze.'
        : 'Zähle in ${value}er-Schritten bis $total. Jeder Schritt ist '
            '${piece == 'Münze' ? 'eine Münze' : 'ein Schein'}: Zeig dafür '
            'einen Finger.',
    s3: value == 1
        ? 'Zähle Münze für Münze, bis du bei $total € bist. So viele '
            'Münzen liegen dann vor dir.'
        : 'Du kannst auch teilen: $total : $value. Was herauskommt, ist '
            'die Anzahl der $pieces.',
    check: 'Probe: Deine Anzahl mal $value € muss genau $total € ergeben.',
    anchors: ['$value-€-$piece', '$total €'],
    model: MoneyModel([value * 100], targetCents: total * 100),
  );
}

// ----------------------------------------------------------------- Uhr

final _clockAnswer = RegExp(r'^(\d{1,2})(?::(\d\d))? Uhr$');

LumoTaskExplanation? _clockRead(MathBuild b, String p) {
  if (p != 'Wie spät ist es?') return null;
  final m = _clockAnswer.firstMatch(b.t.answer.trim());
  if (m == null) return null;
  final hour = int.parse(m[1]!), minute = int.parse(m[2] ?? '0');
  final third = switch (minute) {
    0 => 'Der lange Zeiger steht ganz oben: Es ist eine volle Stunde. Du '
        'brauchst nur noch die Zahl vom kurzen Zeiger.',
    30 => 'Der lange Zeiger steht ganz unten: Eine halbe Stunde ist vorbei. '
        'Der kurze Zeiger steht deshalb genau zwischen zwei Zahlen.',
    15 => 'Der lange Zeiger zeigt nach rechts: Eine Viertelstunde ist '
        'vorbei. Zähle von oben in Fünferschritten bis zu ihm.',
    45 => 'Der lange Zeiger zeigt nach links: Drei Viertelstunden sind '
        'vorbei. Zähle von oben in Fünferschritten bis zu ihm.',
    _ => 'Zähle von ganz oben in Fünferschritten bis zum langen Zeiger: '
        'fünf, zehn, fünfzehn … Kleine Striche dazwischen zählen je eine '
        'Minute.',
  };
  return b.make(
    way: 'Erst der kurze, dann der lange Zeiger',
    goal: 'Du liest die Uhrzeit von der Uhr ab: zuerst die Stunde, dann '
        'die Minuten.',
    s1: 'Schau auf den kurzen, dicken Zeiger. Er zeigt die Stunde. Steht er '
        'zwischen zwei Zahlen, gilt die Zahl, an der er schon vorbei ist.',
    s2: 'Jetzt der lange Zeiger: Er zeigt die Minuten. Von einer Zahl am '
        'Rand zur nächsten braucht er fünf Minuten.',
    s3: third,
    check: 'Vergleiche die Karten ${Ex.oder(b.t.choices)}: Passt bei deiner '
        'Karte die Stunde zum kurzen und die Minuten zum langen Zeiger?',
    anchors: ['kurzer Zeiger: Stunde', 'langer Zeiger: Minuten'],
    model: ClockModel(hour, minute),
  );
}

final _trip = RegExp(r'um (\d{1,2}):(\d\d) Uhr .*?dauert (\d+) Minuten');

LumoTaskExplanation? _clockTrip(MathBuild b, String p) {
  final m = _trip.firstMatch(p);
  if (m == null) return null;
  final h = int.parse(m[1]!), min = int.parse(m[2]!), d = int.parse(m[3]!);
  final start = '$h:${m[2]} Uhr';
  final toFull = 60 - min;
  final Object third;
  if (min + d > 60) {
    // Keine ausgerechneten Zwischenwerte: Der Rest steht schon für die
    // Minuten der gesuchten Uhrzeit.
    third = 'Der lange Zeiger kommt ganz oben an der vollen Stunde vorbei. '
        'Wie viele Minuten fehlen von $start bis dahin? Den Rest der $d '
        'Minuten zählst du in der neuen Stunde weiter.';
  } else if (min + d == 60) {
    third = 'Bis zur vollen Stunde fehlen genau $toFull Minuten. Der lange '
        'Zeiger landet ganz oben, der kurze erreicht die nächste Zahl.';
  } else if (min == 0) {
    third = 'Die Stunde bleibt gleich. Der lange Zeiger startet ganz oben '
        'und wandert $d Minuten weiter.';
  } else {
    third = 'Die Stunde bleibt gleich. Rechne nur mit den Minuten: '
        '$min + $d.';
  }
  return b.make(
    way: 'Den langen Zeiger weiterdrehen',
    goal: 'Du suchst die Uhrzeit, wenn nach $start genau $d Minuten vorbei '
        'sind.',
    s1: 'Start ist um $start. Stell die Uhr in Gedanken so ein. Dann '
        'vergehen $d Minuten.',
    s2: 'Der lange Zeiger wandert $d Minuten weiter. Zähle in '
        'Fünferschritten mit: von einer Zahl am Rand zur nächsten.',
    s3: third,
    check: 'Rechne zurück: Von deiner Uhrzeit $d Minuten zurück muss wieder '
        '$start herauskommen.',
    anchors: ['Start $start', '+ $d Minuten'],
    model: ClockModel(h, min),
  );
}

const _timeFacts = <String, List<String>>{
  'Wie viele Stunden hat ein ganzer Tag?': [
    'Ein ganzer Tag reicht von Mitternacht bis zur nächsten Mitternacht: '
        'der helle und der dunkle Teil zusammen.',
    'Der kurze Zeiger läuft an einem ganzen Tag zweimal rund um die Uhr.',
    'Eine Runde des kurzen Zeigers hat zwölf Stunden. Der Tag hat zwei '
        'solche Runden: Zähle sie zusammen.',
    'Zähle zur Probe die Stunden vom Aufstehen bis zum Schlafengehen und '
        'die Stunden der Nacht dazu. Kommst du in die Nähe?',
  ],
  'Wie viele Minuten hat eine Stunde?': [
    'In einer Stunde läuft der lange Zeiger genau einmal rund um die Uhr.',
    'Am Rand der Uhr stehen zwölf Zahlen. Von einer Zahl zur nächsten '
        'braucht der lange Zeiger fünf Minuten.',
    'Zähle in Fünferschritten einmal rundherum, für jede der zwölf Zahlen '
        'ein Schritt: fünf, zehn, fünfzehn …',
    'Probe: Eine halbe Stunde ist die halbe Runde. Deine Zahl muss '
        'doppelt so groß sein wie die Minuten einer halben Stunde.',
  ],
  'Wie viele Tage hat eine Woche?': [
    'Eine Woche beginnt am Montag und endet am Sonntag.',
    'Zähle die Wochentage an den Fingern auf: Montag, Dienstag, Mittwoch … '
        'bis Sonntag.',
    'Zuerst kommen die Schultage von Montag bis Freitag. Dazu kommt das '
        'Wochenende mit Samstag und Sonntag.',
    'Sag die Wochentage noch einmal der Reihe nach auf. Hast du für jeden '
        'Tag genau einen Finger?',
  ],
  'Wie viele Monate hat ein Jahr?': [
    'Ein Jahr beginnt im Jänner und endet im Dezember.',
    'Zähle die Monate an den Fingern auf: Jänner, Februar, März … bis '
        'Dezember.',
    'Jede der vier Jahreszeiten dauert drei Monate. Zähle Frühling, '
        'Sommer, Herbst und Winter zusammen.',
    'Sag alle Monate der Reihe nach auf. Hast du keinen vergessen und '
        'keinen doppelt gezählt?',
  ],
};

final _factPrompt = RegExp(r'^Wie viele (\S+) hat (.+)\?$');

LumoTaskExplanation? _timeFact(MathBuild b, String p) {
  final fact = _timeFacts[p];
  final m = _factPrompt.firstMatch(p);
  if (fact == null || m == null) return null;
  return b.make(
    way: 'Aufzählen und mitzählen',
    goal: 'Du suchst, wie viele ${m[1]} ${m[2]} hat.',
    s1: fact[0],
    s2: fact[1],
    s3: fact[2],
    check: fact[3],
    anchors: [m[1]!, m[2]!],
    model: p.contains('Stunde') ? const ClockModel(12, 0) : null,
  );
}

final _oClock = RegExp(r'(\d{1,2}) Uhr');
final _hourSpan = RegExp(r'(\d+) Stunden?');

LumoTaskExplanation? _hourShift(MathBuild b, String p) {
  if (!RegExp(r'Um wie viel Uhr|Wann ist|Wie spät').hasMatch(p)) return null;
  final clocks = _oClock.allMatches(p).toList();
  final spans = _hourSpan.allMatches(p).toList();
  if (clocks.length != 1 || spans.length != 1) return null;
  final start = int.parse(clocks.first[1]!);
  final n = int.parse(spans.first[1]!);
  final back = RegExp(r'\bvor \d|früher').hasMatch(p);
  final dir = back ? 'zurück' : 'weiter';
  return b.make(
    way: back ? 'Den kurzen Zeiger zurückdrehen' : 'Den kurzen Zeiger weiterdrehen',
    goal: 'Du suchst die Uhrzeit ${_hours(n)} ${back ? 'vor' : 'nach'} '
        '$start Uhr.',
    s1: 'Stell den kurzen Zeiger auf die $start: Das ist $start Uhr.',
    s2: 'In jeder vollen Stunde wandert der kurze Zeiger eine Zahl weiter. '
        'Hier geht er ${n == 1 ? 'eine Zahl' : '$n Zahlen'} $dir.',
    s3: 'Zähle von $start aus ${n == 1 ? 'einen Schritt' : '$n Schritte'} '
        '${back ? 'rückwärts' : 'vorwärts'}. Du kannst auch rechnen: '
        '$start ${back ? '−' : '+'} $n.',
    check: 'Probe: Von deiner Uhrzeit ${_hours(n)} '
        '${back ? 'weiter' : 'zurück'} muss es wieder $start Uhr sein.',
    anchors: ['$start Uhr', '${back ? '−' : '+'} ${_hours(n)}'],
    model: ClockModel(start, 0, focus: ClockFocus.hour),
  );
}

LumoTaskExplanation? _hoursBetween(MathBuild b, String p) {
  if (!p.contains('Wie viele Stunden')) return null;
  final clocks = [for (final m in _oClock.allMatches(p)) int.parse(m[1]!)];
  if (clocks.length != 2) return null;
  final lo = clocks[0] < clocks[1] ? clocks[0] : clocks[1];
  final hi = clocks[0] < clocks[1] ? clocks[1] : clocks[0];
  return b.make(
    way: 'Stunden-Sprünge zählen',
    goal: 'Du suchst, wie viele Stunden zwischen $lo Uhr und $hi Uhr '
        'liegen.',
    s1: 'Der Anfang ist $lo Uhr, das Ende ist $hi Uhr. Stell den kurzen '
        'Zeiger auf die $lo.',
    s2: 'Lass den kurzen Zeiger von der $lo bis zur $hi wandern. Jeder '
        'Sprung zur nächsten Zahl ist eine Stunde. Zähle die Sprünge.',
    s3: 'Du kannst auch rechnen: $hi − $lo. Zähle dabei nicht die '
        'Startzahl mit, nur die Sprünge.',
    check: 'Probe: Von $lo Uhr so viele Stunden weiter musst du genau bei '
        '$hi Uhr landen.',
    anchors: ['von $lo Uhr', 'bis $hi Uhr'],
    model: ClockModel(lo, 0, focus: ClockFocus.hour),
  );
}

final _duration = RegExp(r'(\d+) (Minuten?|Stunden?)');

LumoTaskExplanation? _durationCompare(MathBuild b, String p) {
  final ask = RegExp(r'dauert (länger|kürzer)\?$').firstMatch(p);
  if (ask == null) return null;
  final spans = _duration.allMatches(p).toList();
  if (spans.length != 2) return null;
  final x = int.parse(spans[0][1]!), y = int.parse(spans[1][1]!);
  final first = spans[0][0]!, second = spans[1][0]!;
  final longer = ask[1] == 'länger';
  return b.make(
    way: 'Zeiten vergleichen',
    goal: 'Du findest heraus, was ${ask[1]} dauert: $first oder $second.',
    s1: 'Such die zwei Zeiten in der Aufgabe: $first und $second.',
    s2: 'Beide Zeiten haben dieselbe Einheit. Du musst also nur die Zahlen '
        '$x und $y vergleichen.',
    s3: longer
        ? 'Länger dauert, was die größere Zahl hat. Welche Zahl kommt beim '
            'Zählen später: $x oder $y?'
        : 'Kürzer dauert, was die kleinere Zahl hat. Welche Zahl kommt beim '
            'Zählen früher: $x oder $y?',
    check: 'Sag es als Satz mit beiden Zeiten: „… dauert ${ask[1]} als …“. '
        'Stimmt er für $first und $second?',
    anchors: [first, second],
    model: ObjectsModel([ObjectGroup(first, x), ObjectGroup(second, y)]),
  );
}

final _sense =
    RegExp(r'^Was dauert (?:normalerweise )?(länger|kürzer): (.+) oder (.+)\?$');

LumoTaskExplanation? _durationSense(MathBuild b, String p) {
  final m = _sense.firstMatch(p);
  if (m == null) return null;
  final first = m[2]!, second = m[3]!;
  return b.make(
    way: 'Zeitspannen vorstellen',
    goal: 'Du vergleichst zwei Zeitspannen: $first und $second.',
    s1: 'Denk an beides: $first und $second. Was davon ist schneller '
        'vorbei?',
    s2: 'Womit würdest du jede Zeit messen: mit Sekunden, Minuten, Stunden '
        'oder Tagen? Je größer die Einheit, desto länger dauert es.',
    s3: 'Passt das eine vielleicht mehrmals in das andere hinein? Dann '
        'dauert das andere länger.',
    check: 'Sag es als ganzen Satz: „… dauert ${m[1]} als …“. Passt das zu '
        'dem, was du aus deinem Alltag kennst?',
    anchors: [Ex.label('$first oder $second'), '${m[1]}?'],
  );
}

// -------------------------------------------------------------- Formen

LumoTaskExplanation? _shapeQuiz(MathBuild b, String p) {
  if (b.t.visual != 'shape' || b.t.choices.length < 2) return null;
  final hints = <String>[];
  final labels = <String>[];
  void add(String hint, String label) {
    hints.add(hint);
    labels.add(label);
  }

  final corners = RegExp(r'(\d) Ecken').firstMatch(p);
  final sides = RegExp(r'(\d) gerade (?:Seiten|Striche)').firstMatch(p);
  if (p.contains('keine Ecke')) {
    add(
        'Fahr mit dem Finger am Rand jeder Form entlang. Bei welcher Form '
            'bleibst du an keiner einzigen Ecke hängen?',
        'keine Ecke');
  }
  if (corners != null) {
    add(
        'Zähle bei jeder Form die Ecken. Gesucht sind genau ${corners[1]} '
            'Ecken.',
        '${corners[1]} Ecken');
  }
  if (sides != null) {
    add(
        'Zähle die geraden Seiten jeder Form. Gesucht sind genau '
            '${sides[1]}.',
        '${sides[1]} gerade Seiten');
  }
  if (p.contains('gleich lang') || p.contains('genauso breit wie hoch')) {
    add(
        'Vergleiche die Seiten: Hier sind alle vier gleich lang. Die Form '
            'ist genauso breit wie hoch.',
        'gleich lange Seiten');
  }
  if (RegExp(r'höher als breit|länger als breit|lange Seiten').hasMatch(p)) {
    add(
        'Vergleiche Breite und Höhe: Hier sind sie verschieden. Es gibt '
            'zwei lange und zwei kurze Seiten.',
        'lange und kurze Seiten');
  }
  if (p.contains('drehst')) {
    add(
        'Beim Drehen ändert sich eine Form nicht: Sie behält ihre Ecken '
            'und ihre gleich langen Seiten. Zähle beides nach.',
        'gedreht');
  }
  if (p.contains('überall gleich breit')) {
    add(
        'Rund und überall gleich breit: Von der Mitte ist es zum Rand in '
            'jede Richtung gleich weit.',
        'überall gleich breit');
  } else if (RegExp(r'\bEi\b|länglich|in die Länge|breiter als hoch')
      .hasMatch(p)) {
    add(
        'Die Form ist rund, aber in eine Richtung gestreckt: Sie ist nicht '
            'überall gleich breit.',
        'rund und gestreckt');
  }
  if (RegExp(r'Münze|Zifferblatt|Uhr').hasMatch(p)) {
    add(
        'Stell dir den Gegenstand vor und fahr seinen Rand mit dem Finger '
            'nach: Gibt es Ecken, oder geht es rund herum?',
        'Rand nachfahren');
  }
  if (hints.isEmpty && p.contains('rund')) {
    add(
        'Runde Formen haben keine Ecken und keine geraden Seiten. Welche '
            'Karten zeigen runde Formen?',
        'rund');
  }
  final cards = b.t.choices;
  return b.make(
    way: 'Ecken und Seiten prüfen',
    goal: 'Du suchst die Form, die zu allen Merkmalen der Frage passt.',
    s1: 'Schau dir die Karten an: ${Ex.und(cards)}. Zeichne jede Form mit '
        'dem Finger in die Luft.',
    s2: hints.isNotEmpty
        ? hints[0]
        : 'Such in der Frage jedes Merkmal: Wie viele Ecken? Rund oder '
            'eckig? Gleich lange Seiten?',
    s3: hints.length > 1
        ? hints[1]
        : 'Prüfe ${Ex.oder(cards)} der Reihe nach: Zähle Ecken und Seiten '
            'und schau, ob die Form rund ist. Nur eine Form passt zur '
            'ganzen Frage.',
    check: 'Lies die Frage noch einmal Wort für Wort. Erfüllt deine Form '
        'wirklich jedes Merkmal, auch die Zahl der Ecken?',
    anchors: [...labels, 'Welche Form?'],
    model: ShapesModel(cards),
  );
}

final _tracePrompt = RegExp(r'^Zeichne (?:ein|einen|eine) (\S+) nach$');

LumoTaskExplanation? _trace(MathBuild b, String p) {
  final m = _tracePrompt.firstMatch(p);
  if (m == null) return null;
  final name = m[1]!;
  final (fact, second, third, kind) = switch (name) {
    'Dreieck' => (
        'Ein Dreieck hat drei Ecken und drei gerade Seiten.',
        'Zieh einen geraden Strich bis zur ersten Ecke. Dort hältst du kurz '
            'an und änderst die Richtung.',
        'Das machst du dreimal. Der dritte Strich endet genau dort, wo du '
            'begonnen hast.',
        ShapeKind.triangle,
      ),
    'Kreis' => (
        'Ein Kreis hat keine Ecke: Er ist überall gleich rund.',
        'Zieh in einem einzigen ruhigen Schwung rundherum, ohne anzuhalten.',
        'Bleib überall gleich weit von der Mitte weg. Am Ende triffst du '
            'genau deinen Anfangspunkt.',
        ShapeKind.circle,
      ),
    'Quadrat' => (
        'Ein Quadrat hat vier Ecken und vier gleich lange Seiten.',
        'Zieh einen geraden Strich bis zur Ecke. Bieg dort scharf ab, wie '
            'an einer Hausecke.',
        'Alle vier Striche sind gleich lang. Der vierte Strich endet an '
            'deinem Anfangspunkt.',
        ShapeKind.square,
      ),
    'Rechteck' => (
        'Ein Rechteck hat vier Ecken, zwei lange und zwei kurze Seiten.',
        'Zieh einen geraden Strich bis zur Ecke. Bieg dort scharf ab, wie '
            'an einer Hausecke.',
        'Nach einer langen Seite kommt immer eine kurze. Gegenüberliegende '
            'Seiten sind gleich lang.',
        ShapeKind.rectangle,
      ),
    'Stern' => (
        'Ein Stern hat fünf Zacken: Es geht abwechselnd hinaus zur Spitze '
            'und wieder hinein.',
        'Zieh gerade Striche: hinaus zur Spitze, dann schräg zurück nach '
            'innen.',
        'Zähle die Spitzen beim Zeichnen mit. Nach der fünften Zacke bist '
            'du wieder am Anfang.',
        ShapeKind.glyph,
      ),
    _ => (
        'Schau dir die Vorlage genau an: Wo sind Ecken, wo Rundungen?',
        'Zieh gerade Strecken in einem Zug. An jeder Ecke hältst du kurz an '
            'und änderst die Richtung.',
        'Rundungen fährst du langsam und ohne Knick. Am Ende triffst du '
            'deinen Anfangspunkt.',
        ShapeKind.glyph,
      ),
  };
  return b.make(
    way: 'Langsam auf der Spur bleiben',
    goal: 'Du zeichnest die Form „$name“ genau nach: langsam und auf der '
        'Linie.',
    s1: '$fact Setz den Finger auf den Anfang der Vorlage.',
    s2: second,
    s3: third,
    check: 'Vergleiche deine Linie mit der Vorlage: Bist du überall auf der '
        'Spur geblieben und wieder am Anfang gelandet?',
    anchors: [name, 'nachzeichnen'],
    model: ShapeModel(kind, mode: ShapeMode.corners, glyph: name),
  );
}

final _foldPrompt = RegExp(
    r'^Kannst du (.+?) so falten, dass beide Hälften genau aufeinanderpassen\?$');

String _glyphOf(String phrase) {
  final sign = RegExp(r'(?:Druckbuchstaben?|Ziffer) (\S)$').firstMatch(phrase);
  if (sign != null) return sign[1]!;
  final noun = RegExp(r'[A-ZÄÖÜ][a-zäöüß]+').firstMatch(
      phrase.replaceFirst(RegExp(r'^(ein|eine|einen|der|die|das|den) '), ''));
  return noun?[0] ?? phrase;
}

LumoTaskExplanation? _fold(MathBuild b, String p) {
  final m = _foldPrompt.firstMatch(p);
  if (m == null) return null;
  final thing = m[1]!;
  return b.make(
    way: 'Faltlinien ausprobieren',
    goal: 'Du prüfst, ob es für $thing eine Faltlinie gibt, bei der beide '
        'Hälften genau aufeinanderpassen.',
    s1: 'Stell dir $thing groß auf einem Blatt Papier vor. Eine Faltlinie '
        'teilt das Blatt in zwei Hälften.',
    s2: 'Probiere die Faltlinie von oben nach unten durch die Mitte. Sieht '
        'die linke Hälfte aus wie das Spiegelbild der rechten?',
    s3: 'Probiere auch die Faltlinie quer durch die Mitte: Passen die '
        'obere und die untere Hälfte aufeinander? Eine einzige passende '
        'Linie genügt.',
    check: 'Stell in Gedanken einen Spiegel auf deine Faltlinie. Ergänzt '
        'das Spiegelbild die halbe Figur genau zur ganzen?',
    anchors: [
      Ex.label(thing
          .replaceFirst(RegExp(r'^(den|die|das|einen|eine|ein) '), '')
          .replaceFirst('Druckbuchstaben', 'Druckbuchstabe')),
      'Faltlinie',
      'beide Hälften',
    ],
    model: ShapeModel(ShapeKind.glyph,
        mode: ShapeMode.symmetry, glyph: _glyphOf(thing)),
  );
}

final _axesPrompt = RegExp(r'^Wie viele Symmetrieachsen hat (.+)\?$');

LumoTaskExplanation? _axes(MathBuild b, String p) {
  final m = _axesPrompt.firstMatch(p);
  if (m == null) return null;
  final figure = m[1]!;
  final letter = RegExp(r'Druckbuchstabe (\S)$').firstMatch(figure);
  final regular =
      RegExp(r'regelmäßig|gleichseitig|Quadrat$|gleichen Zacken').hasMatch(
          figure);
  final String third;
  if (letter != null) {
    third = 'Beim Druckbuchstaben ${letter[1]} kommen nur zwei Linien '
        'infrage: von oben nach unten und quer durch die Mitte. Prüfe '
        'beide einzeln.';
  } else if (regular) {
    third = 'Zeichne Linien durch die Mitte: von jeder Ecke oder Zacke '
        'gerade hinüber zur anderen Seite und von Seitenmitte zu '
        'Seitenmitte. Zähle jede Linie nur einmal.';
  } else {
    third = 'Prüfe auch die Linien von Ecke zu Ecke. Stehen beim Falten '
        'Ecken über, ist es keine Symmetrieachse. Achte auf den Zusatz in '
        'der Frage.';
  }
  return b.make(
    way: 'Faltlinien suchen und zählen',
    goal: 'Du zählst alle Symmetrieachsen: Faltlinien, an denen die Figur '
        'genau auf sich selbst passt.',
    s1: 'Symmetrieachsen sind Faltlinien, an denen sich beide Hälften '
        'genau decken. Stell dir die Figur aus der Frage auf Papier vor.',
    s2: 'Probiere der Reihe nach: Faltlinie von oben nach unten, quer '
        'durch die Mitte und schräg. Zähle nur Linien, bei denen wirklich '
        'alles passt.',
    s3: third,
    check: 'Stell auf jede gezählte Linie in Gedanken einen Spiegel: Zeigt '
        'er genau die andere Hälfte? Sonst streich die Linie wieder.',
    anchors: [Ex.label(figure), 'Symmetrieachsen zählen'],
    model: ShapeModel(ShapeKind.glyph,
        mode: ShapeMode.symmetry, glyph: _glyphOf(figure)),
  );
}

// ---------------------------------------------------- Listen und Diagramme

final _tallyPrompt = RegExp(r'^Zähle die Striche bei „(.+?)“');
final _barPrompt = RegExp(r'Ergänze (den Balken|die Säule) für „(.+?)“');

LumoTaskExplanation? _tally(MathBuild b, String p) {
  final tally = _tallyPrompt.firstMatch(p);
  if (tally != null) {
    final name = tally[1]!;
    return b.make(
      way: 'Bündel und einzelne Striche',
      goal: 'Du zählst, wie viele Striche in der Zeile „$name“ stehen.',
      s1: 'Such in der Strichliste die Zeile „$name“. Bleib mit dem Finger '
          'in dieser Zeile.',
      s2: 'Zähle die Striche einzeln. Ein Bündel mit einem Querstrich sind '
          'immer fünf Striche.',
      s3: 'Zähle zuerst die vollen Bündel in Fünferschritten und danach '
          'die einzelnen Striche dazu. Steht in der Zeile kein Strich, '
          'wurde nichts gezählt.',
      check: 'Zähle die Zeile „$name“ noch einmal von rechts nach links. '
          'Kommst du auf dieselbe Zahl?',
      anchors: ['Zeile „$name“', 'Striche zählen'],
    );
  }
  final bar = _barPrompt.firstMatch(p);
  if (bar == null) return null;
  final name = bar[2]!;
  final column = bar[1] == 'die Säule';
  final shape = column ? 'die Säule' : 'der Balken';
  return b.make(
    way: 'Von der Liste ins Diagramm',
    goal: 'Du überträgst die gezählte Menge für „$name“ ins Diagramm.',
    s1: 'Such in der Liste die Zeile „$name“. Dort steht, wie oft gezählt '
        'wurde.',
    s2: 'Zähle die Striche in dieser Zeile. Ein Bündel mit Querstrich sind '
        'fünf Striche.',
    s3: 'Für jedes gezählte Stück bekommt $shape ein Kästchen. Steht in '
        'der Zeile nichts, bleibt $shape leer.',
    check: 'Vergleiche Liste und Diagramm: Hat ${column ? 'deine Säule' : 'dein Balken'} '
        'für „$name“ genau so viele Kästchen, wie Striche in der Zeile '
        'stehen?',
    anchors: ['Zeile „$name“', column ? 'Säule' : 'Balken'],
  );
}

final _named = RegExp(r'([A-ZÄÖÜ][a-zäöüß]+) (\d+)');

LumoTaskExplanation? _chartPick(MathBuild b, String p) {
  final most = RegExp(r'die meisten|am meisten').hasMatch(p);
  final least = RegExp(r'die wenigsten|am wenigsten').hasMatch(p);
  if (!most && !least) return null;
  if (RegExp(r'^\D{0,3}\d').hasMatch(b.t.answer)) return null;
  final pairs = _named.allMatches(p).toList();
  if (pairs.length < 2) return null;
  final values = [for (final m in pairs) int.parse(m[2]!)];
  final listed = [for (final m in pairs) '${m[1]} ${m[2]}'].join(', ');
  final small = values.every((v) => v < 10);
  return b.make(
    way: most ? 'Die größte Zahl finden' : 'Die kleinste Zahl finden',
    goal: 'Du suchst ${most ? 'den größten' : 'den kleinsten'} Wert im '
        'Diagramm und liest ab, wozu er gehört.',
    s1: 'Lies zu jedem Namen die Zahl ab: $listed.',
    s2: small
        ? '${most ? '„Die meisten“ heißt: die größte Zahl' : '„Die wenigsten“ heißt: die kleinste Zahl'}. '
            'Welche der Zahlen kommt beim Zählen '
            '${most ? 'zuletzt' : 'zuerst'}?'
        : '${most ? '„Die meisten“ heißt: die größte Zahl' : '„Die wenigsten“ heißt: die kleinste Zahl'}. '
            'Vergleiche zuerst die Zehner aller Zahlen, dann die Einer.',
    s3: 'Stell dir die Säulen vor: Die '
        '${most ? 'höchste' : 'niedrigste'} Säule gehört zur '
        '${most ? 'größten' : 'kleinsten'} Zahl. Lies unter dieser Säule '
        'den Namen ab.',
    check: 'Vergleiche deine Zahl einzeln mit den anderen: '
        '${Ex.und([for (final v in values) '$v'])}. Ist sie wirklich die '
        '${most ? 'größte' : 'kleinste'}?',
    anchors: [for (final v in values) '$v'],
    model: BarModel([
      for (final m in pairs) BarPart(m[1]!, int.parse(m[2]!)),
    ]),
  );
}

final _legend = RegExp(r'Ein (\S+) (ist|sind) (.+?)\.');
final _chartRow = RegExp(r'^(.+?): (\S+)$');

LumoTaskExplanation? _pictureChart(MathBuild b, String p) {
  if (!p.startsWith('Lies das Diagramm.')) return null;
  final lines = [
    for (final line in p.split('\n'))
      if (line.trim().isNotEmpty) line.trim(),
  ];
  final legend = _legend.firstMatch(lines.first);
  if (legend == null || lines.length < 3) return null;
  final symbol = legend[1]!;
  final factor = int.tryParse(
          RegExp(r'^\d+').firstMatch(legend[3]!)?[0] ?? '') ??
      1;
  final rows = <(String, int)>[];
  for (final line in lines.skip(1)) {
    final row = _chartRow.firstMatch(line);
    if (row == null || !row[2]!.contains(symbol)) continue;
    rows.add((row[1]!, symbol.allMatches(row[2]!).length));
  }
  if (rows.isEmpty) return null;
  final question = lines.last;
  final names = [for (final r in rows) r.$1];
  final String third;
  if (factor > 1) {
    third = 'Jedes Kästchen zählt mehr als eins: Lies die Legende. Zähle '
        'für jedes Kästchen der gefragten Reihe einen ${factor}er-Schritt.';
  } else if (question.contains('mehr als')) {
    third = 'Vergleiche die zwei Reihen aus der Frage: Decke bei beiden '
        'gleich viele Kästchen ab. Was bei der längeren Reihe übrig '
        'bleibt, ist der Unterschied.';
  } else if (question.contains('zusammen')) {
    third = 'Zähle die Kästchen aller Reihen zusammen: Zähle bei der '
        'nächsten Reihe einfach weiter.';
  } else if (question.contains('wenigsten')) {
    third = 'Die kürzeste Reihe hat die wenigsten Kästchen. Vergleiche die '
        'Reihen von links nach rechts.';
  } else {
    third = 'Die längste Reihe hat die meisten Kästchen. Vergleiche die '
        'Reihen von links nach rechts.';
  }
  return b.make(
    way: 'Legende lesen, Kästchen zählen',
    goal: 'Du beantwortest mit dem Diagramm die Frage: „$question“',
    s1: 'Lies zuerst die Legende: „Ein $symbol ${legend[2]} ${legend[3]}.“ '
        'So viel zählt jedes Kästchen.',
    s2: 'Zähle die Kästchen in den Reihen ${Ex.und(names)}. Tippe jedes '
        'Kästchen nur einmal an.',
    s3: third,
    check: 'Zähle jede Reihe noch einmal von rechts nach links. Kommst du '
        'auf dieselben Zahlen?',
    anchors: [...names.take(3), 'Legende'],
    model: ObjectsModel([
      for (final r in rows) ObjectGroup(r.$1, r.$2, symbol: symbol),
    ]),
  );
}

const _chartIdeas = <String, List<String>>{
  'Welche Säule zeigt den größten Wert?': [
    'Du überlegst, woran man im Säulendiagramm den größten Wert erkennt.',
    'Im Säulendiagramm steht jede Säule für eine gezählte Menge.',
    'Für jedes gezählte Stück wächst eine Säule um ein Kästchen nach oben.',
    'Farbe und Platz einer Säule sagen nichts über den Wert. Lies den Wert '
        'links an der Zahlenleiste ab: Wie weit reicht die Säule hinauf?',
    'Denk an zwei Säulen: eine für 2 Stück, eine für 9 Stück. Welche ragt '
        'weiter nach oben?',
    'Säule',
    'größter Wert',
  ],
  'Was zeigt ein Säulendiagramm?': [
    'Du überlegst, wozu ein Säulendiagramm da ist.',
    'Denk an ein Säulendiagramm aus dem Unterricht, zum Beispiel zu '
        'Lieblingstieren.',
    'Jede Säule gehört zu einer Sache, die gezählt wurde. Ihre Höhe verrät, '
        'wie oft.',
    'Mit dem Diagramm kannst du Mengen auf einen Blick vergleichen, ohne '
        'eine lange Liste zu lesen.',
    'Lies alle Karten. Welche beschreibt etwas, das man zählen und in der '
        'Höhe vergleichen kann?',
    'Säulendiagramm',
    'zählen und vergleichen',
  ],
  'Wozu hat ein Diagramm eine Überschrift?': [
    'Du überlegst, was dir die Überschrift eines Diagramms verrät.',
    'Stell dir ein Diagramm ganz ohne Überschrift vor: nur Säulen und '
        'Zahlen.',
    'Wüsstest du dann, ob Tiere, Regentage oder Bücher gezählt wurden?',
    'Die Überschrift steht über dem Diagramm und wird zuerst gelesen. '
        'Welche Frage beantwortet sie dir, bevor du eine Zahl abliest?',
    'Lies die Karten: Welche erklärt, was dir die Überschrift vor dem '
        'Ablesen hilft?',
    'Überschrift',
    'Diagramm',
  ],
};

LumoTaskExplanation? _chartIdea(MathBuild b, String p) {
  final idea = _chartIdeas[p];
  if (idea == null) return null;
  return b.make(
    way: 'Wie ein Diagramm gelesen wird',
    goal: idea[0],
    s1: idea[1],
    s2: idea[2],
    s3: idea[3],
    check: idea[4],
    anchors: [idea[5], idea[6]],
  );
}

// ----------------------------------------------------------- Zahlenrätsel

final _wallMid = RegExp(
    r'Unten liegen (\d+), (\d+) und (\d+), oben steht (\d+)\. Welche Zahl steht in der Mitte (links|rechts)\?');

LumoTaskExplanation? _wallMiddle(MathBuild b, String p) {
  final m = _wallMid.firstMatch(p);
  if (m == null) return null;
  final x = int.parse(m[1]!), y = int.parse(m[2]!), z = int.parse(m[3]!);
  final top = int.parse(m[4]!);
  final left = m[5] == 'links';
  final (first, second) = left ? (x, y) : (y, z);
  final (otherA, otherB) = left ? (y, z) : (x, y);
  return b.make(
    way: 'Von unten nach oben bauen',
    goal: 'Du suchst den Stein in der Mitte ${m[5]} der Zahlenmauer.',
    s1: 'Der Stein in der Mitte ${m[5]} liegt auf zwei unteren Steinen: '
        'auf $first und $second.',
    s2: 'Zwei Steine nebeneinander ergeben zusammen den Stein darüber. '
        'Rechne also $first + $second.',
    s3: 'Rechne auch den anderen mittleren Stein: $otherA + $otherB. Beide '
        'mittleren Steine zusammen müssen den obersten Stein $top ergeben.',
    check: 'Probe: dein Stein plus der andere mittlere Stein muss $top '
        'ergeben.',
    anchors: ['$first', '$second', 'oben $top'],
    model: WallModel([x, y, z], top: top),
  );
}

final _starMul = RegExp(r'(\d+|★)\s*([·×:])\s*(\d+|★)\s*=\s*(\d+)');

LumoTaskExplanation? _starTimes(MathBuild b, String p) {
  if (!p.contains('★')) return null;
  final m = _starMul.firstMatch(p);
  if (m == null) return null;
  final known = int.tryParse(m[1]!) ?? int.tryParse(m[3]!);
  if (known == null || known == 0) return null;
  final result = int.parse(m[4]!);
  final shown = '${m[1]} ${m[2]} ${m[3]} = $result';
  final String s1, s2, s3, check;
  if (m[2] != ':') {
    s1 = 'Der Stern steht für eine Zahl. $known mal diese Zahl ergibt '
        '$result.';
    s2 = 'Zähle in ${known}er-Schritten bis $result. Zeig für jeden '
        'Schritt einen Finger.';
    s3 = 'Die Zahl der Finger ist deine Sternzahl. Du kannst auch teilen: '
        '$result : $known.';
    check = 'Setz deine Zahl für den Stern ein. Ergibt die Malaufgabe '
        'wirklich $result?';
  } else if (m[1] == '★') {
    s1 = 'Der Stern ist die Zahl, die geteilt wird. Geteilt durch $known '
        'kommt $result heraus.';
    s2 = 'Dreh es um: Das Gegenteil von Teilen ist Malnehmen.';
    s3 = 'Rechne $result mal $known. So findest du die Zahl, die geteilt '
        'wurde.';
    check = 'Setz deine Zahl für den Stern ein und teile durch $known. '
        'Kommt $result heraus?';
  } else {
    s1 = 'Der Stern ist die Zahl, durch die geteilt wird: $known geteilt '
        'durch die Sternzahl ergibt $result.';
    s2 = 'Frag andersherum: $result mal welche Zahl ergibt $known?';
    s3 = 'Zähle in ${result}er-Schritten bis $known und zähle die '
        'Schritte. Du kannst auch $known : $result rechnen.';
    check = 'Setz deine Zahl für den Stern ein. Ergibt die Rechnung '
        'wirklich $result?';
  }
  return b.make(
    way: 'Die versteckte Zahl aufspüren',
    goal: 'Du suchst die Zahl unter dem Stern in $shown.',
    s1: s1,
    s2: s2,
    s3: s3,
    check: check,
    anchors: [shown, '★'],
    model: SequenceModel(
      [m[1]!, '${m[2]} ${m[3]}', '= $result'],
      gapIndex: m[1] == '★' ? 0 : 1,
      connector: '',
    ),
  );
}

final _doubled = RegExp(r'verdoppelt eine Zahl und bekommt (\d+)');
final _halved = RegExp(r'halbiert eine Zahl und bekommt (\d+)');
final _taken = RegExp(r'nimmt sie (\d+)-mal\. Das ergibt (\d+)');

LumoTaskExplanation? _riddleTimes(MathBuild b, String p) {
  final dbl = _doubled.firstMatch(p);
  if (dbl != null) {
    final r = int.parse(dbl[1]!);
    final tens = r ~/ 10 * 10, ones = r % 10;
    return b.make(
      way: 'Rückwärts rechnen',
      goal: 'Du suchst die Zahl, die verdoppelt $r ergibt.',
      s1: 'Die gedachte Zahl wird verdoppelt: zweimal dieselbe Zahl. '
          'Heraus kommt $r.',
      s2: 'Geh den Weg zurück: Das Gegenteil von Verdoppeln ist Halbieren.',
      s3: tens > 0 && ones > 0
          ? 'Halbiere $r in zwei Teilen: Zerlege in $tens und $ones und '
              'halbiere jeden Teil für sich.'
          : 'Halbiere $r: Welche Zahl ergibt zweimal genommen genau $r?',
      check: 'Verdopple deine Zahl zur Probe. Kommt wieder $r heraus?',
      anchors: ['verdoppelt', '$r'],
      model: SequenceModel(['?', 'verdoppeln', '= $r'], gapIndex: 0),
    );
  }
  final half = _halved.firstMatch(p);
  if (half != null) {
    final r = int.parse(half[1]!);
    return b.make(
      way: 'Rückwärts rechnen',
      goal: 'Du suchst die Zahl, deren Hälfte $r ist.',
      s1: 'Die gedachte Zahl wird halbiert: in zwei gleiche Teile geteilt. '
          'Ein Teil ist $r.',
      s2: 'Geh den Weg zurück: Das Gegenteil von Halbieren ist Verdoppeln.',
      s3: 'Leg die zwei gleichen Teile wieder zusammen: $r + $r.',
      check: 'Halbiere deine Zahl zur Probe. Kommt wieder $r heraus?',
      anchors: ['halbiert', '$r'],
      model: SequenceModel(['?', 'halbieren', '= $r'], gapIndex: 0),
    );
  }
  final taken = _taken.firstMatch(p);
  if (taken == null) return null;
  final k = int.parse(taken[1]!), r = int.parse(taken[2]!);
  if (k == 0) return null;
  return b.make(
    way: 'Rückwärts rechnen',
    goal: 'Du suchst die Zahl, die $k-mal genommen $r ergibt.',
    s1: 'Die gedachte Zahl wird $k-mal genommen. Heraus kommt $r.',
    s2: 'Geh den Weg zurück: Das Gegenteil von Malnehmen ist Teilen.',
    s3: 'Rechne $r : $k. Oder zähle in ${k}er-Schritten bis $r und zähle '
        'die Schritte.',
    check: 'Nimm deine Zahl $k-mal. Kommt wieder $r heraus?',
    anchors: ['$k-mal', '$r'],
    model: SequenceModel(['?', '· $k', '= $r'], gapIndex: 0),
  );
}

// ------------------------------------------------------------------ Maße

final _missingToMeter =
    RegExp(r'ist (\d+) cm lang\. Wie viele Zentimeter fehlen auf 1 Meter\?$');

LumoTaskExplanation? _lengthFact(MathBuild b, String p) {
  if (p == 'Wie viele Zentimeter sind ein halber Meter?') {
    return b.make(
      way: 'Erst der ganze Meter, dann die Hälfte',
      goal: 'Du suchst, wie viele Zentimeter ein halber Meter hat.',
      s1: 'Denk zuerst an den ganzen Meter: 1 Meter sind 100 Zentimeter.',
      s2: 'Ein halber Meter ist die Hälfte davon: Teile den Meter in zwei '
          'gleich lange Stücke.',
      s3: 'Halbiere 100: Welche Zahl ergibt zweimal genommen genau 100?',
      check: 'Leg in Gedanken zwei halbe Meter aneinander. Ergeben deine '
          'zwei Stücke zusammen wieder 100 Zentimeter?',
      anchors: ['halber Meter', '1 Meter = 100 cm'],
      model: const BarModel(
        [BarPart('halber Meter', null), BarPart('halber Meter', null)],
        whole: BarPart('1 Meter', 100),
        unit: 'cm',
      ),
    );
  }
  final m = _missingToMeter.firstMatch(p);
  if (m == null) return null;
  final have = int.parse(m[1]!);
  final nextTen = (have ~/ 10 + 1) * 10;
  return b.make(
    way: 'Bis zum Meter ergänzen',
    goal: 'Du suchst, wie viele Zentimeter von $have cm bis zu einem '
        'ganzen Meter fehlen.',
    s1: '1 Meter sind 100 Zentimeter. Das Band ist erst $have cm lang.',
    s2: have % 10 == 0
        ? 'Zähle von $have in Zehnerschritten weiter bis 100. Jeder '
            'Schritt sind 10 cm.'
        : 'Zähle von $have weiter: zuerst bis zum nächsten Zehner '
            '$nextTen, dann in Zehnerschritten bis 100.',
    s3: 'Du kannst auch rechnen: 100 − $have.',
    check: 'Probe: $have cm plus dein Ergebnis müssen zusammen genau '
        '100 cm ergeben.',
    anchors: ['$have cm', '1 Meter = 100 cm'],
    model: BarModel(
      [BarPart('Band', have), const BarPart('fehlt', null)],
      whole: const BarPart('1 Meter', 100),
      unit: 'cm',
    ),
  );
}

final _convertPrompt = RegExp(
    r'^Wie viele (Gramm|Milliliter|Minuten|Zentimeter) sind (\d+) (kg|Liter|Stunden?|Meter)(?: und (\d+) (?:g|Gramm|Milliliter|ml|Minuten|Zentimeter|cm))?\?$');

LumoTaskExplanation? _convert(MathBuild b, String p) {
  final m = _convertPrompt.firstMatch(p);
  if (m == null) return null;
  final small = m[1]!;
  final x = int.parse(m[2]!);
  final extra = m[4] == null ? null : int.parse(m[4]!);
  final (one, many, factor, zeros, fact, tiny, prefix) = switch (small) {
    'Gramm' => (
        '1 Kilogramm',
        'Kilogramm',
        1000,
        'drei',
        'Denk an eine Packung Mehl: Sie wiegt ein Kilogramm.',
        'Ein Gramm ist sehr leicht, etwa wie eine Büroklammer. In ein '
            'Kilogramm passen sehr viele davon.',
        '„Kilo“ ist ein Zahlwort mit drei Nullen. Welche Karte hat nach '
            'der Eins genau drei Nullen?',
      ),
    'Milliliter' => (
        '1 Liter',
        'Liter',
        1000,
        'drei',
        'Denk an eine Packung Milch: Sie fasst einen Liter.',
        'Ein Milliliter ist winzig, nur ein paar Tropfen. In einen Liter '
            'passen sehr viele davon.',
        '„Milli“ heißt: der tausendste Teil. Wie viele solche Teile '
            'braucht man für das Ganze?',
      ),
    'Minuten' => (
        '1 Stunde',
        'Stunden',
        60,
        'eine',
        'In einer Stunde läuft der lange Zeiger genau einmal rund um die '
            'Uhr.',
        'Am Rand der Uhr stehen zwölf Zahlen. Von einer Zahl zur nächsten '
            'braucht der lange Zeiger fünf Minuten.',
        'Zähle in Fünferschritten einmal rundherum, für jede der zwölf '
            'Zahlen ein Schritt: fünf, zehn, fünfzehn …',
      ),
    _ => (
        '1 Meter',
        'Meter',
        100,
        'zwei',
        'Denk an ein Maßband oder ein langes Tafellineal: Das ist ein '
            'Meter.',
        'Ein Zentimeter ist etwa so breit wie dein kleiner Finger. In '
            'einen Meter passen sehr viele davon.',
        '„Zenti“ heißt: der hundertste Teil. Wie viele solche Teile '
            'braucht man für das Ganze?',
      ),
  };
  final big = x == 1 ? one : '$x $many';
  if (x == 1 && extra == null) {
    return b.make(
      way: 'Ein Merksatz für die Einheit',
      goal: 'Du suchst, wie viele $small in $one stecken.',
      s1: fact,
      s2: tiny,
      s3: prefix,
      check: 'Vergleiche die Karten ${Ex.und(b.t.choices)}: Welche Zahl '
          'passt zu deinem Merksatz für $one?',
      anchors: [one, small],
      model: BarModel([BarPart(one, null)],
          whole: BarPart('? $small', null)),
    );
  }
  final bar = BarModel(
    [
      for (var i = 0; i < x && i < 10; i++) BarPart(one, factor),
      if (extra != null) BarPart('$extra', extra),
    ],
    whole: BarPart('? $small', null),
  );
  if (extra != null) {
    return b.make(
      way: 'Erst umrechnen, dann dazuzählen',
      goal: 'Du rechnest $big und $extra $small in $small um.',
      s1: 'Die Angabe hat zwei Teile: $big und $extra $small. Nur der '
          'erste Teil muss umgerechnet werden.',
      s2: x == 1
          ? '$one sind $factor $small. Schreib diese Zahl für den ersten '
              'Teil auf.'
          : '$one sind $factor $small. Für $big rechnest du $x · $factor.',
      s3: 'Zähle jetzt die $extra $small dazu. Achte auf die Stellen: '
          '${factor == 60 ? 'Zehner zu Zehnern, Einer zu Einern.' : 'Jede Ziffer kommt an ihren Platz, nicht einfach hinten dran.'}',
      check: '$small sind kleiner als $many. Deine Zahl muss darum viel '
          'größer sein als $x.',
      anchors: [big, '$extra $small', '$one = $factor $small'],
      model: bar,
    );
  }
  return b.make(
    way: 'Mit der Umrechnungszahl malnehmen',
    goal: 'Du rechnest $big in $small um.',
    s1: '$one sind $factor $small. Das ist deine Umrechnungszahl.',
    s2: 'Du hast $big, also $x-mal so viel: $x · $factor.',
    s3: factor == 60
        ? 'Rechne zuerst $x · 6 und häng dann eine Null an.'
        : 'Mal $factor geht leicht: Schreib die $x hin und häng $zeros '
            'Nullen an.',
    check: '$small sind kleiner als $many. Deine Zahl muss darum viel '
        'größer sein als $x.',
    anchors: [big, '$one = $factor $small'],
    model: bar,
  );
}

// ------------------------------------------------------ Umfang und Fläche

final _rect = RegExp(
    r'^Ein Rechteck ist (\d+) (\S+) lang und (\d+) \S+ breit\. Wie groß ist der (Umfang|Flächeninhalt)\?$');
final _square = RegExp(
    r'^Ein Quadrat hat die Seitenlänge (\d+) (\S+)\. Wie groß ist der (Umfang|Flächeninhalt)\?$');

String _squareUnit(String u) => switch (u) {
      'cm' => 'Quadratzentimeter',
      'm' => 'Quadratmeter',
      'mm' => 'Quadratmillimeter',
      'dm' => 'Quadratdezimeter',
      _ => 'Quadrat-$u',
    };

LumoTaskExplanation? _perimeter(MathBuild b, String p) {
  final r = _rect.firstMatch(p);
  if (r != null && r[4] == 'Umfang') {
    final l = int.parse(r[1]!), w = int.parse(r[3]!), u = r[2]!;
    return b.make(
      way: 'Einmal rundherum gehen',
      goal: 'Du suchst den Umfang: den Weg einmal rund um das Rechteck.',
      s1: 'Fahr mit dem Finger einmal rund um das Rechteck. Du kommst an '
          'vier Seiten vorbei.',
      s2: 'Zwei Seiten sind $l $u lang, zwei Seiten sind $w $u breit. '
          'Zähle alle vier zusammen: $l + $w + $l + $w.',
      s3: 'Schneller geht es so: Rechne $l + $w und nimm das Ergebnis '
          'doppelt.',
      check: 'Hast du jede der vier Seiten genau einmal gezählt? Der '
          'Umfang ist eine Länge, also in $u.',
      anchors: ['Länge $l $u', 'Breite $w $u', 'rundherum'],
      model: ShapeModel(ShapeKind.rectangle,
          mode: ShapeMode.perimeter, width: l, height: w, unit: u),
    );
  }
  final s = _square.firstMatch(p);
  if (s == null || s[3] != 'Umfang') return null;
  final side = int.parse(s[1]!), u = s[2]!;
  return b.make(
    way: 'Einmal rundherum gehen',
    goal: 'Du suchst den Umfang: den Weg einmal rund um das Quadrat.',
    s1: 'Fahr mit dem Finger einmal rund um das Quadrat. Du kommst an vier '
        'Seiten vorbei.',
    s2: 'Alle vier Seiten sind gleich lang: jede $side $u. Zähle '
        '$side + $side + $side + $side.',
    s3: 'Vier gleiche Zahlen zusammenzählen ist eine Malaufgabe: viermal '
        '$side.',
    check: 'Hast du jede der vier Seiten genau einmal gezählt? Der Umfang '
        'ist eine Länge, also in $u.',
    anchors: ['Seitenlänge $side $u', 'vier Seiten', 'rundherum'],
    model: ShapeModel(ShapeKind.square,
        mode: ShapeMode.perimeter, width: side, height: side, unit: u),
  );
}

LumoTaskExplanation? _area(MathBuild b, String p) {
  final r = _rect.firstMatch(p);
  if (r != null && r[4] == 'Flächeninhalt') {
    final l = int.parse(r[1]!), w = int.parse(r[3]!), u = r[2]!;
    return b.make(
      way: 'Mit Kästchen auslegen',
      goal: 'Du suchst den Flächeninhalt: wie viele Kästchen mit 1 $u '
          'Seitenlänge das Rechteck bedecken.',
      s1: 'Leg das Rechteck in Gedanken mit Kästchen aus. Jedes Kästchen '
          'ist 1 $u lang und 1 $u breit.',
      s2: 'In eine Reihe passen $l Kästchen. Es gibt $w solche Reihen '
          'übereinander.',
      s3: 'Zähle nicht jedes Kästchen einzeln: $w Reihen mit je $l '
          'Kästchen sind die Malaufgabe $w · $l.',
      check: 'Nicht mit dem Umfang verwechseln: Hier wird malgenommen. Die '
          'Einheit heißt $u² (${_squareUnit(u)}).',
      anchors: ['$l $u lang', '$w $u breit', 'Kästchen zählen'],
      model: ShapeModel(ShapeKind.rectangle,
          mode: ShapeMode.area, width: l, height: w, unit: u),
    );
  }
  final s = _square.firstMatch(p);
  if (s == null || s[3] != 'Flächeninhalt') return null;
  final side = int.parse(s[1]!), u = s[2]!;
  return b.make(
    way: 'Mit Kästchen auslegen',
    goal: 'Du suchst den Flächeninhalt: wie viele Kästchen mit 1 $u '
        'Seitenlänge das Quadrat bedecken.',
    s1: 'Leg das Quadrat in Gedanken mit Kästchen aus. Jedes Kästchen ist '
        '1 $u lang und 1 $u breit.',
    s2: 'In eine Reihe passen $side Kästchen. Weil alle Seiten gleich lang '
        'sind, gibt es genauso viele Reihen.',
    s3: 'Zähle nicht jedes Kästchen einzeln: $side Reihen mit je $side '
        'Kästchen sind die Malaufgabe $side · $side.',
    check: 'Nicht mit dem Umfang verwechseln: Hier wird malgenommen. Die '
        'Einheit heißt $u² (${_squareUnit(u)}).',
    anchors: ['Seitenlänge $side $u', 'Kästchen zählen'],
    model: ShapeModel(ShapeKind.square,
        mode: ShapeMode.area, width: side, height: side, unit: u),
  );
}
