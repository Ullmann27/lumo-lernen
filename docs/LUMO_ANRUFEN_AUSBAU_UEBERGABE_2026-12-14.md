# Lumo anrufen – Tafel-Ausbau: Übergabe (14.12.2026)

Auftrag von Heinz: „Dann optimiere jetzt lumo anrufen" – die visualisierte
Tafel (Schema `lumo.board.v1`) verfeinern: mehr Aufgaben, schönere Bilder,
Schritt-für-Schritt-Zerlegungen, Bruchrechnen mit Stücken, die abheben und
wegfliegen, Wissensthemen (Politik, Steuern, Geld, Wirtschaft) als Bild,
Gesprächsverständnis in längeren Sätzen.

Zweig: `claude/lumo-120min-candidate-8vwv09`, Ausgang `54674e3cd`, Stand `a91b93103`.
Arbeitsweise: nur ergänzend. Bestehende Inhalte, Abläufe, Fixtures und
Goldens bleiben unverändert. Keine APK für diesen Zwischenstand.

## Erledigt (Commit a91b93103)

- `lumo_board_schema.dart`: vier neue Inhaltsarten mit Prüfung
  - `fraction` `{num, den, shape circle|bar, away, cut, pick, label, color}`
    (den 1–12, num 0–den, away 0–num, cut 1–4 mit den·cut ≤ 24)
  - `numberLine` `{from, to, start, hops, color}` (0–1000, Spanne ≤ 100,
    höchstens 6 Sprünge, kein Sprung 0, alle Zwischenstände im Bereich)
  - `money` `{cents}` (1–12 Stück, nur echte Euro-Werte 1 ct … 100 €)
  - `bars` `{labels, values, unit, style bars|pie}` (2–6 Einträge)
- `lumo_board_tutor.dart`: Helfer `B.fraction`, `B.numberLine`, `B.money`, `B.bars`.
- `lumo_board_bausteine.dart` (neu): gezeichnete Bausteine, 2D mit
  3D-Wirkung; Bruchstücke heben ab, im Tipp-Modus (`pick`) baut das Kind den
  Bruch und „Fertig" beantwortet die offene Zahlenfrage.
- `lumo_board_scene_view.dart`: Anschluss der vier Bausteine.

Geprüft: `flutter analyze lib/features/tutoring lib/domain/tutoring` ohne
neue Meldungen; `flutter test test/lumo_call/board test/tafel_nachhilfe`:
191 bestanden (nur die bisherigen Tests; für die neuen Bausteine gibt es
noch keine). **Nicht geprüft:** kein Bild der neuen Bausteine angesehen,
Node-Tests nicht gelaufen, nicht auf dem Gerät.

## Offen, in dieser Reihenfolge

1. Tests für die neuen Inhaltsarten (`test/lumo_call/board/`), Bilder rendern
   und selbst ansehen; bestehende Board-Tests und `test/tafel_nachhilfe` laufen lassen.
2. Node-Spiegel `server/lumo-ai-proxy/src/boardActions.js` gleichziehen
   (App-Prüfer und Spiegel müssen identisch bleiben), Fixture ergänzen.
3. Tutor-Pläne (neue `part`-Datei, neue `LumoBoardTopic`-Werte am Ende, neue
   IDs in `_anyIds`): Kürzen/Erweitern (2/8 = 1/4), Vergleichen, Plus/Minus
   mit gleichem Nenner, Bruch selbst bauen; Zahlenstrahl-Zerlegung bis 100
   (37 + 25, 62 − 25); feste Wissenstafeln (Wahl, Gesetz, Steuern, Geld,
   Preis, Sparen) mit Kontrollfrage je Schritt.
4. Schmale Staatskunde-Route: nur neutrale Grundbegriffe, nur feste Tafeln,
   nie an den Server; Parteien, Politiker, Wahlkampf bleiben gesperrt.
   Tafeltexte ohne die gesperrten Wörter (Prüfer bleibt unverändert).
5. Server `adultLiveCallProvider.js`: alle Bausteine für die KI, Tafeln je
   Satz gestaffelt (`cue`), vollständige Gleichungen der KI nachrechnen und
   falsche verwerfen; Node-Tests. Kein Kinder-KI-Zugang, keine bezahlten Aufrufe.
6. Doku (`docs/TAFEL_NACHHILFE_2026-12-08.md`, `SCHNITTSTELLEN.md`) ergänzen.

## Grenzen

- Der Stand baut auf 2144. Der Quellstand des Geräts (2152) liegt weder auf
  GitHub noch auf GitLab; die Arbeit muss später dorthin übertragen werden.
- Offen bei Heinz: Einstiegsvideo-Korrektur (`54674e3cd`) als eigene APK
  oder in der nächsten vollständigen APK (Empfehlung: nächste vollständige).
