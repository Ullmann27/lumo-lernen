# Einmaleins verstehen (1er- bis 10er-Reihe) im Schrittmodell

Stand 2026-12-01, Bot A, Branch `lumo-a/einmaleins-verstehen`, gestapelt auf
`lumo-a/erklaerschritte-modell` (#599), Draft-PR #601. Nur Daten, noch nicht
in der UI. Baby-LUMO, Animation und Stimme baut B.

Datei: `lib/domain/tutoring/einmaleins_verstehen.dart`
Test: `test/tutoring/einmaleins_verstehen_test.dart`

## Inhalt

| Idee | wo |
| --- | --- |
| Mal als wiederholtes Plus | `wiederholtesPlus(a, b)`: Reihe für Reihe kommt b dazu (`ReiheHinzufuegen`, Rechnung (i−1)·b + b) |
| Felder und Arrays | alle Schritte zeigen das Punktefeld a Reihen × b Punkte (`FeldZeigen`, Nachhilfe-Konvention) |
| Tauschaufgaben | Weg `tauschen`: Feld drehen (gedrehtes `FeldZeigen`, b sichtbare Reihen zu je a – dasselbe Bild wie in der Nachhilfe), dann mit b Reihen zu je a weiter |
| Kernaufgaben ·1, ·2, ·5, ·10 | 1 Reihe zählen; Doppelte (b + b); Hälfte von 10 · b; b Zehner |
| abgeleitete Aufgaben | 3 = 2 + 1 Reihe, 4 = 5 − 1, 6 = 5 + 1, 7 = 5 + 2, 8 = 10 − 2, 9 = 10 − 1 (Standard, Weg `kernaufgabe`) und zusätzlich `malVerdoppeln` (4·, 8·) und `malZehnerMinus` (·9) |

## Schnittstelle

```dart
const ev = EinmaleinsVerstehen();          // optional: nachhilfe: LumoNachhilfe
List<NachhilfeWeg> ev.wegeFuer(a, b);      // = LumoNachhilfe().wegeFuer(mal(a, b))
List<Erklaerung>   ev.erklaerungen(a, b);  // eine Erklärung je Weg, gleiche Reihenfolge
Erklaerung         ev.erklaerung(a, b, weg); // ArgumentError, wenn der Weg nicht passt
Erklaerung         ev.wiederholtesPlus(a, b);
Erklaerung?        ev.tauschaufgabe(a, b); // null, wenn die Nachhilfe kein Drehen anbietet
EinmaleinsReihe    ev.reihe(b);            // b = 1 … 10
List<EinmaleinsReihe> ev.alleReihen;

class EinmaleinsReihe {
  final int zahl;                          // b
  final Erklaerung aufbau;                 // 1 · b … 10 · b als wiederholtes Plus
  final List<Erklaerung> kernaufgaben;     // 1 · b, 2 · b, 5 · b, 10 · b
  final Map<int, List<Erklaerung>> abgeleitet; // 3, 4, 6, 7, 8, 9 → alle Wege außer Tauschen
  final List<Erklaerung> tauschaufgaben;
  List<Erklaerung> get alle;
}
const Set<int> einmaleinsKernzahlen = {1, 2, 5, 10};
```

Ids: `mal_<a>_<b>_<weg>` bzw. `mal_<a>_<b>_plus` (wiederholtes Plus). Jede
Erklärung hat Stufe `vorzeigen` und endet mit dem Schritt `ergebnis`
(Rechnung a · b). Schritte mit Mitmachfrage haben Akteur `kind`, die
erwartete Antwort ist immer das Ergebnis der Zwischenrechnung des Schritts.

## Anschluss an die Nachhilfe (nichts ersetzt, nichts entfernt)

- Wege und Reihenfolge kommen direkt aus `LumoNachhilfe.wegeFuer`; der
  bisherige Standard bleibt der erste Weg.
- Die Schritte entsprechen den Nachhilfe-Plänen: Für alle 100 Produkte, alle
  Wege, Stufe Vorzeigen und Üben (am jeweiligen Zwilling der Nachhilfe) sind
  Schritt-ids, Mitmach-Antworten und `toNachhilfeAktion()` gleich wie im
  Nachhilfe-Plan, ohne Ausnahme. Auch der Drehschritt `drehen` zeigt wie
  die Nachhilfe das gedrehte Feld mit b sichtbaren Reihen
  (`FeldZeigen(zeilen: a, spalten: b, sichtbar: b, gedreht: true)`;
  Entscheidung Leitung 15:44). Das typisierte `Tauschen` wird hier deshalb
  nicht verwendet; B erkennt den Drehschritt an der id `drehen`.
- Die Sprechtexte sind eigene, kürzere Sätze; die Fehlerhilfen sind die der
  Nachhilfe.
- Die Erklärung ist die Quelle; `toNachhilfePlan()` ist eine Einbahn
  (siehe SCHRITTMODELL.md).

## Teststand (lokal, kein CI)

- `flutter test test/tutoring/einmaleins_verstehen_test.dart`: 14 von 14
  bestanden (jeder Test läuft über alle 100 Produkte bzw. alle 10 Reihen)
- Alle 24 Testdateien, die die Nachhilfe oder das Schrittmodell berühren:
  282 von 282 bestanden
- `flutter analyze lib/domain/tutoring lib/features/tutoring` + neue Tests:
  keine Fehler, keine Warnungen; 2 bestehende Infos in der unveränderten
  Datei `guided_language_nature_illustration.dart`

## Offen

- Einbau in die UI (Einmaleins-Screen) und Abspielen durch B.
