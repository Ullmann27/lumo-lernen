# Fortsetzung: lokaler Bau und Testtransport bereit

Aktualisiert am 2026-11-30 12:36:21 UTC. Die frühere Abschlussnotiz unten bleibt als historischer Stand erhalten.

- Die Arbeitsumgebung ist wieder verfügbar. Die originale signierte 2109-APK ist unverändert vorhanden: 738343334 Bytes, SHA-256 `3746b88d30ba0607ca48017aff4b63d761fa7660932f23e1550d5f91940669b2`, Host a834 / Native bd7.
- Der nächste gemeinsame Quellstand wurde tatsächlich repariert: [PR572](https://github.com/Ullmann27/lumo-lernen/pull/572) ist in `integration/lumo-portable-apk-20261130` gemergt. Head `2f8c667041303768eedf3cf308c98bc511a7101e`, Tree `c2825b70a8151a597210f31257bacedbb9753edb`. Beide Bauaufträge stimmen jetzt mit der bestehenden Reservierung 2110 und Native9616 überein; die historische2109 bleibt unverändert. Originalfehler und unveränderter Source-Prüfer mit18 bestandenen Regressionen: [Belege](https://github.com/Ullmann27/lumo-lernen/tree/223740d033d06a640f71052c566064a10e3b882c/docs/evidence/build-request-coherence-2110-20261130).
- Die vollständige Sicherungswiederherstellung ist implementiert und anhand beider echter ZIPs vollständig streamend geprüft. Acht kleine Fehler-/Schreibschutzfälle bestanden zusätzlich. [Code und Originalbelege](recovery/README_RECOVERY_2109.md).
- Die Größenanalyse ist gesichert. Eine vollständige verlustfreie Reduktion unter512MiB ist nicht belegt. Die originale738MB-APK wird deshalb unverändert übertragen. [Originalbefunde und genaue Beweisgrenzen](size-audit/REPORT.md).
- Der enge Testtransport ist fertig und unabhängig geprüft: [Anleitung](test-transport/README.md), [Code](test-transport/transport_test_apk.py), [Manifest](test-transport/CHECKPOINT-FILES.json). Code-SHA-256 `e42098e38ea9c0fd2b76cf7308a3e6581ce0e8576b5367ed374aed98d0378da4`;22 gezielte Tests und erneuter echter APK-/PCK-/Signatur-Preflight bestanden. Alle17 gesicherten Dateien wurden exakt aus GitHub zurückgelesen.
- Zu diesem Zeitpunkt wurde **kein Release-/Asset-Schreibzugriff** ausgeführt. Der reguläre GitHub-CLI-Device-Login wurde gestartet und wartet auf die Bestätigung durch den Inhaber. Einmalcodes und Zugangsdaten werden nicht im Repository gespeichert.
- Nach bestätigter Anmeldung mit `Ullmann27` wird der vorbereitete Transport ausdrücklich mit `--upload-test` gestartet. Der Auftrag ist ein separater `lumo-test-0.15.23-2109-local-a834dc6`-Download, kein `coachpreview-build-`-Familienupdate. Jeder Upload wird einzeln protokolliert; vollständiger authentifizierter Byte-Readback vor dem öffentlichen Test-Prerelease und danach vollständiger anonymer HTTPS-Readback bleiben zwingend.
- GitHub verlangt für diesen Zielcommit zusätzlich den OAuth-Scope `workflow`: tatsächlicher Defaultbranch main=`b24474875fe6eb02d4de01030eab9fa4a4aa6007`; der unveränderte APK-Quellstand enthält davon abweichende Workflowdateien. [Offizieller Release-Vertrag](https://docs.github.com/en/rest/releases/releases#create-a-release). Der reguläre CLI-Login erweitert deshalb seine Standardscopes ausschließlich um `workflow`.

**Keine Produktfreigabe:** Die tatsächlichen Android-, Datenübernahme-, Geräte- und vollständigen Providerabnahmen bleiben offen. Weder ein erfolgreicher Bau noch ein Testdownload gelten als deren Ersatz. Main bleibt unverändert.

---

# LUMO 2109 – geprüfte APK und koordinierte Wiederaufnahme

Abschlussnachtrag: 2026-11-30 11:29:49 UTC.

## Ergebnis

Der bestehende gemeinsame Bauweg hat die echte signierte ARM64-Test-APK **0.15.23+2109** erzeugt. Originalprüfung und unabhängige Binärprüfung sind bestanden. **NOT_RELEASE; release_accepted=false.** Ein direkter öffentlicher APK-Download und eine Android-Geräteabnahme sind nicht bestätigt.

2109 ist durch diese konkreten Binärbytes verbraucht. Kein anderer Build darf unter derselben Nummer als identisches Artefakt ausgegeben werden.

## Eindeutige Identität

| Gegenstand | Identität |
| --- | --- |
| APK | `Lumo-Lernen-Neu.apk` |
| Größe | 738343334 Byte |
| APK SHA-256 | `3746b88d30ba0607ca48017aff4b63d761fa7660932f23e1550d5f91940669b2` |
| Paket | `dev.ullmann.lumo.lumo_lernen.coachpreview` |
| Version | `0.15.23+2109` |
| ABI | `arm64-v8a` ausschließlich |
| Android SDK | Minimum 24, Ziel 36 |
| Tatsächlicher Hostcommit | `a834dc6d143f4890c7716a3dfc3185649a8e9687` |
| Tatsächlicher Hosttree | `5b9869f70eb80cd98208ea010d9fbdea1d6e09ec` |
| Eingebetteter Native-Commit | `bd7f66bcf20ebe05fcdadf5e751acaf7a90785cf` |
| Eingebetteter Native-Tree | `878d95dc966481adec9500482b057a6ba2e3e234` |
| PCK SHA-256 aus der APK | `a155e1b96061db709e8ec14d89d1129b23244b7084675eb3e881e311ffed52d4` |
| PCK-Größe | 479104212 Byte |
| Signaturzertifikat SHA-256 | `a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702` |
| Godot | `4.6.3.stable.official.7d41c59c4` |

Der Checkpointzweig mit diesem Dokument ist **nicht** die APK-Quelle. Die APK stammt unverändert aus `a834dc6d143f4890c7716a3dfc3185649a8e9687`.

## Tatsächlich abgeschlossene Schritte

- Der gemeinsame native Produzent erzeugte aus bd7 nach frischem Import und Export ein neues PCK und führte den minimalen Headless-Boot erfolgreich aus. Originalquellen, Engine, Protokolle, Inventar, PCK und Sidecar wurden vor Übernahme vollständig gebunden.
- Der vorhandene Hostbauer `scripts/build_unified_apk.sh` lief mit ARM64-Auswahl und strengem `--native-candidate`-Import. Er endete am 30.11.2026 um 10:42:55 UTC mit Exitcode0. Kein alternativer APK-Bauer wurde eingeführt.
- Die Originalprüfung und eine zweite unabhängige Ausführung von `verify_unified_apk.py` prüften Paket, Version, ABI, Signatur, Ressourcen, ELF-Ausrichtung und Native-Pin. Die zweite Ausführung endete am 30.11.2026 um 10:51:04 UTC mit Exitcode0 und leerem stderr.
- Das PCK und der Sidecar wurden direkt aus der fertigen APK gestreamt und gehasht. Original-APK, Flutter-Bauausgabe und Prüfsummenliste stimmen überein. Diese Prüfung behauptet keine installierte Android-Laufzeit.
- Der vollständige ursprüngliche Reparatur-Guard bestand nach der schmalen Korrektur des Legacy-Debug-Workflows. Seine bestehenden Prüfungen wurden nicht abgeschwächt.

Originalnachweise: [final-apk-2109/SUMMARY.json](final-apk-2109/SUMMARY.json), [final-build/MANIFEST.json](final-build/MANIFEST.json), [build-handoff](build-handoff), [full-unit-validation](full-unit-validation), [flutter-suite](flutter-suite).

## Prüfumfang und offene Grenzen

Die 143 fokussierten Prüfungen liefen auf dem übernommenen Ausgangsstand b58. Die vollständigen Node-/Python-/Android-QA-Gruppen enthalten 2870 erfolgreiche und drei verbleibende umgebungsbedingte Fehler; AF_UNIX-Sockets werden von dieser Laufzeit mit errno1 verweigert. Die ursprünglichen Einzel- und Wiederholungsprotokolle bleiben erhalten.

Der Flutter-Gesamtlauf meldete 4271 erfolgreiche, 193 ausgelassene und einen fehlgeschlagenen Fall. Der Fehler betraf die im sparsamen Checkout fehlende originale QA-CSV. Nach Wiederherstellung genau dieser versionierten Originaldatei bestand die vollständige betreffende Testdatei mit8/8. Der gesamte Flutterlauf wurde danach nicht erneut vollständig ausgeführt. Die193 ausgelassenen Capture-Fälle bleiben unausgeführt; sie sind keine bestandene Sichtprüfung.

Die zusätzliche tatsächliche Ausführung von `verify_test_apk_candidate.py arm64-package` schlug fehl: `Test-APK request version differs from pubspec.yaml`. Das alte Requestmanifest verlangt2108. Der Status bleibt **BLOCKED_STALE_REQUEST**. Weder Manifest noch Gate wurden für einen nachträglichen PASS umgeschrieben.

Offen bleiben die vollständige native Flotten-/Darstellungs-/Geometrieabnahme, beide vollständigen gleichrevisionierten Provider-Abnahmen sowie Android-Installation, Start, Spiel-/Lerntour, Offline-Verhalten, Upgrade und Erhalt vorhandener Kinderdaten. Kein Gerät, keine AVD und kein KVM standen für diese Prüfung bereit. Es gibt keine bestätigte60-FPS-, Fold7-, Thermik- oder Audioqualitätsaussage. Es wurde keine x86-APK fertiggestellt.

## Konkreter Bereitstellungsblocker

Der vorgeschriebene vollständige Dateiupload-Helfer wurde für die Original-APK zweimal ausgeführt. Beim zweiten Aufruf wurde die vorhandene Fehlerantwort passiv erhalten, ohne Helfer, Anfragen oder Fehlerbehandlung zu verändern. Sie bestätigt **FILE_TOO_LARGE** für738343334Byte bei maximal536870912Byte. Es gibt dafür keine erfolgreiche Speicherung und keine `library_file_id`. Siehe [delivery/LIBRARY-APK-LIMIT.json](delivery/LIBRARY-APK-LIMIT.json).

Der verfügbare GitHub-Anschluss bietet keinen Release-Asset-Upload. `gh auth status` meldete keine Anmeldung. Der Browser öffnete beim Releaseformular die normale GitHub-Anmeldeseite; es wurde keine Anmeldung, kein Release und kein Upload ausgeführt.

Die native Regel erlaubt einen ausdrücklich beauftragten, korrekt gekennzeichneten Testdownload über vorhandenen autorisierten HTTPS-Speicher. Der Host-Publisher verlangt weiter seine ursprünglichen Dual-Provider-/Android-/Native-/Veröffentlichungsnachweise. `NOT_RELEASE` ist kein Ersatz für diese Gates und kein bestätigter öffentlicher Download.

Die beiden verlustfreien Wiederherstellungsteile sind erfolgreich als private Dateien gespeichert. Nach dem Laufzeitausfall wurden beide kanonischen Metadateneinträge erneut gelesen: Teil1 mit402655545Byte, Teil2 mit335692511Byte, jeweils Version0. Beide enthalten zusammen bytegenau die Original-APK; die tatsächlich ausgeführte Streaming-/CRC-Prüfung ist erhalten. Sie ersetzen den angeforderten einzelnen direkten APK-Link nicht. Einzelheiten: [delivery/RECOVERY-STATUS.json](delivery/RECOVERY-STATUS.json) und [delivery-backup/CHUNKED-BACKUP-VERIFICATION.json](delivery-backup/CHUNKED-BACKUP-VERIFICATION.json).

Auch der einmalige Upload der vollständigen APK in den vorhandenen privaten Google-Drive-Ordner wurde vor der Übertragung wegen derselben536870912-Byte-Grenze abgelehnt. Es wurde dort keine APK erstellt. Siehe [delivery/DRIVE-APK-LIMIT.json](delivery/DRIVE-APK-LIMIT.json).

Die genaue Zuordnung der beiden privaten Dateien ist in Heinz’ Gespräch durch die bestätigten Library-Links erhalten. Zur Wiederaufnahme die exakt benannten ZIPs und Größen aus RECOVERY-STATUS auflösen, beide Archive prüfen und ihre Rohteile in Reihenfolge zusammenführen. Ein zusätzlich geplantes CLI-Wiederherstellungsskript wurde vor dem Ausfall nicht mehr geschrieben oder ausgeführt; dafür wird kein Testpass behauptet.

## Zusammenarbeit mit dem vorherigen Chat

Der laufende gemeinsame Integrationszweig übernahm PR569 am30.11.2026 um11:06:09UTC. Sein neuer gelesener Stand ist `e0a3c7eef5b9fbce1eb2f8f9be7495bb50708d13` in PR567, Version2110, Native-Pin `9616e292c468cea6022351d0eae527248b30d3bf`. Dies ist ein späterer Kandidat und keine neue Identität der vorhandenen2109-APK.

Sein Versionsregister enthält bereits exakt die tatsächliche2109-APK mit `binary_exists=true` und `release_accepted=false`. Der unabhängige Metadatenfolgecommit `9f252382c6bd9c3edeff24aa732f6cd841df5ffd` bleibt als Beleg erhalten; der dadurch redundant gewordene PR570 wurde nach Inhaltsvergleich ohne Merge geschlossen. Keine konkurrierende Änderung des gemeinsamen Registers und kein Main-Merge durch diese Abschlussarbeit.

Der gemeinsame native Arbeitsordner `/workspace/scratch/a419059a55eb/lumo-native-current` wurde inzwischen auf9616 weitergeführt. Er darf bei einer Wiederaufnahme **nicht** als unveränderter bd7-Checkout vorausgesetzt werden. Jeder aktuelle Quellstand muss vor Benutzung frisch geprüft werden.

## Fortsetzung ohne Doppelarbeit

1. Zuerst PR567, seine exakten aktuellen Host-/Native-Pins, das Versionsregister, laufende Arbeiten und die zugehörigen Originalbelege lesen. Keinen zweiten2110-Bau parallel starten, solange der dortige Produzent arbeitet.
2. Die abgeschlossene2109-APK als unveränderliches Original mit obiger SHA erhalten. Bei Wiederherstellung aus einer Sicherung entpackte APK und Signatur erneut prüfen; für dieselben Bytes ist kein erneuter Build nötig.
3. Die offenen Android-/Upgrade-/Geräteprüfungen in einer tatsächlich verfügbaren autorisierten Umgebung ausführen. Bestehende Kinderdaten und Signieridentität erhalten. Keine Kosten ohne Freigabe.
4. Den ausdrücklich vorgesehenen Testdownload nur über einen verfügbaren autorisierten Artefaktweg bereitstellen und echte Downloadbytes gegen obige SHA prüfen. Für einen regulären Release die bestehenden vollständigen Gates ausführen; keinen Fake-PASS, keine alte2110/2108-Provenienz auf2109 übertragen.
5. Jede neue Produktänderung an ihren eigenen tatsächlichen Quellcommit und neuen Prüfbeleg binden. Main, historische Artefakte und fremde Arbeitsstände erhalten.

## Beim Laufzeitausfall gesicherter Stand

Die Ausführungsumgebung meldete vor Abschluss `exec-server transport disconnected` und anschließend `unavailable`. Die folgenden lokalen Pfade sind historische Arbeitsorte und derzeit nicht als erreichbar bestätigt. Quell-/Prüfbelege sind über GitHub und sämtliche APK-Bytes über die beiden bestätigten privaten Sicherungsdateien erhalten. Nach dem Ausfall erfolgte keine neue lokale Prüfung.

Eigener Host: `/workspace/library-files/lumo-production-a5882150/host`.
Original-APK: `/workspace/library-files/lumo-production-a5882150/host/dist/Lumo-Lernen-Neu.apk`.
Verifizierter Kandidat: `/workspace/library-files/lumo-production-a5882150/native-candidate-bd7f66-verified`.

Die Toolchain-/Ressourcenbelege stehen unter `toolchain/` und `final-build/`. Flutter benötigt in dieser Umgebung `BOT=true`, damit sein Metadatenabruf den Bau nicht blockiert. Das gespeicherte Hilfsprogramm `run_with_current_java_network.py` setzt die aktuellen bereitgestellten Java-/Gradle-Proxyoptionen, behält TLS-Prüfung bei und ersetzt nur veraltete entsprechende JVM-Optionen. Keine Zugangsdaten stehen in diesem Handoff.

Der eigene native Checkout ist derzeit sparse; die Gitobjekte von bd7 sind erhalten. Vor einer erneuten vollständigen Materialisierung Platz prüfen. Die alte190-Sekunden-Importprüfung und die bereits gebaute APK dürfen nicht als Ausführung auf einem neueren Native-Pin ausgegeben werden.
