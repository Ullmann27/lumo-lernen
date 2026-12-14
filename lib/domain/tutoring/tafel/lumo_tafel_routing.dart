// Entscheidung, wann die Tafel-Nachhilfe (statt der festen Übungsstunde oder
// einer Server-Frage) eine Äußerung des Kindes übernimmt. Eine Stelle für
// getippten Text UND Sprache: beides läuft im Anrufbildschirm durch
// _handleText, also durch dieselbe Erkennung.
import '../lumo_call/lumo_call_dialogue.dart';
import 'lumo_aufgaben_erkennung.dart';

/// „Wie merke ich mir …?“, „zeig mir den Trick“ – ausdrückliche Bitte um eine
/// Merkhilfe statt der normalen Übungsstunde.
final lumoMerkBitte = RegExp(
    r'merk|trick|eselsbr|wie lern|wie kann ich mir|zeig.*tafel|aufzeichnen|aufmalen',
    caseSensitive: false);

/// Soll die Tafel-Nachhilfe die Äußerung zuerst prüfen?
bool lumoTafelPruefen(LumoCallIntentKind kind, String raw) => switch (kind) {
      LumoCallIntentKind.unknown || LumoCallIntentKind.unclear => true,
      LumoCallIntentKind.startLesson =>
        lumoMerkBitte.hasMatch(raw) || lumoSchrittBitte.hasMatch(raw),
      _ => false,
    };

/// Eine ausdrücklich gestellte Grammatikfrage darf eine alte Übungsfrage
/// unterbrechen. Ein einzelnes Antwortwort wie „Verb“ bleibt eine Antwort.
bool lumoIstGrammatikFrage(String raw) {
  final asks = RegExp(
    r'\?|(?:^|\s)(?:hilf|helfen|hilfe|erklär|erklaer|unterschied|finde|zeig|such|was ist|was sind|wie funktioniert)',
    caseSensitive: false,
  );
  if (!asks.hasMatch(raw)) return false;
  final aufgabe = lumoErkenneAufgabe(raw);
  return aufgabe is LumoWortartAufgabe ||
      aufgabe is LumoSatzgliedAufgabe ||
      aufgabe is LumoPraedikatAdjektivVergleich;
}
