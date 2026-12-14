import 'explain_german_kit.dart';
import 'explain_german_words.dart';
import 'explain_text.dart';
import 'lumo_explain_model.dart';

/// Lesen: Wörter zur Beschreibung, Fragen zu kurzen Texten, Bild und Wort,
/// Sätze in die richtige Reihenfolge bringen.
LumoTaskExplanation? explainReading(ExplainInput t) {
  final p = t.prompt.trim();
  RegExpMatch? m;
  m = RegExp(r'^Schau genau: (.+)\nWelches Wort passt zu diesem Bild\?$')
      .firstMatch(p);
  if (m != null) return explainPictureWord(t, m[1]!.trim());
  m = RegExp(r'^Lies: (.+)\nWelches Wort passt\?$').firstMatch(p);
  if (m != null) return _riddleWord(t, m[1]!.trim());
  m = RegExp(r'^Die Sätze sind durcheinander: (.+)\nWas passiert (.+)\?$',
          dotAll: true)
      .firstMatch(p);
  if (m != null) return _order(t, m[2]!.trim());
  final cut = p.lastIndexOf('\n');
  if (cut > 0 && cut < p.length - 1) {
    final text = p.substring(0, cut).replaceAll('\n', ' ').trim();
    final question = p.substring(cut + 1).trim();
    if (text.isNotEmpty && question.isNotEmpty) {
      return _textQuestion(t, text, question);
    }
  }
  return null;
}

// ─── Wörter lesen ──────────────────────────────────────────────────────

LumoTaskExplanation _riddleWord(ExplainInput t, String description) {
  final cards = Gk.cardsUnd(t);
  var prefix = t.choices.isEmpty ? '' : t.choices.first;
  for (final c in t.choices) {
    var i = 0;
    while (i < prefix.length && i < c.length && prefix[i] == c[i]) {
      i++;
    }
    prefix = prefix.substring(0, i);
  }
  final sameStart = prefix.isNotEmpty;
  return Gk.build(
    t,
    way: 'Beschreibung mit jedem Wort prüfen',
    goal: 'Du suchst das Wort, das zur Beschreibung passt: „$description“',
    s1: 'Lies die Beschreibung langsam: „$description“ Mach die Augen zu '
        'und stell dir das Ding vor. Was könnte das sein?',
    s2: sameStart
        ? 'Achtung, die Karten $cards sehen sich ähnlich: Alle beginnen '
            'mit „$prefix“. Lies jede Karte langsam bis zum letzten '
            'Buchstaben.'
        : 'Achtung, die Karten $cards sehen sich ähnlich. Lies jede Karte '
            'langsam vom ersten bis zum letzten Buchstaben.',
    s3: 'Stell dir zu jeder Karte das Ding vor: $cards. Sag bei jedem Ding '
        'den Satz „$description“ Bei welchem Ding stimmt der Satz?',
    check: 'Lies deine Karte noch einmal Buchstabe für Buchstabe. Sag dann '
        'die Beschreibung dazu: „$description“ Passt beides zusammen?',
    anchors: [description, Gk.cardsLabel(t)],
    model: CardsModel(Ex.label(description), t.choices,
        note: 'Welches Ding ist gemeint?'),
  );
}

// ─── Fragen zu einem Text ──────────────────────────────────────────────

const _small = <String>{
  'der', 'die', 'das', 'den', 'dem', 'des', 'ein', 'eine', 'einen', 'einem',
  'einer', 'und', 'oder', 'aber', 'ist', 'sind', 'war', 'hat', 'haben', 'wird',
  'was', 'wer', 'wie', 'wo', 'wann', 'warum', 'wohin', 'woher', 'womit',
  'wozu', 'wem', 'wen', 'welche', 'welcher', 'welches', 'welchen', 'worauf',
  'woran', 'woraus', 'wofür', 'wohl', 'im', 'in', 'am', 'an', 'auf', 'aus',
  'mit', 'zu', 'zum', 'zur', 'von', 'vom', 'für', 'bei', 'nach', 'vor', 'um',
  'er', 'sie', 'es', 'ihn', 'ihm', 'ihr', 'ihre', 'ihren', 'sein', 'seine',
  'seinen', 'sich', 'man', 'nicht', 'noch', 'auch', 'dann', 'danach', 'dort',
  'macht', 'machen', 'tut', 'tun', 'gerade', 'passiert', 'geschieht', 'los',
  'zuerst', 'zuletzt', 'bald', 'viele', 'viel', 'alle', 'kann', 'will',
  'soll', 'muss', 'möchte', 'du', 'ich', 'wir', 'denn', 'weil', 'wenn', 'als',
  'so', 'nun', 'da', 'hier', 'wieder', 'gibt', 'geht', 'kommt', 'steht',
};

bool _same(String a, String b) {
  final x = a.toLowerCase(), y = b.toLowerCase();
  if (x == y) return true;
  if (x.length < 4 || y.length < 4) return false;
  final n = x.length < y.length ? x.length : y.length;
  final need = n <= 5 ? 4 : n - 2;
  return x.substring(0, need) == y.substring(0, need);
}

List<String> _content(String text) => [
      for (final w in Gk.words(text))
        if (w.length >= 3 && !_small.contains(w.toLowerCase())) w,
    ];

/// „ersten Satz“, „letzten Satz“ … zum Einsetzen nach „im“ oder „den“.
String _ordinal(int index, int count) {
  if (count == 1) return 'Satz';
  if (index == 0) return 'ersten Satz';
  if (index == count - 1) return 'letzten Satz';
  const names = ['ersten', 'zweiten', 'dritten', 'vierten', 'fünften'];
  return index < names.length ? '${names[index]} Satz' : 'mittleren Satz';
}

/// Alle Karten mit „oder“, samt Schlusspunkt, wenn die letzte Karte keinen
/// eigenen Satzschluss hat.
String _cardsEnd(ExplainInput t) {
  final list = Gk.cardsOder(t);
  final last = t.choices.isEmpty ? '' : t.choices.last.trim();
  return RegExp(r'[.!?]$').hasMatch(last) ? list : '$list.';
}

/// Wonach das Fragewort fragt.
String _asks(String question) {
  final q = question.toLowerCase();
  final first = Gk.words(question).isEmpty ? '' : Gk.words(question).first;
  String say(String what) => 'Die Frage beginnt mit „$first“: $what';
  if (q.startsWith('wie viele') || q.startsWith('wie viel')) {
    return 'Die Frage beginnt mit „Wie viele“: Gesucht ist eine Anzahl.';
  }
  if (q.startsWith('wie lange')) {
    return 'Die Frage beginnt mit „Wie lange“: Gesucht ist eine Dauer.';
  }
  if (q.startsWith('warum') || q.startsWith('wieso') || q.startsWith('weshalb')) {
    return say('Gesucht ist ein Grund.');
  }
  if (q.startsWith('wozu') || q.startsWith('wofür')) {
    return say('Gesucht ist ein Zweck – wofür etwas gut ist.');
  }
  if (q.startsWith('wohin')) return say('Gesucht ist ein Ziel.');
  if (q.startsWith('woher')) return say('Gesucht ist, von wo etwas kommt.');
  if (q.startsWith('womit')) {
    return say('Gesucht ist ein Ding, das jemand benutzt.');
  }
  if (q.startsWith('woraus')) {
    return say('Gesucht ist ein Ding oder ein Stoff.');
  }
  if (q.startsWith('wie fühl')) {
    return say('Gesucht ist ein Gefühl.');
  }
  if (q.startsWith('worauf') || q.startsWith('woran')) {
    return say('Gesucht ist eine Sache, um die es dabei geht.');
  }
  if (q.startsWith('wo ')) return say('Gesucht ist ein Ort.');
  if (q.startsWith('wann')) return say('Gesucht ist eine Zeit.');
  if (q.startsWith('wer')) return say('Gesucht ist eine Person oder ein Tier.');
  if (q.startsWith('wem')) {
    return say('Gesucht ist, für wen etwas ist oder wer etwas bekommt.');
  }
  if (q.startsWith('wen')) return say('Gesucht ist eine Person oder ein Tier.');
  if (q.startsWith('wie')) {
    return say('Gesucht ist, wie etwas ist oder wie etwas gemacht wird.');
  }
  if (q.startsWith('welche')) {
    final w = Gk.words(question);
    return w.length > 1 && w[1][0] != w[1][0].toLowerCase()
        ? 'Die Frage beginnt mit „${w[0]} ${w[1]}“. Achte im Text auf alles, '
            'was zu „${w[1]}“ passt.'
        : say('Gesucht ist eine bestimmte Sache aus mehreren.');
  }
  if (q.startsWith('was')) {
    return say('Gesucht ist eine Sache oder etwas, das geschieht.');
  }
  if (q.startsWith('ist ') || q.startsWith('hat ') || q.startsWith('kann ')) {
    return 'Auf diese Frage kannst du mit Ja oder Nein antworten und es mit '
        'dem Text begründen.';
  }
  return 'Lies die Frage Wort für Wort, bevor du im Text suchst.';
}

LumoTaskExplanation _textQuestion(
    ExplainInput t, String text, String question) {
  final sentences = Gk.sentences(text);
  final parts = sentences.isEmpty ? [text] : sentences;
  final qWords = _content(question);
  final aWords = _content(t.answer);
  final textWords = Gk.words(text);

  // Wörter der Frage, so wie sie im Text stehen.
  final found = <String>[];
  for (final q in qWords) {
    final hit = textWords.firstWhere(
      (w) => w.toLowerCase() == q.toLowerCase(),
      orElse: () => textWords.firstWhere((w) => _same(w, q), orElse: () => ''),
    );
    if (hit.isNotEmpty && !found.contains(hit)) found.add(hit);
  }
  final literalShare = aWords.isEmpty
      ? 0.0
      : aWords.where((a) => textWords.any((w) => _same(w, a))).length /
          aWords.length;
  final guess = question.contains('wohl') || literalShare < 0.6;

  // Satz, in dem die Stelle steht.
  var best = 0, bestScore = -1;
  for (var i = 0; i < parts.length; i++) {
    final words = Gk.words(parts[i]);
    var score = 0;
    for (final q in qWords) {
      if (words.any((w) => _same(w, q))) score += 1;
    }
    for (final a in aWords) {
      if (words.any((w) => _same(w, a))) score += 2;
    }
    if (score >= bestScore) {
      best = i;
      bestScore = score;
    }
  }
  final where = 'im ${_ordinal(best, parts.length)}';
  final whereAcc = 'den ${_ordinal(best, parts.length)}';
  final evidence = Gk.words(parts[best]);
  // Satz, in dem die meisten Wörter der Frage stehen.
  var keyAt = best, keyScore = 0;
  for (var i = 0; i < parts.length; i++) {
    final words = Gk.words(parts[i]);
    final score = found.where(words.contains).length;
    if (score > keyScore) {
      keyAt = i;
      keyScore = score;
    }
  }
  final inEvidence = [
    for (final f in found)
      if (evidence.contains(f)) f,
  ];
  final keyWords = Gk.words(parts[keyAt]);
  final keys = (inEvidence.isNotEmpty
          ? inEvidence
          : [
              for (final f in found)
                if (keyWords.contains(f)) f,
            ])
      .take(3)
      .toList();
  final elsewhere = inEvidence.isEmpty && keys.isNotEmpty && keyAt != best;
  final keyList = Ex.und(keys.map(Ex.q).toList());
  final signal = RegExp(r'\b(zuerst|zuletzt|danach|vorher|am Ende|am Anfang)\b')
      .firstMatch(question)?[0];
  final signalTip = switch (signal) {
    'zuletzt' || 'am Ende' => ' Achte auf „$signal“: Es geht um den Schluss.',
    'zuerst' || 'am Anfang' => ' Achte auf „$signal“: Es geht um den Anfang.',
    'danach' => ' Achte auf „danach“: Es geht um das, was später kommt.',
    'vorher' => ' Achte auf „vorher“: Es geht um das, was früher war.',
    _ => '',
  };
  final asks = _asks(question);
  final cardsEnd = _cardsEnd(t);
  final focus = [
    for (final f in found.take(4))
      if (!Gk.hasPhrase(t.answer, f)) f,
  ];
  final model = SentenceModel(text, focus: focus, question: question);
  final anchors = [question, ...keys.take(2)];

  if (guess) {
    // Hinweise: Sätze, die nicht bloß die Frage wiederholen.
    final scored = <int, int>{
      for (var i = 0; i < parts.length; i++)
        i: Gk.words(parts[i])
                .where((w) => qWords.any((q) => _same(w, q)))
                .length -
            2 *
                Gk.words(parts[i])
                    .where((w) => aWords.any((a) => _same(w, a)))
                    .length,
    };
    final order = [for (var i = 0; i < parts.length; i++) i]
      ..sort((a, b) => scored[a]!.compareTo(scored[b]!));
    final clues = (order.take(parts.length > 2 ? 2 : parts.length).toList()
          ..sort())
        .map((i) => parts[i])
        .toList();
    final clueText = clues
        .map((c) => Ex.q(c.replaceAll(RegExp('[„“]'), '')))
        .join(' und ');

    return Gk.build(
      t,
      way: 'Hinweise im Text sammeln',
      goal: 'Du suchst die Karte, die zum Text passt: „$question“ Das steht '
          'nicht wörtlich da – du erschließt es aus Hinweisen.',
      s1: [
        '$asks$signalTip Im Text steht das nicht Wort für Wort. Lies ihn '
            'wie ein Detektiv und such nach Hinweisen.',
        '$asks Im Text steht das nicht Wort für Wort. Lies ihn wie ein '
            'Detektiv und such nach Hinweisen.',
        'Im Text steht die Lösung nicht Wort für Wort. Lies ihn wie ein '
            'Detektiv und such nach Hinweisen zur Frage „$question“',
      ],
      s2: [
        if (parts.length == 1)
          'Der Text hat nur einen Satz: $clueText Überleg: Wann passiert so '
              'etwas? Was war wohl vorher – oder was kommt gleich danach?',
        if (parts.length == 1)
          'Der Text hat nur einen Satz. Überleg: Wann passiert so etwas? '
              'Was war wohl vorher – oder was kommt gleich danach?',
        'Wichtige Hinweise im Text: $clueText Was verraten dir diese '
            'Sätze? Sag es mit eigenen Worten.',
        'Lies jeden Satz im Text einzeln. Frag dich nach jedem Satz: Was '
            'verrät er mir für die Frage „$question“?',
      ],
      s3: [
        'Prüf jede Karte mit den Hinweisen: $cardsEnd Welche Karte passt '
            'zu allem, was im Text steht – und welche widerspricht einem '
            'Satz?',
        'Lies jede Karte und danach noch einmal den Text. Passt die Karte '
            'zu jedem Satz, oder widerspricht sie einem Hinweis? Frage: '
            '„$question“',
      ],
      check: [
        'Begründe deine Karte mit dem Text: „Das passt, weil im Text steht: '
            '…“ Findest du einen Satz, der deine Karte stützt? Frage: '
            '„$question“',
        'Begründe deine Karte mit dem Text: „Das passt, weil im Text steht: '
            '…“ Findest du einen Satz, der deine Karte stützt?',
      ],
      anchors: anchors,
      model: model,
    );
  }

  final single = parts.length == 1;
  final cardsThere = [
    for (final c in t.choices)
      if (Gk.hasPhrase(parts[best], c)) c,
  ];
  final begin = evidence.take(2).join(' ');
  final near = inEvidence.isNotEmpty ? inEvidence.first : '';
  final Object s2, s3;
  if (single) {
    s2 = keys.isEmpty
        ? 'Lies den Satz noch einmal langsam: „$text“ Welcher Teil davon '
            'passt zur Frage „$question“?'
        : keys.length == 1
            ? 'Such im Satz das Wort aus der Frage: $keyList. Deck es mit '
                'dem Finger zu. Welche Wörter bleiben übrig?'
            : 'Such im Satz die Wörter aus der Frage: $keyList. Deck sie '
                'mit dem Finger zu. Welche Wörter bleiben übrig?';
    s3 = [
      'Im Satz „$text“ steckt mehr als eine Angabe. Die Frage „$question“ '
          'will nur eine davon wissen. Welche übrigen Wörter antworten '
          'darauf? Karten: $cardsEnd',
      'Der Satz sagt mehr als eine Sache. Die Frage „$question“ will nur '
          'eine davon wissen. Welche Wörter im Satz antworten genau '
          'darauf?',
    ];
  } else {
    final it = keys.length == 1 ? 'das Wort' : 'die Wörter';
    s2 = keys.isEmpty
        ? 'Die Wörter der Frage stehen nicht genau so im Text. Lies $where '
            'nach: Dort geht es um dasselbe wie in der Frage „$question“'
        : elsewhere
            ? 'Such im Text $keyList. Du findest $it im '
                '${_ordinal(keyAt, parts.length)}. Die Stelle, die du '
                'brauchst, steht aber $where. Der Text hat ${parts.length} '
                'Sätze.'
            : 'Geh mit dem Finger durch den Text und such $keyList. Du '
                'findest $it $where. Der Text hat ${parts.length} Sätze.';
    s3 = [
      if (cardsThere.length >= 2 && near.isNotEmpty)
        'Achtung: ${Ex.cap(where)} stehen mehrere Karten: '
            '${Ex.und(cardsThere.map(Ex.q).toList())}. Lies genau, welche '
            'davon direkt bei „$near“ steht.',
      'Lies $whereAcc ganz langsam. Er beginnt mit „$begin …“. Welche '
          'Karte sagt dasselbe wie dieser Satz? Karten: $cardsEnd',
      'Lies $whereAcc ganz langsam, Wort für Wort. Welche Karte sagt '
          'dasselbe wie dieser Satz? Karten: $cardsEnd',
      'Lies $whereAcc ganz langsam, Wort für Wort. Welche Karte sagt '
          'dasselbe wie dieser Satz? Frage: „$question“',
    ];
  }
  return Gk.build(
    t,
    way: 'Die Stelle im Text finden',
    goal: 'Du suchst im Text die Stelle, die auf die Frage „$question“ '
        'antwortet.',
    s1: [
      if (keys.isNotEmpty)
        '$asks$signalTip Merk dir aus der Frage: $keyList.',
      '$asks$signalTip Lies die Frage noch einmal: „$question“',
      '$asks Lies die Frage noch einmal ganz genau.',
    ],
    s2: s2,
    s3: s3,
    check: [
      'Zeig mit dem Finger auf die Stelle im Text. Lies sie und danach '
          'deine Karte: Sagen beide dasselbe? Dann passt sie zur Frage '
          '„$question“',
      'Zeig mit dem Finger auf die Stelle im Text. Lies sie und danach '
          'deine Karte: Sagen beide dasselbe?',
    ],
    anchors: anchors,
    model: model,
  );
}

// ─── Reihenfolge ───────────────────────────────────────────────────────

LumoTaskExplanation _order(ExplainInput t, String position) {
  final shown = t.choices;
  // Reihenfolge wie in der Aufgabe gedruckt (durcheinander).
  final printed = [...shown]
    ..sort((a, b) => t.prompt.indexOf(a).compareTo(t.prompt.indexOf(b)));
  final cut = t.solution.indexOf(':');
  final truth = cut < 0
      ? <String>[]
      : [
          for (final s in t.solution.substring(cut + 1).split('→'))
            if (s.trim().isNotEmpty) s.trim(),
        ];
  final known = truth.length == printed.length &&
      truth.every((s) => printed.contains(s));
  final k = position.contains('zuerst')
      ? 0
      : position.contains('zuletzt')
          ? printed.length - 1
          : 1;
  final spot = k == 0
      ? 'am Anfang'
      : k == printed.length - 1
          ? 'am Schluss'
          : 'in der Mitte';
  // Zwei Sätze zum Vergleichen, in der gedruckten Reihenfolge.
  var pair = printed.take(2).toList();
  if (known && truth.length >= 3) {
    final from = k == truth.length - 1 ? truth.length - 2 : 0;
    pair = [truth[from], truth[from + 1]]
      ..sort((a, b) => printed.indexOf(a).compareTo(printed.indexOf(b)));
  }
  // Ein Wort, das auf etwas schon Genanntes zeigt.
  final pointer = RegExp(
      r'\b(ihn|ihm|ihnen|damit|darin|darauf|dann|danach|dort|sie|es|er)\b');
  String? late, word;
  for (final s in printed) {
    final body = s.split(' ').skip(1).join(' ');
    final m = pointer.firstMatch(body);
    if (m != null && (!known || truth.first != s)) {
      late = s;
      word = m[0];
      break;
    }
  }
  final all = printed.map(Ex.q).join(' ');
  final rule = switch (k) {
    0 => 'Für den Anfang gilt: Davor muss noch nichts geschehen sein. Prüf '
        'jeden Satz: Braucht er etwas, das erst in einem anderen Satz '
        'geschieht?',
    1 => 'Finde zuerst den Anfang und den Schluss der kleinen Geschichte. '
        'Der Satz, der übrig bleibt, steht in der Mitte. Welcher ist das?',
    _ => 'Für den Schluss gilt: Alles andere ist dann schon geschehen. '
        'Welcher Satz geht erst, wenn die anderen vorbei sind?',
  };
  return Gk.build(
    t,
    way: 'Anfang, Mitte, Schluss ordnen',
    goal: 'Du suchst den Satz, der $spot der kleinen Geschichte steht: Was '
        'passiert $position?',
    s1: [
      'Lies alle Sätze: $all Stell dir die Geschichte wie einen kleinen '
          'Film vor. Die Sätze sind durcheinander.',
      'Lies alle Sätze langsam. Sie sind durcheinander. Stell dir die '
          'Geschichte wie einen kleinen Film vor: Was passiert $position?',
    ],
    s2: [
      'Vergleiche zwei Sätze: ${Ex.q(pair[0])} und ${Ex.q(pair[1])} Was '
          'davon muss früher geschehen, damit das andere überhaupt geht?',
      'Nimm immer zwei Sätze und frag: Was davon muss früher geschehen, '
          'damit das andere überhaupt geht? Die Sätze sind durcheinander.',
    ],
    s3: [
      if (late != null)
        'Im Satz ${Ex.q(late)} steht „$word“. Dieses Wort zeigt auf etwas, '
            'das vorher schon genannt wurde. Dieser Satz kann also nicht '
            'der Anfang sein. Was passiert $position?',
      rule,
    ],
    check: 'Erzähl die Sätze in deiner Reihenfolge: „Zuerst …, dann …, zum '
        'Schluss …“ Klingt die Geschichte sinnvoll? Steht dein Satz $spot?',
    anchors: ['Was passiert $position?', 'Anfang · Mitte · Schluss'],
    model: SequenceModel(printed, connector: '?'),
  );
}
