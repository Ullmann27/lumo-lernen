# LUMO Kart: vorbereiteter Android-QA-Zweig

Dieser separate Quellcheckpoint baut auf dem tatsächlich geprüften
Flutter-Refresh-Stand `f2ced55480bf893e5422dc5fd10e303be5e67ddc` auf.
Er ergänzt die sechs fehlenden Anzeigenamen der vorhandenen und neuen
Godot-Strecken im Freundesgeist-Dialog.

## Tatsächlicher Ausgangspunkt

- Flutter-Basisversion: `0.15.21+2104`.
- Bisheriger eingebetteter Godot-Pin: `a67345d72a5c055d56fa4447c964a02deddc564e`.
- Enginevertrag: Godot `4.6.3`.
- Hauptzweig beim Audit: `b24474875fe6eb02d4de01030eab9fa4a4aa6007`.
- Neuer Kart-Quellkandidat: Godot-QA-Zweig `feature/apex-tiefenrausch-qa-20261129`;
  dessen aktueller Lauf muss gesondert bewertet werden.

Die Dart-Änderung ist ein vorbereiteter Integrationsschritt. Ihre zwanzig
Kennungen und sechs ergänzten Namen wurden gegen die tatsächlichen
Godot-Kursdefinitionen geprüft. Die anschließende tatsächliche Vorprüfung auf `8505ad23103e44896a3db0d34f7039f70e96c848`
bestand 81 Flutter- und 151 native/Export-Vertragsprüfungen sowie die Prüfung
der echten Godot-AAR und des Android-SDK. Der [Vorprüfungsbericht](ANDROID_PREFLIGHT.md)
enthält die Originaldateien und benennt fünf Analyzer-Warnungen und 306 Hinweise;
PCK-Export, APK und Android-Laufzeit wurden dabei noch nicht geprüft. Der unveränderte bisherige Pin ist keine Aussage über
die Integration der neuen Strecken in eine APK.

## Nächster konkreter Build

Nach Auswahl eines ausreichend geprüften Godot-Commits werden auf diesem
eigenen Zweig der exakte Pin, die beiden APK-Anforderungsdateien und die
Version gemeinsam aktualisiert. Bei freigegebenen geänderten Meshy-Hüllen werden zuvor deren exakte GLB-/PNG-
Manifeste und der gezielt gebundene Manifest-Hash im Exporter aktualisiert;
unbekannte Importausgaben bleiben blockiert. Die nächste freie Versionsnummer ist
unmittelbar vorher erneut am tatsächlichen Refresh- und Veröffentlichungsstand
zu prüfen.

Die bestehende Pipeline `.github/workflows/lumo-intelligence-2-0.yml` wird
für diesen eigenen Zweig freigeschaltet. Ihr Auslöser bleibt die konkrete
APK-Anforderung. Die bestehenden Pflichtprüfungen für Flutter, Godot,
APK-Identität, PCK-Engineversion, Signatur, Sicherung, Update und die echte
Android-Tour bleiben Voraussetzung der Auslieferung.

Die Produktionskette verwendet `scripts/build_unified_apk.sh` und das
Exportskript `scripts/export_embedded_game.py` mit dem exakten Godot-Pin.
Der Android-Host bindet `org.godotengine:godot:4.6.3.stable` ein; das
Godot-Projekt wird als PCK in die einheitliche Flutter-App exportiert.
Die vorhandene ABI-Aufteilung liefert eine signierte ARM64-Test-APK
und einen dazugehörigen x86_64-Emulatorkandidaten.

Eine neue APK ist aus diesem Vorbereitungsschritt noch nicht entstanden.
Die spätere Übergabe muss den tatsächlich gebauten App-Commit, Godot-Pin,
Versionscode, Signaturfingerabdruck, APK-SHA256, Android-Prüfbericht und
den verifizierten direkten APK-Link nennen. Desktop- und Emulatorwerte
sind keine gemessene Fold7-Leistung.
