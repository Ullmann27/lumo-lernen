# Didaktik-Spezifikation: Motion-Lernaufgaben

Stand: **1. Dezember 2026 (Europe/Vienna)**.  
Rolle: GROK-A, interaktive Lernvisualisierung und Motion-UX.  
Dieser Text ist eine **Spezifikation**, kein Implementierungsstand. Es wird hier kein Dart-Code geändert.

Verbindliche Vorgaben: Masterauftrag Abschnitte 5, 6, 7, 12 und 13 (P0: A01–A08). Schema je Aufgabentyp laut Abschnitt 7. Zielwerte Bewegung laut 6.3. A04 (gemeinsame Motion-Komponente) baut Chef HAUPTBOT in [#581](https://github.com/Ullmann27/lumo-lernen/pull/581); diese Spezifikation setzt A06 (8+7) und später A07 darauf auf, ohne A04 zu duplizieren.

Bezug der Dateipfade, soweit nicht anders gekennzeichnet: Integrationslinie #579 @ `ba28ae6b8466c510cb8fffb29e934d812496bdfd` (enthält #575 und #578). `main` @ `f53fb644` enthält die Werkstatt und `LumoTaskReveal` nicht. Schnittstellen und Basisempfehlung: `docs/didaktik/SCHNITTSTELLEN-20261201.md`.

## 0. Was diese Spezifikation abdeckt

| Paket | Inhalt hier | Umsetzung |
|---|---|---|
| A01 | PR- und Quellbasis | dokumentiert in `SCHNITTSTELLEN-20261201.md` |
| A02 | Zugänge | nicht Gegenstand dieses fachlichen Dokuments |
| A03 | Ist-Zustand harter Aufgabenwechsel | kurz in Abschnitt 2, aus Code auf `main` und Handoff #581 |
| A04 | Präsentations-/Motion-Komponente | **nicht implementieren**; Vertrag in Abschnitt 3, Code in #581 |
| A05 | Reduced Motion, Fokus, Audio-Abbruch | Vorgaben in jedem Typ, besonders 8+7 |
| A06 | Mathematik-Visualisierung, Slice 8+7 | **Schwerpunkt, vollständig nach Schema 7** |
| A07 | Sprach-/Lesemodell | nur Anschlussvertrag, damit #581 später aufsetzen kann; kein neuer Aufgabentyp |
| A08 | Schutz bestehender Module | unberührte Pfade und Testfälle |

Nicht in diesem Dokument als neue Typen erfunden: Englisch, Logik oder zusätzliche Katalogeinheiten. Vorhandene Einheiten stammen aus dem Audit `docs/handover/AUFGABEN-AUDIT-20261124.md` (liegt auf #575/#579, nicht auf `main`) und aus dem Code. Vorschläge sind als **Vorschlag** gekennzeichnet.

## 1. Lehrplanbezüge (nur amtliche Quellen)

Rechtstext, abgefragt am 01.12.2026:

- Konsolidierte Fassung: [Lehrplan der Volksschule, Gesetzesnummer 10009275, Fassung vom 01.12.2026](https://www.ris.bka.gv.at/GeltendeFassung.wxe?Abfrage=Bundesnormen&Gesetzesnummer=10009275). Kundmachung ursprünglich BGBl. Nr. 134/1963; u. a. geändert durch BGBl. II Nr. 1/2023 und BGBl. II Nr. 280/2024.
- Gestaffeltes Inkrafttreten der Fassung BGBl. II Nr. 1/2023 steht in dieser Vorschrift: 1. Schulstufe mit 1. September 2023, 2. mit 1. September 2024, 3. mit 1. September 2025, 4. mit 1. September 2026.
- Fachliche Kompetenzbeschreibungen, Anlage zu BGBl. II Nr. 280/2024: [Anlagen_0001 (PDF, ris.bka.gv.at)](https://www.ris.bka.gv.at/Dokumente/BgblAuth/BGBLA_2024_II_280/Anlagen_0001_E426037D_9CDF_4FD1_BFAF_CA3C238DB8E8.pdf). Dort wörtlich unter „Kompetenzbeschreibungen, Lehrstoff (1. bis 4. Schulstufe)“:

  - Grundstufe I, Kompetenzbereich Zahlen und Daten: „Die Schülerinnen und Schüler können die Zahlen bis mindestens 20 mit strukturiertem Material darstellen, lesen, schreiben, zerlegen, vergleichen, ordnen und nutzen.“
  - Grundstufe I, Kompetenzbereich Operationen: „Die Schülerinnen und Schüler können Rechenoperationen im additiven Bereich im gesicherten Zahlenraum durchführen.“

Eine eigene, hier vollständig zitierfähige Seite auf `bmb.gv.at` wurde in dieser Sitzung nicht zusätzlich als Volltext gesichert. Fehlende Lehrplanstellen (Deutsch/Lesen, Sachunterricht) werden deshalb **nicht** frei paraphrasiert; sie sind für A07/B01 nachzureichen, sobald der amtliche Fachlehrplan-Text belegt ist.

Der Slice 8+7 (Zahlenraum 20, Zerlegen, strukturiertes Material) liegt in den oben wörtlich belegten Grundstufe-I-Kompetenzen.

## 2. Ist-Zustand der Aufgabenpräsentation (A03, knapp)

Auf `main` (`lib/features/learning/learning_content.dart`): `_loadNextTask` ersetzt `_task` und `_taskInstance` ohne fachliche Aufbauanimation. Ein `AnimatedSwitcher` mit `ValueKey(_taskInstance.taskInstanceId)` blendet die ganze Karte. `#581`-Handoff beschreibt denselben Befund auf der #579-Linie als etwa 350-ms-Opacity des gesamten Layouts.

Vorhandene, wiederzuverwendende Technik (nicht neu erfinden):

- `lib/widgets/design/lumo_motion.dart`: `LumoMotion` (u. a. `entrance` 360 ms, `stagger` 45 ms, `page` 320 ms), `LumoEntrance`, `reduced()` berücksichtigt `MediaQuery.disableAnimationsOf` sowie App-Flags `reduceAnimations` / Ruhemodus (`calmMode`) über `LumoMotion.appReduced` (`lib/app/app_shell.dart`).
- Lernmodule und Akademie: Implizite Animationen, einzelne `AnimationController` (Puls/Schütteln im `adaptive_task_renderer.dart`).
- `#575` Zehnerwerkstatt: `ZehnerWerkstattView` hat bereits Flüge, Bündeln, Demo-`AnimationController`, `reduceMotion` und Antippen zum Zählen. Kein zweites Stellenwert-Widget bauen.
- `#581`: `LumoEquationReveal`, `LumoTaskReveal` in `lib/widgets/design/lumo_task_motion.dart`. Bereits angewendet in Minus bis 10 und kleinem 1×1. **8+7 dort offen.**
- `flame` ist Spielwelt, nicht Aufgabenmotion. `assets/lottie/` existieren, das Package `lottie` ist in `pubspec.yaml` nicht angebunden; `LumoLottie` fällt auf PNG zurück (`lib/features/companion/lumo_lottie.dart`). Kein Rive, kein `flutter_animate` in den Abhängigkeiten.

## 3. Vertrag mit A04 (#581) – nicht implementieren

A06 und A07 sollen die vorhandenen Widgets aus `lumo_task_motion.dart` nutzen, nicht eine parallele Animation erfinden.

Vorgaben aus Masterauftrag 6.2/6.3, an #581 und an 8+7 zu halten:

- Präsentationszustände: vorbereiten → einführen → interaktiv → Antwort prüfen → erklären/rückmelden → abschließen → nächste Aufgabe.
- Animation ist Darstellung, nicht fachliche Wahrheit. Stabile Objekt-Keys (Plättchen 1–8 und 9–15, Zehnerfeld, Rest). Antwortabschluss transaktional, Belohnung idempotent. Keine Bewertung, bevor die Aufgabe sichtbar ist. Eingaben nur in wirklich nicht interaktiven Übergängen sperren; `LumoTaskReveal` sperrt laut #581-Handoff keine Eingaben.
- Zielwerte: Kartenwechsel 180–280 ms; Lernobjekte 200–350 ms (#581 nutzt 300 ms); Staffelung 30–60 ms; gesamte Einführung ≤ 0,8 s; keine langen Intros, kein Partikelrauschen, bevorzugt Opacity/Transform.
- Reduced Motion (App, Ruhemodus, System): sofort statisch, Inhalt vollständig bedienbar. Keine Lerninformation ausschließlich über Bewegung, Farbe, Sound oder Haptik.
- Touchziele mindestens 48×48 dp, Tastenalternative zu Drag-and-drop, Screenreader-Label, Fokus sichtbar.

**Vorschlag** (nicht gebaut): 8+7 als erste Erweiterung von `LumoTaskReveal` um eine geführte Bündel-Szene, oder eine dünne Hülle über `ZehnerWerkstattView` plus `LumoEquationReveal` für den Zahlensatz. Keine Kopie der Werkstatt-Logik in ein neues Widget.

## 4. A06 – Vertikaler Slice: Zehnerübergang 8 + 7

### 4.1 Vorhandene Anker im Code (keine neuen Einheiten)

| Anker | Datei | Was bereits existiert |
|---|---|---|
| Generator-Einheit „Plus bis 20“, Kl. 1 (und Kl. 2) | `lib/core/school_exercise_generator.dart`, Audit-Tabelle | Aufgabentyp existiert; Visual typischerweise `dots`. |
| Interaktives Modul Plus bis 10 | `lib/features/learning_modules/plus_bis_10/plus_bis_10_screen.dart` | Anderer Zahlenraum; nicht der 8+7-Träger. |
| Werkstatt-Guide „Über die Zehn bauen“ | `lib/features/learning/lab/learning_workshop_guides.dart`, id `guide-g1-ten`, `WorkshopModels.bridge`, Fach Mathematik, Einheit „Plus bis 20“, Klasse 1 | Drei Schritte am Beispiel **8 + 5**, Transferaufgabe **9 + 4**. Fehlerhinweis: nach der Zehn ist die Rechnung nicht fertig. |
| Zehnerwerkstatt | `lib/features/learning/scenes/place_value/zehner_werkstatt_view.dart` | Strukturiertes Material, Bündeln, Demo, Reduced Motion, Antippen. |
| Nachhilfe Plus bis 20 | `lib/domain/tutoring/lumo_nachhilfe.dart` (Revision der Linie #575, nicht der #530-Head) | Gestufte Hilfe, u. a. Zerlegen / Rechenrahmen / Zahlenstrahl. Nicht mergen, nicht überschreiben. |
| Tutor-Karte der Werkstatt | `lib/features/learning/lab/learning_workshop_tutor_card.dart` (#578, bereits in #579) | Liest den aktuellen Guide-Schritt vor. |

**Vorschlag:** 8 + 7 ist die kanonische Vorführinstanz derselben Zerlege-Logik wie `guide-g1-ten` (im Guide steht 8 + 5). Kein neues Katalogfach, keine Änderung der gespeicherten Guide-Texte in diesem Auftrag, es sei denn Team Werkstatt stimmt einer zusätzlichen Variante zu. Der Zahlensatz 8 + 7 folgt dem Masterauftrag Abschnitt 7 und muss fachlich zum bestehenden Modell passen.

### 4.2 Schema laut Masterauftrag Abschnitt 7

**Lernziel.** Das Kind zerlegt den zweiten Summanden so, dass die erste Menge zur Zehn ergänzt wird, und addiert den Rest: 8 + 7 = (8 + 2) + 5 = 10 + 5 = 15. Es kann die Handlung am strukturierten Material zeigen und den Zahlensatz lesen. Lehrplan: Zahlen bis mindestens 20 mit strukturiertem Material darstellen und zerlegen; additive Operationen im gesicherten Zahlenraum (Quellen in Abschnitt 1).

**Alters-/Kompetenzbereich.** Klasse 1–2, Alter typischerweise 7–8, Zahlenraum 20. Klasse 3–4 nutzen denselben Übergang nur als Wiederholung oder in schriftlicher Addition (vorhandener Guide zur Stellenübertragung, nicht dieser Slice). Kein IQ-Versprechen.

**Eingabe- und Antwortmodell.**

1. Sichtbar: acht Plättchen im Zehnerfeld (zehn Plätze), sieben weitere stehen bereit, Zahlensatz `8 + 7 = ?`.
2. Kind darf die sieben Plättchen verschieben oder über große Tasten gruppieren: „2 zur Acht“, „5 bleiben“.
3. Zulässige richtige Antworten: `15`, `fünfzehn` / `fuenfzehn` (de-AT, Groß/Kleinschreibung egal). Nicht als richtig werten: `10` (nur Ergänzung), `17` (ohne Zerlegung addiert oder Stellenfehler), `7`, `8`. Keine Gleitkomma- oder String-Fallen (nur ganze Zahlen, normalisierter Vergleich).
4. Alternative Darstellungen (umschaltbar, nicht gleichzeitig animiert): Zahlenstrahl-Sprung über 10; Rechenrahmen (Kraft der Fünf), sofern die vorhandene Nachhilfe-Logik das bereits unterstützt. Tastatur/Tasten sind gleichwertig zu Drag-and-drop.

**Zulässige richtige Handlungen.** Zwei der sieben Plättchen füllen das Feld zur Zehn; fünf bleiben sichtbar daneben oder in einem Restfeld; danach 10 + 5. Eine korrekte Tippfolge „+2, dann +5“ ohne Ziehen gilt ebenfalls.

**Typische Fehlvorstellungen** (ermutigend, den Denkfehler zeigen, nicht beschämen):

| Muster | Was das Kind oft tut | Rückmeldung (Ton) |
|---|---|---|
| Nur zur Zehn ergänzen | Antwort 10 | „Die Zehn ist geschafft. Sieben war aber größer als die zwei freien Plätze. Die fünf übrigen gehören noch dazu.“ |
| Zweiten Summanden nicht zerlegen / zusammenzählen ohne Struktur | 8 und 7 einzeln abzählen, Vertipper 14 oder 16 | „Zähl nicht die ganze Sieben auf die Acht. Schau, wie viele Plätze im Feld noch frei sind.“ |
| Falsche Zerlegung | z. B. 3 + 4 statt 2 + 5 | „Im Feld sind acht Plättchen, es fehlen zwei bis zehn, nicht drei.“ |
| Rest vergessen nach dem Füllen | Feld voll, Antwort 10 oder 12 | wie erste Zeile, Restplättchen bleiben sichtbar und werden benannt. |
| Plus/Minus-Verwechslung (`ErrorType.plusMinusConfusion` existiert in `lumo_learning_domain.dart`) | 8 − 7 = 1 | „Wir legen dazu, wir nehmen nicht weg. Die sieben Plättchen kommen zur Acht.“ |

Richtige Lösung kurz begründen: „Acht und zwei sind zehn. Von sieben bleiben fünf. Zehn und fünf sind fünfzehn.“ Nicht nur Sterne.

**Hint 1 (Frage/Impuls).** „Wie viele Plätze im Zehnerfeld sind noch frei, wenn schon acht Plättchen darin liegen?“ Keine Lösung nennen.

**Hint 2 (visuelles Modell).** Die zwei freien Felder werden betont (nicht allein durch Farbe: zusätzlich Markierung, Zahl „2 fehlen“, Screenreader). Die Sieben wird optisch in 2 + 5 teilbar, noch ohne automatisches Ergebnis 15.

**Hint 3 (angeleitetes Beispiel).** Geführte Bewegung oder Tastenfolge: zwei Plättchen gleiten in die freien Plätze (10 steht), fünf bleiben, dann 10 + 5 = 15. Laut #530-Konzept darf die **Originalaufgabe** beim Vorzeigen durch eine Zwillingsaufgabe gleicher Struktur ersetzt werden, wenn die Nachhilfe denselben Weg nutzt. In der Werkstatt-Vorführung von 8 + 7 selbst ist das Vorzeigen der Zerlegung zulässig, weil sie das Lernziel ist; das bloße Einblenden von „15“ vor der eigenen Handlung des Kindes ist zu vermeiden, bis der Schritt „Rest ergänzen“ dran ist.

**Transferaufgabe.** Vorhanden in `guide-g1-ten`: „Rechne 9 + 4: erst bis zur Zehn, dann den Rest.“ (erwartete Antwort 13, Begründung im Guide: 9 + 1 = 10, Rest 3). **Vorschlag:** als zweiten Transfer 8 + 7 ↔ 7 + 8 (Tauschen) und später 6 + 8, ohne neue Einheit.

**Wiederholung.** Dosiert dieselbe Zerlege-Struktur mit anderen Paaren im Zahlenraum 20 (Guide und Generator „Plus bis 20“). Keine künstlich vervielfältigten Varianten als neue Lernziele zählen. Pausen und langsame Antworten nicht bestrafen.

**Audio-/Textalternative.** Werkstatt-Tutor-Karte (#578) liest den aktuellen Schritt. Text bleibt vollständig lesbar, wenn keine Aufnahme oder Synthese frei ist. Stimme abschaltbar. Sprach- und Sichtinformation synchron; keine Lerninfo nur im Audio.

**Bewegungsreduktion.** `reduceMotion` der `ZehnerWerkstattView` und `LumoMotion.reduced` / #581-Sofortstatik: Endstellung (8 im Feld, 2+5 zerlegt oder unzerlegt mit Tasten) sofort sichtbar. Reihenfolge der Schritte als nummerierte Liste oder feststehende Felder. Keine Pflichtanimation.

**Timing der Einführung (volle Bewegung).**  
0–60 ms: Platzhalter/Intrinsic-Layout der 15 Plättchen und des Feldes (kein Sprung).  
Staffel 30–60 ms: acht Plättchen sitzen im Feld.  
Danach sieben Plättchen gleiten in die Reserve (200–350 ms).  
Erst dann ist die Aufgabe interaktiv. Keine automatische Bewertung in der Einführphase. Nach richtiger Lösung: optionale kurze Geste, `?` wird zu 15 über `LumoEquationReveal` (#581), danach Erklärungstext.

**Testfälle** (für den künftigen Motion-Branch, hier nicht ausgeführt):

1. Richtig: Handlung 2 + 5 oder Tippen von 15 nach nachvollziehbarer Zerlegung → Erklärung 8+2=10, 10+5=15, einmalige Belohnung.
2. Antwort 10 nach nur gefülltem Feld → Hint-/Fehlermuster „Rest fehlt“, keine Belohnung, Plättchen bleiben.
3. Antwort 16 oder 14 → Zählfehler-Hinweis, Material bleibt prüfbar.
4. Antwort 1 (Minus) → Plus/Minus-Hinweis.
5. Reduced Motion: identische fachliche Zustände ohne Bewegung; Widget-Test mit `reduceAnimations` / `disableAnimations`.
6. Doppeltap auf „15“ oder zweimal „Prüfen“: eine Bewertung, eine Belohnung.
7. Abbruch bei Routen- oder Profilwechsel: keine verspätete Bewertung, Audio der Werkstatt-Karte stoppt nur die eigene Anfrage (#578-Ownership).
8. Tastenweg ohne Drag erreicht 15.
9. Screenreader nennt Mengen und freie Plätze, nicht nur „Bild“.
10. Generator-/Guide-Regression: Einheit bleibt „Plus bis 20“, Fach Mathematik, Zahlen ≤ 20; bestehende `learning_workshop_*`- und `lumo_nachhilfe_*`-Tests nicht schwächen.
11. Schreibtrainer, Journal, Belohnungsschreiber und `learning_content_commands*`-Tests unverändert (A08).

### 4.3 Akzeptanzkriterien für Chef HAUPTBOT / Motion-Branch

- Der Slice läuft im echten Produktpfad (Werkstatt-Guide und/oder Plus-bis-20-Aufgabe), nicht in einer Demo-App.
- Fachliche Wahrheit kommt aus vorhandenem Material/Guide/Nachhilfe-Modell, nicht aus der Animation.
- 8 + 7 ist interaktiv zerlegbar (ziehen **oder** Tasten), Endgleichung 10 + 5 = 15 ist lesbar.
- Reduced Motion erfüllt Abschnitt 3.
- Keine Änderungen an Schreibtrainer, Journal, Belohnungslogik, `learning_content_commands*`, #530, #550, Godot-Pin oder Sternenkristalle-Dateien (#580).
- Widget-Tests für die Fälle 1–9; bestehende Werkstatt- und Motion-Tests bleiben grün.
- 60 FPS auf Galaxy Z Fold7 ist ein messbares Ziel (Masterauftrag 12), in diesem Dokument nicht als erreicht behauptet. Messung erst nach abgestimmtem Testbuild durch Team A.
- Keine zweite Motion-Bibliothek neben `lumo_task_motion.dart` / `ZehnerWerkstattView`.

## 5. A07 – Anschluss Lesen/Silben (nur Vertrag)

Vorhandene Anker, nicht ausbauen in diesem PR: Guide `guide-g1-syllables` („Wörter in Sprechstücke teilen“, Banane / Herausforderung Tomate) in derselben `learning_workshop_guides.dart`; Aufgabentypen `VisualType.syllables`, `syllableClap`, `readingComprehension` in `lib/domain/learning/lumo_learning_domain.dart`; Deutsch-Einheiten laut Audit (u. a. Buchstaben-Lautierung, Wort-Bild-Zuordnung, Erste Sätze). Schreibtrainer und Journal bleiben unberührt.

**Vorschlag:** Sobald A04/A06 stehen, Silben nacheinander einfliegen und zum Wort zusammensetzbar machen, mit Tastenalternative und Reduced Motion wie in Abschnitt 3. Lehrplanzitate für Deutsch/Lesen erst nach amtlichem Volltext nachtragen (Abschnitt 1).

## 6. A08 – Unberührte Bereiche

- Schreibtrainer: `lib/features/writing/`, `lib/domain/writing/`
- Journal: `lib/features/journal/`
- Belohnungen: `lib/domain/rewards/`, `lib/features/rewards/`, `lib/core/achievements/`, `lib/domain/learning/reward_engine.dart` (nur idempotent auslösen, Logik nicht umbauen)
- `learning_content_commands*` und die in #550 gepflegten Command-Tests
- Branches/PRs #530, #550, `grok/motion-lernaufgaben-20261201`

## 7. Offener Rest (bewusst nicht in diesem Dokument fertig spezifiziert)

Weitere vorhandene Mathematik-, Deutsch- und Sachkunde-Einheiten (Audit, Klassen 1–4) können nach demselben Schema 7 folgen, sobald 8+7 im Motion-Branch steht. Sachunterricht (z. B. vorhandene Module Tiere, Farben, Jahreszeiten, Wetter, Verkehr; Audit-Einheiten Wasserkreislauf Kl. 3) ist P1/B01, nicht dieser Slice.
