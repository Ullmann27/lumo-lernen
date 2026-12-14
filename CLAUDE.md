# CLAUDE.md – Regeln für Lumo Lernen

Aktueller Vorranghinweis: [Continuity-Integration und offene Release-Gates](docs/release/2026-11-30/team-a/CONTINUITY_INTEGRATION.md).
Die historischen Standangaben sind keine neue Produktfreigabe. Für den aktiven
Masterauftrag ist Render bevorzugt; bei technischem Blocker wird der bereits
nachgewiesene Alternativweg verwendet. Laufende gültige Builds und sämtliche
Quell-, Signatur-, Main-, Kosten- und Qualitätsgrenzen bleiben erhalten.

## Verbindliche Continuity-Fortsetzung

Zusätzlich `docs/CONTINUITY_ZERO_STAND.md` und `config/lumo-continuity.json` lesen.
Die gebundenen Quell-/Artefaktnachweise haben Vorrang vor historischen Versions-
oder Containerangaben. Den ursprünglichen lokalen APK-Bauer und laufende gültige
Builds weiterverwenden; keinen konkurrierenden Produktionsweg einführen. Native
Änderungen bleiben im zugehörigen `Ullmann27/lumo-godot`.

Projektgebundener Fallback: `tools/ci/local_first_handoff.py --project host`.
Regulärer GitLab-Transport: `tools/ci/git_transport.py --project-id 88341389`.
Dateikopien per API sind kein identischer Git-Commit. Vollständige Originalblobs
lesen und über unabhängig berechnete Blob-IDs zurückprüfen.

KI-Arbeitspakete erhalten ID, Projekt, exakten Ausgangscommit, erlaubte Pfade,
eigenen Zweig, Abhängigkeiten, Pflichtprüfungen und Rückgabecommit/Patch. Normalen
autorisierten Git-Zugriff bevorzugen. Claude Code/Remote Control braucht eine
tatsächlich vorhandene Sitzung und Berechtigung; diese Dokumentation richtet
keine Verbindung ein. Das dokumentierte Claude-Cloud-Bundlelimit beträgt 100 MB;
große LUMO-Repositories nicht mit `CCR_FORCE_BUNDLE=1` erzwingen. Keine bezahlten
APIs, Abos oder Server. Original-Lumo-/Baby-Lumo-Ressourcen, Journal, Schreibtrainer,
Profile und Spielstände erhalten. Keine vorzeitige Nullstand-Freigabe.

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

## APK-Produktion und Auslieferung: verbindlicher Zusatz vom 30.11.2026

Vor jedem APK-, Build-, Download- oder Sicherungsauftrag den [gemeinsamen Produktions- und Auslieferungsstandard](docs/APK_PRODUCTION_AND_DELIVERY.md) und das [Projektprofil](PROJECT_APK_PROFILE.md) lesen. Den vorhandenen funktionierenden Bauweg, geprüfte Original-APKs und bestehende Signierer übernehmen. Bauanbieter und Downloadanbieter getrennt nachweisen; vor einem Downloadlink die vollständigen APK-Bytes zurücklesen und ihre SHA-256 prüfen.

Historische Branch-, Versions- und Testangaben in älteren Abschnitten sind kein aktueller Produktnachweis. Aktiven Quellstand und vorhandene Kandidaten zuerst anhand des Projektprofils und der tatsächlichen Repository-Köpfe prüfen. Bestehende Qualitäts-, Zugriffs- und Branchschutzregeln bleiben erhalten. Diese Dokumentation startet keinen Build und ersetzt weder Geräteabnahme noch offene Entwicklungsaufträge.

Bei einem neuen Projekt diesen Standard, ein eigenes Projektprofil und einen Verweis aus der dortigen `AGENTS.md` übernehmen. Keine Zugangstokens oder privaten Download-URLs in diese öffentlichen Projektdateien schreiben.
