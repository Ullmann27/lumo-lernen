# Nachhilfelehrer Plus bis 20 – Port aus #530 auf die Integrationslinie

Stand: 01.12.2026, Europe/Vienna. Branch `lumo-a/tutor-plus20`, Basis #579
`release/team-a-store-readiness-20261130` @ `ba28ae6b`. Draft-PR #588.
Vorlage #530 (`lumo-2040/tutor-20261117` @ `58549eae`) wurde nur gelesen.

## 1. Ergebnis der Bestandsaufnahme

Die zwei Commits aus #530, die nicht per SHA in #579 enthalten sind
(`39be6a6f`, `58549eae`), sind **inhaltlich bereits vollständig in #579
übernommen und weiterentwickelt**. Belege (lokal geprüft):

| #530-Inhalt | Stand in #579 @ ba28ae6b |
| --- | --- |
| `lib/domain/tutoring/lumo_nachhilfe.dart` (Plus bis 20, Hilfestufen, 5 Wege, 4 Fehlermuster, Zwillinge) | vorhanden. Alle öffentlichen Typen, Enum-Werte und Methoden aus #530 existieren weiter (Symbolvergleich: nichts fehlt). Dazu kommen u. a. Stufe „andere Erklärung“, Minus bis 20, Plus/Minus bis 100, Einmaleins, weitere Fehlermuster. |
| `lib/features/tutoring/lumo_nachhilfe_screen.dart` (2D-Fallback) | vorhanden und stark ausgebaut (Rechenrahmen, Zahlenstrahl-Steine, Zerlegen, Ziffernblock, Prüfaufgabe Stufe 5, Lernstand, 3D-Übergabe). |
| `NativeLearningActivity.fromNachhilfe` (`kind: 'tutor'`) | vorhanden (`native_learning_activity.dart`). |
| `tools/auto_install/MainActivity.kt` erlaubt `tutor` | vorhanden (Zeile 426). **Keine Änderung nötig.** |
| `learning_content.dart`: `_openNachhilfe`, `_nachhilfeEinstieg` | vorhanden; ruft zusätzlich Lernstand, Methodenwechsel und Prüfaufgabe auf. |
| Sperre `lumoNachhilfeFreigeschaltet = false` (Knopf verborgen) | **in #579 entfernt**: Der Knopf „Schritt für Schritt mit Lumo“ (`ValueKey('nachhilfe-open')`) ist sichtbar. |
| Fehlende Widget-Tests (#530 TEST_RESULTS „NOT RUN“) | in #579 teilweise vorhanden (`lumo_nachhilfe_entry_test.dart` mit „Plus bis 10“, `lumo_nachhilfe_screen_stufen_test.dart`). Für „Plus bis 20“ mit Zehnerübergang fehlten sie. |

Folge: Es gab **keine fehlende Logik zu portieren**. Ein Code-Port hätte nur
ältere Stände über die weiterentwickelten Dateien gelegt. Dieser PR ändert
deshalb **keine Datei unter `lib/`**, auch nicht `learning_content.dart` oder
`MainActivity.kt`. Er ergänzt die fehlenden Widget-Tests für Plus bis 20 und
dokumentiert die Rollenteilung.

## 2. Wo der Knopf sitzt (Ziel 1)

In der Übungsansicht (`LearningContent`), unter der Aufgabe, im Hilfebereich
(`_allowHelp && !_answered && !_tutoringExplaining`), nur wenn
`NachhilfeAufgabe.ausTask` eine geprüfte Rechnung erkennt (Operation, Zahlen
und Lösung aus dem Aufgaben-Payload stimmen mit dem Aufgabentext überein).

Lokal geprüft für Einheit „Plus bis 20“, Klasse 1 und 2, Seeds 0–7
(16 Aufgaben, z. B. 6 + 8, 8 + 8, 5 + 6, 18 + 2): Der Knopf erscheint bei
allen 16 Aufgaben genau einmal.

Didaktisch sinnvoll:
- vor der Antwort: Kind kann sich Hilfe holen, statt zu raten;
- nach einer falschen Antwort bleibt der Knopf; die Nachhilfe bekommt die
  tatsächliche Antwort und benennt das Fehlermuster freundlich;
- nach der richtigen Antwort verschwindet er (keine Hilfe für Gelöstes);
- die Lösung der Originalaufgabe wird nie angezeigt; Vorzeigen und Üben
  laufen an Zwillingsaufgaben mit anderem Ergebnis;
- Öffnen zählt als Hilfe für die nächste Antwort, die Nachhilfe bucht weder
  Sterne noch XP (bestehender Test `lumo_nachhilfe_entry_test.dart`).

## 3. Rollenteilung mit dem Baby-LUMO-Tutor aus #578

| | Baby-Lumo-Vorlesekarte (#578) | Nachhilfelehrer (dieser Strang) |
| --- | --- | --- |
| Ort | Lernwerkstatt, `LearningWorkshopGuideScreen`, `ValueKey('workshop-tutor-card')` | Übungsaufgabe, `LearningContent`, `ValueKey('nachhilfe-open')` → `LumoNachhilfeScreen` |
| Zeitpunkt | vor dem Üben: Begriff/Strategie kennenlernen (z. B. Guide `guide-g1-ten` „Über die Zehn bauen“, 8 + 5) | beim Üben: Kind hängt an einer konkreten Aufgabe |
| Inhalt | liest den Text des gewählten Erklärungsschritts vor (Vorlesen, langsamer, Pause, Wiederholen) | gestufte Hilfe zur konkreten Aufgabe: Tipp → andere Erklärung → Vorzeigen → Gemeinsam → selbst prüfen; Fehlermuster aus der echten Antwort |
| Stimme | seitengebundene `LumoLearningNarration` | eigener Bildschirm; `onSpeak` nur bei eingeschalteter Stimme, Stopp beim Verlassen |

Es gibt keinen zweiten Hilfe-Knopf an derselben Stelle: In der Werkstatt
erscheint kein Nachhilfe-Knopf, in der Übungsansicht keine Vorlesekarte.
Abgesichert durch `test/tutoring/lumo_nachhilfe_rollen_test.dart`.
Beide Wege nutzen dieselbe Strategie für den Zehnerübergang (erst die Zehn
voll machen, dann den Rest), also keine widersprüchlichen Erklärungen.

## 4. Neue Tests (Ziel 2)

`test/tutoring/lumo_nachhilfe_plus20_entry_test.dart` (echte `LearningContent`,
Einheit „Plus bis 20“, Klasse 1, Seed 3 = 6 + 8):
1. Knopf sichtbar, öffnet die Nachhilfe zu „6 + 8“, Reduced Motion wird
   durchgereicht, keine Lösung „6 + 8 = 14“ sichtbar, Rückweg zur selben Aufgabe.
2. Falsche Antwort 4 → „Zehner vergessen“: „Die volle Zehnerreihe ist wichtig.
   Wir machen sie zusammen voll.“
3. Falsche Antwort 2 → „Rechenzeichen“: „Schau aufs Zeichen: Plus heißt, es
   kommt etwas dazu.“
4. Falsche Antwort 13 → „eins daneben“.
5. Richtige Antwort 14 → kein Knopf mehr.

`test/tutoring/lumo_nachhilfe_plus20_stufen_test.dart` (`LumoNachhilfeScreen`, 6 + 8):
1. Fachlich: 6 + 8 = 14, Zehnerübergang, 6 + 4 = 10, Rest 4; Zwillinge ≠ 14.
2. Stufe „Gemeinsam“, Rechenrahmen: Lumo beginnt, Kind macht die erste Reihe
   voll; Perle in Reihe 2 → „Das sind zu viele. Schieb eine Perle zurück.“;
   danach richtig → „Geschafft!“ und Strategie-Lob; Rest rechnet das Kind in
   der Aufgabe.
3. Stufe „Gemeinsam“, Zerlegen: falsche Zerlegung → „Mit 3 wird die Reihe
   nicht genau 10.“ (fachlich wahr: 6 + 3 = 9); 4 + 4 → Perlen schieben →
   „Geschafft!“.
4. Stufe „Kleiner Tipp“: nur ein Anstoß, dann „Zur Aufgabe“; „Mehr Hilfe“
   bleibt verfügbar.
5. Reduced Motion: nach einem Schritt ist das Bild in < 40 Frames ruhig.
6. Mit Bewegung: derselbe Schritt ist animiert, gleicher Inhalt.

`test/tutoring/lumo_nachhilfe_rollen_test.dart`: Rollenteilung (Abschnitt 3).

## 5. Fachliche Prüfung der Texte (für Heinz' Abnahme)

Geprüft an 6 + 8 (Ergebnis 14): Rückmeldungen zu 4 (−10), 2 (8 − 6), 13 (−1)
und „Mit 3 wird die Reihe nicht genau 10“ sind fachlich korrekt. Der
Werkstatt-Guide „Über die Zehn bauen“ (8 + 5 = 13, 5 = 2 + 3) ist korrekt.
Keine Texte wurden geändert.

## 6. Offene Punkte (nicht geändert, zur Entscheidung)

1. Für 6 + 8 steht „Tauschen“ als erster Weg (Regel: a < b und b − a > 1).
   In Stufe „Gemeinsam“ fragt Lumo dann „Jetzt 6 Sprünge weiter. Wo landet
   Lumo?“. Damit bestimmt das Kind das Ergebnis 14 schon in der Nachhilfe.
   Die Lösung wird nicht verraten, das Kind rechnet selbst. Der Code-Kommentar
   sagt aber: „Der letzte Schritt (das Ergebnis) bleibt beim Kind in der
   Aufgabe.“ Außerdem übt dieser Weg den Zehnerübergang nicht ausdrücklich.
   Ob bei Aufgaben mit Zehnerübergang zuerst der Rechenrahmen kommen soll,
   ist eine didaktische Entscheidung. Hier ist nichts geändert.
2. Gerätetest (Android, Fold) und 3D-Szene „tutor“ sind nicht geprüft. Hier
   gab es keinen Build und kein APK, weil der Speicher knapp ist.
3. Volle `flutter test`-Suite nicht gelaufen; nur die betroffenen Tests.
4. Kein CI (GitHub Actions gesperrt).

## 7. Lokale Prüfungen

Siehe Abschnitt „Prüfergebnisse“ unten (echte lokale Läufe, Flutter 3.44.9).

## Prüfergebnisse (lokal, 01.12.2026, Europe/Vienna)

Flutter 3.44.9 (SDK `/tmp/flutter-sdk-a06`), `pub get --offline`, kein Build.

- `flutter analyze` auf die 3 neuen Testdateien sowie `lumo_nachhilfe.dart`,
  `lumo_nachhilfe_screen.dart`, `learning_workshop_tutor_card.dart`:
  **No issues found**.
- `flutter test` für `lumo_nachhilfe_plus20_entry_test.dart`,
  `lumo_nachhilfe_plus20_stufen_test.dart`, `lumo_nachhilfe_rollen_test.dart`,
  `lumo_nachhilfe_entry_test.dart`, `lumo_nachhilfe_screen_stufen_test.dart`,
  `lumo_nachhilfe_test.dart`, `lumo_nachhilfe_stufen_test.dart`,
  `learning/learning_workshop_tutor_test.dart`: **75/75 grün** (davon 12 neu).
  Ausgangsstand ohne neue Tests: 63/63 grün.
- NICHT gelaufen: volle Testsuite, APK, Gerät, Godot-3D, CI.
