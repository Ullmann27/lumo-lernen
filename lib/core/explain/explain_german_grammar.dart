import 'explain_german_kit.dart';
import 'explain_text.dart';
import 'lumo_explain_model.dart';

/// Deutsch, Satzebene: erste Sätze, Wortarten, Satzbau, Zeitformen,
/// Verbformen, Fälle, Satzglieder, direkte Rede, Kommas, dass/das,
/// Umstandswörter.
LumoTaskExplanation? explainGermanGrammar(ExplainInput t) {
  final p = t.prompt.trim();
  RegExpMatch? m;
  m = RegExp(r'^Lies den Satz: „(.+)“\n(Wo .+\?) Wähle das passende Wort\.$')
      .firstMatch(p);
  if (m != null) return _where(t, m[1]!, m[2]!);
  m = RegExp(r'^Bilde einen Satz aus diesen Wörtern: (.+)$').firstMatch(p);
  if (m != null) return _buildSentence(t, m[1]!);
  if (p == 'Welcher Aussagesatz ist richtig?') return _statement(t);
  m = RegExp(r'^Welches Wort ist ein (Namenwort|Tunwort|Wiewort)\?$')
      .firstMatch(p);
  if (m != null) return _typeOfCards(t, m[1]!);
  m = RegExp(r'^Lies den Satz: „(.+)“\nWelches Wort sagt, wie (.+) ist\?$')
      .firstMatch(p);
  if (m != null) {
    return _typeInSentence(t, m[1]!, 'Wiewort', ask: 'Wie ist ${m[2]}?');
  }
  m = RegExp(r'^Lies den Satz: „(.+)“\nWelches Wort ist (das|ein) (.+)\?$')
      .firstMatch(p);
  if (m != null) return _typeInSentence(t, m[1]!, m[3]!, article: m[2]!);
  m = RegExp(r'^Wortarten-Jagd im Satz: „(.+)“ Welches Wort im Satz ist ein '
          r'(.+)\?$')
      .firstMatch(p);
  if (m != null) return _typeInSentence(t, m[1]!, m[2]!);
  if (p.startsWith('Satzbaustelle:')) return _sentenceOrder(t);
  m = RegExp(r'^Wie heißt „(.+)“ in der Mitvergangenheit \(Präteritum\)\? '
          r'(\S+) …$')
      .firstMatch(p);
  if (m != null) return _pastTense(t, m[1]!, m[2]!);
  m = RegExp(r'^(.*?)\s*_{3,}\s*\((.+)\)\s*(.*)$').firstMatch(p);
  if (m != null && !p.contains('„')) {
    return _verbForm(t, m[1]!.trim(), m[2]!.trim(), m[3]!.trim());
  }
  m = RegExp(r'^Welcher Fall ist „(.+)“ im Satz „(.+)“\?$').firstMatch(p);
  m ??= RegExp(r'^Welcher Fall\? „(.+)“ im Satz „(.+)“$').firstMatch(p);
  if (m != null) return _case(t, m[1]!, m[2]!);
  m = RegExp(r'^Lies: „(.+)“ Welche Wörter antworten auf „(.+)“\?$')
      .firstMatch(p);
  if (m != null) return _clause(t, m[1]!, m[2]!);
  if (p.startsWith('Welcher Satz setzt die Anführungszeichen')) {
    return _directSpeech(t);
  }
  if (p == 'Wo steht das Komma richtig?') return _commas(t);
  m = RegExp(r'^Welches Wort passt\? „(.+)“$').firstMatch(p);
  if (m != null && m[1]!.contains('___')) return _dassDas(t, m[1]!);
  m = RegExp(r'^Welches Wort sagt hier, wann, wie, wie oft oder wo etwas '
          r'passiert\? „(.+)“$')
      .firstMatch(p);
  if (m != null) return _adverb(t, m[1]!);
  m = RegExp(r'^(\S+) … Welche Form von „(.+)“ steht in der '
          r'Vorvergangenheit')
      .firstMatch(p);
  if (m != null) return _pastPerfect(t, m[2]!, m[1]!);
  return null;
}

bool _isCapital(String w) =>
    w.isNotEmpty && w[0] != w[0].toLowerCase() && w[0] == w[0].toUpperCase();

// ─── Erste Sätze ───────────────────────────────────────────────────────

LumoTaskExplanation _where(ExplainInput t, String sentence, String question) {
  final words = Gk.words(sentence);
  const places = {'auf', 'unter', 'neben', 'in', 'vor', 'hinter', 'über', 'an'};
  final at = words.indexWhere((w) => places.contains(w.toLowerCase()));
  final before = at > 0 ? words[at - 1] : '';
  final after = at >= 0 ? words.sublist(at + 1).join(' ') : '';
  final start = at > 0 ? words.sublist(0, at).join(' ') : words.first;
  final cards = Gk.cardsPlain(t);
  return Gk.build(
    t,
    way: 'Das kleine Ortswort finden',
    goal: 'Du suchst das Wort, das auf die Frage „$question“ antwortet.',
    s1: 'Lies den Satz langsam: „$sentence“ Stell dir das Bild dazu vor und '
        'zeig mit den Händen, wo das ist.',
    s2: at > 0
        ? 'Im Satz steht zwischen „$before“ und „$after“ ein kleines Wort. '
            'Es verrät den Ort. Lies es noch einmal ganz genau.'
        : 'Im Satz „$sentence“ steht ein kleines Wort, das den Ort verrät. '
            'Such es und lies es noch einmal ganz genau.',
    s3: 'Alle Karten beginnen mit „da“: $cards. Deck bei jeder Karte „da“ '
        'oder „dar“ mit dem Finger zu. Bei welcher Karte bleibt das kleine '
        'Ortswort aus dem Satz übrig?',
    check: 'Sag den Satz mit deiner Karte am Ende: „$start …“ Bedeutet er '
        'dasselbe wie „$sentence“?',
    anchors: [sentence, question],
    model: SentenceModel(
      sentence,
      focus: [if (after.isNotEmpty) after],
      question: question,
    ),
  );
}

LumoTaskExplanation _buildSentence(ExplainInput t, String list) {
  final words = [for (final w in list.split('·')) w.trim()];
  final quoted = Ex.und(words.map(Ex.q).toList());
  bool starts(String w) => t.choices.any((c) => c.startsWith('$w '));
  var verb = words.firstWhere(
    (w) => !_isCapital(w) && !Gk.articles.contains(w) && starts(w),
    orElse: () => '',
  );
  if (verb.isEmpty) {
    verb = words.firstWhere(
      (w) => !_isCapital(w) && !Gk.articles.contains(w) && w.endsWith('t'),
      orElse: () => '',
    );
  }
  final verbFirst = verb.isNotEmpty && starts(verb);
  return Gk.build(
    t,
    way: 'Wer tut was?',
    goal: 'Du suchst den Satz, der aus den Wörtern $quoted richtig gebaut '
        'ist.',
    s1: 'Lies die Wörter: ${words.join(' · ')}. Wer tut etwas? Such den '
        'Namen oder das Namenwort. Damit fängt ein Erzählsatz an – wenn es '
        'einen Begleiter gibt, steht er davor.',
    s2: verb.isNotEmpty
        ? 'Das Tunwort heißt „$verb“. Es sagt, was jemand tut. Im '
            'Erzählsatz kommt zuerst, wer etwas tut, und gleich danach das '
            'Tunwort. Schau bei jeder Karte: Wo steht „$verb“?'
        : 'Such das Tunwort: Es sagt, was jemand tut. Im Erzählsatz kommt '
            'zuerst, wer etwas tut, und gleich danach das Tunwort.',
    s3: verbFirst
        ? 'Lies jede Karte laut. Eine Karte, die mit „$verb“ beginnt, klingt '
            'wie eine Frage und beginnt klein. Prüf die anderen: Steht '
            '„$verb“ gleich hinter dem, der etwas tut?'
        : 'Lies jede Karte laut. Prüf: Beginnt sie mit einem großen '
            'Buchstaben? Steht zuerst, wer etwas tut, und gleich danach das '
            'Tunwort? Die übrigen Wörter folgen dahinter.',
    check: 'Lies deine Karte laut vor. Klingt sie wie ein Satz, den du '
        'wirklich so sagen würdest? Sind alle Wörter dabei: $quoted?',
    anchors: [words.join(' · '), if (verb.isNotEmpty) 'Tunwort „$verb“'],
    model: SequenceModel(words, connector: '·'),
  );
}

LumoTaskExplanation _statement(ExplainInput t) {
  final w = Gk.words(t.answer);
  if (w.length != 3 || !Gk.articles.contains(w[0].toLowerCase())) {
    return Gk.build(
      t,
      way: 'Wer tut was?',
      goal: 'Du suchst den Aussagesatz, in dem die Wörter in der richtigen '
          'Reihenfolge stehen.',
      s1: 'Ein Aussagesatz erzählt etwas und beginnt mit einem großen '
          'Buchstaben. Schau bei jeder Karte auf das erste Wort.',
      s2: 'Such in den Karten das Tunwort: Es sagt, was jemand tut. Im '
          'Aussagesatz kommt zuerst, wer etwas tut, und danach das Tunwort.',
      s3: 'Lies jede Karte laut vor. Bei welcher Karte steht zuerst, wer '
          'etwas tut, und gleich danach, was getan wird?',
      check: 'Lies deine Karte laut vor. Klingt sie so, wie du es selbst '
          'erzählen würdest?',
      anchors: [Gk.cardsLabel(t), 'Aussagesatz'],
      model: CardsModel('Aussagesatz', t.choices),
    );
  }
  final art = w[0], noun = w[1], verb = w[2];
  return Gk.build(
    t,
    way: 'Wer tut was?',
    goal: 'Du suchst den Aussagesatz, in dem „$art“, „$noun“ und „$verb“ in '
        'der richtigen Reihenfolge stehen.',
    s1: 'Ein Aussagesatz erzählt etwas und beginnt mit einem großen '
        'Buchstaben. Schau bei jeder Karte auf das erste Wort: Ist es groß '
        'geschrieben?',
    s2: 'Der Begleiter „$art“ gehört zum Namenwort „$noun“ und steht direkt '
        'davor. Auf welchen Karten stehen die beiden so nebeneinander?',
    s3: 'Das Tunwort „$verb“ sagt, was geschieht. Im Aussagesatz kommt '
        'zuerst, wer etwas tut – und erst danach das Tunwort. Welche Karte '
        'hält diese Reihenfolge ein?',
    check: 'Lies deine Karte laut vor. Klingt sie so, wie du es selbst '
        'erzählen würdest? Steht „$verb“ erst nach „$noun“?',
    anchors: ['Aussagesatz', '$verb · $noun · $art'],
    model: SequenceModel([verb, noun, art], connector: '·'),
  );
}

// ─── Wortarten ─────────────────────────────────────────────────────────

LumoTaskExplanation _typeOfCards(ExplainInput t, String type) {
  final cards = Gk.cardsUnd(t);
  final plain = t.choices;
  String each(String Function(String) f) => Ex.oder(plain.map(f).toList());
  switch (type) {
    case 'Namenwort':
      return Gk.build(
        t,
        way: 'Begleiter-Probe',
        goal: 'Du suchst das Namenwort unter den Karten $cards.',
        s1: 'Namenwörter sind Namen für Menschen, Tiere, Pflanzen und Dinge. '
            'Lies $cards: Was davon kannst du sehen oder berühren?',
        s2: 'Mach die Begleiter-Probe: Sag „der“, „die“ oder „das“ vor jedes '
            'Wort – ${each((c) => '„… $c“')}. Bei welchem Wort klingt das '
            'richtig?',
        s3: 'Schau auf die Anfangsbuchstaben der Karten $cards. Namenwörter '
            'schreibst du immer groß, Tunwörter und Wiewörter klein. Was '
            'fällt dir auf?',
        check: 'Sag „der“, „die“ oder „das“ und dein Wort zusammen. Klingt '
            'das richtig? Dann ist es ein Namenwort.',
        anchors: [Gk.cardsLabel(t), 'Namenwort'],
        model: CardsModel('Namenwort', t.choices, note: 'der, die oder das?'),
      );
    case 'Tunwort':
      return Gk.build(
        t,
        way: 'Kann ich das tun?',
        goal: 'Du suchst das Tunwort unter den Karten $cards.',
        s1: 'Tunwörter sagen, was jemand tut. Lies $cards: Was davon kannst '
            'du selbst tun oder jemandem vormachen?',
        s2: 'Mach die Probe mit „Ich kann …“: '
            '${each((c) => '„Ich kann $c“')}. Welcher Satz ergibt einen '
            'Sinn?',
        s3: 'Tunwörter schreibst du klein, und in der Grundform enden sie '
            'auf „-en“ oder „-n“. Prüf das bei den Karten $cards. Welche '
            'Karte bleibt übrig?',
        check: 'Sag „ich“, „du“ und „wir“ mit deinem Wort und verändere es '
            'dabei. Geht das? Das können nur Tunwörter. Karten: '
            '${plain.join(', ')}.',
        anchors: [Gk.cardsLabel(t), 'Tunwort'],
        model: CardsModel('Tunwort', t.choices, note: 'Ich kann …?'),
      );
    default:
      return Gk.build(
        t,
        way: 'Wie ist es?',
        goal: 'Du suchst das Wiewort unter den Karten $cards.',
        s1: 'Wiewörter sagen, wie jemand oder etwas ist. Lies $cards: '
            'Welches Wort beschreibt eine Eigenschaft?',
        s2: 'Frag „Wie ist es?“ und antworte mit jeder Karte: '
            '${each((c) => '„Es ist $c“')}. Welche Antwort klingt richtig?',
        s3: 'Wiewörter kannst du mit „sehr“ verstärken. Probier es: '
            '${each((c) => '„sehr $c“')}. Bei welcher Karte ergibt das '
            'einen Sinn?',
        check: [
          'Kannst du dein Wort steigern, so wie „schön, schöner, am '
              'schönsten“? Das geht nur bei einem Wiewort. Karten: '
              '${plain.join(', ')}.',
          'Kannst du dein Wort steigern, so wie „klein, kleiner, am '
              'kleinsten“? Das geht nur bei einem Wiewort. Karten: '
              '${plain.join(', ')}.',
        ],
        anchors: [Gk.cardsLabel(t), 'Wiewort'],
        model: CardsModel('Wiewort', t.choices, note: 'Wie ist es?'),
      );
  }
}

LumoTaskExplanation _typeInSentence(
  ExplainInput t,
  String sentence,
  String term, {
  String? ask,
  String article = 'ein',
}) {
  final words = Gk.words(sentence);
  final at = words.indexWhere((w) => w == t.answer.trim());
  final cards = Gk.cardsPlain(t);
  final others = t.choices;
  String? nounAfter(int from) {
    for (var i = from + 1; i < words.length; i++) {
      if (_isCapital(words[i])) return words[i];
    }
    return null;
  }

  final low = term.toLowerCase();
  final acc = article == 'ein' && term.startsWith('Begleiter') ? 'einen' : article;
  final goal = 'Du suchst im Satz „$sentence“ $acc $term.';
  final label = term.split(' ').first;
  if (low.contains('namenwort')) {
    final mid = [
      for (var i = 1; i < words.length; i++)
        if (_isCapital(words[i])) words[i],
    ];
    return Gk.build(
      t,
      neutral: true,
      way: 'Begleiter-Probe',
      goal: goal,
      s1: 'Lies den Satz: „$sentence“ Namenwörter sind Namen für Menschen, Tiere, '
          'Pflanzen und Dinge. Von wem oder wovon erzählt der Satz?',
      s2: 'Mach die Begleiter-Probe mit den Karten: $cards. Vor welches '
          'Wort kannst du „der“, „die“ oder „das“ setzen, sodass es richtig '
          'klingt?',
      s3: mid.isNotEmpty && at > 0
          ? 'Namenwörter schreibst du auch mitten im Satz groß. Das erste '
              'Wort im Satz zählt nicht – das ist immer groß. Welche Wörter '
              'in „$sentence“ sind mitten im Satz groß geschrieben?'
          : 'Namenwörter schreibst du immer groß. Aber Achtung: Auch das '
              'erste Wort im Satz ist groß. Prüf die Karten $cards: Welche '
              'nennt einen Menschen, ein Tier, eine Pflanze oder ein Ding?',
      check: 'Sag „der“, „die“ oder „das“ und dein Wort zusammen. Klingt '
          'das richtig? Dann ist es ein Namenwort. Karten: $cards.',
      anchors: [sentence, label],
      model: SentenceModel(sentence, question: 'Wer oder was?'),
    );
  }
  if (low.contains('tunwort')) {
    return Gk.build(
      t,
      neutral: true,
      way: 'Was tut jemand?',
      goal: goal,
      s1: 'Lies den Satz: „$sentence“ Tunwörter sagen, was jemand tut oder was '
          'geschieht. Frag den Satz: Was passiert da?',
      s2: 'Welche Karte kannst du vormachen – mit den Händen, den Füßen '
          'oder dem ganzen Körper? Probier es bei jeder Karte: $cards.',
      s3: 'Tunwörter können die Zeit wechseln. Sag den Satz noch einmal und '
          'beginn mit „Gestern …“. Welches Wort aus „$sentence“ verändert '
          'sich dabei?',
      check: 'Frag: „Was tut jemand in diesem Satz?“ Antwortet dein Wort '
          'darauf? Dann ist es das Tunwort. Karten: $cards.',
      anchors: [sentence, label],
      model: SentenceModel(sentence, question: 'Was tut jemand?'),
    );
  }
  if (low.contains('wiewort')) {
    final noun = at >= 0 ? nounAfter(at) : null;
    final between = at > 0 &&
        at + 1 < words.length &&
        Gk.articles.contains(words[at - 1].toLowerCase()) &&
        words[at + 1] == noun;
    return Gk.build(
      t,
      neutral: true,
      way: 'Wie ist es?',
      goal: ask != null
          ? 'Du suchst im Satz „$sentence“ das Wiewort. Es antwortet auf '
              'die Frage „$ask“'
          : goal,
      s1: 'Lies den Satz: „$sentence“ Wiewörter sagen, wie jemand oder etwas ist. '
          'Welches Wort beschreibt in diesem Satz etwas genauer?',
      s2: ask != null
          ? 'Frag den Satz: „$ask“ Antworte mit einem einzigen Wort aus dem '
              'Satz. Probier die Karten: $cards.'
          : noun != null
              ? 'Schau auf das Namenwort „$noun“. Frag: Wie ist es? '
                  'Antworte mit einem einzigen Wort aus dem Satz. Probier '
                  'die Karten: $cards.'
              : 'Frag den Satz: Wie ist jemand oder etwas? Antworte mit '
                  'einem einzigen Wort aus dem Satz. Probier die Karten: '
                  '$cards.',
      s3: between
          ? 'Ein Wiewort steht oft zwischen Begleiter und Namenwort. Schau '
              'im Satz „$sentence“ nach: Welches Wort steht zwischen '
              '„${words[at - 1]}“ und „$noun“? Karten: $cards.'
          : 'Wiewörter kannst du steigern, so wie „schön, schöner, am '
              'schönsten“. Probier das mit jeder Karte: $cards. Bei welcher '
              'Karte geht das?',
      check: 'Lass dein Wort im Satz weg. Bleibt ein vollständiger Satz '
          'übrig, der nur weniger genau ist? Das ist typisch für ein '
          'Wiewort. Karten: $cards.',
      anchors: [sentence, label],
      model: SentenceModel(
        sentence,
        focus: [if (noun != null) noun],
        question: ask ?? 'Wie ist es?',
      ),
    );
  }
  if (low.contains('begleiter') || low.contains('artikel')) {
    final noun = at >= 0 ? nounAfter(at) : null;
    final tries = [
      for (final c in others)
        if (c != noun) '„$c ${noun ?? '…'}“',
    ];
    final adj = at >= 0 &&
            at + 2 < words.length &&
            !_isCapital(words[at + 1]) &&
            words[at + 2] == noun
        ? words[at + 1]
        : null;
    return Gk.build(
      t,
      neutral: true,
      way: 'Kurzes Wort vor dem Namenwort',
      goal: goal,
      s1: 'Lies den Satz: „$sentence“ Ein Begleiter ist ein kurzes Wort. Es gehört '
          'zu einem Namenwort und steht davor.',
      s2: 'Such in „$sentence“ zuerst das Namenwort: Es ist mitten im Satz '
          'groß geschrieben. Welches kurze Wort davor gehört dazu? '
          'Manchmal steht noch ein Wiewort dazwischen.',
      s3: adj != null && noun != null
          ? 'Vor dem Namenwort „$noun“ stehen im Satz zwei Wörter. Eines '
              'sagt, wie etwas ist – das ist ein Wiewort. Das andere ist '
              'ganz kurz und beschreibt nichts. Welche Karte ist das? '
              'Karten: $cards.'
          : noun != null
              ? 'Sag jede Karte direkt vor das Namenwort „$noun“: '
                  '${Ex.oder(tries)}. Welches Paar klingt so, als gehörte '
                  'es zusammen?'
          : 'Sag jede Karte direkt vor ein Namenwort aus dem Satz. Welches '
              'Paar klingt so, als gehörte es zusammen? Karten: $cards.',
      check: 'Frag dich: Zu welchem Namenwort im Satz gehört mein Wort? '
          'Findest du eines, dann ist es ein Begleiter. Karten: $cards.',
      anchors: [sentence, label],
      model: SentenceModel(
        sentence,
        focus: [if (noun != null) noun],
        question: 'Welches Wort begleitet es?',
      ),
    );
  }
  // Fürwort
  return Gk.build(
    t,
    neutral: true,
    way: 'Ersatzwort für einen Namen',
    goal: goal,
    s1: 'Lies den Satz: „$sentence“ Ein Fürwort steht für einen Namen oder ein '
        'Namenwort. Es ersetzt zum Beispiel „Mia“ oder „die Kinder“.',
    s2: 'Frag den Satz „$sentence“: Wer tut etwas? Dafür steht kein Name '
        'da, sondern ein kurzes Ersatzwort. Welches Wort ist das?',
    s3: 'Fürwörter sind kurz. Sie stehen dort, wo sonst ein Name stünde, '
        'und haben keinen Begleiter vor sich. Prüf das bei jeder Karte: '
        '$cards.',
    check: 'Setz für dein Wort einen Namen ein, zum Beispiel „Mia“ oder '
        '„Mia und Ben“. Kann der Satz so beginnen? Dann war es ein Fürwort. '
        'Karten: $cards.',
    anchors: [sentence, label],
    model: SentenceModel(sentence, question: 'Wer tut etwas?'),
  );
}

// ─── Satzbaustelle ─────────────────────────────────────────────────────

LumoTaskExplanation _sentenceOrder(ExplainInput t) {
  final w = Gk.words(t.answer);
  final subject = w.isNotEmpty ? w[0] : '';
  var verb = w.length > 1 ? w[1] : '';
  if (!t.choices.any((c) => c.startsWith('$verb '))) {
    // Tunwort über die Karte finden, die klein beginnt.
    final small = t.choices.firstWhere(
      (c) => c.isNotEmpty && !_isCapital(c),
      orElse: () => '',
    );
    if (small.isNotEmpty) verb = Gk.words(small).first;
  }
  final hasSmall = t.choices.any((c) => c.isNotEmpty && !_isCapital(c));
  return Gk.build(
    t,
    way: 'Das Tunwort steht an zweiter Stelle',
    goal: 'Du suchst den Satz, der richtig gebaut ist. Auf allen Karten '
        'stehen dieselben Wörter, nur anders gereiht.',
    s1: 'Such auf jeder Karte das Tunwort „$verb“. Es sagt, was $subject '
        'tut. An welcher Stelle steht es jeweils: vorne, hinten oder '
        'dazwischen?',
    s2: hasSmall
        ? 'Schau auf die Satzanfänge: Eine Karte beginnt mit einem kleinen '
            'Buchstaben. Ein Satz beginnt aber immer groß. Welche Karte '
            'kannst du deshalb weglegen?'
        : 'Lies jede Karte laut. Bei manchen stolperst du, weil „$verb“ zu '
            'spät kommt. Welche Karten klingen holprig?',
    s3: 'In einem Aussagesatz steht das Tunwort an zweiter Stelle, gleich '
        'nach dem ersten Satzglied. Prüf bei den übrigen Karten: Steht '
        '„$verb“ so weit vorne – oder erst ganz am Ende?',
    check: 'Lies deine Karte laut vor. Klingt sie wie ein Satz, den du '
        'selbst so erzählen würdest, ohne zu stolpern? Steht „$verb“ an '
        'zweiter Stelle?',
    anchors: ['Tunwort „$verb“', 'Satzbaustelle', subject],
    model: CardsModel('Tunwort „$verb“', t.choices,
        note: 'An welcher Stelle steht es?'),
  );
}

// ─── Zeitformen ────────────────────────────────────────────────────────

LumoTaskExplanation _pastTense(ExplainInput t, String inf, String pron) {
  final he = pron.toLowerCase();
  final cards = Gk.cardsPlain(t);
  return Gk.build(
    t,
    way: 'Von gestern erzählen',
    goal: 'Du suchst die Form von „$inf“ in der Mitvergangenheit: „$pron '
        '…“. So erzählst du von früher.',
    s1: 'Erzähl von gestern: „Gestern … $he.“ Setz „$inf“ passend ein und '
        'sprich den Satz. Welche Form sagst du ganz von selbst?',
    s2: 'Sortiere die Karten: $cards. Eine passt zu „Heute … $he“. Eine ist '
        'die Grundform oder das Mittelwort mit „ge-“. Welche Karten '
        'erzählen wirklich von früher?',
    s3: 'Es gibt zwei Gruppen: Schwache Tunwörter bekommen „-te“ (lachen – '
        'lachte). Starke ändern den Selbstlaut und bekommen kein „-te“ '
        '(rufen – rief). Sprich „$inf“ auf beide Arten. Was klingt wie im '
        'Märchen?',
    check: 'Sag „Gestern … $he“ mit deiner Karte. Klingt der Satz wie in '
        'einer Geschichte von früher? Dann passt die Mitvergangenheit von '
        '„$inf“.',
    anchors: ['„$inf“', 'Mitvergangenheit', '$pron …'],
    model: SequenceModel(['heute: $inf', 'gestern: $he …?'],
        gapIndex: 1, connector: '→'),
  );
}

// ─── Verbformen ────────────────────────────────────────────────────────

LumoTaskExplanation _verbForm(
    ExplainInput t, String who, String inf, String rest) {
  final a = t.answer.trim().toLowerCase();
  final w = who.toLowerCase();
  final frame = '$who … $rest'.trim();
  const persons = {'ich', 'du', 'wir', 'ihr', 'er', 'sie', 'es'};
  final plural = !persons.contains(w) && a.endsWith('en');
  final person = persons.contains(w) ? w : (plural ? 'sie' : 'er');
  final stem = inf.toLowerCase().replaceFirst(RegExp(r'e?n$'), '');
  final changed = inf.toLowerCase() != 'sein' && !a.startsWith(stem);
  final model = inf.toLowerCase() == 'spielen' ? 'lach' : 'spiel';
  final row = 'ich ${model}e, du ${model}st, er ${model}t, wir ${model}en, '
      'ihr ${model}t, sie ${model}en';
  final hint = persons.contains(w)
      ? 'Das Tunwort muss genau zu „$who“ passen.'
      : plural
          ? 'Das sind mehrere – dafür kannst du auch „sie“ sagen. Das '
              'Tunwort muss dazu passen.'
          : 'Dafür kannst du auch „er“, „sie“ oder „es“ sagen. Das Tunwort '
              'muss dazu passen.';
  final tries = Ex.oder([for (final c in t.choices) '„$who $c“']);
  final Object s3;
  if (inf.toLowerCase() == 'sein') {
    s3 = 'Dieses Tunwort ist besonders: Seine Formen sehen ganz anders aus '
        'als die Grundform. Sag die Reihe wie ein Gedicht auf: ich …, du '
        '…, er …, wir …, ihr …, sie … Was sagst du bei „$person“?';
  } else if (changed) {
    s3 = [
      'Achtung: Bei „$inf“ ändert sich bei „du“ und „er“ der Selbstlaut im '
          'Wort. Sprich den Satz „$frame“ so, wie du ihn im Alltag sagst. '
          'Welche Karte hörst du dabei?',
      'Achtung: Bei diesem Tunwort ändert sich bei „du“ und „er“ der '
          'Selbstlaut im Wort. Sprich den Satz „$frame“ so, wie du ihn im '
          'Alltag sagst. Welche Karte hörst du dabei?',
    ];
  } else {
    s3 = 'Vergleiche mit einem Tunwort, das du gut kennst: $row. Welche '
        'Endung steht bei „$person“${plural ? ' (mehrere)' : ''}? Dieselbe '
        'Endung brauchst du in diesem Satz.';
  }
  return Gk.build(
    t,
    way: 'Wer tut etwas? Endung anpassen',
    goal: [
      'Du suchst die Form von „$inf“, die zu „$who“ passt: „$frame“',
      'Du suchst die Form des Tunworts in der Klammer, die zu „$who“ passt: '
          '„$frame“',
    ],
    s1: 'Schau auf den Satzanfang „$who“. Er sagt, wer etwas tut. $hint',
    s2: 'Setz jede Karte ein und sprich: $tries. Was klingt richtig, wenn '
        'du den Satz „$frame“ damit weiterliest?',
    s3: s3,
    check: 'Lies den ganzen Satz mit deiner Karte: „$frame“ Klingt er '
        'richtig, und passt die Endung zu „$who“?',
    anchors: [frame, who],
    model: SentenceModel(
      '$who _____ $rest'.trim(),
      focus: [who],
      question: 'Wer tut etwas?',
    ),
  );
}

// ─── Fälle ─────────────────────────────────────────────────────────────

LumoTaskExplanation _case(ExplainInput t, String phrase, String sentence) {
  final four = t.choices.any((c) => c.contains('Wessen'));
  final rest = sentence
      .replaceFirst(phrase, ' ')
      .replaceAll(RegExp(r'[.!?]+$'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final asks = four
      ? '„Wer oder was …?“, „Wessen …?“, „Wem …?“ und „Wen oder was …?“'
      : '„Wer oder was …?“, „Wen oder was …?“ und „Wem …?“';
  final animal = phrase.toLowerCase().contains('hund')
      ? ['Igel', 'Igels']
      : ['Hund', 'Hundes'];
  final swap = four
      ? 'Mach die Ersatzprobe mit „der ${animal[0]}“ (Wer-Fall), „des '
          '${animal[1]}“ (Wessen-Fall), „dem ${animal[0]}“ (Wem-Fall) und '
          '„den ${animal[0]}“ (Wen-Fall). Welche Form passt statt „$phrase“ '
          'in den Satz?'
      : 'Mach die Ersatzprobe: Passt statt „$phrase“ eher „der '
          '${animal[0]}“, „den ${animal[0]}“ oder „dem ${animal[0]}“ in den '
          'Satz? „der“ zeigt den Wer-Fall, „den“ den Wen-Fall, „dem“ den '
          'Wem-Fall.';
  return Gk.build(
    t,
    neutral: true,
    way: 'Mit dem Fragewort nach dem Fall fragen',
    goal: 'Du suchst den Fall von „$phrase“ im Satz „$sentence“',
    s1: 'Lies den Satz langsam: „$sentence“ Wer tut hier etwas? Und welche '
        'Rolle spielt „$phrase“ dabei?',
    s2: 'Frag nach „$phrase“. Nimm dazu die übrigen Wörter aus dem Satz: '
        '„$rest“. Probier $asks. Welche Frage klingt richtig?',
    s3: swap,
    check: 'Stell deine Frage noch einmal an den Satz. Antwortet genau '
        '„$phrase“ darauf? Dann stimmt der Fall.',
    anchors: ['„$phrase“', sentence, 'Welcher Fall?'],
    model: SentenceModel(
      sentence,
      focus: [phrase],
      question: four ? 'Wer? Wessen? Wem? Wen?' : 'Wer? Wen? Wem?',
    ),
  );
}

// ─── Satzglieder ───────────────────────────────────────────────────────

LumoTaskExplanation _clause(ExplainInput t, String sentence, String q) {
  final low = q.toLowerCase();
  final meaning = low.startsWith('was tut')
      ? 'nach dem Tunwort: nach dem, was jemand tut'
      : low.startsWith('wer')
          ? 'nach dem, der etwas tut'
          : low.startsWith('wen') || low.startsWith('was')
              ? 'nach der Person oder Sache, mit der etwas geschieht'
              : low.startsWith('wem')
                  ? 'nach dem, der etwas bekommt oder dem etwas gilt'
                  : low.startsWith('wann')
                      ? 'nach einer Zeit'
                      : low.startsWith('wohin')
                          ? 'nach einem Ziel'
                          : low.startsWith('woher')
                              ? 'nach einer Herkunft'
                              : low.startsWith('wo')
                                  ? 'nach einem Ort'
                                  : low.startsWith('warum')
                                      ? 'nach einem Grund'
                                      : low.startsWith('wie')
                                          ? 'nach der Art und Weise'
                                          : 'nach einem bestimmten Satzglied';
  final foreign = [
    for (final c in t.choices)
      if (!sentence.toLowerCase().contains(c.toLowerCase()) &&
          c.toLowerCase() != t.answer.toLowerCase())
        c,
  ];
  final nested = t.choices.any((a) => t.choices
      .any((b) => a != b && b.toLowerCase().contains(a.toLowerCase())));
  return Gk.build(
    t,
    neutral: true,
    way: 'Mit der Frage das Satzglied finden',
    goal: 'Du suchst im Satz „$sentence“ die Wörter, die auf die Frage „$q“ '
        'antworten.',
    s1: 'Die Frage „$q“ fragt $meaning. Lies „$sentence“ und such die '
        'Stelle, die dazu passt.',
    s2: foreign.isEmpty
        ? 'Stell die Frage „$q“ laut an den Satz und antworte nur mit '
            'Wörtern aus dem Satz. Probier die Karten: ${Gk.cardsOder(t)}.'
        : 'Stell die Frage „$q“ laut an den Satz und antworte nur mit '
            'Wörtern aus dem Satz. Achtung: Die Karte „${foreign.first}“ '
            'steht dort gar nicht. Die übrigen Karten: '
            '${Ex.oder([for (final c in t.choices) if (c != foreign.first) Ex.q(c)])}.',
    s3: nested
        ? 'Zwei Karten sehen sich ähnlich, eine ist nur länger. Zu einem '
            'Satzglied gehören alle Wörter, die zusammenbleiben – auch der '
            'Begleiter. Welche Karte gibt die vollständige Antwort auf '
            '„$q“?'
        : 'Jede Karte antwortet auf eine andere Frage: Wer tut etwas? Was '
            'tut jemand? Wo, wann oder wohin? Wen oder was? Ordne die '
            'Karten zu. Welche bleibt für „$q“?',
    check: 'Frag „$q“ und antworte mit deiner Karte. Klingt das wie eine '
        'kurze, vollständige Antwort aus dem Satz „$sentence“?',
    anchors: [sentence, '„$q“'],
    model: SentenceModel(sentence, question: q),
  );
}

// ─── Direkte Rede ──────────────────────────────────────────────────────

LumoTaskExplanation _directSpeech(ExplainInput t) {
  final a = t.answer.trim();
  final front = !a.startsWith('„');
  final outside = a
      .replaceAll(RegExp('„[^“]*“'), ' ')
      .replaceAll(RegExp(r'[,:.!?]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final plain = t.choices.firstWhere(
    (c) => !c.contains('„') && !c.contains('“'),
    orElse: () => '',
  );
  final who =
      outside.isEmpty ? 'der Begleitsatz' : 'der Begleitsatz „$outside“';
  final outer = Gk.words(outside);
  final spot = outer.isEmpty
      ? 'diese Stelle'
      : front
          ? 'die Stelle nach „${outer.last}“'
          : 'die Stelle vor „${outer.first}“';
  return Gk.build(
    t,
    way: 'Wer spricht? Was wird gesagt?',
    goal: 'Du suchst den Satz, in dem die Anführungszeichen und die '
        'Satzzeichen bei der direkten Rede richtig stehen.',
    s1: 'Überleg zuerst: Welche Wörter werden wirklich gesprochen? Und '
        'welcher Teil erzählt nur, wer spricht? Das ist $who.',
    s2: 'Die Anführungszeichen umschließen nur die gesprochenen Worte. '
        '${Ex.cap(who)} bleibt draußen. Auf welchen Karten ist das so?',
    s3: front
        ? '${Ex.cap(who)} steht vorne. Danach kommt ein Doppelpunkt, dann '
            'beginnt die Rede mit dem Anführungszeichen unten. Schau bei '
            'jeder Karte genau auf $spot.'
        : '${Ex.cap(who)} steht hinten. Dann gehört nach dem schließenden '
            'Anführungszeichen ein Beistrich (Komma). Schau bei jeder Karte '
            'genau auf $spot.',
    check: 'Lies nur, was zwischen den Anführungszeichen steht. Sind das '
        'genau die gesprochenen Worte der direkten Rede – nicht mehr und '
        'nicht weniger?',
    anchors: ['direkte Rede', if (outside.isNotEmpty) outside],
    model: plain.isNotEmpty
        ? SentenceModel(
            plain,
            focus: [if (outside.isNotEmpty && plain.contains(outside)) outside],
            question: 'Was wird gesprochen?',
          )
        : CardsModel('direkte Rede', t.choices,
            note: 'Was wird gesprochen?'),
  );
}

// ─── Kommas in Aufzählungen ────────────────────────────────────────────

LumoTaskExplanation _commas(ExplainInput t) {
  final parts = t.answer.split(', ');
  final items = <String>[];
  if (parts.length >= 2) {
    final head = Gk.words(parts.first);
    if (head.isNotEmpty) items.add(head.last);
    for (var i = 1; i < parts.length - 1; i++) {
      items.add(parts[i].trim());
    }
    final tail = parts.last.replaceAll(RegExp(r'[.!?]$'), '').split(' und ');
    items.addAll(tail.map((s) => s.trim()));
  }
  final list = items.join(' · ');
  final first = items.isNotEmpty ? items.first : '';
  return Gk.build(
    t,
    way: 'Aufzählung: Komma oder „und“',
    goal: 'Du suchst den Satz, in dem das Komma in der Aufzählung überall '
        'richtig steht.',
    s1: items.length >= 3
        ? 'Im Satz wird aufgezählt: $list. Zähl die aufgezählten Wörter. '
            'Zwischen ihnen muss immer etwas stehen, das sie trennt.'
        : 'Such in den Karten die Aufzählung: mehrere Dinge hintereinander. '
            'Zwischen ihnen muss immer etwas stehen, das sie trennt.',
    s2: 'Lies jede Karte laut und mach bei jedem Komma eine kleine Pause. '
        'Auf welcher Karte steht das Komma dort, wo du zwischen zwei Dingen '
        'Luft holst?',
    s3: 'Zwischen zwei aufgezählten Wörtern steht ein Komma. Vor „und“ '
        'steht keines, denn „und“ verbindet schon. Prüf bei jeder Karte '
        '${first.isEmpty ? 'jede Lücke' : 'die Stelle nach „$first“'} und '
        'die Stelle vor „und“.',
    check: 'Geh die Aufzählung durch: Zwischen zwei Dingen steht entweder '
        'ein Komma oder das Wort „und“ – nie beides und nie gar nichts. '
        'Steht es auf deiner Karte so?',
    anchors: [if (list.isNotEmpty) list, 'Komma', 'Aufzählung'],
    model: items.length >= 3
        ? SequenceModel(items, connector: '?')
        : CardsModel('Komma', t.choices),
  );
}

// ─── dass oder das ─────────────────────────────────────────────────────

LumoTaskExplanation _dassDas(ExplainInput t, String raw) {
  final both = raw.contains('(Beide Lücken)');
  final frame = raw.replaceAll('(Beide Lücken)', '').trim();
  const pair = '„das“ und „dass“';
  if (both) {
    final halves = frame.split(',');
    final one = halves.first.replaceFirst('___', 'dieses').trim();
    final two = halves.length > 1
        ? halves[1].replaceFirst('___', 'welches').trim()
        : '';
    return Gk.build(
      t,
      neutral: true,
      way: 'Ersatzprobe: dieses oder welches',
      goal: 'Du suchst für beide Lücken in „$frame“ das passende Wort: '
          'jeweils „das“ oder „dass“.',
      s1: 'Im Satz „$frame“ gibt es zwei Lücken. Prüf jede Lücke für sich: '
          'zuerst die erste, dann die zweite. Entscheide jedes Mal zwischen '
          '$pair.',
      s2: 'Erste Lücke: Setz „dieses“ ein – „$one“. Klingt das sinnvoll? '
          'Dann schreibst du dort „das“ mit einem s, sonst „dass“.',
      s3: 'Zweite Lücke: Setz „welches“ ein – „…, $two“ Klingt das '
          'sinnvoll? Dann schreibst du auch dort „das“. Wenn nicht, '
          'schreibst du „dass“.',
      check: 'Lies den ganzen Satz mit „dieses“ in der ersten und '
          '„welches“ in der zweiten Lücke. Entscheide danach für jede '
          'Lücke zwischen $pair.',
      anchors: [frame, 'das oder dass?'],
      model: SentenceModel(frame,
          focus: const ['___'], question: 'dieses / welches?'),
    );
  }
  final capital = frame.startsWith('___');
  final probe = frame.replaceFirst(
      '___',
      capital
          ? 'Dieses'
          : frame.contains(', ___')
              ? 'welches'
              : 'dieses');
  return Gk.build(
    t,
    neutral: true,
    way: 'Ersatzprobe: dieses oder welches',
    goal: 'Du suchst, ob in die Lücke von „$frame“ „das“ oder „dass“ '
        'gehört.',
    s1: 'Lies den Satz mit Lücke: „$frame“ Zeigt das fehlende Wort auf ein '
        'Namenwort – oder leitet es einen neuen Satzteil ein? Es geht um '
        '$pair.',
    s2: 'Mach die Ersatzprobe: Setz „dieses“ oder „welches“ in die Lücke, '
        'zum Beispiel: „$probe“ Klingt der Satz mit einem der beiden Wörter '
        'noch sinnvoll?',
    s3: 'Passt „dieses“ oder „welches“, schreibst du „das“ mit einem s. '
        'Passt keines von beiden, schreibst du „dass“ mit zwei s. Die '
        'Schreibung mit ß ist veraltet.',
    check: 'Lies den Satz noch einmal mit „dieses“ oder „welches“ in der '
        'Lücke. Entscheide danach zwischen $pair und prüf, ob deine Karte '
        'dazu passt.',
    anchors: [frame, 'das oder dass?'],
    model: SentenceModel(frame,
        focus: const ['___'], question: 'dieses / welches?'),
  );
}

// ─── Umstandswörter ────────────────────────────────────────────────────

const _adverbAsk = <String, String>{
  'heute': 'Wann?', 'jetzt': 'Wann?', 'gestern': 'Wann?', 'morgen': 'Wann?',
  'bald': 'Wann?', 'vorhin': 'Wann?', 'bereits': 'Wann?', 'später': 'Wann?',
  'oft': 'Wie häufig?', 'manchmal': 'Wie häufig?', 'immer': 'Wie häufig?',
  'nie': 'Wie häufig?', 'selten': 'Wie häufig?',
  'hier': 'Wo?', 'dort': 'Wo?', 'oben': 'Wo?', 'unten': 'Wo?',
  'draußen': 'Wo?', 'drinnen': 'Wo?', 'überall': 'Wo?', 'unterwegs': 'Wo?',
  'gern': 'Wie?', 'gerne': 'Wie?',
};

LumoTaskExplanation _adverb(ExplainInput t, String sentence) {
  final a = t.answer.trim();
  final ask = _adverbAsk[a.toLowerCase()];
  final cards = Gk.cardsPlain(t);
  final first = Gk.words(sentence).first;
  final startsWithAnswer = first == a;
  return Gk.build(
    t,
    neutral: true,
    way: 'Wann, wo, wie? Den Satz befragen',
    goal: 'Du suchst im Satz „$sentence“ das Umstandswort. Es sagt, wann, '
        'wo oder wie etwas passiert.',
    s1: 'Lies den Satz: „$sentence“ Umstandswörter nennen die näheren Umstände: eine '
        'Zeit, einen Ort oder die Art und Weise. Welche Stelle im Satz sagt '
        'so etwas?',
    s2: startsWithAnswer
        ? 'Achtung: Das erste Wort in einem Satz ist immer groß '
            'geschrieben, auch wenn es kein Namenwort ist. Welche Karten '
            'nennen wirklich einen Menschen oder ein Ding? Karten: $cards.'
        : 'Leg zuerst weg, was du sicher kennst: Namenwörter sind groß '
            'geschrieben, Tunwörter sagen, was jemand tut. Welche Karte '
            'bleibt dann übrig? Karten: $cards.',
    s3: ask != null
        ? 'Stell dem Satz „$sentence“ die Frage „$ask“ Darauf antwortet ein '
            'einzelnes Wort, das sich nie verändert und keinen Begleiter '
            'hat. Welche Karte ist das?'
        : 'Stell dem Satz „$sentence“ die Fragen „Wann?“, „Wo?“ und „Wie?“. '
            'Darauf antwortet ein einzelnes Wort, das sich nie verändert und '
            'keinen Begleiter hat. Welche Karte ist das?',
    check: 'Lass dein Wort im Satz „$sentence“ weg. Bleibt ein '
        'vollständiger Satz, dem nur die genauere Angabe fehlt? Dann war es '
        'das Umstandswort.',
    anchors: [sentence, 'wann, wo, wie?'],
    model:
        SentenceModel(sentence, question: ask ?? 'Wann? Wo? Wie?'),
  );
}

// ─── Vorvergangenheit ──────────────────────────────────────────────────

LumoTaskExplanation _pastPerfect(ExplainInput t, String inf, String pron) {
  final he = pron.toLowerCase();
  return Gk.build(
    t,
    way: 'Zwei Teile: Hilfswort und ge-Form',
    goal: 'Du suchst die Form von „$inf“ in der Vorvergangenheit: „$pron '
        '…“. Sie erzählt, was schon vorher geschehen ist.',
    s1: 'Die Vorvergangenheit besteht immer aus zwei Wörtern: einem '
        'Hilfswort und dem Mittelwort von „$inf“ mit „ge-“. Welche Karten '
        'haben zwei Wörter – und welche nur eines?',
    s2: 'Bilde zuerst die Vergangenheit: „$pron hat …“ oder „$pron ist …“ – '
        'was passt zu „$inf“? Für die Vorvergangenheit wird aus „hat“ dann '
        '„hatte“ und aus „ist“ wird „war“.',
    s3: 'Jetzt das Mittelwort: Es beginnt mit „ge-“ und endet auf „-t“ oder '
        '„-en“. Sag „$pron hat schon ge…“ oder „$pron ist schon ge…“ mit '
        '„$inf“. Welche Endung hörst du am Schluss?',
    check: 'Mach einen Satz: „Als ich ankam, … $he schon …“ Setz die zwei '
        'Wörter deiner Karte ein. Klingt die Form von „$inf“ darin richtig?',
    anchors: ['„$inf“', 'Vorvergangenheit', '$pron …'],
    model: SequenceModel([pron, 'hatte / war', 'ge…'], connector: '+'),
  );
}
