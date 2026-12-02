# Host-Fortsetzung und Android-Kandidat – 30. November 2026

## Gesicherte Quellen

Der neue Arbeitszweig `integration/lumo-pipeline-continuation-20261130` erhält den vollständigen GitHub-Host aus PR562 (`f6b139d1ee4f48ebbc18b61d7d8b47b0b64fcb4a`) und die Veröffentlichungssperren aus `ee0fb1d3c5c785d6450e21f26b2d81f03dc1dab5`. Bestehende schmutzige Arbeitskopien wurden nicht verändert. Die vorgefundenen fünf verfolgten Hoständerungen wurden separat gesichert; der ursprüngliche Patch hat SHA-256 `d2b64f93cf908316e274a8f86655ccc2fd1ca7f45b7be3dc028ae6a0e11de77f`.

Der bestätigte Fehler des alten GitLab-APK-Jobs `18476795563` war Exit141 im Schritt „Paketname und Signaturzertifikat gegen die installierte 2082 prüfen“. Unter `pipefail` beendete `aapt | head -1` den Produzenten durch SIGPIPE, bevor `apksigner` ausgeführt wurde. `aapt` schreibt zunächst seine vollständige Ausgabe in eine Originalbelegdatei. Erst danach liest `sed -n '1p'` deren Paketzeile. Echte Produzentenfehler bleiben erhalten; keine Pipeline beendet den Produzenten vorzeitig. Sieben ausführbare Shellregressionen reproduzieren den alten Fehler und prüfen große Ausgabe, Produzentenfehler, Signaturprozessfehler sowie falsches Paket, falsche Version und falsches Zertifikat. Die Tests verwenden ausdrücklich synthetische Android-Werkzeuge; sie bestätigen keine echte APK-Signatur.

Der minimale Fehlerfix wurde zuerst als GitHub-Checkpoint `262a8ae25a8e530f8add8587ac3bffb637d6f7c6` gespeichert. Sein Tree `9426c7a7ca167106b37be670d461a20d7aed4822` stimmt exakt mit dem lokal getesteten Minimalfix überein. Der abgebrochene alte APK-Lauf ist keine abgeschlossene Auslieferung.

## Eingefrorener paralleler Folgecheckpoint

Vor der endgültigen Zusammenführung wurde der aktualisierte PR562-Stand `e52c014b52d86ef64caa20f8ae911edc419e4d60` erneut gelesen und integriert; sein Basiscommit `fef39c865515a8e0656e5943487af823a7418e40` ist bereits sein Vorfahr. Der darin reservierte Kandidat `0.15.23+2108`, Requests32/88 und `publish:false` bleiben erhalten, weil für2107 bereits Artefakte eines anderen Kandidaten existieren. Die Reservierungsdatei ist kein Buildnachweis. Die neuen Abhängigkeitsprüfungen, vollständigen Badging-Belege, Software-Renderer-Prüfungen und native2108-Importbindungen werden erhalten. [Originaldokument des eingefrorenen Checkpoints](HOST_PR562_E52_CHECKPOINT.md).

## Verbindlicher Prüfplan

`ci/dual-platform-policy.json` bewahrt die ursprünglichen zwölf Bereiche und ergänzt die separaten Lernprüfungen. Der Providerplan in `ci/github-proof-plan.json` bindet alle dreizehn Bereiche an die tatsächlich ausgeführten Originaljobs:

- Vollständiges Quellen-/Ressourcen-/Abhängigkeitsinventar und Lernprüfungen.
- Vollständige Flutter-Suite und Android-Verträge einschließlich tatsächlicher API36-Kompilierung.
- Frischer nativer Import sowie alle vier Bereiche Controls, Core/Memory, World und Racing.
- Alle20 Strecken, Produktionsmenü/Vorspann und vollständige Rennen über die Teile `legacy`, `apex_lagune`, `tiefenrausch`; zusätzlich tatsächliche Software-Renderer-Bilder aus `native_candidate_render_smoke.gd`.
- Tatsächliche signierte ARM64-APK sowie Audio-, Fahrzeug-, Flotten-, Katalog-, Streckenwahl- und Startbildschirmprüfungen gegen den aus dieser APK extrahierten PCK.
- Tatsächliche Android-Emulatortour, alle acht nativen UI-Starts, verpflichtende Elternkennzahlenprobe, Offline-Update und vollständiger Sicherungs-/Wiederherstellungsdurchlauf.
- Drei getrennte Schlussprüfungen der Originalbelege: Quellen/Routen, Ressourcen/Laufzeit und Paket/Gerät.

Die Schlussprüfungen sind prüfbare Auswertungen der Originaljobbelege. Sie behaupten weder erneute Produkttestausführung noch physische ARM64-Performance. Die vollständigen Originalberichte und Bilder werden einmal aufbewahrt und zusätzlich zum Pflichtbeleg über Prüfsummen und den ursprünglichen Provider-ZIP gebunden. Der tatsächliche PCK ist ein eigenes Pflichtartefakt; seine Metadaten, Byteanzahl und SHA-256 müssen zur eingebetteten nativen Revision passen.

## GitLab-Quellidentität und Veröffentlichung

Der historische Import `549b9259608bb7b04cacccd65dcbab979bb2467d` bleibt mit seinem Original-Tree überprüft. Ein neuer Produktstand muss ausdrücklich durch `LUMO_SOURCE_COMMIT` und `LUMO_SOURCE_TREE` sowie die unverfälschte, zum aktuellen Job gehörende kanonische Checkoutquittung gebunden sein. Dabei wird `product_tree_matches_host_base` wahrheitsgemäß `false`. Ohne diese Bindung blockiert jede Produktabweichung weiterhin.

Die ursprüngliche GitLab-Integrationsreferenz bleibt zulässig; zusätzlich ist der neue Fortsetzungszweig zugelassen. Main ist nicht freigegeben. Variableweiterleitung bleibt ausgeschaltet. Ein separater Diagnose-Harness muss die exakte Quellenbindung explizit in seiner Kindpipeline setzen. Ein solcher Lauf mit abweichendem Konfigurationscommit ist keine endgültige Zweiplattformabnahme: der Abschlussverifikator fordert weiterhin denselben tatsächlichen Git-Commit und Tree auf GitHub und GitLab sowie die Ausführung in dieser Reihenfolge.

GitHub verwendet den getrennten Belegsammler `acceptance-proof`; GitLab behält `publish`. Die sechs Produzentengruppen und sämtliche erforderlichen Abhängigkeiten werden vor Ausführung als vollständiger Graph geprüft. Die gemeinsame Quittung ist `dual-platform-proof/provenance.json`; ein unvollständiger Sammler hinterlässt keine abschließende PASS-Quittung. Der separate Abschlussworkflow lädt die ursprünglichen Archive erneut und prüft die tatsächlich abgeschlossenen Providerläufe. Öffentliche Veröffentlichung verlangt zusätzlich den versionierten Auftrag `publish: true`; dieser Kandidat bleibt `publish: false`.

## Begrenzte lokale Validierung und offene Laufzeitabnahme

Die wiederhergestellte Hostintegration bestand lokal 96 Export-/Import-/Notice-/APK-Verträge, 80 Adapter-/Checkout-/Shell-/GitLab-Belegtests, 66 Provenienz-/Publisher-/Abschluss-/Belegtests sowie 24 Quellenparitätstests. Das sind 266 lokale Vertrags- und Negativtests. Der Workflow wurde einschließlich seiner34 Produzenten-Shellblöcke, des Emulatorskripts und der eingebetteten Pythonblöcke syntaktisch überprüft. Die lokalen Quellenprüfungen verwenden isolierte echte Git-Repositories; Produktartefaktfälle sind ausdrücklich synthetische Fixtures. Nach Bindung des endgültigen nativen Quellstands wurden die betroffenen96 Verpackungs-/Importverträge und80 Adapter-/Quellen-/Shellverträge erneut vollständig erfolgreich ausgeführt; Originalprotokolle und176ergebnisbezogene Vertragsnachweise stehen unter `host-final-native-validation/`.

Versionsname `0.15.23`, versionCode2108 und Requests32/88 werden aus dem koordinierten Folgecheckpoint erhalten. Der native Pin ist auf die verifizierte tatsächliche GitHub-SHA `fcf371340b027d232197c82fdc7765d93cc39575` mit Tree `8bb17a55e171fc8915f6255cdf30237006b9dc13` gebunden. Die vier ursprünglichen Importdateien und vier nativen Notice-Dateien wurden unabhängig aus diesem exakten Git-Objekt gelesen; ihre Git-Blobs, Größen und SHA-256 stehen in `native-2108-continuation-binding.json`. APK, PCK und Android-Tour benötigen auf dieser Quelle eigene neue Nachweise. Frühere erfolgreiche native oder Flutter-Läufe gehören ausschließlich zu ihren alten Quellständen. Eine signierte neue APK, veröffentlichte Downloadadresse oder physische Geräteleistung wird durch diese lokale Validierung nicht bestätigt.

## Abschließender Konfliktabgleich mit Ziel76560

Der bekannte Zielstand `76560d1d3212a1c2eb505922853b53a4ed36272e` ergänzt ausschließlich CI-/Abschluss-/Belegschutz und native Quellenbindungen. Seine noch fehlenden Schutzprüfungen wurden mit der vollständigen13-Bereiche-Sammlung zusammengeführt. Finaler Native-Pinfcf, Version2108 und Requests32/88 bleiben erhalten. Nach dieser Zusammenführung bestanden75 gezielte lokale Regressionen; reale neue Providerläufe wurden wegen der gerade belegten Abrechnungs-/Quotenblockaden nicht wiederholt. [Vollständige10-Dateien-Auflösung](HOST_TARGET_76560_RECONCILIATION.md).
