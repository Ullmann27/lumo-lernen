# Übergabe LUMO – Stand 08.12.2026

Für weiterarbeitende Entwickler (ChatGPT, Astra, Fable o. a.). Nur geprüfte Fakten; was nicht geprüft ist, steht unter „Nicht getestet“.
GitLab-Gruppe `continuum-devicce-ai-group1`, GitHub-Spiegel `Ullmann27/lumo-lernen`, `Ullmann27/lumo-godot`.
Regeln: nie auf `main` pushen/mergen, kein Force-Push, keine Branches/MRs löschen, keine Geheimnisse in Git. Paket `dev.ullmann.lumo.lumo_lernen.coachpreview`, Debug-Zertifikat SHA-256 `a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702`.

## 1. Branches, SHAs, MRs

### lumo-godot
| Zweck | Branch | SHA | MR |
|---|---|---|---|
| Basis | work/lumo-kart-portal-20261208 | ba270500 | – |
| Bot 1 Portal-Strecke | grok/kart-portal-strecke-20261208 | 2c3626c1 | !123 (Draft, offen) |
| Bot 2 Strecken | grok/kart-strecken-20261208 | 5e277bd8 | !124 (Draft, offen) |
| Bot 4 Abnahme | grok/kart-abnahme-20261208 | 4e672975 | !125 (Draft, offen) |
| Bot 3 Rennregeln | grok/kart-rennregeln-20261208 | 0acf9c2c | !126 (Draft, offen) |
| Grafik-Prototyp (NICHT integriert) | grok/kart-grafik-20261208 | 33f1c2b8 | !127 (Draft, offen) |
| **Integration** | grok/kart-integration-20261208 | **da1ee0b59f5795311040573d4f3cddc7db784726** | – |
| QA-Ref für CI | qa/lumo-2135-kart-integration-20261208 | da1ee0b5 | – |

Alle vier Merges konfliktfrei. Unversionierte Datei `meshy_tool_workbench_0.png` bewusst nicht committet.

### lumo-lernen
| Zweck | Branch | SHA | MR |
|---|---|---|---|
| Basis | work/lumo-systemcheck-aufgabenstimme-20261208 | 0736301e | – |
| Tafel-Nachhilfe | grok/lumo-tafel-nachhilfe-20261208 | e6a60103 | !434 (Draft, offen) |
| Release-Fixes | grok/lumo-release-fixes-20261208 | a8b0be02 | !435 (Draft, offen) |
| **Build-Branch** | integration/lumo-2135-abschluss-20261208 | – | – |
| ├ Merges (!434 + !435) | | b8d33b9979fa6d80d2e13ae5457b0c5b252e0d4d | |
| ├ Produkt-Commit P (Version 0.15.23+2135, Godot-Pin da1ee0b5, Testguthaben 2135) | | f561b8a2 | |
| └ CI-Commit C (nur CI-Dateien) – **gebauter Commit** | | 9b1ec031ae5614e59bf61c29eb47a304fae7ed4a | |

Diese Übergabe liegt als zusätzlicher `[skip ci]`-Commit auf dem Build-Branch (nicht Teil des gebauten Commits) und als Kopie in lumo-godot `docs/` auf `grok/kart-integration-20261208`.

### CI-Änderungen in C (nur für diesen Lauf)
- `.gitlab-ci.yml`: Branch-Regel auf `integration/lumo-2135-abschluss-20261208`.
- `.gitlab/ci/source-contract.json`: host_base = f561b8a2, native = da1ee0b5, `native_candidate_ref` = `refs/heads/qa/lumo-2135-kart-integration-20261208`, Version 0.15.23+2135.
- `.gitlab/ci/host.yml`: Variable `LUMO_APK_ONLY: '1'` schaltet intelligence-tests, flutter-full, native-contracts, native-qa, android-tour, publish ab (nur APK-Job, CI-Minuten sparen). Bearing-Marker 40 → 42 (Godot-Commit 432ad71b hat Mond/Vesta-Checks ergänzt).
- `scripts/verify_internal_premium_candidate.sh` + Test: Testguthaben an 2135/Build-Branch gebunden.
- Für einen vollen Lauf `LUMO_APK_ONLY` entfernen bzw. auf `'0'` setzen.

## 2. Build / APK
- Pipeline 3171261643 (Erfolg) → Kind-Pipeline 3171267039 (Erfolg), **nur ein Lauf**, nur APK-Job 18772186452 (Erfolg, ca. 26,5 min, Ende 20:23 Wiener Zeit).
- **Gebauter Commit: 9b1ec031** (lumo-lernen). Diese Übergabe wurde danach committet; die APK beruht auf 9b1ec031.
- Godot-Quelle im Build: da1ee0b5 (Engine 4.6.3, laut `release/SPLIT-APK-IDENTITY.json`).
- Datei: `release/Lumo-Lernen-Test-0.15.23-2135.apk`
- Paket: `dev.ullmann.lumo.lumo_lernen.coachpreview`
- versionName 0.15.23, versionCode 2135 (aapt2 badging)
- Signatur: apksigner „Verifies“, Signer `CN=Android Debug, O=Lumo Lernen, C=AT`, Zertifikat SHA-256 `a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702` = Referenz ✔
- Datei-SHA-256: `8e42e5a737e65b522a9381ca583d30bc3660a6b163f4798a1b2ce9fcffd51995` (= SHA256SUMS.txt im Artefakt)
- Größe: 785 491 325 Bytes
- Job: https://gitlab.com/continuum-devicce-ai-group1/lumo-lernen/-/jobs/18772186452
- Artefakt (ZIP): https://gitlab.com/continuum-devicce-ai-group1/lumo-lernen/-/jobs/18772186452/artifacts/download
- Pipeline: https://gitlab.com/continuum-devicce-ai-group1/lumo-lernen/-/pipelines/3171261643
- Nicht auf Gerät installiert/getestet.

## 3. Was getestet ist (headless auf Linux-Host, Godot 4.6.3 / Flutter 3.44.9 / Node 24)
**Headless-Läufe sind KEIN Gerätenachweis.** Auf dem Galaxy Z Fold7 wurde nichts geprüft.

lumo-lernen (auf b8d33b99; P und C ändern nur Version, Pin, CI-Konfiguration):
- Flutter-Gesamtsuite: **+5152 ~195 −0** (Referenz vorher +5007 ~195 −1; der native_sharing-Fehler ist durch den Mock aus !435 behoben).
- npm (Server): **100/100**.
- CI-Hilfstests: `.gitlab/ci/tests` 88 OK; tools/ci-Tests OK; Prämien-Kandidat-Unittests 4 OK.

lumo-godot (auf da1ee0b5):
- Rennregeln-Regulator: 51 Checks, 0 Fehler.
- Portal-Ereignis-Durchlauf: 23 Checks, 0 Fehler.
- Streckenideen live: 22 Strecken, 136 Checks, 0 Fehler.
- Rückkehr ins Menü (30×, beschleunigt, nicht gefahren): 692 Checks, 0 Fehler.
- CI-Proben vorab: Katalog-Manifest PASS tracks=22; Streckenwahl 204 Checks/38 Starts; StartHero 222/0; KartSampleMotor 378; KartMusicRefresh 306; WorkshopMotorVoices PASS; Expedition 147/0; Bearing 42/0; ExpeditionHost PASS; ProductionKart PASS (581); KartFleet PASS; Flotten-Spiegel 24 Karts; Film-SHAs stimmen.
- **Abnahme-Harness (`kart_portal_acceptance.gd --runs=3`, reduziert, ohne Render): 132 Checks, 18 Fehler – echte Befunde, nicht behoben:**
  - Ablaufplan hat 34 statt 40 Ereignisse (6 nur Kulisse).
  - Primitive Meshes: Erde/Saturn als SphereMesh, Warnschilder als BoxMesh auf 9 Strecken.
  - Welten Himmel/Kristall/Orbit/Finale nicht gebaut.
  - KI-Fahrer beenden Portal-Rennen nicht (0/5, 0/7, 2/11).

## 4. Nicht getestet
- Kein Gerätetest (Fold7, 60 FPS) für Kart, Tafel, Anruf.
- Kein gerenderter Bildvergleich der Integration (Harness ohne Render).
- In diesem CI-Lauf nur APK-Job; Flutter/Native-QA/Android-Tour in CI bewusst ausgelassen (lokal gelaufen, s. o.).
- Kein echter Sprach-Ende-zu-Ende-Test „Kind spricht → Lumo versteht Aufgabe → individuelle Hilfe“ auf Gerät.

## 5. Offene Punkte
1. **Menü auf 3 Runden** (grand_prix) bewusst nicht umgestellt.
2. **Portal-Strecke nicht im Streckenmenü** – ist privater QA-Einstieg (`WORLD.PORTAL_QA_ID`); Aufnahme braucht Menü, Katalog, Inventar (nicht klein).
3. **Veralteter Test „rabbit retains blink and ear joints“** – prüft alte Fahrermodelle, Produktionsmodelle haben andere Joints. Dokumentiert, nicht angepasst.
4. **Pendel-Hindernis** nur auf Profil „high“ gemessen (Rivalen-Treffer 4/131 = 3,1 %).
5. **Rivalen bremsen nicht**, wenn keine freie Spur existiert.
6. **13 von 22 Streckenideen offen** wegen fehlender Modelle (u. a. Dino, Hängebrücke, Gleis/Lore, Laternen, Sternschnuppe, T-Rex, Pottwal, Krake); 9 aktiv.
7. Befunde des Abnahme-Harness (Abschnitt 3).

### Grafikplan (aus `docs/qa/2026-12-08-kart-grafik-prototyp.md`, Branch grok/kart-grafik-20261208, !127)
- Ursachen des „alte Konsole“-Looks: untexturiertes Terrain, einfarbiges Umgebungslicht, hohe Sonne + Nebel, frühere Bilder mit opengl3 gerendert.
- Prototyp nur für `desert_drift` (`kart_modern_look.gd`, `kart_modern_terrain.gdshader`) – **abgelehnt, wirkt dunstig**, daher nicht integriert.
- Offen: Kart-Schatten, insgesamt noch kein moderner Look, kein Gerätetest.

### Tafel-Lücken (aus `docs/TAFEL_VERSTAENDNISTEST_2026-12-08.md`)
- Verständnisrate Runde 2: 94,4 % (vor Korrektur); 7 Flow-Checks grün.
- Ohne Tafel: Brüche, Prozent, Potenzen, Rechtschreibung, Mehrzahl, Sachunterricht.
- `serverSession` in der App nicht verdrahtet (bewusst nicht standardmäßig übergeben; Kinder-Cloud bleibt aus).
- Kein Gerätetest.

### Play-Store-Punkte (Release-Check 08.12.)
- `android:allowBackup` nicht gesetzt, `dataExtractionRules` fehlen.
- Elternschranke fragt nur, wenn eine PIN gesetzt ist (`lumo_help_screen.dart` ~103–118).
- GitHub-Repos öffentlich; Secret Scanning und Push Protection aus.
- Checkpoint-Branch `checkpoint/lumo-lerncoach-bewegungsfolgen-20261202` @09691025 erst nach Review übernehmen.
- Alte MRs: 204 (lumo-lernen), 98 (lumo-godot) – nicht geschlossen.
- Website-Preise 9,99 / 14,99 € auf website-familie @34ca677b prüfen.
- !435 behebt mounted-Checks, Test-Mock, „Jänner“, Schriftskalierung, Analyzer – **nicht** allowBackup und Elternschranke.

## 6. Offene Entscheidungen für Heinz
- KI-Anbieter für freie Fragen.
- Tafel kostenpflichtig oder gratis.
- 3D-Modelle kaufen oder generieren.

## 7. Nachtrag 08.12.2026 abends – Bau 2136 „Portal-Expedition fertig“ (Auftrag Heinz: „Bau sie fertig!!!!“)

### Zweige / SHAs
- lumo-godot `grok/kart-portal-fertig-20261208` (von `grok/kart-integration-20261208` @ f9ca161e):
  - 7c5c1dec – Portal-Expedition regulär im Streckenmenü
  - **ba36a9b22cb3044ebff3c5a29028de681c27e3c7** – Rivalen fahren nach dem Zieleinlauf ins Ziel (gebauter Godot-Stand, auch `qa/lumo-2136-kart-portal-20261208`)
- lumo-lernen `integration/lumo-2136-portal-20261208` (von a8acd745):
  - 229ec1c3 – Produkt-Commit (0.15.23+2136, Godot-Pin ba36a9b2, Katalog-Marker `tracks=23` in Workflow/Belegprüfung, Geist-Streckenname „Portal-Expedition“, Reservierung, Testguthaben 2136)
  - **09bcbeaa** – CI-Commit (Zweigregel, Vertrag, nur APK-Job) = gebauter Commit
- Beide auf GitLab und GitHub (Ullmann27) gespiegelt. Kein MR angelegt.

### CI-Build 2136: GESCHEITERT (kein APK)
- Pipeline 3171642334 → Kind-Pipeline 3171650219 → APK-Job 18775657040: **failed** (script_failure, 17,3 min, Ende 21:53 Wiener Zeit). Nur dieser eine Lauf; nicht neu gestartet.
- Grund: Die Paketprüfung des Godot-Pakets meldet `[Kart-PCK] FAIL portal_expedition_qa full-size track photograph` – `res://assets/kart/track_stage/portal_expedition_qa.webp` fehlt. Durch die Aufnahme der Portal-Expedition ins Streckenmenü (7c5c1dec) verlangt sie ein Streckenbild für die neue Strecke, und das gibt es im Repo nicht. Alle übrigen PCK-Prüfungen bestanden (ein FAIL insgesamt).
- Es wurde keine APK erzeugt („release/: no matching files“). APK-Prüfwerte für 2136 gibt es daher nicht. Die letzte geprüfte APK bleibt 2135 (Job 18772186452, gebaut aus 9b1ec031).
- Lösung (nicht umgesetzt, Heinz' Regel: keine Platzhalter statt Originalressourcen): ein echtes Streckenbild der Portal-Expedition rendern (`scripts/tests/kart_track_stage_render.gd`, Vulkan) und ablegen – oder Heinz entscheidet.

### Was fertig ist
1. **Portal-Expedition im Kart-Streckenmenü** (Katalog-Eintrag Nr. 23, ID bleibt `portal_expedition_qa` aus Kompatibilität mit Regeln/Tests). Eigene Kursrevision `20261208-portal1` (Bestzeiten nicht mit Holo City vermischt). Einstellungen werden auf dieser Strecke jetzt gespeichert. Musik der Strecke = Holo-City-Musik (wie bisher); Lernmenü-Musik und andere Strecken unverändert. Rennen-Fortsetzen (Sitzung) wird auf der Portal-Strecke weiterhin nicht gespeichert.
2. **KI-Fahrer erreichen das Ziel.** Ursache: Beim Zieleinlauf des Kindes fror das ganze Feld ein; zusätzlich setzte `_update_vehicles` das Rivalentempo jedes Bild auf 0. Rivalen lagen 1–9 % vor dem Ziel und kamen nie an (vorher 0/5, 0/7, 2/11). Jetzt fahren sie mit derselben KI und demselben Gate-Regler weiter, bis alle im Ziel sind (max. 120 s). Gilt für alle Rennen mit Gate-Regler (Portal, grand_prix). Das Abnahme-Harness misst jetzt nach dem Auslaufen (Änderung im Harness dokumentiert).

### Tests auf ba36a9b2 (headless, kein Gerätenachweis)
- Abnahme-Harness `--runs=3`: **135 Checks, 15 Fehler** (vorher 132/18). KI im Ziel: **5/5, 7/7, 11/11** (Auslaufen 28,5 / 32,6 / 17,2 s).
- Rennregeln-Regulator 51 Checks / 0 Fehler; Portal-Ereignis-Durchlauf 23 / 0; Streckenideen live 23 Strecken, 140 Checks / 0; Menü-Rückkehr 30× 692 Checks / 0 (beschleunigt, nicht gefahren, nicht speziell Portal); Regel-Rennen 0 Fehler; Portal-City-Fahrt 0 Fehler.
- Katalog-Manifest PASS tracks=23; Streckenwahl 210 Checks, 39 Starts über 23 Strecken (inkl. Portal-Expedition, über das Menü gestartet).
- Flutter: kart_friends_ui_test + kart_friend_ghost_test 15/15. Volle Flutter-Suite/npm für 2136 NICHT erneut gelaufen (Produktänderung gegenüber 2135: nur ein Streckenname in kart_friend_ghost.dart + Version/Pin/Marker).

### Weiterhin offen (bewusst nicht gemacht – Wochenlimit)
- Punkt 3 des Auftrags: Welten Himmel/Kristall/Orbit/Finale fehlen; 34 statt 40 befahrbare Ereignisse; Erde/Saturn als SphereMesh; Warnschilder als BoxMesh auf 9 Strecken. Nicht begonnen.
- Punkt 4: Menü auf grand_prix/3 Runden nicht umgestellt.
- Kein Gerätetest; keine Vulkan-Bilder erstellt.

## 8. Nachtrag 08.12.2026, 22:20–23:00 – Streckenbild Portal-Expedition, zweiter APK-Lauf
- lumo-godot `grok/kart-portal-fertig-20261208` = **b92b146fcb3c83ae37a3bd67ffb99149114b081d**: echtes, aus dem Spiel gerendertes Streckenbild `assets/kart/track_stage/portal_expedition_qa.webp` (1920×1080) und Karte `cards/portal_expedition_qa.webp` (512×288), gerendert mit `scripts/tests/kart_track_stage_render.gd` (Vulkan Forward+, Software-Gerät llvmpipe), Kamera f=0.750, Seite −1 (Weltraum-Abschnitt mit Portal-Bogen). `.import` wird wie bei den anderen Streckenbildern nicht versioniert (`.gitignore`). Kein Ersatzbild.
- Lokale Nachstellung der PCK-Prüfung (Probe aus lumo-lernen `.github/probes/lumo_kart_driver_package_probe.gd`, Phasen assets+--console-assets und race): PASS, „portal_expedition_qa full-size track photograph“ bestanden.
- lumo-lernen `integration/lumo-2136-portal-20261208`: 7f715e6b (Godot-Pin b92b146f), **7945f368** (Vertrag) = gebauter Commit.
- Pipeline 3171865440 → Kind-Pipeline 3171871103 → APK-Job 18777709152: **failed** (script_failure, 18,9 min, Ende 22:56 Wiener Zeit). Nicht neu gestartet.
- Grund: `[KartMusicRefresh] FAIL: course has an explicit music theme: portal_expedition_qa` und `FAIL: correct packaged music master: portal_expedition_qa` (311 Checks, 2 Fehler). Die Portal-Strecke hat keinen Eintrag in `MUSIC_THEMES` (`kart_audio.gd`); im Spiel wird für sie die Holo-City-Musik abgespielt (Zuordnung in `kart_island.gd`).
- Es wurde keine APK erzeugt. Die letzte geprüfte APK bleibt 2135 (Job 18772186452).

## 9. Nachtrag 08.12.2026, 23:00–23:45 – dritter APK-Lauf 2136: ERFOLGREICH
- lumo-godot `grok/kart-portal-fertig-20261208` = **89da4f8eec6d389c0579f9ff0329f4b2b17854c3** (auch `qa/lumo-2136-kart-portal-20261208`): `"portal_expedition_qa": "neon"` in `MUSIC_THEMES` (`kart_audio.gd`). Gleiches Thema wie Holo City, das im Rennen ohnehin läuft.
- Vorab lokal gegen 89da4f8e gelaufen, alle grün: PCK-Probe assets+--console-assets (286 PASS) und race (22 PASS), Intelligence2083Pack PASS, KartSampleMotor 378/0, KartMusicRefresh 311/0 (23 Strecken), WorkshopMotorVoices PASS, ProductionKart PASS (581), KartFleet PASS (24), Katalog-Manifest PASS tracks=23, Streckenwahl 210/0 (39 Starts, 23 Strecken), StartHero PASS (222/0), Expedition 147/0, Bearing 42/0, ExpeditionHost PASS 18, KartAudio PASS.
- lumo-lernen `integration/lumo-2136-portal-20261208`: 95bdda8a (Godot-Pin 89da4f8e), **95a7a6b4** (Vertrag) = gebauter Commit.
- Pipeline **3172000854** → Kind-Pipeline **3172005646** → APK-Job **18778867175**: **success** (25,8 min, Ende 23:38 Wiener Zeit). Genau ein Lauf. Alle Proben im Job PASS, auch „portal_expedition_qa full-size track photograph“.
- APK `release/Lumo-Lernen-Test-0.15.23-2136.apk`: Paket `dev.ullmann.lumo.lumo_lernen.coachpreview`, versionName 0.15.23, versionCode 2136; Signatur „Verifies“, `CN=Android Debug, O=Lumo Lernen, C=AT`, SHA-256 `a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702` = Referenz; Datei-SHA-256 `d93b98ad10e22890579116432045a45ba129c96d7f6a707b6bd0837477d4da3b`; 785 991 949 Bytes. Menümusik-SHA 381c0424… unverändert. Flutter-Quelle 95a7a6b4, Godot 89da4f8e.
- Job: https://gitlab.com/continuum-devicce-ai-group1/lumo-lernen/-/jobs/18778867175
- Artefakt: https://gitlab.com/continuum-devicce-ai-group1/lumo-lernen/-/jobs/18778867175/artifacts/download
- Nicht auf Gerät installiert/getestet.
