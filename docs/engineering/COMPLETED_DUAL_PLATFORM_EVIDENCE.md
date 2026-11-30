# Abgeschlossene Zweiplattform-Nachweise und diagnostischer GitLab-Checkout

Diese technische Ergänzung setzt den verbindlichen Standard aus
`docs/DUAL_PLATFORM_RELEASE_STANDARD.md` um. Eine erfolgreiche Quellprüfung,
ein Build oder ein Test der Prüfskripte ist keine vollständige Produktfreigabe.

## Prüfung erst nach Abschluss der beiden Läufe

Der GitHub-Baulauf erzeugt mit `collect_github_dual_platform_proof.py` die
Originalbelege seiner tatsächlich erfolgreich abgeschlossenen Pflichtjobs.
Er verlangt keine erfolgreiche Gesamtbewertung seines eigenen noch laufenden
Workflows. Die vollständige Bewertung erfolgt getrennt über
`.github/workflows/dual-platform-complete-release.yml` und
`complete_dual_platform_release.py`.

Der manuelle Abschluss nennt einen vollständigen Quellcommit, einen bereits
beendeten GitHub-Lauf und eine bereits beendete GitLab-Pipeline. Vor dem ersten
Checkout prüft der Workflow das feste Repository `Ullmann27/lumo-lernen`, das
GitLab-Hostprojekt `88341389`, positive Laufkennungen und die Gleichheit des
Quellcommits mit dem bewusst ausgewählten Workflow-Commit `github.sha`.
Ausgecheckt wird dieser unveränderliche Workflow-Commit; ein frei eingegebener
Branch oder abweichender Kandidatencommit wird nicht als ausführbarer Code mit
Zugangsdaten geladen. Der eigene noch laufende Abschlusslauf ist kein zulässiger
GitHub-Prüfbeleg.

Der erste Job besitzt ausschließlich `contents: read` und `actions: read`.
`LUMO_GITLAB_READ_API_TOKEN` wird nur den Schritten zur Providerverifikation
gegeben. Falls private Projektartefakte diese Authentifizierung benötigen,
muss das vorhandene freigegebene Token auf reine API-Leserechte und die
betroffenen freigegebenen Projekte beschränkt sein. Ein fehlendes oder nicht
berechtigtes Token bleibt eine Berechtigungsblockade. Keine Zugangsdaten
werden erzeugt, ausgegeben, in Git-Dateien gespeichert oder an fremde
Downloadhosts weitergereicht.

Vor großen Downloads nennt `--preflight-only` fehlende Pflichtproducer und
fehlende native Übergabedateien. Der Plan muss **alle** IDs der verbindlichen
Policy enthalten. Ein fehlender Update-/Backupnachweis oder die fehlenden drei
unabhängigen zusätzlichen Kontrollen darf nicht durch eine Umbenennung
vorhandener Joblogs ersetzt werden. Der Vorabcheck erteilt keine Freigabe.

Die eigentliche Prüfung lädt Originalarchive über die Provider-APIs. Der
unveränderte gemeinsame Verifikator prüft unter anderem die Quellen, tatsächliche
Dateibytes, Pflichtprüfungen, Ablaufreihenfolge, abgeschlossene Providerstatus und
Archivherkunft. Auch ohne Veröffentlichungsauftrag werden das tatsächliche
APK-Paket, Version, ARM64-ABI, Signatur und die native PCK-Übergabe geprüft.
Erst danach wird eine neue Abschlussdatei geschrieben.

Ein zweiter Job erhält Schreibrechte ausschließlich nach erfolgreichem
Prüfjob und ausdrücklichem `publish`-Eingang. Er prüft die Originalbelege und
Provider erneut und verlangt weiterhin den eingecheckten Veröffentlichungsauftrag.
Eine hochgeladene lokale PASS-Datei ersetzt diese Prüfung nicht. Bestehende
Releases werden nicht überschrieben; ohne gültige Originalbelege erfolgt keine
Veröffentlichung.

## Ein Exemplar jeder großen Datei

Die beiden Provider verwenden den gemeinsamen Sammler `host_acceptance_evidence.py`.
Der GitHub-Collector lädt jedes benötigte Originalartefakt einmal, prüft dessen
Provider-Digest und extrahiert ausschließlich sichere, eindeutige Dateien. Die
neun ursprünglichen Jobausgaben bleiben unter `original-reports/` getrennt
zuordenbar; `evidence/original-artifacts.json` erhält die Provider-Metadaten.
`evidence/original-report-manifest.json` bindet Pfade, Größen und SHA-256 sämtlicher
übernommener Berichte und Bilder. Diese Originalbytes werden zusätzlich als
`supplementary_evidence` an die endgültigen Providerarchive gebunden. Alle13
Pflichtbereiche erhalten ihre eigenen kleinen Belegquittungen und referenzieren
die gemeinsamen Originalnachweise; große Archive werden nicht erneut verschachtelt.

APK-/PCK-/ZIP-Dateien werden aus den Reportkopien ausgelassen; APK und eingebettetes
PCK sind getrennt geprüfte Pflichtartefakte. Originale Berichtbytes werden nicht
still weggelassen, um eine Größenprüfung zu umgehen. Die tatsächliche ARM64-APK liegt einmal unter
`artifacts/`. Das zusätzliche PCK wird ausschließlich aus genau dieser APK
extrahiert. Der Collector vergleicht die tatsächlichen APK-Bytes, deren native
ABI-Einträge, den eingecheckten Godot-Pin, `assets/lumo_game_source.json`,
`BUILD-PROVENANCE.json`, PCK-Größe, SHA-256 und GDPC-Kennung. Ein separat
bereitgestelltes natives Pack ist kein Ersatz für diesen eingebetteten Inhalt.

Der PCK-Beleg führt `source_commit` als Host-Kandidaten und
`native_source_commit` als eigenständige Godot-Revision. Zusätzlich bindet
`embedded_in_apk_sha256` das Pack an seine tatsächliche APK. Diese Felder dürfen
nicht als gleichartige Git-Identitäten zusammengelegt werden.

`proof_storage` nennt die tatsächlich gespeicherten Größen je Datei. Pro
ursprünglichem Jobartefakt werden maximal 250 MB an zusätzlichen Log-/Reportbytes
übernommen; die ZIP-Prüfung verwirft unsichere Namen, Links und Mehrdeutigkeiten.
Die vollständigen Proofbytes sind standardmäßig auf 1.900.000.000 begrenzt,
einschließlich Reserve für Metadaten unter dem Zwei-Gigabyte-Downloadlimit des
gemeinsamen Verifikators. Die Policy kann mit `proof_bundle_max_bytes` ein
kleineres tatsächlich verfügbares Providerlimit festlegen. Dieser Höchstwert
behauptet keine entsprechende Runnerkapazität oder GitLab-Artefaktfreigabe.
Übersteigt APK plus echtes PCK plus Belege das zulässige Limit, bleibt die
Auslieferung ausdrücklich blockiert; Belege werden nicht still weggelassen.

## Eng begrenzter diagnostischer Checkout auf GitLab

Bei der Migration können ein ursprünglicher GitHub-Quellcommit und ein über
die GitLab-Datei-API angelegter Schedulingcommit verschiedene IDs haben.
Diese folgende Diagnosemöglichkeit ändert den finalen Identitätsstandard nicht:

| Kennung | Bedeutung |
| --- | --- |
| `P` | Historischer Originalimport mit unabhängig geprüftem Commit und Tree. |
| `A` / `T` | Vollständiger GitHub-Kandidat und Tree, durch feste Literale und eine zum tatsächlichen Job gehörende Checkoutquittung gebunden. |
| `B` | GitLab-Schedulingcommit mit den fest eingecheckten Bindungen an `A` und `T`. |
| `C` | Eigenständiger exakt gepinnter nativer Godot-Commit. |

Vor den Prüfungen installiert der Runner nur die für den Bootstrap notwendigen
Werkzeuge. `checkout_canonical.py` holt danach den öffentlichen Hostcommit `A`
auf dem regulären Git-Leseweg, prüft `T` und wechselt tatsächlich auf `A`.
Top-Level- und Child-Pipeline müssen dieselben eingecheckten A/T-Bindungen
besitzen. Weitergereichte veränderliche Pipelinevariablen dürfen diese Bindung
nicht ersetzen. Der native Transport bleibt an seine separat geprüfte Quelle und den exakten
Godot-Pin gebunden.

`CI_COMMIT_SHA` bleibt die vom Provider gemeldete Kennung `B`.
`.ci-state/source/SOURCE-CHECKOUT.json` dokumentiert den tatsächlichen Checkout
`A`, Tree, Job-/Pipelineidentität und Quelleninventar getrennt davon.
`source_identity.py` prüft die aktuelle Jobbindung und den tatsächlichen Git-HEAD.
Der zusätzliche Source-Parity-Job vergleicht anschließend diesen tatsächlichen
HEAD `A` mit GitHub. Eine reine Metadatenprüfung bestätigt dabei noch keine
vollständig materialisierten Assets, keinen PCK-Export und keine Android-Funktion.

Solange `B != A`, ist der Remote-Mirror nicht vollständig (`remote_mirror_complete:
false`). Ein sauberer diagnostischer Runner-Checkout von `A` darf dennoch
konkrete Implementierungsfehler reproduzieren und APK-Bytes zur Untersuchung
erzeugen. Er ist **kein** Nachweis, dass GitLab denselben ursprünglichen
Git-Commit als Pipelinequelle enthält. Der finale gemeinsame Release-Verifikator
muss eine solche B/A-Abweichung weiterhin verwerfen. Originale Providerwerte
werden nicht umbenannt und keine Datei-API-Kopie wird als identische
Commit-Provenienz ausgegeben.

## Prüfumfang dieser Implementierung

Die Regressionen verwenden ausdrücklich synthetische Provider- und APK-Fixtures.
Sie prüfen echte Git-Checkouts, Dateibytes, Engine-Prozesse, ZIP-Extraktion,
Fehlergrenzen und den tatsächlichen ersten Workflow-Schritt. Sie führen keine
Produktspiele, Rennen, Android-Installation oder Geräteabnahme aus. Ihre Erfolge
dürfen nicht als einer der geforderten unabhängigen Produktkontrolldurchgänge
ausgegeben werden.
