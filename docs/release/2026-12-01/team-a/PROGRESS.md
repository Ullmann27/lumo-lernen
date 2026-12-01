# LUMO – Fortsetzung am 1. Dezember 2026

Der Masterauftrag bleibt offen. Dieser Stand enthält keine neue APK/AAB und
keine Android-, Store- oder Gesamtfreigabe. Die ursprünglichen Belege vom
30. November bleiben unverändert unter `docs/release/2026-11-30/team-a/`.

## Wiederhergestellte Ausgangsstände

- Host: `db79c3cf59948b67bc01a1499dad1b49f079ba91`, Tree
  `67b996f26c2cdc8d412978c0a320f9b33674beb5`.
- Native: `a21a8b3013bd5b114dc1bf81823d93bb8013fd1a`, Tree
  `160d98d121087a8d193ca628890f404bc6d27fb4`.
- Produktbytes von Lernen, Nachhilfe und Spielen bleiben auf dem integrierten
  Hoststand erhalten. Der Hostpin ist weiterhin `9616e292…`; er wird erst nach
  einem vollständig geprüften neuen nativen Kandidaten geändert.
- Flutter 3.44.9/Dart 3.12.2 wurden wiederverwendet. Der ursprüngliche
  `flutter pub get --enforce-lockfile` bestand nach 293,584 Sekunden mit Exit 0.
  `pubspec.yaml` und `pubspec.lock` blieben bytegleich. Alle 99 hosted Pakete
  wurden anschließend unabhängig gegen Namen, Version und Lockfilehash geprüft.
- Die originale Godot-4.6.3-Engine wurde aus dem gesicherten Werkzeugarchiv
  wiederhergestellt und über ihre ursprüngliche SHA-256 bestätigt.

## Tatsächlicher gemeinsamer Flutterlauf und Reparaturen

Die unveränderte Auswahl von 44 Dateien lief erstmals vollständig durch:
321 sichtbare Fälle bestanden, sieben schlugen fehl, keiner wurde übersprungen.
Exit 1, finales `done.success=false`, 101,206 Sekunden, 1.929 gebundene
Quell-/Assetdateien unverändert. Kein Compiler-Signal und kein Ressourcenabbruch.
Dies ist ausdrücklich kein bestandener Gesamtlauf.

Die sieben Fehler haben drei bestätigte Testharness-Ursachen:

1. Der neue Einstellungsfall ließ den `Scaffold` weg, den die echte App-Shell
   bereitstellt. Der Test verwendet jetzt dieselbe Material-Einbettung.
2. Der Hub-Test prüfte die Unterrichtsroute während ihres ersten Offstage-
   Layoutframes. Die unveränderte Reproduktion scheiterte erneut. Eine reine
   Beobachtung zeigte eine vorhandene Unterrichtsroute und null sichtbare
   Treffer. Ein zusätzlicher Frame macht den bestehenden Sichtbarkeitstest
   korrekt; der Finder und alle Profil-/Rückgabebedingungen bleiben streng.
3. Fünf Nachhilfe-Transportfälle erwarteten `/chat`, obwohl der originale
   Client mit `replace(query: '')` exakt `/chat?` erzeugt. Der lokale Fake
   erwartet jetzt diese originale URI. Externe KI bleibt gesperrt.

Nach diesen drei Korrekturen bestanden die 17 betroffenen Fälle gemeinsam:
Exit 0, finales `done.success=true`, null Fehler, null Skips, 11,960 Sekunden.
Anschließend wurde für die Policy-Ansichten zusätzlich das echte
`LumoAppTheme.light()` eingebunden: Die vorherige Standard-Testschrift zeigte
in einigen Texten Ahem-Blöcke. Der folgende eingefrorene 44-Dateien-Lauf muss
auch diese Darstellungseinbettung erneut prüfen. Kein Produktionscode und
keine Testassertion wurden für diese Korrekturen abgeschwächt.

## Vorhandenen Render-Adapter integriert

Die genau vier zusätzlichen Dateien aus
`fc388af9b6cb7d8cf8ec34ff43b73b14639155c2` wurden geprüft übernommen.
Der gemeinsame Ausgang `223740d033d06a640f71052c566064a10e3b882c` unterscheidet
sich vom Originaladapter nur in diesen vier Dateien. Der Originalcommit wird
als zweiter Elternteil erhalten; Main und der aktive Renderzweig bleiben
unverändert.

Wrapper und Blueprint sind bytegleich zum Original. Der vorhandene Publisher
bindet den Downloadnamen jetzt zusätzlich an Version, Buildnummer, Commitpräfix
und vollständigen APK-SHA-256. Die fünf ursprünglichen und vier zusätzlichen
Prüfungen bestehen; Bash-Syntaxprüfung ebenfalls. Diese synthetischen
Publisher-Prüfungen sind keine APK- oder Signaturprüfung.

## Weiterhin konkrete Ausführungsgates

Der vollständige native Quellbaum umfasst 1.327.374.622 Bytes. Sein originaler
Produzent prüft alle echten Eingangsdateien und erzeugt einen zweiten, frischen
Arbeitsstand. Originalressourcen und Vollständigkeitsgates bleiben erhalten;
fehlende Gitblobs werden begrenzt ergänzt und vorhandene Pools nur gelesen.
Große Imports und Compiler laufen nacheinander. Git-Alternates sind keine
eigenständige vollständige Quellsicherung.

Render baut noch den alten Infrastrukturstand. Die November-Quota-Fehler sind
belegt; ein verfügbares Dezemberkontingent ist bisher nicht bestätigt. Der
Lieferdienst antwortet mit `ready:false`. Keine neue Bereitstellung gestartet.
Die vorgesehenen Play-Signierungswerte sind lokal nicht angebunden. Ein
vorhandener Familienschlüssel ist bestätigt und bleibt ein Testschlüssel.
Kein verbundenes Androidgerät, installiertes AVD oder angemeldetes Storekonto
wurde festgestellt. GitLab kennt die oben genannten exakten neuen Commit-IDs
noch nicht; der direkte Gittransport scheitert an fehlender Anmeldung.

Die neue Version ist noch nicht reserviert. Der geprüfte aktuelle Umfang von
914 GitHub-Branchrefs, aktiven PR-Versionen und letzten Läufen ergab keine
Version über 2110. Vor einem echten neuen Build wird dies erneut abgeglichen.

## Belege

`evidence/FIRST_RUN_ARCHIVE.json` bindet das verlustfrei zurückgeprüfte Archiv
der ursprünglichen Lauf-, Ressourcen-, Quellhash- und Diagnosebelege. Der
erste fehlgeschlagene Lauf bleibt vollständig als solcher erhalten. Die
ausgeschlossenen PNGs werden nicht als Android-Storeaufnahmen dargestellt.
Weitere unabhängige Werkzeug-/Produktionsbelege sind getrennt archiviert.

## Nachgewiesene Fortsetzung bis 05:05 UTC

Die ursprüngliche 44-Dateien-Auswahl bestand auf `60a511ee…` vollständig:
328 sichtbare Fälle, null Fehler, null Skips, Exit 0 und finales
`done.success=true`, 80,657 Sekunden. Alle 1.929 gebundenen Dateien blieben
unverändert. Die sieben gesicherten Bilder sind Flutter-Hostdarstellungen,
keine Android- oder Storeaufnahmen.

Anschließend wurde der originale vollständige Einstieg
`bash scripts/portable-android.sh tests` tatsächlich ausgeführt. Er endete nach
311,701 Sekunden mit Exit 1; alle 10.009 Quelldateien blieben unverändert.
Pub-Auflösung und 35 Proxytests bestanden. Die Pythonstufe führte 1.389 Fälle
aus, meldete einen Fehlerfall, zehn Ausführungsfehler und drei Skips und stoppte
den vollständigen Einstieg korrekt vor den nachfolgenden Prüfungen.

Neun Ausführungsfehler betrafen den zu langen temporären Unix-Socketpfad des
äußeren Laufbeobachters. Mit einem privaten kürzeren Pfad bestanden zwölf der
15 unveränderten Console-Fälle; drei scheitern jetzt am tatsächlichen
`PermissionError: Operation not permitted` bereits beim Anlegen eines
AF_UNIX-Sockets. Es wurden weder Prüfungen übersprungen noch Quellcode oder
Assertions dafür abgeschwächt. Die Ursache ist eine konkrete Laufzeitgrenze,
keine nachgewiesene bestandene Console-Abnahme.

Die zwei JSON/JVM-Fehler wurden auf die fehlende explizite Bindung des
vorhandenen Original-JARs zurückgeführt. Mit dessen geprüfter SHA-256 bestanden
die vier ursprünglichen Fälle in 11,575 Sekunden, einschließlich echter
Android-36-API-Kompilierung und 50 beziehungsweise 81 synthetischen
JVM-Grenzprüfungen. Das belegt keine Mikrofon- oder Wiedergabelaufzeit auf
Android. Die drei vollständigen Suite-Skips sind noch gesondert zu schließen.

### Neue Produktänderungen dieses Checkpoints

- Eine lokale, verständliche Datenseite ist vor der Profilanlage und aus den
  Einstellungen erreichbar. Sie beschreibt lokale Lernstände, die feste
  KI-Sperre, gerätelokale Spracheingabe, mögliche ML-Kit-Diagnosedaten,
  bewusste Exporte sowie die Grenzen eines lokalen Resets. Sie öffnet keine
  Webseite und fordert keine Berechtigung an. Fehlende öffentliche Betreiber-
  und Kontaktdaten werden nicht erfunden; eine vollständige öffentliche
  Datenschutzerklärung bleibt eine Veröffentlichungsvoraussetzung.
- Die Lern-App sperrt Kart-Internet- und LAN-Verbindungen unveränderlich,
  unabhängig von alten gespeicherten Freigaben. Der Startvertrag übergibt
  weder aktive Serveradresse noch Profilnamen. Einstellungen und Spielstände
  bleiben gespeichert. Die UI zeigt die tatsächliche Sperre.
- Die passende native Sperre und neutrale Exportnamen für alte Geisterrennen
  werden getrennt ergänzt. Der Hostpatch allein ist keine vollständige
  Netzwerk- oder Spielefreigabe.

Alle fünf betroffenen Flutterdateien bestanden gemeinsam: 37 Fälle, null
Fehler und Skips, Exit 0, finales `done.success=true`, 9,954 Sekunden. Die
Datenseite wurde außerdem bei 320×640 mit zweifacher Schriftgröße sowie bei
360×800 und 840×1100 geprüft; die gesicherten Bilder zeigen Host-Widgetläufe.
Alle 1.467 gebundenen Quelldateien blieben während dieser Prüfungen unverändert.
Zwei getrennte lesende Gegenprüfungen fanden keinen zusätzlichen konkreten
Host-Policyfehler; sie ersetzen keine Ausführung der finalen APK.

### Native Produktion und Werkzeuge

Der originale vollständige a21-Produzent mit unveränderter Godot-4.6.3-Engine
erzeugte tatsächlich eine PCK mit 479.120.216 Bytes und SHA-256
`931ad8149f1f3ff1fc3d20970999726588dddd65bc4dd3b03e3895b045643dea`.
Alle 28 PCK-Bootprüfungen bestanden; Quell- und Ressourcenbindung wurden
bestätigt. Datei und Metadaten wurden gesichert und vollständig unabhängig
zurückgeladen und gehasht. Die 49 geforderten Providerprüfungen sind damit
ausdrücklich noch nicht erfüllt. Nach den geplanten nativen Änderungen muss
der echte Produzent einen neuen gebundenen Kandidaten erzeugen.

Die lokale native Gesamtsuite fand außerdem zwei veraltete statische
Prüfhelfer-Pins und einen mit Signal 9 beendeten Kart-Test. Der unveränderte
isolierte Kart-Test bestand anschließend in 22,651 Sekunden innerhalb seines
originalen 120-Sekunden-Limits. Sein tatsächlicher RSS-Bedarf lag bei ungefähr
2,2 GiB. Die Ursache des früheren Signals ist nicht bewiesen; die gesamte
native Suite ist dadurch nicht nachträglich bestanden.

Android SDK 34 und 35 sowie CMake 3.22.1 wurden über das originale sdkmanager
ergänzt. SDK 36, NDK 28.2, Gradle 9.1 und das genaue Godot-AAR waren bereits
vorhanden. Bestehende Lizenzdateien wurden unverändert wiederverwendet.
Eine Xvfb-Grafikprüfung konnte noch keine nutzbare Anzeige öffnen.

`evidence/HOST_PRIVACY_KART_ARCHIVE.json` bindet 36 verlustfrei zurückgeprüfte
Dateien mit Originalprotokollen, Quelldigests, tatsächlichen Fehlern,
Korrekturbelegen, Gegenprüfungen und Hostdarstellungen. Das Archiv und die
vorherigen Fehllaufarchive behalten ihre historischen Quellbezüge.

Als Nächstes: die nach dem fehlgeschlagenen Originaleinstieg noch nicht
ausgeführten Android-QA-, Inhalts-, Repair-Guard-, Analyse- und vollständigen
Flutterprüfungen einzeln unter unveränderten Bedingungen ausführen; den
gesonderten Samsungkanal und die nativen Korrekturen integrieren; danach
neuen Pin und Version festlegen und die tatsächlichen Paketbauer ausführen.
Der Originalgesamteinstieg bleibt bis zum echten erfolgreichen Durchlauf
offen. Die drei abschließenden Gesamtabnahmen sind weiterhin nicht begonnen.

## Vollständige Hostsammlung und Samsungkanal – 05:25 UTC

Auf dem sauberen Hostcommit `f09e9b3874c9409670cba4f9aaa59764d87237ae`
wurden die noch offenen Originalstufen einzeln ohne Änderungen an ihren
Argumenten ausgeführt. Alle 10.014 gebundenen Quelldateien blieben gleich.

- Android-QA-Helfer: 1.528 Tests bestanden, null Fehler und Skips.
- Inhaltsaudit: 43.691 erzeugte beziehungsweise angeleitete Aufgaben sowie
  31 geführte Antwortschritte bestanden die vorhandenen Richtigkeits-,
  Auswahl-, Zahlenbereichs- und Rechenwegprüfungen.
- Originaler Repair-Guard: Exit 0. Die getrennte Flutter-Analyse meldete
  null Fehler, sieben Warnungen und 323 Hinweise. Historische Belegdateien
  werden nicht verändert, um deren Diagnosewarnungen zu verstecken.
- Die vollständige Flutter-Sammlung bestand mit 4.364 Fällen, null Fehlern
  und 193 standardmäßig ausgeschalteten optionalen Bildaufnahmen. Exit 0,
  592,606 Sekunden. Skips gelten nicht als bestanden. Sechs tatsächlich
  erzeugte Hostbilder wurden unverändert gesichert; es sind keine
  Android-Storeaufnahmen. Die restlichen Bildgeneratoren werden gesondert
  mit ihren originalen Umgebungsoptionen ausgeführt.

Der zuvor fehlgeschlagene vollständige Portable-Einstieg wird durch diese
Einzelergebnisse nicht nachträglich als bestanden geführt. Die drei echten
AF_UNIX-Berechtigungsfehler bleiben bis zur Ausführung in einer geeigneten
Umgebung offen. Die drei früher fehlenden Original-Testabhängigkeiten sind
inzwischen vorhanden; ihre vollständige Python-Gesamtwiederholung steht aus.

### Getrennter Samsungkanal

Der bestehende AAB-Bauer und seine strengen Prüfer unterstützen jetzt einen
expliziten Samsungkanal mit eigenen externen `LUMO_SAMSUNG_*`-Signierwerten.
Play bleibt unveränderter Standard. Weder der andere Store noch der öffentliche
Familienschlüssel dienen als Ersatz. Paketkennung, native Metadaten,
Installationsberechtigung, Payload- und Signaturprüfungen bleiben verbindlich.

Die Samsung-App zeigt einen lokalen Hinweis zur manuellen Suche im Galaxy
Store. Der Updateweg startet weder Browser noch andere App, HTTP-Abfrage oder
APK-Installation, auch bei alten gespeicherten Family-/Play-Updateobjekten.
Die übrigen Kanäle behalten ihr getrenntes Verhalten.

57 synthetische Python-/Bash-Orchestrierungsfälle bestanden sowohl beim
Implementierungsagenten als auch in einer unabhängigen temporären
Patchanwendung: jeweils null Fehler und Skips. Root prüfte die Produktänderungen
und wendete exakt denselben Patch auf f09 an. Die neuen JVM-/Flutterfälle und
vor allem ein tatsächlich signiertes AAB sind hier noch nicht ausgeführt.

`evidence/HOST_FULL_STAGES_ARCHIVE.json` bindet alle unveränderten
Originalprotokolle, Ressourcen- und Quellbelege sowie die sechs Hostbilder.
Der neue native Quellfix wurde separat als `c1468c5bccabf61eae1cb50920d47f685f40180e`
gesichert; sein vollständiger Validator und sein eigener PCK-Produzent laufen
noch. Pin und Version bleiben bis zum passenden Produktionsnachweis unverändert.

Zusätzlich wird eine konkrete Godot-Identitätsabweichung untersucht: das bisher
gepinnte 4.6.3-Binary meldet `7d41c59c4`, während der aktuell gelesene offizielle
4.6.3-Tag auf `35e80b3…` zeigt. Bestehende geprüfte Archive bleiben erhalten.
Eine ungeklärte Quellen-/Binary-Entsprechung ist kein Release-PASS.
