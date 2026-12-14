import '../adventure/adventure_word_data.dart';
import 'explain_german_kit.dart';
import 'explain_text.dart';
import 'lumo_explain_model.dart';

/// Deutsch, Wortebene: Laute, Reime, Silben, Artikel, Gegenteile,
/// Wortfamilien, Mehrzahl, Verkleinerung, Oberbegriffe, Synonyme,
/// Zusammensetzungen und Steigerung.
LumoTaskExplanation? explainGermanWords(ExplainInput t) {
  final p = t.prompt.trim();
  RegExpMatch? m;
  m = RegExp(r'^Welche[r]? Buchstaben? pass(?:t|en) zum Laut „([^“]+)“\?$')
      .firstMatch(p);
  if (m != null) return _letterSound(t, m[1]!);
  m = RegExp(r'^Was reimt sich auf (.+)\?$').firstMatch(p);
  if (m != null) return _rhyme(t, m[1]!.trim());
  m = RegExp(r'^Mit welchem Laut (beginnt|endet) (.+)\?$').firstMatch(p);
  if (m != null) {
    return m[1] == 'beginnt'
        ? _firstSound(t, m[2]!.trim())
        : _lastSound(t, m[2]!.trim());
  }
  m = RegExp(r'^Welches Wort passt zum Bild: (.+)\?$').firstMatch(p);
  if (m != null) return explainPictureWord(t, m[1]!.trim());
  m = RegExp(r'^(?:Klatsch mit Lumo! )?Wie viele Silben hat (?:das Wort )?(.+)\?$')
      .firstMatch(p);
  if (m != null) return _syllableCount(t, m[1]!.trim());
  m = RegExp(r'^Silbenrätsel: (.+)\. Welche Silbe fehlt im Wort (.+)\?$')
      .firstMatch(p);
  if (m != null) return _syllableGap(t, m[1]!.trim(), m[2]!.trim());
  m = RegExp(r'^Welcher Artikel passt zu (.+)\?$').firstMatch(p);
  if (m != null) return _article(t, m[1]!.trim(), term: 'Artikel');
  m = RegExp(r'sagt: „(Schau, ___ (.+)!)“ Welcher Begleiter gehört in die '
          r'Lücke\?$')
      .firstMatch(p);
  if (m != null) {
    return _article(t, m[2]!.trim(), term: 'Begleiter', frame: m[1]!);
  }
  m = RegExp(r'^Lumo baut ein langes Wort: (.+)\. Welcher Begleiter passt zu '
          r'(.+)\?$')
      .firstMatch(p);
  if (m != null) {
    return _article(t, m[2]!.trim(), term: 'Begleiter', compound: true);
  }
  m = RegExp(r'^Aus welchen zwei Wörtern ist (.+) zusammengesetzt\?$')
      .firstMatch(p);
  if (m != null) return _compoundParts(t, m[1]!.trim());
  m = RegExp(r'^Was ist das Gegenteil von (.+)\?$').firstMatch(p);
  if (m != null) return _opposite(t, m[1]!.trim());
  m = RegExp(r'^(.+)\nWelches Wort ist das Gegenteil von „(.+)“\?$',
          dotAll: true)
      .firstMatch(p);
  if (m != null) return _opposite(t, m[2]!.trim(), story: m[1]!.trim());
  m = RegExp(r'^Welche Wörter gehören zur Wortfamilie „(.+)“\?$').firstMatch(p);
  if (m != null) return _wordFamily(t, m[1]!.trim());
  m = RegExp(r'^Wie heißt die Mehrzahl von „(\S+) (.+)“\?$').firstMatch(p);
  if (m != null) return _plural(t, m[1]!, m[2]!.trim());
  m = RegExp(r'^Was ist die Verkleinerungsform von (.+)\?$').firstMatch(p);
  if (m != null) return _diminutive(t, m[1]!.trim());
  m = RegExp(r'^Was ist der Oberbegriff für (.+)\?$').firstMatch(p);
  if (m != null) return _category(t, m[1]!.trim());
  m = RegExp(r'^Welches Wort hat eine ähnliche Bedeutung wie „(.+)“\?$')
      .firstMatch(p);
  if (m != null) return _synonym(t, m[1]!.trim());
  m = RegExp(r'^Was bedeutet „(.+)“\?$').firstMatch(p);
  if (m != null) return _compoundMeaning(t, m[1]!.trim());
  m = RegExp(r'^Welche beiden Steigerungsformen gehören zu „(.+)“\?$')
      .firstMatch(p);
  if (m != null) return _comparison(t, m[1]!.trim());
  return null;
}

// ─── Buchstaben und Laute ──────────────────────────────────────────────

/// Was der Mund beim Laut macht.
const _mouth = <String, String>{
  'M': 'Die Lippen bleiben zu, und es brummt.',
  'S': 'Die Zähne sind fast zu, und es zischt wie eine Schlange.',
  'Sch': 'Die Lippen gehen rund nach vorne, und es rauscht wie der Wind.',
  'F': 'Die oberen Zähne liegen auf der Unterlippe, und Luft strömt heraus.',
  'R': 'Es rollt oder kratzt hinten im Hals.',
  'A': 'Der Mund geht weit auf.',
  'L': 'Die Zungenspitze tippt oben hinter die Zähne.',
  'N': 'Die Zunge liegt oben am Gaumen, und es summt in der Nase.',
  'W': 'Die oberen Zähne liegen auf der Unterlippe, und es summt.',
  'E': 'Der Mund ist breit wie bei einem Lächeln.',
  'I': 'Der Mund ist ganz breit, die Zähne sind fast zu.',
  'O': 'Die Lippen formen einen runden Kreis.',
  'U': 'Die Lippen sind eng und spitz wie beim Pusten.',
  'J': 'Die Zunge drückt sich hinten nach oben, und es summt.',
  'Au': 'Der Mund geht erst weit auf und wird dann rund.',
  'Ei': 'Der Mund geht erst weit auf und wird dann breit.',
};

/// Rätsel für ein Wort, das mit dem Laut beginnt, ohne es zu nennen.
const _riddle = <String, String>{
  'M': 'ein kleines graues Tier, das gern Käse frisst',
  'S': 'das, was am Tag am Himmel scheint und wärmt',
  'Sch': 'das Haus, in dem Kinder lesen und rechnen lernen',
  'F': 'ein Tier mit Flossen, das im Wasser schwimmt',
  'R': 'eine Blume mit Dornen, die gut duftet',
  'A': 'ein rundes Obst, das am Baum wächst',
  'L': 'das Ding, das im Zimmer Licht macht',
  'N': 'das, womit ein Mensch riecht',
  'W': 'das Weiße am Himmel, aus dem Regen fällt',
  'E': 'ein Vogel am Teich, der schnattert',
  'I': 'ein kleines Tier mit vielen Stacheln',
  'O': 'die Mama von einer Mama',
  'U': 'das, was tickt und die Zeit zeigt',
  'J': 'das, was man anzieht, wenn es draußen frisch wird',
  'Au': 'etwas mit vier Rädern, das auf der Straße fährt',
  'Ei': 'das Süße in der Tüte, das man im Sommer schleckt',
};

LumoTaskExplanation _letterSound(ExplainInput t, String sound) {
  final a = t.answer.trim();
  final many = a.length > 1;
  final cards = Gk.cardsPlain(t);
  final mouth = _mouth[a];
  final riddle = _riddle[a];
  return Gk.build(
    t,
    way: 'Laut sprechen und vergleichen',
    goal: many
        ? 'Du suchst die Buchstaben, die zusammen wie der Laut „$sound“ '
            'klingen.'
        : 'Du suchst den Buchstaben, der wie der Laut „$sound“ klingt.',
    s1: 'Sprich den Laut „$sound“ und zieh ihn ganz lang. '
        '${mouth ?? 'Spür, was dein Mund dabei macht.'} Spürst du das?',
    s2: 'Sag jetzt jede Karte so, wie sie klingt – nicht mit ihrem Namen aus '
        'dem Abc: $cards. Welche Karte klingt wie „$sound“?',
    s3: riddle != null
        ? 'Mit dem Laut „$sound“ beginnt auch ein Wort, das du kennst: '
            '$riddle. Sprich dieses Wort langsam. Welche Karte steht an '
            'seinem Anfang?'
        : 'Denk an ein Wort, das mit dem Laut „$sound“ beginnt. Stell es dir '
            'geschrieben vor. Welche Karte steht an seinem Anfang?',
    check: 'Sprich den Laut deiner Karte und zieh ihn lang. Klingt er genau '
        'wie „$sound“?',
    anchors: ['Laut „$sound“', Gk.cardsLabel(t)],
    model: CardsModel('„$sound“', t.choices, note: 'Wie klingt jede Karte?'),
  );
}

const _startWords = <String, List<String>>{
  'A': ['Affe', 'Ampel', 'Apfel'],
  'B': ['Buch', 'Birne', 'Ball'],
  'D': ['Dose', 'Dach'],
  'E': ['Esel', 'Elefant', 'Ente'],
  'F': ['Fisch', 'Feder', 'Fuchs'],
  'G': ['Gabel', 'Gans', 'Gras'],
  'H': ['Hose', 'Hut', 'Haus'],
  'I': ['Insel', 'Indianer', 'Igel'],
  'J': ['Jacke', 'Junge'],
  'K': ['Kerze', 'Korb', 'Katze'],
  'L': ['Löwe', 'Löffel', 'Lampe'],
  'M': ['Milch', 'Messer', 'Maus'],
  'N': ['Nase', 'Nuss'],
  'O': ['Ofen', 'Obst', 'Oma'],
  'P': ['Puppe', 'Pilz', 'Papa'],
  'R': ['Regen', 'Ring', 'Rose'],
  'S': ['Sofa', 'Salat', 'Sonne'],
  'T': ['Tiger', 'Tür', 'Tisch'],
  'U': ['Uhr', 'Uhu'],
  'V': ['Vogel', 'Vater'],
  'W': ['Wind', 'Wurm', 'Wolke'],
  'Z': ['Zug', 'Zahn'],
  'Au': ['Aufzug', 'Auge', 'Auto'],
  'Ei': ['Eimer', 'Eis'],
  'Eu': ['Eule', 'Euro'],
  'Sch': ['Schuh', 'Schere', 'Schule'],
  'St': ['Stern', 'Stift'],
  'Sp': ['Spinne', 'Spiegel'],
  'Pf': ['Pferd', 'Pfanne'],
};

const _endWords = <String, List<String>>{
  'L': ['Stuhl', 'Esel', 'Ball'],
  'M': ['Film', 'Arm', 'Baum'],
  'T': ['Hut', 'Brot', 'Bett'],
  'Ch': ['Dach', 'Loch', 'Buch'],
  'S': ['Glas', 'Eis', 'Haus'],
  'N': ['Zahn', 'Mann', 'Regen'],
  'F': ['Hof', 'Brief', 'Schaf'],
  'U': ['Kuh', 'Uhu', 'Schuh'],
  'Sch': ['Fisch', 'Frosch', 'Tisch'],
  'K': ['Rock', 'Sack'],
  'R': ['Tür', 'Ohr'],
  'E': ['Hase', 'Rose', 'Lampe'],
  'A': ['Oma', 'Sofa', 'Mama'],
  'O': ['Kino', 'Zoo', 'Auto'],
  'I': ['Taxi', 'Mami'],
  'Z': ['Herz', 'Pilz'],
};

List<String> _two(List<String>? pool, String not) => [
      for (final w in pool ?? const <String>[])
        if (w.toLowerCase() != not.toLowerCase()) w,
    ].take(2).toList();

LumoTaskExplanation _firstSound(ExplainInput t, String word) {
  final a = t.answer.trim();
  final n = word.toLowerCase().startsWith(a.toLowerCase()) ? a.length : 1;
  final rest = '…${word.substring(n)}';
  final cards = Gk.cardsPlain(t);
  final like = _two(_startWords[a], word);
  return Gk.build(
    t,
    way: 'Wortanfang abhören',
    goal: 'Du suchst den Laut, den du ganz am Anfang von „$word“ hörst.',
    s1: 'Sprich „$word“ ganz langsam, wie in Zeitlupe. Was macht dein Mund '
        'als Allererstes, noch bevor „$rest“ kommt?',
    s2: 'Sag jede Karte als Laut und häng gleich „$rest“ an: $cards. Bei '
        'welchem Laut entsteht wieder „$word“?',
    s3: like.length == 2
        ? '„$word“ beginnt genauso wie „${like[0]}“ und „${like[1]}“. Sprich '
            'alle drei Wörter langsam. Welchen Laut hörst du jedes Mal ganz '
            'vorne?'
        : 'Flüstere nur den Anfang von „$word“ und hör sofort wieder auf, '
            'noch bevor „$rest“ kommt. Genau diesen Laut suchst du auf den '
            'Karten.',
    check: 'Sag deinen Laut und sprich sofort „$rest“ dazu. Hörst du wieder '
        'das ganze Wort „$word“?',
    anchors: [word, 'Laut am Anfang'],
    model: WordModel(
      '_${word.substring(n)}',
      marks: const [WordMark(0, 1, WordRole.gap)],
      chips: t.choices,
      caption: 'Erster Laut?',
    ),
  );
}

LumoTaskExplanation _lastSound(ExplainInput t, String word) {
  final a = t.answer.trim();
  final n = word.toLowerCase().endsWith(a.toLowerCase()) ? a.length : 1;
  final stem = word.substring(0, word.length - n);
  final cards = Gk.cardsPlain(t);
  final like = _two(_endWords[a], word);
  return Gk.build(
    t,
    way: 'Wortende abhören',
    goal: 'Du suchst den Laut, den du ganz am Ende von „$word“ hörst.',
    s1: 'Sprich „$word“ ganz langsam und halte den Schluss fest. Bei welchem '
        'Laut bleibt dein Mund stehen?',
    s2: 'Sag „$stem…“ und häng jede Karte als Laut an: $cards. Bei welchem '
        'Laut entsteht wieder „$word“?',
    s3: like.length == 2
        ? '„$word“ hört genauso auf wie „${like[0]}“ und „${like[1]}“. '
            'Sprich alle drei Wörter. Welchen Laut hörst du jedes Mal ganz '
            'am Schluss?'
        : 'Sprich „$word“ und zieh den Schluss lang wie ein Echo. Der Laut, '
            'der dabei übrig bleibt, steht auf einer Karte.',
    check: 'Sprich „$word“ noch einmal und zieh den letzten Laut lang. Ist '
        'es der Laut auf deiner Karte?',
    anchors: [word, 'Laut am Ende'],
    model: WordModel(
      '${stem}_',
      marks: [WordMark(stem.length, stem.length + 1, WordRole.gap)],
      chips: t.choices,
      caption: 'Letzter Laut?',
    ),
  );
}

// ─── Reime ─────────────────────────────────────────────────────────────

LumoTaskExplanation _rhyme(ExplainInput t, String word) {
  final a = t.answer.trim().toLowerCase(), w = word.toLowerCase();
  var k = 0;
  while (k < a.length &&
      k < w.length &&
      a[a.length - 1 - k] == w[w.length - 1 - k]) {
    k++;
  }
  var tail = w.substring(w.length - k);
  final vowel = tail.split('').indexWhere(Gk.isVowel);
  tail = vowel < 0 ? '' : tail.substring(vowel);
  if (tail.length < 2 || tail == w || tail == a) tail = '';
  final cards = Gk.cardsPlain(t);
  return Gk.build(
    t,
    way: 'Auf das Wortende hören',
    goal: 'Du suchst das Wort, das sich auf „$word“ reimt. Es klingt am '
        'Ende gleich.',
    s1: 'Sprich „$word“ und hör nur auf den Schluss. Bei einem Reim ist der '
        'Anfang egal – das Ende muss gleich klingen.',
    s2: 'Sag „$word“ und gleich danach jede Karte: $cards. Bei welchem Paar '
        'klingt das Ende wie ein Echo?',
    s3: tail.isNotEmpty
        ? '„$word“ hört mit „-$tail“ auf. Such die Karte, die genauso '
            'aufhört. Nur die Buchstaben davor sind anders.'
        : 'Hör bei „$word“ nur auf den Schluss – ab dem Selbstlaut, den du '
            'am stärksten betonst. Welche Karte endet mit genau diesem '
            'Klang, auch wenn sie anders geschrieben ist?',
    check: 'Sag beide Wörter hintereinander wie in einem Gedicht: „$word“ '
        'und deine Karte. Reimt es sich?',
    anchors: [word, 'reimt sich', Gk.cardsLabel(t)],
    model: WordModel(
      word,
      marks: [
        if (tail.isNotEmpty)
          WordMark(word.length - tail.length, word.length, WordRole.ending),
      ],
      chips: t.choices,
      caption: 'Klingt das Ende gleich?',
    ),
  );
}

// ─── Bild und Wort ─────────────────────────────────────────────────────

/// Wort zum Bild (Deutsch „Wort-Bild-Zuordnung“, Lesen „Bild und Wort“).
LumoTaskExplanation explainPictureWord(ExplainInput t, String picture) {
  final a = t.answer.trim();
  final cards = Gk.cardsPlain(t);
  final same = [
    for (final c in t.choices)
      if (c.isNotEmpty && a.isNotEmpty && c[0].toLowerCase() == a[0].toLowerCase())
        c,
  ];
  return Gk.build(
    t,
    way: 'Bild benennen, dann Wort lesen',
    goal: 'Du suchst das Wort, das zum Bild $picture passt: '
        '${Gk.cardsOder(t)}.',
    s1: 'Schau das Bild $picture genau an und sag laut, was du siehst. Mit '
        'welchem Laut beginnt dein Wort?',
    s2: 'Schau bei jeder Karte auf den ersten Buchstaben: $cards. Welcher '
        'Anfang passt zu deinem Wort für das Bild?',
    s3: same.length >= 2
        ? 'Die Karten ${Ex.und(same.map(Ex.q).toList())} beginnen gleich. '
            'Lies sie langsam bis zum letzten Buchstaben. Welche klingt '
            'genau wie dein Wort für das Bild $picture?'
        : 'Klatsche dein Wort für das Bild $picture in Silben. Lies dann '
            'die Karten $cards langsam mit dem Finger. Welche hat denselben '
            'Anfang und gleich viele Silben?',
    check: 'Lies deine Karte langsam, Buchstabe für Buchstabe. Klingt sie '
        'genau wie das, was das Bild $picture zeigt? Schau noch einmal '
        'genau hin.',
    anchors: ['Bild $picture', Gk.cardsLabel(t)],
    model: CardsModel(picture, t.choices, note: 'Was zeigt das Bild?'),
  );
}

// ─── Silben ────────────────────────────────────────────────────────────

LumoTaskExplanation _syllableCount(ExplainInput t, String word) {
  final count = int.tryParse(t.answer.trim());
  final byVowels = count != null && Gk.vowelGroups(word) == count;
  final pair = RegExp('au|ei|eu|äu|ie|ai|aa|ee|oo')
      .firstMatch(word.toLowerCase())?[0];
  final cards = Ex.und(t.choices);
  return Gk.build(
    t,
    way: 'Silben klatschen und zählen',
    goal: 'Du suchst, wie viele Silben „$word“ hat. So oft kannst du beim '
        'Sprechen klatschen.',
    s1: 'Sprich „$word“ langsam und klatsche bei jedem Stück einmal in die '
        'Hände. Zähl dabei leise mit.',
    s2: 'Leg die Hand unter dein Kinn und sprich „$word“ deutlich. Bei jeder '
        'Silbe geht dein Kinn einmal nach unten. Wie oft spürst du das?',
    s3: byVowels
        ? 'In jeder Silbe steckt ein Selbstlaut: a, e, i, o, u, ä, ö oder ü. '
            'Such die Selbstlaute in „$word“.'
            '${pair != null ? ' Achtung: „$pair“ steht nebeneinander und zählt nur einmal.' : ''} '
            'Wie viele findest du?'
        : 'Schwing bei jeder Silbe von „$word“ mit dem Arm einen Bogen in '
            'die Luft, so wie beim Silbenschwingen in der Schule. Wie viele '
            'Bögen werden es?',
    check: 'Klatsche „$word“ noch einmal und streck bei jedem Klatschen '
        'einen Finger aus. Vergleiche deine Finger mit den Karten $cards.',
    anchors: [word, 'Silben'],
    model: WordModel(word, chips: t.choices, caption: 'Klatschen und zählen'),
  );
}

LumoTaskExplanation _syllableGap(ExplainInput t, String row, String word) {
  final parts = [for (final s in row.split('–')) s.trim()];
  final gap = parts.indexOf('?');
  final before = gap > 0 ? parts.sublist(0, gap).join() : '';
  final after =
      gap >= 0 && gap < parts.length - 1 ? parts.sublist(gap + 1).join() : '';
  final where = gap <= 0
      ? 'Die fehlende Silbe steht ganz am Anfang. Was sprichst du, noch '
          'bevor „$after“ kommt?'
      : gap == parts.length - 1
          ? 'Die fehlende Silbe steht ganz am Ende. Was sprichst du, wenn '
              '„$before“ schon vorbei ist?'
          : 'Die fehlende Silbe steht in der Mitte. Was sprichst du genau '
              'zwischen „$before“ und „$after“?';
  final cover = [
    if (before.isNotEmpty) 'vorne „$before“',
    if (after.isNotEmpty) 'hinten „$after“',
  ].join(' und ');
  return Gk.build(
    t,
    neutral: true,
    way: 'Wort in Silben klatschen',
    goal: 'Du suchst die Silbe, die im Wort „$word“ fehlt. Sie gehört an '
        'die Stelle mit dem Fragezeichen.',
    s1: 'Sprich „$word“ langsam in Silben und klatsche dazu. Zeig bei jedem '
        'Klatschen auf ein Feld der Reihe: $row.',
    s2: where,
    s3: 'Deck im Wort „$word“ mit den Fingern zu, was schon in der Reihe '
        'steht: $cover. Die Buchstaben, die frei bleiben, bilden die '
        'fehlende Silbe.',
    check: 'Lies die Reihe mit deiner Silbe an der Stelle vom Fragezeichen '
        'laut vor. Hörst du genau das Wort „$word“?',
    anchors: [word, 'Silbenrätsel'],
    model: SequenceModel(parts, gapIndex: gap < 0 ? null : gap, connector: '–'),
  );
}

// ─── Artikel und Begleiter ─────────────────────────────────────────────

LumoTaskExplanation _article(
  ExplainInput t,
  String word, {
  required String term,
  String? frame,
  bool compound = false,
}) {
  final a = t.answer.trim().toLowerCase();
  final w = word.toLowerCase();
  const trio = '„der“, „die“ oder „das“';
  String? last;
  if (compound) {
    for (final c in adventureCompounds) {
      if (c.length >= 3 && c[2].endsWith(' $word')) {
        last = c[1].split(' ').last;
      }
    }
  }
  final s1 = frame != null
      ? 'Setz jede Karte in die Lücke und sprich laut: '
          '${Ex.oder([
              for (final c in t.choices) Ex.q(frame.replaceFirst('___', c))
            ])}. Was hast du schon oft so gehört?'
      : 'Sprich jede Karte mit dem Wort zusammen: '
          '${Ex.oder([for (final c in t.choices) Ex.q('$c $word')])}. Hör '
          'genau hin: Was hast du schon oft so gehört?';
  String s2, s3;
  if (compound) {
    s2 = 'Das lange Wort „$word“ besteht aus zwei Wörtern. Sprich es '
        'langsam: Welches Wort steht hinten? Probier dieses Wort allein mit '
        '$trio.';
    s3 = last != null
        ? 'Bei zusammengesetzten Wörtern bestimmt immer das letzte Wort den '
            'Begleiter. Hier ist es „$last“. Passt zu „$last“ $trio?'
        : 'Bei zusammengesetzten Wörtern bestimmt immer das letzte Wort den '
            'Begleiter. Such das letzte Wort in „$word“. Passt dazu $trio?';
  } else {
    s2 = 'Stell dir vor, du zeigst darauf und sagst: „Da ist er!“, „Da ist '
        'sie!“ oder „Da ist es!“ Was passt zu „$word“? „er“ gehört zu '
        '„der“, „sie“ zu „die“ und „es“ zu „das“.';
    if (w.endsWith('chen') || w.endsWith('lein')) {
      final ex = w == 'mädchen' ? 'Häuschen' : 'Mädchen';
      final end = w.endsWith('chen') ? '-chen' : '-lein';
      s3 = 'Alle Wörter mit „$end“ am Ende haben denselben $term – so wie '
          '„$ex“. Welcher ist es: $trio?';
    } else if (RegExp(r'(ung|heit|keit|schaft)$').hasMatch(w)) {
      final end = RegExp(r'(ung|heit|keit|schaft)$').firstMatch(w)![0]!;
      const ex = {
        'ung': ['Zeitung', 'Wohnung'],
        'heit': ['Gesundheit', 'Freiheit'],
        'keit': ['Sauberkeit', 'Müdigkeit'],
        'schaft': ['Freundschaft', 'Mannschaft'],
      };
      final e = _two([...ex[end]!, 'Übung'], word);
      s3 = 'Alle Wörter mit „-$end“ am Ende haben denselben $term – so wie '
          '„${e[0]}“ und „${e[1]}“. Welcher ist es: $trio?';
    } else if (a == 'die' && w.endsWith('e')) {
      final e = _two(const ['Blume', 'Tasche', 'Sonne'], word);
      s3 = 'Viele Wörter, die auf „-e“ enden, haben denselben $term wie '
          '„${e[0]}“ und „${e[1]}“. Probier aus, ob das auch bei „$word“ '
          'richtig klingt: $trio?';
    } else {
      s3 = 'Mach die Ein-Probe: Sagst du „ein $word“ oder „eine $word“? Zu '
          '„eine“ gehört immer „die“. Zu „ein“ gehört „der“ oder „das“.';
    }
  }
  return Gk.build(
    t,
    neutral: true,
    way: 'Mit dem Wort zusammen sprechen',
    goal: frame != null
        ? 'Du suchst den $term für die Lücke in „$frame“: $trio.'
        : 'Du suchst den $term, der zu „$word“ gehört: $trio.',
    s1: s1,
    s2: s2,
    s3: s3,
    check: 'Sag einen ganzen Satz mit deiner Karte: „… $word ist da.“ Klingt '
        'er richtig? Vergleiche noch einmal „der“, „die“ und „das“.',
    anchors: [word, term, if (frame != null) frame],
    model: WordModel(
      '___ $word',
      marks: const [WordMark(0, 3, WordRole.gap)],
      chips: t.choices,
      caption: 'er, sie oder es?',
    ),
  );
}

// ─── Zusammengesetzte Wörter ───────────────────────────────────────────

LumoTaskExplanation _compoundParts(ExplainInput t, String word) {
  List<String> split(String c) => [for (final s in c.split('+')) s.trim()];
  final answer = split(t.answer);
  final second = answer.length == 2 ? answer[1] : '';
  final first = answer.isNotEmpty ? answer[0] : '';
  final firsts = [
    for (final c in t.choices)
      if (split(c).isNotEmpty) split(c).first,
  ];
  final literal = word.toLowerCase().startsWith(first.toLowerCase());
  final tail = second.isEmpty ||
          !word.toLowerCase().endsWith(second.toLowerCase())
      ? ''
      : word.substring(word.length - second.length);
  return Gk.build(
    t,
    way: 'Langes Wort zerlegen',
    goal: 'Du suchst die zwei Wörter, aus denen „$word“ zusammengesetzt '
        'ist.',
    s1: 'Sprich „$word“ langsam. Hörst du, wo das erste Wort aufhört und '
        'das zweite anfängt? Mach dort eine kleine Pause.',
    s2: tail.isNotEmpty
        ? 'Alle Karten enden mit „$second“. Dieses Wort steckt hinten in '
            '„$word“. Deck „$tail“ mit dem Finger zu. Was bleibt vorne '
            'stehen?'
        : 'Such in „$word“ zuerst das hintere Wort. Deck es mit dem Finger '
            'zu. Was bleibt vorne stehen?',
    s3: 'Lies jetzt nur die ersten Wörter der Karten: ${firsts.join(', ')}. '
        'Welches davon findest du am Anfang von „$word“ wieder?'
        '${literal ? '' : ' Ein Buchstabe am Ende kann beim Zusammensetzen wegfallen.'}',
    check: 'Sprich die zwei Wörter deiner Karte schnell hintereinander. '
        'Entsteht dabei „$word“?',
    anchors: [word, 'zusammengesetzt'],
    model: WordModel(
      word,
      marks: [
        if (tail.isNotEmpty)
          WordMark(word.length - tail.length, word.length, WordRole.ending),
      ],
      chips: t.choices,
      caption: second.isEmpty ? 'Wo ist die Nahtstelle?' : '? + $second',
    ),
  );
}

LumoTaskExplanation _compoundMeaning(ExplainInput t, String word) {
  final w = word.toLowerCase();
  final nouns = [
    for (final m in RegExp('[A-ZÄÖÜ][a-zäöüß]+').allMatches(t.answer)) m[0]!,
  ];
  String? ground;
  var literal = false;
  for (final n in nouns) {
    if (w.endsWith(n.toLowerCase()) && n.length < w.length) {
      ground = n;
      literal = true;
    }
  }
  if (ground == null) {
    for (final n in nouns) {
      if (n.length >= 4 && w.startsWith(n.toLowerCase()) && n.length < w.length) {
        ground = Ex.cap(w.substring(n.length));
      }
    }
  }
  final cut = ground == null ? 0 : word.length - ground.length;
  var first = ground == null ? '' : word.substring(0, cut);
  // Fugenlaute weglassen: „Verkehrs“ → „Verkehr“, „Sonnen“ → „Sonne“.
  final known = <String>{
    for (final c in t.choices)
      for (final m in RegExp('[A-ZÄÖÜ][a-zäöüß]+').allMatches(c)) m[0]!,
  };
  for (final k in known) {
    final same = k.length >= 4 &&
        first.length >= 4 &&
        k.substring(0, 4).toLowerCase() == first.substring(0, 4).toLowerCase();
    if (same && (k.length - first.length).abs() <= 2 && k.length <= first.length) {
      first = k;
    }
  }
  return Gk.build(
    t,
    way: 'Wort zerlegen und deuten',
    goal: 'Du suchst die Erklärung, die zum zusammengesetzten Wort „$word“ '
        'passt.',
    s1: 'Zerleg „$word“ in zwei Wörter. Sprich es langsam: Wo hörst du die '
        'Nahtstelle zwischen dem ersten und dem zweiten Wort?',
    s2: ground == null
        ? 'Das hintere Wort sagt meistens, was es ist. Das vordere Wort '
            'beschreibt es genauer. Welche zwei Wörter stecken in „$word“?'
        : literal
            ? 'Das letzte Wort sagt, was es ist. In „$word“ steht hinten '
                '„$ground“. Auf welchen Karten geht es wirklich um „$ground“ '
                '– und auf welchen um etwas anderes?'
            : 'In „$word“ stecken „$first“ und „$ground“. Hier darfst du es '
                'nicht ganz wörtlich nehmen. Überleg: Was hat das Ding mit '
                'beiden Wörtern zu tun?',
    s3: ground == null
        ? 'Lies jede Karte und frag: Kommen beide Teile von „$word“ darin '
            'sinnvoll vor? Eine Karte verdreht die Teile, eine andere passt '
            'gar nicht.'
        : 'Vorne steckt „$first“. Dieser Teil beschreibt es genauer: wofür '
            'es ist, woraus es ist oder wo es ist. Welche Karte verbindet '
            '„$first“ und „$ground“ sinnvoll?',
    check: 'Stell dir vor, was „$word“ ist, und lies deine Karte. Beschreibt '
        'sie genau das, was du im Kopf siehst?',
    anchors: [word, if (ground != null) '$first + $ground'],
    model: WordModel(
      word,
      marks: [
        if (ground != null) ...[
          WordMark(0, cut, WordRole.stem),
          WordMark(cut, word.length, WordRole.ending),
        ],
      ],
      caption: 'vorne: genauer · hinten: was es ist',
    ),
  );
}

// ─── Gegenteile ────────────────────────────────────────────────────────

/// Worüber das Wort etwas sagt (im Wen-Fall) und ein Beispiel dafür.
const _dimension = <String, List<String>>{
  'alt': ['das Alter', 'ein zerrissener Schuh'],
  'neu': ['das Alter', 'ein Spielzeug frisch aus der Schachtel'],
  'jung': ['das Alter', 'ein Küken'],
  'breit': ['die Breite', 'ein Fluss'],
  'schmal': ['die Breite', 'ein Pfad im Wald'],
  'fröhlich': ['ein Gefühl', 'ein Kind am Geburtstag'],
  'traurig': ['ein Gefühl', 'ein Kind, das weint'],
  'früh': ['die Tageszeit', 'der Morgen'],
  'spät': ['die Tageszeit', 'die Nacht'],
  'groß': ['die Größe', 'ein Elefant'],
  'klein': ['die Größe', 'eine Ameise'],
  'hart': ['das Gefühl beim Angreifen', 'ein Stein'],
  'weich': ['das Gefühl beim Angreifen', 'ein Polster'],
  'hell': ['das Licht', 'der Mittag'],
  'dunkel': ['das Licht', 'die Nacht'],
  'hoch': ['die Höhe', 'ein Turm'],
  'tief': ['die Höhe', 'ein Brunnen'],
  'lang': ['die Länge', 'eine Schlange'],
  'kurz': ['die Länge', 'ein Bleistiftstummel'],
  'laut': ['die Lautstärke', 'ein Donner'],
  'leise': ['die Lautstärke', 'ein Flüstern'],
  'nass': ['das Wasser daran', 'ein Schwamm in der Badewanne'],
  'trocken': ['das Wasser daran', 'Sand in der Wüste'],
  'oben': ['den Platz', 'die Wolken'],
  'unten': ['den Platz', 'der Keller'],
  'offen': ['eine Tür oder einen Deckel', 'eine Tür, durch die du gehst'],
  'geschlossen': ['eine Tür oder einen Deckel', 'eine Tür mit Riegel'],
  'sauber': ['die Sauberkeit', 'frische Wäsche'],
  'schmutzig': ['die Sauberkeit', 'Gummistiefel nach dem Gatsch'],
  'schnell': ['das Tempo', 'ein Rennauto'],
  'langsam': ['das Tempo', 'eine Schnecke'],
  'schwer': ['das Gewicht', 'ein Felsen'],
  'leicht': ['das Gewicht', 'eine Feder'],
  'süß': ['den Geschmack', 'Honig'],
  'sauer': ['den Geschmack', 'eine Zitrone'],
  'voll': ['den Inhalt', 'ein Glas bis zum Rand'],
  'leer': ['den Inhalt', 'ein ausgetrunkenes Glas'],
  'vorne': ['den Platz in einer Reihe', 'die Lok beim Zug'],
  'hinten': ['den Platz in einer Reihe', 'der letzte Waggon'],
  'warm': ['die Temperatur', 'die Sonne'],
  'kalt': ['die Temperatur', 'ein Eiswürfel'],
  'dick': ['die Dicke', 'ein Baumstamm'],
  'dünn': ['die Dicke', 'ein Faden'],
  'mutig': ['den Mut', 'ein Ritter'],
  'ängstlich': ['den Mut', 'eine Maus vor der Katze'],
  'müde': ['das Wachsein', 'ein Kind beim Gähnen'],
  'munter': ['das Wachsein', 'ein Kind nach dem Ausschlafen'],
};

LumoTaskExplanation _opposite(ExplainInput t, String word, {String? story}) {
  final dim = _dimension[word.toLowerCase()];
  final cards = Gk.cardsPlain(t);
  return Gk.build(
    t,
    way: 'Nicht-Probe',
    goal: 'Du suchst das Wort, das genau das Gegenteil von „$word“ '
        'bedeutet.',
    s1: story != null
        ? [
            'Lies noch einmal: „$story“ Stell dir das wie ein Bild im Kopf '
                'vor. Wie ist es dort wirklich?',
            'Lies den Text über dem Gegenteil von „$word“ noch einmal. '
                'Stell dir das wie ein Bild im Kopf vor. Wie ist es dort '
                'wirklich?',
          ]
        : [
            if (dim != null)
              'Denk an etwas, das „$word“ ist – zum Beispiel ${dim[1]}. '
                  'Stell dir jetzt vor, es wäre genau andersherum. Wie '
                  'nennst du das?',
            'Denk an etwas, das „$word“ ist. Stell dir jetzt vor, es wäre '
                'genau andersherum. Wie nennst du das Gegenteil?',
          ],
    s2: 'Mach die Probe mit „nicht“: „Nicht $word, sondern …“ Setz jede '
        'Karte ein: $cards. Bei welcher Karte ergibt der Satz einen Sinn?',
    s3: [
      if (dim != null)
        'Ein Gegenteil gehört immer zum selben Thema. „$word“ beschreibt '
            '${dim[0]}. Welche Karte beschreibt auch ${dim[0]} – nur genau '
            'andersherum?',
      'Ein Gegenteil gehört immer zum selben Thema wie „$word“. Leg die '
          'Karten weg, die etwas ganz anderes beschreiben: $cards. Was '
          'bleibt übrig?',
    ],
    check: 'Dreh es um: Ist das Gegenteil von deinem Wort wieder „$word“? '
        'Dann hast du das passende Paar gefunden.',
    anchors: ['Gegenteil von „$word“', Gk.cardsLabel(t)],
    model: story != null
        ? SentenceModel(story, focus: [word], question: 'Gegenteil?')
        : CardsModel('nicht $word, sondern …', t.choices),
  );
}

// ─── Wortfamilien ──────────────────────────────────────────────────────

LumoTaskExplanation _wordFamily(ExplainInput t, String stem) {
  final members = [for (final s in t.answer.split(',')) s.trim()];
  final changed =
      members.any((w) => !w.toLowerCase().contains(stem.toLowerCase()));
  return Gk.build(
    t,
    way: 'Wortstamm in jedem Wort suchen',
    goal: 'Du suchst die Karte, auf der alle drei Wörter zur Wortfamilie '
        '„$stem“ gehören.',
    s1: 'Der Wortstamm heißt „$stem“. Lies jede Karte und such diese '
        'Buchstaben in den Wörtern: am Anfang oder mittendrin, groß oder '
        'klein geschrieben.',
    s2: changed
        ? 'Achtung: In einer Wortfamilie darf sich der Stamm „$stem“ ein '
            'wenig verändern – zum Beispiel wird a zu ä, oder ein Buchstabe '
            'fällt weg. Die Bedeutung bleibt verwandt. Bei welcher Karte '
            'gehören alle drei Wörter zusammen?'
        : 'Der Stamm „$stem“ muss in jedem der drei Wörter stecken. Eine '
            'Karte, bei der er nur in einem Wort vorkommt, passt nicht. Auf '
            'welcher Karte findest du ihn dreimal?',
    s3: 'Pass auf die Fallen auf: Manche Karten haben Wörter, die nur '
        'ähnlich anfangen wie „$stem“. Andere passen nur zum selben Thema. '
        'Bei welcher Karte haben alle Wörter dieselbe Grundbedeutung?',
    check: 'Prüf jedes Wort deiner Karte: Hat es mit „$stem“ zu tun und '
        'steckt der Stamm darin? Dreimal ja – dann passt die Karte.',
    anchors: ['Wortfamilie „$stem“', 'Wortstamm'],
    model: CardsModel('Wortstamm „$stem“', t.choices,
        note: 'Steckt der Stamm in allen drei Wörtern?'),
  );
}

// ─── Einzahl und Mehrzahl ──────────────────────────────────────────────

LumoTaskExplanation _plural(ExplainInput t, String article, String noun) {
  final one = article.toLowerCase() == 'die' ? 'eine' : 'ein';
  final forms = <String>{
    for (final c in t.choices)
      if (c.contains(' ')) c.substring(c.indexOf(' ') + 1).trim(),
  }.toList();
  final allDie = t.choices.every((c) => c.toLowerCase().startsWith('die '));
  final umlaut = RegExp('[äöü]').hasMatch(t.answer.toLowerCase()) &&
      !RegExp('[äöü]').hasMatch(noun.toLowerCase());
  return Gk.build(
    t,
    way: 'Viele davon zählen',
    goal: 'Du suchst die Mehrzahl von „$article $noun“: So heißt es, wenn '
        'es viele davon gibt.',
    s1: 'Zähl laut: $one $noun, zwei …, drei … Wie sagst du das Wort, wenn '
        'es mehrere sind? Sprich es deutlich aus.',
    s2: allDie
        ? 'In der Mehrzahl heißt der Begleiter immer „die“. Darum beginnen '
            'alle Karten gleich. Der Unterschied steckt im Namenwort '
            'dahinter. Lies es auf jeder Karte ganz genau.'
        : 'Schau zuerst auf den Begleiter. In der Mehrzahl heißt er immer '
            '„die“ – egal, ob vorher „der“, „die“ oder „das“ davor stand. '
            'Welche Karte fällt damit schon weg?',
    s3: 'Vergleiche jetzt die Namenwörter: '
        '${Ex.oder(forms.map(Ex.q).toList())}. Sag „viele“ davor. '
        '${umlaut ? 'Oft wird in der Mehrzahl aus a, o, u ein ä, ö, ü. ' : ''}'
        'Welche Form hast du schon oft gehört?',
    check: 'Sag einen Satz mit deiner Karte: „Dort sind viele …“ Klingt das '
        'Wort darin richtig? Dann passt deine Mehrzahl von „$noun“.',
    anchors: ['$article $noun', 'Mehrzahl'],
    model: SequenceModel(['$article $noun', 'viele ?'],
        gapIndex: 1, connector: '→'),
  );
}

// ─── Verkleinerungsform ────────────────────────────────────────────────

LumoTaskExplanation _diminutive(ExplainInput t, String word) {
  final a = t.answer.toLowerCase();
  final w = word.toLowerCase();
  final umlaut =
      RegExp('[äöü]').hasMatch(a) && !RegExp('[äöü]').hasMatch(w);
  final dropsE = w.endsWith('e') && !a.startsWith(w);
  final plural = t.choices
      .any((c) => !c.endsWith('chen') && !c.endsWith('lein'));
  final ex = w == 'haus' ? ['Hund', 'Hündchen'] : ['Haus', 'Häuschen'];
  final s3 = umlaut
      ? 'Aus a, o, u wird beim Verkleinern meistens ä, ö, ü – wie bei '
          '„${ex[0]}“ und „${ex[1]}“.'
          '${dropsE ? ' Ein „e“ am Wortende fällt dabei weg.' : ''} '
          'Welche Karte macht das bei „$word“ richtig?'
      : dropsE
          ? 'Bei „$word“ fällt das „e“ am Wortende weg. Dann kommt die '
              'Endung direkt dahinter, ohne zusätzliche Buchstaben. Welche '
              'Karte ist so gebaut?'
          : 'Bei „$word“ bleibt das Wort selbst gleich. Die Endung kommt '
              'direkt dahinter, ohne zusätzliche Buchstaben dazwischen. '
              'Welche Karte ist so gebaut?';
  return Gk.build(
    t,
    way: 'Endung -chen oder -lein',
    goal: 'Du suchst die Verkleinerungsform von „$word“: das Wort für etwas '
        'ganz Winziges.',
    s1: 'Stell dir „$word“ ganz winzig vor, so wie für eine Puppenstube. '
        'Wie sagst du dann dazu? Sprich dein Wort laut.',
    s2: 'Verkleinerungsformen enden auf „-chen“ oder „-lein“. Schau bei '
        'jeder Karte auf das Ende: ${Gk.cardsPlain(t)}.'
        '${plural ? ' Eine Karte nennt nur viele davon – das ist keine Verkleinerung.' : ''}',
    s3: s3,
    check: 'Sag mit deiner Karte: „Oh, so ein winziges …!“ Klingt das '
        'richtig? Und erkennst du „$word“ darin noch?',
    anchors: [word, 'Verkleinerungsform'],
    model: WordModel(
      '$word + ?',
      marks: [WordMark(0, word.length, WordRole.stem)],
      chips: t.choices,
      caption: '-chen oder -lein',
    ),
  );
}

// ─── Oberbegriffe ──────────────────────────────────────────────────────

LumoTaskExplanation _category(ExplainInput t, String list) {
  final items = [for (final s in list.split(',')) s.trim()];
  final quoted = Ex.und(items.map(Ex.q).toList());
  final mid = items.length > 1 ? items[1] : items.first;
  final others = [
    for (final i in items)
      if (i != mid) Ex.q(i),
  ];
  return Gk.build(
    t,
    way: 'Gemeinsames Sammelwort finden',
    goal: 'Du suchst den Oberbegriff: das Sammelwort, unter das $quoted '
        'gemeinsam passen.',
    s1: 'Lies $quoted. Stell dir vor, du räumst alles zusammen in eine '
        'Kiste. Was schreibst du außen auf die Kiste?',
    s2: 'Mach die Probe mit jeder Karte: „${items.join(', ')} – alles …“ '
        'Setz ein: ${Gk.cardsOder(t)}. Bei welcher Karte stimmt der Satz?',
    s3: 'Nimm nur das Wort „$mid“: Zu welcher Karte gehört es ganz sicher? '
        'Prüf dann, ob ${Ex.und(others)} auch dazupassen. Der Oberbegriff '
        'muss für alle stimmen.',
    check: 'Prüf jedes Wort einzeln mit deiner Karte: '
        '${items.map((i) => '$i?').join(' ')} Passt die Karte jedes Mal?',
    anchors: [items.join(' · '), 'Oberbegriff'],
    model: CardsModel(items.join(' · '), t.choices,
        note: 'Was haben alle gemeinsam?'),
  );
}

// ─── Synonyme ──────────────────────────────────────────────────────────

const _sentenceWith = <String, String>{
  'beenden': 'Wir wollen das Spiel beenden.',
  'beginnen': 'Wir wollen mit dem Spiel beginnen.',
  'bekommen': 'Ich möchte ein Geschenk bekommen.',
  'erzählen': 'Opa will von seiner Reise erzählen.',
  'finster': 'Im Keller ist es finster.',
  'flink': 'Das Eichhörnchen ist flink.',
  'fröhlich': 'Die Kinder sind fröhlich.',
  'helfen': 'Ich will meiner Freundin helfen.',
  'klug': 'Die Eule ist klug.',
  'mutig': 'Der Ritter ist mutig.',
  'riesig': 'Der Wal ist riesig.',
  'ruhig': 'In der Bücherei ist es ruhig.',
  'schauen': 'Wir wollen aus dem Fenster schauen.',
  'schließen': 'Ich soll die Tür schließen.',
  'schnell': 'Der Hase läuft schnell.',
  'schön': 'Die Blume ist schön.',
  'sprechen': 'Wir wollen miteinander sprechen.',
  'verstehen': 'Ich kann die Aufgabe verstehen.',
  'winzig': 'Die Ameise ist winzig.',
  'öffnen': 'Ich will das Fenster öffnen.',
};

LumoTaskExplanation _synonym(ExplainInput t, String word) {
  final example = _sentenceWith[word.toLowerCase()];
  final cards = Gk.cardsPlain(t);
  return Gk.build(
    t,
    way: 'Ersatzprobe',
    goal: 'Du suchst das Wort, das fast dasselbe bedeutet wie „$word“.',
    s1: [
      if (example != null)
        'Lies diesen Satz mit „$word“: „$example“ Stell dir vor, was dabei '
            'geschieht.',
      'Denk dir einen kurzen Satz mit „$word“ aus und sag ihn vor dich hin. '
          'Stell dir vor, was dabei geschieht.',
    ],
    s2: 'Mach die Ersatzprobe: Tausch in deinem Satz „$word“ gegen jede '
        'Karte – $cards. Bei welcher Karte erzählt der Satz noch dasselbe?',
    s3: 'Vorsicht, Falle: Eine Karte kann genau das Gegenteil von „$word“ '
        'bedeuten. Andere haben mit dem Satz gar nichts zu tun. Welche '
        'Karte bleibt übrig, die fast dasselbe sagt?',
    check: 'Sag den Satz einmal mit „$word“ und einmal mit deiner Karte. '
        'Verstehst du beide Male dasselbe?',
    anchors: ['ähnlich wie „$word“', Gk.cardsLabel(t)],
    model: CardsModel('≈ $word', t.choices, note: 'Ersatzprobe im Satz'),
  );
}

// ─── Steigerung ────────────────────────────────────────────────────────

LumoTaskExplanation _comparison(ExplainInput t, String word) {
  final w = word.toLowerCase();
  final a = t.answer.toLowerCase();
  final irregular = const {'gut', 'viel', 'gern'}.contains(w);
  final umlaut =
      RegExp('[äöü]').hasMatch(a) && !RegExp('[äöü]').hasMatch(w);
  final dropsE = w.endsWith('el') && a.startsWith('${w.substring(0, w.length - 2)}l');
  final ex = w == 'arm' ? 'jung, jünger, am jüngsten' : 'arm, ärmer, am ärmsten';
  final s3 = irregular
      ? 'Achtung: „$word“ wird unregelmäßig gesteigert. Die Formen sehen '
          'ganz anders aus als „$word“. Sag: „Das ist $word, das ist noch '
          '…, das ist am …“ Was sagst du ganz von selbst?'
      : umlaut
          ? 'Bei „$word“ ändert sich beim Steigern der Selbstlaut: Aus a, '
              'o, u wird ä, ö, ü – wie bei „$ex“. Welche Karte macht das in '
              'beiden Formen?'
          : dropsE
              ? 'Bei „$word“ fällt in der Mehrstufe ein „e“ weg, damit das '
                  'Wort flüssiger klingt. In der Meiststufe bleibt es. '
                  'Sprich beide Formen: Welche Karte klingt richtig?'
              : 'Bei „$word“ bleibt der Selbstlaut beim Steigern gleich. Es '
                  'kommen nur die Endungen dazu. Auf welcher Karte stehen '
                  'beide Endungen an der richtigen Form?';
  return Gk.build(
    t,
    way: 'Vergleichen: mehr und am meisten',
    goal: 'Du suchst die zwei Steigerungsformen von „$word“: die Mehrstufe '
        'und die Meiststufe.',
    s1: 'Vergleiche drei Dinge: Das erste ist „$word“. Das zweite ist noch '
        '… Das dritte ist am … Sprich die ganze Reihe vor dich hin.',
    s2: 'Schau auf die beiden Steigerungsformen: Die Mehrstufe („noch …“) '
        'endet auf „-er“. Die Meiststufe beginnt mit „am“ und endet auf '
        '„-sten“. Welche Karten haben beide Formen in dieser Reihenfolge?',
    s3: s3,
    check: 'Sag die Reihe mit deiner Karte: „$word – … – am …“ Klingt sie '
        'so, wie du beim Vergleichen sprichst?',
    anchors: ['Steigerung von „$word“', 'Steigerungsformen'],
    model: SequenceModel([word, '?', 'am ?'], connector: '→'),
  );
}
