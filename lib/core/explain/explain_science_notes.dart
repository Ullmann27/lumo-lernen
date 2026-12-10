import 'explain_science_notes_alltag.dart';
import 'explain_science_notes_mensch.dart';
import 'explain_science_notes_natur.dart';
import 'explain_science_notes_tiere.dart';
import 'explain_science_notes_welt.dart';

/// Lumos eigener Denkanstoß zu genau einer Sachfrage.
class SciNote {
  const SciNote(this.key, this.meaning, this.ask, this.nudge,
      [this.check = '']);

  /// Das entscheidende Wort oder die entscheidende Angabe der Frage.
  final String key;

  /// Stufe 1: was dieses Wort bedeutet, kindgerecht, ohne die Lösung.
  final String meaning;

  /// Stufe 2: Leitfrage, mit der das Kind alle Antwortkarten durchgeht.
  final String ask;

  /// Stufe 3: gezielter Wissens- oder Denkanstoß, fast am Ziel.
  final String nudge;

  /// Wie das Kind seine Idee prüft. Leer: allgemeiner Prüfsatz zum
  /// Schlüsselwort.
  final String check;
}

/// Alle Einträge, Schlüssel ist der Fragetext. Bei Diagrammaufgaben ist es
/// die letzte Zeile, die eigentliche Frage.
final Map<String, SciNote> scienceNotes = {
  ...scienceNotesTiere,
  ...scienceNotesNatur,
  ...scienceNotesMensch,
  ...scienceNotesAlltag,
  ...scienceNotesWelt,
};

const _journey = 'Lumos Österreich-Reise: ';

/// Eintrag zu einer Frage oder null, wenn sie noch keinen eigenen hat.
SciNote? scienceNoteFor(String prompt) {
  var p = prompt.trim();
  if (p.startsWith(_journey)) p = p.substring(_journey.length).trim();
  return scienceNotes[p] ?? scienceNotes[p.split('\n').last.trim()];
}
