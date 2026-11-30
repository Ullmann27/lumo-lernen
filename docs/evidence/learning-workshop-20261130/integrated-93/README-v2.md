# Mathematik-Guides: v2-Antwortalias

Einzige Inhaltsänderung gegenüber v1: `guide-g4-continuity-zeit-dauer` akzeptiert zusätzlich die richtige Antwort `hundertfünf`. Alle bisherigen Antworten einschließlich `einhundertfünf` bleiben erhalten. Die Änderung wurde in der Dart-Partdatei, `all-guides-authored.json` und `grade4-authored.json` vorgenommen.

Neuer Part: 103.610 Bytes, SHA256 `f2cca3db3884b4425610635d136d430324f91afd3a2558ffd8ebf5dea8a479f2`.

Tatsächlicher neuer Lauf: `python3 math-review/verify_math_guides_v2.py`, Exit 0 / PASS. Weiterhin 53 Selbstfragen-Orakel, 164 Beispielrechnungen und zwei geometrische Mengenprüfungen, dazu die Struktur- und Übertragungsprüfungen. Kein Flutter-/UI-/Engine-/pädagogischer Gesamtpass.

Die ursprünglichen v1-Dateien `math53-review-result.json`, `math53-review.log` und das ursprüngliche ZIP bleiben unverändert erhalten. Der v2-Prüfer schreibt ausdrücklich `math53-review-result-v2.json`; sein tatsächliches Protokoll heißt `math53-review-v2.log`. Die Schemafassung des Ergebnisformats bleibt v1, weil sich das Format nicht geändert hat; sie bezeichnet nicht den Testlauf.

Ein erster Vorbereitungslauf hatte nach den drei erfolgreichen Aliasänderungen eine fehlerhafte Assertion bei der Wahl des neuen Berichtspfads. Dabei lief noch keine Inhaltsprüfung. Der Fehler und der nachfolgende fehlende Checkeraufruf sind in `v2-preparation-attempt-01.txt` festgehalten. Anschließend wurde nur der neue Checkerpfad korrigiert und der echte v2-Lauf erfolgreich ausgeführt.

Der ursprüngliche Gegenprüfumfang und die Quellenanker bleiben in README.md dokumentiert; dessen alter Part-Hash beschreibt ausdrücklich v1. Der unabhängige Review der Klassen 3–4 hat v1 gelesen und genau diesen Antwortalias als korrekte Ergänzung genannt. Die gemeinsame vollständige Inhaltsdurchsicht erfolgt separat durch game_integration.
