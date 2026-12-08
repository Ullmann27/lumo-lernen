// Entscheidung, wann die Tafel-Nachhilfe (statt der festen Übungsstunde oder
// einer Server-Frage) eine Äußerung des Kindes übernimmt. Eine Stelle für
// getippten Text UND Sprache: beides läuft im Anrufbildschirm durch
// _handleText, also durch dieselbe Erkennung.
import '../lumo_call/lumo_call_dialogue.dart';

/// „Wie merke ich mir …?“, „zeig mir den Trick“ – ausdrückliche Bitte um eine
/// Merkhilfe statt der normalen Übungsstunde.
final lumoMerkBitte = RegExp(
    r'merk|trick|eselsbr|wie lern|wie kann ich mir|zeig.*tafel|aufzeichnen|aufmalen',
    caseSensitive: false);

/// Soll die Tafel-Nachhilfe die Äußerung zuerst prüfen?
bool lumoTafelPruefen(LumoCallIntentKind kind, String raw) => switch (kind) {
      LumoCallIntentKind.unknown || LumoCallIntentKind.unclear => true,
      LumoCallIntentKind.startLesson => lumoMerkBitte.hasMatch(raw),
      _ => false,
    };
