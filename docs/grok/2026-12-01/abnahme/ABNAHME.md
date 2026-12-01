# LUMO – Finale Abnahme 01.12.2026 (Grok)

**Status dieses Dokuments: ZWISCHENBERICHT** – wird im selben Branch fortgeschrieben.
Zeiten in Europe/Vienna (MEZ).

## Geprüfte Stände (ein Test gilt nur für seinen Commit)

| Repo | Stand | Was geprüft |
|---|---|---|
| lumo-lernen | `3d1df304` (+ nur Abnahme-Dumptest = `802e381c`) | Inhaltsdump 13.520 Aufgaben, `flutter analyze`, **volle** `flutter test` |
| lumo-lernen | `5367f909` (neuer Integrationskopf, Draft-PR #591) + Abnahmefixes = `c4cef6d2` | `flutter analyze`; volle `flutter test` **läuft** |
| lumo-godot | `c1468c5b` (#251) | Kaltimport 4.6.3, 33 Szenen headless, Regressionsskripte (läuft) |
| lumo-godot | `fd4d2638` (#252) | nur Code-Review (2 Dateien, reiner Testfix), nicht ausgeführt |
| lumo-lernen #582 `9b6e288b`, combined `1407cb66` | nur Diff-Review | nicht ausgeführt |

## Gesamturteil (vorläufig): **nicht bereit für die öffentliche Veröffentlichung – technisch/inhaltlich weitgehend bereit, rechtlich/Store offen**

Inhalte und Spiele sind in sehr gutem Zustand (keine Rechen- oder Lösungsfehler in 13.520 generierten Aufgaben, 0 Testfehler in der Vollsuite am alten Kopf). Die Veröffentlichung im Play Store bzw. der Verkauf scheitern derzeit an Datenschutz-/Store-Pflichten und an fehlendem geprüftem Release-Build.

## Blocker vor der Veröffentlichung

1. **Datenschutzerklärung/Impressum in der App fehlen.** `lib/features/settings/lumo_privacy_screen.dart` erklärt kindgerecht, nennt aber weder Verantwortlichen, Kontakt, Speicher-/Löschregeln noch einen Link zu einer öffentlichen Datenschutzerklärung. Google Play verlangt für Apps, die sich an Kinder richten, einen Datenschutz-Link im Store-Eintrag **und in der App**, auf einer aktiven, öffentlichen URL (kein PDF) mit Entwicklerangaben und Kontakt. Quellen: <https://support.google.com/googleplay/android-developer/answer/9859455>, <https://support.google.com/googleplay/android-developer/answer/9888076>.
2. **ML Kit nicht offengelegt.** ML Kit sendet Nutzungsmetriken an Google; Entwickler müssen das offenlegen (<https://developers.google.com/ml-kit/android-data-disclosure>, <https://developers.google.com/ml-kit/terms>). `PRIVACY.md` (Stand 15.10.2026) sagt „keine Analyse“ und erwähnt ML Kit nicht → Widerspruch, muss in Datenschutzerklärung und Data-safety-Formular.
3. **Families-Programm/Data safety/Altersfreigabe nicht erledigt** (Play Console: Zielgruppe, Data-safety, IARC-Fragebogen, Families-Richtlinie inkl. Kamera/Mikrofon-Offenlegung). Quellen: <https://support.google.com/googleplay/android-developer/answer/9893335>, <https://support.google.com/googleplay/android-developer/answer/11043825>. Nur in der Play Console durch Heinz möglich – nicht verifizierbar von hier.
4. **Kein geprüfter, release-signierter Play-Build (AAB) vom aktuellen Stand.** GitHub Actions sind wegen Abrechnung gesperrt; lokal wurde bewusst nicht gebaut/signiert. Play-Build muss `--distribution play` mit Paket `dev.ullmann.lumo.lumo_lernen` sein (`scripts/prepare_android.py:94–109` erzwingt das; `REQUEST_INSTALL_PACKAGES` und GitHub-Selbstupdate gibt es nur im Family-Build – im Play-Build verboten). Die bisherigen Test-APKs laufen als `…lumo_lernen.coachpreview` („Lumo Lernen Neu“). **Entscheidung Heinz:** Der Play-Paketname ist nach der ersten Veröffentlichung unveränderlich.
5. **Größe:** Testkandidaten-APKs ~740 MB. Play erlaubt so große Apps nur mit Play Asset Delivery; eine Messung (`scripts/measure_play_download.py`) eines aktuellen AAB liegt nicht vor.
6. **Gerätetest auf dem Galaxy Z Fold7 fehlt** für diesen Stand (nicht verifiziert).

## Wichtig

- **Elternbereich ohne Elternschranke (kein PIN, bewusst so).** Für Families: Links aus der App heraus, Kauf, Einstellungen sollten hinter einem Eltern-Gate liegen.
- **Einwilligung:** Unter 14 Jahren braucht es in Österreich die Einwilligung der Eltern (§ 4 Abs. 4 DSG), sofern personenbezogene Daten vom Anbieter verarbeitet werden. Derzeit bleibt alles lokal und externe Dienste sind hart gesperrt (`LumoExternalServicePolicy`) – das sollte in der Datenschutzerklärung so stehen.
- **Kein In-App-Kauf vorhanden.** „Kauf bald möglich“ braucht entweder Play-Bezahl-App (kein Code nötig) oder Google Play Billing; Verkauf über Website mit Freischaltung wäre für Play-Apps ein Richtlinienproblem.
- **Godot-Testskripte:** `kart_complete_menu_journey.gd:93` kompiliert im `--script`-Modus nicht (`PerformanceManager` als Bezeichner) und wird von keiner Pipeline aufgerufen → toter Test. `connect_four_runtime_regression` braucht `LUMO_C4_RUNTIME_DIR` (über `scripts/run_connect_four_runtime.py`), wird nachgeholt.
- **#252** (Jump-Test gibt Audio vor Exit frei) ist nicht in #251 enthalten; im lokalen Lauf an `c1468c5b` war `jump_regression` aber grün. Empfehlung: übernehmen.
- `flutter analyze`: 0 Fehler, 7 Warnungen, 326 Hinweise (Exit 1 nur wegen Hinweisen). Warnungen: doppelter Import `lib/features/home/home_content.dart:33`, ungenutzter Import `lib/features/magic_hub/lumo_magic_hub_screen.dart:16`, ungenutztes Feld `_ink` `lib/features/story/widgets/lumo_story_scene.dart:150`, zwei in Tests, zwei in Doku-Probes. 5× `use_build_context_synchronously`: `connect_four/lumo_connect_four_game.dart:149`, `games_content.dart:306`, `journal/lumo_journal_screen.dart:156`, `quiz/quiz_show_content.dart:359`, `story/lumo_story_setup_screen.dart:102`.

## Schön zu haben (Inhalt)

- Markenname „Lego“ in Artikel-Aufgaben; einzelne alberne Ablenker („nur Computer“, „Salz ist ein Fisch“).
- Einheit „St oder Sp“ fragt auch „Sch“ ab.
- Anführungszeichen uneinheitlich ("" im Quiz, „“ sonst).
- Klasse 4: Dezimalzahlen, Brüche addieren/erweitern gehen über den VS-Lehrplan hinaus (als Knobel markiert) – didaktisch prüfen.
- „Pinguine … vor allem Antarktis“ diskutabel; Formulierung „Er … Vorvergangenheit“ holprig.

## Aufgaben Klasse 1–4

- Programmatischer Dump (`test/grok_abnahme/content_dump_test.dart`, nur mit `LUMO_AUDIT_OUT`): alle 454 Klasse/Fach/Einheit-Kombinationen × Seeds + 120 Quizrunden je Klasse → 27.760 Zeilen, **13.520 eindeutige Aufgaben** (13.202 Generator, 318 Quiz), 0 Generatorfehler.
- Geprüft: 1.509 Rechengleichungen, 63 Quiz-Rechnungen, 358 Folgen/Brüche/Dezimal/Anteile, 111 Wortendungen, 86 Kalender, 31 Landeshauptstädte, Sachaufgaben (Umfang, Rest, Runden) → **0 Rechenfehler**. Keine doppelten Antworten, keine Lösung fehlt in den Wahlmöglichkeiten. 4 JSON-Fragebanken (je 50) sauber. Rechtschreibprüfung: 765 unbekannte Wörter alle händisch als Komposita/Austriazismen/Namen bestätigt.
- Sternenkristalle und neues Sternenobservatorium (Kl. 2/3/4, `stellar_observatory_graph.dart` am Kopf `5367f909`): alle Lösungen nachgerechnet, korrekt.
- **Echte Inhaltsfehler: 2 – behoben** (Commit `ea475242`):
  - F1 `lib/core/science_variety_extension.dart:175` – „Welches Tier gibt uns Milch?“: Ablenker Pferd/Hund/Katze sind ebenfalls Milchgeber → Huhn/Fisch/Schnecke.
  - F2 `lib/core/science_variety_extension.dart:340` – Radfahrprüfung „ab 10 Jahren“ unvollständig; StVO § 65 Abs. 2: ab 10, in der 4. Schulstufe ab 9 (<https://www.ris.bka.gv.at/Dokumente/Bundesnormen/NOR40276975/NOR40276975.pdf>, <https://www.oesterreich.gv.at/de/themen/mobilitaet/rad_fahren/1/Seite.610420>) → „ab 9 oder 10 Jahren“.
  - Danach 83 Sachunterricht-/Qualitätstests: +844, 0 Fehler.
- Nicht prüfbar: Uhr-/Diagramm-Aufgaben gegen das gerenderte Bild.
- „Plus bis 100 bekommt Zählszene bis 20“ (#582 `287f1494`): am neuen Kopf über #586 `8857d71a` enthalten.

## Tests (Flutter, `3d1df304`+Dumptest `802e381c`)

**4.382 bestanden, 0 fehlgeschlagen, 194 übersprungen** (27:44 min, `-j 4`). Übersprungen: 193 Screenshot-/Capture-Tests, die nur mit gesetztem Ausgabeordner laufen (`skip: _out == null` u. ä.: app_tour 18, learning_adventure 80, lumo_modernization 36, …) plus der Abnahme-Dump. Kein inhaltlicher Test übersprungen.

Neuer Kopf `c4cef6d2`: läuft (Ergebnis folgt).

## Spiele

| Spiel | Technik | Status |
|---|---|---|
| Logik (144 Rätsel, Sudoku/Kreuzwort) | Flutter | Tests grün, Sudoku eindeutig lösbar |
| Memory | Flutter + Godot-Tisch | Tests grün |
| Vier gewinnt | Flutter + Godot | Return-Test grün; Runtime-Test nachholen |
| Quiz-Show | Flutter | Tests grün |
| Welt / World | Godot | Szene lädt/läuft headless |
| Karten | Godot | Regeln + Durchspiel grün |
| Puzzle | Godot | Szene lädt; Tests laufen |
| Lauf (Run) | Godot | Szene lädt; Probes laufen |
| Rhythmus | Godot | Szene lädt; Test läuft |
| Schach | Godot | Regeln + Durchspiel grün |
| Sternenpost (Skypost) | Godot | Szene lädt; Test läuft |
| Sterne sammeln | Godot | Szene lädt; Durchspiel läuft |
| Kart | Godot | Szene lädt; Dschungel grün; `kart_complete_menu_journey` toter Test |
| Sprung (Jump), Schatzinsel, Bauen, Siedlung | Godot | Szene lädt; Jump/Bauen grün |
| Sternenkristalle/-observatorium | Flutter | Inhalte korrekt, Tests grün |

Godot: Kaltimport 4.6.3 Exit 0, 0 Fehler; alle 33 Router-Szenen laden, instanziieren und laufen 240 Frames ohne Skriptfehler.

## Geschützte Funktionen

Schreibtrainer (`lib/features/writing`), Journal-Editor (`lib/features/journal`), Belohnungssystem (`lib/features/rewards`, `lib/domain/rewards`) und bestehende Lerninhalte vorhanden; zugehörige Tests (writing_*, reward_*, journal_profile_isolation) in der Vollsuite grün.

## Nicht verifiziert

Galaxy Z Fold7 / echtes Gerät; APK/AAB-Build und Signatur (bewusst nicht); Play-Console-Angaben; Netzwerkmitschnitt; Uhr-/Diagramm-Bilder; Spielbarkeit über Headless-Tests hinaus (Bedienung, Spaß, Performance); #252, #582 und combined nicht ausgeführt.
