# LUMO Gesamtrefresh – Arbeitsumfang und Herkunft

Stand: 29. November 2026. Direkter Auftrag: MASTER-PROMPT – LUMO NEXT GENERATION GESAMTREFRESH.

## Verifizierte Ausgangspunkte

- Flutter: `15dd5623ff1ed1152a87f2575af5b612df6fe53f`, Branch `integration/lumo-final-release-20261126`, Version `0.15.18+2101`.
- Godot: `76e9da9c572ddfdb050a7e5f7da3479cf8086515`, Engine-Pin `4.6.3`.
- Baby Lumo: PR #557, Head `ebffaf2efad0c31fa169c7d9a1d784d94dceb131`, Basis `6574b19f92abb4f6421fd3074cec09738dc0974a`. Separater technischer Lauf `46034943452` erfolgreich; kein Beleg für den neuen kombinierten Stand oder eine Geräteabnahme.
- Arbeitsbranches beider Repositories: `refresh/lumo-nextgen-20261129`. Kein Main-Merge.
- `main` ist in beiden Repositories ein älterer Oktoberstand und wird nicht als Entwicklungsbasis verwendet.

## Tatsächlich parallele Zuständigkeiten

1. Hauptassistent: Quellabgleich, Baby-Lumo-Integration (die acht geänderten PR-Dateien), Gesamtkonzept, Build-/Prüfkoordination, Git-Sicherung und Übergabe.
2. Lernwerkstatt: `lib/features/learning/lab/learning_lab_hub.dart`, neue `learning_workshop_catalog.dart` und `learning_workshop_guide_screen.dart` in demselben Ordner, zugehörige Tests und `LEARNING_WORKSHOP.md`.
3. Kart/Spiele: Godot `scripts/games/kart_production_vehicle.gd`, neuer Materialadapter, `assets/shaders/kart_meshy_paint.gdshader`, enge Regression/Renderprobe und `KART_GAMES_PRODUCTION.md`.

Andere aktive Arbeitsverzeichnisse und deren ungesicherte Dateien werden nicht verändert. Schreibtrainer, Journal, Profil-/Belohnungsspeicher und bestehende Lern- und Spielrouten werden bewahrt. Neue fachliche Einstiege verwenden vorhandene Domänenwege. Keine zusätzlichen Dienste oder Zugangsdaten.

## Prüfung und technische Grenzen beim Einstieg

Die lokale Quellkopie ist zunächst auf Textquellen begrenzt. Vorhandene Flutter-Grafiken werden nur nach Git-Blob-Identitätsprüfung wiederverwendet; fehlende Dateien kommen aus dem exakten Quellstand. Das vollständige Asset-Inventar umfasst 677 Dateien mit 87.419.691 Bytes, nicht die gesamte APK.

Der erste breite Checkout scheiterte an vollem Arbeitsplatz. Ausschließlich eigene unvollständige Git-Download-Dateien wurden verworfen; anschließend gelang der begrenzte Checkout. Lokaler Godot ist zunächst 4.7.2 und darf nicht als 4.6.3-Prüfung ausgewiesen werden. Flutter 3.44.9/Dart 3.12.2 ist vorhanden; Paketauflösung und isolierter Testzugang werden gesondert geprüft.

## Nachweisklassen

- **QUELLBELEGT:** aktiver Code und konkrete Aufrufwege gelesen.
- **LOKAL GEPRÜFT:** aufgeführtes Kommando, unverändertes Rohprotokoll und Exitstatus vorhanden.
- **SEPARATER VORBELEG:** früherer Commit/Lauf; keine Übertragung auf neue Bytes.
- **KONZEPT / PRODUKTIONSAUFTRAG:** noch nicht implementiert oder visuell abgenommen.
- **OFFEN:** fehlende Laufzeit-, Android-, Audio-, Grafik- oder physische Geräteprüfung.

Der neue Gesamtstand wird erst nach passenden aktuellen Prüfungen freigegeben. Ein Checkpoint sichert Quellen und ersetzt keine Qualitätsfreigabe.
