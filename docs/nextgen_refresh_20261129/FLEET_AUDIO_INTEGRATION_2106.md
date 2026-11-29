# LUMO 2106: Flotten- und Audiointegration

Stand: 29. November 2026. Vorbereiteter Kandidat: `0.15.23+2106` auf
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

Der endgültige native Flotten-Pin ist
`b69baef6e11c05cf33900039786d4e2a92d9248d`, Tree
`97f42fe2f2c235997abaf8bac7bde88072b457f1`. Alle vier vorhandenen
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
Quelle wurde anschließend mit dem endgültigen nativen Pin erneut geprüft:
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
