# LUMO Team B – Zuständigkeiten

Stand: 30. November 2026, Europe/Vienna. Status: in Bearbeitung.

## Verbindlicher Ausgangspunkt

- Repository: https://github.com/Ullmann27/lumo-lernen
- Basis: `6ca8a0182dd932994e0e6cdadb49e6eb3df894e3`, offener PR #575,
  `feature/lumo-workshop-continuity-20261130`.
- Eigener Arbeitszweig: `release/team-b-learning-tutor-store-20261130`.
- Die Basis enthält 93 Workshop-Führungen. Die Referenz-APK 2110 enthält die
  späteren Workshop-Commits laut bestehender Übergabe noch nicht.
- Team A hat seinen vollständigen Parallelauftrag für Team B am 30. November
  schriftlich bereitgestellt. Die Rollen wurden gegen diesen Auftrag und den
  vom Nutzer übermittelten Screenshot abgeglichen. Es wird keine direkte
  Steuerung einer anderen Chat-Sitzung behauptet.

## Aktive Arbeitsteilung

| Verantwortung | Tatsächlicher Dateibereich | Abnahme |
| --- | --- | --- |
| B1 Lerninhalte | `lib/features/learning/lab/learning_workshop_catalog.dart`, neue fachliche Guide-Part-Datei, zugehörige `test/learning/`-Prüfungen | Eindeutige Aufgaben, richtige und falsche Antworten, vorhandene Guides erhalten, fachliche Stichproben und Kataloginventar |
| B2 Baby LUMO/Tutor | `lib/core/lumo_learning_narration.dart`, `lib/core/lumo_visual_aid_service.dart`, Workshop-Führung, neue Tutor-Karte und zugehörige Tests | Lokaler Hilfeweg, keine unfreigegebene Remote-Bildhilfe, Audio-/Profilbesitz, Lifecycle, Bedienbarkeit |
| B3 Store/Datenschutz/Lizenzen | `docs/release/2026-11-30/team-b/store/` | Quellengebundene Datenfluss-/Lizenzregister, DE/EN Storetexte, belegte und offene Formularangaben |
| Koordination | Diese Übergabedateien, gezielte Prüfung und Review | Vollständige Commit-IDs, echte Testprotokolle, gegengeprüfte Änderungen |

Team A behält Android/Gradle/Manifest, Signierung, Version, Lockfiles,
Werkzeugversionen, Godot/Spiele, native Brücke, zentrale Navigation,
Produktionsskripte, Gesamtintegration, GitLab-Gegenprüfung und APK/AAB-Lieferung.
Team B startet keine konkurrierende Produktion und verändert keine fremden
Arbeitskopien. Gemeinsame Dateianforderungen gehen konkret an Team A.

## Erhaltungsregeln

Bestehende Profile, Lernstände, Belohnungen, Schreibtrainer und Journal bleiben
erhalten. Kein Main-Merge, kein Force-Push, kein Austausch der Originalfigur,
keine neue kostenpflichtige Schnittstelle. Neue Nachweise gelten ausschließlich
für ihren tatsächlichen Quellstand und Prüfumfang.
