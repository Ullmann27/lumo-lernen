# CLAUDE.md – Regeln für Lumo Lernen

**Verbindlicher Qualitätsstandard, 30.11.2026:** Vor Änderungen `AGENTS.md`, `docs/DUAL_PLATFORM_RELEASE_STANDARD.md` und den technischen Zusatz `docs/engineering/SOURCE_PROVENANCE_CHECKS.md` lesen. Aktuelle Integrationszweige und fremde Arbeit erhalten. Der Quellen-Vorabcheck ersetzt keine vollständige Produkt- oder APK-Abnahme; historische Branch-, Versions- und Testangaben weiter unten sind kein aktueller Abnahmenachweis.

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

## APK-Produktion und direkte Auslieferung – 30.11.2026

Vor APK-, Download- oder Sicherungsaufgaben den [gemeinsamen Produktions- und
Auslieferungsstandard](docs/APK_PRODUCTION_AND_DELIVERY.md) und das
[konkrete Projektprofil](PROJECT_APK_PROFILE.md) lesen. Der dort dokumentierte
Ablauf gehört zur Projektgrundlage: vorhandenen geeigneten Bauweg und Signierer
verwenden, unveränderte Originalbytes prüfen, den direkten APK-Download vollständig
zurücklesen und Herkunft sowie unabhängige Sicherung nachvollziehbar festhalten.

Bauanbieter, Downloadanbieter, Archivierung und Geräte-/Produktabnahme getrennt
nachweisen. Eine Dateibereitstellung erklärt offene Entwicklungs- oder
Qualitätsaufträge nicht für abgeschlossen. Alle bisherigen Quell-, Ressourcen-,
Daten-, Signatur-, Kosten- und Branchschutzregeln bleiben erhalten. Dieser
Dokumentationszusatz startet keinen Build, ändert keine Kandidatenpins und
bewirkt keinen automatischen Merge oder eine automatische Handyinstallation.
