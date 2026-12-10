import 'explain_german_grammar.dart';
import 'explain_german_kit.dart';
import 'explain_german_reading.dart';
import 'explain_german_spelling.dart';
import 'explain_german_words.dart';
import 'explain_german_writing.dart';
import 'explain_text.dart';
import 'lumo_explain_model.dart';

/// Deutsch, Lesen, Rechtschreibung und Schreiben: Erklärungen aus den Wörtern
/// der Aufgabe. Jede Stufe ist ein neuer Schritt; die Lösung wird nie genannt.
LumoTaskExplanation? explainGerman(ExplainInput t) {
  switch (t.subject) {
    case 'Rechtschreibung':
      return explainSpelling(t) ?? _fallback(t);
    case 'Deutsch':
      return explainGermanWords(t) ??
          explainGermanGrammar(t) ??
          _capitalNoun(t) ??
          explainSpelling(t) ??
          _fallback(t);
    case 'Lesen':
      return explainReading(t) ?? _fallback(t);
    case 'Schreiben':
      return explainWriting(t) ?? _fallback(t);
  }
  return null;
}

LumoTaskExplanation? _capitalNoun(ExplainInput t) {
  final m = RegExp(r'^Welches kleingeschriebene Namenwort musst du '
          r'verbessern\? „(.+)“$')
      .firstMatch(t.prompt.trim());
  return m == null ? null : explainCapitalNoun(t, m[1]!);
}

/// Unbekannte Aufgabenform: Erklärung aus den Wörtern in Anführungszeichen
/// und den Antwortkarten. Ohne beides gibt es nichts, worauf Lumo zeigen
/// könnte.
LumoTaskExplanation? _fallback(ExplainInput t) {
  final quoted = Ex.quoted(t.prompt);
  if (t.handwriting || t.choices.length < 2) return null;
  // Ohne ein Wort aus der Aufgabe bliebe nur ein allgemeiner Lesesatz. Dann
  // ist der bewährte Tipp der Einheit (etwa die Rechtschreibregel) besser.
  if (quoted.isEmpty) return null;
  final cards = Gk.cardsOder(t);
  if (cards.length > 150) return null;
  final focus = quoted.isNotEmpty && quoted.first.length <= 60
      ? '„${quoted.first}“'
      : null;
  return Gk.build(
    t,
    neutral: true,
    way: 'Aufgabe und Karten vergleichen',
    goal: focus != null
        ? 'Du suchst die Karte, die zu $focus passt: $cards.'
        : 'Du suchst die Karte, die zur Aufgabe passt: $cards.',
    s1: focus != null
        ? 'Lies die Aufgabe langsam und bleib bei $focus stehen. Sag mit '
            'eigenen Worten, was du damit tun sollst.'
        : 'Lies die Aufgabe langsam, Wort für Wort. Sag mit eigenen Worten, '
            'was du mit den Karten $cards tun sollst.',
    s2: 'Lies jetzt die Karten laut: $cards. Worin unterscheiden sie sich? '
        'Genau dort steckt die Entscheidung.',
    s3: focus != null
        ? 'Halte jede Karte einzeln neben $focus und sprich beides '
            'zusammen. Bei welcher Karte passt es – und woran merkst du '
            'das? Karten: $cards.'
        : 'Sprich die Aufgabe und danach jede Karte einzeln. Bei welcher '
            'Karte passt es – und woran merkst du das? Karten: $cards.',
    check: 'Erklär dir selbst, warum deine Karte passt und die anderen '
        'nicht. Karten: $cards.',
    anchors: [if (quoted.isNotEmpty) quoted.first, Gk.cardsLabel(t)],
    model: CardsModel(Ex.label(t.unit), t.choices),
  );
}
