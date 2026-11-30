# Hinweise für Entwicklungsagenten

Dieser Einstieg ergänzt die projektbezogenen Regeln. Vor Produktarbeit den tatsächlichen aktiven Quellzweig über [PROJECT_APK_PROFILE.md](PROJECT_APK_PROFILE.md) ermitteln und dessen vollständige Anweisungen lesen. Der historische Hauptzweig wird durch die Aufnahme dieser Dokumentation nicht zum aktuellen Produktstand.

## APK-Produktion und Auslieferung: verbindlicher Zusatz vom 30.11.2026

Vor jedem APK-, Build-, Download- oder Sicherungsauftrag den [gemeinsamen Produktions- und Auslieferungsstandard](docs/APK_PRODUCTION_AND_DELIVERY.md) und das [Projektprofil](PROJECT_APK_PROFILE.md) lesen. Den vorhandenen funktionierenden Bauweg, geprüfte Original-APKs und bestehende Signierer übernehmen. Bauanbieter und Downloadanbieter getrennt nachweisen; vor einem Downloadlink die vollständigen APK-Bytes zurücklesen und ihre SHA-256 prüfen.

Historische Branch-, Versions- und Testangaben in älteren Abschnitten sind kein aktueller Produktnachweis. Aktiven Quellstand und vorhandene Kandidaten zuerst anhand des Projektprofils und der tatsächlichen Repository-Köpfe prüfen. Bestehende Qualitäts-, Zugriffs- und Branchschutzregeln bleiben erhalten. Diese Dokumentation startet keinen Build und ersetzt weder Geräteabnahme noch offene Entwicklungsaufträge.

Bei einem neuen Projekt diesen Standard, ein eigenes Projektprofil und einen Verweis aus der dortigen `AGENTS.md` übernehmen. Keine Zugangstokens oder privaten Download-URLs in diese öffentlichen Projektdateien schreiben.
