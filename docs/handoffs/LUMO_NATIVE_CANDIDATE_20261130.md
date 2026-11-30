# Native LUMO → LUMO-Lernen: gesicherter Kandidat, Abnahme offen

**Status: EXECUTION_BLOCKED. Dieser Datensatz aktiviert keinen Godot-Pin und erteilt keine Freigabe für PCK, APK oder das Gesamtspiel.**

## Nachprüfbarer Quellstand

Der native Integrationscheckpoint ist [45f9d4c81e0ccf8a973050c53dac14437af3f36f](https://github.com/Ullmann27/lumo-godot/commit/45f9d4c81e0ccf8a973050c53dac14437af3f36f), Tree `ff0e654f6bd957a8180acc8d62969deda8180678`. Sein Commit und Tree wurden über die GitHub-API zurückgelesen. Die Commitbeschreibung bezeichnet ihn ausdrücklich als überprüfbaren Konsolidierungsstand und nennt weiterhin offene Fahrer-/Karosserieprüfungen und ausstehende Anbieterabnahmen. Er ist ein **SOURCE_CHECKPOINT**, kein abschließend akzeptierter Quell-Pin.

GitHub bleibt die führende Quelle. Für eine zweite Abnahme muss GitLab exakt denselben kanonischen Commit und Tree frisch auschecken und importieren. Falls die GitLab-Pipeline aus einem separaten Infrastrukturcommit startet, müssen Produktcommit und Ausführungscommit getrennt ausgewiesen und die ursprünglichen Pipelinevariablen über die Anbieter-API gebunden werden. Ein frischer Checkout aus GitHub im GitLab-Runner beweist keine vollständige Repository-Spiegelung.

Das lokale PCK war zum Zeitpunkt dieser Übergabe noch nicht fertiggestellt. Daher enthält die begleitende JSON-Datei **keine erfundene Prüfsumme, Dateigröße oder erfolgreiche Pipeline-ID**. Ein später erzeugtes lokales PCK bleibt bis zum vollständigen GitHub/GitLab-Nachweis ein Kandidat.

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
