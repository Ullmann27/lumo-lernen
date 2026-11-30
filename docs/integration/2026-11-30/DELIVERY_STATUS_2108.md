# LUMO 2108 – Implementierung, tatsächliche Prüfungen und Auslieferungsblockaden

Stand: 30. November 2026. Dieser Bericht gehört zum eingefrorenen GitHub-Quellstand `76560d1d3212a1c2eb505922853b53a4ed36272e`. Er dokumentiert implementierte Änderungen und tatsächlich ausgeführte Kontrollen. Eine neue APK ist nicht entstanden. Die vollständige Funktions- und Auslieferungsfreigabe bleibt offen.

## 1. Ergebnis

Der neue verbindliche Ablauf ist in Entwickleranweisungen, Quellprüfern, CI-Anschlüssen und Veröffentlichungsgates umgesetzt: GitHub führt die Entwicklung; bestätigte GitLab-Reparaturen werden nachvollziehbar zurückgeführt; GitLab prüft unabhängig; Release-Nachweise müssen Quelle, Ressourcen, Abhängigkeiten, Engine, Signatur und tatsächliche Artefakte verbinden.

Die Hostintegration liegt in [PR 562](https://github.com/Ullmann27/lumo-lernen/pull/562), die vollständige native Integration in [PR 240](https://github.com/Ullmann27/lumo-godot/pull/240). Produktionsmain wurde nicht zusammengeführt. Der Versionscode ist **2108**, weil der fremde 2107-Lauf bereits eine anders gebundene APK erzeugt hatte.

Der echte neue [GitLab-Versuch 3131132989](https://gitlab.com/continuum-devicce-ai-group1/lumo-lernen/-/pipelines/3131132989) scheiterte vor jeder Jobausführung an `ci_quota_exceeded`. [GitHub 46373915357](https://github.com/Ullmann27/lumo-lernen/actions/runs/46373915357) meldet für seinen ersten Job einen Fehler ohne aufgezeichnete Schritte; die genaue Anbieterursache ist nicht belegt. Beide Ergebnisse sind keine nachgewiesenen Produktfehler.

### Tatsächliche Verankerung in drei Projekten

| Projekt | GitHub | GitLab | Ausführungsstand |
|---|---|---|---|
| LUMO Lernen | PR562, A76560d1… | B5486137…, Projekt88341389 | Neuer Buildversuch durch Kontingent blockiert |
| LUMO Godot | Produkt8bb33fd…, zusätzlich [Governance-PR245](https://github.com/Ullmann27/lumo-godot/pull/245) bei eed41af… | [MR2](https://gitlab.com/continuum-devicce-ai-group1/lumo-godot-import-20261130/-/merge_requests/2), 781f9b0…, Projekt89650561 | 15 Dateien additiv angeschlossen, 52 lokale Tests; keine ausgeführten Jobs |
| Imperathen | [PR226](https://github.com/Ullmann27/Imperathen/pull/226), 77ef53d… | 5770b64…, Projekt89577832 | Rootinclude und Quellenprüfung angeschlossen, 10 Node-Tests; keine ausgeführten Jobs |

Native GitHub-Governancecommit: `eed41afc48e429a344e3a5d91b5ad5224f6a1988`; native GitLab-Aktivierung: `781f9b04c99b0f273967bb8e0f0011a3c6949e47`. Die 15 Dateien wurden exakt zurückgelesen; zwölf davon entsprechen bytegenau den ursprünglichen Standarddateien aus8bb. Bestehender Runtimecode und native Assets wurden in diesem Anschluss nicht überschrieben. Zwei automatisch angelegte Pipeline-Datensätze3131188779/3131190614 sind übersprungen und haben leere Joblisten.

Imperathen-GitHub: `77ef53d2dc084677d4dd77216ad4f0d0dfbcb0be`; GitLab: `5770b64c5abc0105d11a464d79683e23da5d889f`. Die vier bisherigen nullstand-Jobs und vorhandenen Workflowregeln sind erhalten. Pipeline3131083932 wurde übersprungen, Jobliste leer. Die Originalspiegelung und tatsächliche unabhängige Produktabnahme bleiben auch dort offen.

Die beiden nativen GitLab-Projektadressen88341388 und89650561 werden vom endgültigen Releaseprüfer als verschiedene konfigurierte ID-/URL-Paare geprüft. Der neue Quellen-Vorabcheck für den vollständigen Import verwendet ausdrücklich die zusätzliche Importkonfiguration89650561. Die isolierte GitLab-Aktivierung ist kein Nachweis einer vollständigen nativen Spiegelung.

## 2. Exakte Quellen

| Rolle | Exakter Wert |
|---|---|
| Hostquelle A | `76560d1d3212a1c2eb505922853b53a4ed36272e` |
| Host-Tree | `dcc04e3848e0c8cba16c671970cef52476a99a4b` |
| geprüfte Hostproduktbasis P | `fca481f76bddcd1512cd18c3aac609b752b47bba` |
| GitLab-Schedulingcommit B | `5486137942860d4f7c0dcf0cce664fcb0522b8b9` |
| Native Quelle | `8bb33fd06775b6bc00445ed3f3fa9c0c24631140` |
| Native Tree | `6d487baf422d991624b52b76ea15eade7d10a09f` |
| Engine | `4.6.3.stable.official.7d41c59c4` |
| Engine-Binär-SHA256 | `f64d4ed19fc9df9440321653fcc80df8c6e365ba7b6de0a29e2cfa9fa71bfeb3` |
| APK-Kandidat | `0.15.23+2108` |
| Paket | `dev.ullmann.lumo.lumo_lernen.coachpreview` |
| erwarteter Zertifikat-SHA256 | `a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702` |

Hostbranches: GitHub `integration/lumo-dual-ci-20261130`; GitLab `integration/lumo-gitlab-2108-20261130`.

Alle Dateien von A wurden mit dem neuen GitLab-Dateibaum verglichen. Ausschließlich die beiden CI-YAML-Dateien unterscheiden sich durch die ausdrücklich gebundene A-/Tree-Konfiguration. Zusätzliche historische GitLab-Nachweise sind erhalten. Der Dateibaum von A enthält 10.843 Einträge einschließlich Verzeichnissen, der GitLab-Konfigurationsbaum 10.850.

A und B sind dennoch unterschiedliche Git-Commits. Jeder GitLab-Runner soll den ursprünglichen A-Commit aus dem kanonischen, bereits zuvor öffentlichen GitHub-Repository laden und prüfen. Der vor Runnerstart abgewiesene Lauf hat diesen Checkout noch nicht ausgeführt. Der endgültige gemeinsame Freigabeprüfer verlangt weiterhin identische tatsächliche Provider-Commits. Eine erfolgreiche Spiegelung wird deshalb nicht behauptet.

## 3. Zusammengeführte Entwicklung

Die Hostbasis aus PR 560 enthält die relevanten Integrationen aus PR 545–556 und 558; Baby Lumo aus PR 557 wurde über PR 558 übernommen. Die GitLab-Reparaturen aus `549b9259608bb7b04cacccd65dcbab979bb2467d` und Vorbereitung `476a0dbab3d474dd36517c09ee32ee25be33a00a` wurden nach GitHub zurückgeführt. Die parallele Standardarbeit aus PR 561 einschließlich `ee3e0291ab5d1eae87f631f68c8a1aaafce3095c` und die zusätzliche Quellenprüfung wurden erhalten.

Im nativen Projekt wurden die aktuellen Übergaben aus PR 234, 235, 238 und 239 anhand ihrer tatsächlichen Commits und Ressourcen zusammengeführt. Die Abstimmung erfolgte über diese Entwicklungsübergaben und Repositorybelege. Ein direkt versendeter Beitrag in einem anderen Entwicklungschat wird nicht behauptet.

### Neu in dieser Zusammenführung

- Apex-Lagune in Revision r3 und Tiefenrausch in Revision r2 zusammen mit der bisherigen 18-Strecken-Linie.
- Bestätigte Änderungen an Streckengeometrie, Architektur, Wasser-, Loop-, Hai- und Driftabläufen.
- Kamera-, Minimap- und Kompassanbindung sowie gemessene Geschwindigkeitsfenster.
- Neue Strecken-/Physik-Rekordschlüssel, welche bestehende Schlüssel erhalten.
- Material-, Bremsfeedback- und LOD-Korrekturen aus der parallelen nativen Entwicklung.
- Erhalt und Korrektur der Ressourcenbindung von 14 Meshy-Familien und 42 vorbereiteten Feedbackressourcen.
- NextGen-Ausgangsschutz und begrenzter Audio-Abbau in den Sternenjagd-/Jump-Prüfungen.
- Exakte Quellenbindung, frische Importe und zusätzliche tatsächliche Laufzeitprüfungen.

### Aus früherer Entwicklung vollständig erhalten

Die vorhandenen 24 Fahrzeugdesigns, Garage, Showroom, Innenraum, Rennhauptmenü, Vorspann sowie Motor- und Musikbibliotheken sind übernommen. Ihre maßgeblichen Dateien sind gegenüber dem vorherigen Hostpin unverändert. Es handelt sich um erhaltene und erneut geprüfte Entwicklung, nicht um in diesem Auftrag neu erzeugte Fahrzeuge oder Musik.

Die Flotte enthält Comet, Gecko Velo, Boru Rally, Glider, Nala Comet, Noa Tide, Iva Aurora, Aurora GT, Zuri Volt, Blitz, Terra, Koloss, Phantom, Stella, Kupferpfeil, Dünenspur, Schneewacht, Kristallfalter, Hafenflitzer, Glutstrom, Wolkenkurier, Moosläufer, Mondsprint und Werkmeister.

Die Motorbibliothek enthält 24 Profile mit 50 vorbereiteten Samples. Fünf Musikslots sind gebunden: Menü, Küste, Wald, Gebirge und Neon.

### Alle 20 Rennstrecken

| Nr. | Strecke | Nr. | Strecke |
|---|---|---|---|
| 1 | Sonnenhafen | 11 | Desert Dune Drift |
| 2 | Zauberwald | 12 | Funkel-Labor |
| 3 | Himmelsinseln | 13 | Dschungelherz |
| 4 | Holo City | 14 | Riesengarten |
| 5 | Kristall-Canyon | 15 | Lumos Windwerk |
| 6 | Dschungel-Tempel | 16 | Vulkanexpress |
| 7 | Candy Cloud Circuit | 17 | Wolkensturm |
| 8 | Volcano Night Run | 18 | Kristallflut |
| 9 | Winter-Sprint | 19 | Apex-Lagune |
| 10 | Galaxy Ringway | 20 | Tiefenrausch |

## 4. Funktionsumfang und Benutzeroberfläche

| Bereich | Tatsächlich nachgeprüfte Verbindung |
|---|---|
| LUMO Kart | Spielewelt-Portal → nativer Start; 20er-Katalog, reale Auswahl, Menü, Vorspann und Flotte geprüft |
| LUMO World und Bauwelt | World-Portal sowie zusätzliche Bauwelt-, Schatzsuche- und Siedlungs-ListTiles |
| Sternenjagd | Nativer Spielstart; Bestzeiten pro Kinderprofil; bewusst keine Lernwährung |
| Jump & Run | Nativer Spielstart; lokale tatsächliche Zwölf-Insel-Durchfahrt bestanden |
| Quizshow | Konkretes Flutter-Quizshow-Widget |
| Rhythm Party | Spielewelt-Kachel → nativer Szenenschlüssel |
| Schach, Karten, Puzzle | Konkrete native Szenenziele |
| Logik, Memory, Vier gewinnt | Konkrete Flutter-Spielwidgets |
| NextGen-Lernwerkstatt | Home-/Akademie-Einstieg → LearningLabHub → Module und Aktivitäten |
| Baby Lumo und Gespräch | Eingebundener 2D-Avatar, Gesprächscontroller, Mikrofon und Dauerunterhaltung |
| Adaptive Nachhilfe | FachNachhilfeScreen, LumoNachhilfeScreen und native Lernaktivitäten |
| Intelligence 2.0 | Lernanalysen, Aufgaben- und Hausaufgabenwege |
| Elternbereich und Statistiken | Einstellungen → ParentReportCard → LumoInsightDashboard |
| Gemeinsames Profil | Stabile native Kinderschlüssel, Besitzerprüfung und Profilgeneration |
| Belohnungen/Freischaltungen | Vorhandene Wallet-/Reward-Brücke und ausstehende Schreibvorgänge |
| Offline | Lokale Lern-, Spiel-, Speicher- und Texteingabepfade; optionale Server-KI ist kein garantierter Offline-Dienst |
| Sicherung/Wiederherstellung | LocalBackupCard → Repository → native SAF-/Restore-Brücke, Staging und Sitzungsabschluss |

Der unabhängige UI-Review hat 35 Hostquelldateien, 17 CI-Dateien und 13 tatsächliche Spielewelt-Coverpfade auf dem exakten A-Stand geprüft. Kein zusätzlicher Produktfehler wurde in diesem geprüften Umfang nachgewiesen. Die Prüfung belegt die Quellverkabelung; sie ersetzt keinen Durchlauf der installierten ARM64-App.

## 5. Reparierte Fehler

| Befund | Tatsächliche Korrektur |
|---|---|
| Falscher Flutter-Metadatenpfad | Offizieller Downloadpfad und exakte Version/Checksumme |
| Fehlende Emoji-Schrift im Flutter-Runner | Installation und verpflichtende Existenzprüfung |
| Ungeeignete Gradle-Ressourcen | Begrenzte CI-eigene JVM-/Worker-Konfiguration |
| Übersprungener erforderlicher Android-API36-Vertrag | SDK bereitgestellt; fehlende Ausführung bleibt Fehler |
| Alte hart kodierte Paket-/Artefaktnamen | Versionsgebundene Transport- und APK-Identitätsprüfung |
| Falsches privates natives Zielprojekt | Vollständigen Import 89650561 statt alten Spiegel 88341388 gebunden |
| Vermischung GitHub-Produktstand/GitLab-Konfiguration | Originalcommit, Tree, Inventar, Pipeline und Job getrennt nachweisen |
| Tatsächlicher 2107-Abbruch mit Exit 141 | Vollständige aapt-Ausgabe in Datei schreiben; erst danach erste Zeile lesen |
| Verdeckter Fehler der Elternstatistik-Probe | Probe direkt verpflichtend ausführen |
| Zu frühe Veröffentlichung aus laufendem Workflow | Separater Abschlussworkflow mit abgeschlossenen Originalproviderbelegen |
| Überbreite Schreibrechte | Lesende Vorprüfung; Schreibrechte erst im kontrollierten Veröffentlichungsjob |
| Unzureichende APK-/PCK-Bindung | Tatsächliche APK-Bytes, ABI, Manifest, Pin und extrahiertes PCK prüfen |
| Mehrfach kopierte große APKs in einzelnen Belegen | Gemeinsame Evidence-ZIP; Binärdeliverables jeweils einmal führen |
| Native LOD-/Material-Testabweichung | Tatsächlich verwendete LOD0-Materialquelle prüfen; PBR-/UV-/Albedoverträge erhalten |
| Falsche Winter-Eisaufnahmeprüfung am Start | Erst tatsächliche erste Vorwärtsdurchfahrt durch die Eiszone prüfen |
| Auslaufende Audioobjekte in Spielprüfungen | Vorhandenen begrenzten Szeneabbau verwenden; funktionale Assertions erhalten |

Der ursprüngliche private HTTP-403-Zugriff ist nicht als repariert markiert. Seine Einstellung kann mit den verfügbaren Schnittstellen nicht abschließend eingesehen oder geändert werden.

## 6. Tatsächliche Verifikation

### Host auf A

| Prüfung | Ergebnis |
|---|---|
| Paketierung, Export, Importbereinigung, Kandidatenidentität | 96 bestanden |
| Abschlussworkflow, Provenienz, Veröffentlichungsschranken | 68 bestanden |
| GitLab-Adapter und negative Sicherheits-/Identitätsfälle | 62 bestanden |
| Zusätzliche Quellenprüfung | 24 bestanden |

Zusätzlich: 34 ursprüngliche Workflow-Shellblöcke, ein Android-Aktionsskript und zwei eingebettete Pythonblöcke syntaktisch geprüft. Originalprotokolle und Feldabgrenzungen stehen in LOCAL-VALIDATION.json und den beigefügten Logs.

### Native Quelle

- 6.174 Laufzeit-/Werkzeugdateien gegen tatsächliche Git-Blobs geprüft.
- Frischer Import mit Godot 4.6.3 bestanden.
- 120 statische Prüfungen ohne Fehler oder Warnungen.
- 64 Pythonregressionen bestanden.
- Zwölf gezielte Integrationsläufe bestanden.
- 192 Prüfungen der Streckenauswahl mit 36 echten Starts über alle 20 Kurse.
- Alle 24 Fahrzeugdesigns mit tatsächlichen Rennstarts geprüft.
- Produktionsmenü in elf Layouts und StartHero/Vorspann geprüft.
- Alle 20 Rennen mit zwei Runden, 16 Kontrollpunkten, null Resets und null Wandkontakten abgeschlossen.
- Echte Produktionsphysik über Lenk-, Gas- und Bremseingaben; kein Teleportieren oder künstlicher Zieleinlauf.
- Sternenjagd mit 23 Prüfungen und Jump mit tatsächlicher Zwölf-Insel-Durchfahrt bestanden; lokale HostBridge-Prüfung für Rückkehr/Lebenszyklus bestanden.

Diese Ergebnisse sind lokale native Quelltests. Eine GPU-, 60-FPS-, hörbare Android-Audio- oder aktuelle ARM64-Gerätefreigabe folgt daraus nicht.

Originalbelege: [Native Validation8dd5f2a](https://github.com/Ullmann27/lumo-godot/blob/8dd5f2a8da32f2e7a255f82c6066e5c6a6c112ec/docs/quality_refresh/evidence/native-source-8bb33fd-20261130/local-source-validation.json).

### Ressourceninventar

Die gebundenen Quellen enthalten 3.424 Assetdateien, darunter 903 GLB-Dateien, 853 Rasterbilder, 22 SVG-Dateien und 361 Audiodateien (259 OGG, 102 WAV). Hinzu kommen 107 Shader und drei Shader-Includes sowie 47 JSON-Assetmanifeste. Die individuellen kritischen Manifest-SHA256 stehen im nativen Reviewbericht.

Dies sind Quellinventarzahlen. Ein neues PCK wurde für Kandidat2108 nicht exportiert. Der Android-Host bindet die Godot-Bibliothek `org.godotengine:godot:4.6.3.stable` und exportiert das Spiel als PCK über das Android-Preset; eine separate native Template-APK wird nicht als Host ausgeliefert. Die tatsächlich aufgelöste Android-Bibliothek und das eingebettete neue PCK müssen erst im realen Build geprüft werden.

## 7. Drei weitere Kontrolldurchgänge

| Review | Schwerpunkt | Unveränderlicher Beleg |
|---|---|---|
| 1 | Quellen, CI, Versionsbelegung und Zugriffsrechte | Hostcommit `45204115e4ca92f8e08a3618e28fd97cca4c2d97` |
| 2 | UI, Profil, Speichern, Backup und Freigabelogik | Hostcommit `d1e30aac30563e33fd01fb8c392e1d684d0cab10` |
| 3 | Native Ressourcen, Export und Hostpaketbindung | Native Commit `801b337dd47aa8921ea3066d9264d95462e9459d` |

Alle beziehen sich auf A und native8bb. Sie verändern den Kandidaten nicht. In ihrem geprüften Umfang wurde kein weiterer Produktdefekt nachgewiesen. Alle dokumentieren die offenen Auslieferungsblockaden. Es handelt sich um drei gesonderte Quell-/Integrationsreviews, nicht um drei neue vollständige Android-Geräteläufe und nicht um einen automatisch bestandenen CI-Producer.

## 8. Privater GitLab-Zugriff

Originalfehler: [Job18475789532](https://gitlab.com/continuum-devicce-ai-group1/lumo-lernen/-/jobs/18475789532). Das Hostprojekt88341389 konnte den vollständigen privaten nativen Import89650561 nicht mit seinem CI_JOB_TOKEN lesen. Der auslösende Benutzer ist dort aktiver Owner ohne Ablaufdatum. Fehlende persönliche Mitgliedschaft ist deshalb keine belegte Erklärung.

Die tatsächliche eingehende Allowlist ist nicht über die verfügbaren Schnittstellen einsehbar. Das Feld `ci_job_token_scope_enabled:false` beweist ihren Zustand nicht.

Kontoinhaberprüfung im Zielprojekt:

[Settings → CI/CD](https://gitlab.com/continuum-devicce-ai-group1/lumo-godot-import-20261130/-/settings/ci_cd) → **Job token permissions → CI/CD job token allowlist → Add → Group or project** → **continuum-devicce-ai-group1/lumo-lernen** (Projekt88341389).

Bei feingranularen Berechtigungen: **Repositories: Read / READ_REPOSITORIES**. Keine Freigabe der ganzen Gruppe und kein Pushrecht erforderlich.

Offizielle API-Richtung:

```text
POST /projects/89650561/job_token_scope/allowlist
{"target_project_id":88341389}
```

Diese Einstellung wurde nicht verändert. Der kanonische öffentliche GitHub-Ursprung wird ohne Token benutzt. Kein privates Repository wurde veröffentlicht, kein Geheimnis gespeichert und keine Zugriffsschranke umgangen. Der finale native Originalcommit ist im privaten GitLab-Import noch nicht als identischer Git-Commit vorhanden.

Quellen: [Jobtoken](https://docs.gitlab.com/ci/jobs/ci_job_token/), [Scopes-API](https://docs.gitlab.com/api/project_job_token_scopes/), [feingranulare Rechte](https://docs.gitlab.com/ci/jobs/fine_grained_permissions/).

## 9. Verbleibende technische Grenzen

**Infrastruktur:** GitLab meldet `ci_quota_exceeded` vor Start, mit `runner:null` und ohne Artefakte. Die kostenlose Quotenbilanz wird nach offizieller Dokumentation am Monatsanfang zurückgesetzt; dies ist keine Zusage, dass alle benötigten Ressourcen dann verfügbar sind. Es wurde keine automatische spätere Ausführung eingerichtet und kein Kontingent gekauft. Die genaue GitHub-Fehlerursache bleibt offen.

**Android:** Die geprüften kostenlosen GitLab-Small-/Medium-Runner haben kein nutzbares KVM. Die vorhandene Tour nutzt intern x86_64 und ersetzt keinen Installations-/Updatetest der tatsächlichen ARM64-APK. Die lokale Umgebung hat weder Flutter/Dart noch Android-SDK/adb/Gradle/apksigner; zum Ressourcencheck waren nur rund209MB dauerhafter Speicher frei. Sie ersetzt hier keinen vollständigen Buildrunner.

**Spiegelung:** Die autorisierte Übertragung der originalen Host-/Native-Git-Objekte fehlt. Ein GitLab-Datei-API-Commit mit gleicher Produktdatei ist kein identischer Originalcommit.

**Automatische Abschlussbelege:** Die Pflichtbereiche `post-integration-three-sweeps` und der vollständige GitLab-`host:acceptance-proof` sind noch nicht durch vollständige echte Producerarchive abgedeckt. Gespeicherte Reviews werden nicht nachträglich als ausgeführte CI-Jobs ausgegeben.

**Artefaktgröße:** GitLab.com dokumentiert1GB für das komprimierte Job-Artefaktarchiv. Der derzeitige allgemeine1,9GB-Rohdatenwächter garantiert dieses Limit nicht. Eine konservative unterstützte Policygrenze von950.000.000Byte und die Messung des tatsächlichen fertigen Archivs sind als offene Korrektur dokumentiert. Alte APK-/PCK-Größen beweisen keine neue ZIP-Größe. Die vorhandene Veröffentlichung bleibt gesperrt.

Quellen: [Compute minutes](https://docs.gitlab.com/ci/pipelines/compute_minutes/), [GitLab.com settings](https://docs.gitlab.com/user/gitlab_com/).

## 10. APK-Auslieferungsdaten

| Feld | Tatsächlicher Status |
|---|---|
| Neue Version | `0.15.23+2108`, für diesen Quellkandidaten reserviert |
| Neue ARM64-APK | Nicht erzeugt |
| APK-Größe | Nicht vorhanden |
| APK-SHA256 | Nicht vorhanden |
| Tatsächliche neue Signaturprüfung | Nicht ausgeführt |
| Downloadlink | Kein neuer verifizierter APK-Link vorhanden |
| Installation/Update | Nicht ausgeführt |
| Vollständige Android-Spiel-/Lern-/Audio-/Offline-/Backup-/Lifecycle-Abnahme | Nicht ausgeführt |

Die historischen4272 bestandenen und193 übersprungenen Flutter-Tests bleiben ihrem ursprünglichen Commit/Pipeline3130604708 zugeordnet. Die bekannte2106-APK und die fremde2107-APK werden nicht umbenannt und nicht als2108 ausgegeben. Größe742.288.503Byte gehört zum Artefakt-ZIP des fremden2107-Laufs, nicht zur neuen APK.

Der Auftrag ist deshalb auf Quellen- und Prüfsoftwareebene weitgehend umgesetzt, auf Auslieferungsebene jedoch noch nicht abgeschlossen. Die konkreten Belege ermöglichen eine Fortsetzung auf genau diesem Stand, sobald Buildressourcen, Originalspiegelung und die verbleibenden Pflichtnachweise verfügbar sind.
