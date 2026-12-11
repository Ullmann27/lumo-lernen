import 'explain_english_sentences.dart';
import 'explain_english_words_alltag.dart';
import 'explain_english_words_ich.dart';
import 'explain_english_words_welt.dart';

/// Lumos eigene Brücke zu genau einem englischen Wort.
class EnNote {
  const EnNote(this.say, this.hook, [this.back = '']);

  /// So klingt das englische Wort in deutscher Schreibweise. „=“ heißt: fast
  /// so, wie man es schreibt. Leer: keine Lautschrift, weil sie dem deutschen
  /// Wort gleicht.
  final String say;

  /// Stufe 3, wenn das englische Wort in der Frage steht: Klang-Brücke zum
  /// Deutschen, Alltagsstelle oder Merkbild, ohne das deutsche Wort. Fehlt
  /// [back], gilt der Text für beide Richtungen und nennt auch das englische
  /// Wort nicht.
  final String hook;

  /// Stufe 3, wenn das deutsche Wort in der Frage steht: führt zum englischen
  /// Wort, ohne es zu nennen.
  final String back;

  /// Brücke für die Richtung Deutsch → Englisch.
  String get toEnglish => back.isEmpty ? hook : back;
}

/// Lumos eigene Hilfen zu genau einem englischen Satz.
class EnSentence {
  const EnSentence(this.key, this.nudge, this.backKey, this.backNudge);

  /// Stufe 1, englischer Satz in der Frage: das wichtige Wort darin.
  final String key;

  /// Stufe 3, englischer Satz in der Frage: der Rest des Satzes.
  final String nudge;

  /// Stufe 1, deutscher Satz in der Frage.
  final String backKey;

  /// Stufe 3, deutscher Satz in der Frage.
  final String backNudge;
}

/// Alle Wörter, Schlüssel ist das englische Wort wie im Wortschatz.
const Map<String, EnNote> englishNotes = {
  ...englishNotesIch,
  ...englishNotesAlltag,
  ...englishNotesWelt,
};

EnNote? englishNoteFor(String english) => englishNotes[english.trim()];

EnSentence? englishSentenceFor(String english) =>
    englishSentences[english.trim()];
