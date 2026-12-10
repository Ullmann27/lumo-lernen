import '../adventure/adventure_word_data.dart';
import 'explain_science_build.dart';
import 'explain_text.dart';
import 'lumo_explain_guard.dart';
import 'lumo_explain_model.dart';

/// Logik: Jede Erklärung arbeitet mit den Formen, Zahlen, Namen und Dingen
/// genau dieser Aufgabe und zeigt den Denkweg, nicht das Ergebnis.
LumoTaskExplanation? explainLogic(ExplainInput t) {
  final b = WorldBuild(t);
  final p = t.prompt.trim();
  final builders = <LumoTaskExplanation? Function()>[
    () => _pattern(b, p),
    () => _numberPattern(b, p),
    () => _rules(b, p),
    () => _row(b, p),
    () => _deduce(b, p),
    () => _oddOne(b, p),
    () => _code(b, p),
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

// ─── Muster aus Formen ───────────────────────────────────────────────

final _patternRow = RegExp(r':\s*(.+?)\s+–\s+\?\s+Welche Form folgt\?$');

LumoTaskExplanation? _pattern(WorldBuild b, String p) {
  final m = _patternRow.firstMatch(p);
  if (m == null) return null;
  final shown = m[1]!.split('–').map((s) => s.trim()).toList();
  if (shown.length < 2 || shown.any((s) => s.isEmpty)) return null;
  final period = _period(shown);
  final distinct = <String>{...shown}.toList();
  final rest = shown.length % period;
  final row = shown.join(' – ');
  final groups = Ex.count(period, 'Form', 'Formen');
  return b.make(
    way: ['Die wiederkehrende Gruppe finden'],
    goal: ['Du suchst die Form, mit der das Muster beim Fragezeichen weitergeht.'],
    s1: [
      '„Wiederholt sich“ heißt: Eine kleine Gruppe von Formen kommt immer '
          'wieder, so wie Tag und Nacht. In dieser Reihe gibt es '
          '${Ex.und(distinct)}.',
    ],
    s2: [
      'Sprich die Reihe laut im Takt und klatsch dazu: $row. Wo fängt die '
          'Gruppe wieder von vorne an?',
      'Sprich die Reihe laut im Takt und klatsch bei jeder Form. Wo fängt '
          'das Muster wieder von vorne an?',
    ],
    s3: [
      rest == 0
          ? 'Die Gruppe besteht aus $groups. Trenne die Reihe nach je '
              '$groups mit einem Strich. Die letzte Gruppe ist fertig: Womit '
              'fängt jede Gruppe an?'
          : 'Die Gruppe besteht aus $groups. Trenne die Reihe nach je '
              '$groups mit einem Strich. Die letzte Gruppe ist noch nicht '
              'fertig: Was fehlt ihr als Nächstes?',
    ],
    check: [
      'Setz deine Form ans Ende und sprich die ganze Reihe noch einmal im '
          'Takt. Läuft das Muster glatt weiter, oder stolperst du?',
    ],
    anchors: [
      'wiederholt sich immer gleich',
      '${shown.length} Formen, dann „?“',
    ],
    model: SequenceModel([...shown, '?'],
        gapIndex: shown.length, connector: '–'),
  );
}

/// Länge der kleinsten Gruppe, die sich in [items] wiederholt.
int _period(List<String> items) {
  for (var size = 1; size <= items.length ~/ 2; size++) {
    var fits = true;
    for (var i = size; i < items.length && fits; i++) {
      fits = items[i] == items[i - size];
    }
    if (fits) return size;
  }
  return items.length;
}

// ─── Zahlenmuster ────────────────────────────────────────────────────

final _numberRow = RegExp(
    r'Schritte (weiter|zurück):\s*(.+?)\s+–\s+\?\s+Welche Zahl folgt\?$');

LumoTaskExplanation? _numberPattern(WorldBuild b, String p) {
  final m = _numberRow.firstMatch(p);
  if (m == null) return null;
  final back = m[1] == 'zurück';
  final shown = m[2]!.split('–').map((s) => s.trim()).toList();
  if (shown.length < 3 || shown.any((s) => int.tryParse(s) == null)) {
    return null;
  }
  final a = shown[0], c = shown[1], d = shown[2], last = shown.last;
  final verb = back ? 'wegnehmen' : 'dazuzählen';
  final trend = back ? 'kleiner' : 'größer';
  return b.make(
    way: ['Den gleichen Abstand finden'],
    goal: [
      'Du suchst die Zahl, die nach $last kommt, wenn die Schritte gleich '
          'groß bleiben.',
    ],
    s1: [
      '„Gleich viele Schritte“ heißt: Von Zahl zu Zahl ist der Abstand '
          'immer derselbe. Die Zahlen werden hier $trend. Schau zuerst nur '
          'auf $a und $c.',
    ],
    s2: [
      'Stell dir eine Treppe vor: Jede Stufe ist gleich hoch. Von $a auf '
          '$c ist eine Stufe. Wie viel musst du dafür $verb?',
    ],
    s3: [
      'Prüf deinen Abstand auch von $c auf $d. Stimmt er wieder? Dann geh '
          'von $last aus genau denselben Schritt noch einmal '
          '${back ? 'zurück' : 'weiter'}.',
    ],
    check: [
      'Setz deine Zahl ans Ende der Reihe. Ist ihr Abstand zu $last genau '
          'so groß wie der von $a auf $c?',
    ],
    anchors: [
      'gleich viele Schritte ${m[1]}',
      '$a – $c',
      'nach $last',
    ],
    model: SequenceModel([...shown, '?'],
        gapIndex: shown.length, connector: '–'),
  );
}

// ─── Drei Regeln für eine Zahl ───────────────────────────────────────

final _rulesPrompt = RegExp(
    r'größer als (\d+), kleiner als (\d+) und (gerade|ungerade|in der (\d)er-Reihe)\?$');

LumoTaskExplanation? _rules(WorldBuild b, String p) {
  final m = _rulesPrompt.firstMatch(p);
  if (m == null) return null;
  final lower = int.parse(m[1]!), upper = int.parse(m[2]!);
  final property = m[3]!;
  final table = m[4];
  final third = switch (property) {
    'gerade' =>
      'Für die dritte Regel schau auf die letzte Ziffer: Bei geraden Zahlen '
          'ist sie 0, 2, 4, 6 oder 8. Welche der übrigen Karten endet so?',
    'ungerade' =>
      'Für die dritte Regel schau auf die letzte Ziffer: Bei ungeraden '
          'Zahlen ist sie 1, 3, 5, 7 oder 9. Welche der übrigen Karten endet '
          'so?',
    'in der 5er-Reihe' =>
      'Für die dritte Regel schau auf die letzte Ziffer: Zahlen der '
          '5er-Reihe enden immer auf 0 oder 5. Welche der übrigen Karten '
          'endet so?',
    _ =>
      'Für die dritte Regel sag die ${table}er-Reihe laut weiter, über '
          '$lower hinaus, aber nicht bis $upper. Welche der übrigen Karten '
          'triffst du dabei genau?',
  };
  final inTable = property.startsWith('in');
  final isA = inTable ? '$property steht' : '$property ist';
  final ask = inTable ? 'Steht sie $property?' : 'Ist sie $property?';
  return b.make(
    way: ['Regel für Regel abhaken'],
    goal: [
      'Du suchst die Karte, die größer als $lower ist, kleiner als $upper '
          'ist und außerdem $isA.',
    ],
    s1: [
      '„Alle drei Regeln“ heißt: Die Zahl muss jede Regel schaffen. '
          '„Größer als $lower“ und „kleiner als $upper“ zusammen heißt: Sie '
          'liegt zwischen $lower und $upper. Die Grenzen selbst zählen nicht.',
    ],
    s2: [
      b.cards('Welche liegen wirklich zwischen $lower und $upper? Leg die '
          'anderen weg.'),
    ],
    s3: [third],
    check: [
      'Mach für deine Karte drei Häkchen: Ist sie größer als $lower? Ist '
          'sie kleiner als $upper? $ask Erst mit drei Häkchen passt sie.',
    ],
    anchors: ['größer als $lower', 'kleiner als $upper', property],
    model: NumberLineModel(
      from: lower > 2 ? lower - 2 : 0,
      to: upper + 2,
      step: 1,
      marks: [lower, upper],
    ),
  );
}

// ─── Reihenfolge ablesen ─────────────────────────────────────────────

final _rowPrompt = RegExp(
    r'^Von links nach rechts stehen (.+?), (.+?) und (.+?)\. Wer steht (.+)\?$');

LumoTaskExplanation? _row(WorldBuild b, String p) {
  final m = _rowPrompt.firstMatch(p);
  if (m == null) return null;
  final order = [m[1]!, m[2]!, m[3]!];
  final asked = m[4]!;
  final list = '„${order[0]}, ${order[1]} und ${order[2]}“';
  final third = switch (asked) {
    'ganz links' =>
      'Lies die Aufzählung $list. Links ist der Anfang der Zeile. Welchen '
          'Namen liest du also zuerst?',
    'ganz rechts' =>
      'Lies die Aufzählung $list. Rechts ist das Ende der Zeile. Welcher '
          'Name steht zuletzt, nach dem Wort „und“?',
    _ =>
      'In der Mitte steht, wer links und rechts einen Nachbarn hat. Welcher '
          'Name hat in $list einen Namen davor und einen dahinter?',
  };
  return b.make(
    way: ['Namen wie im Satz aufstellen'],
    goal: ['Du suchst den Namen, der in der Reihe „$asked“ steht.'],
    s1: [
      '„Von links nach rechts“ heißt: Die Namen stehen im Satz in derselben '
          'Ordnung wie die Freunde in der Reihe. Links ist dort, wo du beim '
          'Lesen anfängst.',
    ],
    s2: [
      'Leg drei Finger nebeneinander auf den Tisch: einen für ${order[0]}, '
          'einen für ${order[1]}, einen für ${order[2]}, genau in dieser '
          'Ordnung. Welcher Finger liegt „$asked“?',
    ],
    s3: [third],
    check: [
      'Schreib die Namen nebeneinander auf, so wie sie im Satz stehen. '
          'Tippe auf die Stelle „$asked“. Steht dort deine Karte?',
    ],
    anchors: ['Von links nach rechts', asked],
    model: SequenceModel(order, connector: '–'),
  );
}

// ─── Schlussfolgern aus Angaben ──────────────────────────────────────

final _deducePrompt = RegExp(
    r'^(Drei|Vier) Freunde stehen nebeneinander\. (.+) Wer steht (.+)\?$');
final _clueEnd = RegExp(r'(?<=\.)\s+');

LumoTaskExplanation? _deduce(WorldBuild b, String p) {
  final m = _deducePrompt.firstMatch(p);
  if (m == null) return null;
  final t = b.t;
  final four = m[1] == 'Vier';
  final clues =
      m[2]!.split(_clueEnd).map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  final asked = m[3]!;
  if (clues.isEmpty) return null;
  final names = [...t.choices]..sort();
  final nameList = Ex.und(names);
  final edge = clues.where((c) => c.contains('nicht am Rand')).toList();
  final sided = clues.where((c) => !c.contains('nicht am Rand')).toList();
  // Zuerst eine Angabe mit zwei Namen erklären: Sie verrät allein nichts.
  final first = sided.isNotEmpty ? sided.first : clues.first;
  String bare(String c) => c.endsWith('.') ? c.substring(0, c.length - 1) : c;
  final place = const ['erste', 'zweite', 'dritte'][clues.indexOf(first) % 3];
  final others = [
    for (final c in clues)
      if (c != first) '„${bare(c)}“',
  ];
  final rest = others.isEmpty
      ? 'jede Angabe stimmt'
      : others.length == 1
          ? 'auch die Angabe ${others.single} stimmt'
          : 'auch ${Ex.und(others)} stimmen';
  final meaning = first.contains('links von')
      ? 'Wer „links von“ jemandem steht, steht weiter links in der Reihe. '
          'Es muss nicht der direkte Nachbar sein.'
      : first.contains('rechts von')
          ? 'Wer „rechts von“ jemandem steht, steht weiter rechts in der '
              'Reihe. Es muss nicht der direkte Nachbar sein.'
          : 'Am Rand stehen nur der Erste und der Letzte der Reihe.';
  final third = edge.isNotEmpty
      ? 'Bei drei Freunden gibt es nur einen Platz, der nicht am Rand ist. '
          'Leg diesen Zettel zuerst hin. Die andere Angabe sagt dir, wer '
          'links und wer rechts davon steht. Wer landet „$asked“?'
      : four
          ? 'Zwei Namen kommen nur in einer einzigen Angabe vor: Sie stehen '
              'an den Rändern. Finde heraus, wer von beiden links steht. Bau '
              'von dort die Reihe. Wer landet „$asked“?'
          : 'Ein Name kommt in beiden Angaben vor. Diese Person verbindet '
              'die zwei anderen. Leg ihren Zettel zuerst hin, die anderen '
              'links und rechts dazu. Wer landet „$asked“?';
  return b.make(
    way: ['Angaben einzeln ordnen'],
    goal: [
      'Du suchst, wer von ${four ? 'den vier' : 'den drei'} Freunden '
          '„$asked“ steht.',
    ],
    s1: [
      'Lies die $place Angabe ganz genau: „${bare(first)}“. $meaning',
      'Lies jede Angabe einzeln und ganz genau. $meaning',
    ],
    s2: [
      'Schreib jeden Namen auf einen Zettel: $nameList. Leg die Zettel '
          'nebeneinander und schieb sie, bis $rest.',
      'Schreib jeden Namen auf einen Zettel: $nameList. Leg die Zettel '
          'nebeneinander und schieb sie, bis jede Angabe stimmt.',
    ],
    s3: [third],
    check: [
      'Lies jede Angabe noch einmal und schau dabei auf deine Zettelreihe. '
          'Stimmt jede einzelne? Erst dann lies ab, wer „$asked“ steht.',
    ],
    anchors: [...clues.take(3), asked],
    model: SentenceModel(p, focus: clues, question: 'Wer steht $asked?'),
  );
}

// ─── Was passt nicht dazu? ───────────────────────────────────────────

/// Beschreibung der Gruppe, ohne ihren Namen und ohne eines der Dinge.
const _groupClues = <String, String>{
  'Obst': 'Drei der Dinge sind süße Früchte, die man gern roh nascht.',
  'Gemüse':
      'Drei der Dinge wachsen im Beet und landen oft in Suppe oder Salat.',
  'Tiere im Wald':
      'Drei der Dinge können laufen, klettern oder fliegen und sind '
          'zwischen Bäumen zu Hause.',
  'Fahrzeuge':
      'Mit drei der Dinge kommst du von einem Ort zum anderen: Sie rollen '
          'auf Rädern.',
  'Musikinstrumente': 'Mit drei der Dinge kann man Töne und Lieder machen.',
  'Kleidungsstücke': 'Drei der Dinge kannst du anziehen.',
  'Möbelstücke':
      'Drei der Dinge stehen in fast jeder Wohnung. Man braucht sie zum '
          'Sitzen, Essen, Schlafen oder Aufräumen.',
  'Farben':
      'Drei der Wörter findest du im Malkasten: Sie sagen, wie etwas '
          'aussieht.',
  'Wetter':
      'Drei der Dinge kommen aus der Luft oder vom Himmel. Im Fernsehen '
          'wird für morgen angesagt, ob sie kommen.',
  'Schulsachen':
      'Drei der Dinge stecken in deiner Schultasche oder im Federpennal.',
};

final _oddPrompt = RegExp(r'Was passt nicht dazu\?\s*(.+)$');

LumoTaskExplanation? _oddOne(WorldBuild b, String p) {
  final m = _oddPrompt.firstMatch(p);
  if (m == null) return null;
  final t = b.t;
  final things = m[1]!.split(',').map((s) => s.trim()).toList();
  if (things.length < 3) return null;
  String? clue;
  for (final category in adventureCategories) {
    final members = category[1].split('|');
    if (things.where(members.contains).length >= things.length - 1) {
      clue = _groupClues[category[0]];
      break;
    }
  }
  const ask = 'Wo findest du jedes Ding, und wozu brauchst du es?';
  return b.make(
    way: ['Den Oberbegriff für drei finden'],
    goal: [
      'Du suchst das eine Ding, das nicht zu den anderen passt: '
          '${Ex.oder(things)}.',
    ],
    s1: [
      '„Passt nicht dazu“ heißt: Bei ${Ex.und(things)} haben drei Dinge '
          'etwas Gemeinsames. Eines gehört woanders hin.',
    ],
    s2: [b.cards(ask)],
    s3: [
      if (clue != null) '$clue Für welches Ding stimmt das nicht?',
      'Such ein Wort, das auf drei der Dinge passt, einen Oberbegriff. Fang '
          'an mit „${things[0]}“ und „${things[1]}“: Haben sie etwas '
          'gemeinsam? Nimm dann „${things[2]}“ dazu.',
    ],
    check: [
      'Sag deinen Oberbegriff laut. Passt er wirklich auf alle drei anderen '
          'Dinge, aber nicht auf deine Karte?',
    ],
    anchors: ['Was passt nicht dazu?', 'vier Dinge'],
    model: CardsModel('Oberbegriff für drei?', t.choices, note: ask),
  );
}

// ─── Geheimcode ──────────────────────────────────────────────────────

final _codePrompt = RegExp(r'Welches Wort heißt ((?:\d+-)*\d+)\?$');
const _ordinals = <String>[
  'ersten', 'zweiten', 'dritten', 'vierten', 'fünften', 'sechsten',
  'siebten', 'achten', 'neunten', 'zehnten',
];

LumoTaskExplanation? _code(WorldBuild b, String p) {
  final m = _codePrompt.firstMatch(p);
  if (m == null) return null;
  final t = b.t;
  final code = m[1]!;
  final numbers = code.split('-');
  final shifted = p.contains('A = 2');
  final start = shifted ? 2 : 1;
  final count = numbers.length;
  final letters = Ex.count(count, 'Buchstabe', 'Buchstaben');
  final sameLength =
      t.choices.where((c) => c.trim().length == count).toList();
  // Erste Stelle, an der sich die gleich langen Karten unterscheiden.
  var differs = 0;
  if (sameLength.length > 1) {
    for (var i = 0; i < count; i++) {
      if (sameLength.map((c) => c.trim()[i]).toSet().length > 1) {
        differs = i;
        break;
      }
    }
  }
  final place = differs < _ordinals.length ? _ordinals[differs] : 'nächsten';
  final helpers = shifted
      ? 'E = 6, J = 11, O = 16, T = 21'
      : 'E = 5, J = 10, O = 15, T = 20';
  final rule = shifted
      ? '„A = 2“ heißt: Jeder Buchstabe bekommt eine Zahl, die um 1 größer '
          'ist als sein Platz im Alphabet.'
      : '„A = 1“ heißt: Jeder Buchstabe bekommt die Zahl seines Platzes im '
          'Alphabet.';
  final ask = sameLength.length == t.choices.length
      ? 'An welcher Stelle unterscheiden sich die Wörter?'
      : 'Welche haben genau $letters?';
  return b.make(
    way: ['Zahl für Zahl ins Abc übersetzen'],
    goal: ['Du suchst das Wort, das hinter den Zahlen $code steckt.'],
    s1: [
      '$rule In $code stehen ${Ex.count(count, 'Zahl', 'Zahlen')}. Das '
          'Wort hat also $letters.',
    ],
    s2: [b.cards(ask)],
    s3: [
      sameLength.length > 1
          ? 'Fang mit der $place Zahl an, der ${numbers[differs]}: Dort '
              'unterscheiden sich die Karten. Zähl im Abc ab A = $start '
              'mit. Merkhilfe: $helpers.'
          : 'Fang mit der ersten Zahl an, der ${numbers.first}: Zähl im Abc '
              'ab A = $start mit. Merkhilfe: $helpers. Mach dann mit der '
              'nächsten Zahl weiter.',
    ],
    check: [
      'Verschlüssle deine Karte selbst: Schreib unter jeden Buchstaben '
          'seine Zahl. Kommt genau $code heraus?',
    ],
    anchors: ['A = $start', code, 'Geheimbotschaft'],
    model: SequenceModel(numbers, connector: '-'),
  );
}

// ─── Unbekannte Aufgabenform ─────────────────────────────────────────

LumoTaskExplanation _fallback(WorldBuild b, String p) {
  final t = b.t;
  final question = questionOf(p);
  const ask = 'Welche Karte erfüllt jede Angabe der Aufgabe?';
  return b.make(
    way: ['Angabe für Angabe prüfen'],
    goal: ['Du suchst die Karte, die zu dieser Frage passt: „$question“'],
    s1: [
      'Lies die Aufgabe Satz für Satz. Unterstreiche jede Angabe, die eine '
          'Regel oder eine Ordnung nennt.',
    ],
    s2: [b.cards(ask)],
    s3: [
      'Zeichne die Angaben auf: Namen, Formen oder Zahlen nebeneinander. '
          'Im Bild siehst du oft sofort, was fehlt oder nicht dazugehört.',
    ],
    check: [
      'Geh mit deiner Karte jede Angabe der Aufgabe noch einmal durch. '
          'Stimmt wirklich jede?',
    ],
    anchors: [question],
    model: CardsModel(Ex.label(t.unit), t.choices, note: ask),
  );
}
