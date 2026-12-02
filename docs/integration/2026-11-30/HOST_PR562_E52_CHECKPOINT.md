# Historischer PR562-Checkpoint e52c014b

Unveränderter Dokumentinhalt des eingefrorenen GitHub-Commits `e52c014b52d86ef64caa20f8ae911edc419e4d60`. Seine Statusangaben sind historisch; die zusammengeführte aktuelle Fortsetzung steht in `DUAL_CI_ANDROID_CANDIDATE.md`.

# LUMO 2108: gemeinsame Quelle und unabhängige Android-Prüfung

Stand: 30. November 2026. Technische Ergänzung zum verbindlichen
[Entwicklungsstandard](../../DUAL_PLATFORM_RELEASE_STANDARD.md).
Dieser Bericht beschreibt Implementierung und tatsächliche Grenzen. Er ist
keine Freigabe einer noch nicht erfolgreich geprüften APK.

## Quellen und parallele Änderungen

GitHub ist führend. Die GitLab-Reparaturen aus
`549b9259608bb7b04cacccd65dcbab979bb2467d` und die Vorbereitung
`476a0dbab3d474dd36517c09ee32ee25be33a00a` wurden über PR 562 zurückgeführt.
Die parallelen Standards aus PR 561, einschließlich `ee3e0291ab5d1eae87f631f68c8a1aaafce3095c`,
und die Quellenprüfung aus `3692d862c922436c3a0c265f83fcf6788dcbbe8d` bleiben erhalten.
Keine Hauptentwicklung, wertvolle Branch oder Originalressource wird überschrieben.

Die reale Flutter-Basis `fef39c865515a8e0656e5943487af823a7418e40` enthält
die relevanten Integrationen aus PR 545–556 und 558; die Baby-Lumo-Arbeit aus
PR 557 ist über PR 558 enthalten. Der spätere fremde 2107-Hoststand
`103ffac0cbc157ead3eeeb941c967a3f721e86ba` ergänzt gegenüber 549b925 ausschließlich
Versions-/Auftragsdaten, den nativen Pin und dessen exakte Importfreigabe.
Sein vollständiger Vergleich enthält keinen weiteren Flutter-Produktfix.

Der finale native Commit wird in `config/godot-source.json`, sein Tree und
die vollständige Hostbindung in `.gitlab/ci/source-contract.json` festgehalten.
`native-2108-binding.json` enthält den geprüften Ressourcen-/Importbezug.
Ein Zwischenpin und ältere Laufberichte dürfen nicht als Endstand ausgegeben werden.

## Bereits tatsächlich reparierte CI-Fehler

- Offizieller Flutter-Metadatenpfad, Emoji-Schrift und begrenzte Gradle-Ressourcen.
- Echter Android-API36-SAF-Compile: ein erforderlicher übersprungener Test
  gilt nicht mehr als erfolgreiche Vertragsprüfung.
- Versionsgebundene Paket-/Artefaktidentität statt eines hart kodierten alten Namens.
- Native GitLab-Zieladresse auf den vollständigen Import 89650561 vereinheitlicht.
- Kanonischer GitHub-Commit, tatsächlicher Checkout-Tree und GitLab-Konfigurationscommit
  werden getrennt geprüft und in jedem Job protokolliert.
- Der tatsächliche 2107-Fehler aus Job 18476795563: `aapt dump badging | head -1`
  lieferte unter `pipefail` SIGPIPE/Exit 141. Die vollständige Ausgabe wird jetzt
  zuerst in `APK-BADGING-FULL.txt` geschrieben, danach die erste Zeile gelesen.
  Aapt-/Apksigner-Fehler und falsche Paket-, Versions- oder Zertifikatswerte bleiben Fehler.
- Die Android-Elternstatistik-Probe ist verpflichtend; ihre Fehler werden nicht
  mehr durch eine nachgeschaltete Erfolgsmeldung verdeckt.

## Tatsächlicher GitLab-Checkout und endgültige Freigabe

Die verfügbaren Datei-APIs erzeugen neue Commits. Ein dort rekonstruierter Commit
ist kein identischer GitHub-Commit, auch wenn seine Produktdateien übereinstimmen.
Solange die autorisierte Übertragung der originalen Git-Objekte in das bestehende
GitLab-Remote fehlt, bleibt ein solcher Lauf ausdrücklich Diagnose/Kandidat.

**A** bezeichnet den getesteten GitHub-Produktcommit, **B** die GitLab-
Pipelinekonfiguration. Im GitLab-Schedulingstand werden `LUMO_SOURCE_COMMIT`
und `LUMO_SOURCE_TREE` fest an A gebunden, sowohl im Parent als auch im Child.
Allgemeine Variablenweiterleitung des Triggers bleibt abgeschaltet.
Jeder frische Job lädt A aus der festen öffentlichen ursprünglichen GitHub-URL,
verifiziert die originalen Git-Objekte und checkt genau A aus. Es gibt keinen
Ausweichzugriff bei Fehlern und keine Weitergabe von Job-Token an GitHub.

`SOURCE-CHECKOUT.json` bindet A, Tree, B, Projekt, Pipeline, Job,
Inventarhash und Eintragszahl. `GITHUB_SHA`, APK-Provenienz und Pakettransport
verwenden A. Bei Fehlern wird der tatsächlich vorhandene HEAD dokumentiert;
ein fehlgeschlagener Fetch erhält keinen erfolgreichen Checkout-Beleg.
Auch der zusätzliche `.pre`-Metadatencheck läuft erst nach diesem echten Checkout.
Sein Ergebnis behauptet keine abgeschlossene Remote-Synchronisierung.

Der abschließende gemeinsame Prüfer verlangt weiterhin, dass GitLabs tatsächliche
Pipeline-/Job-Commit-ID mit A übereinstimmt. Ein A/B-Diagnoselauf erfüllt diese
endgültige Freigabebedingung nicht. Ein separater manueller GitHub-Abschlussworkflow
prüft bereits beendete Original-Providerläufe und deren echte Artefakte. Ein noch
laufender Workflow muss sich nicht selbst als schon abgeschlossen bestätigen.

`ci/dual-platform-policy.json` enthält die verpflichtenden Bereiche einschließlich
APK/PCK, Update/Backup und drei unabhängigen Kontrolldurchgängen. Fehlende Producer,
fehlende vollständige native Abnahme oder ein abweichender Policy-Plan bleiben
explizit BLOCKED. Beliebige Joblogs werden nicht zu zusätzlichen PASS-Belegen erklärt.

## Privater nativer Zugriff: belegte Grenze und notwendige Einstellung

Original: [Job 18475789532](https://gitlab.com/continuum-devicce-ai-group1/lumo-lernen/-/jobs/18475789532).
Projekt 88341389 konnte den privaten vollständigen nativen Import 89650561 nicht
lesen: Git Exit 128 und Files-API mit `JOB-TOKEN` HTTP 403. Der auslösende Benutzer
war dort aktiver Owner. Fehlende persönliche Mitgliedschaft erklärt diesen Fehler
daher nicht. Die eingehende Allowlist ist mit den verfügbaren Schnittstellen nicht
einsehbar; `ci_job_token_scope_enabled:false` beweist ihren tatsächlichen Zustand nicht.

Erforderliche Kontoinhaberprüfung im **Zielprojekt 89650561**:

[Settings → CI/CD](https://gitlab.com/continuum-devicce-ai-group1/lumo-godot-import-20261130/-/settings/ci_cd)
→ **Job token permissions → CI/CD job token allowlist → Add → Group or project**
→ das einzelne Projekt **continuum-devicce-ai-group1/lumo-lernen (88341389)**.
Bei feingranularen Berechtigungen: **Repositories: Read / READ_REPOSITORIES**.
Kein Pushrecht und keine Freigabe der gesamten Gruppe sind erforderlich.
Offizielle API: `POST /projects/89650561/job_token_scope/allowlist`,
Body `{"target_project_id":88341389}`. Die Einstellung wurde hier nicht verändert.

Der bisherige Helper verwies zusätzlich auf den alten Spiegel 88341388; dieser
Adressfehler ist behoben. Die Freigabe ersetzt nicht den Nachweis, dass der finale
native Commit auch im vollständigen privaten Import vorhanden ist.
Der Diagnosebau verwendet den bereits zuvor öffentlichen GitHub-Ursprung ohne
Zugangsdaten; kein privates Repository wurde veröffentlicht.
`native_repository_migration_complete:false` bleibt ausdrücklich erhalten.

Offizielle Quellen: https://docs.gitlab.com/ci/jobs/ci_job_token/,
https://docs.gitlab.com/api/project_job_token_scopes/,
https://docs.gitlab.com/ci/jobs/fine_grained_permissions/.

## Funktionen und tatsächliche UI-Verbindungen

| Bereich | Tatsächlicher Einstieg und Nachweisgrenze |
| --- | --- |
| Kart, World, Sternenjagd, Jump & Run, Rhythm Party | `games_content.dart` → Spielwelt-Portale → konkrete native Szenen; Widget-Routing ist kein Android-Lauf |
| Karten, Schach, Puzzle, Logik, Memory, Vier gewinnt, Quizshow | Echte Spielwelt-Portale mit Flutter- oder nativen Zielen; keine Gleichsetzung nativer Fixtures mit Dart-Spielabläufen |
| Bauwelt, Schatzsuche, Siedlung | Tatsächliche ListTiles; Siedlung mit `livingVillage:true`; Payload-/Weltprüfungen |
| NextGen-Lernwerkstatt | Home `home-3d-workshop` → `LearningLabHub` → konkrete Module und Aktivitäten |
| Nachhilfe und Intelligence 2.0 | `FachNachhilfeScreen`, `LumoNachhilfeScreen`, Lernanalysen und Hausaufgabenwege |
| Baby Lumo, Gesprächsmodus | Eingebundener `LumoBabyConversationAvatar`, Mikrofon-/Dauerunterhaltung, Einwilligung und Prüfungswache; vorhandener Avatar ist 2D |
| Eltern und Statistik | Einstellungen → `ParentReportCard` → `LumoInsightDashboard`; Android-Probe jetzt Pflichtgate |
| Profil, Belohnungen, Freischaltungen | `NativeProfileKeyRepository`, Wallet-/Reward-Brücke und vorhandene stabile Kinderzuordnung |
| Backup/Restore | Eingebundene `LocalBackupCard` → Export, Import, Staging und Schließen vor Wiederherstellung |
| Offline | Lokale Lern-/Spiel-/Speicherpfade und Textalternative ohne lokale Spracherkennung; optionale Server-KI ist keine garantierte Offline-Funktion |

Sternenjagd vergibt gemäß bestehendem Produktvertrag absichtlich keine Lern-Sterne
als Währung. Bestzeiten bleiben pro Kinderprofil gespeichert. Schreibtrainer,
Journal, Datenmodelle und Signierung werden durch die CI-Integration nicht ersetzt.

## Native und APK-Prüfungen

Die vollständige native Zusammenführung enthält 20 Strecken, Flotte, Garage,
Motoren/Musik sowie die neueren Apex-r3-/Material-/Shaderkorrekturen. Vor der
Bindung werden exakte Quellen und Ressourcen geprüft. Zusätzlich zu den bisherigen
Tests verlangt der Host nun Katalog mit exakt 20 Strecken, reale Streckenauswahl,
Hauptmenü/Vorspann und je zwei volle Runden auf allen 20 Strecken. Es handelt sich
um Produktionsphysik mit tatsächlicher Steuerung, nicht um Android-FPS-Messungen.

Aus der tatsächlich gebauten ARM64-APK wird das PCK extrahiert. Die vorhandenen
Audio-/Fahrzeug-/Weltprüfungen sowie neue Katalog-, Streckenstart- und Vorspann-
Probes lesen ausschließlich dessen Produktressourcen. Alte Exporte sind kein
Ersatz. Godot-Version, Templates, Ressourcenmanifest, GLBs, Shader, Texturen,
Audiodateien, Schnittstellen und Flutter-Rückkehr bleiben Gegenstand der Abnahme.

## Versions- und Ressourcenbilanz

Belegter bisheriger Binärstand: `0.15.23+2106`, Job 18474700728,
Paket `dev.ullmann.lumo.lumo_lernen.coachpreview`, 737460158 APK-Bytes,
SHA-256 `b89c942e50dc78cedb460bd10b9991755a921ab2894cd3270f1eb514360cc645`.
Bestehendes Signaturzertifikat:
`a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702`.

2107 ist inzwischen durch den anderen Kandidaten aus Job 18476795563 belegt:
Konfigurationscommit `f859e34735216ed70ee181a3f4045a8ca1f4060b`, Native
`a47b73928f46265ba3e365f7da1089c313d4b20c`. Sein Job scheiterte am beschriebenen
SIGPIPE; ein 742288503-Byte-Artefaktarchiv ist vorhanden. Das ist keine APK-Größe.
Der vollständige Abgleich beider Plattformen fand keine höhere Vergabe.
Unsere Integration verwendet daher **0.15.23+2108**. Die Reservierung steht in
`config/android-version-reservations.json` und bescheinigt keinen fertigen Build.

Die hohe School-Demo-Versionsangabe gehört zur anderen Paketidentität
`dev.ullmann.lumo.lumo_lernen`. Ein Nutzerdownload bleibt eine einzelne signierte
ARM64-APK. Eine interne x86_64-APK dient ausschließlich der Emulator-Tour.
Alte APKs werden weder umbenannt noch überschrieben.

## Offene technische Grenzen

Die tatsächlich geprüften kostenlosen GitLab-Small- und Medium-Runner verfügen
nicht über `/dev/kvm`. Ein Wechsel zwischen ihnen löst die Android-Emulatorblockade
nicht. Das Pflichtgate bleibt erhalten. Kostenpflichtige Dienste oder Zusatzrunner
werden nicht aktiviert. APK-Jobs nutzen Medium, andere Jobs grundsätzlich Small.
Artefaktgröße und Gradle-Speicher werden begrenzt; keine mehrfach kopierten APKs
in den Prüfnachweisen pro Teilbereich.

Die historische Pipeline 3130604708 belegte 4272 bestandene/193 übersprungene
Flutter-Tests und den echten API36-Vertragscompile. Sie gilt nur für ihren damaligen
Commit. Jeder neue Kandidat benötigt eigene Ergebnisse. Installation, Update mit
Datenerhalt, Spielstarts/Rennrunden, Audio, Lernwege, Speicherung, Backup/Restore,
Offline, Flutter/Godot-Rückkehr und Android-Lebenszyklus werden nur dann als geprüft
bezeichnet, wenn sie tatsächlich ausgeführt wurden. Drei unabhängige Kontrolldurchgänge
werden gesondert an den endgültigen Kandidaten gebunden. Technische Blockaden bleiben
sichtbar und werden nicht zu Produktfehlern oder erfolgreichen Prüfungen umbenannt.
