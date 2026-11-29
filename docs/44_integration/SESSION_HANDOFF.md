# LUMO NextGen – Sitzungsübergabe

Stand: 29. November 2026. Aktiver Auftrag bleibt der Gesamtrefresh von LUMO Lernen, Kart und Spielwelt. Imperathen ist nicht Teil dieses Quellstands.

## Bereits abgeschlossene Module

- Lernwerkstatt: 40 lokale Stationen / 120 Schritte; 20 bestehende Module, 60 Praxisaktivitäten und 238 Übungsziele erschlossen. Final 33 Werkstatt-/Lab-/Capture- plus 35 Generator-/Cross-Grade-Tests bestanden. Pfade und Bericht: `lumo-lernen/docs/nextgen_refresh_20261129/LEARNING_WORKSHOP.md`.
- Baby Lumo aus PR #557 selektiv auf 15dd integriert; 17 aktuelle Tests inklusive Flutter-Aufnahmen bestanden. Ein zusätzlicher unabhängiger Review hat eine Ownership-Lücke im asynchronen Audio-Preflight gefunden; Behebung und gezielter Test sind noch in Arbeit. Vor diesem zusätzlichen Gate keine Freigabe.
- Kart: 24 Designs / 14 Nahhüllen / 3 Plattformen inventarisiert; 3 Original-GLBs ausgelesen. Konservativer Materialdraft besteht 90 Checks unter exakt Godot 4.6.3. Remote gesichert auf `refresh/lumo-nextgen-20261129`, Commit `83482d4bc2a9b3e66bd0e798cc92b6890355eca8`. Godot-Grafikprüfung ist blockiert; automatischer Eskalationsreview lehnte die benötigten Unix-Sockets ab. Der Flutter-Pin bleibt auf 76e9.
- Buildversion-Prüfung: 7 Tests verhindern eine ungepinnte Host-Godot-Version.
- Vollständiger Flutter-Analyzer: 0 Fehler, 5 Warnungen, 306 Hinweise; kein pauschales lint-clean.

## Workspace und Nachweise

Die zwei Repository-Verzeichnisse unter diesem Workspace sind Verknüpfungen auf die isolierten, vorhandenen LUMO-Checkouts. Andere alte Arbeitsverzeichnisse werden nicht angefasst. Neue Übergabe-, Prüf- und Paketierungsdateien werden hier geschrieben. Die ZIP-Ausgabe erhält zwei klar getrennte Repositorywurzeln, exakte Diffs und SHA-256-Manifest.

## Signale / Pfade / Zuständigkeit

Keine neuen CharacterCore-, EquipmentComponent- oder melee_core-Signale; diese Imperathen-Komponenten existieren im aktiven LUMO-Projekt nicht. Der Kartadapter verändert keine Szene, Anker, NodePaths oder Kollisionsverträge. Godot-Resourcepfade und GDScript werden mit der tatsächlichen 4.6.3-Engine geprüft. Flutter nutzt bestehende Lern-, Praxis- und Cross-Grade-Routen.

## Nächster Arbeitsschritt

Audio-Ownership-Fix unabhängig prüfen, relevante Tests erneut ausführen, finalen Flutterstand remote sichern und Draft-PRs anlegen. Kandidat 0.15.19+2102 hat konsistente Manifeste. Der vorhandene vollständige APK-Workflow wurde ausschließlich für den isolierten Refreshbranch freigeschaltet; alle bestehenden QA-/Signatur-/Android-Tourgates bleiben erhalten. Buildlauf ist noch nicht ausgelöst.

Danach Abschluss-/Prüfbericht, PDF und ZIP mit vollständigem Produktionsplan, Originalquellen-Hashes und tatsächlichen Bildschirmaufnahmen bereitstellen. Keine neuen 3D-Fahrzeuge, vollständige Video-Bibliothek, vollständige Lehrplanabnahme oder Fold7-60-FPS-Abnahme als fertig ausgeben.
