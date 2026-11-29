# LUMO Kart: Flutter-/Android-Vorprüfung

## Ergebnis am 29.11.2026

Der eigene Flutter-Kandidat `8505ad23103e44896a3db0d34f7039f70e96c848` bestand [Run 46299102265](https://github.com/Ullmann27/lumo-lernen/actions/runs/46299102265): 81 bestehende Flutter-Tests aus neun gezielten Dateien sowie 151 native und Export-Vertragsprüfungen. Der aktuelle 20-Strecken-Katalog wird weiterhin durch exakte Mengengleichheit geprüft. Die erste Ausführung auf 3eb33999 hatte genau einen Fehler, weil dieser bestehende Vertrag noch 14 IDs erwartete; der Test wurde an die sechs tatsächlich hinzugekommenen IDs angepasst.

Die Flutter-Analyse meldete 0 Fehler, 5 Warnungen und 306 Hinweise. Sie lief mit den unveränderten, auch im vollständigen Projektworkflow verwendeten Optionen `--no-fatal-infos --no-fatal-warnings`. Der bestandene Befehl bedeutet daher keinen warnungsfreien Quellstand. Der vollständige Original-Analysebericht ist unten verknüpft.

Der aktuelle Godot-Pin bleibt `a67345d72a5c055d56fa4447c964a02deddc564e`, Engine 4.6.3. Beide APK-Anforderungsdateien und `pubspec.yaml` mit 0.15.21+2104 wurden nicht verändert; Vorher-/Nachher-SHA256-Prüfungen bestätigen das. Diese Vorprüfung aktiviert keine noch ungeprüften neuen Fahrzeugassets.

## Tatsächlich geprüft

| Prüfung | Befund | Original |
| --- | --- | --- |
| Flutter-Freundeduell, Elternfreigaben, Spielrückkehr, Lebenszyklus und Datensicherung | 81Tests bestanden | [Flutter-Tests](evidence/android_preflight_8505ad23/host/FLUTTER-HOST-TESTS.txt) |
| Vollständige Quellanalyse mit bestehender Projektpolitik | 0 Fehler, 5 Warnungen, 306 Hinweise | [Analyse](evidence/android_preflight_8505ad23/host/FLUTTER-ANALYSIS.txt) |
| Native Geistregeln/Rückkehr und Android-/Export-Schutzverträge | 151Tests bestanden; der Kotlin-Compiler war vorhanden und wurde für die tatsächlichen JVM-Verträge verwendet | [Vertragstests](evidence/android_preflight_8505ad23/native/NATIVE-EXPORT-CONTRACTS.txt) |
| Gepinnte Godot-AAR | 101.344.186Bytes, veröffentlichte Maven-Prüfsumme verglichen, ZIP vollständig gelesen, tatsächliche Hostklassen vorhanden | [AAR-/SDK-Bericht](evidence/android_preflight_8505ad23/native/ANDROID-PREFLIGHT.json) |
| ARM64 und x86_64 | Je drei ELF-LOAD-Segmente mit 16384 Byte Ausrichtung, korrekte 64-Bit-Maschinenkennung | Derselbe Bericht |
| Android-Werkzeuge | API36-Plattformdatei vorhanden und gehasht; BuildTools 36.0.0, `aapt version`, `apksigner version`, exakte Godot-Binaryversion tatsächlich geprüft | Derselbe Bericht |
| Pin-/Versionsschutz | Alle vier geschützten Dateien bytegleich | [Hashes](evidence/android_preflight_8505ad23/native/UNCHANGED-SOURCE.sha256) |

Die AAR stammt aus dem exakten vorhandenen Hostkoordinatenwert `org.godotengine:godot:4.6.3.stable`. SHA256: `9589a935fa0d21b829adc9fd946b22af4d42577676410e4c2faa9a89d1914ef6`. Die ARM64-Godot-Bibliothek hat 70322664 Bytes und SHA256 `b4085c7f15575246530474b1fa4291c70e4a8177173d2d6fc597300208cac282`; die x86_64-Bibliothek hat 73254912 Bytes und SHA256 `10c34d99e5a0e5bfa90f54c42d71b65c841596c4f5b9c6163c3cf0d63a4e45f5`.

## Noch nicht durch diese Vorprüfung belegt

Es wurde kein neues PCK exportiert und keine APK gebaut, signiert, installiert oder veröffentlicht. Die geprüften Export-Schutzfälle verwenden ihre bestehenden kontrollierten Fixtures; sie ersetzen keinen Export des späteren tatsächlichen Kandidaten. NDK-Installationsverträge wurden geprüft; eine neue tatsächliche NDK-Installation war nicht Teil dieses begrenzten Laufs. Es gab keine Android-Emulator-Tour, keine Update-/Signaturabnahme des neuen Spiels und keine Fold7-Leistungsmessung.

Der endgültige APK-Bau verwendet weiterhin den [vorbereiteten Buildpfad](ANDROID_BUILD_PLAN.md) mit vollständig verpflichtenden ursprünglichen Gates. Erst der kohärente geprüfte Godot-Kandidat wird auf unserem isolierten Zweig gepinnt. Neue APK-Version, identischer Familien-Testschlüssel, tatsächlicher PCK-Inhalt, ARM64-Paket, Emulatorablauf, Datenerhaltung und öffentlicher direkter Download müssen dann neu belegt werden.

## Konkreter bevorstehender Asset-Integrationspunkt

`scripts/export_embedded_game.py` bindet `assets/kart/production/meshy/manifest.json` bisher an SHA256 `763df5822780b995ceff8b87d927341374141fb3aa8b3a3d6dda4add49c25f31`. Jede manifestierte GLB wird anhand Byteumfang/SHA256 und jede generierte PNG anhand der tatsächlich eingebetteten Bildbytes geprüft. Freigegebene neue R02-Hüllen brauchen ein entsprechend aktualisiertes Godot-Manifest und dessen ausdrücklich geprüften neuen Hash im isolierten Flutter-Exporter. Unbekannte oder modifizierte Importausgaben bleiben blockiert; die Bereinigung darf keine pauschale Freigabe erhalten.

## Reproduzierbare Provenienz

[Manifest](evidence/android_preflight_8505ad23/provenance.json) nennt die beiden Originalartefakte, Archivgrößen, Archiv-SHA256 und die Hashes jeder unverändert übernommenen Datei. Die Berichte wurden aus den echten Archiven gelesen; keine Testergebnisse wurden aus Erwartungen erzeugt.
