# LUMO NextGen – Sitzungsübergabe
Stand: 29. November 2026. Aktiver Auftrag: Gesamtrefresh von LUMO Lernen, Kart und Spielwelt. Imperathen-Komponenten gehören nicht zu diesen Repositories.

## Ausgangsbasis und Arbeitszweige
- Flutter: 15dd5623ff1ed1152a87f2575af5b612df6fe53f, Version 0.15.18+2101; tatsächliche Basis integration/lumo-final-release-20261126.
- Godot: 76e9da9c572ddfdb050a7e5f7da3479cf8086515; tatsächliche Basis integration/lumo-learning-tangents-20261127; Engine 4.6.3.
- Isolierte Remotezweige refresh/lumo-nextgen-20261129, Draft-PRs Flutter #558 und Godot #233. Kein Main-Merge.
- Geprüfter Flutter-Zwischenstand ed442ae1c884c3271743b6a8efab93e2e1521c5c; Godot-Laufzeitänderung c8c1ed222f73496290fbb4e0a3a24e13689586a4.
- Lokale und Remote-Commits können durch Git-Data-Publikation unterschiedliche Commit-IDs haben; identische vollständige Git-Trees werden vor jedem Ref-Update geprüft. Kein Force-Push.

## Abgeschlossene Module
1. **Lernwerkstatt I:** 40 vollständig verfasste lokale Stationen / 120 Schritte, verknüpft mit 20 Modulen, 60 Praxisaktivitäten und 238 Klassen-/Fach-/Themenzielen. Sechs bestehende Lernmodelle und 35 Lab-Aufgaben erhalten.
2. **Lernwerkstatt II:** Acht Stationen besitzen sechs interaktive Modelltypen: Zehnerübergang, Gruppen/Verteilen, Brüche, Sprachbausteine, Wasserkreislauf, Uhr. 41 Tests bestanden (21 neue Modelle, zwei neue Captures, 18 Regressionen). Diese Zahl nicht zu allen früheren Tests addieren; Überschneidungen. Lab-/Test-Analyzer ohne Befund. Zwei neue Originalbilder plus sechs ursprüngliche Werkstattbilder liegen im Evidence-Verzeichnis.
3. **Baby Lumo:** PR #557 selektiv integriert; originales 2D-Rig mit violettem Hoodie und gelbem Stern. Start-/Mundbewegung folgt dem tatsächlichen Audio-Besitzer. Vollständige Antwort muss einschließlich aller Segmente bestätigt sein, bevor ein ausdrücklich aktivierter Gesprächsmodus erneut zuhört. Stop, Fehler, Watchdog, Profilwechsel und überholte Antwort geben kein falsches Completion-Signal. Neue und vorhandene Sprachsuite: 96/96 bestanden, Analyzer 0 Fehler/0 Warnungen/4 bestehende Infos.
4. **Godot-Buildgate:** Sieben Python-Tests schützen die exakte Godot-Version 4.6.3 vor versehentlicher Verwendung eines vorhandenen anderen Host-Builds.
5. **Kart-Material:** 90 Prüfungen plus neun echte Godot-Rendererbilder; komplette Garage und Werkstatt mit zwölf Bildern geprüft. Meshy-Produktionsworkflow mit tatsächlichen GLB-Imports erfolgreich. Detailstatus im Rendererbericht.
6. **Eigener Sternenretter:** Blender-Skript, editierbare Quelle, drei UV-/PBR-GLBs mit 22.790/10.918/3.990 Dreiecken, unabhängige Godot-Studioszene. 202 Import-/Vertragschecks sowie drei echte Godot-Bilder bestanden. Noch keine Fleet-Registrierung oder Renn-/Kollisionsabnahme.
7. **Kleine Garagenkorrektur:** In echten Telefonbildern nachgewiesene Schrift-Skalierung der Wertebalken korrigiert; erneuter vollständiger Garagen-Rendererlauf 46275693839 wird ausgewertet.

## Laufende Integration
- Kandidat 0.15.19+2102 gehört zu Flutter 0354776482013480e889b52c9f1b00a641ac9b45 und altem Godot-Pin 76e9. Er enthält die erste Welle, NICHT die späteren Modelle/gesamte Antwortbestätigung.
- Workflow 46272889121: Fokus-, native Vertrags-, komplette Flutter-Tests, controls/racing/world und signierter APK-Bau erfolgreich; Android-Tour und restlicher Abschlussstand werden frisch abgefragt. Keine Veröffentlichung behauptet, solange Release/Asset/Provenienz nicht geprüft sind.
- Der neue Kandidat 0.15.20+2103 paart die neuen Flutter-Quellen exakt mit Godot c8c1ed222f73496290fbb4e0a3a24e13689586a4. Der vollständige Workflow wird über das neue konsistente Request-Manifest gestartet. Gates für Tests, native Spiele, Signatur, Sicherung/Update, Android-Tour und Veröffentlichung bleiben vollständig erhalten.
- Baby-Lumo-Kopfbereich ist vereinfacht; weitere 20 überlappende Layout-/Capture-/Lifecycle-Tests bestanden. Elternhinweise bleiben aufklappbar, Freigaben unverändert. Der Audio-Kern blieb dabei unverändert.

## Verträge und Zuständigkeit
Keine neuen CharacterCore-, EquipmentComponent-, melee_core-, Kampf- oder SmartObject-Signale. Diese fremden Projektkomponenten werden nicht erfunden.
Die Kart-Materialintegration verändert keine Fahrphysik, Fahreranker, Kollisions- oder Fortschrittszuständigkeit.
Neue Pilotnamen: Body; Wheel_FL/FR/RL/RR; DriverAnchor; SteeringAnchor; CameraTarget; CollisionCenter. Diese gelten ausschließlich für den Pilot und sind noch kein Produktionschassis-Vertrag.
Neue Flutter-Modelle schreiben keine Sterne, XP, Tagesleistung, Beherrschung oder Profilklasse. Der bestehende Aufgabenfluss bleibt Fortschrittsautorität. Profilwechsel entfernt den Modellzustand.

## Workspace-Wiederaufnahme
Der Executor wurde in dieser Sitzung neu erstellt. Alle Arbeitsstände vor dem Ausfall wurden nur soweit als vorhanden bezeichnet, wie sie in GitHub oder erhaltenen Übergaben nachweisbar waren. Neueste Audio-/Modelländerungen und der Fahrzeugpilot wurden rekonstruiert und danach tatsächlich neu geprüft. Die wiederhergestellten Quellen sind gesondert nachvollziehbar; keine verlorenen Bytes als automatisch gerettet ausgeben.
Repositorylinks: /mnt/data/imperathen_workspace/lumo_nextgen_20261129/lumo-lernen und lumo-godot.
SDK: /tmp/lumo-nextgen-flutter-sdk; PUB_CACHE=/tmp/lumo-nextgen-pub-cache; Flutter3.44.9/Dart3.12.2.
Engine: /tmp/lumo-nextgen-godot-4.6.3/Godot_v4.6.3-stable_linux.x86_64.
677 Flutter-Assets wurden anhand echter Git-Blob-Hashes wiederhergestellt. Andere ältere Worktrees nicht ändern.

## Nächster Abschlussblock
1. Header-/Garagenbilder prüfen; integrierten neuen Kandidaten bauen und aktuelle Gates auswerten.
2. VALIDATION.md mit genauen Quellen, Lauf-/Artefaktlinks, tatsächlichen APK-Metadaten und Grenzen aktualisieren.
3. Vollständige 16-Ergebnis-Abdeckung, Audits, Produktionsaufträge und Originalbilder zu geprüftem PDF und ZIP zusammenstellen; SHA-256-Manifest und exakte Diffs beider Repositories beilegen.
4. STATUS.md/CONTINUE.md und PR-Beschreibungen aktualisieren; abgeschlossene Quellen und Dateien sichern.
Die verbleibende Serienproduktion aller Fahrzeuge, aller Lernhilfen/Videos und physische Fold7-60-FPS-Abnahme bleibt ausdrücklich ein präziser Produktionsauftrag.
