# CLAUDE.md – Regeln für Lumo Lernen

Zuerst `OPUS_NEXT.md` lesen: aktuelle Übergabe und Heinz' direkter Auftrag an Opus 5.5.
Danach `docs/OPUS_ENTWICKLUNGSAUFTRAG.md` vollständig lesen und an diesem Auftrag
weiterarbeiten. `CODEX_START.md` enthält die Code-Landkarte und ältere Grundlagen.

## Ziel
Die App sieht genau aus wie Heinz' Bilder in `docs/design_targets/2026-10-04/`
(Vorgabe: `docs/DESIGN_ZIEL_2026-10-04.md`) und lebt: animierte Leisten, atmender Fuchs,
Begrüßung beim Start. Alle Lern- und Spielfunktionen bleiben erhalten.

## Regeln
1. Build muss grün sein: `flutter analyze` ohne Fehler, `flutter test` ohne Fehlschläge.
   Ist er rot, zuerst den ersten Fehler beheben, keine neuen Features.
2. Kleine Commits, eine Sache pro Commit.
3. Keine neuen Pakete in `pubspec.yaml` ohne Grund; keine Imports auf nicht aktive Pakete.
4. Bilder als Dateien unter `assets/`, nie als Base64 im Code. Neue Asset-Ordner in `pubspec.yaml` eintragen.
5. Echte Daten anzeigen (Sterne, XP, Level, Fortschritt), keine Beispielzahlen aus den Bildern.
6. Kein Force-Push, kein Merge nach `main`, kein Release ohne Heinz.
7. Nur Erfolge melden, die tatsächlich geprüft sind.
8. Toten Code nicht wieder einführen: Jede Datei in `lib/` muss von `lib/main.dart` aus erreichbar sein.

## APK-Produktion und Auslieferung: verbindlicher Zusatz vom 30.11.2026

Vor jedem APK-, Build-, Download- oder Sicherungsauftrag den [gemeinsamen Produktions- und Auslieferungsstandard](docs/APK_PRODUCTION_AND_DELIVERY.md) und das [Projektprofil](PROJECT_APK_PROFILE.md) lesen. Den vorhandenen funktionierenden Bauweg, geprüfte Original-APKs und bestehende Signierer übernehmen. Bauanbieter und Downloadanbieter getrennt nachweisen; vor einem Downloadlink die vollständigen APK-Bytes zurücklesen und ihre SHA-256 prüfen.

Historische Branch-, Versions- und Testangaben in älteren Abschnitten sind kein aktueller Produktnachweis. Aktiven Quellstand und vorhandene Kandidaten zuerst anhand des Projektprofils und der tatsächlichen Repository-Köpfe prüfen. Bestehende Qualitäts-, Zugriffs- und Branchschutzregeln bleiben erhalten. Diese Dokumentation startet keinen Build und ersetzt weder Geräteabnahme noch offene Entwicklungsaufträge.

Bei einem neuen Projekt diesen Standard, ein eigenes Projektprofil und einen Verweis aus der dortigen `AGENTS.md` übernehmen. Keine Zugangstokens oder privaten Download-URLs in diese öffentlichen Projektdateien schreiben.
