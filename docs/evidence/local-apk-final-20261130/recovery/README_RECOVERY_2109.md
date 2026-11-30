# LUMO 2109: exakte private APK-Wiederherstellung

Das eigenständige Skript `restore_apk_2109.py` verwendet ausschließlich die
Python-3-Standardbibliothek. Es stellt genau die in den zwei Originalarchiven
gesicherten APK-Bytes wieder her. Es baut und signiert keine App und erteilt
keine Produkt-, Geräte- oder Releasefreigabe.

## Nur prüfen, ohne eine APK anzulegen

Die ZIPs und das Skript können im selben Verzeichnis liegen. Alternativ die
Dateipfade in den folgenden Befehlen anpassen:

```bash
python3 restore_apk_2109.py \
  --part01 "Lumo-Lernen-2109-arm64-original-backup-part01-of02.zip" \
  --part02 "Lumo-Lernen-2109-arm64-original-backup-part02-of02.zip" \
  --verify-only
```

Der Befehl liest beide Archive vollständig und prüft Archivgröße und SHA-256,
die exakten drei Membernamen je Archiv, ZIP-Metadaten und sämtliche CRCs,
Manifestidentität und -inhalt, beide Chunk-Größen und -Hashes sowie deren
Reihenfolge und zusammenhängende Offsets. Die zusammengesetzten APK-Bytes
werden vollständig gehasht, ohne eine Ausgabedatei zu erzeugen.

Erfolg ergibt Exitcode `0` und einen JSON-Beleg auf stdout. Ein Fehler ergibt
einen von null verschiedenen Exitcode; der Fehler steht auf stderr.

## APK wiederherstellen

```bash
python3 restore_apk_2109.py \
  --part01 "Lumo-Lernen-2109-arm64-original-backup-part01-of02.zip" \
  --part02 "Lumo-Lernen-2109-arm64-original-backup-part02-of02.zip" \
  --output "Lumo-Lernen-Neu.apk"
```

Das Zielverzeichnis muss bereits existieren. Für ein neues Ziel verlangt das
Skript mindestens **755.120.550 freie Bytes**: eine APK mit 738.343.334 Bytes
plus 16 MiB Reserve. Die Daten fließen in Blöcken von höchstens 1 MiB; es gibt
keinen vollständigen APK-Pufferspeicher und keine ausgepackten Chunkdateien.

Das Skript erstellt mit `tempfile.mkstemp` eine private temporäre Datei im
Zielverzeichnis. Erst nach vollständiger Archiv-, Manifest-, Chunk- und
Gesamtprüfung, `fsync` und erneutem Hashen der tatsächlich geschriebenen Datei
wird das vollständige Ergebnis über einen Hardlink atomar unter dem Zielnamen
sichtbar. Das Dateisystem muss Hardlinks unterstützen. Ein fehlendes Merkmal
wird als Fehler behandelt; es gibt keinen unsicheren Überschreib-Fallback.

Ein bereits vorhandenes reguläres Ziel wird ausschließlich bei exakt passender
Größe und vollständig passender SHA-256 wiederverwendet. Abweichende Dateien,
symbolische Links und andere Dateitypen werden nicht ersetzt. Auch eine erst
während der Wiederherstellung angelegte fremde Zieldatei wird nicht überschrieben.
Im Fehlerfall entfernt das Skript nur seine eigene, anhand der Dateidentität
erkannte temporäre Datei. Es verwendet keine Extraktionspfade aus dem ZIP.

Die ZIP-Dateien selbst dürfen nicht verkettet werden. Sie sind Sicherungscontainer,
keine installierbaren APKs. Das Skript verkettet ausschließlich die geprüften
unverpackten Chunk-Inhalte in der festgelegten Reihenfolge.

## Fest gebundene Originalidentität

| Objekt | Bytes | SHA-256 |
| --- | ---: | --- |
| Vollständige APK | 738343334 | `3746b88d30ba0607ca48017aff4b63d761fa7660932f23e1550d5f91940669b2` |
| ZIP Teil 1 | 402655545 | `af105686f840f760994574d733500b7045074949da88de382459f72dd7045da6` |
| ZIP Teil 2 | 335692511 | `cbcf8f4b8734ed49478043a2159803de3a00986735711877eaa759dd2997d19d` |
| Chunk 1, Offset 0 | 402653184 | `8e64d7a4fa2dbcd13e3e4d4a562ce254cf999587e4fff29c6907367ecf70d008` |
| Chunk 2, Offset 402653184 | 335690150 | `79345e2df80bea725dfe0f3bccb250fde99874aef5c14fdf81d0f143f7d2e994` |
| Gemeinsames Manifest | 1895 | `53f5a22e7fff8087e35c7e680992410b2d42a9096ed6b347220cbf585de160af` |

Alle Bindungen stehen fest im Skript. Die CLI bietet keinen Schalter zum
Abschalten von Prüfungen oder zum Ersetzen der erwarteten Originalidentität.

## Tatsächlich ausgeführte Validierung

Am **30. November 2026 um 11:58:52 UTC** endete der echte `--verify-only`-Lauf
gegen beide vorhandenen Originalarchive mit **Exitcode 0**. Er bestätigte alle
738.343.334 APK-Bytes und die oben genannte SHA-256. Die CLI benötigte etwa
2,85 Sekunden; der äußere Protokollierer etwa 2,89 Sekunden. Es wurde keine
zusätzliche vollständige APK angelegt. Die beobachteten Größen und Metadaten
der beiden Originalarchive und der beiden vorhandenen APK-Dateien blieben
unverändert. Originalausgabe: `verify-only.stdout.json`; vollständiger Beleg:
`VERIFY-ONLY-RESULT.json`. Die ursprüngliche stderr-Datei ist leer.

Getrennt davon bestanden **acht kleine synthetische Sicherheitsfälle**:

- tatsächliche kleine Wiederherstellung, Wiederverwendung identischer Bytes
  und Prüfung ohne Ausgabedatei;
- beschädigtes äußeres Archiv;
- vertauschte Teile;
- fehlendes Archiv;
- fehlender Chunk-Member;
- ungültige innere ZIP-CRC, unabhängig von der äußeren Fixture-SHA;
- vorhandenes fremdes Ziel gleicher Größe;
- fremdes Ziel, das erst während der atomaren Veröffentlichung entsteht.

Diese Fixtures enthalten ausdrücklich keine APK. Nur ihre kleinen lokalen
Erwartungsdaten werden für gezielte Fehlerfälle verändert; die gebundenen
Produktkonstanten des CLI bleiben unverändert. Originalprotokoll:
`small-fixtures.stderr.log`; strukturierter Beleg: `SMALL-FIXTURES-RESULT.json`.
Die temporären Fixture-Verzeichnisse wurden anschließend entfernt.

Eine vollständige 738-MB-Ausgabedatei wurde in diesem Validierungsauftrag
bewusst nicht materialisiert. Der tatsächliche Schreib-/Abschlussweg wurde
mit kleinen Daten geprüft; die vollständigen Originalbytes wurden getrennt
im realen Streaminglauf geprüft. Dateigrößen und Quellhashes der Übergabe
stehen in `RECOVERY-DELIVERABLES.json`.
