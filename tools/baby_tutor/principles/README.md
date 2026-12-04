# Nachhilfe an der Tafel

Die Auswahl in lib/features/learning/widgets/principle_material.dart (lessonFor) ordnet passende Übungsaufgaben einer Erklärung zu. Die Tafel nutzt ein Beispiel, führt durch Teilschritte und gibt die ursprüngliche Aufgabe zurück. Bestehende Fortschrittsverwaltung und Prüfungssperren bleiben maßgeblich. Die Auswahl deckt Teilbereiche der Grundrechenarten und passende Silbenaufgaben ab. Für weitere Themen jeweils Material, Hinweise und Transfer testen.

## Deutsche Offline-Stimme erneuern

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
