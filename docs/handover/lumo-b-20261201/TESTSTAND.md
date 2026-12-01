# Teststand Lumo B, 01.12.2026 (lokal, Flutter 3.44.9, Linux-Box, kein Gerät)

| Lauf | Ergebnis | Beleg |
|---|---|---|
| B05/B08-Tests + bestehende #580-Tests + Hub-bezogene Tests (8 Dateien) | **63 bestanden, 0 fehlgeschlagen** | `flutter-tests.log` |
| Alle Tests, die `features/story/`, `widgets/fox/`, den Quest-Hub oder den Lernwerkstatt-Tutor importieren (109 Dateien, `--concurrency=2`) | **746 bestanden, 50 übersprungen (Capture-Fälle ohne Capture-Verzeichnis), 0 fehlgeschlagen**, Exit 0, 20:19 min | `flutter-related-109-files.list`, `flutter-related-109-files.log` (gekürzt auf Testwechsel) |
| Vollsuite (614 Testdateien, `--concurrency=4`) | **abgebrochen**: nach 8:33 min und 1 071 bestandenen Tests (0 Fehler bis dahin) kam 10 Minuten keine Ausgabe mehr; die Box hatte gleichzeitig Speicherdruck (OOM-Meldung, 15,6 GB Limit, paralleler Abnahmelauf eines anderen Bots). Von Lumo B beendet. **Kein Vollsuite-PASS.** | nicht eingecheckt |
| `flutter analyze` gesamtes Projekt | 0 Fehler, 7 Warnungen (alle in bestehenden Dateien), Rest Info-Hinweise; Exit 1 wegen Hinweisen | `flutter-analyze-summary.txt` |

Nicht durchgeführt: Galaxy-Z-Fold7-Gerätetest, Profile-Mode (FrameTiming P50/P95/P99), APK/AAB, CI.
Die Fold7-Größen in `test/stellar_observatory_adventure_test.dart` (412×960, 840×900 logisch) sind Näherungen.
