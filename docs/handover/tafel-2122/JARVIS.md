# Übergabe von Baby-LUMOs Tafel an Jarvis / GitHub Copilot

Heinz übergibt die Fertigstellung der installierbaren internen Android-APK an den im LUMO-Projekt arbeitenden Jarvis. Projektstand vom 3. Dezember 2026. Übernimm die APK-Produktion als einziger Build-Verantwortlicher. Lies zuerst die aktuellen AGENTS.md und CLAUDE.md beider Repositories sowie das APK-Profil. Lies die Remote-Köpfe beider Plattformen und die laufenden Builds neu, bevor du etwas schreibst.

## Übernahme

| Projekt | Zweig und Draft | Geprüfter Produktcommit |
|---|---|---|
| Flutter | `claude/lumo-120min-candidate-8vwv09`, [PR 607](https://github.com/Ullmann27/lumo-lernen/pull/607) | `f4bf3750f502f751ff6f9973471bb5d3f64b6920` |
| Godot 4.6.3 | gleicher Zweig, [PR 258](https://github.com/Ullmann27/lumo-godot/pull/258) | `cbce52d57f0d499a3f13fc7149a75a4af232ea49` |

Flutter bindet genau diesen Godot-Commit in `config/godot-source.json`. Die Versionsreservierung und der Buildauftrag stehen noch auf 2121. Nimm zum Bauen den abgestimmten neuen Quellstand einschließlich dieser Übergabe. Das vorhandene Paket 0.15.23+2121 bleibt der Update-Vorgänger.

## Was das Kind jetzt ausprobieren kann

- Startseite öffnen, die Bereiche wechseln und zur Startseite zurückkehren. Die Flutter-Navigation spielt keine Musik. Die Menüs des nativen Hubs und die Kart-Garage starten ebenfalls keine Musik. Die Rennstrecken haben weiter ihre Musik und eigenen Effektlautstärken.
- In der regulären Lernansicht „Hilf mir“ antippen. Die gemeinsame Tafel öffnet ein eigenes Fenster. Sie zeigt die laufende Aufgabe und bietet fünf freiwillige Fragen an. „Nächster Hinweis“, „Langsam wiederholen“, Schließen und die Android-Zurück-Aktion sind angeschlossen. Die fachbezogenen Materialhilfen in der Aufgabe sind weiterhin erreichbar.
- Beispiel aus Klasse 2 „Minus bis 20“, 13 − 5. Drei Steine weglegen, „Hilf mir“ wählen und „Wie geht mein Versuch weiter?“ antippen. Der Text bezieht sich auf genau die drei weggelegten Steine. Jedes Antippen eines Steins an der Tafel ändert dieselbe Materialauslage in der Aufgabe. Die Lösung gibt das Kind selbst ein. Hochkant und quer sowie ein Größenwechsel auf 690 dp sind im Flutter-Test gelaufen.
- Die Nase des Original-Baby-LUMO wurde am 3D-Netz geformt. Bei Zeigegesten verwendet der Renderer die am Originalmodell ausgearbeiteten Armposen. In der Frontansicht sind Schnauze und Mund sichtbar. Die Tafel wertet ausschließlich die hörbare eigene Wiedergabe für Mundbewegungen aus. Lautsprechertest und optische Abnahme während des Sprechens auf Android stehen aus.

| Bildschirmbeleg | Hochkant | Querformat |
|---|---|---|
| 2120 nach „Hilf mir“ | [1080 × 2400](2120-hoch.webp) | [2400 × 1080](2120-quer.webp) |
| Neuer Stand nach drei weggelegten Steinen | [1080 × 2400](neu-hoch.webp) | [2400 × 1080](neu-quer.webp) |

[Direkter Figurenvergleich im Flutter-Renderer](figur.webp) · [Hörprobe für den Stand nach drei von fünf Steinen](../../../assets/audio/voice/lumo_free/free_e5ddb5d4bf7d2af7.m4a). Die Bildschirmbilder stammen aus dem echten Lernwidget mit Flutter-Testoberfläche. Die Hörprobe ist eine der neun neuen lokalen AAC-Dateien. Der bestehende lokale Generator verwendete das projektgebundene Supertonic-3-Preset F2, 8 Schritte und Tempo 0,98. Archiv und Preset wurden gegen die SHA-256-Werte aus dem Projekt geprüft. Aus den dekodierten AAC-Aufnahmen erzeugte Rhubarb 1.14.0 phonetische Mundformen mit 20 Werten pro Sekunde. Katalog und einzelne Audio-Prüfsummen stehen in `assets/audio/voice/lumo_free/catalog.json`. Insgesamt 53,7 Sekunden und 333.359 Byte für die neun AAC-Dateien. Es fielen keine externen Generierungsgebühren an.

## Lokale Nachweise und Grenzen

- Fünf Flutter-Musiktests einschließlich alter Einstellungen, Navigation und Wiederkehr bestanden. Neun Tests für die kleine Figur, Wischen und Eingabe in der echten Aufgabe bestanden. Die neue Fensterprüfung für 13 − 5 hat beide Ausrichtungen, Faltgrößenwechsel, Stein zurückholen, Wiederholen, Schließen und Wiederöffnen bestanden. Sie lässt sich mit `flutter test test/learning/lesen_minus_bildvergleich.dart --plain-name 'Unterricht Minus'` wiederholen.
- 65 gezielte Tests über Nachhilfe, fachliche Erklärweisen, vorhandene Sprachregeln und den echten Übungsablauf bestanden. Der lokale Analyzer meldete keine Fehler. Er meldete vier Warnungen und weitere Hinweise im Gesamtprojekt.
- Godot 4.6.3 meldete im Kart-Musiktest 278 bestandene Prüfungen. Der Audiomischer lieferte in der Garage für 7.938 gemessene Frames Spitze und RMS jeweils null. Vier Rennmusikstücke hatten messbaren Pegel. Der Soundscape-Test meldete 324 Prüfungen ohne Assertion-Fehler und beim Beenden einen Hinweis auf acht noch gehaltene Ressourcen.
- Der umfassende Lauf auf dem Zwischenstand hatte 4.748 bestandene, 194 übersprungene und zehn fehlgeschlagene Tests. Sieben betrafen die Bedienung der Hilfe, zwei einen beim parallelen Teststart zeitweise fehlenden Flutter-Testshader und einer die alte feste Zahl verfügbarer Sprachclips. Anschließend bestanden die betroffenen Hilfeprüfungen, die beiden Schulmodul-Dateien (20 Tests) und die Sprachmatrix (52 Tests, einschließlich echter Audiodateien und Mundformen aller neun neuen Sätze). Der neue Katalog enthält genau 187 Clips. Ein vollständiger sauberer Durchlauf ohne weitere parallele Flutter-Starts auf dem endgültigen gemeinsamen Commit bleibt der Auftrag für den Produzenten.
- Für den neuen Stand sind APK, Signatur, Installation, Start, physisches Fold7 und Store-Abnahme offen. Hier wurde keine neue APK gebaut. Vor der Übergabe liefen die Drafts weiter ohne Main-Merge und ohne Versionsanhebung.

## Auftrag bis zur installierbaren APK

1. Priorität hat das Wischen bei zeigendem LUMO. In der geöffneten Aufgabe mehrmals in beide Richtungen wischen, kurz warten, wieder wischen und eine Antwort eingeben. Den von Heinz beschriebenen Hänger separat reproduzieren und Aufgabe, Build, Zeitpunkt, Dauer und Frame-/App-Log festhalten. Auf normalem Android außerdem Schreiben, Lesemodus, Audiobesitz, Menü-Stille, Aufgabenwechsel und Wiederöffnen durchgehen.
2. Die echte Tafel mit der Offline-Stimme im Flugmodus vorführen und als kurzen Belegclip mit hörbarer Erklärung aufnehmen. Beim Schließen muss die Ausgabe enden. Bei reduzierter Bewegung muss die Aufgabe vollständig bedienbar bleiben. Mit den Referenzbildern Hände, Schnauze, gesprochene Mundformen und das Zeigeziel beurteilen. Cover- und Innenansicht am Fold7 sowie Emulatorergebnis getrennt ausweisen.
3. Sichtbarkeit der Startbegrüßung, Aufgabeneinflug, Zahlenmauer, Symmetrie, Längen, Gerade/Ungerade, Verdoppeln/Halbieren und Transfer bei Zehnern/Einern am tatsächlichen Kandidaten kontrollieren. Die vereinbarte Einordnung von 13 − 5 = 18 als Additionsfehler ist von Heinz freigegeben. Offene Arbeiten nicht allein anhand vorhandener Assets oder einer PR-Beschreibung als angeschlossen werten.
4. Bei erfüllten Gates die Verfügbarkeit von 2122 auf beiden Plattformen neu prüfen. Wenn frei, `pubspec.yaml`, `config/intelligence-2-0-apk-request.json` und `config/android-version-reservations.json` gemeinsam aktualisieren. Den Nativen-Pin sowie den tatsächlichen PCK-Bau erneut belegen. Den bestehenden Workflow „Lumo Lernen Kart unified integration APK“ für PR 607 benutzen. Keine konkurrierende Produktion.
5. Die Original-APK aus dem Job herunterladen. Paket `dev.ullmann.lumo.lumo_lernen.coachpreview`, ARM64, Versionscode, SHA-256, vollständigen Zertifikatfingerabdruck des Vorgängers und aus der APK extrahierten PCK prüfen. Sowohl frische Installation und Start als auch Update über die verifizierte APK 2121 mit bestehenden Daten testen. Ein Kart-Rennen und eine LUMO-Cards-Runde durchspielen. Sterne für die Runde genau einmal, auch nach Neustart.
6. Heinz den Link zum geprüften GitHub-Artefakt, APK-Prüfsumme, Commits, Vorher/Nachher-Bilder und „Wo sehe ich was?“ geben. Keine Veröffentlichung, kein Store-Upload, kein Main-Merge, kein Force-Push, keine neue Signatur und keine zusätzlichen Ausgaben. Jeden neuen Commit auf GitHub und GitLab identisch sichern.

## Weitere Produktaufträge von Heinz

Die APK-Abnahme hat Vorrang. Den Rest als nachvollziehbare offene Arbeit führen und den vorhandenen Stand vor jeder Umsetzung im laufenden Produkt prüfen.

- Lernen: Den gebräuchlichen Tafelablauf für Division, Silben und Wasserkreislauf mit konkretem Lernobjekt und Erklärung in weiteren Klassen ausarbeiten. Kugelwerkstatt mit Tim, einzeln übergebenen Kugeln und selbst gelöster Rechnung prüfen. Original-Baby-LUMO im violetten Hoodie und mit gelbem Stern beibehalten, 2D-Rückfall erhalten.
- Kart: Neuere Autos, Teile und Animationen bis zur tatsächlich verwendeten Szene verfolgen. Werkstattkacheln nach Teilwahl mit Bild, Name und Preis, Handhaltung, Fahrphysik und Strecken überprüfen. Sternwarten-Gipfel mit sichtbarem Sternensee und Abkürzung um etwa zwei Sekunden. Eigener HUD-Platz für Konfetti und Seifenblasen, getrennte Munition aus sauberen Runden. Danach Magazine, drei Meisterkarts, sichtbare Neonbeleuchtung und gut ausgeleuchtete Nachtstrecken. SHA-gebundene Datei `kart_production_vehicle.gd` schützen.
- Spätere Spielewünsche: freies Bauen und ziehbare Zäune im Dorf, unterschiedliche Gebäude und NPCs, kindgerechte Dorfverteidigung, abwechslungsreiche Geschicklichkeitsstrecken, mehrere Rätselräume mit steigender Schwierigkeit, optische und sprachliche Verbesserungen beim Schach. Das Entfernen alter 2D-Inhalte separat auf Abhängigkeiten prüfen. LUMO-Cards-Regeln und bestehendes Design sind geschützt. Keine Änderungen an Preisen, Sternen, XP, Profilen, Fortschritt oder Spielständen ohne die dafür nötige Freigabe.
- Website V7, Werbetrailer, Abo-Kalkulation und Store-Einreichung sind eigene Aufträge. Diese Übergabe betrifft ausschließlich LUMO Lernen.
