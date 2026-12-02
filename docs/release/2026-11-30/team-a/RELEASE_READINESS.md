# LUMO – integrierter Entwicklungsstand und offene Veröffentlichung

**Stand: 30. November 2026. Entwicklung und Teilprüfungen gesichert;
noch kein technisch einreichungsfähiger Veröffentlichungskandidat.**

## Quellen und Übergabe

Die gemeinsame Flutter-/Android-Produktquelle ist
`f4e5fa752a4d7b5a203338e17d4aed5c56003ce7`, Tree
`062d96219625317f54464036ee1ac578948e3b73`. Die nachfolgende
Continuity-Zusammenführung `852e00b624536a0047e48f07ae83f50e23d2b1ef`
ergänzt geprüfte Git-Helfer und Dokumentation; sie verändert diese
Produktdateien nicht. Spätere Beleg-/Übergabecommits sind anhand der
Git-Historie und des aktuellen PR-Heads zu bestimmen.

- [Hostintegration, PR579](https://github.com/Ullmann27/lumo-lernen/pull/579).
- [Native Sitz-/World-Integration, PR251](https://github.com/Ullmann27/lumo-godot/pull/251).
- [Abgeschlossene Team-B-Teillieferung, PR578](https://github.com/Ullmann27/lumo-lernen/pull/578),
  vollständig übernommen am finalen Handoff `58759111f3c3d7d4f4cb1e3d3406f8977623a496`.
- [Kopierfertiger Auftrag für die drei parallelen Agenten](../TEAM_B_PROMPT.md).

Der Hostpin bezeichnet weiterhin `9616e292c468cea6022351d0eae527248b30d3bf`.
Die neuen nativen Sitz-/World-Änderungen sind im eigenen nativen Zweig
gesichert, aber noch nicht in einem neu erzeugten und vollständig geprüften
PCK eingebettet. Diese Grenze ist für jeden folgenden Paketbau wesentlich.

Die native Continuity-Zusammenführung ist am Commit
`a21a8b3013bd5b114dc1bf81823d93bb8013fd1a`, Tree
`160d98d121087a8d193ca628890f404bc6d27fb4`, gesichert. Ihre Eltern sind der
Sitz-/Hub-Stand `54b775611e300e3b07b62a0815da434aa6c0aff0` und PR247
`6025663aac908667c3d4c58d0caf6af54eb5130e`. Ein späterer reiner
Dokumentationsnachtrag muss separat aus dem aktuellen PR-Head abgelesen werden.

## Tatsächlich implementiert

### Lernwerkstatt und Baby LUMO

Team B ergänzt 145 lokale Führungen. Zusammen mit den erhaltenen 93
Führungen sind 238 vorhandene Klassen-/Fach-/Einheitskombinationen erreichbar.
Das beschreibt den bestehenden Katalog, nicht den gesamten österreichischen
Volksschullehrplan. Sieben zusätzliche interaktive Sprachmodelle sind
integriert. Baby LUMO unterstützt bewusst gestartetes Vorlesen, langsameres
Sprechen, Pause und Wiederholen mit eigenem Audio-/Profil-/Routenmanagement.

Die lokale Lehrerhilfe verwendet einen korrigierten Rechenparser; 17
unveränderte Vergleichsfälle reproduzierten zwölf Fehler am früheren Stand
und keinen am reparierten Stand. Bildhilfe und Lehrerbilder benutzen lokale
Beispiele beziehungsweise vorhandene Originalassets. Originalfigur,
Schreibtrainer, Journal und geprüfte Ursprungsdateien wurden erhalten.

### Externe KI-Dienste im Kandidaten

Ungeklärte externe Chat-, Aufgaben- und alternative Sprachdienste sind im
integrierten Quellcode fest gesperrt. Frühere Elternfreigaben, gespeicherte
URLs oder Tokens können sie nicht einschalten. Die Grenze umfasst Health,
Warmup, Eltern-Testantwort und Sprachstatus; der Voicepfad stoppt vor dem
Eltern-Autorisierungscallback. Vorhandene KI-Aufgaben bleiben gespeichert,
werden über die normalen Lern-/Tutorpfade aber nicht ausgewählt oder
verbraucht. Lokale Lernhilfen und die vorhandenen lokalen Sprachwege bleiben.

Die einzige Testausnahme verlangt aktivierte Assertions, einen Nicht-Product-
und Nicht-Profile-Modus und eine wörtliche lokale HTTP-Adresse. Proxys und
automatische Weiterleitungen sind dort gesperrt. Das ist keine aktivierbare
Elternoption. Die volle integrierte Widget-/Altdatenprüfung ist wegen des
Compilerabbruchs noch offen. Andere Datenwege wie MLKit, Mehrspieler,
Updates und Exporte werden durch diese Sperre nicht allgemein freigegeben.

### Native Speicher und Spieleübergabe

Der vollständige native Reset benutzt die bestehende Besitzregel für
Spielstände und temporäre Dateien. Er erhält fremde Dateien, sperrt
unerwartete Links/Dateitypen und meldet Löschfehler. Eine spätere I/O-Störung
kann weiterhin einen teilweise ausgeführten Reset hinterlassen; das wird
nicht als Erfolg ausgegeben.

Der bestätigte Hub→World-Fehler erhält eine sitzungsgebundene Rückkehr zu
Flutter und anschließend den vorhandenen regulären Worldstart. Dadurch
werden World-Lernmissionen nicht mit einer ursprünglichen `games`-Sitzung
eingereicht. Besitzer-, Profil-, Rückkehr- und Missionprüfungen bleiben
streng. Die vollständige Android-Laufzeit dieses kombinierten Wegs ist offen.

Die native Sitzkorrektur erhält das ursprüngliche Modell und die stehende
Animation, verhindert aber die gemessene Verschiebung der Sitzwurzel in der
geprüften Jubelsequenz. Sie ist im nativen Kandidatenzweig enthalten; noch
keine aktuelle Host-APK enthält einen neu nachgewiesenen PCK dieses Zweigs.

### Produktionswerkzeuge

Der vorhandene Play-Bauer kann einen bereits nachgewiesenen nativen Kandidaten
über den unveränderten strengen Importer übernehmen. Eingaben dürfen nicht
mit erzeugten Ausgaben oder deren Symlinks überlappen. Zwei während der
Prüfung reproduzierte Mutationsfehler wurden beseitigt. Die Produktionssignatur
bleibt Voraussetzung vor Buildvorbereitung und Downloads.

Ein neuer Größenprüfer misst ein vorhandenes echtes APKS mit bundletool und
bindet Toolversion, Eingabehash und unveränderte Messausgabe. Noch kein
tatsächliches LUMO-Release-APKS wurde damit gemessen. Die neuen Git-Helfer
erhalten Commits, Zielrefs, Main und fremde Worktrees; ihre lokalen Tests
belegen keine bereits erfolgte GitLab-Übertragung.

## Tatsächlich ausgeführte Prüfungen

| Prüfung | Beobachtung | Reichweite |
| --- | --- | --- |
| Reset und vorhandene Backups | 26 Tests bestanden, null Skips | Reale JVM/API 36-Kompilierung, Dateien und Fehlerfälle; keine Android-Installation |
| Play-Bauer, Größenprüfer, ursprünglicher Importer | 24 + 10 + 29 Tests bestanden, null Skips | Echte Skripte und Dateisysteme; externe Build-/Paketwerkzeuge kontrolliert ersetzt |
| World-Handoff | 37 JVM-Tests bestanden, null Skips; Originalvergleich 15 Tests mit sieben Fehlern | Native/Host-Rückkehrgrenzen und Eventdateien; kein kompletter Android-Prozess |
| Native World-Methode | Original Exit 1, Korrektur Exit 0 mit Godot 4.6.3 | Vollständige HostBridge und echte Hub-Methode, begrenzte Host-/Routeradapter |
| Sitzwurzel | Ursprünglich sechs Fehler in 63 Prüfungen; korrigiert 63/63, auch mit identischem Import | Originalmodell und echte Engine; kein vollständiger Fahrzeug-/Renn-/FPS-Durchgang |
| Native Mikrofonverträge | Vier vorhandene Tests bestanden, null Skips | API 36/Flutter-JAR-Kompilierung und JVM-Grenzen; kein tatsächlicher Android-Sprachdienst |
| Team-B-Schlusslauf | 140 Tests in 21 Dateien bestanden, null Skips | Exakter B-Produktstand34a9a3e; nicht automatisch der spätere integrierte Stand |
| Feste KI-Richtlinie | Fünf direkte Dart-Modusproben bestanden | Tatsächliche Mode-/Loopback-Grenzen; keine Android-Releasekompilierung |
| Git-Helfer nach Zusammenführung | 39 Tests bestanden, null Skips | Echte temporäre lokale Git-Repositories; kein externer Providerlauf |
| Datenschutzseite | 31 statische Prüfungen bestanden | HTML, Metadaten, Fremdressourcen und Quellenbindung; keine Rechts-/Paket-/Storefreigabe |

Die Prüfungen haben unterschiedliche Quellen und teilweise überlappende
Testfälle. Ihre Zahlen werden nicht zu einer fiktiven Gesamtfreigabe addiert.
Alle Originalbefehle, Grenzen und Rohprotokolle stehen im
[Belegverzeichnis](EVIDENCE.md).

## Fehlgeschlagene integrierte Flutter-Abnahme

Sieben gezielte Versuche binden denselben Produktcommit `f4e5fa75`. Einer
wurde vor Flutter durch die Ressourcenvorprüfung blockiert. Sechs wurden
ausgeführt; **kein Gesamtprozess hat die Erfolgsbedingungen erfüllt**.

Im ersten Lauf bestanden acht sichtbare Fälle, im zweiten 16, darunter die
acht vorherigen. Der einzelne neue Hubtest führte später sechs erfolgreiche
Fälle aus. Sein Gesamtprozess endete trotzdem mit Exit 1, `done.success=false`
und Compilerfehler. Diese Einzelbeobachtungen werden nicht als bestandene
Datei oder Suite ausgegeben.

Die unveränderte Compiler-Runtime wurde über Flutters bestehenden Starterhook
beobachtet. In den instrumentierten Läufen endete ihr Kindprozess mit
SIGKILL (`-9`). Eine einzelne Datei und eine begrenzte Old-Generation-Heapgröße
von 512 MB lösten das Problem nicht. Wer das Signal auslöste und ob ein
Speicherlimit ursächlich war, ist nicht nachgewiesen. Die Quellhashes blieben
unverändert; Ressourcengrenzen und Testassertions wurden nicht herabgesetzt.

Die Rohlogs, Source-Manifeste, verwendeten Runner und gesonderten
Frontend-Logs werden vollständig aufbewahrt. Neue Wiederholungen benötigen
eine konkrete veränderte Ausführungsbedingung. Aus Exit 0 nach einem eigenen
Abbruch wird kein PASS abgeleitet.

## Verbleibende Hindernisse und kleinster nächster Schritt

| Bereich | Konkreter offener Punkt | Nächster erforderlicher Schritt |
| --- | --- | --- |
| Ausführungsumgebung | Wiederholter Compiler-SIGKILL, sehr wenig freier Workspace, fehlende vollständige native Buildressourcen | Den gesicherten Quellstand in einer verfügbaren autorisierten Umgebung mit ausreichendem Speicher und vollständigem vorhandenen Toolchainbestand prüfen; Ursache des Signals mit dort verfügbaren Betriebsdaten klären |
| Render | Beobachtete Produktionsversuche endeten wegen ausgeschöpfter Pipeline-Minuten vor Kompilierung | Vor erneuter Nutzung tatsächliche verfügbare Kapazität prüfen; bei weiterem Blocker den bereits nachgewiesenen Alternativweg verwenden. Keine kostenpflichtige Änderung ohne Freigabe |
| Native Einbettung | Neue Quellen vorhanden, Hostpin/PCK noch historisch | Vollständigen neuen nativen Kandidaten mit dem bestehenden Produzenten prüfen/exportieren; danach Hostpin und Herkunft gemeinsam aktualisieren |
| Signierung | Vier erforderliche Play-Signierungswerte fehlen in dieser Umgebung | Bereits vorhandenen vorgesehenen Upload-Schlüssel über den sicheren bisherigen Weg verfügbar machen; keine Schlüsselneuerzeugung aus Bequemlichkeit |
| Paket und Version | Keine neue APK/AAB und kein aktuelles APKS | Vor Build Reservierungen/Remote-Artefakte lesen, neue passende Version binden; ursprüngliche Paket-/Signatur-/16K-/Größenprüfer ausführen |
| GitLab/Code Studio | Exakte neue Commit-/Tree-Identität und unabhängige Prüfung nicht nachgewiesen | Vorhandenen autorisierten Git-Transport beziehungsweise Sicherungsweg verfügbar machen und identische Quelle unabhängig prüfen |
| Android | Kein verfügbarer Emulator/AVD/KVM oder Testgerät in dieser Sitzung | Endgültige APK installieren und Start, alle Spiele, Wiederholungen, Offline, Upgrade, Berechtigungen, Speicher, 16K und Foldable-Lifecycle tatsächlich prüfen |
| Rechte und Datenschutz | Wesentliche native Medienrechte und übrige Datenwege noch nicht vollständig belegt | Nutzungsbelege und endgültige Paket-/SDK-/Netzwerkdaten zuordnen; ungeklärte wesentliche Rechte vor Veröffentlichung auflösen |
| Öffentliche Angaben und Konten | Betreiber-/Supportangaben, Datenschutzhosting, Play-/Samsung-Kontostatus noch nicht bestätigt | Konkrete veröffentlichungsfähige Angaben und vorhandene Kontozugänge gebündelt feststellen; finale Formulare erst am identischen Paket abschließen |

## Lieferstatus der verlangten Ergebnisse

| Ergebnis | Status dieses Standes |
| --- | --- |
| A – neue installierbare Kandidaten-APK | Nicht erzeugt; historische2110 nicht als neue Integration angeboten |
| B – signiertes Google-Play-AAB | Nicht erzeugt und nicht einreichungsfähig bestätigt |
| C – Samsung-Veröffentlichungspaket | Nicht erzeugt und nicht einreichungsfähig bestätigt |
| D – vollständiges Storepaket | Umfangreiche DE/EN-Entwürfe, Datenfluss-/Lizenzinventare und drei echte Flutter-Rasterbilder vorhanden; finale Android-Screenshots, Rechte, Kontakte und Formulare offen |
| E – reproduzierbarer Produktionsnachweis | Exakte Quellhistorie und begrenzte Prüfnachweise vorhanden; kein vollständiger neuer Produktions-/Rückdownloadnachweis |

Es gibt daher keinen neuen APK-/AAB-Downloadlink und keine öffentliche
Storeveröffentlichung. Der Auftrag bleibt offen. Die drei vollständigen
Abschlusskontrollen beginnen erst, wenn erstmals ein durchgehend prüfbarer
Veröffentlichungskandidat vorliegt.
