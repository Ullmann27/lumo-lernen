# Zehner-Werkstatt: unabhängiger Quellenreview und Testentwurf

Ziel: Host `d079573df7c4b25fe2483c765596c943a852ac3e`, Tree `b92e4fc0494571fcb77a831347086516208411d8`, ab dem bestehenden Host2f8.

## Status

Der Quellenreview wurde um den ausdrücklich freigegebenen reinen Dart-Lauf ergänzt: **1.361 Prüfungen bestanden, 0 Fehler**, Original40/Kandidat40. Beide neuen Testdateien wurden mit dem vorhandenen Original-Dart-SDK formatiert und erneut ohne Formatabweichung geparst. Der Widgettest ist weiterhin **nicht ausgeführt** und **nicht vom Flutter-/Dart-Analyzer typgeprüft**. Kein Widget-/APK-Nachweis. Keine vorhandene Testdatei, Erwartungszahl, Produktdatei oder Buildroute wurde verändert.

## Gelöste Anschlussfragen

- Der typisierte `WorkshopPlaceValueModel` begrenzt die Zahl auf10–99 und bindet konkret34. Kein Parsen didaktischer Werte aus Erklärungstext.
- `LumoPlaceValueWorkshop` sitzt im bestehenden `WorkshopVisualModel`-KeepAlive und dessen `KeyedSubtree`. Scrollzustand und Reset verwenden denselben Eigentümer.
- Die vorhandene Darstellung berechnet ihre Höhe aus endlicher Breite und Inhalt. Ihr `Expanded` liegt in einer horizontalen `Row`; die vertikal unbeschränkte Guide-ListView führt im gelesenen Code zu keiner vertikalen Flex-Infinity-Anforderung. Das ersetzt den neuen Widgetlauf nicht.
- `reduceMotion:true`, `sounds:false`, keine externe Lesson und kein Evidenzcallback. Die Standard-Lesson erzeugt intern ein lokales Transferergebnis für61; dieses wird nicht an den gemeinsamen Profil-/Reward-Writer übergeben.
- Profilwechsel entfernt den gesamten Guideinhalt. Die vorhandene ZehnerView räumt Listener, vier Animationscontroller, zwei Timer und den LumoController auf.
- Alternative Erklärungen bleiben getrennt von der Hauptschrittfolge. Fehlerhinweise verwenden dieselbe Normalisierung wie der richtige Antwortvergleich, geben bei richtigen Antworten null zurück und nutzen für unbekannte Eingaben den allgemeinen Hinweis. Es wird keine Diagnose aus dem Antworttext erzeugt.

## Gezielte neue Prüffälle

Die neue Datei ergänzt7 Fälle:2 Datentests und5 Widgetausführungen (darunter2 reale Breiten). Sie erhöht keine alten Zählwerte.

1. Explizite34-Bindung und Abweisung9/100;52 bleibt richtig,25 und7 bleiben falsch.
2. Normalisierte spezifische Hinweise, richtige Antwort ohne Fehlerhinweis, leere Antwort und unbekannte Antwort.
3. Originalmodell in unbeschränktem Scrollinhalt bei320dp/Text2 und840dp/Text1; echte48dp-Aktionen, Zählen, Reset, Flags und Abbau.
4. Echte Guide-Route: Zustand nach Scrollen erhalten;34 bleibt beim Öffnen/Bündeln34. Danach Transfer61 bauen, falsche Erklärung verwerfen, richtige Erklärung nur als bereits unterstütztes lokales Ergebnis. Vollständige Journal-/Scene-/Skills-/Daily-Serialisierung, Sterne, XP, Klasse und SharedPreferences bleiben unverändert.
5. Profilwechsel entfernt Modell und interaktive Guidecallbacks; anschließend noch Timer-/Asyncturns drainen.
6. Alternative Erklärung tatsächlich öffnen; spezifische Fehleranzeige nach Bearbeitung zurücknehmen; leere und richtige Eingaben korrekt unterscheiden. Kein selbstständiger Fortschrittsschreibpfad.

Der Entwurf verwendet den vorhandenen `learning_workshop_model_harness.dart` und die echten Widgets/Controller. Keine neue Fakeproduktion und kein Absenken vorhandener Grenzen. Der SharedPreferences-Vergleich kann echte noch nicht abgeklungene Fixture-Schreibvorgänge aufdecken; ein solcher Befund muss durch Ursachenanalyse der Fixture geklärt werden, nicht durch das Entfernen der Schreibfreiheitserwartung.

## Spätere Ausführung im freigegebenen Slot

Die Datei gehört nach bestätigter Integration unter `test/learning/learning_workshop_place_value_continuity_test.dart`. Erst dann den normalen bestehenden Flutter-Analyzer und die gezielte Testdatei ausführen. Vorhandene Modell-/Navigationstests bleiben zusätzlich erforderlich. Die bisherige8-Modell-/40-Guide-Inventur darf nur anhand der explizit bestätigten neuen IDs erweitert werden; dieser Entwurf ändert sie nicht.

## Ergänzter reiner Dart-Prüfer

Unter `pure_dart/` liegen der separate Original-/Kandidaten-Abhängigkeitssatz (25 Dateien je Seite), der inhaltsbezogene Prüfer und ein Quellhash-gebundener Ausführungswrapper. Alle 50 kopierten Dateien sind bereits an den jeweiligen vollständigen Git-Blob und SHA-256 gebunden. Der reine Dart-Prüfer wurde tatsächlich am exakten d079-Katalog ausgeführt: Exit0, 1,157s, maximal255.712KiB Kindprozess-RSS. Alle50 Eingabedateien wurden vor und nach dem Lauf überprüft. Sein genauer Umfang und Originalbelege stehen in `pure_dart/README.md` sowie `pure-run-d079-v1/`. Kein zusätzliches Negativ-Mutationsprogramm und keine Flutterengine wurden gestartet.
