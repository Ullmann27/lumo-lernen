# A07 – Silben bauen (Grok-A, 01.12.2026)

> Arbeitsstand: **IMPLEMENTIERT, lokal GETESTET**. Kein Status „ABGENOMMEN“.

| Punkt | Wert |
| --- | --- |
| Branch | `lumo-a/a07-silben` |
| Basis (Stacked-PR) | `grok/motion-lernaufgaben-20261201` (#581) @ `a783aab28f2974d018d9455ca5e7831a0e43fa1e` |
| Anschluss | Lernwerkstatt (#575): Führung `guide-g1-syllables` („Wörter in Sprechstücke teilen“), `WorkshopTokensModel`, Lernlabor-Wortwerkstatt (`LabMode.word`) |
| Nicht berührt | Schreibtrainer, Journal, Belohnungen, `learning_content_commands*` (#550) |

## Bestehende Lese-/Silbenaufgaben (gesichtet, nicht ersetzt)

- Lernwerkstatt: Führung `guide-g1-syllables` mit Modell `WorkshopModels.syllables` (Banane, `_TokensExplorer` + `LearningTokenWorkbench`) – bleibt unverändert und steht weiter unter dem neuen Ablauf.
- Lernlabor: Wortwerkstatt `LabMode.word` (Banane, Tomate, Rakete, Melone, Salami, Lawine, mit Ablenk-Silbe) – unverändert.
- Wortschatz: `PrimarySchoolWordData` (`lib/core/primary_school_word_data.dart`) mit ausdrücklich hinterlegten Sprechsilben je Wort („Gesprochene Silben … Jede verwendete Schreibweise ist daher ausdrücklich hinterlegt“), österreichischer Wortschatz (Ma-ril-le, Erd-ap-fel, Sem-mel, Sa-ckerl). **Einzige Quelle** für Wörter und Trennungen dieses Slices.
- Schreibtrainer, Journal, Lesen-Führungen (`guide-g1-reading` …) – nicht berührt.

## Was gebaut wurde

| Datei | Änderung |
| --- | --- |
| `lib/features/learning/lab/learning_workshop_syllable_flow.dart` (neu) | `SyllableTask` (Wort/Artikel/Silben aus `PrimarySchoolWordData`, Prüfung, Rückmeldung, Hilfen), `SyllableFlowController` (Zustände 6.2), `WorkshopSyllableFlow` (Darstellung), `WorkshopSyllableTasks` (feste Zuordnung Führung → Wörter) |
| `lib/features/learning/lab/learning_workshop_guide_screen.dart` | Führung `guide-g1-syllables` zeigt den Ablauf direkt unter der Lumo-Karte (vor dem bestehenden Modell); `enabled` = bestehendes `_active`, Bewegung folgt `reduceAnimations`/`calmMode`. Einbaustelle bewusst getrennt vom A06-Block, damit #585 und dieser PR konfliktfrei zusammengehen (per `git merge-tree` gegen `lumo-a/a06-zehneruebergang` und `integration/lumo-grok-20261201` geprüft: kein Konflikt) |
| `test/learning/learning_workshop_syllable_flow_test.dart` (neu) | 16 Tests |

Keine Änderung an `lumo_task_motion.dart` (#581), Modellen, Katalog, Führungstexten, Schreibtrainer, Journal, Belohnungen, `learning_content_commands*`. Basis bleibt #581 – die A06-Ablaufsteuerung wurde **nicht** wiederverwendet (anderes Fachmodell), daher kein Stapeln auf #585.

## Ablauf

Wörter: **Ma-ma, Son-ne, Ba-na-ne**, Transfer **Ma-ril-le** (österreichisch, gleiche Strategie mit drei Silben). Alle vier stehen im bestehenden Wortschatz mit genau dieser Trennung; Sprechsilben und Schreibtrennung stimmen bei diesen Wörtern überein.

1. **vorbereiten** – erster Frame, keine Eingabe.
2. **einführen** (≤ 0,8 s) – Bild (falls im Bestand vorhanden: Sonne, Banane), die Sprechstücke fliegen gestaffelt abwechselnd von links/rechts in den Vorrat (`LumoTaskReveal`, 50 ms). Reihenfolge im Vorrat ist um eins verschoben, nie schon richtig.
3. **interaktiv** – Antippen (≥ 64 × 56 dp) legt das Stück an die nächste freie Stelle der Wortzeile, Ziehen (`Draggable`→`DragTarget`) ebenso; Antippen eines gelegten Stücks legt es zurück. Gelegte Stücke gleiten von unten ein.
4. **Antwort prüfen** – automatisch, sobald alle Stellen belegt sind; geprüft wird der Text (bei Ma-ma zählt das große „Ma“ vorne).
5. **erklären/rückmelden** – richtig: Silbenbögen unter jedem Stück, „Ma – ma = ?“ verwandelt sich in „Ma – ma = Mama“ (`LumoEquationReveal`), „Richtig: Ma – ma. Die 2 Sprechstücke ergeben das Wort Mama.“ Falsch: Stücke an falscher Stelle werden orange markiert, ermutigende, konkrete Hilfe (siehe unten); das Kind korrigiert durch Antippen.
6. **abschließen** – je Wort genau einmal gemeldet.
7. **nächste Aufgabe** – „Nächstes Wort“, am Ende „Geschafft!“ und „Von vorn“.

## Didaktik-Schema (Masterauftrag 7)

| Feld | Inhalt |
| --- | --- |
| Lernziel | Ein Wort in Sprechsilben gliedern und Silben in der Sprechreihenfolge zu einem Wort verbinden (Synthese) |
| Alters-/Kompetenzbereich | Führung `guide-g1-syllables`: Klasse 1, Deutsch, „Silben“ (Katalog); Wörter im Wortschatz Klasse 1 |
| Eingabe-/Antwortmodell | Sprechstücke antippen oder ziehen; Wortzeile; Prüfung bei vollständiger Zeile |
| Zulässige Antwort | genau die hinterlegte Silbenfolge (Text-Vergleich, Groß-/Kleinschreibung zählt) |
| Fehlvorstellungen → Rückmeldung | Groß-/Kleinschreibung vertauscht (ma – Ma): „Die Laute stimmen schon! Mama ist ein Namenwort und beginnt groß …“ · Anfang richtig, Rest vertauscht (Ba-ne-na): „Der Anfang „Ba“ passt. Lies weiter …“ · falscher Anfang (ne-Son): „Gut, alle Stücke liegen schon da. Lies deine Reihe laut … Hör genau auf den Anfang des Wortes.“ |
| Hint 1 (Impuls) | „Sprich Banane langsam und klatsche dazu. Wie viele Sprechstücke hörst du, und welches kommt zuerst?“ |
| Hint 2 (visuelles Modell) | Silbenbögen unter allen Plätzen, erstes Stück schwach eingeblendet: „Banane hat 3 Sprechstücke. Das erste ist „Ba“.“ (automatisch nach dem 2. Fehlversuch) |
| Hint 3 (angeleitetes Beispiel) | anderes Wort aus dem Wortschatz: „Hase sprichst du Ha – se. Zuerst „Ha“, dann „se“. Mach es mit Banane genauso.“ |
| Transfer | Marille (Ma-ril-le) |
| Wiederholung | „Von vorn“; Banane-Modell und Lernlabor-Wortwerkstatt bleiben |
| Audio-/Textalternative | alles als Text und Semantik (Wortzeile liest „Ba – na – ne“ vor); kein neues Audio, keine Cloud-TTS |
| Bewegungsreduktion | `reduceAnimations`, `calmMode`, `LumoMotion.appReduced`, System „Animationen entfernen“ → keine Einflüge, sofort interaktiv |
| Testfälle | `test/learning/learning_workshop_syllable_flow_test.dart` |

Lehrplanbezug Deutsch/Lesen: **nicht** amtlich belegt (siehe `docs/didaktik/MOTION-LERNAUFGABEN.md`, #584, Abschnitt 1/5); nachzureichen.

## Fachliche Prüfung

- Trennungen im Test unabhängig ausgeschrieben und gegen die App-Daten geprüft: Ma-ma, Son-ne, Ba-na-ne, Ma-ril-le, Ha-se; Artikel jeweils aus dem Bestand (die Mama, die Sonne, die Banane, die Marille).
- Für jedes Wort alle Reihenfolgen (2! bzw. 3!) geprüft: genau eine wird angenommen, jede falsche erhält eine nicht leere Rückmeldung mit markierten Stellen, ohne das Wort „falsch“.
- Wörter ohne hinterlegte Silben (z. B. Tomate) werden nicht angezeigt.

## Performance (Ziel 60 FPS, nicht gemessen)

Nur Transform/Opacity (`LumoTaskReveal`), Silbenbögen als statischer `CustomPaint`, Ablauf in `RepaintBoundary`, keine Endlosanimation. Kein Fold7-Profiling.

## Lokale Prüfung (kein CI)

Flutter 3.44.9 / Dart 3.12.2.

| Lauf | Stand | Ergebnis |
| --- | --- | --- |
| `flutter test` – 7 Dateien: neuer A07-Test, `test/design/lumo_task_motion_test.dart`, `learning_workshop_models_test` (enthält `guide-g1-syllables`/Banane), `learning_workshop_place_value_continuity_test`, `learning_workshop_catalog_test`, `learning_workshop_math_coverage_test`, `test/learning_lab_manipulatives_test.dart` | `943b936d` | **76 bestanden, 0 fehlgeschlagen, 0 übersprungen** |
| `flutter analyze` – `lib/features/learning/lab` + neuer Test | `943b936d` | No issues found |
| `flutter analyze` – ganzes Projekt | `639d5954` (danach nur Einbaustelle verschoben) | 330 Hinweise (0 Fehler, 7 Warnungen, 323 Infos), alle in nicht berührten Dateien |

## Überschneidungen (GitHub-API)

`learning_workshop_guide_screen.dart` auch in #575/#578/#579 (in der Basis enthalten) und #585 (A06). Mit #585 und `integration/lumo-grok-20261201` per `git merge-tree` konfliktfrei. Keine Überschneidung mit #580, #583, #588, #550, #592.

## Rollback

Revert der A07-Commits; ohne den Block im Guide-Screen ist die neue Datei ungenutzt.
