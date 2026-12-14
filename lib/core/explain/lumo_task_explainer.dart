import 'explain_english.dart';
import 'explain_german.dart';
import 'explain_logic.dart';
import 'explain_math.dart';
import 'explain_science.dart';
import 'lumo_explain_guard.dart';
import 'lumo_explain_model.dart';

export 'lumo_explain_model.dart';

/// Baut zu einer Aufgabe Lumos eigene Erklärung: Ziel, drei Tipps, Prüfschritt
/// und ein Holo-Bild aus den Zahlen und Wörtern genau dieser Aufgabe.
///
/// Liefert null, wenn die Aufgabe keine bekannte Form hat. Dann bleibt der
/// bisherige Tipp bestehen. Eine Erklärung, die die Lösung verraten würde,
/// wird nie ausgegeben.
class LumoTaskExplainer {
  const LumoTaskExplainer();

  LumoTaskExplanation? explain(ExplainInput task) {
    final LumoTaskExplanation? built;
    try {
      built = switch (task.subject) {
        'Mathematik' => explainMath(task),
        'Deutsch' ||
        'Lesen' ||
        'Rechtschreibung' ||
        'Schreiben' =>
          explainGerman(task),
        'Sachunterricht' => explainScience(task),
        'Englisch' => explainEnglish(task),
        'Logik' => explainLogic(task),
        _ => null,
      };
    } catch (error) {
      // Eine unerwartete Aufgabenform darf die Hilfe nie zum Absturz bringen.
      assert(() {
        throw StateError('Erklärung zu „${task.prompt}“ schlug fehl: $error');
      }());
      return null;
    }
    if (built == null || !LumoExplainGuard.safe(task, built)) return null;
    return built;
  }
}
