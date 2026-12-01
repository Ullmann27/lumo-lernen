# Grok · Learning Motion – Handoff 01.12.2026

Auftrag: `01_MASTERPROMPT_GROK_LUMO_2026-12-01.txt` + `02_AKTUELLER_STAND_2026-12-01.md` (Heinz Ullmann, 01.12.2026; neuere SHAs aus 02 haben Vorrang),
Rolle **GROK-A – Learning Motion & Interactive UX**, Pakete A03/A04/A05/A06 (erster Slice).

## Basis und Schreibbereich

| Punkt | Wert |
| --- | --- |
| Branch | `grok/motion-lernaufgaben-20261201` |
| Basis | `release/team-a-store-readiness-20261130` (#579) @ `ba28ae6b8466c510cb8fffb29e934d812496bdfd` (= Basis von #580) |
| PR-Ziel | `release/team-a-store-readiness-20261130` (Draft, kein Merge durch Grok) |
| Neue Dateien | `lib/widgets/design/lumo_task_motion.dart`, `test/design/lumo_task_motion_test.dart`, dieses Dokument |
| Geänderte Dateien | `lib/features/learning_modules/minus_bis_10/minus_bis_10_screen.dart`, `lib/features/learning_modules/einmaleins/einmaleins_screen.dart` |
| Belegter Stand (02) | #579 `ba28ae6b`, #580 `3d1df304` (Basis `ba28ae6b`), #578 `58759111` und #575 `6ca8a018` – beide per `git merge-base --is-ancestor` in `ba28ae6b` enthalten |
| Schnittmenge mit #575 / #578 / #580 | keine Datei gemeinsam (per `git diff --name-only` geprüft am 01.12.2026) |
| Nicht berührt | Schreibtrainer, Journal-Editor, Belohnungslogik, Elternbereich, Profil, Signatur, Native-Pin, Godot, Website-Original |

## Was der Slice tut

* `LumoEquationReveal`: Die Rechnung („7 − 3 = ?“) setzt sich Baustein für Baustein
  zusammen – Zahlen gleiten abwechselnd von links/rechts unten an ihren Platz,
  Rechenzeichen klappen auf, das „?“ fällt zuletzt hinein. Gezeichnet über dem
  unsichtbaren Originaltext (gleiche Schrift/Farbe/Position, Semantik bleibt);
  am Ende steht exakt das bisherige `Text`-Widget. Nach einer richtigen Antwort
  verwandelt sich das „?“ in die Lösung („7 − 3 = 4“).
* `LumoTaskReveal`: Anschauungsmaterial (Bonbons, Gruppen) und die vier
  Antwortkristalle gleiten gestaffelt herein; Eingaben werden nie gesperrt.
* Reduzierte Bewegung (App-Einstellung, Ruhemodus, System „Animationen
  entfernen“): alles sofort statisch.
* Zeitwerte (Masterauftrag 6.3): Lernobjekte 300 ms, Bausteine ~310 ms mit
  ~60 ms Abstand, Antworten 50 ms Staffelung, ganze Aufgabe steht nach ≤ 0,8 s.
  Keine Endlosanimation.

## Status je Arbeitspaket

```json
{
  "A01": {"status": "IMPLEMENTIERT", "note": "PR-/Basisaufnahme #578/#579/#580 im PR-Text"},
  "A02": {"status": "IN ARBEIT", "note": "Zugriffsmatrix im Bericht an Heinz; GitLab ohne Login, Runway/ElevenLabs/Meshy/Higgsfield/Rokoko/articy ohne Connector"},
  "A03": {"status": "IMPLEMENTIERT", "note": "Ist-Zustand: Aufgabe erschien als 350-ms-Opacity-Blende des ganzen Layouts; keine Vorher-Aufnahme vom Gerät"},
  "A04": {"status": "GETESTET", "note": "Widget-Tests lokal; noch keine Präsentations-State-Machine (vorbereiten→…→nächste Aufgabe)"},
  "A05": {"status": "GETESTET", "note": "Reduced Motion + Semantik getestet; Audio-Abbruch unverändert bestehend"},
  "A06": {"status": "IN ARBEIT", "note": "Minus bis 10, Kleines 1×1; Zehnerübergang 8+7 offen"},
  "A07": {"status": "NICHT BEGONNEN"},
  "A08": {"status": "GETESTET", "note": "lokal Flutter 3.44.9: 10 Testdateien (neu + Modul-/Design-Regressionen) 133 bestanden, 0 fehlgeschlagen, 80 übersprungen (Capture-Fälle ohne LUMO_LEARNING_CAPTURE_DIR); kein Gesamt-Testlauf"}
}
```

Kein Status „ABGENOMMEN“: keine Geräteprüfung (Fold7), kein Profiling, keine APK.

## Rollback

Ein Revert des Commits stellt den bisherigen Zustand wieder her; die beiden
Module verwenden nur additive Hüllen um bestehende Widgets.

## Nächste Schritte

1. Zehnerübergang (8+7) als geführte Bewegung im bestehenden Plus-bis-20-/Zehnerwerkstatt-Pfad, abgestimmt mit #575.
2. Präsentations-State-Machine (6.2) mit Abbruch bei Routen-/Profilwechsel.
3. Sprach-/Lesemodell (A07): Silben gleiten zusammen – nur über definierte Schnittstellen, Schreibtrainer/Journal unberührt.
4. Profile-Mode-Messung auf Fold7 (P50/P95/P99) nach abgestimmtem Testbuild durch Team A.
