# LUMO B – „Rechnen visuell erklärt“: Animations- und Stimm-Ebene

Stand: 01.12.2026, Lumo B. Branch `lumo-b/rechnen-visuell`, Basis
`integration/lumo-grok-20261201` @ `29c16a35`, Draft-PR #596.
**Hängt von A's Draft-PR #599** (`lumo-a/erklaerschritte-modell` @ `02eb5473`) ab;
dessen zwei Commits sind per `git merge` (ohne Force, A's Dateien unverändert)
in diesem Branch enthalten. Nicht mergen ohne Freigabe.

## Abgrenzung

- Didaktik (Rechenwege, Schritte, Sprechtexte, Mitmach-Fragen) kommt von **A**
  (`lib/domain/tutoring/erklaer_schritte.dart`, `erklaer_beispiele.dart`).
  B erfindet keine Rechenwege und ändert A's Dateien nicht.
- Die vorhandene Nachhilfe bleibt vollständig erhalten. B **ergänzt** nur:
  `git diff origin/integration/lumo-grok-20261201 | grep '^-'` ergibt 0
  entfernte Zeilen (gesamt und in `lib/features/tutoring`).
- Werkzeugentscheid Leitung (15:24): Animation mit AnimationController und
  CustomPainter; **kein** Geräte-TTS/flutter_tts/LumoVoice-TTS für diese
  Erklärung; Audio über audioplayers mit austauschbaren Dateien, sonst
  Text-only; kein Lottie/Rive.

## Dateien (neu, alle unter `lib/features/tutoring/rechnen_visuell/`)

| Datei | Inhalt |
| --- | --- |
| `lumo_rechenweg_player.dart` | `LumoRechenwegPlayer` spielt eine `Erklaerung` (A) über `geordnet` ab. Bewertet nichts selbst. |
| `lumo_erklaer_bild_animation.dart` | `LumoErklaerSzene` (rein) + `LumoErklaerBildAnimation` (AnimationController) + ein CustomPainter je Materialart: `LumoPlaettchenMaler`, `LumoBuendelMaler`, `LumoStrahlMaler`, `LumoPunkteMaler`, `LumoZerlegenMaler`. |
| `lumo_erklaer_audio.dart` | Schnittstelle `LumoErklaerStimme` (`sprich(schluessel, text)`, `stopp()`), `LumoErklaerStimmeStumm` (Text-only, Standard), `LumoErklaerStimmeAssets` (audioplayers, Asset pro Schlüssel). |
| `lumo_erklaer_aufnahmen.dart` | Zuordnung Schlüssel → Asset für A's fünf Beispiele (generiert). |
| `lumo_rechenweg_visuell_seite.dart` | Seite + `lumoErklaerAntwortPruefen` (nur `MitmachFrage.pruefe` bzw. richtige Option der Nachhilfe-Aktion) + `lumoRechenwegVisuellStarten(context, plan)` über `Erklaerung.ausPlan`. |

Ergänzt (nur Zeilen hinzugefügt):
- `lib/features/tutoring/lumo_nachhilfe_screen.dart`: neuer Parameter
  `rechenwegVisuell` (Standard `false`) und Knopf „Schritt für Schritt mit Lumo
  ansehen“ (`nachhilfe-rechenweg-visuell`) unter Lumos Sprechblase; nicht in der
  Verständnisprüfung (Stufe 5). Öffnet denselben Plan in der neuen Seite.
- `lib/features/learning/learning_content.dart`: `rechenwegVisuell: true` beim
  Öffnen der Mathe-Nachhilfe.
- `pubspec.yaml`: Asset-Ordner `assets/audio/voice/erklaer/`.
- `assets/audio/voice/erklaer/*.m4a`: 55 Aufnahmen (~0,9 MB), Herkunft in
  `docs/handover/LUMO-B-RECHNEN-VISUELL-AUDIO-HERKUNFT-20261201.md`.

## Schnittstelle des Players

```dart
LumoRechenwegPlayer({
  required Erklaerung erklaerung,             // A's Modell
  required LumoMitmachAuswertung onAntwort,   // Aufrufer bewertet
  LumoErklaerStimme stimme = const LumoErklaerStimmeStumm(),
  BabyLumoReactionController? babyLumo,
  bool reduceMotion = false,
  bool platzhalter = false,                   // „BEISPIEL“-Etikett
  ValueChanged<int>? onSchritt, VoidCallback? onFertig,
});
typedef LumoMitmachAuswertung =
    FutureOr<LumoMitmachRueckmeldung> Function(LumoMitmachAntwort);
enum LumoMitmachRueckmeldung { richtig, nochmal, weiter }
class LumoMitmachAntwort { ErklaerSchritt schritt; int schrittIndex; int wert; int versuch; }
```

Ablauf je Schritt: Lumo-Schritt → Bild bewegt sich (1,4 s, unter Reduced Motion
sofort) während der Satz läuft → „Weiter“. Mit `mitmachFrage` → Frage wird
gesprochen, Ziffernblock (`NachhilfeZiffernblock`) bzw. Optionen → Antwort an
`onAntwort`. `nochmal` → Baby-LUMO ermutigt, `fehlerHilfe ?? hilfe` wird
gezeigt und gesprochen. `richtig` → Baby-LUMO jubelt; bei Kind-Schritten bewegt
sich das Bild erst jetzt. Stimme stoppt bei dispose, Aufgabenwechsel und
jeder Eingabe.

Audio-Schlüssel: `<erklaerung.id>/einleitung`, `<id>/<schritt.id>`,
`<id>/<schritt.id>/frage`, `<id>/<schritt.id>/hilfe`, `<id>/abschluss`.
Ein späterer LumoVoice-Adapter muss nur `LumoErklaerStimme` implementieren.

Baby-LUMO: `missionStarted` → `taskShown` (erklären) → `childInteracting`
(zuhören) → `answerSubmitted` (nachdenken) → `answerCorrect` (jubeln) bzw.
`answerIncorrect` (ermutigen) → `missionCompleted`.

## Bildarten → Animation

| A's `ErklaerBild` | Darstellung |
| --- | --- |
| `PlaettchenLegen` | Zwanzigerfeld, neue Plättchen erscheinen einzeln |
| `Hervorheben(ziel: 'luecke')` | leere Felder bis 10 golden umrandet; sonst Wert-Chip |
| `Zerlegen` | Zahl mit zwei wachsenden Ästen |
| `Huepfen`, `Abziehen` | Zahlenstrahl, Sprünge sammeln sich, letzter Bogen wird gezeichnet |
| `FeldZeigen`, `ReiheHinzufuegen`, `Verdoppeln`, `Halbieren`, `Tauschen` (Mal) | Punktefeld, Reihen kommen nacheinander bzw. verblassen; markierte Reihen blau |
| `Tauschen` (Plus) | Chip „a + b → b + a“ |
| `ZehnerBuendeln` | Zehnerstangen und Einerwürfel (Zielzustand, erscheint nacheinander) |
| `BestehendeAktion` | gleiche Maler; `stangen`/`bild` nutzen die vorhandenen `NachhilfeStangenFeld`/`NachhilfeBildkarte` |

Fold7/60 FPS: nur flache Kreise/Rechtecke/Linien, keine Schatten/Unschärfe,
RepaintBoundary je Fläche, Neuzeichnen nur über `repaint: animation`.
**Nicht am Gerät gemessen.**

## Offen

- Messung am Galaxy Z Fold7 (60 FPS) fehlt.
- `ZehnerBuendeln`: das Zusammenschieben von zehn Einern zu einer Stange ist
  noch nicht animiert (A's `toNachhilfeAktion` liefert den Zielzustand).
- A's Beispiele sind in der App noch nirgends eingebaut (A: Entscheidung
  Leitung/Heinz). Die Nachhilfe nutzt ihre eigenen Pläne über `ausPlan`;
  dafür gibt es keine Aufnahmen → Text-only.
- Ändert A Sprechtexte, müssen die Aufnahmen neu erzeugt werden
  (Skript lag unter `/tmp/lumo-b/piper/gen.py`, nicht im Repo).
- Die Aufnahmen wurden nicht abgehört (keine Audioausgabe auf der Box);
  nur Dauer per ffprobe geprüft.
