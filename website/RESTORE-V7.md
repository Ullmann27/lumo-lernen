# LUMO Website V7 – interaktive Entdeckerwelt
Interner Vorschau-Quellstand, keine öffentliche Veröffentlichung. Die originale V6 bleibt bytegenau erhalten; V7 ergänzt CSS, JavaScript und Wissenskatalog, ohne Originalcode zu entfernen.

## Reproduzierbarer Build
Aus dem Repository-Stamm, bei lokal verfügbarem Original-Git-Blob:
```sh
python3 website/src/v6/restore_v6.py website/dist/LUMO-Website-V6.html
python3 website/src/v7/build_v7.py website/dist/LUMO-Website-V6.html website/dist/LUMO-Website-V7.html
sha256sum website/dist/LUMO-Website-V7.html
```
Erwartet: `f252f774fca8d7b2531b743def29ca4250b424cd95caeea3542f15ea1f483dac`.

Die historische website/index.html bleibt Medienreferenz; der Auslieferungsstand ist das erzeugte vollständige HTML in dist. Die Übertragung des 6,4-MB-Blobs über den Connector schlug fehl, daher wird der reproduzierbare Quellcode gesichert.

## Änderungen
- 46 Wissenseinträge mit Suche, Kategorien, Vergleich, Quiz und lokalem Sitzungsfortschritt.
- Vier bedienbare Lernmodelle.
- Zwölf schematische Kart-Vergleichsmodelle mit den vorhandenen Katalogwerten.
- Bewegungsreduktion, responsive Gestaltung; keine zusätzlichen externen Netzwerkanfragen.
- Sprecherfunktion nur soweit eine lokale Browserstimme verfügbar ist.
- Browserprüfungen in vier Größen: siehe src/v7/test-report.json. Keine Android-Abnahme, keine Nachweise zu Lernwirksamkeit.
- Katalog ist ein Ausgangsbestand, keine vollständige Abdeckung. Fachredaktion, Lernplanabgleich, reale 3D-Modelle und Geräteprüfung bleiben offen.

## Browserprüfung
```sh
python3 website/src/v7/test_v7.py website/dist/LUMO-Website-V7.html
```
Voraussetzungen: Python mit Playwright und Chromium unter /usr/bin/chromium.
