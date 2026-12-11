# Übergabe · „Lumo erklärt“ zu jeder Aufgabe · 10. Dezember 2026

Kein Release, kein Merge nach `main`, keine neue APK. Quellstand auf dem
Zweig `claude/lumo-120min-candidate-8vwv09` (Entwurfs-PR #607), aufgesetzt auf
dem Kandidaten 0.15.23+2139. Nativ unverändert.

## Anlass

Rückmeldung von Heinz zur APK 2139: „Lumo erklär es mir“ geht nicht auf die
einzelne Aufgabe ein; Formen und Flächen sollen als Holo sichtbar sein; die
Zehner-Einer-Hilfe der 2. Klasse fehlte; „LUMO anrufen“ muss für ihn
funktionieren.

## Was neu ist

1. **Erklärung je Aufgabe** (`lib/core/explain/`): `LumoTaskExplainer` baut
   aus den Angaben der Aufgabe einen Weg, ein Ziel, drei Stufen, eine
   Prüffrage, bis zu vier Anker und ein Bildmodell. Mathematik, Deutsch
   (Lesen, Rechtschreibung, Schreiben), Sachunterricht, Englisch und Logik
   haben eigene Erklärer. `LumoExplainGuard` prüft jede Erklärung: Die Lösung
   darf in keinem Text und keinem Anker stehen.
2. **Auswahl des Tipps** (`lib/core/task_hint_service.dart`,
   `usesProvenHints`): Gezielt gebaute Hilfen bleiben unverändert (Diagramm,
   eigene Aufgabenformen, Brüche, Dezimalzahlen, Stellenwert, Einmaleins,
   Silben, Rechtschreibregeln, Ersatzprobe bei dass/das, schriftliches
   Rechnen). Nur wo bisher ein allgemeiner Satz der Einheit stand, spricht
   jetzt die Erklärung zur Aufgabe. Reine Rechnungen bekommen einen ersten
   Tipp mit ihren Zahlen.
3. **Holo-Bild zur Aufgabe** (`lib/widgets/holo/lumo_explain_holo*.dart`):
   Mengen, Balken, Zahlenstrahl, Stellenwerttafel, Rechnen untereinander,
   Uhr, Geld, Brüche, Zahlenmauer, Formen, Fläche als Kästchenraster, Umfang
   als Weg, Spiegelachse, Wort, Satz, Antwortkarten, Reihenfolge. An der
   Tafel (`task_tutor_board.dart`) und im freien Üben
   (`lumo_explain_panel.dart`, `cross_grade_practice_screen.dart`).
4. **Flächen-Labor** (`lib/features/holo_lab/lumo_holo_area_lab_screen.dart`):
   Rechteck, Quadrat und eigene Form auf einem Raster bauen; Fläche als
   Kästchen, Umfang als Randstücke; „Lumo zählt vor“; Forscherfragen. Ohne
   Sterne und ohne Wertung. Einstiege: Holo-Labor („Flächen“) und der Knopf
   unter dem Holo-Bild jeder Flächen- oder Umfangaufgabe
   (`lumo_area_lab_link.dart`). Das Labor öffnet nie mit Fläche oder Umfang
   der Aufgabe.
5. **Zehner-Werkstatt** steht in der 2. Klasse wieder direkt über der Aufgabe
   (`c509f8072`).
6. **„LUMO anrufen“** startet im Vorschau-Paket lokal ohne Minutenkonto
   (`378f089ff`). Der Online-Anruf bleibt gesperrt.
7. **Aufgabeninhalte korrigiert:** Sachunterricht „links abbiegen“ (Frage
   nach der Hand, Antwort Arm) und „Monate mit 31 Tagen“ (gesucht war ein
   Paar); Deutsch, Satzglieder: zwei Sätze boten eine Karte an, die im Satz
   nicht vorkam.

Bewertung, Sterne, Lernfortschritt, Stimme, Kart, Signaturweg und
`scripts/verify_internal_premium_candidate.sh` sind nicht berührt. Neue
Erklärtexte haben keine Tonaufnahme: Sie erscheinen als Text, die
Fuchsstimme spricht weiter nur vorhandene Aufnahmen.

## Bewusst geänderte Prüfungen

- `test/task_hint_structure_test.dart` (Uhr-Abenteuer): verlangte einen
  festen allgemeinen Satz; verlangt jetzt die Startzeit der Aufgabe
  („7 Uhr“) und das Weiterdrehen.
- `test/math_million_formats_test.dart`: „Hunderterziffer“ → „Hunderter“,
  „Stellenwerttafel“ → „Such die Ziffer“ und „Stelle“.
- `test/learning/nextgen_task_hint_precision_test.dart`: an die Regel
  „gezielte Hilfe bleibt, allgemeiner Satz wird ersetzt“ angepasst.

Keine Prüfung wurde übersprungen oder abgeschaltet.

## Offene Befunde (nicht geändert)

- Die Bild-Hilfe-Karte wurde schon im Stand 2138 mit `f0a85b9e9` entfernt.
  Sie ist nicht wiederhergestellt.
- Deutsch: „Großschreibung“ fragt nach dem kleingeschriebenen Namenwort und
  zeigt die Karten schon großgeschrieben; Endlaut „Fuß“ erwartet „S“;
  Rechtschreibfragen „Welche Schreibweise ist richtig?“ nennen das Wort nicht.
- Englisch: Bei „Cousin oder Cousine“ und „Whiteboard“ steht die Antwort in
  der Frage.
- Logik: Die Wortliste des Geheimcodes enthält „KART“.
- Sachunterricht: Bei „Welches Tier trägt ein Schneckenhaus?“ steht die
  Antwort in der Frage.

## Geprüft

Alles im Container, Flutter aus `/home/user/tools/flutter`.

- **Gesamtlauf auf `16e6a0ba7`** (eigener sauberer Arbeitsbaum):
  `flutter test` 5266 bestanden, 202 übersprungen, 0 Fehler;
  `flutter analyze` 0 Fehler, 12 Warnungen in schon vorher vorhandenen
  Dateien. Ein Lauf davor (`6d3c43663`) hatte zwei Fehler in
  `test/task_hint_structure_test.dart` (Logik); sie sind durch Wortwahl in
  der Erklärung behoben, nicht durch Änderung der Prüfung.
- Vertragstests über jede Katalogaufgabe: `test/explain/` (Mathematik,
  Deutsch, Sachunterricht, Englisch, Logik) – jede Erklärung besteht den
  Lösungsschutz.
- `test/holo/` 31 Tests: Holo-Bilder ohne Überlauf bei 412×915 und 280×740
  mit doppelter Schrift, Flächen-Labor, Labor-Knopf, Startform des Labors
  für alle Rechtecke 1×1 bis 12×12.
- **Am Bild (Linux-Desktoplauf, 412×915, echte App):** Uhr-Abenteuer
  2. Klasse an der Tafel, Mehrzahl 2. Klasse („Sonne“), Sachunterricht
  3. Klasse („sechs Beine“), Englisch 4. Klasse („sprechen“), Umfang
  3. Klasse mit Holo-Rechteck und Knopf ins Labor, Flächeninhalt 4. Klasse
  mit Kästchenraster, Flächen-Labor in beiden Ansichten.

## Nicht geprüft

Android-Gerät (Größe, Flüssigkeit, Ton), Bildschirmleser, die Tafel der
eigenen Klasse mit Flächenaufgabe am Bild (das Testprofil ist 2. Klasse; der
Knopf ist dort nur durch den Widget-Test belegt), Stufe 2 und 3 der Sach- und
Englisch-Erklärung am Bild (durch Vertragstests belegt).
