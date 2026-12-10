import 'explain_english_notes.dart';
import 'explain_science_build.dart';
import 'explain_text.dart';
import 'lumo_explain_guard.dart';
import 'lumo_explain_model.dart';

/// Englisch: Jedes Wort und jeder Satz des Wortschatzes hat eine eigene
/// Brücke (Klang, Alltagsstelle oder Merkbild). Beide Richtungen werden
/// erklärt, ohne die Übersetzung zu nennen.
LumoTaskExplanation? explainEnglish(ExplainInput t) {
  final b = WorldBuild(t);
  final p = t.prompt.trim();
  final builders = <LumoTaskExplanation? Function()>[
    () => _sentenceToGerman(b, p),
    () => _sentenceToEnglish(b, p),
    () => _wordToGerman(b, p),
    () => _wordToEnglish(b, p),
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

final _enDeSentence = RegExp(r'^Was bedeutet dieser Satz\? „(.+)“$');
final _deEnSentence = RegExp(r'^Wie heißt dieser Satz auf Englisch\? „(.+)“$');
final _enDeWord = RegExp(r'^Was bedeutet „(.+)“\?$');
final _deEnWord = RegExp(r'^Wie heißt „(.+)“ auf Englisch\?$');

const _themes = <String, String>{
  'Farben': 'Farben',
  'Zahlen': 'Zahlen',
  'Tiere': 'Tiere',
  'Schulsachen': 'Schule',
  'Begruessung': 'Grüßen und Höflichkeit',
  'Familie': 'Familie',
  'Körper': 'Körper',
  'Spielzeug': 'Spielsachen',
  'Wetter': 'Wetter',
  'Essen': 'Essen und Trinken',
  'Tageszeit': 'Tageszeiten',
  'Verben': 'Tunwörter',
  'Wochentage': 'Woche',
  'Hobbys': 'Hobbys',
  'Länder': 'Länder',
  'Alltagssätze': 'Alltag',
};

String _theme(ExplainInput t) => _themes[t.unit] ?? t.unit;

// ─── Englisches Wort, deutsche Karten ────────────────────────────────

LumoTaskExplanation? _wordToGerman(WorldBuild b, String p) {
  final m = _enDeWord.firstMatch(p);
  if (m == null) return null;
  final t = b.t;
  final en = m[1]!.trim();
  final note = englishNoteFor(en);
  final theme = _theme(t);
  final say = switch (note?.say ?? '') {
    '' => 'Hör beim Aussprechen genau hin.',
    '=' => 'Du sprichst es fast so, wie man es schreibt.',
    final s => 'Du sprichst es ungefähr „$s“.',
  };
  const ask = 'Welche Karten heißen auf Englisch sicher anders?';
  return b.make(
    way: ['Vom englischen Wort zum deutschen'],
    goal: ['Du suchst, was das englische „$en“ auf Deutsch bedeutet.'],
    s1: [
      '„$en“ ist Englisch und gehört zum Thema $theme. $say',
      '„$en“ ist Englisch und kommt aus dieser Einheit. $say',
    ],
    s2: [
      b.cards('Bei welchen weißt du sicher, dass sie auf Englisch anders '
          'heißen als „$en“? Leg sie in Gedanken weg.'),
    ],
    s3: [
      if (note != null) note.hook,
      'Erinnere dich an Lieder, Reime und Bilder aus der Englischstunde '
          'zum Thema $theme. Wo kam „$en“ vor, und was war dort zu sehen?',
      'Erinnere dich an Lieder, Reime und Bilder aus der Englischstunde. '
          'Wo kam „$en“ vor, und was war dort zu sehen?',
    ],
    check: [
      'Dreh es um: Wie heißt deine Karte auf Englisch? Kommst du wieder '
          'bei „$en“ an?',
    ],
    anchors: [en, 'Thema $theme'],
    model: CardsModel(en, t.choices, note: ask),
  );
}

// ─── Deutsches Wort, englische Karten ────────────────────────────────

LumoTaskExplanation? _wordToEnglish(WorldBuild b, String p) {
  final m = _deEnWord.firstMatch(p);
  if (m == null) return null;
  final t = b.t;
  // Steht das englische Wort schon in der Frage („Cousin oder Cousine“),
  // nennt Lumo nur den Teil, der es nicht verrät.
  final de = _shown(b, m[1]!.trim());
  final note = englishNoteFor(t.answer);
  final theme = _theme(t);
  const ask = 'Welche Karten bedeuten sicher etwas anderes?';
  return b.make(
    way: ['Vom deutschen Wort zum englischen'],
    goal: [
      'Du suchst das englische Wort für „$de“.',
      'Du suchst das englische Wort für das deutsche Wort in der Frage.',
    ],
    s1: [
      '„$de“ gehört zum Thema $theme. Gesucht ist, wie Kinder in England '
          'dazu sagen.',
      'Das Wort in der Frage gehört zum Thema $theme. Gesucht ist, wie '
          'Kinder in England dazu sagen.',
    ],
    s2: [
      b.cards('Sprich jede leise aus. Bei welchen weißt du sicher, dass '
          'sie nicht „$de“ bedeuten? Leg sie in Gedanken weg.'),
    ],
    s3: [
      if (note != null) note.toEnglish,
      'Erinnere dich an Lieder, Reime und Bilder aus der Englischstunde '
          'zum Thema $theme. Welches Wort hast du dort für „$de“ gehört?',
      'Erinnere dich an Lieder, Reime und Bilder aus der Englischstunde '
          'zum Thema $theme. Welches Wort hast du dort gehört?',
    ],
    check: [
      'Dreh es um: Was bedeutet deine Karte auf Deutsch? Kommst du wieder '
          'bei „$de“ an?',
      'Dreh es um: Was bedeutet deine Karte auf Deutsch? Passt das genau '
          'zur Frage?',
    ],
    anchors: [de, 'Thema $theme', 'auf Englisch'],
    model: CardsModel(de, t.choices, note: ask),
  );
}

final _nameParts = RegExp(r' oder |[()]');

String _shown(WorldBuild b, String german) {
  if (!LumoExplainGuard.leaks(b.t, german)) return german;
  for (final part in german.split(_nameParts)) {
    final name = part.trim();
    if (name.length >= 3 && !LumoExplainGuard.leaks(b.t, name)) return name;
  }
  return german;
}

// ─── Englischer Satz, deutsche Karten ────────────────────────────────

LumoTaskExplanation? _sentenceToGerman(WorldBuild b, String p) {
  final m = _enDeSentence.firstMatch(p);
  if (m == null) return null;
  final en = m[1]!.trim();
  final note = englishSentenceFor(en);
  final first = en.split(' ').first;
  final question = en.endsWith('?');
  const ask = 'Welches Wort aus dem englischen Satz erkennst du auf einer '
      'Karte wieder?';
  final focus = _focus(en, [note?.key ?? '', note?.nudge ?? '']);
  return b.make(
    way: ['Satz in bekannte Wörter zerlegen'],
    goal: ['Du suchst, was dieser englische Satz auf Deutsch bedeutet: „$en“'],
    s1: [
      if (note != null) note.key,
      question
          ? 'Der Satz „$en“ endet mit einem Fragezeichen. Jemand möchte '
              'also etwas wissen. Das erste Wort ist „$first“.'
          : 'Der Satz „$en“ ist keine Frage. Jemand sagt oder wünscht sich '
              'etwas. Das erste Wort ist „$first“.',
    ],
    s2: [b.cards(ask)],
    s3: [
      if (note != null) note.nudge,
      'Unterstreiche im Satz „$en“ jedes Wort, das du kennst. Sag sie auf '
          'Deutsch. Auf welcher Karte kommen sie alle vor?',
    ],
    check: [
      'Lies den englischen Satz Wort für Wort und zeig dabei auf deine '
          'Karte. Kommt jedes wichtige Wort darin vor?',
    ],
    anchors: [...focus, en],
    model: SentenceModel(en, focus: focus, question: 'Was heißt das?'),
  );
}

// ─── Deutscher Satz, englische Karten ────────────────────────────────

LumoTaskExplanation? _sentenceToEnglish(WorldBuild b, String p) {
  final m = _deEnSentence.firstMatch(p);
  if (m == null) return null;
  final t = b.t;
  final de = m[1]!.trim();
  final note = englishSentenceFor(t.answer);
  final question = de.endsWith('?');
  const ask = 'Welche englischen Wörter auf den Karten kennst du schon? '
      'Passen sie zum deutschen Satz?';
  final focus = _focus(de, [note?.backKey ?? '', note?.backNudge ?? '']);
  return b.make(
    way: ['Satz in bekannte Wörter zerlegen'],
    goal: ['Du suchst den englischen Satz für: „$de“'],
    s1: [
      if (note != null) note.backKey,
      question
          ? 'Der Satz „$de“ ist eine Frage. Auch die englische Karte muss '
              'mit einem Fragezeichen enden.'
          : 'Der Satz „$de“ ist keine Frage. Auch die englische Karte endet '
              'dann nicht mit einem Fragezeichen.',
    ],
    s2: [b.cards(ask)],
    s3: [
      if (note != null) note.backNudge,
      'Such im Satz „$de“ ein Wort, das du auf Englisch kennst. Auf '
          'welcher Karte steht dieses englische Wort?',
    ],
    check: [
      'Übersetze deine Karte Wort für Wort zurück ins Deutsche. Kommt '
          '„$de“ heraus?',
    ],
    anchors: [...focus, de, 'auf Englisch'],
    model: SentenceModel(de, focus: focus, question: 'Wie sagt man das?'),
  );
}

/// Wörter aus den Tipps, die wörtlich im Satz der Aufgabe stehen.
List<String> _focus(String sentence, List<String> tips) {
  final out = <String>[];
  for (final tip in tips) {
    for (final part in Ex.quoted(tip)) {
      if (part.length < 2 || out.contains(part)) continue;
      final found = RegExp(
        '(?<![A-Za-zÄÖÜäöüß])${RegExp.escape(part)}(?![A-Za-zÄÖÜäöüß])',
      ).hasMatch(sentence);
      if (found) out.add(part);
      if (out.length == 3) return out;
    }
  }
  return out;
}

// ─── Unbekannte Aufgabenform ─────────────────────────────────────────

LumoTaskExplanation _fallback(WorldBuild b, String p) {
  final t = b.t;
  final theme = _theme(t);
  final quoted = Ex.quoted(p);
  final item = quoted.isEmpty ? questionOf(p) : quoted.first;
  const ask = 'Welche Karten kennst du schon sicher?';
  return b.make(
    way: ['Bekannte Wörter zuerst'],
    goal: [
      'Du suchst die Karte, die in der anderen Sprache zu „$item“ passt.',
      'Du suchst die Karte, die in der anderen Sprache genau dasselbe sagt.',
    ],
    s1: [
      '„$item“ gehört zum Thema $theme. Sprich es einmal laut und '
          'deutlich aus.',
      'Die Aufgabe gehört zum Thema $theme. Sprich die Frage einmal laut '
          'und deutlich aus.',
    ],
    s2: [b.cards(ask)],
    s3: [
      'Erinnere dich an Lieder, Reime und Bilder aus der Englischstunde '
          'zum Thema $theme. Wo kam das Gesuchte vor?',
    ],
    check: [
      'Dreh es um: Übersetze deine Karte zurück. Kommst du wieder bei der '
          'Frage an?',
    ],
    anchors: [item, 'Thema $theme'],
    model: CardsModel(Ex.label(item), t.choices, note: ask),
  );
}
