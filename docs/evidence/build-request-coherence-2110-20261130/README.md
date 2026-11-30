# Bauaufträge 2110: tatsächlicher Quellenkonflikt behoben

## Ursache und Änderung

Der gemeinsame Stand `e0a3c7eef5b9fbce1eb2f8f9be7495bb50708d13` enthält bereits
`pubspec.yaml` mit `0.15.23+2110` und den nativen Pin
`9616e292c468cea6022351d0eae527248b30d3bf`. Beide Bauaufträge bezeichneten
jedoch noch Version 2108; der Intelligence-Auftrag enthielt zusätzlich den alten
nativen Pin `fcf371340b027d232197c82fdc7765d93cc39575`.

Der unveränderte `scripts/verify_test_apk_candidate.py source` brach auf diesem
Originalstand tatsächlich mit `Test-APK request version differs from pubspec.yaml`
ab. Die ursprünglichen Ausgaben stehen in `before.stdout.txt` und
`before.stderr.txt`, der Ausführungsbeleg in `BEFORE.json`.

Der isolierte Korrekturcommit `8e126427eba231945fd5434fe63c06f49d12f4e7`
ändert ausschließlich fünf Werte in zwei JSON-Dateien:

| Datei | Änderung |
| --- | --- |
| `config/test-apk-request.json` | Request 88 auf 89; Version 2108 auf 2110 |
| `config/intelligence-2-0-apk-request.json` | Request 32 auf 33; Version 2108 auf 2110; nativer Pin auf die bereits aktive Revision 9616e292… |

Die vollständigen historischen Notizen, `publish: false`, Versionsreservierung,
Pubspec, nativer Pin, Buildcode, sämtliche Prüfer und Signaturvorgaben bleiben
unverändert. Die bestehende APK 2109 wird nicht umetikettiert oder nachträglich
an den neuen Quellstand gebunden.

## Tatsächliche Prüfung

Nach erneutem Checkout des auf GitHub gesicherten Korrekturcommits bestand der
unveränderte Quellenprüfer. Alle **18 vorhandenen Regressionstests** dieses
Prüfers bestanden ebenfalls; kein Test wurde geändert oder ausgelassen.

`REMOTE-AFTER.json`, `remote-source.json` und die vier `remote-*.txt`-Dateien
enthalten die Originalbelege dieser Ausführung. Die weiteren `AFTER.json` und
lokalen Protokolle dokumentieren die vorangehende Prüfung des lokalen Commits
`1e33fb7517dc710ec614f99c0e5368a99a725c5f`. Beide Codecommits besitzen denselben
Tree `0d5cadfd1ac71b8f52b86f9a2b57fa7a2c0b796b`; sie werden ausdrücklich nicht
als derselbe Commit ausgegeben.

Die unabhängige Prüfung bestätigte den ausschließlich fünf Werte umfassenden
Patch und die bytegleichen ursprünglichen Notizzeilen. Main und der gemeinsame
Integrationszweig wurden durch diese isolierte Korrektur nicht verändert.

## Grenze dieses Ergebnisses

Dies ist eine Reparatur der Bauaufträge und keine neue APK. Für 2110 bleiben ein
frischer Build mit dem passenden nativen PCK, sämtliche Android-/Update- und
Produktprüfungen sowie die vorgeschriebene Providerabnahme erforderlich.
Die 18 Regressionstests verwenden synthetische Paketfixtures; sie ersetzen
keine Android-Ausführung. Vor einem neuen tatsächlichen Build ist die aktuelle
Versionsbelegung erneut zu lesen.
