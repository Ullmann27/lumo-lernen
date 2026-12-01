# LUMO Website V4 (Entwurf, 1. Dezember 2026)

## Welche Datei war aktueller?
- Heinz' neue Datei (SHA256 2f565741…, 6.310.885 Bytes, Titel „Die magische Lern- und Spielewelt“, „Stand: 1. Dezember 2026“) ist NEUER als V3 (SHA256 12310b7e…, 4.839.892 Bytes).
- Sie enthält alles aus V3 plus: echte Seiten für Impressum & Offenlegung, Datenschutz, Kauf-/Lizenzbedingungen, „Vertrag widerrufen“ (§ 13a FAGG), Pressroom, Bestellvorschau (deaktiviert); Trailer (24 s, lädt erst nach Klick von externem Host); pädagogische Abschnitte „Lernidee“; App-Icon; 46 statt 37 eingebettete Bilder.
- V3 hatte für Impressum/Datenschutz nur Hinweis-Dialoge.
- V4 baut deshalb auf Heinz' neuer Datei auf. Beide Originale sind unverändert (SHA256 geprüft).

## Neu in V4 (bestehende Seitenlayouts bleiben, neue Bereiche in derselben Optik)
- Start: Band „So lernt dein Kind mit LUMO“ mit bedienbarem Zehnerübergang 8 + 7 und dem 4-Schritte-Lernweg
- Lernen: „Wie LUMO jedes Fach erklärt“: Mathematik, Deutsch/Lesen/Schreiben, Englisch, Sachunterricht, Logik, Kreativ. Jeweils mit Didaktik, Aufgabentypen, Nutzen für Kind und Eltern, Lehrplanbezug AT/DE/CH, Status-Badges und 5 bedienbaren Mini-Aufgaben (Zehnerfeld, Silben bauen, Bild-Wort, Lebensräume, Muster)
- Neue Seite „Lehrpläne“: Klassenstufen-Übersetzer AT/DE/CH (HarmoS) und Fach-Tabelle mit Quellen
- Neue Seite „Warum LUMO“: 8 Unterschiede mit Status, Vergleich mit 5 Kategorien führender Lern-Apps ohne Namen, Übersichtstabelle, Fairness-Hinweis
- Neue Seiten „Barrierefreiheit“ und „KI-Transparenz & Kinderschutz“
- Impressum ergänzt: Tabelle der Pflichtangaben mit Platzhaltern, Verbraucherschlichtung, kein Link auf die abgeschaltete OS-Plattform, Urheberrecht und Bildnachweis
- Datenschutz ergänzt: Kontakt, Hosting, Trailer/CloudFront, Aufgabenbeispiele, Lern-App, Beschwerde bei der DSB
- Navigation: + Lehrpläne, + Warum LUMO; Footer: + Lehrpläne, Warum LUMO, Barrierefreiheit, KI-Transparenz
- Bewegung reduzieren wird respektiert; keine Cookies, kein Speicher, keine neuen Netzwerkzugriffe
- noindex/nofollow bleibt (nicht veröffentlicht)

## Tests (jsdom, Node)
- Alle 20 Routen rendern ohne JS-Fehler; alle 5 Mini-Aufgaben reagieren richtig auf richtige und falsche Antworten (test: nodetest/test.js)
- Headless Chrome 412 px (mit „Bewegung reduzieren“, daher statische Endzustände): 4 Screenshots, visuell geprüft. Chrome hing zwischendurch, solange /home/box voll war.
