# LUMO 2106: Flotten- und Audiointegration

Stand: 29. November 2026. Finaler Quellkandidat: `0.15.23+2106` auf
`integration/lumo-fleet-audio-2106-20261129`. Ein erfolgreicher Bau dieses
Kandidaten ist noch nicht nachgewiesen.

## Übernommener Hoststand

Die neun Änderungen aus [Audio-PR #559](https://github.com/Ullmann27/lumo-lernen/pull/559)
wurden aus dem vollständigen Quellvergleich
`89d7a4fa3b95845325698e02bbca79c10a597c13` bis
`c7018edbc5c005593c3bfb7c31ed6d242c5d4922` übernommen. Sämtliche betroffenen
Dateien des aktuellen Checkpoints `f2ced55480bf893e5422dc5fd10e303be5e67ddc`
wurden anhand vollständiger Git-Trees mit der PR-Basis abgeglichen.
Die separate Korrektur der Flottentabellenbreiten in
`tools/nextgen/build_lumo_dossier.py` ist ebenfalls enthalten.

Enthalten sind die drei Audio-Prüfungen gegen das tatsächlich aus der
ARM64-APK entnommene PCK, die vollständigen Lizenzhinweise, der Schutz der
PCM-Importdateien und die eng begrenzte Importbereinigung des geprüften
Audio-Pins. Lernmodule, Profile, Fortschrittsdaten und Signaturverträge bleiben
unverändert.

## Zusätzliche Paketprüfung

Der bestehende APK-Auftrag prüft Produktionsfahrzeuge und alle 24 Flottenfahrzeuge
gegen dieses extrahierte PCK. Externe Testskripte laufen im isolierten
Paketverzeichnis; ihre `res://`-Ressourcen stammen aus dem Paket. Ein nur im
Quellbaum vorhandenes Fernmodell darf die APK-Prüfung nicht bestehen lassen.

- Produktionsfahrzeuge: harter Timeout 420 Sekunden und zwingender Marker
  `[ProductionKart] PASS:`; maschinenlesbarer Bericht
  `build-proof/fleet-pck/runtime_contract.json`.
- Flotte: harter Timeout 600 Sekunden und zwingender Marker `[KartFleet] PASS:`;
  echte Fahrzeugerzeugung und Renneinstiege bleiben Teil der Prüfung.
- Der verschachtelte Produktionsbericht ist verpflichtend und wird sowohl
  im Integrations-ZIP als auch im APK-Artefakt erhalten.
- Alle vorhandenen Audio-, Flutter-, Android-, Signatur-, Sicherungs-,
  Update- und Herkunftsprüfungen bleiben verbindlich.

Der zuvor vorbereitete native Flotten-Pin für Requests 30/86 war
`1049f441efac2052da6255b62e3cc64262279a6e`, Tree
`c1b6c1b32f992b1cb178377b4894f4accb016e23`. Alle vier vorhandenen
Import-Blob-Verträge wurden gegen den unveränderten 2104-Quellstand geprüft;
nur dieser volle SHA wurde in die bestehende Freigabeliste aufgenommen.
Der neue Flottenstand besitzt 28 tatsächliche Godot-Importprofile. Die
bestehenden fünf Lizenzhinweise stimmen ebenfalls mit ihren exakten
Quellblobs und Bytezahlen überein. Der neue Gesamtbuild muss noch bestehen.

## Nachvollziehbare Wiederherstellung

Der Executor und seine lokalen Arbeitsbäume gingen in dieser Sitzung erneut
verloren. Dieser Checkpoint rekonstruiert die vollständigen Textänderungen
aus den oben genannten unveränderlichen GitHub-Quellen und den protokollierten
kleinen Workflow-, Versions- und Berichtsanpassungen. Er behauptet keine
bytegleiche Wiederherstellung verlorener Prüfprotokolle.

Vor dem Verlust waren 82 Import-, Export- und APK-Vertragsprüfungen sowie
sieben Lizenzpaketprüfungen erfolgreich; ein anfänglicher Importpfadfehler
beim Sammelaufruf des Lizenztests war durch dessen vorgesehenen
`unittest discover`-Aufruf behoben worden. Die lokalen Rohprotokolle sind
nicht Bestandteil dieses wiederhergestellten Checkpoints. Die rekonstruierte
Quelle wurde anschließend mit dem damaligen nativen Pin
`b69baef6e11c05cf33900039786d4e2a92d9248d` erneut geprüft:
**89 Tests bestanden, null Fehler, null übersprungen**, einschließlich der
PCM-Importprüfung für Audio- und Flotten-Pin. `ResourceWarning` wurde als
Fehler behandelt. YAML, alle Shellblöcke, eingebettetes Paket-Beweis-Python,
sieben Auftragsgruppen und sämtliche Veröffentlichungsabhängigkeiten sind
geprüft. Neue Originalprotokolle und genaue Quellhashes liegen unter
`evidence/fleet-2106/`. Der vollständige APK-/Android-Lauf bleibt erforderlich.

## Belegter Zustand des vorangehenden Kandidaten 2104

[Workflow 46280581741](https://github.com/Ullmann27/lumo-lernen/actions/runs/46280581741)
hat Lern-Fokus, vollständige Flutter-Prüfung, Android-Verträge, alle vier
Godot-Gruppen, signierten APK-Bau und Android-Emulator-Tour erfolgreich beendet.
Tour-Job: `141407477768`. Tour-Artefakt: `15320825258`, 375.841.649 Bytes,
Archiv-SHA-256 `6c984d10990bb28e3b8b7eee4e3d7e2cbdb42bac8b51c57efd8699da4660811c`.
Diese Angaben stammen aus gelesenen GitHub-Metadaten und sind keine physische
Fold7-Abnahme.

Veröffentlichungsjob `141422233561` scheiterte am 29. November 2026 um
17:01:18 UTC beim Erstellen des Releases mit
`HTTP 403: Resource not accessible by integration`.
APK-Prüfsumme und Quell-, Paket-, Versions-, Größen-, ABI- sowie
Zertifikatsprüfungen waren zuvor erfolgreich. Der Job meldete `Contents: write`,
die API verweigerte die Aktion dennoch. Ein öffentlicher Download wurde
dadurch nicht erstellt. Der Fehler betrifft die Veröffentlichung; Bau und
Android-Tour waren erfolgreich.

Für die Vorbereitung von 2106 bleibt `publish: false`. Es wurden keine
Zugriffsrechte, Tokens oder Signierschlüssel geändert. Ältere Publisher für
andere Kandidaten sind kein automatisch freigegebener Ersatz.

## Erster 2106-Lauf und gezielte Korrektur (Requests 30/86)

[Run 46289445127](https://github.com/Ullmann27/lumo-lernen/actions/runs/46289445127)
am Host `715fe8e1c4f4aa8131ea28aa28387bfc991ba0c4` ist abgeschlossen.
Lernanalysen, volle Flutter-Suite, Android-Verträge sowie Godot controls,
world und core-memory sind erfolgreich. Racing und APK-PCK-Prüfung scheiterten
beide am gleichen tatsächlichen Rücklichtfehler in ProductionKart. Aus den
gelesenen vollständigen Logs ergab sich kein unabhängiger weiterer Fehler.
Die drei vorgeschalteten PCK-Audioproben bestanden (302 Motorprüfungen,
228 Musikprüfungen, Werkstattstimmen PASS). Die Flotten-PCK-Abnahme und
Android-Tour sind dadurch noch offen; die Veröffentlichung blieb deaktiviert.
Der genaue ursprüngliche Jobstatus steht in
`evidence/fleet-2106-r30/initial-ci-outcome.json`.

Der Folgepin korrigiert die Materialzuständigkeit importierter Brems-/Neonflächen
und den Proxy-Rückfall. Die bestehende Racing-Gruppe führt nun zusätzlich
`kart_brake_reverse_feedback_regression.gd` im echten Spielpfad aus:
Auto-Gas-Rückwärtsfahrt, GAS-Sperre und sichtbare Rücklichter. Der bestehende
ProbeRunner verlangt einen sauberen Exit und `[KartBrakeReverse] PASS:`;
das harte Limit beträgt 180 Sekunden. Alle vorherigen Schritte und Gates
bleiben erhalten. Der native Lifecycle-Erstimport hat ein begrenztes Budget
von 600 Sekunden; dessen Laufzeit- und Quelländerungsprüfungen bleiben streng.

Die bisherigen 89-PASS-Rohbelege unter `evidence/fleet-2106/` bleiben unverändert
an ihren damaligen Quellstand gebunden. Neue Importquellvergleiche und die
erneuten Host-Vertragsprüfungen werden getrennt unter `evidence/fleet-2106-r30/`
gesichert. Eine erfolgreiche neue APK oder Geräteabnahme wird erst nach dem
vollständigen neuen CI-Lauf behauptet.

Die erneute Prüfung am Folgepin bestand tatsächlich **89 Tests, null Fehler,
null übersprungen**, weiterhin mit `ResourceWarning` als Fehler. Alle
33 Shellblöcke und drei eingebetteten Python-Beweisblöcke wurden geprüft.
Der Workflow enthält dieselben sieben Auftragsgruppen und sämtliche früheren
Schritte; nur die zusätzliche BrakeReverse-Probe wurde eingefügt.
Veröffentlichungsabhängigkeiten, Berechtigungen und Parallelitätsregeln sind
unverändert. Rohprotokoll-SHA-256:
`eb44a6755e582c6f2e1c7207504b85e4edf661bfb81e877d005386b28a7cfb8b`.
`host-source-bindings.json` bindet die tatsächlich geprüften Dateien mit
Bytezahl, SHA-256 und Git-Blob-SHA. Die neue native BrakeReverse-Laufzeitprobe
wird im vollständigen Host-CI ausgeführt und zählt nicht als lokal bestandener
Godot-Test.

## Vorangegangene UID- und Geometriebindung am Kandidaten 994

Der damals vorbereitete native Quellstand war `994ae4750cd2ddb051ee2399b744538df696b631`, Tree
`2e5470b22cbe34cc42a913aa085764c28255763c`. Die oben dokumentierten Pins und Prüfberichte
bleiben historische, jeweils an ihre eigenen Quellen gebundene Schritte.
Die endgültige Paket- und Android-Abnahme bleibt am akzeptierten Folgepin erforderlich.

Die Originalatlas- und Materialarchitektur bleibt erhalten. Die ausdrücklich
entschiedenen festen Dreiecksgrenzen betragen **14.000 für LOD1 und 12.500 für
LOD2**. Sie ersetzen die früheren, visuell verworfenen 8.000/3.000-Ausgaben;
historische Messungen werden nicht umgeschrieben. Geometrie, UV-Chartflächen,
Topologie, finale Normalen und strikt sinkende Vertexzahlen werden weiterhin
unabhängig geprüft. Zusätzliche Bild-, Laufzeit- und Hardwarebehauptungen folgen
daraus nicht.

Die beiden World-GLBs und der Original-GLB der Lernfigur bleiben bytegleich.
Die Sidecar `Lumo-Learning-Animated.glb.import` enthält jetzt dauerhaft genau
die zuvor beobachtete UID `uid://doi1ro1mlahsg`: Blob
`9bee187219a8a131e97fca4588ce1f7349a31987`, 1.109 Bytes, SHA-256
`e928a45794da3ab6da4b7dce9a69f5e97fb9e89b0aa96cdba904d9996428a819`.
Für diesen neuen Pin prüft der Host die exakten ursprünglichen Metadatenbytes
und lehnt jede spätere UID- oder Parameteränderung ab. Die bisherigen
UID-only-Verträge für ältere Pins bleiben erhalten. Sieben zusätzliche
gezielte Tests prüfen die neue Bindung und die unveränderte begrenzte
PNG-Bereinigung.

Die fünf bisherigen Lizenzquellen bleiben erhalten. Die Top-level-Datei
`THIRD_PARTY_NOTICES.md` ist nun exakt an Blob
`8c9a000d20c514403a8eee7f5f9ffd0cfaf099ba`, 4.859 Bytes und SHA-256
`eb9a44de165cb4ce5c1f3aaf026efbd390a793e403d3f8b71f9dae1f78f0cbc4`
gebunden. Der frühere Text wurde um die ursprüngliche MIT-Lizenz und
Provenienz des ausschließlich im Generator eingesetzten meshoptimizer0.25
ergänzt. Die Paketprüfung verlangt weiterhin bytegleiche Hinweise.

Requests **30/86**, Version **0.15.23+2106**, die BrakeReverse-Probe und alle
fünf vorhandenen Proben gegen das wirklich aus der APK extrahierte PCK
bleiben verbindlich. Das PCK muss die beiden Herkunftsmanifeste und die
berechneten Feedback-Ressourcen enthalten. Die Hostprüfung verlangt keine
mitgelieferten Generatorskripte. Alle früheren 89-PASS-Belege bleiben
unverändert; neue Quellen und tatsächliche Vertragsergebnisse stehen getrennt
unter `evidence/fleet-2106-final/`. `publish:false`, Signatur, Berechtigungen,
Parallelität und sämtliche Veröffentlichungsabhängigkeiten bleiben erhalten.

## Vorbereiteter nativer Folgepin 67 und frühes Hostgate

Aktueller vorbereiteter Pin: `67ba1b0e516bb685dbbb84350f180715a0213077`, Tree
`c024d3dda9eaa544533066826fdef3d4319f159e`. Version und Requests bleiben **0.15.23+2106 / 30 / 86**.
Der zugehörige Host-Commit wird zunächst ohne Ref-Update gesichert; ein neuer
Host-CI-Lauf wird erst koordiniert ausgelöst. Die vollständige native Laufzeit-
und neue APK-/PCK-/Android-Abnahme stehen noch aus.

Der native Folgepin korrigiert die tatsächlich gemessene TBN-Winkelquantisierung
beim erneuten Import derselben Karosserie. Die neue Feedback-Schema-Version 2
begrenzt ausschließlich die bekannte uint16-Winkelspur auf einen Schritt bei
gleicher Tangentenhändigkeit; Position, Achse, UV, Index, Header und alle übrigen
Rohbytes bleiben strikt gebunden. Die 42 vorbereiteten Feedback-Ressourcen sind
vollständig neu an diesen Vertrag gebunden. Der separate Original-Meshy-
Quellmanifest behält Schema 1 und seinen bisherigen exakten Hash. Die 24 gelesenen
Host-Vertrags-/Builddateien enthalten keine zusätzliche Feedback-Schema-Annahme.

Die vier vorhandenen Importquellen, die dauerhaft getrackte Lernfiguren-UID
und sämtliche fünf Lizenzquellen sind gegenüber994 bytegleich. Ausschließlich
der volle neue native SHA erhält dieselbe strenge UID-Bindung. Historische
Freigaben und die echten früheren89/96-Protokolle bleiben unverändert.

Der bestehende Job für Lernprüfungen führt nun unmittelbar nach Checkout die
**96 Export-, Import-, Notice- und APK-Vertragstests** aus, bevor Flutter eingerichtet
oder eine APK gebaut wird. Ein Fehler beendet den Schritt mit bestehendem
`set -euo pipefail`; der vollständige Bericht landet im vorhandenen
Intelligence-Artefakt. Alle sieben Jobs, bisherigen Schritte, PCK-Proben,
BrakeReverse, Signatur-/Identitäts-/Backup-/Update-/Tour-Gates, Berechtigungen
und `cancel-in-progress:false` bleiben erhalten. Ergebnisse des neuen lokalen
96er-Aufrufs und die genauen Quellen stehen separat unter
`evidence/fleet-2106-native67/`.

Der native Folgepin enthält außerdem die eng geprüften Erstimportbudgets,
den an die vorhandene Sonnenhafen-Sättigung gebundenen Videotest sowie die
Darkride-Aufnahme entlang der vorhandenen freien Schranken-Spur und die zwei
begrenzt korrigierten Schildlayouts. Ihre neue vollständige Bildabnahme bleibt
Teil des bestehenden nativen Workflows. `publish:false` gilt weiterhin; der
belegte frühere Release-HTTP403 und die aktuelle Runner-Ausführung sind von
Quellprüfung und APK-Identität getrennte Auslieferungsschritte.

### Externe Startblockade des nativen Folgecommits

Der veröffentlichte [native Run46318582718](https://github.com/Ullmann27/lumo-godot/actions/runs/46318582718)
meldet ausdrücklich: “The job was not started because your account is locked due to a billing issue.”
Die 29 betroffenen PR-Jobs haben keinen Runner und keine ausgeführten Schritte.
Dieser Zustand ist keine bestandene oder fehlgeschlagene Produktprüfung; die
Jobs wurden nicht begonnen. Es erfolgen keine Konten-, Budget- oder
Berechtigungsänderungen und keine automatischen Wiederholungsversuche.
