# LUMO Lernen: Continuity und lokale APK-Produktion

Stand: 30.11.2026. Dies ist eine Fortsetzung des vorhandenen Produktionssystems,
keine vollständige Projektfreigabe. Aktuelle Remote-Identitäten vor Integration
erneut lesen. Architektur: `docs/architecture/LUMO_CLOUD_APK_BUILD.md`; vorhandener
Produzent: `scripts/build_unified_apk.sh`; ARM64-Vertrag:
`docs/LOCAL_PRODUCTION_SUPPORT_20261130.md`.

## Gemeinsamer aktueller Kontrollpunkt

GitHub `Ullmann27/lumo-lernen` führt den Host; GitLab
`continuum-devicce-ai-group1/lumo-lernen` hat ID88341389. Native Spiele gehören
zum separaten `Ullmann27/lumo-godot` und den erhaltenen GitLab-Projekten88341388
sowie89650561. Keine fremden Projektdateien, Assets, Zugangsdaten oder Schlüssel.

Die gemeinsame Produktionsquelle ist Host
`2f8c667041303768eedf3cf308c98bc511a7101e`, Tree
`c2825b70a8151a597210f31257bacedbb9753edb`, mit nativem Pin
`9616e292c468cea6022351d0eae527248b30d3bf`. Der neue PCK wurde tatsächlich
frisch mit Godot4.6.3 exportiert und gebootet:479.107.220Byte,
SHA256 `4437edc584debcc1b1093d968bdc79a561d632fe0840797ab054ad36aaa9b2db`.
28 Bootprüfungen und die gezielte gepackte Motor-/Stereo-Probe bestanden.
Diese Teilbelege sind keine Geräte- oder doppelte Anbieterabnahme.

Der vorherige e0a3c7e-Vorlauf hat Originalimport, alle5 Original-Lizenzhinweise
und `flutter pub get --enforce-lockfile` nachgewiesen. Der anschließende erneute
Remote-Abgleich zeigte jedoch eine echte Quellinkonsistenz: Beide Bauaufträge
nannten noch2108, einer zusätzlich den alten nativenPin. Der unveränderte
Quellenprüfer scheitert daran. Die bereits veröffentlichte Korrektur8e126427
ändert nur diese zwei JSON-Dateien und ist mit18 bestehenden Regressionen im
neuen gemeinsamen2f8c6670 enthalten. Der alte wartende Vorlauf darf deshalb
nicht fortgesetzt werden. Ein neuer Originalbau muss den korrigierten2f8-Host
binden; dasselbe9616-PCK bleibt unverändert gültig. Noch keine fertige2110APK
und keine auf2f8 ausgeführte Vorstufe behaupten. Die echte ältere2109APK
(738.343.334Byte, SHA256
`3746b88d30ba0607ca48017aff4b63d761fa7660932f23e1550d5f91940669b2`)
enthält noch Host a834dc6d und Godot bd7f66bc. APK-Signatur, Paket/ABI und
eingebettetes PCK wurden daran geprüft; kein Android-Gerätestart ist belegt.

## Ein Mängelregister und eine Integrationsrichtung

Das gemeinsame Mängelregister wird im nativen Repository geführt. Der konkrete
gesicherte Kontrollpunkt ist:
https://github.com/Ullmann27/lumo-godot/blob/7d14d6459d05d7c514405cef756b9ed63e67f896/docs/quality/lumo-defects-20261130.json

Der zugehörige Verfahrensstand:
https://github.com/Ullmann27/lumo-godot/blob/7d14d6459d05d7c514405cef756b9ed63e67f896/docs/CONTINUITY_ZERO_STAND.md

Spätere Änderungen des Registers bewusst übernehmen und referenzieren.
Keine zweite widersprüchliche Fehlerliste führen. Alle24 Fahrzeuge/LODs,
20 Strecken, Original-Vorspann, Garage, World/Bauwelt, Volksschul-Lernwerkstatt
und BabyLumo bleiben Bestandteil des offenen Auftrags. Grafisch abgelehnte
Kandidaten und geometrische Ausgangsbefunde werden erhalten; Grenzwerte werden
nicht zum Erzielen eines PASS reduziert. Journal, Schreibtrainer, Profile,
Spielstände, Belohnungen und Rekorde bleiben integriert.

## Regulärer Git-Transport und private Pakete

`tools/ci/git_transport.py --project-id 88341389` wählt die Hostquelle und das
passende GitLab-Ziel. Der explizite Integrationszweig wird nur per Fast-Forward
übertragen, nachdem alle sichtbaren Ziel-Heads/Tags unabhängig gesichert und
rekonstruiert wurden. `--local-repository` bindet den vorhandenen sauberen lokalen
Commit/Tree und liest beide Remote-Identitäten nach dem Vorgang erneut zurück.
Kein Main-Update, Force-Push, Lösch-/Mirror-Sync oder Überschreiben anderer Arbeit.

`tools/ci/local_first_handoff.py --project host` ist der projektgebundene Einstieg
für private Full-/Incremental-Bundles. Der beigefügte Bridgecode unter
`tools/ci/local_first_bridge/` bleibt unverändert. Shallow-Historie,
versteckte Indexflags, Replace-Refs, Grafts und identitätsüberschreibende
Git-Umgebung dürfen keinen vollständigen Backup-/Paritätsnachweis erzeugen.
Vollbundles werden in einem leeren Bare-Repository wirklich gefetcht und geprüft.
Inkrementelle Pakete benötigen ihren exakten Basiscommit. Ein Import erstellt
nur einen neuen Transferzweig und erhält einen vorhandenen schmutzigen Arbeitsbaum.

LFS-Daten, unversionierte Produktionsassets, Toolchains und Signaturnachweise
separat privat archivieren. Ein Git-Bundle enthält diese nicht automatisch.
Keine Signaturschlüssel ins Repository. Aktueller GitLab-Git-Zugriff ist an
Authentifizierung blockiert; CI-Kontingentfehler sind ein eigener Befund.
Eine dateiweise API-Kopie darf keine identische Commit-ID behaupten.

## Lokale Produktion und Auslieferung

Den installierten und geprüften Flutter-/Dart-/Godot-/Java-/SDK-/NDK-/Gradle-Satz
beibehalten. Keine unnötigen Neuinstallationen oder erneuten Exporte derselben
gebundenen nativen Quelle. Große Prozesse nacheinander und erst nach realer
Ressourcenprüfung starten; RAM-Dateisysteme teilen denselben Arbeitsspeicher.
Eigene reproduzierbare Ausgaben können getrennt liegen, ohne Originalquellen
oder die Buildschritte zu verändern. Fremde Projektressourcen bleiben unberührt.

Beide Commit-/Tree-IDs, Ressourcen und Abhängigkeiten, echtes PCK, echte APK,
SHA256/Bytezahlen, Version/Buildnummer, Paket und Originalzertifikat im vorhandenen
Produktionsmanifest sichern. PCK aus der fertigen APK extrahieren und vergleichen.
Preview-Paket `dev.ullmann.lumo.lumo_lernen.coachpreview` ist kein reguläres
Update. Ein reguläres Update braucht die bestehende autorisierte Signatur und
einen nachgewiesenen Spielstanderhalt. Keine neue Produktionssignatur erstellen.

Ein Download benötigt tatsächliche Erreichbarkeit, Dateigröße und Hashnachweis.
Der bisherige512MiB-Dateiübergabeweg blockierte die738MB-APK; ein vorhandenes
Prüfarchiv oder eine noch unveröffentlichte Downloadseite ist kein funktionierender
APK-Link. Installation, Start und Spielabnahme auf Android sind eigene Gates.

## KI-Zusammenarbeit und unabhängige Anbieter

Jeder Auftrag braucht ID, Projekt, exakten Basiscommit, erlaubte Pfade,
Schnittstellen/Abhängigkeiten, eigenen Zweig, Pflichtprüfungen und Rückgabecommit
oder geprüftes Patch. Vollständige Originalblobs lesen und die rückgelesenen
Änderungen gegen unabhängige Git-Blob-IDs prüfen. Begrenzte Codepakete als
Teilpaket kennzeichnen; keine vollständige Repositorybehauptung.

Claude Code/RemoteControl ist nur mit tatsächlicher lokaler Sitzung und
vorhandener Berechtigung nutzbar. Eine solche Verbindung ist hier nicht
eingerichtet. Das dokumentierte Claude-Cloud-Bundlelimit beträgt100MB; große
LUMO-Quellen nicht mit `CCR_FORCE_BUNDLE=1` erzwingen. Autorisiertes normales Git
oder unterstützte Repositoryanbindung bevorzugen. Offizielle Referenzen:
https://code.claude.com/docs/en/remote-control und
https://code.claude.com/docs/en/claude-code-on-the-web .

GitHub und frisches GitLab bleiben die beiden Pflichtinstanzen. Lokale Builds
und ein möglicher Render-Kandidat ersetzen sie nicht. Render-Accountrest und
kostenverhinderndes Ausgabenlimit sind unbestätigt; keine bezahlten Dienste,
neuen Abos oder kostenpflichtigen APIs starten. Produktfehler, Infrastruktur,
Netzwerk, Authentifizierung und Kapazitätsmangel getrennt belegen.

Die39 lokalen Git-Helperchecks prüfen die Übergabewerkzeuge, keine Spiele.
Die drei vollständigen Schlussdurchgänge – Auftragsvollständigkeit, technische
Integration/Ressourcen/Regression und tatsächliche Grafik/Funktion – sind offen.
Ein Zwischenkandidat darf bereitgestellt werden; kein Nullstand und keine
endgültige Gesamtfreigabe ohne sämtliche verbindlichen Nachweise.
