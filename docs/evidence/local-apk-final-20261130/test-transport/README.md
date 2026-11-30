# Originale LUMO-Test-APK 2109 transportieren

Dieses Werkzeug ist ausschließlich an die vorhandene Originaldatei gebunden. Es baut keine APK, ändert keine Quelle und ersetzt keinen Release-Guard. Die Kennzeichnung lautet **NOT_RELEASE**. Die vollständige Android- und Produktabnahme bleibt offen.

## Standard: ausschließlich lokale Vorprüfung

```bash
cd /workspace/library-files/lumo-production-a5882150/delivery-work
python3 -B transport_test_apk.py
```

Der Standardlauf verwendet keine Anmeldung und führt keine Netzwerkanfrage aus. Er prüft den sauberen originalen Host-Commit und dessen Tree, vier exakt gebundene Originalberichte, die vollständige SHA-256 der APK und ihres tatsächlich enthaltenen PCK, die eingebettete Quellbindung, alle enthaltenen Bibliotheks-ABIs sowie Paket-/Versions-/SDK-Daten aus der kompilierten Android-Manifestdatei. Der unveränderte ursprüngliche Java-Verifier prüft mit Androids apksig-Bibliothek die echte Signatur einschließlich aller vorhandenen Signaturschemata gegen den festen öffentlichen Zertifikatsdigest.

Alle großen Daten werden direkt gelesen. Es entsteht keine zweite APK- oder PCK-Datei. Kleine JSON-Belege werden mit neuen Namen unter `evidence/` gespeichert.

## Ausschließlich nach Review und regulärer Anmeldung: Testdownload

```bash
python3 -B transport_test_apk.py --upload-test
```

Der Upload verwendet den vorhandenen regulären GitHub-CLI-Zugang. Ein ausdrücklich gesetztes `GH_CONFIG_DIR` wird geerbt. Das Werkzeug startet weder Login noch Geräteanmeldung und liest oder protokolliert keine Authentifizierungsdatei und keine Tokens. Vor jedem Schreibversuch muss `gh auth status` erfolgreich sein und die API den angemeldeten Benutzer `Ullmann27` bestätigen. Das öffentliche Repository muss exakt `Ullmann27/lumo-lernen` gehören, Schreibberechtigung vorhanden sein und der ursprüngliche Commit/Tree auch auf GitHub stimmen.

Falls die reguläre Anmeldung noch fehlt, ist der dafür geprüfte GitHub-CLI-Befehl:

```bash
gh auth login --hostname github.com --git-protocol https --web --scopes workflow
```

Diese Anmeldung ist ein gesonderter, bewusster Benutzerschritt; das Transportprogramm führt sie niemals selbst aus. Der zusätzliche OAuth-Scope `workflow` ist für diesen konkreten Zielcommit erforderlich: Gegenüber dem am 30.11.2026 geprüften Defaultbranch `main` bei `b24474875fe6eb02d4de01030eab9fa4a4aa6007` ändert `a834dc6` Dateien unter `.github/workflows/`. Die offizielle Release-API verlangt dafür zusätzlich die Berechtigung zum Ändern von Workflows, auch wenn dieser Transport nur einen neuen Testtag/Release auf den bereits vorhandenen Commit setzt. Es werden keine zusätzlichen Scopes angefordert.

Der einzige zulässige Tag ist `lumo-test-0.15.23-2109-local-a834dc6`. Er liegt außerhalb des `coachpreview-build-`-Familienupdatekanals. Tag und Release müssen vor dem ersten Versuch fehlen. Es gibt kein Überschreiben, `--clobber`, Löschen, Ersetzen oder automatisches Fortsetzen eines vorhandenen Releases.

Das Werkzeug legt zunächst einen **leeren** Draft an, mit `--prerelease --latest=false --target a834dc6d143f4890c7716a3dfc3185649a8e9687`. `gh release create` erhält dabei keine Assets, und `gh release upload` wird nicht benutzt: Diese beiden Assetpfade wiederholen fehlgeschlagene Uploads intern. Stattdessen überträgt das Werkzeug jede der fünf Originaldateien mit genau einem ausdrücklich protokollierten `gh api --method POST --input <Originalpfad>` an den zuvor geprüften Uploadendpunkt der numerischen Release-ID. Der echte CLI-Code liest dabei unmittelbar aus der geöffneten Datei und setzt deren Content-Length. Es gibt keinen zusätzlichen Builder, keine Dateikopie und keinen Upload-Retry.

Nach jedem bestätigten einzelnen POST wird die tatsächliche Asset-ID dauerhaft gesichert. Anschließend werden alle fünf Assets anhand dieser IDs vollständig authentifiziert zurückgelesen und gegen feste Größe/SHA-256 geprüft. Vor dem nächsten Schreibzugriff werden Release-ID, Quellziel, vollständige Hinweise, Asset-IDs, Originaldateistände und die weiterhin erwartete Abwesenheit des neuen Git-Tags erneut geprüft.

Erst danach darf genau dieser Draft als Testdownload erscheinen. Dazu erfolgt genau ein `gh api --method PATCH` an die **bereits geprüfte numerische Release-ID**, mit `draft=false`, `prerelease=true`, `make_latest="false"`, festem Testtag und festem Quellcommit. Es erfolgt keine erneute Tagauflösung durch `gh release edit`. Der entstandene Git-Tag muss auf den Originalcommit zeigen und der Release darf nicht `Latest` sein. Danach liest `curl --disable --ipv4` alle fünf Dateien ohne GitHub-Anmeldung, Authorization- oder Cookie-Header über HTTPS vollständig zurück. TLS bleibt regulär geprüft; Konfigurationsdateien von curl werden nicht geladen. Nur nach vollständigem SHA-256-Vergleich und HTTP 200 lautet der Status `TEST_DOWNLOAD_VERIFIED`.

Die vorgesehenen URLs werden durch die tatsächliche Serverantwort kontrolliert. Ein Link gilt vor dem erfolgreichen anonymen Rückvergleich ausdrücklich noch nicht als bereitgestelltes Ergebnis.

## Teilfehler und ungewisser Schreibzugriff

Vor dem ersten Remote-Schreibversuch wird `upload-checkpoint.json` exklusiv angelegt und vor jedem weiteren Schreibzugriff dauerhaft aktualisiert. Ein bereits vorhandener Checkpoint blockiert jeden erneuten Uploadversuch. Bei Zeitüberschreitung, ungewisser Antwort, unvollständigen Assets oder falschem Hash bleibt die tatsächliche Phase dokumentiert. Es gibt keinen blinden Retry und keine automatische Löschung.

Ein Fehler nach Veröffentlichung kann bedeuten, dass der Test-Prerelease bereits öffentlich ist, der anonyme Download aber noch nicht bestätigt wurde. Der Bericht hält diese Reihenfolge fest und behauptet weder Rücknahme noch erfolgreichen Download. Die nächste Handlung ist dann eine ausdrücklich geprüfte, rein lesende Zustandsabstimmung; vorhandene Checkpoints werden nicht beiläufig entfernt. Dieses Werkzeug enthält absichtlich keine automatische Recovery-Mutation.

## Feste Originalidentität

| Feld | Wert |
|---|---|
| Host | `a834dc6d143f4890c7716a3dfc3185649a8e9687` |
| Host-Tree | `5b9869f70eb80cd98208ea010d9fbdea1d6e09ec` |
| Native | `bd7f66bcf20ebe05fcdadf5e751acaf7a90785cf` |
| Paket | `dev.ullmann.lumo.lumo_lernen.coachpreview` |
| Version / ABI | `0.15.23+2109` / ausschließlich `arm64-v8a` |
| APK-Größe | `738343334` Bytes |
| APK-SHA-256 | `3746b88d30ba0607ca48017aff4b63d761fa7660932f23e1550d5f91940669b2` |

Die vollständigen öffentlichen Digests, Originalbericht-Bindungen und offenen Abnahmen stehen im Code, im lokalen Preflight-Beleg und in `TEST-RELEASE-NOTES.md`. Die Hinweise nennen auch die unverändert veralteten 2108-Bauaufträge, fehlende Android-/Upgrade-/Datenabnahme, fehlende vollständige Dual-Provider-Abnahme und offene native Produktfreigabe. Aus der erfolgreichen Paketprüfung wird keine Geräte-, Bild-, Audio- oder vollständige Produktfreigabe abgeleitet.

## Fokussierte lokale Verträge

```bash
python3 -B -m unittest -v test_transport_test_apk
```

Die Tests verwenden lokale Bytefixtures und eine Fake-GitHub-Zustandsmaschine. Sie prüfen falsche Hashes, verkürzte/überlange Daten, falsche Provenienz/ABIs/Tags, bereits vorhandene Releases, ungewisse Erstellung, unvollständige Uploads, nachträglich ersetzte Assets und fehlgeschlagenen anonymen Rückvergleich. Keine Testfunktion veröffentlicht, authentifiziert sich oder überträgt Dateien.

## Geprüfte API-Verträge

- [GitHub Release-API](https://docs.github.com/en/rest/releases/releases): erforderliche Workflow-Berechtigung beim konkreten Quellziel, Draft/Prerelease/Latest und Release-IDs.
- [GitHub GraphQL Release](https://docs.github.com/en/graphql/reference/releases): `databaseId`, `tagName` und `isDraft`.
- [GitHub CLI 2.46.0 — FetchRelease](https://github.com/cli/cli/blob/v2.46.0/pkg/cmd/release/shared/fetch.go): Draft mit ausstehendem Tag zunächst per GraphQL auflösen, danach numerische REST-Release-ID lesen. Ein REST-404 am veröffentlichten Tag beweist keinen fehlenden Draft.
- [GitHub CLI 2.46.0 — Create](https://github.com/cli/cli/blob/v2.46.0/pkg/cmd/release/create/create.go): Mit ausdrücklich gesetztem `--draft` wird ein bei Assetfehlern unvollständiger Draft nicht durch den Cleanup-Pfad des automatisch veröffentlichten Releases entfernt.
- [GitHub CLI 2.46.0 — Asset Upload](https://github.com/cli/cli/blob/v2.46.0/pkg/cmd/release/shared/upload.go): Der automatische Backoff-/Retry-Pfad wird bewusst nicht verwendet.
- [GitHub CLI 2.46.0 — API-Eingabe](https://github.com/cli/cli/blob/v2.46.0/pkg/cmd/api/api.go) und [HTTP-Anfrage](https://github.com/cli/cli/blob/v2.46.0/pkg/cmd/api/http.go): normale Datei als gestreamter Request-Body, konkrete Content-Length, absoluter Uploadendpunkt und ein einzelner Request ohne Pagination.
