# Host2106 am nativen Folgepin67: vorbereiteter Draftstand

Version **0.15.23+2106**, Requests **30/86**, Native
`67ba1b0e516bb685dbbb84350f180715a0213077`, Tree
`c024d3dda9eaa544533066826fdef3d4319f159e`.

## Tatsächliche lokale Prüfung

Der vollständige Aufruf der vier bestehenden Module
`test_recovered_import_cleanup`, `test_export_embedded_game`,
`test_packaged_notices` und `test_verify_test_apk_candidate` bestand
**96 Tests in 3.411 Sekunden, null Fehler, null übersprungen**.
`ResourceWarning` wurde als Fehler behandelt. Zusätzlich bestanden die
YAML-Prüfung, **34 Bashblöcke** und **drei eingebettete Pythonblöcke**.

Der ausgeführte Runner liegt vollständig als `run_host_contracts.py.txt` vor.
Seine tatsächlichen Eingabequellen sind in `host-source-bindings.json`
gebunden; das Rohlog bleibt unverändert in `host-regression.log`.
`host-regression.json` bezeichnet die sieben UID-Prüfungen ausdrücklich als
Testmethoden. Einige parametrisierte Methoden durchlaufen beide exakten
UID-Pins; die Zahl sieben behauptet keine sieben doppelt ausgeführten Methoden.
Der ursprüngliche Rohlog-Metadatenname war hierfür zu weit gefasst.

Der neue frühe Workflow-Schritt führt genau dieselben vier Testmodule mit
`python3 -W error::ResourceWarning -m unittest` aus. Er steht unmittelbar nach
Checkout und vor der Flutter-Einrichtung. Alle sieben Auftragsgruppen,
vorherigen Schritte, BrakeReverse, fünf zusätzlichen PCK-Proben, bestehenden
Paket-/Signatur-/Backup-/Update-/Android-Tour-Gates und Veröffentlichungs-
abhängigkeiten bleiben erhalten. `publish:false` und
`cancel-in-progress:false` bleiben unverändert.

Die bestehenden 89-PASS-Belege und die 96-PASS-Belege am vorherigen 994-Pin
werden nicht überschrieben. Nur der vollständige neue SHA erhält die schon
geprüfte strenge UID-Bindung. Die drei GLBs, die 1.109-Byte-Importdatei und
alle fünf Lizenzquellen sind am neuen Tree exakt verifiziert. Auch die
Feedback-Schema2-Änderung erfordert keine Aufweichung eines Hostvertrags;
der separate Original-Meshy-Manifest bleibt an Schema1 und seinen Hash gebunden.

## Ausführung und Lieferung bleiben offen

Die öffentliche Annotation von
[Native Run46318582718](https://github.com/Ullmann27/lumo-godot/actions/runs/46318582718)
lautet: “The job was not started because your account is locked due to a billing issue.”
Die betroffenen 29 PR-Jobs haben keinen zugewiesenen Runner und keine Schritte
ausgeführt. Daraus folgt keine Produktfreigabe.

Die vorhandene lokale Host-Buildkonfiguration ist ebenfalls nicht startfähig:
Flutter/Dart, javac und die Android-Build-/Prüfwerkzeuge sind nicht im PATH,
die vorgesehenen SDK-/Flutter-/Java-Pfade sind ungesetzt. Vorhanden ist eine
Java21-Laufzeit; der Workflow richtet Flutter3.44.9, Temurin-JDK17 und
Android36/Build-Tools36.0.0 ein. Das unveränderte Buildskript ruft Flutter
unbedingt auf. Es wurde kein lokaler APK-Bau und keine Signaturprüfung
behauptet oder versucht. Die genaue Bestandsaufnahme steht in
`local-build-readiness.json`.

Root hat auch den lokalen echten Renderer-Fallback geprüft: der Capture
bricht korrekt mit Exit2 ab, weil nur Dummy verfügbar ist. Es gibt keine
neuen lokalen Bilder. Die vollständige native Laufzeit-, Bild-, echte
APK-/PCK- und Android-Abnahme bleibt offen. Es wurden keine Konten,
Budgetgrenzen, Rechte, Tokens oder Signaturverträge geändert.

## Wiederaufnahme

Dieser Quellenstand ist als Git-Objekt vorbereitet. Ref-Veröffentlichung
und neuer CI-Start werden ausschließlich vom koordinierenden Root-Agenten
veranlasst. Nach verfügbarer CI müssen zuerst die unveränderten nativen
Prüfungen und anschließend der komplette Hostworkflow bestehen.

Erwartete App-ID: `dev.ullmann.lumo.lumo_lernen.coachpreview`.
Erwartete ARM64-Datei: `Lumo-Lernen-Test-0.15.23-2106.apk` im erst noch zu
erzeugenden Artefakt `LUMO-TEST-APK-<tatsächliche neue Run-ID>`.
Die spätere Abnahme bindet Datei, Bytezahl, SHA-256, Version, Host-SHA,
Native-SHA, ABI, tatsächliches PCK und vorhandenen Signaturfingerprint.
Keine ältere APK gilt als Beleg für diesen neuen Pin.
