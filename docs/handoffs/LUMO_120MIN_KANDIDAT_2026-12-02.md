# LUMO 120-Minuten-Kandidat · 2. Dezember 2026 (Claude)

Status: **QUELLKANDIDAT, headless geprüft. Keine APK, kein Gerät, kein Emulator, keine Freigabe.**
Alle Werte unten stammen aus tatsächlichen Läufen in einem Cloud-Container
(Linux, 4 CPU, kein Android-SDK, keine GPU) mit Godot 4.6.3-stable und
Flutter 3.44.9 / Dart 3.12.2.

## 1 · Basis und Unterschiede

| Repo | Arbeitszweig | Basis | Neu in diesem Lauf |
|---|---|---|---|
| lumo-godot | `claude/lumo-120min-candidate-8vwv09` | `c818194d` (`qa/lumo-kart-menu-and-prism-20261202`, Vorfahr 2120-Pin `55330e7`) + nur Doku-Commits aus `main` | `8b2014f4` Küstenboden-Wiederverwendung, `b9ffad64` Cards-Vorspanntest |
| lumo-lernen | `claude/lumo-120min-candidate-8vwv09` | 2120-Pin `959144e` + `078dc42` (gedrehtes Punktefeld) + `3b51124` (Katalogaudit) + nur Doku aus `main` | `0e791b89` Punktefeld-Abnahmetests |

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

### Kart: Prüfstand c818194d auf diesem Kandidaten reproduziert

`kart_menu_preview_watchdog_regression` 40/40 · `kart_items_all_courses_regression`
4.545 auf 20 Strecken · `kart_catalog_variety_regression` 6.000 Ziehungen,
19 Items, 0 Dreierserien, 0 unzulässig · `kart_star_compass_regression` 166.
Nicht geprüft: echte Fahrt mit zwei Runden, schwebendes Kart, Vorschaubilder auf
Gerät, Rivalen-Kaltstart (~1,13 s), Framezeiten.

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
anderen Dateien. Volle Flutter-Suite (4.656) **nicht** gelaufen.

Nicht geliefert (Zeit): Fehlerart-spezifische adaptive Hilfe, Garage-Teile-Modul,
neue Streckensegmente.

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
