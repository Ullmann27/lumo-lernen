# Originalstimme: Aufnahmewarteschlange und Abnahme

Gilt für redaktionelle Offline-Aufnahmen, nicht für Live-Kinderdaten. Originalstimme
ist die vorhandene LUMO-Website-Stimme (ElevenLabs, Lumi – Tiny & Sweet,
`eleven_v4`, Deutsch). Keine Systemstimme und kein stiller Sprecherwechsel.

## Gesicherter Prüfstand

- `dart tools/check_task_narration_coverage.dart assets/audio/voice/lumo_free /tmp/lumo-aufnahmen.json`
  prüft wiederholbar über alle vier Klassen und acht Fachrichtungen und
  exportiert nur vom Aufgaben-Generator erzeugte Texte, nie eine Kindereingabe
  oder Antwort. 2.738 unterschiedliche offene Texte (153.721 Zeichen) in
  dieser Stichprobe; alle möglichen Generatorzustände sind damit nicht abgedeckt.
- Die 32 Kandidaten in `lumo-voice-pilot-candidates.json` sind ein aussagekräftiger
  Erstabgleich über vier Klassen und acht Fächer, **keine Vollabdeckung und
  kein fertiger Aufnahmetext**. Variable Bild-/Mengenaufgaben dürfen keine
  Lösung vorlesen. Lücken als „Lücke“ aussprechen und nicht das Lösungswort
  einsetzen. Lautaufgaben auf echte Laute prüfen; englische Zielwörter korrekt
  aussprechen, ohne die deutsche Antwort bei Übersetzungsaufgaben zu verraten.
- Der unverbindliche Kostenvoranschlag für den Rohtext plus Pausentags lag bei
  etwa 1.982 vorhandenen Provider-Credits bzw. 0,36 USD für genau einen Take.
  Das ist weder eine Abbuchung noch ein bestätigter Kontostand. Keine Erzeugung,
  Buchung oder Aufladung in diesem Zwischenstand.
- Reproduktion des kritischen Katalog-Fehlers: In einer isolierten Kopie
  wurden Plus und Minus bei der Prüfnormalisierung absichtlich gleichgesetzt.
  Der neue Test schlug erwartungsgemäß fehl (Exit 255); auf dem unveränderten
  Produktcode waren 18 Prüfungen grün. Keine Mutation eingecheckt.
- Im lokalen Fixture wurden 625 Dart-Dateien auf exakt den Blob von 2134
  gesetzt bzw. geprüft; nur der neue Sprachpatch ist zusätzlich. 53 Tests
  bestanden gemeinsam: Nachhilfe/Übungsroute, Baby-Lumo-Rig und Original-
  Stimmkatalog. Darunter sind keine Android-Hörtests.

## Produktionsabnahme, bevor Aufnahmen in die APK dürfen

1. Redaktionell geprüfte Aufgaben pro Modus und abgeschlossene Aufgabenbanken
   separat abdecken. Jede überarbeitete Frage muss dieselbe erwartete Antwort
   behalten. Fälle aus bearbeiteten Bildern oder Diktaten bewusst trennen.
2. Aufnahmegruppen in Deutsch mit der Originalstimme produzieren. Nach
   `tools/baby_tutor/principles/README.md` schneiden und nachmessen, Original-
   Kataloge unverändert halten für nicht ersetzte Aufnahmen. Tatsächlich
   anhören, vollständige Beispielangabe sowie Frage prüfen, Audio-Hash,
   Wortzeiten und Lippe aus der echten Datei ableiten.
3. Konkrete vollständige Bereiche als abgedeckt kennzeichnen, nicht die
   Anzahl der Samples als Vollständigkeit ausgeben. Für offene dynamische
   Varianten einen sicheren, ausführbaren Weg entscheiden; bis dahin
   verständliche Anzeige für fehlende Originalaufnahme.
