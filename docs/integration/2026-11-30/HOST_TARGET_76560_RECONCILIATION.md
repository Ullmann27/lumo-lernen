# Auflösung gegen den eingefrorenen Zielstand76560

## Quellen und Reichweite

Erster Elternstand ist der veröffentlichte Fortsetzungscommit `485e0cd2634899e494359b5d9bf22f9e018b1b6f` / Tree `71edd1d8eac4720f272d9f337ed54720e3f73ece`. Zweiter Elternstand ist ausschließlich `76560d1d3212a1c2eb505922853b53a4ed36272e`. Der Zieldelta seit dem zuvor eingefrorenen `e52c014b52d86ef64caa20f8ae911edc419e4d60` umfasst genau10 Dateien aus den Commits `e469751`, `fca481f` und `76560d1`.

Der Delta verändert keine Flutter-, Android- oder nativen Spielruntime-Dateien. Er enthält zusätzliche Abschluss-/Belegschutzlogik; ein unveränderter Tree mit pauschaler Konfliktauflösung hätte nützliche Schutzprüfungen verworfen. Deshalb werden diese Änderungen nachvollziehbar in die bestehende vollständige13-Bereiche-Architektur integriert.

## Entscheidung je Zieldatei

| Datei | Auflösung und Grund |
| --- | --- |
| `.github/workflows/dual-platform-complete-release.yml` | Zielstand übernommen: feste Quellen-/Projektscope vor Checkout, Verifikationsjob mit Leserechten, getrennte Veröffentlichung erst nach erfolgreicher Prüfung und Auftrag, ursprüngliche Belege vor Veröffentlichung erneut prüfen. |
| `tools/complete_dual_platform_release.py` | ZIP-Prüffunktion, Producer-Vorabcheck, kein Selbstnachweis des laufenden Workflows und tatsächliche APK-Identität auch bei reiner Verifikation übernommen. Bestehende Kompatibilität des vollständigen Stable-Engine-Nachweises zur gebundenen Releaseversion bleibt erhalten. |
| `tools/collect_github_dual_platform_proof.py` | Vollständige13-Bereiche-Sammlung mit den tatsächlichen Originalberichten bleibt. Strenge Producer-Planprüfung übernommen; PCK-/Engine-/Bytegrenzen im gemeinsamen Provider-Sammler integriert. Die Zielvariante ohne unsere zusätzlichen Berichtauswertungen ersetzt diese nicht. |
| `tools/tests/test_complete_dual_platform_release.py` | Ziel-Negativtests erhalten und auf die gemeinsame Sammlerschnittstelle angepasst. Der vorherige Zwei-Bereiche-Collector-Fall ist durch den vollständigen13-Bereiche-Fall mit echtem Git ersetzt; die neue Collector-Vorabprüfung verhindert Quellen-/Netzwerkzugriffe bei unvollständigem Plan. |
| `.gitlab/ci/source-contract.json` | Verifizierten finalen Native-Pin und tatsächliche Workflow-Hashes erhalten. Historischer Import549b bleibt unabhängig prüfbar; ein neuer Produktstand benötigt weiterhin die exakte jobgebundene Checkoutquittung. Die alternative Zwischenbasisfca ersetzt diese ursprüngliche Prüfspur nicht. |
| `config/godot-source.json` | Finalen Pin `fcf371340b027d232197c82fdc7765d93cc39575` erhalten; er enthält die Zielquelle8bb samt separat geprüfter Folgeintegration. |
| `config/intelligence-2-0-apk-request.json` | Beide chronologischen Notizergänzungen erhalten, finaler Pinfcf zuletzt. Version2108, Request32 und `publish:false` unverändert. Testrequest88 bleibt erhalten. |
| `scripts/lumo_recovered_import_cleanup.py` | Beide exakten Pin-Freigaben8bb undfcf erhalten, mit ursprünglicher enger UID-/Dateiprüfung. Die acht Originaldateien von8bb wurden unabhängig aus dem tatsächlichen Git-Objekt geprüft. Keine Freigabe aufgrund bloßer Abstammung. |
| `docs/integration/2026-11-30/native-2108-binding.json` | Vorherige72843-Quittung erhalten; Zielquittung8bb zusätzlich unverändert unter `native-2108-target-76560-binding.json` aufbewahrt. Finalerfcf-Nachweis bleibt separat. |
| `docs/engineering/COMPLETED_DUAL_PLATFORM_EVIDENCE.md` | Abschluss-/Berechtigungsregeln übernommen, Speicherbeschreibung an die gemeinsame tatsächliche13-Bereiche-Sammlung und SHA-gebundenen Originalberichte angepasst. |

Die strengere PCK-Prüfung vergleicht tatsächliche ARM64-Bibliotheken, komplettes eingebettetes Quellenmanifest, originale BUILD-PROVENANCE, Header, Größe und SHA-256. Ein abgelehntes Pack wird entfernt; eine bestehende Datei wird nicht überschrieben. Beleggrenzen sind auf beiden Providern wirksam. Die vollständigen realen APK-/Android-Gates bleiben unverändert.

## Ausführung und offene Abnahme

Die bereits tatsächlich gestarteten GitHub-Läufe46376080120/46376080054/46376079960 und GitLab3131195848 gehören ausschließlich zum Elternstand485e. Ihre frischen Originaldiagnosen zeigen die Kontosperre für Abrechnung beziehungsweise `ci_quota_exceeded` vor Produktprüfungen. Der Konfliktmerge wird mit `skip ci` gesichert, um diese belegten Infrastrukturblockaden nicht erneut anzulaufen. Der nächste GitLab-Harness wird lediglich an den neuen Commit und Tree gebunden; ein alter Lauf wird nicht umetikettiert.

Gezielte lokale Regressionsergebnisse werden in `host-target-76560-validation/` gesichert. Diese Fixture-/Workflow-/Dateigrenzen ersetzen keine vollständige Provider-, APK-, Signatur-, PCK-, Android- oder Geräteabnahme. Main und öffentliche Veröffentlichung bleiben unverändert.

## Tatsächlich ausgeführte gezielte Prüfungen

Nach der Konfliktauflösung bestanden75 lokale Regressionen:31 Abschluss-/Berechtigungs-/Archiv-/Identitätsprüfungen,15 gemeinsame Originalbeleg-/Collector-Prüfungen,22 enge Import-Cleanup-Prüfungen und7 GitLab-Jobbelegprüfungen. Zusätzlich wurden alle6 Shellblöcke des geänderten Abschlussworkflows mit `bash -n` und die vier betroffenen Pythonmodule syntaktisch geprüft. Die drei zentralen Helfer wurden zusätzlich unabhängig anhand ihrer im Ergebnisbericht genannten Git-Blobs gelesen. Originalprotokolle und genaue Reichweite: `host-target-76560-validation/RESULT.json`. Die unveränderten Produktpfade wurden separat mit dem Elternstand485e verglichen.
