# LUMO Team B – ausgeführte Prüfungen und Quellenbindung

Stand: **30. November 2026**. Dieser Nachweis gilt für die abgegrenzte
Lern-/Tutor-Teillieferung, nicht für das gesamte Android-/Storeprodukt.

## Verbindlicher geprüfter Produktstand

- Basis: `6ca8a0182dd932994e0e6cdadb49e6eb3df894e3` / PR #575.
- Eingefrorener Produkt- und Testcommit:
  **`34a9a3eda60d5a807db025509e1305eb6308a82e`**.
- Zugehöriger Git-Tree: `c74b152d50a4cd18d23c3325ae38fd22b058430b`.
- Abschließender gemeinsamer Flutterlauf: **140 bestanden, 0 fehlgeschlagen,
  0 übersprungen**, 21 Testdateien, Prozessdauer **42,011 Sekunden**, Exit **0**.
- **1.869** tatsächlich materialisierte Host-Quell-, Test- und Ressourcendateien
  einschließlich Pubspec/Lock, Analyzer- und nativer/Sprachkonfiguration wurden
  vor und nach dem Lauf gehasht: **keine Änderung während der Ausführung**.
- Gesamtabdruck dieses Inventars:
  `13c25931bad3ac33da9ce27570931e662625e798b39cecbf6c9f44372d3e075e`.

Die nachfolgenden Abschlusscommits ergänzen ausschließlich Übergabe- und
Prüfunterlagen. Ihr Git-Tree unterscheidet sich deshalb vom Produktcheckpoint;
identische Produktbytes werden durch das Quelleninventar belegt, nicht durch
eine behauptete identische Git-Commit-Provenienz. Team A muss den endgültig
integrierten Commit erneut binden und auf beiden Plattformen prüfen.

### Originalbelege

- [Vollständiges Schlussprotokoll](evidence/final-flutter-tests.log)
- [Befehl, Umgebung, Dauer und Ergebnis](evidence/final-flutter-receipt.json)
- [Alle 1.869 Eingangsdateien mit SHA-256](evidence/final-source-inputs.json)
- [Exakte Liste der 21 Testdateien](evidence/final-flutter-test-files.json)

## Prüfergebnisse nach Umfang

| Prüfung | Tatsächliches Ergebnis | Aussagegrenze und Beleg |
| --- | --- | --- |
| Gemeinsamer abschließender Flutterlauf | 140/140, Exit 0, keine Skips | Enthält nach Abschluss aller Inhalte die sechs B1-Dateien, 13 B2-Dateien und zwei Teacher-Dateien. Die vorherigen 37/90/13-Läufe werden nicht noch einmal addiert. `final-flutter-tests.log` |
| Sprach-/Logik- und Generatorprobe | 55.837 Assertions bestanden | Darunter 238 Kombinationen × 5 Seeds × 8 Aufgaben = 9.520 generierte Aufgaben, strukturell geprüft. Keine vollständige fachliche Einzelprüfung aller generierten Texte. `b1-language-probe.json` |
| Deutsch-/Schreibprobe | 2.077 Assertions bestanden | 75 unabhängige richtige/falsche Antwortpaare und zwölf Großschreib-/Abschreibcheckpoints. Keine Bewertung von Handschrift oder Motorik. `b1-german-writing-probe.json` |
| Sachunterricht/Gesamtkatalog | 3.431 Assertions bestanden | 34 unabhängige Antwortpaare; 238/238 vorhandene Kombinationen, null doppelte, 93 Originalguides/9 Originalmodelle erhalten. `b1-science-catalog-probe.json` |
| Erhalt geschützter Lernbereiche | 27 Dateien bytegleich zur Basis | Originale Führungen/Modelle, Darstellung, Schreib- und Journaldateien. `b1-source-manifest.json` |
| Lokaler Lehrer: Arithmetik/Bilder | 126 Assertions bestanden, Exit 0 | Ganze zulässige Ausdrücke, Dezimal-/Vorzeichen-/Mehrfachoperator-Ablehnung, Geometrie, Rest/Null, originale Bildpfade. `teacher_math_final.log` |
| Bestehende Themen-/Offlinehilfe | 64/64 bestanden, Exit 0 | Der vorhandene Themenbindungstest wurde nach der Brain-Reparatur erneut ausgeführt. `topic_scope_final.log` |
| Identische 17er-Vorher-/Nachher-Probe | Original: 12 Fehler/Exit 1; repariert: 0 Fehler/Exit 0 | Exakt dieselben Fragen/Assertions, isolierte temporäre Bäume, ursprünglicher Brain via Git. Reproduzierbar mit `evidence/reproduce_teacher_math_17.py`; Belege in `teacher_math_17_reproduced/` |
| Teacher-Guardfälle | Neun Fälle bestanden, auch im finalen 140er-Lauf | Sicherheitsentscheidung vor lokalem Bild/Brain, drei Freigabewiderrufe, absichtlich verspätete Antwort trotz force-close, fremder Audiobesitz und positive eigene Audioantwort |
| UI und echte Rasterbilder | Drei PNGs erzeugt und visuell geprüft | Tatsächliche Flutterwidgets mit Originalbildern/-schriften; keine Androidaufnahme und kein Nachweis nativer Audiowiedergabe/FPS |
| Statische Analyse B2 | Zwei gezielte Blöcke ohne Befund | `b2-final-analysis.log`, `b2-teacher-guards-analysis.log` |
| Statische Analyse Root | 0 Fehler/Warnungen, Exit 0; vier Stilhinweise | `teacher-final-analysis.log`: ausschließlich relative lib-Imports in den bewusst auch isoliert lauffähigen reinen Dart-Proben. Nicht als „No issues“ bezeichnet |
| Store-/Lizenzpaket | Eigene Konsistenz-/Hashprüfung bestanden | `store/VALIDATION.json`; prüft Dokumente, Quellbezüge und Lizenzerfassung, keine Storezulassung oder vollständige Rechtefreigabe |

Die fachlichen Probe-Assertions sind keine voneinander unabhängigen
Lernwirksamkeitsmessungen. Die internen Agentenreviews sind keine externe
pädagogische Zertifizierung. Das 238er-Ergebnis gilt für den bestehenden
App-Katalog, nicht für sämtliche österreichischen Lehrplankompetenzen.

## Ausführung und Werkzeugstand

Verwendet wurden das bereits vorhandene **Flutter 3.44.9**, Framework
`6b182d2c7585eba26d4edce0f97630effd256c33`, Engine
`5a2a6a42cce67f965cf540fcecf616faca624aa1`, und **Dart 3.12.2 stable**
auf Linux x64. `pubspec.yaml` und `pubspec.lock` wurden nicht geändert.
`flutter pub get --enforce-lockfile` wurde erfolgreich abgeschlossen. Die
99 Hosted-Archive im eigenen Cache wurden gegen die im Lock enthaltenen
SHA-256-Werte geprüft; vier SDK-Abhängigkeiten sind getrennt erfasst.

Der konkrete SDK-Pfad, Pub-Cache und die Umgebungsvariablen stehen vollständig
in `final-flutter-receipt.json`. Für eine eingerichtete lokale Umgebung:

```bash
BOT=true FLUTTER_SUPPRESS_ANALYTICS=true DART_SUPPRESS_ANALYTICS=true python3 - <<'CHECKS'
import json
import subprocess
from pathlib import Path
files = json.loads(Path(
    'docs/release/2026-11-30/team-b/evidence/final-flutter-test-files.json'
).read_text())
subprocess.run([
    'flutter', '--no-version-check', 'test', '--no-pub',
    '--concurrency=1', '--reporter', 'expanded', *files
], check=True)
CHECKS

dart test/learning/learning_workshop_language_probe.dart
dart test/learning/learning_workshop_german_writing_probe.dart
dart test/learning/learning_workshop_science_probe.dart
dart test/learning/local_teacher_math_probe.dart
dart test/learning/topic_context_scope_regression.dart
python3 docs/release/2026-11-30/team-b/store/validate_store_packet.py
```

Für Rasterbilder zusätzlich `LUMO_TEAM_B_CAPTURE_DIR` auf ein eigenes
Ausgabeverzeichnis und `LUMO_TEACHER_CAPTURE` auf den gewünschten PNG-Pfad
setzen. Der Vorher-/Nachher-Wrapper verlangt `--dart` mit dem tatsächlichen
Dart-Pfad und `--output-dir` mit einem noch nicht vorhandenen Verzeichnis;
er überschreibt keine bisherigen Belege.

## Bildbelege

| Datei | Darstellung | SHA-256 |
| --- | --- | --- |
| [tutor-phone.png](evidence/tutor-phone.png) | Original-Baby auf 412 × 915 logischen Pixeln, Rasterfaktor 1,5 | `8dd429dc799003a034a6106707320bf5de15b9d5d356d7462fce0d7ba3315cb3` |
| [tutor-fold-open.png](evidence/tutor-fold-open.png) | Breite Tutoransicht auf 840 × 720, Rasterfaktor 1,5 | `94ce9d3f123bad6c40ef442e1216355d4c3f624a639bc57e5e1b418c738af259` |
| [teacher-local-picture.png](evidence/teacher-local-picture.png) | Lehrer mit originalem lokalem Katzenbild auf 400 × 950 | `abeadb3b6db018ba208210c9d592bb4983797d3d6d24dcf1cd16b4b3b5c487c0` |

Alle drei wurden im Schlusslauf erneut erzeugt und sind byteidentisch mit den
bereits visuell geprüften Bildern. Handy-/Fold-Maße sind Testoberflächen;
sie behaupten keine Aufnahme von einem realen Fold7. Die ursprüngliche Figur
wird verwendet. Keine neu erzeugte 3D-Figur oder 60-FPS-Messung wird behauptet.

## Fehlerläufe und Infrastruktur transparent erhalten

Die roten ursprünglichen Rechenproben bleiben erhalten. Die frühen
Teacher-UI-Läufe zeigen einen neuen Test-API-Fehler, danach die tatsächlich
zu kleine Iconfläche; APIverwendung und Produktfläche wurden korrigiert.
Der vierte Teacher-Lauf und der gemeinsame Abschlusslauf bestehen. B1 und B2
dokumentieren frühe falsche Testzählungen beziehungsweise Mock-/FakeAsync-
Probleme in ihren Berichten; diese Läufe gelten nicht als Produkt-PASS.

Die automatische Freigabeprüfung wies den ersten ungeeigneten Flutterstart
wegen des SDK-Metadatenversuchs an `169.254.169.254` zurück. Im installierten
Original-SDK wurde der dokumentierte Bot-Schalter geprüft: `BOT=true` beendet
die Erkennung vor diesem Netzwerkpfad. Zusammen mit beiden Analytics-
Unterdrückungen funktionierte die erneute Einrichtung. Keine Metadatensperre
wurde umgangen und kein solcher Endpunkt zur Aufgabe gelesen.

`lumo_autosave.py check` und `once` wurden tatsächlich versucht; der Git-CLI-
Push hatte keine funktionierende Schreibauthentifizierung. Die Sicherung
wurde deshalb mit GitHub-Blob/Tree/Commit/Ref-Aufrufen und erwarteter alter
Branchspitze wiederhergestellt. Die erzeugten Blob-IDs stimmen mit den lokal
berechneten Git-Objekten überein. Kein Force-Push, kein Main-Merge und keine
fremde Arbeitskopie wurden verwendet. Ein vorübergehender `create_tree`-
Serverfehler wurde durch kleinere Blob-Aufrufe behoben; erst der bestätigte
Refwechsel gilt als Sicherung.

## Nicht durch Team B ausgeführt

Keine APK-/AAB-/PCK-Produktion, Signierung, Installation, Androidtour,
physische Fold-/Leistungs-/Mikrofon-/Kameraprüfung, vollständige GitHub-/GitLab-
Produktabnahme oder öffentliche Storeeinreichung. Native Audiokanäle und
Netzwerkverzögerungen sind in den entsprechenden Widgettests kontrolliert
simuliert. Die echte SDK-/Provider-Datenverarbeitung im endgültigen Paket und
wesentliche externe Rechtefragen bleiben in der Übergabe konkret offen.
