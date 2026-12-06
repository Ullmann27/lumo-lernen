# LUMO anrufen · Arbeitsauftrag für Copilot

Übernimm die vollständige Umsetzung in der bestehenden Flutter-App. Arbeite auf einem eigenen Integrationszweig. Prüfe zuerst neuere Änderungen und AGENTS.md. Diese Übergabe baut auf PR #609, Commit 0326edd1d32574af55f093d8711c3da825f70823 auf. Falls dein Ausgangszweig die Dateien nicht enthält, hole den Übergabezweig einschließlich seiner Basis. Erhalte parallele Arbeiten, Profile, Schreibtrainer, Journal und Godot-Spiele. Kein direkter Push auf main. Liefere ausführbaren Code, Tests und einen nachvollziehbaren Android-Kandidaten.

## Originalfigur

Verwende verbindlich den animierten Fuchs aus Familienwelt V15, Website-Commit a4c018d6ec0499cbbdd0faa83052adc076c837e3. Alle für die Figur benötigten Quelldaten liegen hier. Kein externer Kontozugriff erforderlich. Posen.jpg zeigt neu gerenderte Kontrollbilder. Grün ist die Freistellfarbe. lumo-idle.mp4 und lumo-hallo.mp4 sind Originalreferenzen für Bewegung und Begrüßung. Übernimm keine Website-Werbetexte in die Lernhilfe.

Im Verzeichnis dieser Datei unter Linux mit Python, NumPy, SciPy, Pillow, FFmpeg und g++ prüfen und rendern

    sha256sum -c SHA256SUMS
    mkdir -p /tmp/lumo-v15
    unzip -o model.zip -d /tmp/lumo-v15
    cd /tmp/lumo-v15
    g++ -shared -fPIC -O3 raster.cpp -o r.so
    OPENBLAS_NUM_THREADS=1 python actor.py 0 test

soft.json enthält Geometrie und Gesichtsformen, sub.json die geglättete Oberfläche, tex.webp die Textur. m.json beschreibt m.bin mit 27 Gelenken und 13 Clips. actor.py ist die Referenz für Interpolation, Blick, Gesten und Mund. mouth0/1 und time0/1 gehören zu den Website-Spuren. Für neue Sätze eigene Zeitmarken verwenden. Vergleiche zuerst lib/widgets/baby_tutor/{baby_tutor_mesh,board_rig,lesson_presenter}.dart mit der Vorlage. Gleiche vorhandene Daten ab und portiere fehlende Bewegungen. Nur Laufzeitdaten in die APK aufnehmen. Gesicht, Fell, Kleidung und Proportionen erhalten. Sanft atmen, blinzeln, zuhören, nachdenken, zeigen, ermutigen und sich freuen. Blick und Pfoten dem aktuellen Tafelobjekt zuordnen. Übergänge weich überblenden. Reduzierte Bewegung respektieren.

## Durchgängiger Ablauf

1. LUMO auf jeder geeigneten App-Seite als wiedererkennbaren, zugänglichen Einstieg einbinden. In Spielen über das Pausenmenü. Keine Aufgabe verdecken, keine Prüfungshilfe. Mindestens 48 × 48 dp. Einstieg auch aus der Nachhilfe. Beim Zurückkehren Eingaben, Fokus und Lernstand erhalten.
2. „LUMO anrufen“ öffnet eine kindgerechte Gesprächsansicht mit animiertem LUMO, Tafel, Untertiteln und eindeutigem Auflegen. Erkläre, dass LUMO eine digitale Lernfigur ist. Kein echter Telefonanruf. Keine Kamera erforderlich. Aufgabe übernehmen oder Fach und Frage auswählen. Text, große Antwortkarten und freiwillige Sprache ermöglichen.
3. Zustände bereit, zuhören, verarbeiten, erklären, auf Antwort warten, pausieren und beendet sauber trennen. Unterbrechen, noch einmal, langsamer, anders erklären, stummschalten und auflegen müssen jederzeit sinnvoll reagieren. Bei Hintergrundwechsel Aufnahme stoppen. Bei Ende alle Medien und Timer freigeben, verspätete Antworten verwerfen.
4. Bestehende Hilfen in lib/domain/tutoring, guided_lesson_screen.dart und task_tutor_board.dart erweitern. Den Fehler anhand der Antwort eingrenzen. Erst ein verwandtes Beispiel zeigen, dann das Kind handeln lassen. Bei Bedarf Material oder Strategie wechseln. Abschließend eine Transferaufgabe und Rückkehr zur ursprünglichen Aufgabe. Keine Lösung vorwegnehmen. Schulstufe, Zahlenraum und Lernziel berücksichtigen.
5. Beispiel 7 + 5 mit sieben und fünf sichtbaren Plättchen. Das Kind ergänzt zuerst auf zehn. Drei wandern sichtbar, zwei bleiben übrig. LUMO zeigt auf den Rest und wartet. Bei Fehlern langsamer gruppieren. Danach 8 + 4 selbst lösen lassen. Bei 3 × 4 drei Vierergruppen aufbauen, dieselbe Menge als Punktefeld drehen und die Tauschaufgabe erklären. Silben farbig und hörbar nacheinander markieren. Weitere Fächer schrittweise mit fachlich geprüften Darstellungen integrieren und die tatsächliche Abdeckung ausweisen.
6. Auch „Was ist dir aufgefallen?“ vorlesen. LUMO nimmt eine fragende Haltung ein, öffnet die Pfoten, zeigt auf die Auswahl und wartet mit geschlossenem Mund. Antworten antippbar machen. Freitext vor Versand im Elternbereich prüfen lassen. Nichts ungefragt versenden.
7. Website-Hauptstimme aus PR #609 beibehalten. lib/core/lumo_voice.dart, lumo_voice_clips.dart und tutor_mouth_track.dart nutzen. Mundformen, Hervorhebungen und Gesten an die echte Wiedergabeposition koppeln, auch nach Pause oder Tempowechsel. Bei fehlendem Audio lesbaren Text zeigen, Mund schließen und fehlenden Satz im lokalen Produktionsbericht erfassen. Keine fremde Ersatzstimme. Die 248 Aufnahmen decken freie Dialoge nur teilweise ab.
8. Offline muss eine vollständige geführte Sitzung funktionieren. Für freie Fragen eine austauschbare Dialogkomponente mit geprüftem Aufgabenmodell und begrenzten Tafelaktionen implementieren. Ergebnisse lokal nachrechnen. Bei unklarer Eingabe nachfragen. Bei unbekannten Themen ehrlich begrenzen. Freie KI nur bei tatsächlich verfügbarem und geprüftem Dienst oder lokalem Modell kennzeichnen und aktivieren. Ohne Konfiguration bleibt der geführte Modus nutzbar.
9. Elternbereich mit Freigabe, Gesprächsdauer, Tageslimit, Restzeit und Abschaltung. Premium-Zuordnung konfigurierbar lassen. Keine Preise oder Käufe erfinden. Mikrofon erst nach Freigabe und bewusster Aktion, sichtbarer Aufnahmestatus, gleichwertiger Weg bei Ablehnung. Keine dauerhafte Speicherung von Kinderstimmen oder Gesprächsinhalten als Standard. Keine Schlüssel in der App. Externe Verarbeitung nur nach transparenter Elternentscheidung. Keine kostenpflichtigen Dienste eigenmächtig aktivieren.

## Abnahme und Lieferung

Automatisiere Zustandswechsel, Abbruch während Sprache und Verarbeitung, Entzug der Freigabe, Profilwechsel, Zeitlimit, fehlendes Netz und Audio, falsche Antworten, Transfer, Prüfungen und Rückkehr. Prüfe kleine Displays, große Schrift, Tablet und Fold7 innen und außen einschließlich Wechsel mitten im Gespräch. Vergleiche Bilder für Ruhe, Sprechen und Zeigen mit den Vorlagen. Miss Bildzeiten, Speicher und Tonversatz am Gerät. Ziel 60 FPS auf geeigneter Hardware. Berichte Messwerte und offene Gerätetests getrennt.

Führe Formatprüfung, statische Analyse, gezielte Tests und Regression aus. Repariere Fehler und wiederhole die Prüfungen. Sichere überschaubare Commits auf GitHub. GitLab soll denselben Stand unabhängig prüfen, sofern erreichbar. Dokumentiere andernfalls die genaue Übergabe. Bestehende Builds weiterlaufen lassen. Nächste freie Buildnummer prüfen. Signatur über vorhandenen Buildweg. Liefere PR, Commit, Testprotokoll, Vorführclip mit Ton, APK-Link und SHA-256 soweit tatsächlich erzeugt. Keine Store-Freigabe. Trenne implementiert, getestet und offen.
