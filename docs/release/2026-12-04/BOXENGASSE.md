# LUMO 2125 · Prüfstand vom 4. Dezember

**Interner Kandidat. Keine öffentliche Freigabe.** Basis ist der korrigierte Escape-Room-Startplan aus 1e33ce2e951e1babfe182e2bb79aebc4baa30bb4. Godot ist auf 8b761dc97869df0d405e3347852c96528c6a7509 festgelegt. Der ältere Kart-Zweig #259 ist bereits Vorfahr der nativen Basis. Die Versionsreservierung ist kein Buildnachweis.

## Was sich ausprobieren lässt

1. Mit einem neuen Testprofil die Begrüßung öffnen, drei verschiedene Sterne antippen und vor- und zurückblättern. Wiederholte Berührungen zählen einmal. Überspringen muss auch ohne Sterne gehen. Das verändert den Lernstand nicht.
2. Auf der Startseite bei der App-Erklärung die leise Musik einschalten. Vorlesen, Wechsel in eine Aufgabe, Rückkehr, Hintergrund und Neustart prüfen. Die vorhandene Musik und globale Stummschaltung bleiben erhalten.
3. Hilfe öffnen. Ohne konfigurierte Adresse bleiben die Webknöpfe verborgen. Für den nächsten Build die endgültige HTTPS-Adresse als LUMO_WEBSITE_URL setzen. Startseite und #anleitung mit und ohne aktive Elternsperre ausprobieren.
4. Spiele → Lumo Kart → Garage. Das gewählte Auto erneut antippen oder Licht und Kamera öffnen. Sonnenpass, Polarlicht und Vulkaninsel vergleichen. Teile wechseln, Vorschau abbrechen, speichern und zurückkehren. Sterne, Kart und Fahrer prüfen.
5. In der Streckenwahl der Karte mit dem Finger folgen. Im Training Bergwelt auf der erhöhten linken Spur den Wolkenturbo entdecken. Die andere Spur bleibt frei. Rennen und Zeitfahren erhalten diesen Bonus nicht. Die Lichtbögen auf hohen Einstellungen markieren reguläre Turbofelder.
6. Auf Apex-Lagune und Tiefenrausch Startposition, Vorschaubild, Bildzeiten, Looping, Items und Rückkehr testen. Helle und reduzierte Darstellung prüfen.

## Offene Freigabeprüfungen

- APK und Signatur dem exakten Quellstand zuordnen. Neuinstallation und Update mit erhaltenen Profilen, Sternen, Schreibtrainer und Journal auf Fold7 und Tablet testen.
- Mathe, Deutsch, Lesen, Englisch, Sachunterricht, Logik und Kreativ nach Klasse stichprobenartig mit richtiger und falscher Antwort, Erklärung, Transfer und gespeichertem Fortschritt prüfen. Für eine Vollabnahme auch die Katalogprüfung und die Zuordnung aller Lernführungen dokumentieren.
- Jump & Run bis in die Strecke, Quizshow bis zur Auswertung, Cards und Escape Room bis zum Abschluss spielen. Alle weiteren sichtbaren Portale auf Start und Rückkehr prüfen.
- Dauerlast und Wärme messen. 60 Bilder pro Sekunde entsprechen rund 16,7 ms pro Bild. Ohne Messung keine Leistungszusage.
- Vor Veröffentlichung Zielpaket, Store-Bundle, Kinderdatenschutz, externe Links, Medienrechte und tatsächlich angebotene Preise prüfen. Diese Änderung veröffentlicht nichts.

## Lokale Befunde vor dem Android-Bau

- Flutter 3.44.9. 74 gezielte Tests zu Lernwahl, Lernwerkstätten, Nachhilfe, Quiz, Portalzielen, Hilfe, Musik und Einführung bestanden. Nach der letzten optischen Anpassung wurde die Einführung nochmals geprüft und als echtes Widget gerendert.
- 238 Aufgabenfamilien, 7.616 Stichproben ohne gemeldete Vertragsverletzung. Separater Inhaltslauf mit 43.691 Aufgaben und 31 geführten Antwortschritten bestanden. Die Mengen können sich überschneiden. Keine vollständige pädagogische Einzelabnahme.
- 60 Katalogaktivitäten und 134 Sachunterrichtsfragen strukturell geprüft. 40 Tests der Android-Startdiagnose bestanden.
- Godot 4.6.3 ohne Bildausgabe. Nach Anpassung der Kameraposition 108 Garagenprüfungen und 88 Querformatprüfungen bestanden. Weitere Läufe prüften 330 sichtbare Bedienelemente und 383 Bedingungen der Streckenauswahl. Das sind keine Messungen auf einem Android-Gerät.
- Eine ältere Quellenprüfung erwartet ausdrücklich den archivierten Stand 2af31706 und dessen R02-Dateipfade. Diese Prüfung ist auf diesem Zweig nicht erfüllt. Die aktuelle Fahrzeugdarstellung muss anhand der tatsächlich geladenen Modelle beurteilt werden.

## Fahrten und Dschungelfinale

Die automatisierten Godot-Fahrten durch Apex-Lagune und Tiefenrausch endeten nach je zwei Runden ohne Rücksetzung. Tiefenrausch durchlief beide Loopings und benutzte ein Item. Der Gameplay-Test zu Items und Fahrmechanik bestand 221 Prüfungen. Die Läufe verwendeten keine Android-Grafikausgabe.

Die Logik- und Szenenprüfungen aller drei Escape-Räume bestanden. Beim Beenden meldete Godot noch belegte Ressourcen. Die Speichernutzung nach wiederholtem Öffnen ist auf einem Gerät zu prüfen. Cards-Durchspiel, Cards-Vorspann, Quizstudio-Rückkehr und die Flow- und Loop-Tests von Lumo Run bestanden.

Im Dschungelfinale kam die Ansage bei schneller Fahrt erst 2,8 Sekunden vor dem Ziel. Sie erfolgt jetzt auf der sicheren Ausfahrt der Mine. Der isolierte Nachtest ergab 3,3 Sekunden und bestätigte das Speichern und erneute Laden des Bestzeitgeists. Streckenlänge und Ziel bleiben unverändert.

## Nachprüfung der Strecken

Godot 4.6.3 ohne Grafik. Alle 137 Finale-Prüfungen nach Korrektur der Sprungplanung und eindeutiger Benennung der Landemarken bestanden. Die Lichttore in Zauberwald und Bergwelt wurden auf Treffer, Verfehlen und Rundenwechsel geprüft. Im simulierten Rennen bestanden 42 Prüfungen auf beiden Strecken. Längste gemessene Pause zwischen Ereignissen 3,9 bzw. 5,5 Sekunden. Gerätetest und Grafikabnahme stehen aus.
