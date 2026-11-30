# Abgeschlossene APK-2110-Zwischenausgaben: erhalten und vollständig verglichen

Dieser Beleg betrifft ausschließlich `/run/lumo-host-2110-output` aus dem abgeschlossenen LUMO-2110-Bau. Die ursprüngliche Sicherungsprüfung war vollständig lesend. Nach gesonderter ausdrücklicher Freigabe und bestätigter dauerhafter privater Archivsicherung wurden anschließend nur diese inventarisierten abgeschlossenen Ausgaben entfernt; der getrennte Löschbeleg folgt unten. Produktionsquellen, Signierschlüssel, Originalprotokolle, APKs, PCKs und der frühere 2109-Stand wurden nicht verändert.

## Tatsächliche Ergebnisse vom 30.11.2026

| Umfang | Tatsächlich geprüft |
| --- | --- |
| Vollständiges Inventar | 2.421 Dateien, 918 Verzeichnisse; Pfade, SHA-256 sämtlicher Dateien, Gerät/Inode, Hardlinkanzahl, Modus, Eigentümer, Größen und Änderungszeiten |
| Logische Dateibytes | 827.760.050 |
| Zugeordnete belegte Blöcke einschließlich Verzeichnissen | 833.880.064 Bytes |
| Asset-JARs | 654 JARs, insgesamt 688.919.265 Bytes |
| Übrige Dateien | 1.767 Dateien, 138.840.785 unkomprimierte Bytes |
| Privates Restarchiv | 44.068.099 Bytes; SHA-256 `87cdd98894e6ae08c2b2646b45b8716a1cd10d3343637e4717262bc43a0924d1` |
| Reale Ausführung | Exit 0, 11,647978036 s, 24.412 KiB höchster Prozess-RSS |

Der feste Vergleichspartner war die tatsächlich erhaltene vollständige APK `Lumo-Lernen-0.15.23-2110-arm64-preview.apk`, 738.346.182 Bytes, SHA-256 `1ac422aeccdff015761c9476574474da0754523b2dc188d9df31da446e99e608`. Ihr vollständiger Datei-Hash wurde während dieser Prüfung erneut berechnet.

## Asset-JAR-Vergleich

Jeder Dateiinhalt sämtlicher Asset-JARs unter `compressed-assets/release/compressReleaseAssets/out/` wurde vollständig dekomprimiert und in begrenzten 256-KiB-Blöcken mit dem jeweiligen Originaleintrag der APK byteweise verglichen. Beide Eingabeströme wurden bis EOF gelesen, ihre SHA-256 getrennt berechnet und die ZIP-CRC-Prüfungen durchlaufen. Es handelt sich daher nicht um einen bloßen Namen-, Größen- oder Metadatenvergleich.

`asset-jar-apk-comparison.json.gz` erhält den vollständigen Vergleich jeder JAR-Datei und jedes zugeordneten APK-Eintrags. Die äußeren JAR-Dateien besitzen zusätzlich ihre eigenen Datei-Hashes im vollständigen Inventar. Der Vergleich beweist die Gleichheit der dekomprimierten Nutzinhalte; er behauptet keine Gleichheit der ZIP-Containerbytes oder eine neue Android-Gerätefreigabe.

## Privates Restarchiv

`remaining-build-intermediates.zip` enthält alle 1.767 übrigen Dateien, darunter Mapping- und native Symboldateien. Nach dem Schreiben wurde jeder Archiveintrag wieder vollständig gelesen und gegen Dateigröße, SHA-256 und Dateimodus des Originalinventars geprüft. Verzeichnis- und ursprüngliche Inode-/Zeitmetadaten sind im vollständigen `source-inventory.json.gz` erhalten; die ZIP-Nutzlast ist dateibasiert.

Das geprüfte Archiv liegt für die getrennte private Sicherung unter:

`/workspace/scratch/a419059a55eb/apk2110-output-preservation-20261130/proof-v1/remaining-build-intermediates.zip`

Dieser Git-Checkpoint enthält die vollständigen kleineren Belege und den ausgeführten Prüfer, aber nicht die private Archivnutzlast. Die danach erfolgreich abgeschlossene private Archivsicherung ist in den unveränderten `library-upload-execution.json` und `library-upload-result.json` belegt: offizieller Helper Exit 0, Status `succeeded`, unveränderte 44.068.099 Bytes und der oben genannte SHA-256. Die Archivnutzlast bleibt privat; ihre Kennung ist im Beleg gebunden.

Vor der Archivierung wurden bekannte Schlüssel-/Credential-Dateinamen und Endungen geprüft. Die archivierten Quelldateien wurden außerdem vollständig auf JKS/JCEKS-Kennungen, PEM-Private-Key-Header und ausdrückliche Credential-Zuweisungsmuster untersucht. Es gab keine Treffer; die Prüfung druckt bei einem Verdacht keine geheimen Inhalte aus und bricht ab. Dies ist eine dokumentierte konkrete Erkennung, keine allgemeine Aussage, dass ein Musterprüfer beliebige verschlüsselte Geheimnisse erkennen kann.

## Unveränderte Quellen und Prozesssicht

Die Prozessprüfung kontrollierte vor und nach der Arbeit offene Dateideskriptoren, Geräte-/Inode-Übereinstimmungen, Speicherabbildungen und Arbeitsverzeichnisse. In der tatsächlich sichtbaren Prozess-Namespace wurden vor der Sicherung drei und danach zwei Prozesse erfasst; es gab keine passenden Zugriffe und keine unlesbaren Prozessdaten. Die Reichweite dieser Sicht wird ausdrücklich im Beleg genannt; fremde, nicht sichtbare Prozess-Namespaces werden nicht als geprüft ausgegeben.

Alle erfassten Quellpfade, Größen, Modi, Geräte/Inodes, Hardlinkanzahlen, Eigentümer sowie mtime/ctime blieben unverändert. Der APK-Vergleichspartner behielt seine erfasste Identität. Zugriffzeiten sind kein Unverändertheitskriterium, weil bereits ein legitimer Lesezugriff sie verändern kann.

Die Startprüfung reservierte die gesamten restlichen unkomprimierten Dateibytes plus 16 MiB für Archiv-/Belegzuwachs und zusätzliche 64 MiB freien Workspace. Die laufenden Schreibvorgänge prüften diese freie Reserve erneut. Abschließend waren 185.618.432 Bytes im Workspace frei. Kein Flutter-, Gradle-, Godot- oder Blender-Prozess wurde für diese Sicherung gestartet.

`PRESERVATION_RESULT.json` und die Prozessquittungen sind unverändert. `ARCHIVED_FILES.json` bindet die verlustfrei komprimierten vollständigen Rohbelege an ihre ursprünglichen Größen und Hashes. Die Sicherungsprüfung selbst löschte keine Datei und erteilt keine Spiel-, APK- oder Gesamtfreigabe.

## Anschließende ausdrücklich freigegebene Bereinigung

Die private Archivsicherung wurde am 30.11.2026 um 14:34:59 UTC bestätigt. Erst danach wurde `cleanup_preserved_outputs.py` für genau diesen festen Ordner und das unveränderte vollständige Inventar ausgeführt. Ein erster trockener Lauf prüfte ohne Löschung den vollständigen aktuellen Dateiinhalt, alle Inodes/Metadaten, die lückenlose JAR-/Archiv-Wiederherstellungszuordnung und die Originalquittungen.

Der tatsächlich freigegebene Lauf begann um 14:39:43,731230 UTC und endete um 14:39:46,157095 UTC mit Exit 0: 2.421 Dateien wurden entfernt und 918 danach leere Verzeichnisse aufgeräumt. Die vollinventarisierte belegte Größe und der unmittelbar beobachtete Zuwachs an freiem `/run`-Speicher stimmten exakt überein: **833.880.064 Bytes**. Der Lauf benötigte 2,425879 Sekunden und maximal 23.588 KiB Prozess-RSS.

Die Entfernung verwendete feste, mit `O_NOFOLLOW` geöffnete Verzeichnisdeskriptoren. Sie verweigerte nicht inventarisierte Einträge, Symlinks und geteilte Datei-Inodes. Vor der ersten Entfernung musste das vollständige aktuelle Hash-/Metadateninventar byteinhaltlich dem ursprünglichen Inventar entsprechen; direkt vor jeder einzelnen Entfernung wurden Dateiinhalt, Inode und unveränderte Metadaten nochmals geprüft. Das vollständige `deletion-journal.jsonl.gz` nennt jeden entfernten Pfad mit Inode, Größe, Hash und Operation. Der Wurzelordner wurde erst nach seiner nachgewiesenen Leerung entfernt.

Die sichtbare Prozessprüfung unmittelbar vor und nach der Arbeit fand keine offenen Referenzen oder Buildprozesse. Der zuständige Hostagent bestätigte zusätzlich, dass er nicht mehr auf diesen abgeschlossenen Ausgabepfad zugriff. Die Prozessprüfung beansprucht weiterhin keine Sicht in fremde Prozess-Namespaces.

Die vollständige 2110-APK und das native 9616-PCK wurden vor und nach der Bereinigung vollständig neu gehasht; Größe, Gerät/Inode, Modus, Hardlinkanzahl, mtime und ctime blieben identisch. Das private ZIP wurde ebenfalls erneut vollständig gehasht und blieb unverändert. Der gesondert untersuchte Workshopcache wurde weder kopiert noch verändert.

`CLEANUP_PREFLIGHT_RESULT.json`, `CLEANUP_RESULT.json` und die ergänzende Prozessquittung erhalten die echten Laufdaten. Diese begrenzte, belegte Ressourcenbereinigung ist kein neuer Produkt-, Androidlaufzeit- oder Gesamtfreigabenachweis.
