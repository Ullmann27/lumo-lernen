# Native LUMO → LUMO-Lernen: tatsächlicher PCK-Kandidat, Abnahme gesperrt

**Status: EXECUTION_BLOCKED / CANDIDATE_NOT_RELEASE. Ein tatsächlich exportiertes und isoliert gestartetes PCK liegt vor. Es ist keine native Gesamtfreigabe und keine Android-Freigabe; diese Übergabe aktiviert keinen Godot-Pin.**

## Nachprüfbarer Quellstand und tatsächliches PCK

Der aktuelle native Kandidat ist [96a1a23f8668c93e38c54cfd34d831c9b3dc17f3](https://github.com/Ullmann27/lumo-godot/commit/96a1a23f8668c93e38c54cfd34d831c9b3dc17f3), Tree `3883203f5a779f4bc0a40889582ab24f2a13cbce`. Er liegt auf `integration/lumo-dual-platform-20261130` in [Draft PR #242](https://github.com/Ullmann27/lumo-godot/pull/242). Commit, Tree, PR-Head und der zugehörige vollständige GitHub-Prüflauf wurden über die Anbieter-API zurückgelesen. Der frühere Konsolidierungscheckpoint `45f9d4c81e0ccf8a973050c53dac14437af3f36f` bleibt historische Herkunft und ist kein neuer Host-Pin.

| Tatsächlicher Export | Wert |
| --- | --- |
| Datei | `lumo_game.pck` |
| Quelle | `96a1a23f8668c93e38c54cfd34d831c9b3dc17f3` |
| Tree | `3883203f5a779f4bc0a40889582ab24f2a13cbce` |
| Android-PCK-Größe | **479059800 Bytes** |
| SHA-256 | **`48ee3f1d21f56ba8766b62c03bacb5fa0446608c850eca3a0a76908025727642`** |
| Engine | `4.6.3.stable.official.7d41c59c4` |
| Export | Exit 0; keine Enginefehler im Exportprotokoll |
| Freigabe | **CANDIDATE_NOT_RELEASE** |

Die tatsächliche PCK-Datei wurde für diese Übergabe erneut gelesen: Größe und SHA-256 stimmen mit der Tabelle und der gelieferten `lumo_game_source.json` überein. Der speicherbare Übergabesatz enthält zusätzlich `candidate-manifest.json`, `provider-runs.json`, `pck-boot-probe-final.json` und die Prüfsummen. Die persönliche Übergabe ist als **`LUMO_NATIVE_CANDIDATE_96a1a23f_20261130_NOT_RELEASE.zip`** gesichert: **465258464 Bytes**, ZIP-SHA-256 **`fa51e7fa7f475a421331d1233e66ba9d25254bdf0e29c29c5f52d39c248b154d`**, CRC-Prüfung bestanden. Dieses persönliche Paket ist keine öffentliche CI-Downloadquelle und kein originales Anbieter-Abnahmeartefakt. Es wird nicht als automatisiert abrufbare Buildquelle vorausgesetzt.

GitHub bleibt die führende Quelle. Für eine zweite Abnahme muss GitLab exakt denselben kanonischen Commit und Tree frisch auschecken und importieren. Falls die Pipeline aus einem separaten Infrastrukturcommit startet, müssen Produktcommit und Ausführungscommit getrennt ausgewiesen und die ursprünglichen Pipelinevariablen über die Anbieter-API gebunden werden. Ein frischer Checkout aus GitHub im GitLab-Runner beweist keine vollständige Repository-Spiegelung.

## Tatsächlich bestandene isolierte Packprobe

Die externe [Probe `tools/ci/native_pck_boot_probe.gd`](https://github.com/Ullmann27/lumo-godot/blob/96a1a23f8668c93e38c54cfd34d831c9b3dc17f3/tools/ci/native_pck_boot_probe.gd) öffnete die konfigurierte Produktionshauptszene aus dem neuen PCK und beobachtete die echte Hub-Route, das vorhandene Modell und laufende Audioobjekte.

| Beobachtung am neuen PCK | Ergebnis |
| --- | --- |
| Prüfungen | **28/28 bestanden**, 0 fehlgeschlagen |
| Hub erreichbar | Nach **535 ms**, normale Route `games` |
| Original-Lumo | Nutzbar, **65 Bones**, alle **9 erforderlichen Clips**, Animation tatsächlich aktiv |
| Audio | **2 reale Playbacks**, **3 beobachtete Streamreferenzen** |
| Kontrollierte Freigabe | Nach **8 Frames / 123 ms** keine der beobachteten Playback- oder Streamreferenzen mehr gehalten |
| Prozess/Engine | Exit 0; keine Enginefehler oder Leakmeldungen |

Der finale, für diese Werte tatsächlich gelesene Nachweis heißt `pck-boot-probe-final.json` und hat SHA-256 `ce436e3b326da9e39939bc0c7b7561d48c2b88ee2cbe0af9684bee6a2a2aff19`. Das zugehörige `delivery-pck-boot.log` meldet `[NativePckBoot] PASS route=games lumo=usable bones=65 audio=released checks=28`.

Der im Quellcommit bewahrte [rote/grüne Harnessvergleich](https://github.com/Ullmann27/lumo-godot/blob/96a1a23f8668c93e38c54cfd34d831c9b3dc17f3/docs/evidence/native-pck-boot-20261130/README.md) betrifft ausdrücklich den Vorgänger `163efaf251ae962275ad9fa40e7419edb17793fd` und dessen PCK `9a25df7d…`. Er dokumentiert den falschen Controller-Print und die Leaks beim erzwungenen CLI-Ende sowie die korrigierte kontrollierte Probe. Seine damaligen 718/132 ms werden nicht dem neuen PCK zugeschrieben. Produkt-Audiofunktionen oder Fehlerfilter wurden durch diese Harnesskorrektur nicht ersetzt.

**Der bestandene isolierte Packstart prüft weder sämtliche Spielefunktionen noch sichtbare Qualität, komplette Gegnerrunden, beide Anbieterläufe oder ein Androidgerät.**

## Tatsächlicher Anbieterstatus und offene Ausführung

| Bereich | Nachweis und Status |
| --- | --- |
| Vollständige GitHub-QA | [Run 46374636426](https://github.com/Ullmann27/lumo-godot/actions/runs/46374636426) für exakt `96a1a23f…`: `completed/failure` |
| Planjob | `141699179676`: `runner_id:0`, `steps:[]`, fehlgeschlagen |
| Native Job | `141699195141`: übersprungen, keine Schritte |
| Acceptance-Proof | `141699195330`: übersprungen, keine Schritte |
| Produktprüfungen auf GitHub | **Nicht ausgeführt**; die genaue Infrastrukturursache dieses Laufs ist nicht gesichert |
| GitLab-Vorbereitung | Projekt `89650561`, [Draft MR !1](https://gitlab.com/continuum-devicce-ai-group1/lumo-godot-import-20261130/-/merge_requests/1), Bootstrap `bfbfdad302079ef0ed7b91c9f86318b75ed81cc0` |
| Zweite GitLab-Abnahme | **Nicht gestartet**, da keine erfolgreiche vollständige erste GitHub-Abnahme vorliegt |

Die lokale Raster-/Material- und Intro-Renderprüfung bleibt durch `EPERM` beim X11-Socket blockiert. Vollständige Gegnerfahrten wurden abgebrochen; vollständige Ergebnisse und die genaue Abbruchursache sind nicht gesichert. Tatsächliche Androidintegration, Geräteverhalten/-leistung und APK-Signaturherkunft sind weiterhin nicht abgenommen. Diese offenen oder infrastrukturell verhinderten Prüfungen werden getrennt vom nachgewiesenen Geometriefehler geführt.

## Konkreter offener Produktbefund

Der [dauerhaft gesicherte BVH-Beleg](https://github.com/Ullmann27/lumo-godot/blob/a62236a4483ee7d919ff8ca8cdf1be1b9020cf2a/docs/evidence/kart-driver-clearance-20261130/full-fleet-bvh-summary.json) und die [zugehörige Erläuterung](https://github.com/Ullmann27/lumo-godot/blob/a62236a4483ee7d919ff8ca8cdf1be1b9020cf2a/docs/evidence/kart-driver-clearance-20261130/README.md) wurden über GitHub gelesen. Sie belegen folgenden lokalen Prüfablauf:

| Prüfung | Ergebnis |
| --- | --- |
| `scripts/tests/kart_tail_fleet_capture.gd` | 648 Prüfsamples erfolgreich erfasst |
| `tools/lumo_kart_art/review/verify_tail_fleet.py` | 648 von 648 Samples mit mindestens einer Verletzung; insgesamt 2457 Einzelverletzungen über 24 Designs |
| Betroffene Bereiche | Fahrer-/Karosserie- und Schweif-/Karosserieüberschneidungen |
| Visuelle Gesamtbeurteilung | Offen; aus dem geometrischen Befund folgt keine abschließende visuelle Diagnose |

Die erfolgreiche Datenerfassung ist keine bestandene Geometrieprüfung. Der Beleg enthält 72 Zeilen für 24 Designs × 3 Detailstufen mit jeweils neun Posen. Die separaten Kontaktgrenzen bestehen: maximal 0,980442 mm Handfehler, 0,000537 mm Fußfehler und 0,004566 mm Sohlenfehler. Freie Schweif-/Körper-Selbstkontakte sind null. Diese bestandenen Teilgrenzen heben die Karosseriefehler nicht auf.

Die gesicherte R03-Werkzeugarbeit ist ausdrücklich ein unterbrochener, inaktiver Entwurf. Eine neue Kandidaten-GLB sowie die anschließende vollständige Kandidaten-BVH- und Renderprüfung wurden nicht bestätigt. Infrastrukturprobleme, ein nicht gestarteter Runner oder ein abgebrochener Export werden getrennt von dem nachgewiesenen Produktbefund geführt.

## Bereits im Host durchgesetzte Grenzen

[LUMO-Lernen PR #561](https://github.com/Ullmann27/lumo-lernen/pull/561) ist in `integration/lumo-fleet-audio-2106-20261129` gemergt, Commit `ee0fb1d3c5c785d6450e21f26b2d81f03dc1dab5`. Er erzwingt frische native QA, originale Anbieterartefakte und eine separate Abschlussausführung nach abgeschlossenen QA-Läufen. Die Veröffentlichung ist außerdem an den bestehenden Produktauftrag gebunden.

Der zusätzliche Hostadapter `e764a33f14f4d567cd38bed5723ef72de8121267` erhält den bisherigen Modus identischer Pipeline- und Produktcommits. Nur eine ausdrücklich aktivierte native Transportpolicy darf einen separaten GitLab-Ausführungscommit verwenden; dann sind der kanonische Produktcommit, der erste GitHub-Lauf und die originalen Pipelinevariablen Pflicht. Die vollständige native Godot-Versionskennung darf mit dem semantischen Host-Pin `4.6.3` übereinstimmen, wenn zusätzlich **derselbe gepinnte ausführbare Engine-Hash** vorliegt: `f64d4ed19fc9df9440321653fcc80df8c6e365ba7b6de0a29e2cfa9fa71bfeb3`.

Für diesen Adapter wurden 17 lokale Abschluss-/Archiv-/Übergaberegressionen tatsächlich ausgeführt und bestanden. Zusammen mit 25 Tests des übernommenen gemeinsamen Prüfers und 16 Tests der Veröffentlichungsgrenze bestanden **58 lokale Gate-Regressionen**. Der übernommene Prüfer ist bytegleich mit [Native-CI-Commit 4038bb8](https://github.com/Ullmann27/lumo-godot/commit/4038bb8e3d53d5e823e3016959724150811c075e), wurde dort erneut zurückgelesen und hat SHA-256 `bf20e3f1e7a754c7bcb7fcaa1aa2d54e714472ea049470180e31729d65d89307` und prüft auch die explizite Transportfreigabe, die originalen eindeutigen Pipelinevariablen und das vollständige Build-Abhängigkeitsmanifest. Sie prüfen unter anderem fremde Läufe, falsche Quellen, veränderte Originalarchive, unbelegte Transportbehauptungen, falsche Engine-Binaries und eine abweichende PCK im tatsächlichen APK. Zusätzlich müssen alle drei nativen Vertragsdateien reguläre Dateien aus dem tatsächlichen Host-HEAD sein; unversionierte, veränderte oder verlinkte Dateien werden vor und nach der Anbieterprüfung abgewiesen. Diese Regressionen sind keine Godot-, Android- oder Spieleabnahme.

Der Abschlussworkflow kann den bereits vorgesehenen nativen Lesetoken `LUMO_GITLAB_READ_TOKEN` verwenden und fällt auf den bestehenden Namen `GITLAB_TOKEN` zurück. Das legt keine neuen Zugangsdaten oder Berechtigungen an.

Die Hostdatei `config/godot-source.json`, Versionsnummer und Veröffentlichungsfreigabe bleiben unverändert. Die historischen Pins `67ba1b0e516bb685dbbb84350f180715a0213077` und `76d7f0ab8996728e294665ef2c9dc3f8b84c6bed` sind für die endgültige konsolidierte Freigabe weiterhin ausdrücklich gesperrt.

## Erhalt des neueren GitLab-Hosts

Der eigenständige Hostkandidat in GitLab-Projekt `88341389` bleibt erhalten:

- Produktcommit `549b9259608bb7b04cacccd65dcbab979bb2467d`.
- Tree `27d4aa241e74aeb275d2e233cd5c64e3f545eb85`.
- Separater Ausführungscommit `354a08661d903cb72ee25de8f7730773581f8458`.

Seine bestätigten Verbesserungen sind vor einer vollständigen Host-Migrationsaussage nach GitHub zurückzuführen. Diese Übergabe ersetzt oder überschreibt den Kandidaten nicht und erklärt seine alten nativen Pins nicht für aktuell.

## Verbindlicher Übergabevertrag nach tatsächlicher Abnahme

Erst nach einem erfolgreichen vollständigen GitHub-Lauf und einem danach gestarteten frischen GitLab-Lauf desselben endgültigen Produktstands darf die Übergabe aktiviert werden. Beide Beweispakete müssen originale Anbieterartefakte sein, durch Live-API-Laufstatus und Artefaktidentität bestätigt. Quell-, Ressourcen-, Abhängigkeits- und vorgeschriebene Build-Umgebungsmanifeste müssen zusammenpassen.

Der native Lieferumfang muss die tatsächlich akzeptierte PCK, ihre Byteanzahl und SHA-256, die Quellmetadaten und die getestete native Policy enthalten. Die aktive Hostdatei `config/godot-acceptance.json` verwendet dann `game.native-handoff/v1` mit `source_commit`, `github_run_id`, `gitlab_project_id`, `gitlab_pipeline_id` und `pck_sha256`. Die byteidentische native Policy liegt unter `ci/native-dual-platform-policy.json`.

Das endgültige Host-APK muss genau eine `assets/lumo_game.pck` und eine `assets/lumo_game_source.json` enthalten. Die Sidecar-Datei bindet `revision`, `engine`, `pck_sha256` und `bytes` an die tatsächlichen PCK-Bytes. Der Hostprüfer lädt die ursprünglichen nativen Anbieterbelege erneut und vergleicht genau das eingebettete Pack. Eine nachträgliche Neu-Exportierung mit anderen Bytes benötigt einen neuen Nachweis. Die eigene Host-QA und die Prüfung des vorhandenen APK-Signierers bleiben zusätzlich erforderlich.

Diese Datei und der zugehörige PR sind die überprüfbare Übergabe an die LUMO-Lernen-Integration. Eine tatsächliche Nachricht an einen anderen Chat wird damit nicht behauptet.
