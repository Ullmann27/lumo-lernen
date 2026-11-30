# LUMO: gemeinsame native Laufzeit und lokale Produktion

## Aktueller Integrationshinweis: Team A

Vor der Fortsetzung den [aktuellen Integrationshinweis](docs/engineering/TEAM_A_CONTINUITY_INTEGRATION_20261130.md) lesen. Er ordnet die historischen Continuity-Statuswerte ein und hält die für diesen Auftrag geltende Produktionsreihenfolge fest. Bestehende Qualitäts- und Veröffentlichungsschranken bleiben erhalten.

Vor Änderungen `AGENTS.md`, `ARCHITEKTUR_INDEX.md`,
`docs/CONTINUITY_ZERO_STAND.md` und das datierte Mängelregister
`docs/quality/lumo-defects-20261130.json` lesen. Remote-Stände vor einer Integration
erneut prüfen; historische Hashes und Tests sind keine aktuelle Gesamtfreigabe.

## Projekt und vorhandene Systeme

`Ullmann27/lumo-godot` liefert die gemeinsame native Laufzeit und das PCK für
den Flutter-Host `Ullmann27/lumo-lernen`. Die Android-Activity, Kanäle, Profile,
Spielstände, Belohnungen, Rekorde, Offline-Inhalte und vorhandenen Spielrouten
erhalten. Hoständerungen gehören in einen ausdrücklichen Hostauftrag und eigenen
Hostzweig. Keine Dateien, Modelle, Zugangsdaten oder Schlüssel anderer Projekte
übernehmen.

Original-Lumo, Baby Lumo, Produktionsmodelle und bestehende Controller weiterverwenden.
Keine geprüften Charaktere durch primitive Ersatzmodelle austauschen. Vor einer
Animation-/Mund-/Sitzänderung die tatsächlich geladene Szene und aktuelle API prüfen.
Journal und Schreibtrainer modular anbinden; keine Nebenbei-Neuschreibung.
Touch-Ziele in der Hostoberfläche bleiben mindestens 48 logische dp groß.

Die frühere Standalone-Dokumentation mit alten PASS-Tabellen, primitiven
Charakterbeschreibungen und Containerpfaden liegt unverändert unter
`docs/history/CLAUDE_pre_continuity_20261130.md`. Sie ist historisches Material,
keine aktuelle Produktions- oder Signieranweisung.

## Gemeinsame Quellen und bestehender Buildweg

GitHub ist die führende veröffentlichte Quelle. Eigene Aufgaben beginnen auf
einem isolierten Zweig von einem gelesenen vollständigen Commit. Kein Main-Update,
Force-Push, Löschen wertvoller Zweige oder Überschreiben paralleler Arbeit.
Kontrollpunkte stehen in `config/lumo-continuity.json`; sie ersetzen nicht das
Zurücklesen aktueller Remote-Refs.

Den bestehenden `tools/cloud/lumo_candidate.py` und im Host den bestehenden
`scripts/build_unified_apk.sh` mit ihren Ressourcen-/Signaturprüfern verwenden.
Ein laufender gültiger Build wird nicht unterbrochen. Der geprüfte Enginepin
dieses Kontrollpunkts ist Godot 4.6.3 stable. Verifizierte Flutter-, Java-,
SDK-/NDK- und Gradle-Installationen wiederverwenden; PATH allein beweist keine
Version. Schwere Prozesse anhand tatsächlicher Platten- und Speicherreserven
koordinieren, einschließlich tmpfs, Importen, Zwischenständen und beiden APK-Kopien.

Jeder Kandidat bindet beide vollständigen Commits und Trees, Ressourcen und
Abhängigkeiten, PCK und APK mit Bytezahl und SHA-256, Paketkennung, Version,
Buildnummer, Signaturzertifikat, Logs und ausgeführte Tests. Das PCK aus der
fertigen APK extrahieren und tatsächlich vergleichen. Ein vorhandenes PCK nur
bei unveränderter vollständiger Quellbindung wiederverwenden. Reguläre Updates
behalten den autorisierten Signaturschlüssel. Keine neue Produktionssignatur
erzeugen. Eine separate Preview-Paketkennung ist kein Update der regulären App.

## Git und Übergaben an andere KIs

`tools/ci/git_transport.py` sichert sichtbare Zielrefs vor einem regulären
Fast-Forward. `--local-repository` prüft zusätzlich den expliziten lokalen Stand
vor und nach dem Vorgang gegen beide Remote-Commits. Native Ziele: 88341388 und
89650561; Hostziel: 88341389. Git-Authentifizierung und CI-Verfügbarkeit getrennt
prüfen. Eine dateiweise API-Kopie ist kein identischer Git-Commit.

`tools/ci/local_first_handoff.py` bindet den beigefügten Git-Bridge-Fallback an
die versionierte LUMO-Projektidentität. Shallow-Historie blockiert einen
Vollbackupanspruch. Auch Git-Alternates oder `--is-shallow-repository=false`
beweisen allein keine unabhängige Historie: Bundle und Voraussetzungen wirklich
prüfen. LFS-Daten, unversionierte Assets, Toolchains und Signaturmaterial bleiben
separate Sicherungsaufgaben. Kein Bundle erlaubt Repository-Löschungen.

Jeder KI-Auftrag braucht ID, Projekt, vollständigen Ausgangscommit, eigenen
Zweig, erlaubte Pfade, Umfang, Schnittstellen, Abhängigkeiten, Pflichtprüfungen
und Rückgabecommit beziehungsweise überprüfbares Patch. Vollständige Blobdaten
verwenden; eine gekürzte Werkzeugausgabe ist keine Quelldatei. Hochgeladene
Blobs gegen unabhängig berechnete Git-Blob-IDs prüfen und den Diff auf entfernte
Funktionen und Ressourcen untersuchen.

Normalen autorisierten Git-Zugriff bevorzugen. Claude Remote Control benötigt
eine echte lokale Claude-Code-Sitzung und passende vorhandene Kontoberechtigung;
beides ist hier nicht als eingerichtet nachgewiesen. Das dokumentierte
Claude-Cloud-Bundlelimit beträgt 100 MB. Große LUMO-Repositories nicht mit
`CCR_FORCE_BUNDLE=1` erzwingen. Unterstützte Repository-Anbindung oder ein klar
begrenztes, vollständig beschriebenes Codepaket verwenden. Keine neuen Abos,
bezahlten API-Aufrufe oder kostenpflichtigen Cloud-Ressourcen.

## Qualitätsgrenzen

Die vorhandenen vollständigen Prüfungen in `ci/dual_native/` und
`ci/dual-platform-policy.json` bleiben verbindlich. Historische Geometriebefunde
und strenge Grenzwerte erhalten. Bestehende Hand-/Fußkontakt-Pässe heben Körper-
oder Schweifdurchdringungen nicht auf. Den grafisch abgelehnten Kupferpfeil nicht
ungeprüft aktivieren. Grafische Qualität anhand tatsächlich gerenderter Ergebnisse
prüfen; Headless-Geometrie allein belegt keine Darstellung.

Produktfehler, Authentifizierung, Netzwerk, Ressourcenmangel und Runner-/Billingfehler
getrennt dokumentieren. Eine lokale APK, ein Renderexport oder ein einzelner
Regressionstest ersetzt weder beide vollständigen Anbieterprüfungen noch die
Android-Geräteabnahme. Jede neue Korrektur verlangt erneute betroffene Prüfungen
des gemeinsamen Stands. Alle drei abschließenden Kontrolldurchgänge bleiben
offen, bis ihre tatsächlichen Nachweise existieren. Kein vorzeitiger Nullstand.
