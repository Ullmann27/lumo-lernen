# LUMO 2109: faktengebundener APK-Größenbericht

Stand: 30.11.2026. Dieser Bericht dokumentiert die bereits abgeschlossene, rein lesende Analyse. Für seine Ablage wurden keine aufwendigen Messungen wiederholt, keine Ressourcen geändert und kein neuer Build gestartet.

## Ergebnis

Eine vollständige, funktionsgleiche APK unter 512 MiB ist mit den vorhandenen Messungen **nicht nachgewiesen**. Die echte APK umfasst **738.343.334 Bytes (704,139 MiB)**. Bis zur Grenze von 536.870.912 Bytes fehlen 201.472.422 Bytes Einsparung.

Ein tatsächlicher Optimierungsansatz ist belegt: Mehrere Driver-LOD-Modelle enthalten dieselben ursprünglichen Texturen erneut in ihren importierten Szenen. Gemeinsame Texturressourcen könnten diese Redundanz vermeiden. Die Gesamtwirkung einer solchen Änderung wurde weder über alle Szenen bestimmt noch durch einen neuen PCK-/APK-Bau gemessen. Eine Einsparung von mindestens 201.472.422 Bytes darf daraus nicht behauptet werden.

## Nachweisarten und erhaltene Originalausgaben

| Kennzeichnung | Bedeutung |
|---|---|
| Originalstdout erhalten | Der vollständige Text der früheren Werkzeugausgabe war als String gespeichert und wurde unverändert in raw/ abgelegt. |
| Berichteter Messwert | Der Wert stammt aus einer tatsächlich ausgeführten Messung und ihrem Werkzeug-/Gesprächsprotokoll; die vollständige Originalausgabe wurde nicht separat gespeichert. Er steht ausdrücklich nur in derived/REPORTED-MEASUREMENTS.json. |
| Berechnung | Arithmetik aus vorhandenen Messwerten; kein neuer Paketbau. |
| Folgeansatz | Noch nicht umgesetzte oder vollständig validierte Ressourcenänderung; keine Erfolgsbehauptung. |

Die vier vollständigen Originalausgaben sind:

- [APK-Verzeichnis und Dateiduplikate](raw/apk-inventory.stdout.json)
- [PCK-Ressourcen, Formate und größte Einträge](raw/pck-focused-inventory.stdout.json)
- [Quellgruppen und tatsächlicher Löwen-LOD-Texturvergleich](raw/embedded-texture-inspection.stdout.json)
- [Abschließende APK-Gruppen, CTEX-Formate und Bibliotheken](raw/final-size-groups.stdout.json)

Es wurden keine fehlenden Originallogs nachgeschrieben. Insbesondere stehen die PCK-Gesamtprüfsummen-/MD5-/Duplikatwerte sowie das Ergebnis der Deflate-Probe getrennt in [REPORTED-MEASUREMENTS.json](derived/REPORTED-MEASUREMENTS.json).

## Identität der untersuchten Originale

| Merkmal | Wert |
|---|---|
| Host-Commit | a834dc6d143f4890c7716a3dfc3185649a8e9687 |
| Host-Tree | 5b9869f70eb80cd98208ea010d9fbdea1d6e09ec |
| Nativer Commit | bd7f66bcf20ebe05fcdadf5e751acaf7a90785cf |
| Nativer Tree | 878d95dc966481adec9500482b057a6ba2e3e234 |
| APK | Lumo-Lernen-Neu.apk, 738.343.334 Bytes |
| APK-SHA256 | 3746b88d30ba0607ca48017aff4b63d761fa7660932f23e1550d5f91940669b2 |
| PCK | assets/lumo_game.pck, 479.104.212 Bytes |
| PCK-SHA256 | a155e1b96061db709e8ec14d89d1129b23244b7084675eb3e881e311ffed52d4 |
| Godot | 4.6.3.stable.official.7d41c59c4 |

Die vollständigen APK-/PCK-Hashes wurden im abgeschlossenen PCK-Analyseaufruf tatsächlich berechnet. Dessen vollständiger stdout ist nicht separat erhalten; die Werte sind deshalb als berichtete Messwerte gekennzeichnet. Die Gruppierungs- und Größenoriginalausgaben liegen vollständig vor. Der bei der Ablage neu erstellte Dokumentationsbeleg hält Quellstatus und Dateistatistik fest; er behauptet keinen erneuten vollständigen APK-Hashlauf.

## 1. Tatsächliche Zusammensetzung der APK

Quelle: [Originalstdout final-size-groups](raw/final-size-groups.stdout.json). Größen sind die im ZIP belegten Nutzdatenbytes.

| Bestandteil | Bytes im APK | MiB |
|---|---:|---:|
| Godot-PCK | 479.104.212 | 456,909 |
| Offline-Stimme | 124.038.368 | 118,292 |
| Flutter-Assets | 84.340.633 | 80,433 |
| Native Bibliotheken | 47.356.801 | 45,163 |
| Sonstige Einträge | 3.302.734 | 3,150 |
| Container, Verzeichnisse, Signatur und Ausrichtung | 200.586 | 0,191 |
| **Gesamt** | **738.343.334** | **704,139** |

Die APK besitzt 1.088 ZIP-Einträge. 305 sind Deflate-komprimiert: 279.167.511 entpackte Bytes belegen 173.232.836 Bytes. 783 Einträge sind gespeichert: 564.909.912 Bytes. Diese Zahlen sind vollständig im Originalstdout erhalten.

Größte Einträge nach dem PCK:

| Eintrag | Bytes im APK |
|---|---:|
| assets/lumo_offline_voice/vector_estimator.int8.onnx | 66.734.621 |
| assets/lumo_offline_voice/text_encoder.int8.onnx | 33.559.613 |
| lib/arm64-v8a/libgodot_android.so | 23.417.474 |
| assets/lumo_offline_voice/vocoder.int8.onnx | 20.000.090 |
| lib/arm64-v8a/libonnxruntime.so | 6.973.756 |
| lib/arm64-v8a/libapp.so | 6.642.971 |
| lib/arm64-v8a/libflutter.so | 5.409.708 |

Alle neun nativen Bibliotheken liegen ausschließlich unter arm64-v8a und sind bereits Deflate-komprimiert. Ihre entpackten 129.761.592 Bytes belegen im APK nur 47.356.801 Bytes. Ein weiterer ABI-Split bietet für diese bereits reine ARM64-APK keine Einsparung.

## 2. PCK-Inhalt und vorhandene Kompression

Der originale PCK-Index besitzt 5.392 Einträge. Die frühere vollständige Inhaltsprüfung meldete keinen MD5-Widerspruch. Ressourcenbytes: 478.525.761; PCK-Overhead: 578.451 Bytes. Die beiden letzten Größen und die MD5-Prüfung sind berichtete Messwerte ohne separat erhaltenen vollständigen stdout.

| Ressourcentyp | Dateien | Bytes |
|---|---:|---:|
| Szenen und importierte Modelle .scn | 727 | 205.259.530 |
| Texturen .ctex | 867 | 204.881.792 |
| Vorbis-Audio .oggvorbisstr | 259 | 44.442.174 |
| Kompilierte Skripte .gdc | 576 | 6.079.472 |
| Audio .sample | 102 | 6.009.026 |
| Videoclips .ogv | 3 | 5.012.342 |
| JSON | 123 | 3.178.731 |

Von den Szenen sind 683 als RSCC komprimiert, zusammen 205.149.948 Bytes. 44 RSRC-Szenen belegen 109.582 Bytes. In den konkret dekomprimierten Löwen-Szenen verwendet RSCC Zstandard mit 4.096-Byte-Blöcken. Die pauschale Aussage, das gesamte unkomprimierte ZIP-PCK bestehe aus unkomprimierten Ressourcen, wäre falsch.

Die CTEX-Header ergeben 855 WebP-Ressourcen mit 200.127.288 Bytes sowie 12 Basis-Universal-Ressourcen mit 4.754.504 Bytes. 89 der WebP-Ressourcen und alle 12 Basis-Ressourcen enthalten Mipmaps. Aus dem Formatnamen WebP allein wurde keine Aussage über den jeweiligen verlustlosen oder verlustbehafteten Encoder-Modus abgeleitet.

Es fanden sich keine zusätzlichen S3TC-/BPTC-/ETC2-/ASTC-Dateivarianten mit entsprechenden Suffixen. Die erfassten CTEX-Formate sind WebP und Basis Universal. Eine große doppelte Desktop-/Android-Texturmenge ist für dieses PCK nicht belegt.

### Größte konkret erhaltene CTEX-Einträge

Diese Auswahl stammt aus der vollständigen, erhaltenen Top-20-PCK-Liste; sie ist keine nachträglich erzeugte vollständige CTEX-Rangliste.

| Importierter Texturname | Bytes |
|---|---:|
| lumo_house_0.png | 4.676.564 |
| koloss_0.png | 4.108.554 |
| iva_aurora_0.png | 4.105.350 |
| phantom_0.png | 4.050.266 |
| turbo_0.png | 3.794.522 |
| market_stall_0.png | 3.684.280 |
| gecko_velo_0.png | 3.650.954 |
| boru_rally_0.png | 3.583.680 |
| comet_0.png | 3.553.886 |
| terra_0.png | 3.364.876 |

Die vollständigen importierten Pfade und ihre Header stehen in raw/pck-focused-inventory.stdout.json.

### Größte logische Quellgruppen

Die Zuordnung wurde aus den tatsächlich gepackten .import-/Remap-Verweisen gelesen.

| Gruppe | Gepackte Bytes |
|---|---:|
| assets/kart/production/drivers | 67.295.442 |
| assets/kart/production/meshy | 55.207.294 |
| assets/kart/production/tracks | 23.721.117 |
| assets/games/run/jungle | 17.113.939 |
| assets/creative/adventure/textures | 14.315.237 |
| assets/kart/production/fleet | 9.912.019 |
| assets/audio/klangwelt/music | 9.855.299 |
| assets/kart/production/meshy_lods | 9.723.702 |

Diese Gruppen enthalten unterschiedliche Ressourcentypen. Die Werte dürfen nicht als reine Texturgrößen oder mögliche Einsparungen gelesen werden.

## 3. Tatsächlich identische Ressourcen

Auf äußerer APK-Ebene wurden alle Duplikatkandidaten vollständig mit SHA256 verglichen. Ergebnis: 29 Gruppen und 34.289 redundante **entpackte** Bytes. Das ist keine behauptete Einsparung in derselben Höhe im komprimierten APK. Viele Treffer sind Lizenztexte oder kleine Android-Ressourcen mit weiterhin benötigten logischen Pfaden.

Die vollständige PCK-Inhaltsprüfung meldete 18 bytegleiche Ressourcengruppen mit 6.117.332 redundant gespeicherten Bytes. Dieser Wert und Beispiele erschienen in der ursprünglichen Werkzeugausgabe; die vollständige Ausgabe ist nicht separat erhalten. Es wurden daraus keine nachträglichen angeblichen Rohdaten erzeugt. Eine tatsächlich implementierte gemeinsame Speicherung ist nicht Gegenstand dieses Berichts.

Die Fälle können sich mit einer späteren Textur-Externalisierung oder Kompression überschneiden. Die Einsparwerte sind deshalb nicht ungeprüft addierbar.

## 4. Konkreter Nachweis eingebetteter Texturduplikation

463 Importdateien am exakten nativen Commit enthalten gltf/embedded_image_handling=3. Der offizielle Godot-Importer bezeichnet diesen Wert als „Embed as Uncompressed“. Diese Zahl beschreibt Quellkonfigurationen; sie ist keine Zählung von 463 nachgewiesenen großen Texturduplikaten im PCK.

Für den Löwen wurde die tatsächlich enthaltene Bildinformation dagegen vollständig geprüft:

- assets/kart/production/drivers/lion/driver.glb
- assets/kart/production/drivers/lion/driver_lod1.glb
- assets/kart/production/drivers/lion/driver_lod2.glb

Alle drei GLBs enthalten dieselbe PNG mit 1.301.511 Bytes, 1.024 × 1.024 Pixeln und RGB-Farbmodus.

PNG-SHA256: 7a051c855d3ea650aa4362eeba5b209377d390f29998940975e79a32a7b383d5

In jeder der drei dekomprimierten PCK-Szenen wurde die vollständige identische Folge von 3.145.728 RGB-Pixelbytes wiedergefunden, jeweils bei Offset 16.990.

Pixel-SHA256: 53a09ec461632c2e4de227153a7d579d50dfe339a1b0e8371900ea4953685eb4

| Szene | Gepackte RSCC-Bytes | Dekomprimierte Szenenbytes |
|---|---:|---:|
| driver.glb | 2.751.881 | 4.342.666 |
| driver_lod1.glb | 2.601.525 | 4.109.273 |
| driver_lod2.glb | 2.499.526 | 3.959.617 |

Die unkomprimierten Pixelbytes sind kein direkt abziehbarer APK-Betrag: Die Szenen sind bereits komprimiert und enthalten zusätzlich unterschiedliche Geometrie- und Szenendaten. Eine Hochrechnung dieses Beispiels auf alle Modelle wurde nicht durchgeführt.

## 5. Konkreter bestehender Folgeansatz

Am untersuchten nativen Commit existiert tools/lumo_kart_art/tracks/externalize_textures.py. Der Helfer lagert eingebettete Originalbildbytes hashgeprüft in gemeinsame textures/-Dateien aus und setzt relative Bildverweise. Sein derzeitiger CLI-Bereich ist auf TRACKS.glob('*/*.glb') begrenzt. Der Helfer wurde ausschließlich gelesen.

Eine separat geprüfte Erweiterung auf zusammengehörige Driver-LOD-Dateien wäre der vorhandene quellengebundene Ansatz. Originalbildbytes, Geometrie, Materialien, Sampler, Skins, Animationen und Node-Daten müssten nachweislich erhalten bleiben; Ressourcen- und Importbindungen müssten korrekt aktualisiert werden.

Ein bloßes Umschalten des GLTF-Importwerts von 3 auf 1 beweist noch keine gemeinsame Speicherung: Je LOD könnten weiter verschiedene extrahierte Dateien entstehen. Gemeinsame Referenzen müssten ausdrücklich hergestellt und geprüft werden.

Das ist ein Folgeansatz, keine ausgeführte Optimierung. Weder ein neues PCK noch eine neue APK oder deren Größe wurden damit erzeugt. Aktive PR567 blieb unberührt.

## 6. Tatsächlich gemessene reine Deflate-Chance

Der Hostgenerator setzt androidResources { noCompress += "pck" }. Die abgeschlossene Probe zählte ausschließlich die Deflate-Ausgabe des unveränderten PCK im Speicher; keine Ausgabedatei wurde erzeugt.

| Wert | Bytes |
|---|---:|
| Original-PCK | 479.104.212 |
| Raw-Deflate-Nutzdaten, Stufe 6, wbits=-15 | 464.252.777 |
| Gemessene Nutzdateneinsparung | 14.851.435 |
| Rechnerischer APK-Wert bei ausschließlich diesem Nutzdatenaustausch | 723.491.899 |

Der letzte Wert ist reine Arithmetik, keine gebaute APK. Die vollständige Originalausgabe der Probe ist nicht separat erhalten; die Zahlen stehen transparent in derived/REPORTED-MEASUREMENTS.json. Es wurde für diesen Bericht keine neue Probe ausgeführt.

Eine Änderung der Packaging-Einstellung benötigt außerdem eine eigenständige Android-Prüfung. Godot liest das Asset über AAssetManager und führt darin Suchoperationen aus. Die vorhandenen Tests erwarten noCompress für PCK. Es wurden keine Prüfgrenzen oder Einstellungen verändert.

## 7. Grenze der Aussage zur 512-MiB-Frage

Die bekannte Differenz beträgt 201.472.422 Bytes. Sie entspricht rechnerisch etwa 98,15 Prozent des gesamten aktuellen Szenenanteils. Diese Verhältniszahl ist nur eine Größenordnung; sie stellt keine funktionserhaltende Einsparungsmöglichkeit dar.

Die vollständige Menge eingebetteter Bilddaten in allen 205.259.530 Szenenbytes wurde bisher nicht bestimmt. Ebenso fehlen ein gesamter Referenz-/Deduplikationsplan, ein verlustfreier gemeinsamer Import aller betroffenen Texturen und eine tatsächliche kombinierte Ausgabegröße.

Eine belastbare kombinierte obere Einspargrenze oder ein Nachweis von mindestens 201.472.422 Bytes Einsparung liegt deshalb nicht vor. Der Dokumentationsauftrag hat diese weitergehende Messung ausdrücklich nicht erneut bzw. zusätzlich durchgeführt. Die vollständigen Lern-, Spiel- und Offline-Stimmfunktionen wurden nicht eingeschränkt und keine Ressourcen entfernt.

## Quellen und Reproduzierbarkeit

[sources/SOURCE-BINDINGS.json](sources/SOURCE-BINDINGS.json) bindet die relevanten Host-/Native-Dateien an ihre exakten Commits und Git-Blob-IDs sowie die gelesenen offiziellen Godot-4.6.3-Quellen an die zurückgemeldeten Blob-IDs.

Wesentliche Projektquellen:

- Host: scripts/prepare_embedded_games.py, scripts/export_embedded_game.py, scripts/tests/test_embedded_android.py, scripts/verify_unified_apk.py und config/godot-source.json.
- Native: export_presets.cfg, project.godot, ci/dual_native/aggregate.py, tools/lumo_kart_art/tracks/externalize_textures.py und die drei geprüften Löwen-Importdateien.

Der native Produzent exportiert ausdrücklich das Android-Preset. Das Preset verwendet all_resources mit ausdrücklichen Ausschlüssen unter anderem für exports, tools, scripts/tests, docs, art und evidence. Aus dieser Konfiguration wurde keine Berechtigung zur Entfernung weiterer Ressourcen abgeleitet.

[MEASUREMENT-PARAMETERS.json](parameters/MEASUREMENT-PARAMETERS.json) beschreibt die zuvor tatsächlich verwendeten Methoden und ihre Grenzen. Der erhaltene Parserpräfix ist als solcher gekennzeichnet und wird nicht als vollständiger reproduzierbarer Messrunner ausgegeben.

## Abschlussstatus

Nur dieser Bericht, erhaltene Originalausgaben, ihre Parameter und Nachweismetadaten wurden unter size-audit-work geschrieben. Keine Asset-, PCK-, APK- oder Produktionsquellenänderung; kein Repacken, Signieren oder Buildstart. FILE-MANIFEST.json und SHA256SUMS binden die abgelegten Dateien. DOCUMENTATION-WRITE-RECEIPT.json hält die vor/nach der Dokumentationsablage gelesenen Quell- und Dateistatistiken fest.
