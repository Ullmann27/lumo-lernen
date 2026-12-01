# Schnittstellen zu den ChatGPT-Teams – 01.12.2026

Stand der Live-Abfrage: **1. Dezember 2026, 13:24 Uhr (Europe/Vienna)**.  
Repository: `Ullmann27/lumo-lernen`. Nur gelesen, keine fremden Branches verändert, kein Merge, kein Force-Push.

Quellen: GitHub-PR-Metadaten und Dateilisten (REST, paginiert), Compare-API (`ahead`/`behind`/`status`), Blob-IDs (`git rev-parse <sha>:<pfad>`), Addendum `02_AKTUELLER_STAND_2026-12-01.md` (neuere belegte SHAs haben Vorrang). Dieser Branch dokumentiert; er ändert keinen Produktcode.

## 1. Head-Prüfung gegen das Übergabe-Addendum

Alle im Addendum und im Nachtrag von Lumo · Leitung genannten Kurz-SHAs stimmen mit dem Live-Stand überein. Zusätzlich ist seit der Übergabe der Motion-Zweig von Chef HAUPTBOT als Draft-PR **#581** sichtbar (im Addendum v2 noch nicht genannt).

| PR | Titel (kurz) | Status | Head (vollständig) | Basis-Head | Dateien in der PR-Liste |
|---|---|---|---|---|---|
| [#580](https://github.com/Ullmann27/lumo-lernen/pull/580) | Sternenkristalle, Offline-Lernabenteuer, Original-Baby-Lumo | OPEN, Draft | `3d1df304db6180b658028b7d9053b1953665ffe4` | `ba28ae6b8466c510cb8fffb29e934d812496bdfd` (= #579-Head) | 10 |
| [#579](https://github.com/Ullmann27/lumo-lernen/pull/579) | Team-A-Integrations- und Store-Readiness-Kandidat | OPEN, Draft | `ba28ae6b8466c510cb8fffb29e934d812496bdfd` | `083b11b39b15cba265f6ccdad4113b974349ef5e` | 659 |
| [#578](https://github.com/Ullmann27/lumo-lernen/pull/578) | Team B: 145 Lernführungen, Baby-Lumo-Tutor | OPEN, Draft | `58759111f3c3d7d4f4cb1e3d3406f8977623a496` | `6ca8a0182dd932994e0e6cdadb49e6eb3df894e3` (= #575-Head) | 95 |
| [#575](https://github.com/Ullmann27/lumo-lernen/pull/575) | Mathematik-Lernwerkstatt, Zehnerwerkstatt | OPEN, Draft | `6ca8a0182dd932994e0e6cdadb49e6eb3df894e3` | `2f8c667041303768eedf3cf308c98bc511a7101e` | 143 |
| [#550](https://github.com/Ullmann27/lumo-lernen/pull/550) | LUMO 0.14.8+2081 Integration (Bot C / Abschluss) | OPEN, Draft | `7ece88343c005920be850b3413a3bb342c42746c` | `b24474875fe6eb02d4de01030eab9fa4a4aa6007` (älteres `main`) | API: 100, vermutlich unvollständig |
| [#530](https://github.com/Ullmann27/lumo-lernen/pull/530) | Lumo-Nachhilfe M1 (3D-Tutor, Hilfestufen) | OPEN, Draft | `58549eae43da85226e38e821e028b5b8e1d698f3` | `4af64ec564803c8382127a3012dbafb6e72f68ca` | 9 |
| [#581](https://github.com/Ullmann27/lumo-lernen/pull/581) | Chef HAUPTBOT Motion: Aufgabenaufbau statt Abrupt-Wechsel | OPEN, Draft | `a783aab28f2974d018d9455ca5e7831a0e43fa1e` | `ba28ae6b8466c510cb8fffb29e934d812496bdfd` (= #579-Head) | 5 |

`main` zum Zeitpunkt der Abfrage: `f53fb64456d8d115207239ef27f3ceb8ecf15425` (dieser Dokumentationsbranch zweigt davon ab). Compare `main...#579`: **diverged**, #579 ist 2162 Commits voraus, `main` hat 2 eigene Commits. `main` ist **nicht** die aktuelle Integrationslinie.

## 2. Abstammung (wichtig für jede weitere Codearbeit)

Die Compare-API ergibt eine **lineare Kette**, keine parallelen unvereinbaren Feature-Inseln:

```
#575 (6ca8a018)
  └─ +6 Commits, 95 Dateien → #578 (58759111)
        └─ +20 Commits → #579 (ba28ae6b)     ← Integrationsbasis
              ├─ +4 Commits, 10 Dateien → #580 (3d1df304)  Sternenkristalle
              └─ +2 Commits, 5 Dateien  → #581 (a783aab)  Motion (Chef HAUPTBOT)
```

- #575 ist Vorfahr von #578, #579, #580 und #581.
- #578 ist Vorfahr von #579 und damit von #580 und #581.
- #580 und #581 **divergieren beide von #579**: Compare #580...#581 = `diverged`, 2 voraus / 4 hinter. Dateischnittmenge der PR-Diffs: **0**. Ein späterer Integrationscommit kann beide ohne Dateikonflikt zusammenführen, muss aber neu gebaut und getestet werden.
- #530 liegt auf einer älteren Basis (`integration/lumo-playready-20261117`) und ist zur Kette **divergiert** (Compare #530...#578: 896 voraus / 2 hinter). **Nicht** in #578 mergen.

## 3. Dateiüberschneidungen der PR-Diffs

Zählung: Schnittmenge der von GitHub gelieferten geänderten Pfade je PR (nicht der kompletten Bäume). `docs/didaktik/` kommt in keinem dieser PRs vor.

| Schnittmenge | Anzahl | Bewertung |
|---|---:|---|
| #580 ∩ #579 / #578 / #575 / #550 / #530 / #581 | 0 | Sternenkristalle sind additiv (Story-Graph, Quest-Hub, Tests, Integrationsdocs). |
| #579 ∩ #578 | 95 | Alle #578-Dateien liegen auch in der #579-Liste – erwartet, weil #579 #578 enthält. |
| #579 ∩ #575 | 143 | Alle #575-Dateien liegen in der #579-Liste – ebenso erwartet. |
| #578 ∩ #575 | 4 | Team B schreibt die Werkstatt von #575 weiter: `learning_workshop_catalog.dart`, `learning_workshop_guide_screen.dart`, `learning_workshop_catalog_test.dart`, `learning_workshop_models_test.dart`. Kein Konflikt, sondern Folgecommit auf derselben Linie. |
| #578 ∩ #530 | **0** | #578 ändert keine der neun #530-Dateien. |
| #579 ∩ #530 | **2** | `lib/features/learning/learning_content.dart`, `tools/auto_install/MainActivity.kt`. Siehe Abschnitt 4. |
| #581 ∩ #575 / #578 / #580 / #530 / #550 | 0 | Neue Motion-Hüllen plus zwei Modul-Screens, die in den anderen PR-Diffs nicht vorkommen. |
| #579 ∩ #581 | 0 | #581 sitzt auf #579, ändert aber keine der in #579 gegenüber dessen Basis gelisteten Pfade noch einmal in seinem eigenen Diff. |
| #550 ∩ #530 / #575 / #578 / #579 / #580 / #581 | 0 in der gelieferten 100-Datei-Liste | **Caveat:** Die GitHub-API lieferte für #550 genau 100 Dateien und keinen `Link`-Header. Bei 100 Commits kann die Liste unvollständig sein. Bewertung nur über den Head-Tree, nicht über die PR-Liste. |

### 3.1 Chef-HAUPTBOT-Motion (#581 / `grok/motion-lernaufgaben-20261201`)

Dieser Branch wird hier **nicht** angefasst. Geänderte bzw. neue Dateien laut Live-PR:

- neu: `lib/widgets/design/lumo_task_motion.dart`, `test/design/lumo_task_motion_test.dart`, `docs/grok/2026-12-01/learning-motion/HANDOFF.md`
- geändert: `lib/features/learning_modules/minus_bis_10/minus_bis_10_screen.dart`, `lib/features/learning_modules/einmaleins/einmaleins_screen.dart`

Handoff auf #581: erster Slice ist Minus bis 10 und kleines 1×1; **Zehnerübergang 8+7 ist dort ausdrücklich noch offen**. A04 (gemeinsame Präsentationskomponente `LumoEquationReveal` / `LumoTaskReveal`) ist in diesem PR, nicht in unserem Dokumentationsbranch.

### 3.2 `learning_content_commands*` und #550

Im Head-Tree von #550 und ebenso im Head-Tree von #579 existiert

- `test/learning/learning_content_commands_test.dart`

Es gibt **keine** Datei `lib/**/learning_content_commands*.dart`. Der Test steuert `LearningContent` (`lib/features/learning/learning_content.dart`) und den Session-/Command-Vertrag (`lumo_learning_session_contract.dart`, `native_learning_activity.dart`). Diese Pfade bleiben in diesem Branch unberührt. Bot C repariert sie in #550; an #550 wird nicht geschrieben, nicht kommentiert, nicht gemergt.

`learning_content.dart` selbst hat sich nach #550 weiterbewegt (verschiedene Blob-IDs, siehe 4.2). Ein späteres Rückspielen von #550 auf die #579-Linie wäre ein eigener, hier nicht vorzunehmender Integrationsschritt.

## 4. Schnittstelle Tutor-#530 ↔ Team-B-#578

**An #530 wird nichts geändert, nichts gemergt, nichts kommentiert.**

### 4.1 Dateiebene

- PR-Diff-Schnittmenge #530 ∩ #578: **leer**.
- Die neun Dateien von #530:

  - `lib/domain/tutoring/lumo_nachhilfe.dart`
  - `lib/features/tutoring/lumo_nachhilfe_screen.dart`
  - `lib/domain/tutoring/native_learning_activity.dart`
  - `lib/features/learning/learning_content.dart`
  - `tools/auto_install/MainActivity.kt`
  - `test/tutoring/lumo_nachhilfe_test.dart`
  - `docs/nachhilfe/KONZEPT.md`, `docs/nachhilfe/BESTAND.md`, `TEST_RESULTS.md`

- Diese Nachhilfe-Quellen **liegen bereits im Tree von #575 und damit von #578/#579/#580**, allerdings nicht mehr bitidentisch mit dem #530-Head. #578 hat sie gegenüber #575 **nicht erneut geändert**.

### 4.2 Blob-Vergleich (gleiche ID = gleicher Dateiinhalt)

| Datei | #530 | #550 | #575 = #578 | #579 = #580 |
|---|---|---|---|---|
| `lumo_nachhilfe.dart` | `c117ced7…` | **gleich #530** | `69084c07…` (danach stabil) | gleich #575 |
| `lumo_nachhilfe_test.dart` | `144f6e13…` | **gleich #530** | `ac7fd8c1…` | gleich #575 |
| `lumo_nachhilfe_screen.dart` | `b8f10393…` | abweichend | `2a27283c…` | gleich #575 |
| `native_learning_activity.dart` | `c58c1b0f…` | abweichend | `35bd3e3c…` | gleich #575 |
| `learning_content.dart` | `152928cb…` | abweichend | `9d0bcff0…` | **`d6fd68dc…` (nach #578 erneut geändert)** |
| `MainActivity.kt` | `5045da8f…` | abweichend | `1664ef14…` | **`397c5343…` (nach #578 erneut geändert)** |

Diff #530 → #575 nur für die Nachhilfe-Logik: `lumo_nachhilfe.dart` +337/−24 Zeilen; Screen +791/−131. Die Weiterentwicklung sitzt also **zwischen #550 und #575**, nicht in #578 selbst.

### 4.3 Funktionale Überlappung – zwei Tutor-Wege, ein gemeinsamer Tree

| | #530 Nachhilfe (M1) | #578 Baby-Lumo-Tutor (B2) |
|---|---|---|
| Rolle | Gestufte Hilfe an einer konkreten Rechenaufgabe (Plus bis 20): Hinweis → Teilschritt → Vorzeigen → Üben; fünf Wege; Zwillingsaufgabe, Originalergebnis wird nicht verraten. | Erklärungskarte in der **bestehenden Lernwerkstatt**: Vorlesen / langsamer / Pause / Wiederholen des tatsächlichen Guide-Schritts; Originalfigur (violetter Pullover, gelber Stern). |
| Einstieg | Laut #530-Beschreibung in der Lernansicht noch verborgen (`lumoNachhilfeFreigeschaltet = false`); 2D-Fallback plus Godot-`kind: 'tutor'`. | Sichtbar in `learning_workshop_guide_screen.dart` über neue `learning_workshop_tutor_card.dart`. |
| Audio | Sprache über HostBridge / bestehende Stimme, in M1 unvollständig abgenommen. | Eigene `LumoLearningNarration` auf dem zentralen Player, Ownership beim Seiten- und Schrittwechsel, kein neuer Provider. |
| Von B2 laut TUTOR.md nicht geändert | — | Android-/Godot-Code, Signatur, Journal, Schreibtrainer, zentrale Profilwriter. |

Funktionell ergänzen sich die Wege (Nachhilfe an der Aufgabe vs. Vorlesen der Werkstatt-Führung), sie teilen aber denselben späteren Tree und denselben Einstieg über `learning_content.dart`. Ein naives Mergen von #530 auf #578/#579 würde genau die zwei nach #578 nochmals geänderten Dateien (`learning_content.dart`, `MainActivity.kt`) sowie die bereits weiterentwickelten Nachhilfe-Quellen überschreiben oder Konflikte erzeugen.

### 4.4 Was angepasst werden müsste – nur als Hinweis, hier nicht ausgeführt

1. **#530 nicht auf die aktuelle Linie mergen.** Die Nachhilfe ist dort schon in der #575-Revision enthalten.
2. Falls einzelne #530-M1-Verträge (Zwillingsaufgabe, vier Hilfestufen, fünf Wege, Godot-Payload) gegenüber `69084c07…` fehlen oder abweichen, wäre ein **gezielter inhaltlicher Abgleich** gegen den #579-Stand nötig, kein Branch-Merge. Das wäre ein eigener Auftrag und berührt #530 nicht.
3. Jede künftige Motion-/8+7-Arbeit soll die Nachhilfe-Dateien und `learning_content.dart` nicht nebenbei umbauen. Anbindung über vorhandene Werkstatt- und Motion-Schnittstellen (`ZehnerWerkstattView`, Guide `guide-g1-ten`, `LumoTaskReveal` aus #581).
4. #578-Tutor-Karte bleibt die Vorlese-/Erklärschicht der Werkstatt; #530-Nachhilfe bleibt der gestufte Rechenweg. Keine zweite, parallele Nachhilfe-UI einführen.

## 5. Empfohlene Basis für den animierten 8+7-Zehnerübergang

**Empfehlung: Head von #581** (`grok/motion-lernaufgaben-20261201` @ `a783aab28f2974d018d9455ca5e7831a0e43fa1e`), also Chef-HAUPTBOT-Motion auf der Integrationsbasis #579.

Begründung, nur aus dem geprüften Stand:

- #579 enthält bereits #575 (Zehnerwerkstatt `lib/features/learning/scenes/place_value/zehner_werkstatt_view.dart`, Guide `guide-g1-ten` „Über die Zehn bauen“ in `learning_workshop_guides.dart`) und #578 (Baby-Lumo-Tutor-Karte, Narration, Ownership).
- #581 liefert die wiederverwendbare Motion-Schicht (`LumoEquationReveal`, `LumoTaskReveal`, Reduced Motion) und erklärt 8+7 ausdrücklich als nächsten offenen Schritt. A04 soll hier nicht ein zweites Mal implementiert werden.
- #580 wird für den 8+7-Mathe-Slice **nicht** als Basis benötigt (keine gemeinsamen Dateien mit Werkstatt oder Motion). Wenn Sternenkristalle und Motion später gemeinsam liegen sollen: #580 und #581 auf #579 zusammenführen (Dateischnittmenge 0), danach 8+7 auf den vereinten Head. Nicht umgekehrt 8+7 auf `main` oder auf #530 setzen.
- `main` (`f53fb64`) enthält die Werkstatt und die Motion-Komponente nicht; eine Implementierung dort würde die Integrationslinie verfehlen.

Dieser Dokumentations-PR bleibt absichtlich auf `main` und enthält nur neue Dateien unter `docs/didaktik/`. Der Lernablauf 8+7 wird hier **nicht** implementiert.

## 6. Schutzgrenzen für jede Folgearbeitskopie

Nicht anfassen: Schreibtrainer, Journal-Editor, Belohnungssystem, `learning_content_commands*`, Branch `grok/motion-lernaufgaben-20261201`, PRs #530 und #550, fremde offene Branches, `main`-Merge, Force-Push, Löschungen.
