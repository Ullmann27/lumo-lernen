# LUMO News · Magazinarchiv
## Produktstand
Hauptmenü → LUMO News → neueste Ausgabe oder ältere Ausgabe. Woche und
Veröffentlichungsdatum sind redaktionelle Angaben; Woche 01 bezeichnet die
erste Magazinausgabe, nicht die ISO-Kalenderwoche. Das blaue 20-Seiten-Heft
vom 06.12.2026 ist vollständig und offline als Magazinseiten plus Lesetext
enthalten. Die eingebetteten PDF-Links werden in der Bildansicht nicht
ausgeführt. Die PDF-Originale bleiben in der privaten Redaktion.
## Neue Ausgabe übernehmen
1. Erst das deutschsprachige PDF im Wochenlauf fertigstellen, Quellen und
   alle gerenderten Seiten prüfen. Keine Teilausgaben importieren.
2. In einem privaten, autorisierten Host-Arbeitszweig:
   `python3 scripts/import_lumo_news.py /pfad/zur/ausgabe.pdf --assets assets/lumo_news --number 2 --date 2026-12-11 --title "Neuer Titel"`
   Der Import braucht PyMuPDF und Pillow. Er hängt nur die nächste Nummer an.
   Er überschreibt keine ältere Seite, prüft Text und aktualisiert erst am
   Ende den Katalog. Kontrolliere den Diff: alte Seiten und alte Einträge
   müssen bytegleich bleiben.
3. `python3 -m unittest discover -s scripts/tests -p test_import_lumo_news.py`
   und `flutter test test/home_lumo_news_test.dart`. Danach gelten weiter
   die regulären Quell-, APK-, Signatur-, Installations- und Geräteprüfungen.
4. App-Stand erst nach erfolgreichem Build und auf dem Gerät bestätigtem
   Öffnen melden. Gegenwärtig sind Ausgaben **App-Assets**: Es gibt keinen
   Server-Abruf und daher keine Heftaktualisierung in bereits installierten
   Apps ohne ein neues App-Update. Wochen-PDFs werden unabhängig davon
   privat hier geliefert. Der Archivbestand bleibt bei einem App-Update
   erhalten, sofern jeder neue Build den weitergeführten Katalog enthält.
