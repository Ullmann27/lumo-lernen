# LUMO NextGen – Sitzungsübergabe
Stand: 29. November 2026. Aktiver Auftrag: Gesamtrefresh von LUMO Lernen, Kart und Spielwelt. Imperathen-Komponenten gehören nicht zu diesen Repositories.

## Ausgangsbasis und Arbeitszweige
- Flutter: 15dd5623ff1ed1152a87f2575af5b612df6fe53f, Version 0.15.18+2101; tatsächliche Basis integration/lumo-final-release-20261126.
- Godot: 76e9da9c572ddfdb050a7e5f7da3479cf8086515; tatsächliche Basis integration/lumo-learning-tangents-20261127; Engine 4.6.3.
- Isolierte Remotezweige refresh/lumo-nextgen-20261129, Draft-PRs Flutter #558 und Godot #233. Kein Main-Merge.
- Letzter vollständiger Flutter-Test auf 02e1ccfe32777fc8128068d5a9a1422c55858d95: 4.272 bestanden / 193 übersprungen. Neuer 2104-Godot-Pin: a67345d72a5c055d56fa4447c964a02deddc564e; Produktänderungen stammen aus c8c1ed2, neuer Pin ergänzt den korrigierten Produktionsfahrzeugtest und dessen Workflow.
- Lokale und Remote-Commits können durch Git-Data-Publikation unterschiedliche Commit-IDs haben; identische vollständige Git-Trees werden vor jedem Ref-Update geprüft. Kein Force-Push.

## Abgeschlossene Module
1. **Lernwerkstatt I:** 40 vollständig verfasste lokale Stationen / 120 Schritte, verknüpft mit 20 Modulen, 60 Praxisaktivitäten und 238 Klassen-/Fach-/Themenzielen. Sechs bestehende Lernmodelle und 35 Lab-Aufgaben erhalten.
2. **Lernwerkstatt II:** Acht Stationen besitzen sechs interaktive Modelltypen: Zehnerübergang, Gruppen/Verteilen, Brüche, Sprachbausteine, Wasserkreislauf, Uhr. 41 Tests bestanden (21 neue Modelle, zwei neue Captures, 18 Regressionen). Diese Zahl nicht zu allen früheren Tests addieren; Überschneidungen. Lab-/Test-Analyzer ohne Befund. Zwei neue Originalbilder plus sechs ursprüngliche Werkstattbilder liegen im Evidence-Verzeichnis.
3. **Baby Lumo:** PR #557 selektiv integriert; originales 2D-Rig mit violettem Hoodie und gelbem Stern. Start-/Mundbewegung folgt dem tatsächlichen Audio-Besitzer. Vollständige Antwort muss einschließlich aller Segmente bestätigt sein, bevor ein ausdrücklich aktivierter Gesprächsmodus erneut zuhört. Stop, Fehler, Watchdog, Profilwechsel und überholte Antwort geben kein falsches Completion-Signal. Neue und vorhandene Sprachsuite: 96/96 bestanden, Analyzer 0 Fehler/0 Warnungen/4 bestehende Infos.
4. **Godot-Buildgate:** Sieben Python-Tests schützen die exakte Godot-Version 4.6.3 vor versehentlicher Verwendung eines vorhandenen anderen Host-Builds.
5. **Kart-Material:** 90 Prüfungen plus neun echte Godot-Rendererbilder; komplette Garage und Werkstatt mit zwölf Bildern geprüft. Meshy-Produktionsworkflow mit tatsächlichen GLB-Imports erfolgreich. Detailstatus im Rendererbericht.
6. **Eigener Sternenretter:** Blender-Skript, editierbare Quelle, drei UV-/PBR-GLBs mit 22.790/10.918/3.990 Dreiecken, unabhängige Godot-Studioszene. 202 Import-/Vertragschecks sowie drei echte Godot-Bilder bestanden. Noch keine Fleet-Registrierung oder Renn-/Kollisionsabnahme.
7. **Kleine Garagenkorrektur:** In echten Telefonbildern nachgewiesene Schrift-Skalierung der Wertebalken korrigiert; finaler vollständiger Garagen-Rendererlauf 46276789328 mit zwölf Bildern erfolgreich und visuell geprüft.

## Laufende Integration
- 2102: ursprünglicher Flutter-Stand 0354776482013480e889b52c9f1b00a641ac9b45 / Godot 76e9; 4.237 Flutter-Tests erfolgreich, 193 übersprungen; alle nativen Gruppen und signierter Bau erfolgreich. Android-Tour fehlgeschlagen, Publikation übersprungen.
- 2103: 02e1ccfe32777fc8128068d5a9a1422c55858d95 / Godot c8c1ed2; 4.272 Flutter-Tests erfolgreich, 193 übersprungen. Exporter und Racing-Test blockierten korrekt, Android-Tour übersprungen. Kein neuer APK-Download behauptet.
- 2104: 0.15.21+2104, Godot a67345d72a5c055d56fa4447c964a02deddc564e. Exakte Hash-/Importkorrektur, richtige UI-Selektoren und gemessene Sternenpost-OCR sowie strenger Materialvertrag. Enger Import-Cleanup: 71 Regressionen ohne ResourceWarning erfolgreich; exakte drei GLBs und ursprünglicher Import beider freigegebenen Pins bytegleich geprüft. Ein zusätzlicher lokaler Engineversuch wurde vom Betriebssystem beendet und wird nicht als bestanden gezählt. Nächstes Modul: vollständige Build-/Android-Abnahme verfolgen und alle tatsächlich verbleibenden Fehler lösen.
- Android-Probes: 70 Tests ohne Skip; echte XML/PNG-Fixtures und unveränderte Originalberichte im Diagnosepaket. Keine Wallet-, Rennen-, Start-, Rückkehr-, Backup-, Update- oder Provenienzprüfung entfernt.
- Baby-Lumo-Kopfbereich vereinfacht; 20 überlappende Layout-/Capture-/Lifecycle-Tests bestanden. Elternhinweise bleiben erreichbar, Freigaben unverändert.
- Produktionsdossier: Pfeil-Glyphen und unpassende Fünfspaltenbreiten aus unabhängiger Sichtprüfung korrigiert. Neuer Entwurf erneut in visueller Prüfung. Finale Inhalte erst nach tatsächlichem CI-Endstand.

## Verträge und Zuständigkeit
Keine neuen CharacterCore-, EquipmentComponent-, melee_core-, Kampf- oder SmartObject-Signale. Diese fremden Projektkomponenten werden nicht erfunden.
Die Kart-Materialintegration verändert keine Fahrphysik, Fahreranker, Kollisions- oder Fortschrittszuständigkeit.
Neue Pilotnamen: Body; Wheel_FL/FR/RL/RR; DriverAnchor; SteeringAnchor; CameraTarget; CollisionCenter. Diese gelten ausschließlich für den Pilot und sind noch kein Produktionschassis-Vertrag.
Neue Flutter-Modelle schreiben keine Sterne, XP, Tagesleistung, Beherrschung oder Profilklasse. Der bestehende Aufgabenfluss bleibt Fortschrittsautorität. Profilwechsel entfernt den Modellzustand.

## Workspace-Wiederaufnahme
Der Executor wurde in dieser Sitzung neu erstellt. Alle Arbeitsstände vor dem Ausfall wurden nur soweit als vorhanden bezeichnet, wie sie in GitHub oder erhaltenen Übergaben nachweisbar waren. Neueste Audio-/Modelländerungen und der Fahrzeugpilot wurden rekonstruiert und danach tatsächlich neu geprüft. Die wiederhergestellten Quellen sind gesondert nachvollziehbar; keine verlorenen Bytes als automatisch gerettet ausgeben.
Repositorylinks: /mnt/data/imperathen_workspace/lumo_nextgen_20261129/lumo-lernen und lumo-godot.
Historisch verwendetes SDK: /tmp/lumo-nextgen-flutter-sdk; PUB_CACHE=/tmp/lumo-nextgen-pub-cache; Flutter3.44.9/Dart3.12.2. Dieser temporäre SDK-/Cachebereich ging beim zweiten Executor-Neustart verloren; seine aktuelle Verfügbarkeit vor erneutem lokalen Flutter-Lauf prüfen. Die aktuellen vollständigen Ergebnisse stammen aus den gepinnten CI-Läufen.
Historischer Enginepfad: /tmp/lumo-nextgen-godot-4.6.3/Godot_v4.6.3-stable_linux.x86_64; aktuelle Datei und exakte Version vor Verwendung erneut prüfen.
677 Flutter-Assets wurden anhand echter Git-Blob-Hashes wiederhergestellt. Andere ältere Worktrees nicht ändern.

## Nächster Abschlussblock
1. Header-/Garagenbilder prüfen; integrierten neuen Kandidaten bauen und aktuelle Gates auswerten.
2. VALIDATION.md mit genauen Quellen, Lauf-/Artefaktlinks, tatsächlichen APK-Metadaten und Grenzen aktualisieren.
3. Vollständige 16-Ergebnis-Abdeckung, Audits, Produktionsaufträge und Originalbilder zu geprüftem PDF und ZIP zusammenstellen; SHA-256-Manifest und exakte Diffs beider Repositories beilegen.
4. STATUS.md/CONTINUE.md und PR-Beschreibungen aktualisieren; abgeschlossene Quellen und Dateien sichern.
Die verbleibende Serienproduktion aller Fahrzeuge, aller Lernhilfen/Videos und physische Fold7-60-FPS-Abnahme bleibt ausdrücklich ein präziser Produktionsauftrag.

## Letzter abgeschlossener nativer Prüfblock
Godot a67345d7: vollständiger Meshy-Runtime-Workflow 46279416733 erfolgreich, darunter 518 echte Produktionsfahrzeug-Assertions. Originalartefakt heruntergeladen und SHA-256 abgeglichen. Kein neuer Signal- oder Node-Vertrag; Quellen für 2104 unverändert exakt gepinnt.

## Aktiver gemeinsamer Build
Kandidat 2104 ist als d8411342fe5b3d6127ad7aa606ee94cd04e42210 veröffentlicht, identischer lokaler Tree 38f0798ad0d6a951830d393744ed6a745224a698. Tatsächlicher Gesamtworkflow 46280581741 läuft. Der native Pin a67345d72a5c055d56fa4447c964a02deddc564e bleibt unverändert. Nachfolgende Dokumentations-/Lieferwerkzeug-Commits sind nicht die APK-Quelle.

## Temporärer Renderbereich erneut wiederhergestellt
Die Repository-Arbeitsbäume und veröffentlichten Checkpoints blieben erhalten; /tmp und /mnt/data wurden neu initialisiert. Sechs ursprüngliche Renderer-/Native-ZIPs wurden erneut über ihre bekannten Artefakt-IDs bezogen und gegen dieselben SHA-256-Digests geprüft. Der Pilot wurde aus der versionierten .blend-Datei mit Blender 4.3.2 / Cycles CPU / 96 Samples erneut gerendert; Vorschau jetzt zusätzlich versioniert unter Godot docs/nextgen_refresh_20261129/evidence/sternenretter-source-preview.png. Keine verlorenen Laufzeitänderungen oder nachträglich erfundenen Testerfolge. PDF und Lieferwerkzeuge sind aus den Repositorydateien wieder aufgebaut.

## Produktionsaufträge und vollständiger Flottenvergleich
Maschinenlesbare Art-Aufträge: 19 Themen, zwölf Stufen je Thema, 61 verifizierte Bestandsdateien, ausschließlich geplanter Produktionsstatus. Gesichert im Godot-Checkpoint 67a20df779b9c18112a0d2ea000b7cc740d16737. Der separate Fleet-Harness hat im erfolgreichen Lauf 46283384984 tatsächlich 72 LOD0- und 48 LOD1/2-Bilder aller 24 Designs mit eingefrorenem Original Lumo erfasst; Produktquelle bleibt a67345d7. 60 Quellenblobs und drei Leerbilder sind geprüft. Alle fünf Übersichten sowie ausgewählte Originale wurden visuell geprüft. Aktueller statischer Quellcheck vor der neuen LOD-Korrektur umfasst elf neue Quell-/Szenendateien, drei Pilot-GLBs, Ergebnis PASS.

## Aktives Modul: Fernmodelle der 14 Meshy-Karts
Der vollständige Bildvergleich hat einen wesentlichen tatsächlichen Fehler aufgedeckt: LOD1/2 verwendet andere Fleet-Karosserien als die Meshy-Nahhülle. Vorherbeweis unverändert gesichert als fleet-before.zip, SHA-256 d5699abf18d49190e0814e88468e4354f3d385b2f12d7a984f0c24185a48779d. Bericht: Godot docs/nextgen_refresh_20261129/FLEET_LOD_REVIEW.md.

Die vollständige Materialprüfung aller 14 Original-GLBs ist abgeschlossen: 55.479.512 Bytes / 264.988 Quelldreiecke, alle Manifest-/Git-Hashes korrekt, jeweils eine 2048er-BaseColor-Map, keine separaten Normal-/AO-/MetallicRoughness-/Emissionskarten. 111 tatsächlich referenzierte Nullnormalen in zehn Originalquellen sind als offener Quellbefund dokumentiert; sichtbare Wirkung nicht behauptet. Die Originaldateien wurden nicht geändert.

Agent 1 integriert eine atomare Familie aus Originalhülle und zwei passenden Fernstufen mit gemeinsamem Fit und fahrzeugeigenem Material. Agent 2 erzeugt und prüft 28 texturlose Ableitungen mit maximal 8.000/3.000 Dreiecken, erhaltenen UVs und gültigen Normalen. Agent 3/Root prüft Quellen, Laufzeitverträge, echte Nachherbilder, neuen Godot-Pin und anschließend Kandidat 2105. Neue Produktänderung beim Schreiben noch nicht abgenommen. Kein neuer Signal-, Fahreranker-, Kollisions-, Kauf- oder Fortschrittsvertrag.

Kandidat 2104 ist erfolgreich signiert gebaut: 713.085.118 Bytes, SHA-256 108aa1c186f1408cc0cc08cfa85d6fd762ebfcd2658399cde4c87b78b73a0c1e; sämtliche Flutter-/nativen Gruppen bestanden, Android-Tour weiter in Arbeit. Dieser Bau enthält die spätere LOD-Korrektur noch nicht. Build-Originalbelege stehen in evidence/apk-2104-build-evidence.json; Quellen-/Werkzeugcheckpoint 6cdfc4a4811205d8b567aca4b4a9fa8d91ada4cc.
