# Nachhilfe an der Tafel

Die Auswahl in lib/features/learning/widgets/principle_material.dart (lessonFor) ordnet passende Übungsaufgaben einer Erklärung zu. Die Tafel nutzt ein Beispiel, führt durch Teilschritte und gibt die ursprüngliche Aufgabe zurück. Bestehende Fortschrittsverwaltung und Prüfungssperren bleiben maßgeblich. Die Auswahl deckt Teilbereiche der Grundrechenarten und passende Silbenaufgaben ab. Für weitere Themen jeweils Material, Hinweise und Transfer testen.

## Hauptstimme der Website

Beim Start wählt die App ausschließlich die deutschen Aufnahmen aus website.json und website_lessons.json. Für nicht aufgenommene Texte bleibt die visuelle Erklärung verfügbar. Die frühere Freigabe für lokale Synthese löst keinen Stimmenwechsel aus. Keine Eingaben von Kindern an den Sprachdienst senden.

Die Produktionsdaten stehen in website_sources.json. Die Reihenfolge entspricht website_inventory.json. Für neue feste Texte dasselbe Profil verwenden. Die Aufnahmeblöcke beginnen mit [warmly], zwischen Sätzen steht eine eigene Zeile mit [pause]. Jede neue Ausgabe auf Zahlendreher, Aussprache, Schnitt und Gleichlauf prüfen.

Zur Nachbereitung die acht Originaldateien als n0.mp3 bis n7.mp3 in einen Arbeitsordner legen. Dort auch model.onnx und tokenizer.json (Hashes unten) ablegen, website_inventory.json als inventory.json kopieren und die spoken_text-Werte gemäß counts als Liste von Listen in all.json schreiben. Für jeden Index i im Arbeitsordner ausführen

    ffmpeg -i n$i.mp3 -ar 16000 -ac 1 -f f32le a$i.raw
    python "$TOOLS/website_logits.py" "$i"
    python "$TOOLS/website_split.py" "$PWD" clips "$i"

TOOLS bezeichnet den absoluten Pfad dieses Verzeichnisses. Die erkannten Texte mit den Solltexten vergleichen. Die Einträge aus clips0 bis clips2 bilden clips in website_lessons.json, clips3 bis clips7 in website.json. Audiodateien und beide Kataloge gemeinsam aktualisieren. Danach test/learning/website_voice_test.dart ausführen. Sprachzeiten sind Schätzungen. Die Vorschau unten verwendet die Website-Stimme.

## Historisches F2-Profil für Kompatibilitätstests

Vom Projektverzeichnis aus mit Supertonic 1.3.1, ONNX Runtime 1.32 und FFmpeg arbeiten. MODEL ist das Supertonic-Verzeichnis, STYLE die offizielle F2.json. ALIGN enthält das deutsche wav2vec2-CTC-Modell und den Tokenizer. Ein frisches Ausgabeverzeichnis verwenden.

    dart tools/baby_tutor/principles/inventory.dart > /tmp/lines.json
    python scripts/voice/produce_lumo_supertonic_voice.py --model-dir "$MODEL" --config config/lumo-offline-voice.json --official-style "$STYLE" --input-json /tmp/lines.json --output-dir /tmp/audio --speed .96
    python tools/baby_tutor/principles/align.py "$ALIGN" /tmp/lines.json /tmp/audio /tmp/principles.json

SHA-256 der verwendeten Dateien

    ee286242d24b0b0a07112692cff8a1486fc0373f180b21e6b8c7470ec17a42a2  model.onnx
    c722046285ab31f846408457417176d1c9cd3c53e15adff763ccdb746f490e58  tokenizer.json

Nur die erzeugten m4a-Dateien und principles.json nach assets/audio/voice/lumo_free kopieren. Den Grundkatalog erhalten. Danach flutter test test/learning/principle_catalog_test.dart ausführen. Die Wortzeiten sind akustisch geschätzt. Freie Texte können gröbere Mundbewegungen haben.

## Vorschau

    frames=$(mktemp -d)
    LUMO_PRODUCT_FRAMES="$frames" flutter test test/learning/principle_board_test.dart
    python tools/baby_tutor/principles/preview.py "$frames" clip.mp4

Die Vorschau verwendet Flutter-Testbilder, simulierte Eingaben und eine gesteuerte Wiedergabezeit. Die Tonspur wird danach hinzugefügt. Auf Android zusätzlich Tonversatz, Unterbrechungen und Gelenkübergänge prüfen.
