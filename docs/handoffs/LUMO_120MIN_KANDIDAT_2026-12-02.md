# LUMO 120-Minuten-Kandidat · 2. Dezember 2026 (Claude)

Status: **QUELLKANDIDAT, headless geprüft. Keine APK, kein Gerät, kein Emulator, keine Freigabe.**
Alle Werte unten stammen aus tatsächlichen Läufen in einem Cloud-Container
(Linux, 4 CPU, kein Android-SDK, keine GPU) mit Godot 4.6.3-stable und
Flutter 3.44.9 / Dart 3.12.2.

## 1 · Basis und Unterschiede

| Repo | Arbeitszweig | Basis | Neu in diesem Lauf |
|---|---|---|---|
| lumo-godot | `claude/lumo-120min-candidate-8vwv09` | `c818194d` (`qa/lumo-kart-menu-and-prism-20261202`, Vorfahr 2120-Pin `55330e7`) + nur Doku-Commits aus `main` | `8b2014f4` Küstenboden-Wiederverwendung, `b9ffad64` Cards-Vorspanntest, `616c671a` Rivalen-Vorladen, `ef8a1705` Bodenkontakt, `0273ea5f` Lade-/Schritt-Messung, `edda5114` Straßenrahmen einmal, `7007faf6`/`20389fdc`/`f35b2ef1`/`34a77021` Radkontakt an Knickstellen |
| lumo-lernen | `claude/lumo-120min-candidate-8vwv09` | 2120-Pin `959144e` + `078dc42` (gedrehtes Punktefeld) + `3b51124` (Katalogaudit) + nur Doku aus `main` | `0e791b89` Punktefeld-Abnahmetests, `810b4ad2` fehlerartgerechte Punktefeld-Hilfe, `44024130`/`e64bd983`/`e4e4aaeb` Lernabläufe und Silben, `88559c4a` Baby-Lumo-Sprechbewegung, `c3f87e2b`/`0042cca4` Punktefeld-Fläche und Zählhinweis, `812a4d94` Pflanzen-Übung |

Nicht gefunden auf GitHub: Flutter/Android `8b6573f` und Godot `f2c775b`
(Quizshow-Opt-in-Entwürfe). GitLab (Projekte 88341389/88341388) war ohne
Zugangsdaten nicht lesbar (`could not read Username for 'https://gitlab.com'`).
Deshalb ist das Quizshow-/3D-Jump-Flag hier **nicht eingebaut und nicht geprüft**;
im 2120-Stand ist Quizshow normal sichtbar (`SpielweltRoutes.identities`).

Merge-Konflikte gab es nur in `CLAUDE.md`, `AGENTS.md`, `PROJECT_APK_PROFILE.md`:
Produktzweig-Fassung behalten, den APK-Abschnitt aus `main` wörtlich angehängt.

## 2 · Eigene Prüfung (nur headless, kein Gerät)

### Kart: Apex-Ladeengpass `_coastal_ground` (P0-Ruckler, Aufbauphase)

Ursache: Jeder 6-m-Streifen berechnete beide Randquerschnitte; der Endquerschnitt
von Streifen i ist exakt der Anfang von i+1 (auch an 160-m-Chunkgrenzen).
Korrektur: Endquerschnitt je Seite weitergeben; nach Lücken (Brücke, Bucht,
Schnitte) wird wie bisher neu berechnet. Datei
`scripts/games/kart_reference_environment.gd`.

Nachweis `scripts/tests/kart_coastal_ground_reuse_regression.gd` (gleicher Prozess,
gleiche echte Apex-Welt, unveränderte Kopie der alten Schleife als Orakel,
5 abwechselnde Runden):

| Messgröße | vorher | nachher |
|---|---|---|
| `_coast_section`-Aufrufe | 2.100 | 1.056 |
| Median CPU `_coastal_ground` | 832,971 ms | 431,196 ms (**−401,8 ms**) |
| Geometrie | – | 42 Meshes, 94.500 Vertices, Vertex/Normal/UV/Index-Arrays identisch, 21 Chunks, 307/307 Prüfungen |

Nur Container-CPU-Bauzeit dieser Funktion. **Keine Framezeit, keine GPU, keine
FPS, kein Fold7.** Unverändert grün: `kart_reference_coast_regression`,
`kart_reference_headland_geometry`, `kart_reference_quality_regression` (3.994),
`kart_reference_visibility_regression` (66), `kart_reference_course_contract` (1.087).

### Kart: Rivalen-Kaltstart (`616c671a`)

Die Rivalen-Karts werden beim Rennaufbau per `ResourceLoader.load_threaded_request`
vorgeladen, solange die Strecke gebaut wird (`kart_production_vehicle.gd`
`prefetch`, Aufruf in `kart_island.gd` außer Zeitfahren/Training). Gemessen im
Container: Apex-Rivalenaufbau 640 → 83 ms, Gesamtaufbau −497 ms; Tiefenrausch
neutral. Nachweis `kart_rival_prefetch_regression` (geladene Pfade = vorgeladene
Pfade, keine offenen Anfragen). Keine Framezeit, kein Gerät.

### Kart: scheinbar schwebendes Kart (`ef8a1705`)

Ursache gemessen: `kart_island` setzt geerdete Karts 0,035 m über die Fahrbahn
(Spielhöhe, in Physik und ~30 Tests verankert), die Produktionsreifen aller
24 Flottenkarts enden bei Fahrzeug-y = 0. Ergebnis: 3,50 cm Spalt über dem
gebauten Asphalt (Apex 1.055, Tiefenrausch 1.731 Messpunkte, Sonde
`scripts/tests/kart_asphalt_contact_probe.gd`). Im gerenderten Bodenblick
sichtbar (Himmelsstreifen zwischen Reifen und Fahrbahnlinie).

Korrektur: Spielhöhe unverändert; Spieler, Rivalen und Geist senken nur ihr
sichtbares Kart samt Fahrer, Lampen und Fernmodell um 0,035 m ab
(`set_road_contact_drop`). Garage und Menü behalten 0 und stehen weiter sichtbar
auf der Drehscheibe (Render geprüft). Nachweis `kart_road_contact_drop_regression`
(24 Karts: Reifenunterkante −0,035, Fahrer bleibt im Sitz, Rebuild, 0-Fall) und
Render vorher/nachher mit `kart_wheel_contact_capture.gd` (gl_compatibility unter
Xvfb, kein Mobile-Renderer). Grenze dieses ersten Fixes: An Knickstellen tauchten
Reifen tiefer ein als vorher. Das ist ersetzt, siehe nächster Abschnitt.

### Kart: Radkontakt an Streckenknicken (`7007faf6`, `20389fdc`, `f35b2ef1`, `34a77021`)

Review auf PR 258: Schweben nicht gegen Einsinken tauschen. Ursache gemessen: Der
Belag der Referenzstrecken war je 2 m ein einziges Viereck über 14–16 m Breite.
Wo sich die Querneigung ändert, knickte es entlang der Diagonale und lag zwischen
zwei Reihen bis 10,5 cm über der Fahrlinie (Apex 1167 m). Korrektur:

- Belag in 8 Querstreifen, als Indexpuffer mit geteilten Eckpunkten. UV und
  Ränder bleiben gleich.
- Das sichtbare Kart setzt je Rennschritt auf dem tatsächlich gezeichneten Dreieck
  auf (`LumoRaceKart.settle_on_deck`, `kart_world.deck_clearance`): höchstens
  3,5 cm abgesenkt, höchstens 10 cm angehoben.

Spielhöhe, Fahrphysik und Hauptmenü sind unverändert.

| Tiefste Reifendurchdringung (`kart_drawn_contact_bounds_regression`) | Apex-Lagune | Tiefenrausch |
|---|---|---|
| vor `ef8a1705` (alter Belag, schwebend) | −8,0 cm (1167,5 m, Spur 0) | −4,3 cm (467,5 m, Spur −3,5) |
| `ef8a1705` (feste Absenkung) | −11,5 cm | −7,8 cm |
| jetzt | −0,26 cm | −0,17 cm |
| ebener Belag jetzt, Luft | ≤ 0,13 cm | ≤ 0,10 cm |

Der Test misst alle 2,5 m auf drei Spuren mit vier Flottenkarts und einem senkrechten
Strahl je Reifen gegen die gebauten Meshes (74.382 Prüfungen). Fest verankert sind:
höchstens 2 mm Luft auf ebenem Belag; nirgends tiefer als vorher und nirgends tiefer
als 3 mm.

Kosten (Container-CPU, headless, kein Gerätewert):
- etwa 25 µs je Kart und Rennschritt
- Straßen-Vertices: Apex 180.234 → 201.438, Tiefenrausch 295.290 → 330.030
- Straßenbau: Apex etwa +25 ms, Tiefenrausch etwa +55 ms gegenüber dem
  Ein-Viereck-Belag (149 bzw. 248 ms)

Neuer Befund, nicht geändert (Fahrphysik): Bei Apex 920–930 m und 1035 m auf Spur
+3,5 schwankt die Querneigung der Fahrlinie um etwa ±3 cm je Meter. Das sichtbare
Kart wird dort bis 7,8 cm angehoben.

Vorbestehend rot und identisch auf `edda5114`: `kart_track_pieces_regression`
und `mobile_safe_area_regression`.

Betroffene Tests grün: `kart_vehicle_regression`, `kart_character_pose_regression`,
`kart_seated_root_regression`, `kart_production_lumo_tail_regression`,
`kart_reference_rival_regression`, `kart_physics_regression`.
**Vorbestehend rot:** `kart_production_lumo_seat_regression` (225 Prüfungen,
Sohlenkontakt comet/glider) schlägt auf dem unveränderten Stand identisch fehl;
nicht durch diesen Fix, Ursache nicht untersucht.

### Kart: Prüfstand c818194d auf diesem Kandidaten reproduziert

`kart_menu_preview_watchdog_regression` 40/40 · `kart_items_all_courses_regression`
4.545 auf 20 Strecken · `kart_catalog_variety_regression` 6.000 Ziehungen,
19 Items, 0 Dreierserien, 0 unzulässig · `kart_star_compass_regression` 166.
Nicht geprüft: echte Fahrt mit zwei Runden, Vorschaubilder auf Gerät, Framezeiten.

### LUMO Cards (natives Godot 4.6.3, erstmals in dieser Engine-Version)

| Test | Ergebnis |
|---|---|
| `cards_rules_regression` | PASS, 212.968 Prüfungen, 148.154 Züge |
| `cards_durchspiel_regression` (`--fixed-fps 60`) | PASS, 200 |
| `cards_table_regression` | PASS, 634 |
| `cards_safe_area_regression` / `_android_contract` | PASS, 2.194 / 20 |
| `cards_character_roster` / `punktlandung_reveal` / `lumo_head_steady` | PASS, 119 / 54 / 6 |
| `cards_opening_regression` | vorher **FAIL** (1), jetzt PASS (2× hintereinander) |

Befund Vorspann: Headless startet mit 64×64-Fenster, der Überspringen-Knopf lag
bei x = −74…52, die Berührung kam nie an. Diagnose bei 1280×720: erste Berührung →
`screen=select`, `overlay=select`, kein Spiel gewählt, Vorspann freigegeben.
**Produkt korrekt, Testvorrichtung fehlerhaft**; der Test setzt jetzt wie seine
Geschwistertests eine Fenstergröße. Kein Produktcode geändert.

Flutter-Seite Cards: `spielwelt_routing_test`, `embedded_game_service_test`,
`deep_link_router_test`, `spielwelt_semantics_action_test` → 27/27 PASS
(Route `cards` nativ, Ergebnis `cards-sternenstich-1` mit Quittung und
Doppelstern-Schutz, Deep Link `section=cards`). Cards steht in Routen, Hub-Auswahl
und Ergebnisbrücke; keine Sperre greift darauf über.

**Nicht geprüft:** Kachel → Bridge → Godot-Tisch auf Android, Pause/Resume,
Android-Zurück, frisches gegenüber bestehendem Profil auf Gerät.

### Lernen: Punktefeld 4×6

`test/guided_product_array_turned_hint_test.dart` (bisher offen) PASS.
Neu `test/guided_product_array_access_test.dart` 5/5 PASS: 200 % Schrift auf
320×640 ohne Überlauf, Android-48-dp- und Beschriftungsrichtlinie, Wischen
≥ 28 px dreht / 12 px nicht, reduzierte Bewegung ohne Animation, mit Bewegung
animiert. `tools/audit_primary_learning_catalogs.py`: PASS 60 Aktivitäten,
134 Sachfragen. `flutter analyze`: 0 Fehler, 4 vorbestehende Warnungen in
anderen Dateien. Volle Flutter-Suite auf `2a679f24`: 4.662 bestanden,
194 übersprungen, 0 Fehler (12:26 min).

Neu `810b4ad2`: Nach einer falschen Antwort passt sich das Übungs-Punktefeld
der Fehlerart an: Plus statt Mal (a + b), eine Reihe zu viel/zu wenig (± b,
Reihenanfänge markiert), ein Apfel je Reihe zu viel/zu wenig (± a, erste Reihe
markiert), knapp daneben (± 1–2). Hinweis als Live-Region, bleibt beim Drehen.
Hilfe erscheint weiter nur auf Anforderung; Sterne, Fortschritt und
Hilfe-Wertung unverändert. `test/guided_product_array_mistake_test.dart` 6/6,
Punktefeld- und Rechenhilfe-Tests (61) grün. Widget-Ebene, kein Gerät.

Nicht geliefert: modulare Garage nach Figma-Vorgabe (Teile-Slots, Vorher/Nachher,
Lernstern-Sperre; die vorhandene Garage mit Teilen, Lack und Tuning ist
unverändert), neue Streckensegmente (eigener Patch).

### CI auf GitHub

Alle Actions-Jobs beider PRs wurden **nicht gestartet**: „The job was not started
because your account is locked due to a billing issue.“ Kein Produkt-Testergebnis;
CI-Nachweis fehlt bis zur Aufhebung der Kontosperre.

## 3 · Build / Artefakt

Keine APK gebaut, signiert, geladen, installiert oder gespielt. Container ohne
Android-SDK/ADB/Gerät; der dokumentierte Bauweg (`scripts/build_unified_apk.sh`,
`tools/cloud/lumo_candidate.py`) läuft in der lokalen Produktionsumgebung.
APK 0.15.23+2120 war hier nicht abrufbar (GitLab ohne Zugang), Prüfsumme und
Signatur daher **nicht** erfasst.

## 4 · Nächster Schritt

Einen Kandidaten aus genau diesen beiden Köpfen in der vorhandenen lokalen
Produktionsumgebung bauen (Godot-Pin in `config/godot-source.json` auf den
Godot-Kopf dieses Zweigs setzen, neue Buildnummer aus
`config/android-version-reservations.json`), dann auf dem Fold7:
Apex/Tiefenrausch je drei kalte Starts mit `scripts/tests/kart_race_frame_sample.gd`,
Cards-Runde Kachel → Ergebnis → Rückkehr.

Erster Befehl für den nächsten Agenten (Godot, headless Nachweis wiederholen):

```bash
godot --headless --path . --audio-driver Dummy --script res://scripts/tests/kart_coastal_ground_reuse_regression.gd
```

## 5 · Sichtbarer Vorher/Nachher-Beleg

Kein Geräte-Screenshot oder Clip. Der Küstenboden ist geometrisch byte-identisch,
sichtbar ändert sich nichts außer der Ladezeit.

## 6 · Fortsetzung „Vom aktuellen Build zur sichtbar besseren App“

Prüfebene in diesem Abschnitt: **echter App-Lauf als Linux-Desktop-Build**
(Flutter 3.44.9, Xvfb 412×915, Bedienung per Maus/xdotool) für die Lernabläufe,
**Godot-Renderer im Container** (gl_compatibility unter Xvfb, Software-GL) für
Kart und Cards. Kein Android, kein Emulator, kein Gerät, keine APK.

### Lernen (lumo-lernen)

| Commit | Änderung | Beleg |
|---|---|---|
| `44024130` | Einmaleins: Rückmeldekarte erklärt a × b-Fehler in Worten des Punktefelds (plus statt mal, Reihe zu viel/zu wenig, je ein Apfel zu viel/zu wenig, knapp), ohne Ergebnis. Einzahl „1 Reihe/1 Apfel/1 Gruppe/1 Stein“. Silben: nur erste vertauschte Stelle markiert und benannt, „Mitklatschen“ als zweiter Weg. Wasserkreislauf: „Vorgang ansehen“ (kurzer Film), Standbild bei reduzierter Bewegung, falscher Schritt wird als Frage zum Zustand beantwortet, ganzer Kreis gelobt. | `learning_flow_help_paths_test`; 57 betroffene Testdateien 396/396; App-Lauf |
| `e64bd983` | Silben: Klatscher als Takt nebeneinander (im App-Lauf je 720 px breit) | Test ohne Fix FAIL, mit Fix PASS; App-Lauf |
| `e4e4aaeb` | Silben: Fehlermarkierung verschwindet nach dem Zurücklegen (im App-Lauf blieb „hier zuerst“ am inzwischen richtigen Stück) | Test ohne Fix FAIL, mit Fix PASS |
| `88559c4a` | Baby-Lumo: Körper-Sprechbewegung nur bei hörbarer Wiedergabe (`mediaAudibility`), Takt solange Ton läuft, drei wechselnde Varianten. Der Mund des Avatars folgte schon vorher nur hörbarer Wiedergabe. | neuer Fall in `honest_practice_flow_test`; 31 Testdateien mit `LearningContent` + Figurentests 258/258 |
| `c3f87e2b` | Punktefeld: Fläche folgt der Ausrichtung (2 × 10 reservierte vorher ein leeres 10 × 10-Quadrat, im App-Lauf gesehen) und wächst/schrumpft beim Drehen mit | Test ohne Fix FAIL, mit Fix PASS; App-Lauf vorher/nachher |
| `812a4d94` | Lernwerkstatt: Pflanzen-Übung heißt „Der Weg des Wassers in der Pflanze“ (Titel stand vorher wie der Wasserkreislauf da); Kennung `nature` unverändert | Katalogtests |
| `0042cca4` | Punktefeld: Zählhinweis der Kernaufgabe folgt dem gedrehten Feld (vorher nach dem Drehen von 10 × 3 weiter „Schritte von 3“) | Test ohne Fix FAIL, mit Fix PASS; Punktefeld-/Fehlerhilfe-/Lernablauf-Tests 18/18; App-Lauf 5 × 8 → gedreht „Schritten von 5“ |

Erreichbarkeit im regulären Pfad: Einmaleins über Start → „Mit Baby-Lumo üben“ →
Mathematik → Einmaleins. Silben („Wörter in Sprechstücke teilen“, 1. Klasse) und
Wasserkreislauf („Wasser verändert seinen Zustand“, 3. Klasse) über Start →
„3D-Lernwerkstatt mit Lumo“, Klassenfilter. Alle drei im App-Lauf von Anfang bis
Erfolg durchgespielt, jeweils mit absichtlichem Fehler.

Nicht geprüft: Stimme hörbar (Container ohne Sprachausgabe), Bildschirmleser,
Android-Lebenszyklus, Gerätegrößen außer 412×915 im App-Lauf (Widget-Tests 600 px).
Lernfortschritt, Sterne und Fehlerprofil sind unverändert (nur Anzeige).

### Spiele (lumo-godot)

| Prüfung | Ergebnis | Ebene |
|---|---|---|
| Menü-Kart nach Untermenüs (`kart_showroom_return_regression`) | PASS; Kart nach Rückkehr sichtbar (Hauptmenü 6.530, Garage 2.307, wiederhergestellt 3.056 Kart-Bildpunkte) | Render im Container |
| Menü-Wächter (`kart_menu_preview_watchdog_regression`) | PASS 40/40 | headless |
| Garagenweg Teil wählen → Vorschau am Kart → mit Lernsternen freischalten → montieren → Rennen → Neu laden (`kart_parts_flow_regression`) | PASS 226 Prüfungen | headless |
| Qualitätswahl bleibt nach Neustart (`kart_quality_persistence_regression`) | PASS | headless |
| Apex-Lagune: Kaltstart → ganzes Rennen → Ziel → Neustart (`kart_load_vs_step_probe`, `0273ea5f`) | PASS; Szene 3,07 s + Streckenbau 6,81 s, Neustart 1,61 s; 156,5 s Rennen, 16 Tore, 0 Rettungen; Schritt Median 4,05 ms, p99 9,34 ms, Max 40,4 ms, 14/9.390 > 16,7 ms | Render im Container |
| Tiefenrausch: dasselbe | PASS; Szene 3,35 s + Streckenbau 4,08 s, Neustart 1,44 s; 205,3 s Rennen, 16 Tore, 0 Rettungen; Schritt Median 3,83 ms, p99 11,99 ms, Max 33,5 ms, 25/12.317 > 16,7 ms | Render im Container |
| Cards-Runde: Auswahl → Einführung übersprungen → Partie → Rundenwertung → Endstand, alle vier Spiele (`cards_table_capture --only=hoch`) | `CARDS_TABLE_RENDER_PASS`, 15 Bilder 720×1280 | Render im Container |
| Ladezeit Apex/Tiefenrausch (`edda5114`): Straße und Apex-Küste berechnen den Straßenrahmen einmal je Stützstelle bzw. Querschnitt, beweisbar unnötige Straßennähe-Proben entfallen | Geometrie bitgenau gleich (`kart_reference_frame_cache_regression`, 11.267 Prüfungen inkl. 7.152 Küstenquerschnitten); Straße Apex 343 → 131 ms, Tiefenrausch 546 → 190 ms, Küstenquerschnitte 841 → 211 ms (headless CPU); 14 betroffene Kart-Abnahmetests PASS | headless |
| Radkontakt an Knickstellen (`7007faf6`, `20389fdc`, `34a77021`) | tiefste Durchdringung Apex −11,5 → −0,26 cm, Tiefenrausch −7,8 → −0,17 cm; ebener Belag ≤ 0,13 cm Luft; 33 Workflow-Fälle + 5 Kontakt-/Garagentests PASS, 3 vorbestehend rot | headless + Render im Container |
| Ladezeit gesamt, je Median aus 3 Wechselpaaren vorher/nachher, warmer Shader-Cache | Apex Kaltstart 3,68 → 3,28 s, Neustart 2,20 → 1,68 s; Tiefenrausch Kaltstart 3,17 → 2,87 s, Neustart 2,08 → 1,68 s | Render im Container |

Die frühere Einzelmessung von 6,81 s Kaltstart (Apex) war der erste gerenderte
Lauf; derselbe Code misst wiederholt 3,7 s. Vermutete Ursache ist die erste
Shader-Übersetzung (nicht gesondert nachgewiesen). Der übrige Kaltstart ist vor
allem erstes Bild (Software-GL), Fahrer/Effekte/Rivalen (~0,37 s) und Sterne/Items
(~0,2 s); der Neustart baut die Strecke weiterhin komplett neu auf.

Ladezeit und Rennschritt sind getrennt gemessen: Die Ladezeit ist Wanduhr bis zum
ersten Bild, der Rennschritt ist CPU-Zeit für Physik und Fahrzeuganimation.
Software-GL im Container: **keine FPS-, GPU- oder Fold7-Aussage.** Das
Hauptmenü ist das bestehende; der abgelehnte Bildentwurf ist nicht eingebaut.

Nicht geliefert: neue Strecke oder neuer Abschnitt (erst nach Geräteabnahme der
beiden Referenzstrecken sinnvoll). Cards aus der App heraus (Kachel → Bridge →
Godot → Ergebnis → einmalige Sterne) ist nur getrennt geprüft: Flutter-Seite
27/27 (Route, Quittung, Doppelstern-Schutz), Godot-Seite Tisch/Regeln; die
Verbindung braucht Android.

### Bilder (nicht im Repository, in der Sitzung übergeben)

`mathe_einmaleins_vorher_nachher.png` (App-Lauf, vorher 2120-Stand / nachher
`44024130`), `deutsch_silben_ablauf.png`, `sachunterricht_wasser_ablauf.png`
(App-Lauf), `kart_hauptmenue_nach_rueckkehr.png`, `kart_apex_lagune_fahrt.png`,
`kart_tiefenrausch_fahrt.png`, `cards_runde_auswahl_partie_wertung.png`
(Godot-Render im Container), `mathe_punktefeld_flaeche_und_hinweis.png`
(App-Lauf: vorher 2 × 10 mit leerem Quadrat, nachher 5 × 8 in beiden
Ausrichtungen mit passendem Zählhinweis), `kart_radkontakt_knickstellen_vorher_nachher.png`
(Godot-Render: Apex 1167,5 m, Apex 925 m, Tiefenrausch 467,5 m; vorher `ef8a1705`,
nachher aufgesetzt). Vorher-Bilder gibt es nur für Mathe und den Radkontakt.

### Build

Keine APK. Container ohne Android-SDK/Gerät; GitLab ohne Zugang. Version,
Signatur, Prüfsumme und Download entfallen daher.

## 7 · Baby-Lumo an der Tafel mit Meshy (3.12.2026)

Auftrag von Heinz: Charakteranimation ab jetzt in Meshy; Lumo soll zur Tafel
gehen, Nase und Mundbewegungen sahen komisch aus; das Ganze für jede Aufgabe
und jede Altersklasse.

| Commit | Inhalt |
| --- | --- |
| `2eaf819d` | Nase bleibt bei allen Mundformen ruhig (`steady_nose.py`, `mesh.json`) |
| `ad54b9dd` | Meshy-Skelett (24 Knochen) und zwölf Bewegungen als `meshy_motion.bin/json`; Überblenden im Skinning; Paketprüfer |
| `df0bc595` | Regie `TutorAct`: hereinlaufen, winken, erklären, zeigen, schreiben, richtig/falsch; Mund blendet auch beim Schließen |
| `295d3455` | „Hilf mir“ trägt die Zeile „Lumo kommt an die Tafel“ |
| `cf0f817d` | `tools/baby_tutor/README.md`: Meshy-Aufträge und Bauweg |

Wo es wirkt: `TaskTutorBoard` (Tafel jeder Aufgabe über „Hilf mir“, alle Fächer
und Klassen außer Schularbeit und Test, wie bisher) und `BabyTutorClassroom`
(Zehnerbrücke 7 + 5). Die Kugelwerkstatt behält ihre bisherigen Gesten.
Bewertung, Sterne und Hilfestufen sind unverändert; die Tafel öffnet weiterhin
nur auf Wunsch des Kindes.

Geprüft im Container (kein Gerät, kein Blender):

- `test/learning/baby_tutor_stage_test.dart`: 8 Tests – Regie, jeder Clip im
  Paket wird verwendet, Hereinlaufen bis zum Platz, ruhiger Bildschirm, Mund
  gleitet zu, Nase unbewegt (auf dem alten Netz schlägt dieser Test fehl).
- Bildfolgen aus dem echten Painter und Widget
  (`LUMO_TUTOR_LOOK=ordner flutter test test/learning/baby_tutor_look_capture_test.dart`):
  alle Clips, der Auftritt neben der Tafel über die Zeit und der
  Lernbildschirm mit Tafel in vier Aufgaben (Klasse 1 Plus bis 10, Klasse 2
  Silben, Klasse 4 Schriftliche Division, Klasse 4 Wasserkreislauf).
- Meshy-Rohmodell mit Gang in Godot 4.6.3 gerendert (Sichtprüfung des Rigs).
- Komplette Suite `flutter test` nach den fünf Commits: 4692 bestanden,
  194 übersprungen, kein Fehlschlag. `flutter analyze`: keine Fehler.

Meshy: 67 Credits in dieser Sitzung (Rigging 5, zehn Bibliotheksbewegungen 30,
zwei Text-zu-Bewegung 20, deren Übertragung 6, zwei Ruhehaltungen 6). Das
Konto wird mit einer anderen Sitzung geteilt und dort weiter verbraucht: Stand
am 3.12. erst 664, beim nächsten Abruf 539 Credits. Auftragsnummern stehen in
`tools/baby_tutor/README.md`.

Offen: Sichtung auf dem Android-Gerät (Tempo, Ruckeln, Größe auf dem Fold),
Blender-Sichtung der Gewichte, eigene Meshy-Gesten für die Kugelwerkstatt,
Reaktion auf richtig/falsch auch an der Aufgaben-Tafel (sie schließt heute
mit der Antwort).

## 8 · Kart: Profi-Lenkung und ruhige Bewegung bei Treffern (3.12.2026)

Anlass: Abnahmehinweis in `Ullmann27/lumo-godot` PR #258 zu `e26a4014`.
Zweig `claude/lumo-120min-candidate-8vwv09`, Kopf `94968192`.

| Commit | Inhalt |
| --- | --- |
| `b292765a` | Profi lenkt ohne Lenkträgheit (Tasten, Gamepad, Daumen im selben Rennbild). Gemütlich und Flott unverändert. |
| `81f297c4` | Ruhige Bewegung: getroffenes Kart schert höchstens 30° aus und kommt stetig zurück (vorher 90° und Sprung zurück). |
| `b24dd7de` | `kart_knockout_capture.gd` als Aufnahme ohne Prüfung ausgewiesen. |
| `94968192` | Raketen-Prüfung unabhängig von gespeicherten Renneinstellungen. |

Gemessen headless im echten Rennweg (Tabellen in der Beschreibung von PR #258):
Flott 12 Rennbilder bis zum Vollausschlag, 19 beim Gegenlenken, 7 beim
Loslassen; Gemütlich 15 / 23 / 8; Profi überall 1. `kart_steer_feel_regression`
und `kart_rocket_presentation_regression` (87 Prüfpunkte) bestehen, ebenso
`kart_rocket_fairness_regression` (394) und `kart_fahrgefuehl_regression` (104).

Vorbestehend rot, auf `34a77021` identisch und nicht behoben:
`kart_gameplay_items_regression` (Nordlicht-Quoten), `kart_item_ext_regression`
(Gewitterwolke über dem Ziel), `kart_camera_damping_regression` (Looping-Kamera).

Offen: Gerät. Kein Android-Lauf, kein gerendertes Bild der neuen
Ausscher-Bewegung. Der Host-Pin auf das Godot-Projekt ist unverändert; diese
Commits sind erst nach einem neuen Pin und Bau in der App.

## 9 · Hilfe „Erste Schritte“ und freiwillige Elternsperre (3.12.2026)

Auftrag und Regeln: `docs/ELTERNSPERRE_FREIWILLIG_2026-12-03.md`. Die Vorgabe
vom 3.10. („ohne PIN“) gilt weiter als Standard; neu ist nur, dass Eltern
selbst eine PIN setzen können.

- App: Kachel „Hilfe“ auf der Startseite, Knopf „Hilfe: Erste Schritte“ im
  Elternbereich, Schalter „Mit PIN absperren“ unter „Gerät und Sicherheit“.
- Website (`website-familie`, `34ca677b`): `#anleitung` beginnt mit denselben
  Schritten. Preise stehen seit `83e6e4f8` fest: Gratis-Einstieg, LUMO Lernen
  9,99 € je Monat, LUMO Lernen + Spiele 14,99 € je Monat.
- Offen: Adresse der Website. Ohne sie zeigt die App keinen Website-Knopf.
- Offen: Gerät. Kein Android-Lauf der Sperre, der Tastatur oder des Browsers.
