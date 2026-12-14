# LUMO 2126 · Übergabe für den GitLab-Bau (05.12.2026)

Status: **Quellkandidat, auf GitHub gesichert und lokal geprüft. Keine APK, kein
GitLab-Job, kein Gerät, keine Freigabe.** GitLab war aus der Arbeitsumgebung
nicht erreichbar (`curl: (6) Could not resolve host: gitlab.com`, kein
GitLab-Zugang hinterlegt). Die Übergabe #421 und der Entwurf
`handoff/lumo-gitlab-only-anruf-20261204` liegen nur auf GitLab und wurden
deshalb **nicht gelesen**. Vor dem Bau beides mit diesem Stand abgleichen.

## 1. Wo alles liegt

| | Repository (GitHub) | Zweig | Commit |
|---|---|---|---|
| Host (Flutter) | `Ullmann27/lumo-lernen` | `integration/lumo-gitlab-ready-20261205` | Kopf des Zweigs = Vertragscommit. Der Produktcommit steht als `host_base_commit` in `.gitlab/ci/source-contract.json`. |
| Nativ (Godot 4.6.3) | `Ullmann27/lumo-godot` | `integration/lumo-gitlab-ready-20261205` | `7d6be253764838e4309953ece238afff88d5a5b5`, Tree `045b80a6029283c71132fd92e91949fb366e3d2d` |

Version `0.15.23+2126`, Paket `dev.ullmann.lumo.lumo_lernen.coachpreview`,
`publish: false`. Basis Host: `fbe9eb16` (2125 plus Vormachen, 248 Aufnahmen,
LUMO anrufen, Startknopf). Basis Nativ: `8b761dc9` (Boxengasse, Pin von 2125).
`main` ist unberührt, kein Force-Push, fremde Zweige unverändert.

Die exakten Köpfe und der Produktcommit stehen zusätzlich in
`.gitlab/ci/README.md` (Abschnitt 2126) und in den Draft-PRs beider Repositories.

## 2. Was gemacht wurde

Host, in dieser Reihenfolge auf `fbe9eb16`:

| Commit | Inhalt |
|---|---|
| `fb795ffa` | Gesicherten Anruf-Patch (`tools/baby_tutor/website_v15/internal-session.patch` aus `df2901b4`) als echten Commit angewendet. Ergebnisbaum der Patchdateien identisch mit `dffdbd64` + Patch. |
| `a7da1e44` | Tafel 13 − 5 (`45f3eb86`) zusammengeführt. Ein Konflikt in `learning_content.dart`, beide Änderungen behalten. |
| `a1c52fd4` | Zwei Tests repariert, die schon auf ihren Ursprungszweigen fehlschlugen: 13 − 5 prüfte die falschen Steine; der Sprachkatalog zählte 187 statt 187 + 61. |
| `b49a322c` | Hauptmenü: Der Vollbreiten-Knopf „LUMO anrufen“ (`314cc3f8`) machte das Menü 56 dp höher und brach drei bestehende Hauptmenü-Tests. Der Einstieg ist jetzt die zweite Registerkachel neben „Hilfe“. |
| `3090b01b` | Kart-Freunde nennen die Dino-Schlucht beim Namen (22 Strecken). |
| `b953a1de` | Version 2126. `config/test-apk-request.json` wieder im Gleichschritt mit `pubspec.yaml`. Feste Streckenzahl 20 → 22. Reservierung eingetragen. |
| `063c272b` | Prüfplan nennt den umbenannten Strecken-Schritt. |
| `477c7629` | Nativer Pin `7d6be253`. Paketprobe kennt 11 Flügel. |
| danach | Diese Übergabe, dann der Vertragscommit (nur `.gitlab/ci/**`). |

Nativ, auf `8b761dc9`:

| Commit | Inhalt |
|---|---|
| `5c6f605a` | Dino-Schlucht (#261, `65901a2b`) mit der Boxengasse (#260) zusammengeführt, ohne Konflikte. |
| `5f30231c` | `kart_record_revision_regression` kennt die neue Strecke mit eigenem Rekordschlüssel `20261204-r1`. |
| `7d6be253` | Bühnenfotos 1920 × 1080 und Karten 512 × 288 für Apex-Lagune, Tiefenrausch und Dino-Schlucht, gerendert mit `scripts/tests/kart_track_stage_render.gd` aus den echten Strecken. Fehlende `.uid` ergänzt. |

## 3. Gefundene Blocker im GitLab-Bauweg und ihr Stand

Der GitLab-Port (`.gitlab-ci.yml`, `.gitlab/ci/host_ci.py`) führt die Schritte
aus `.github/workflows/lumo-intelligence-2-0.yml` aus. Er war seit 2113 nicht
mehr mitgeführt worden. Für 2124 und 2125 hätte **jeder** Job abgebrochen.

| Befund | Wirkung | Stand |
|---|---|---|
| `source-contract.json` zeigte auf 2113 und Nativ `5e3e136c` | Jeder Job bricht in `verify_source_contract` ab | Im Vertragscommit neu gebunden |
| `config/test-apk-request.json` stand seit 2117 still | `verify_test_apk_candidate.py source` bricht im APK-Job ab; die Vertragsprüfung ebenso | Behoben in `b953a1de` |
| `[KartCatalogManifest] PASS tracks=20` fest verdrahtet (Workflow zweimal, Abnahme-Sammler, Test) | APK-Job und native-qa „racing“ scheitern; der Katalog hat seit 2121 21 Strecken | 22, behoben in `b953a1de` und `063c272b` |
| Paketprobe verlangt je Strecke ein Foto ≥ 1920 × 1080; drei fehlten | APK-Job scheitert nach dem Bau, die APK gelangt nicht nach `release/` | Fotos in Nativ `7d6be253` |
| Paketprobe erwartete 10 Flügel, das Spiel hat 11 (Sternflügel seit 2121) | wie oben | Behoben in `477c7629` |

## 4. Was tatsächlich geprüft wurde

Werkzeuge: Flutter **3.44.0** aus `ghcr.io/cirruslabs/flutter:3.44.0`. Der
offizielle Download von 3.44.9 war gesperrt (`403 Blocked by DNS monitoring
proxy` für `storage.googleapis.com`). **Das CI bindet 3.44.9; diese Läufe
ersetzen den GitLab-Lauf nicht.** Godot 4.6.3 offiziell, SHA-256 des Binärs
`f64d4ed1…bfeb3` wie in `scripts/install_godot_for_build.sh`. Kein Android-SDK,
kein Emulator, kein Gerät.

| Prüfung | Stand | Ergebnis |
|---|---|---|
| `flutter pub get --enforce-lockfile` | `b953a1de` | ohne Änderung |
| `flutter analyze --no-pub --no-fatal-infos --no-fatal-warnings` | `b953a1de` | 0 Fehler, 4 vorbestehende Warnungen |
| `flutter test --no-pub --reporter expanded --timeout=60s --concurrency=2` (ganze Suite) | `b953a1de` | 4818 bestanden, 194 übersprungen, 0 Fehler |
| dieselbe Suite vor den Reparaturen | `a1c52fd4` | 4815 bestanden, 3 Fehler (Hauptmenü) |
| `node --test` in `server/lumo-ai-proxy` | `fb795ffa` | 39/39 und 4/4 |
| Python-Teil von `intelligence-tests` (104 + 80 + 23 + 16 + 31 + 15 + 8 Tests, Policy, Snapshot) | Produktcommit | alles bestanden |
| Python-Teil von `apk` „Quellstand und Godot-Pin festhalten“ einschließlich `verify_test_apk_candidate.py source` | Produktcommit | alles bestanden |
| `scripts/export_embedded_game.py` (Import und PCK-Export aus dem Pin) | Host `477c7629`, Nativ `7d6be253` | PCK 515.826.784 Bytes, Godot-Checkout danach sauber |
| Alle elf PCK-Prüfungen des APK-Schritts, unveränderter Skripttext | wie oben | Rückgabewert 0, alle PASS |
| `tools/validate_project.py`, `tools/validate_project.sh` (Nativ, vollständig) | `7d6be253` | bestanden |
| `tools/validate_2014.sh`, alle 18 Proben einzeln | `7d6be253` | 16 bestanden, 2 Fehler (siehe 6.) |
| Dino-Rennen, Streckenbühne 396, Items, Streckenwahl 204 über 22 Strecken, Musik 283 | `7d6be253` | bestanden |
| QA-Zertifikat in `tools/lumo-debug.keystore` | Quellstand | SHA-256 `a6b1ef61…db80702`, wie im Projektprofil |

Die Flutter-Suite lief auf `b953a1de`. Die späteren Commits ändern nur
`config/`, `ci/`, `.github/probes/`, `docs/` und `.gitlab/ci/`.

## 5. Aufträge → Commit → Prüfung → APK

In **keiner** APK enthalten: Für 2122 bis 2126 existiert laut
`config/android-version-reservations.json` keine Binärdatei. Die letzte belegte
APK ist 2121 (GitHub-Lauf 47159242571, Host `884e8919`, Nativ `6a9d198a`).

| Auftrag | Im Kandidaten durch | Geprüft wie | Offen |
|---|---|---|---|
| Tafel und Aufgabe behalten denselben Zustand (Pflichtfall 13 − 5) | `45f3eb86`, `a7da1e44`, `a1c52fd4` | `tafel_13_minus_5_test` bei 360 und 690 dp: Steine an der Tafel, Stand, Wiederholen, Schließen, Rückkehr, Scrollposition, alle 13 Steine in der Aufgabe | Android, Fold7 |
| Zehnerübergang vormachen, Hilfe passend zum Fehler, neue Aufgabe zum Selbstversuch | `0cb26b3f`, `a9dd3516` | `principle_board_test`, `principle_catalog_test`, Suite | Abdeckung laut #609 nur ausgewählte Plus-/Minusaufgaben, kleines Einmaleins, Umkehraufgaben, Silben. Weitere Themen und Klassen fehlen. |
| Zehnerstangen-Material ausbauen | Stand von 2124/2125 unverändert übernommen | Suite | Kein neuer Ausbau in dieser Sitzung |
| „Anhören“ und „Langsam wiederholen“ offline hörbar | `0326edd1` (248 Aufnahmen) | Katalog- und Dateiprüfung im Test, Wiedergabe nur über Test-Kanal | **Hörbarkeit auf Android nicht geprüft.** Freie neue Erklärungen sind laut #609 nur Text. |
| LUMO anrufen: Elternfreigabe, Minuten, Zuhören, Unterbrechen, Aufgabenanzeige | `9c41b2ca`, `dffdbd64`, `fb795ffa`, `b49a322c` | `test/lumo_call` 28 Tests, Server 43 Tests | **Echter Anrufbetrieb nicht geprüft.** In den Anruf-Dateien des Clients steht kein Schlüssel und keine Dienstadresse; der Anruf verlangt keine Kamera. |
| Hauptmenü, Cards, Sterne, Spielstände bewahren | `b49a322c` | drei Hauptmenü-Tests wieder grün, Cards- und Routing-Tests in der Suite | Gerät |
| Kart: Boxengasse | Nativ `8b761dc9` | native Prüfungen in 4. | Gerät |
| Kart: Dino-Schlucht | Nativ `5c6f605a`, `5f30231c`, `7d6be253`; Host `3090b01b` | Dino-Rennen, 22 Strecken in Wahl, Musik, Katalog, PCK | Gerät, Fingerlenkung |
| Escape Room, Intro | Stand von 2124 | Suite | Gerät |
| Wissenswelten/Weltall | **nicht enthalten** | – | Godot #262 ist laut eigener Beschreibung ein früher Zwischenstand ohne Lernroute und App-Kachel |
| Quizshow-Opt-in (`8b6573f`) | **nicht enthalten** | – | Auf GitHub nicht vorhanden |
| Spielewünsche aus `CONTINUE.md` (Dorf, Dorfverteidigung, Jump and Run, Schach, Cards-Film, Werkstatt) | **nicht bearbeitet** | – | offen |
| Signierte APK, Installation, Update ohne Datenverlust, Bilder oder Clip | **nicht erbracht** | – | braucht GitLab |

## 6. Bekannte offene Fehler

- `kart_rival_drift_items_regression` und `kart_stunt_continuity_regression`
  schlagen in `tools/validate_2014.sh` fehl, identisch schon auf dem
  unveränderten 2125-Pin `8b761dc9`; der erste auch auf `047be3b1` (2124),
  `4bdc2b17` (2123) und `6a9d198a` (2121). Der Rivale
  erhält beim Resonanztor „shield“ statt „pulse“ (Wert unter 0,9, weil er nach
  0,67 s noch langsam ist); im Looping „AI physically reaches apex upside
  down“. Diese Skripte laufen im genutzten Bauweg für diesen Zweig nicht. Ob
  Spiel oder Test anzupassen ist, ist eine Spielentscheidung.
- Die Referenzrennen im Schritt „Zwei vollständige Rennrunden auf allen 20
  Produktionsstrecken“ decken 20 der 22 Strecken. Sternwarte und Dino-Schlucht
  haben eigene Prüfungen im Godot-Repository.
- `native-qa` (vier Gruppen), `native-contracts`, der Flutter-/Gradle-Bau und
  die Emulator-Tour wurden hier nicht ausgeführt.
- Die drei neuen Streckenfotos hat Heinz nicht gesehen.
- Version 2126 ist nur gegen GitHub geprüft.

## 7. Weiter auf GitLab

1. #421 und `handoff/lumo-gitlab-only-anruf-20261204` lesen. Weicht der dortige
   Bauentwurf ab, gilt #421; diesen Stand dann als Quellstand übernehmen.
2. Prüfen, ob ein Android-Job läuft und ob 2126 dort frei ist. Sonst die nächste
   freie Nummer in `pubspec.yaml`, beiden Request-Dateien und der Reservierung
   gemeinsam setzen und den Vertrag neu binden.
3. Beide Zweige unverändert spiegeln (gleiche Commits, kein Squash):
   `git push <gitlab-host> integration/lumo-gitlab-ready-20261205` und dasselbe
   für das Godot-Repository. Das Godot-Repository wird im Bau weiterhin von der
   öffentlichen GitHub-Adresse gelesen (`native_transport_mode:
   github_public_bootstrap`).
4. Pipeline nur auf einem der drei erlaubten Zweige des Projekts 88341389
   starten (siehe `.gitlab-ci.yml`), über Web oder API. Die Kopfcommits tragen
   `[skip ci]`, ein Push allein startet nichts.
   - Liegt der erlaubte Zweig auf GitLab in der Historie dieses Stands: per
     Fast-Forward auf den Kopf dieses Zweigs setzen. Dann sind Quell- und
     Pipelinecommit identisch.
   - Sonst im dortigen Konfigurationscommit `LUMO_SOURCE_COMMIT` und
     `LUMO_SOURCE_TREE` auf den Kopf dieses Zweigs und dessen Tree setzen, in
     `.gitlab-ci.yml` und in `.gitlab/ci/host.yml`.
5. Für die APK genügen `intelligence-tests` und `apk`. `android-tour` braucht
   KVM, das die bisherigen Runner nicht hatten; `publish` bleibt dann rot.
   Der bestehende APK-Job richtet das Android-SDK selbst ein und nimmt dabei
   dessen Lizenzen an. Heinz verlangt einen Runner mit bereits freigegebenem
   SDK und keine neue Lizenzannahme: vor dem Start klären.
6. Am Artefakt prüfen: Paket, `versionName`, `versionCode` 2126, arm64-v8a,
   Zertifikat `a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702`,
   SHA-256, eingebetteter Pin `7d6be253`, PCK aus der APK. Erst nach
   vollständigem Rückdownload einen Link nennen.
7. Auf Android ARM64: Installation, Start, Lernablauf mit 13 − 5, hörbare Hilfe
   im Flugmodus, LUMO anrufen, ein Kart-Rennen, eine Cards-Runde, Update über
   2121 ohne Datenverlust. Fold7 und echten Anrufbetrieb getrennt ausweisen.

## 8. Auftrag für die nächste KI

> Du übernimmst LUMO 2126 auf GitLab. Lies zuerst diese Datei und #421.
> Quellstand: GitHub `Ullmann27/lumo-lernen` und `Ullmann27/lumo-godot`, jeweils
> Zweig `integration/lumo-gitlab-ready-20261205`; Nativ-Pin
> `7d6be253764838e4309953ece238afff88d5a5b5`. Spiegle beide Zweige unverändert
> nach GitLab (Projekte 88341389 und 88341388), prüfe laufende Android-Jobs und
> die Versionsnummer, und starte dann genau einen internen ARM64-Bau über den
> vorhandenen Weg aus Abschnitt 7. Melde den Bau nur mit echter Job-ID. Prüfe
> die fertige APK wie in Abschnitt 7 Punkt 6 und auf einem ARM64-Gerät wie in
> Punkt 7. Liefere privaten Download, Version, beide Commits, SHA-256,
> Signaturprüfung, Testergebnis und Bilder oder einen Clip aus der echten App.
> Offen und nicht als erledigt zu melden sind alle Zeilen mit Eintrag in der
> Spalte „Offen“ in Abschnitt 5 sowie Abschnitt 6. Kein Bau über GitHub, keine
> neue Lizenzannahme, keine Schlüssel offenlegen, keine Käufe, kein Push auf
> `main`, keine Store-Veröffentlichung, keine Prüfung abschwächen. Der
> Nullerstand ist erst erreicht, wenn alle vereinbarten Punkte integriert,
> auf dem Gerät geprüft und die signierte APK herunterladbar ist.
