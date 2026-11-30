# LUMO Team B – Zuständigkeiten und geprüfte Ausgangspunkte

Stand: 30. November 2026, Europe/Vienna. Abgeschlossene Teillieferung; keine Gesamtfreigabe.

## Konkrete Zusammenarbeit

Heinz hat die Arbeitsteilung mit dem anderen Chat und die Übernahme der übrigen
Bereiche beauftragt. Der vollständige schriftliche Parallelauftrag von Team A
wurde gelesen. Drei tatsächlich ausgeführte Fachagenten bearbeiten Lerninhalte,
Baby LUMO/Tutor und Store-/Datenfluss-/Lizenzunterlagen. Die Koordination erfolgt
über Dateien und GitHub; es wird kein direkter Livezugriff auf den anderen Chat
behauptet.

- Team B: [PR #578](https://github.com/Ullmann27/lumo-lernen/pull/578),
  `release/team-b-learning-tutor-store-20261130`.
- Team-B-Basis: `6ca8a0182dd932994e0e6cdadb49e6eb3df894e3`,
  [Workshop-PR #575](https://github.com/Ullmann27/lumo-lernen/pull/575).
- Zuletzt gelesener Team-A-Stand: [PR #579](https://github.com/Ullmann27/lumo-lernen/pull/579),
  `release/team-a-store-readiness-20261130`,
  `da4b2b0606c118c1bdeac533ebaaa2d407370b28`.
  Sein PR-Text weist Lerninhalte, Tutor und Storeunterlagen ausdrücklich PR #578 zu.
- Team As `COORDINATION.md`, `team-a/HANDOFF.md` und `team-a/TASKS.md` wurden an
  dieser exakten Revision gelesen. Der Dateivergleich zeigte keine überlappenden
  Änderungen. Diese Momentaufnahme ist kein Nachweis einer ausgeführten Integration.
  Beleg: `evidence/team-a-coordination.json`.

## Tatsächlich bearbeitete Bereiche

| Verantwortung | Dateien | Ergebnisumfang |
| --- | --- | --- |
| B1 Lernwerkstatt | `lib/features/learning/lab/learning_workshop_catalog.dart`, neue `learning_workshop_language_guides.dart`, `learning_workshop_german_guides.dart`, `learning_workshop_writing_guides.dart`, fachliche Tests | Vorhandene Architektur und alte Führungen erhalten; neue konkrete Erklärwege, Antwortprüfungen, Rückmeldungen und sieben interaktive Sprachmodelle |
| B2 Baby LUMO | `lib/core/lumo_learning_narration.dart`, `learning_workshop_guide_screen.dart`, neue `learning_workshop_tutor_card.dart`, zugehörige Tests | Originalfigur, explizite Sprachausgabe, Tempo/Pause/Wiederholung, Profil-/Routen-/Audiobesitz, zugängliche Bedienflächen |
| B2 Lernhilfe/Transport | `lib/core/lumo_visual_aid_service.dart`, `lib/core/lumo_ai_proxy_client.dart`, Transport-/Datenschutztests | Lokale Bildhilfe, geprüfte Inhalte und begrenzte Kontextdaten; keine behauptete universelle Anonymisierung |
| B3 Sachunterricht | `learning_workshop_science_guides.dart`, `SCIENCE_GUIDES.md` | Fachlich gegengelesene, lokal nutzbare Beispiele zu den vorhandenen Einheiten |
| B3 Store | `docs/release/2026-11-30/team-b/store/` | Vollständige Entwürfe, offizielle Quellen, Datenfluss-/Medien-/Lizenzinventare, noch offene externe Voraussetzungen |
| Koordination/Lehrer | `lib/core/lumo_brain.dart`, neue `lib/domain/learning/local_teacher_math.dart`, `lib/features/teacher_mode/local_teacher_picture.dart`, `lumo_teacher_screen.dart`, dazugehörige Tests | Ganze, eindeutig unterstützte Rechenfragen; originale lokale Bilder; Profil-/Freigabe-/Audiobesitzschutz |
| Übergabe | `SCOPE.md`, `TASKS.md`, `EVIDENCE.md`, `HANDOFF.md`, `evidence/`, schmale ergänzende Hinweise in `STATUS.md` und `CONTINUE.md` | Nachvollziehbare Quellen, echte Protokolle und Fortsetzung |

## Abgrenzung zu Team A

Android-/Gradle-/Manifestdateien, Paketkennung, Version, Signierung, Lockfiles,
SDK-/Engine-Konfiguration, Godot/Spiele, native Brücke, zentrale Navigation,
Produktionsskripte, finale Quellintegration, GitLab-Gegenprüfung und APK/AAB
bleiben bei Team A. Team B startet keine konkurrierende Produktion.

Bestehende Profile, Lernstände, Belohnungen, Schreibtrainer und Journal werden
nicht ersetzt. Originalressourcen werden eingebunden, nicht umgezeichnet.
Kein Main-Merge, kein Force-Push, keine kostenpflichtige Schnittstelle und keine
Storeeinreichung. Die vollständige Katalogabdeckung, soweit nachgewiesen, ist
keine vollständige österreichische Lehrplanabdeckung.
