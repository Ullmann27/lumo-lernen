import 'explain_science_build.dart';
import 'explain_science_notes.dart';
import 'explain_science_riddles.dart';
import 'explain_text.dart';
import 'lumo_explain_guard.dart';
import 'lumo_explain_model.dart';

/// Sachunterricht: Zu jeder festen Frage gibt es einen eigenen Eintrag mit
/// Schlüsselwort, kindgerechter Erklärung und Denkanstoß. Rätsel, Kalender-
/// und Österreich-Aufgaben werden aus ihren eigenen Angaben erklärt.
LumoTaskExplanation? explainScience(ExplainInput t) {
  final b = WorldBuild(t);
  final p = t.prompt.trim();
  final builders = <LumoTaskExplanation? Function()>[
    () => _riddle(b, p),
    () => _weekday(b, p),
    () => _monthAfter(b, p),
    () => _birthday(b, p),
    () => _season(b, p),
    () => _capital(b, p),
    () => _state(b, p),
    () => _noted(b, p),
    () => _fallback(b, p),
  ];
  LumoTaskExplanation? first;
  for (final build in builders) {
    final e = build();
    if (e == null) continue;
    if (LumoExplainGuard.safe(t, e)) return e;
    first ??= e;
  }
  return first;
}

// ─── Feste Fragen mit eigenem Eintrag ────────────────────────────────

LumoTaskExplanation? _noted(WorldBuild b, String p) {
  final note = scienceNoteFor(p);
  if (note == null) return null;
  final t = b.t;
  final key = note.key;
  final whole = p.replaceFirst('Lumos Österreich-Reise: ', '');
  final question = questionOf(whole);
  return b.make(
    way: [
      'Erst „$key“ klären, dann Karten prüfen',
      'Schlüsselwort klären, Karten prüfen',
    ],
    goal: [
      // Bei „Du findest … Was machst du?“ gehört die Lage zur Frage.
      if (question != whole && !whole.contains('\n') && whole.length <= 120)
        'Du suchst die Karte, die hier am besten passt: „$whole“',
      '${_goalLead(question)}: „$question“',
      'Du suchst die Karte, die am besten zu „$key“ passt.',
    ],
    s1: [
      'Das wichtige Wort ist „$key“. ${note.meaning}',
      note.meaning,
    ],
    s2: [b.cards(note.ask)],
    s3: [note.nudge],
    check: [
      if (note.check.isNotEmpty) note.check,
      'Lies die Frage und deine Karte laut hintereinander. Passt die Karte '
          'wirklich zu „$key“?',
    ],
    anchors: [key, ..._diagramLabels(p)],
    model: _diagram(p) ?? CardsModel(key, t.choices, note: note.ask),
  );
}

String _goalLead(String question) {
  final q = question.toLowerCase();
  bool starts(List<String> words) => words.any(q.startsWith);
  if (starts(['warum', 'wozu', 'wofür'])) return 'Du suchst den Grund';
  if (starts(['wie viele', 'wie oft'])) return 'Du suchst eine Anzahl';
  if (starts(['wohin', 'woher', 'wo '])) return 'Du suchst einen Ort';
  if (starts(['wann', 'in welcher jahreszeit', 'in welchem monat'])) {
    return 'Du suchst eine Zeit';
  }
  final short = q.split(' ').length <= 5;
  if (starts(['was bedeutet']) || (short && starts(['was ist ', 'was sind ']))) {
    return 'Du suchst die passende Erklärung';
  }
  return 'Du suchst die Karte, die diese Frage richtig beantwortet';
}

final _diagramRow = RegExp(r'^(.+?):\s*(🟦+|0\b.*)$');

/// Bilddiagramm aus den Zeilen der Aufgabe: „Jänner: 🟦🟦🟦“.
ExplainModel? _diagram(String p) {
  final groups = <ObjectGroup>[];
  for (final line in p.split('\n')) {
    final m = _diagramRow.firstMatch(line.trim());
    if (m == null) continue;
    final count = '🟦'.allMatches(m[2]!).length;
    groups.add(ObjectGroup(Ex.label(m[1]!.trim(), 24), count, symbol: '🟦'));
  }
  return groups.length < 2 ? null : ObjectsModel(groups);
}

List<String> _diagramLabels(String p) => [
      for (final line in p.split('\n'))
        if (_diagramRow.firstMatch(line.trim()) case final m?) m[1]!.trim(),
    ];

// ─── Rückfall für Fragen ohne Eintrag ────────────────────────────────

LumoTaskExplanation? _fallback(WorldBuild b, String p) {
  final t = b.t;
  final question = questionOf(p);
  final key = b.anchors(const []).first;
  return b.make(
    way: ['Erst „$key“ klären, dann Karten prüfen', 'Karten einzeln prüfen'],
    goal: [
      'Du suchst die Karte, die diese Frage richtig beantwortet: „$question“',
      'Du suchst die Karte, die am besten zu „$key“ passt.',
    ],
    s1: [
      'In der Frage steht „$key“. Sag zuerst in eigenen Worten, was du über '
          '„$key“ schon weißt.',
    ],
    s2: [b.cards('Welche Karte hat wirklich mit „$key“ zu tun?')],
    s3: [
      'Zwei Karten passen sicher nicht zu „$key“. Streich sie in Gedanken. '
          'Was unterscheidet die zwei, die übrig bleiben?',
    ],
    check: [
      'Lies die Frage und deine Karte laut hintereinander. Stimmt der Satz '
          'über „$key“?',
    ],
    anchors: [key],
    model: _diagram(p) ?? CardsModel(key, t.choices, note: 'Was passt dazu?'),
  );
}

// ─── Wer bin ich? ────────────────────────────────────────────────────

final _riddleHead = RegExp(r'^(Wer|Was) bin ich\?\s*');
final _sentence = RegExp(r'[^.!?]+[.!?]+');

LumoTaskExplanation? _riddle(WorldBuild b, String p) {
  final head = _riddleHead.firstMatch(p);
  if (head == null) return null;
  final ask = '${head[1]} bin ich?';
  final body = p.substring(head.end).trim();
  final clues = [for (final m in _sentence.allMatches(body)) m[0]!.trim()];
  if (clues.length < 2) return null;
  final note = riddleNoteFor(body);
  final rest = clues.sublist(1).map(Ex.q).join(' und ');
  return b.make(
    way: ['Hinweis für Hinweis prüfen'],
    goal: [
      'Du suchst, ${head[1] == 'Wer' ? 'wer' : 'was'} hier von sich sagt: '
          '„${clues.first}“',
    ],
    s1: [
      if (note != null) 'Ein Wort hilft besonders: „${note.key}“. ${note.meaning}',
      'Lies den ersten Hinweis genau: „${clues.first}“ Stell dir das als '
          'Bild vor. Was siehst du?',
    ],
    s2: [
      b.cards('Auf welche passt der erste Hinweis „${clues.first}“?'),
      b.cards('Auf welche Karten passt der erste Hinweis?'),
    ],
    s3: [
      if (note != null) note.nudge,
      'Nimm die anderen Hinweise dazu: $rest. Nur eine Karte erfüllt alles '
          'zugleich.',
    ],
    check: [
      'Setz deine Karte für „ich“ ein und lies alle Hinweise noch einmal. '
          'Stimmt wirklich jeder Satz?',
    ],
    anchors: [if (note != null) note.key, ...clues.map(_clueLabel)],
    model: SentenceModel(body, focus: clues, question: ask),
  );
}

String _clueLabel(String clue) =>
    clue.replaceFirst(RegExp(r'[.!?]+$'), '').trim();

// ─── Monate und Wochentage ───────────────────────────────────────────

const _days = <String>[
  'Montag', 'Dienstag', 'Mittwoch', 'Donnerstag', 'Freitag', 'Samstag',
  'Sonntag',
];

const _months = <String>[
  'Jänner', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', 'August',
  'September', 'Oktober', 'November', 'Dezember',
];

const _ordinals = <String>[
  'erste', 'zweite', 'dritte', 'vierte', 'fünfte', 'sechste', 'siebte',
  'achte', 'neunte', 'zehnte', 'elfte', 'zwölfte',
];

final _weekdayTask =
    RegExp(r'^Heute ist (\S+)\. Welcher Tag ist (morgen|übermorgen)\?$');

LumoTaskExplanation? _weekday(WorldBuild b, String p) {
  final m = _weekdayTask.firstMatch(p);
  if (m == null) return null;
  final today = m[1]!, word = m[2]!;
  final i = _days.indexOf(today);
  if (i < 0) return null;
  final two = word == 'übermorgen';
  final before = _days[(i + 6) % 7];
  final wraps = i + (two ? 2 : 1) > 6;
  final wrap = wraps ? ' Nach dem letzten Tag beginnt die Woche von vorn.' : '';
  return b.make(
    way: [two ? 'Zwei Tage weiter in der Woche' : 'Einen Tag weiter in der Woche'],
    goal: ['Du suchst den Wochentag, der „$word“ ist, wenn heute „$today“ ist.'],
    s1: [
      two
          ? '„übermorgen“ ist der Tag nach morgen. Du gehst von „$today“ also '
              'zwei Tage weiter.'
          : '„morgen“ ist der Tag direkt nach heute. Du gehst von „$today“ '
              'also einen Tag weiter.',
    ],
    s2: [
      'Sag die Wochentage der Reihe nach auf. Klatsche bei „$today“. '
          '${two ? 'Zähl von dort zwei Namen weiter.' : 'Welchen Namen sagst du gleich danach?'}'
          '$wrap',
    ],
    s3: [
      two
          ? 'Gestern war „$before“, heute ist „$today“. Sag leise den Tag '
              'danach. Das ist morgen. Erst der nächste ist „übermorgen“.'
          : 'Gestern war „$before“, heute ist „$today“. Welcher Tag setzt '
              'diese Reihe fort?',
    ],
    check: [
      two
          ? 'Sag drei Tage hintereinander: „$today“, morgen und deine Karte. '
              'Fehlt dazwischen kein Tag?'
          : 'Sag „$before“, „$today“ und deine Karte hintereinander. Klingt '
              'die Reihe wie in der Woche?',
    ],
    anchors: [today, word],
    model: SequenceModel(
      two ? [today, '…', '?'] : [before, today, '?'],
      gapIndex: 2,
    ),
  );
}

final _monthAfterTask = RegExp(r'^Welcher Monat kommt nach (\S+)\?$');

LumoTaskExplanation? _monthAfter(WorldBuild b, String p) {
  final m = _monthAfterTask.firstMatch(p);
  if (m == null) return null;
  final month = m[1]!;
  final i = _months.indexOf(month);
  if (i < 0) return null;
  final before = _months[(i + 11) % 12];
  final wrap =
      i == 11 ? ' Nach dem zwölften Monat beginnt ein neues Jahr.' : '';
  return b.make(
    way: ['Die Monatsreihe weitersagen'],
    goal: ['Du suchst den Monat, der im Jahr gleich nach „$month“ kommt.'],
    s1: [
      '„nach“ heißt hier: der Monat, der direkt auf „$month“ folgt. '
          '„$month“ ist der ${_ordinals[i]} Monat im Jahr.',
    ],
    s2: [
      'Sag die Monate der Reihe nach auf, beginne beim Jahresanfang. Bleib '
          'bei „$month“ kurz stehen. Welcher Name kommt als Nächster?$wrap',
    ],
    s3: [
      'Vor „$month“ liegt „$before“. Die Reihe heißt also: $before, $month '
          'und dann?$wrap',
    ],
    check: [
      'Sag „$before“, „$month“ und deine Karte hintereinander. Stimmt die '
          'Reihenfolge wie im Kalender?',
    ],
    anchors: [month, 'nach'],
    model: SequenceModel([before, month, '?'], gapIndex: 2),
  );
}

final _birthdayTask = RegExp(
    r'Geburtstag ist im (\S+)\. Pips Geburtstag ist (\d+) Monate später');

LumoTaskExplanation? _birthday(WorldBuild b, String p) {
  final m = _birthdayTask.firstMatch(p);
  if (m == null) return null;
  final month = m[1]!;
  final n = int.parse(m[2]!);
  final i = _months.indexOf(month);
  if (i < 0) return null;
  final next = _months[(i + 1) % 12];
  final wrap =
      i + n > 11 ? ' Nach dem zwölften Monat geht es im neuen Jahr weiter.' : '';
  return b.make(
    way: ['Monate mit den Fingern weiterzählen'],
    goal: ['Du suchst den Monat, der $n Monate nach „$month“ liegt.'],
    s1: [
      '„$n Monate später“ heißt: Du gehst von „$month“ aus $n Monate weiter '
          'im Jahr.',
    ],
    s2: [
      'Zähl mit den Fingern. Achtung: „$month“ selbst zählst du nicht mit. '
          'Der erste Finger ist der Monat danach.$wrap',
    ],
    s3: [
      'Nach „$month“ kommt „$next“. Das ist Finger 1. Zähl von dort weiter, '
          'bis $n Finger oben sind.$wrap',
      'Sag die Monate ab „$month“ laut auf und heb bei jedem neuen Monat '
          'einen Finger. Bei Finger $n bist du da.$wrap',
    ],
    check: [
      'Zähl zur Probe rückwärts: von deinem Monat $n Monate zurück. Landest '
          'du wieder bei „$month“?',
    ],
    anchors: [month, '$n Monate später'],
    model: SequenceModel(
      [month, next, if (n > 2) '…', '?'],
      gapIndex: n > 2 ? 3 : 2,
    ),
  );
}

final _seasonTask = RegExp(r'^In welcher Jahreszeit liegt der (\S+) bei uns');

const _monthFacts = <String, String>{
  'Jänner': 'Im „Jänner“ sind die Tage kurz. Oft ist es eisig, und manchmal '
      'liegt Schnee zum Rodeln.',
  'Februar': 'Im „Februar“ sind die Semesterferien. Viele Kinder fahren dann '
      'Schi oder gehen eislaufen.',
  'März': 'Im „März“ schmilzt oft der letzte Schnee. Schneeglöckchen und '
      'Krokusse schauen aus der Erde.',
  'April': 'Im „April“ ist das Wetter launisch. Die ersten Blumen blühen, und '
      'oft feiern wir Ostern.',
  'Mai': 'Im „Mai“ sind die Wiesen saftig grün. Die Bäume blühen, und zum '
      'Muttertag gibt es Blumen.',
  'Juni': 'Im „Juni“ sind die Tage besonders lang. Bald gibt es die '
      'Zeugnisse.',
  'Juli': 'Im „Juli“ beginnen die großen Ferien. Es ist heiß, und das '
      'Freibad hat offen.',
  'August': 'Der ganze „August“ ist Ferienzeit. Es ist oft sehr warm, und '
      'viele Kinder gehen baden.',
  'September': 'Im „September“ beginnt die Schule wieder. Die ersten Blätter '
      'färben sich.',
  'Oktober': 'Im „Oktober“ färben sich die Blätter bunt. Kastanien fallen, '
      'und Kürbisse werden geerntet.',
  'November': 'Im „November“ ist es oft neblig und grau. Die Bäume sind fast '
      'kahl, und Kinder gehen mit Laternen.',
  'Dezember': 'Im „Dezember“ ist Advent. Die Nächte sind die längsten im '
      'ganzen Jahr.',
};

LumoTaskExplanation? _season(WorldBuild b, String p) {
  final m = _seasonTask.firstMatch(p);
  if (m == null) return null;
  final month = m[1]!;
  final i = _months.indexOf(month);
  if (i < 0) return null;
  return b.make(
    way: ['Vom Monat zur Jahreszeit'],
    goal: ['Du suchst die Jahreszeit, in der bei uns der „$month“ liegt.'],
    s1: [
      'Der „$month“ ist der ${_ordinals[i]} Monat im Jahr. Eine Jahreszeit '
          'dauert ungefähr drei Monate.',
    ],
    s2: [
      b.cards('Denk an Wetter und Kleidung im „$month“. Welche Jahreszeit '
          'passt dazu?'),
    ],
    s3: [_monthFacts[month]!],
    check: [
      'Stell dir einen Tag im „$month“ vor: Was siehst du draußen? Passt das '
          'zu deiner Karte?',
    ],
    anchors: [month, 'Jahreszeit'],
    model: CardsModel(month, b.t.choices, note: 'Wie ist es dann draußen?'),
  );
}

// ─── Österreich-Reise: Bundesland und Landeshauptstadt ───────────────

class _State {
  const _State(this.state, this.capital, this.cityClue, this.stateClue);
  final String state, capital;

  /// Beschreibt die Landeshauptstadt, ohne sie zu nennen.
  final String cityClue;

  /// Beschreibt das Bundesland, ohne es zu nennen.
  final String stateClue;
}

const _states = <_State>[
  _State(
      'Niederösterreich',
      'St. Pölten',
      'Die Stadt liegt am Fluss Traisen, westlich von Wien. Erst seit 1986 '
          'ist sie Landeshauptstadt.',
      'Dieses Bundesland ist das größte Österreichs. Es umschließt Wien '
          'ganz, und die Donau fließt hindurch.'),
  _State(
      'Oberösterreich',
      'Linz',
      'Die Stadt liegt an der Donau. Nach ihr ist eine berühmte Torte mit '
          'einem Gitter aus Teig benannt.',
      'Das Bundesland liegt an der Donau. Dort findest du auch den Attersee '
          'und den Traunsee.'),
  _State(
      'Tirol',
      'Innsbruck',
      'Die Stadt liegt am Fluss Inn, mitten in den Bergen. Berühmt ist dort '
          'das Goldene Dachl.',
      'Das Bundesland liegt im Westen mitten in den Alpen. Der Fluss Inn '
          'fließt hindurch, und es gibt viele Schigebiete.'),
  _State(
      'Vorarlberg',
      'Bregenz',
      'Die Stadt liegt am Ufer des Bodensees. Im Sommer gibt es dort '
          'Festspiele auf einer Bühne im See.',
      'Es ist das westlichste Bundesland. Es grenzt an die Schweiz, an '
          'Liechtenstein und an den Bodensee.'),
  _State(
      'Kärnten',
      'Klagenfurt',
      'Die Stadt liegt nahe am Wörthersee. Ihr Wahrzeichen ist der Lindwurm, '
          'ein Drache aus Stein.',
      'Das Bundesland liegt ganz im Süden. Es ist bekannt für warme Badeseen '
          'wie den Wörthersee.'),
  _State(
      'Steiermark',
      'Graz',
      'Die Stadt ist die zweitgrößte Österreichs. Ihr Wahrzeichen ist der '
          'Uhrturm auf dem Schlossberg.',
      'Man nennt es das „grüne Herz Österreichs“. Dort wachsen viele Äpfel '
          'und Kürbisse für das Kernöl.'),
  _State(
      'Burgenland',
      'Eisenstadt',
      'Die Stadt ist die kleinste Landeshauptstadt. Dort steht das Schloss '
          'Esterházy, in dem Joseph Haydn Musik machte.',
      'Es ist das östlichste Bundesland. Dort liegen der Neusiedler See und '
          'viele Weingärten.'),
  _State(
      'Salzburg',
      'Salzburg',
      'Stadt und Bundesland tragen hier denselben Namen. Die Stadt ist '
          'Mozarts Geburtsort.',
      'Stadt und Bundesland tragen hier denselben Namen. Früher wurde dort '
          'viel Salz abgebaut.'),
  _State(
      'Wien',
      'Wien',
      'Stadt und Bundesland tragen hier denselben Namen. Es ist zugleich die '
          'Bundeshauptstadt.',
      'Stadt und Bundesland tragen hier denselben Namen. Es ist das kleinste '
          'Bundesland.'),
];

final _capitalTask = RegExp(
    r'^Lumo fliegt mit dem Ballon über (?:die |das )?(.+?)\. Wie heißt die Landeshauptstadt\?$');

LumoTaskExplanation? _capital(WorldBuild b, String p) {
  final m = _capitalTask.firstMatch(p);
  if (m == null) return null;
  final name = m[1]!;
  final s = _states.where((x) => x.state == name).firstOrNull;
  if (s == null) return null;
  return b.make(
    way: ['Vom Bundesland zur Hauptstadt'],
    goal: ['Du suchst die Landeshauptstadt des Bundeslandes „$name“.'],
    s1: [
      '„Landeshauptstadt“ heißt: In dieser Stadt arbeitet die Regierung des '
          'Bundeslandes. Du brauchst die von „$name“.',
    ],
    s2: [
      b.cards('Zu welchem Bundesland gehört jede Stadt? Ordne zuerst die, '
          'die du sicher weißt.'),
    ],
    s3: [s.cityClue],
    check: [
      'Sag den Satz mit deiner Karte: „Die Landeshauptstadt von $name heißt '
          '…“ Kennst du ihn so von der Österreich-Karte?',
    ],
    anchors: [name, 'Landeshauptstadt'],
    model: CardsModel(name, b.t.choices, note: 'Welche Stadt gehört dazu?'),
  );
}

final _stateTask =
    RegExp(r'^Lumo landet in (.+?)\. In welchem Bundesland ist das\?$');

LumoTaskExplanation? _state(WorldBuild b, String p) {
  final m = _stateTask.firstMatch(p);
  if (m == null) return null;
  final city = m[1]!;
  final s = _states.where((x) => x.capital == city).firstOrNull;
  if (s == null) return null;
  return b.make(
    way: ['Von der Stadt zum Bundesland'],
    goal: ['Du suchst das Bundesland, in dem die Stadt „$city“ liegt.'],
    s1: [
      '„$city“ ist eine Landeshauptstadt. Ein „Bundesland“ ist einer der '
          'neun Teile Österreichs.',
    ],
    s2: [
      b.cards('Wo liegt jedes Bundesland auf der Österreich-Karte: im '
          'Westen, Osten, Norden oder Süden?'),
    ],
    s3: [s.stateClue],
    check: [
      'Sag den Satz mit deiner Karte: „$city ist die Landeshauptstadt von '
          '…“ Kennst du ihn so von der Österreich-Karte?',
    ],
    anchors: [city, 'Bundesland'],
    model: CardsModel(city, b.t.choices, note: 'In welchem Bundesland?'),
  );
}
