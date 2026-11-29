# Reproduzierbarer Android-Baupfad für den Kart-Kandidaten

Stand: 29. November 2026. Dies ist die vorbereitete Build-Verbindung; eine neue APK wurde mit diesem Commit noch nicht gebaut.

## Getrennte Quellen und unveränderte Signatur

Der eigene Flutter-Zweig `feature/apex-tiefenrausch-android-qa-20261129` basiert auf `f45ed26c74d4d450b7e81dac15625f6e94750af3`. Seine Quell-, Versions- und Anforderungsdateien bleiben hier unverändert: `0.15.21+2104`, native Quelle `a67345d72a5c055d56fa4447c964a02deddc564e`, Engine `4.6.3`.

Der vorbereitete Workflow akzeptiert ausschließlich diesen zusätzlichen eigenen Zweig. Ein Bau startet weiterhin erst durch eine Änderung an `config/intelligence-2-0-apk-request.json`. Die endgültige neue Version, beide Build-Anforderungen und der vollständige geprüfte Godot-Commit werden zusammen gebunden. Die getrennte R02-Hüllenentwicklung ist nicht Teil der aktuellen Produktquelle und darf vor ihrer eigenen Abnahme nicht über den Pin aktiviert werden.

Die Ausgabe bleibt eine einzelne signierte ARM64-Test-APK für `dev.ullmann.lumo.lumo_lernen.coachpreview`. Der erwartete Testzertifikat-Fingerabdruck lautet `a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702`. Dies ist die vorhandene Testsignatur und keine Play-Produktionssignatur.

## Tatsächlich vorhandener Build- und Abnahmepfad

Der vorhandene Workflow `.github/workflows/lumo-intelligence-2-0.yml` führt unverändert die fokussierten Lerntests, vollständige Flutter-Suite, nativen JVM-Verträge, vier native Godot-Prüfgruppen, den Paketbau und die Android-Emulator-Tour aus. Die Veröffentlichung hängt weiterhin von allen sechs erfolgreichen Jobgruppen ab. Es gibt keinen neuen bedingungslosen Veröffentlichungsjob.

Flutter `3.44.9`, Java `17`, Android API/Build-Tools `36/36.0.0`, NDK `28.2.13676358` und Godot `4.6.3` bleiben festgelegt. Das offizielle Linux-Enginearchiv wird gegen SHA-256 `d0bc2113065e481c9c2c2b2c37daa4e8be3fe9e27f0ab9ab0b6096e9a37907f3` geprüft. Der native Host verwendet die bestehende AAR-Version `4.6.3.stable`.

`scripts/build_unified_apk.sh` exportiert das PCK aus dem ausdrücklich gepinnten Godot-Checkout und baut getrennte ARM64- und x86_64-Pakete. `verify_test_apk_candidate.py` vergleicht tatsächliche APK-Bytes, Signatur, Flutter-Commit, Version, Godot-Commit und identische PCK-Hashes beider ABI-Pakete. Der Laufzeitprüfer liest das PCK aus der erzeugten ARM64-APK. Die Emulator-Tour startet das dazu identische x86_64-Paket und behält die vorhandenen Lern-, Backup- und Updateprüfungen.

Der bisherige native Pin ist ein Vorfahr des aktuellen Kart-PR-Quellstands `7f6c33517f842bb45875c7f04bf6cbf0a6208744`. Der am 29. November gelesene fremde Refresh-Head `f53f28ce772521a67fe707e29136048897a696e9` enthält danach vier zusätzliche Dokumentations-/Art-Auftrags-/separate Fleet-Review-Commits; keine abweichenden Produkt-GLBs oder geänderten Meshy-Manifeste. Fremde Zweige bleiben unverändert.

## Nachweisgrenzen und Übergabe

Der bestehende Host-/Export-Vorlauf [46299102265](https://github.com/Ullmann27/lumo-lernen/actions/runs/46299102265) prüfte 81 Host-/UI-/Speicherfälle und 151 native/exportbezogene Fälle. Er ist ein früherer Vorlauf, kein APK-Nachweis dieses zukünftigen Kandidaten.

Der bestehende Export verifiziert weiterhin das ursprüngliche Meshy-Manifest und jede darin benannte GLB-Datei. Die neue getrennte LOD-Vertragsprüfung liegt als zusätzlich getestetes Werkzeug vor; sie aktiviert keine ungeprüften Hüllen. Ein späterer R02-Export benötigt sein tatsächliches neues, ausdrücklich geprüftes Manifest.

Erst nach erfolgreichem neuen Bau und vollständiger Tour wird das unveränderte ARM64-Paket als neue unveränderliche GitHub-Testvorabversion veröffentlicht. Der vorhandene Publikationsschritt lädt die öffentliche HTTPS-Datei erneut und vergleicht ihren SHA-256. Ein konkreter neuer Downloadlink wird erst aus dieser tatsächlichen Ausgabe übernommen.

Desktop-Fahrten, emulierte Android-Starts und manuell getaktete Aufnahmebilder belegen keine 60 FPS auf einem physischen Fold7. Die vorhandene stationäre Rendererprobe schaltet Rennphysik aus und misst 30 gezeichnete Frames einer einzelnen Ansicht. Flutter-HWUI-Zeiten sind keine Godot-3D-Framezeiten. Die bisher gelieferten Kart-Videos sind 1280×720 bei 15 Bildern je simulierter Sekunde und ohne Ton. Physische Gerätegeschwindigkeit, thermische Dauerlast und hörbare Audioabnahme bleiben gesonderte Prüfungen.
