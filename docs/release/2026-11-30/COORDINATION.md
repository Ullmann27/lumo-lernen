# LUMO Final Release – Zusammenarbeit und Quellenstand

Stand: 30. November 2026. **Integrierte Teillieferung, keine Gesamtfreigabe.**
Der ausführliche [Release-Status](team-a/RELEASE_READINESS.md) ist maßgeblich;
historische Zwischenstände bleiben mit ihren ursprünglichen Belegen erhalten.

## Arbeitsteilung

[Der vollständig kopierfertige Team-B-Auftrag](TEAM_B_PROMPT.md) wurde zuerst
bereitgestellt. Team B hat anschließend tatsächlich in PR578 gearbeitet und
seinen finalen Stand übergeben; es wird keine unsichtbare automatische
Verbindung zwischen Chats behauptet. Die Koordination erfolgt über exakte
Quellcommits, PRs und überprüfbare Übergaben.

| Zuständigkeit | Arbeit und tatsächlicher Stand |
| --- | --- |
| A – Koordination | Aktuelle Quellen verglichen; PR575, finalen PR578, feste KI-Grenzen, Host-Worldübergabe und PR573 integriert; geschütztes Main unverändert |
| A – Android/Produktion | Reset, Compilerfindung, Play-Bauer, APKS-Größenwerkzeug und Git-Übergabe verbessert; Paket-/Signatur-/Geräteabschluss offen |
| A – Godot/Spiele | Sitzkorrektur unabhängig reproduziert; World-Handoff umgesetzt;18 native Eintritts-IDs aus Quellen abgeglichen; eigene Integration in PR251 |
| B1 – Lernen/Didaktik |145 zusätzliche lokale Führungen,238 bestehende Katalogkombinationen, sieben interaktive Sprachmodelle; gezielte Fach-/Regressionstests |
| B2 – Baby LUMO/Tutor | Lokale Rechen-/Bildhilfe, Audio-/Profil-/Lifecycle-Schutz, Originalfigur und freiwillige Sprachausgabe; integriert |
| B3 – Datenschutz/Store |14 Datenwege, Rechte-/Abhängigkeitsinventare, DE/EN-Texte und Datenschutzentwurf; integrierte KI-Sperren in zusätzlicher A-Fassung berücksichtigt |

A kontrolliert Versionen, gemeinsame Navigation, Lockfiles, native Einbettung,
Signatur und Produktionsweg. B verändert diese gemeinsamen Grenzen nicht
nebenläufig. Routinemäßige reversible Integrationen benötigen keine erneute
Freigabe von Heinz. Veröffentlichung, kostenpflichtige Änderungen und
rechtsverbindliche Erklärungen bleiben davon getrennt.

## Exakte übernommene Quellen

| Stand | Identität und Einordnung |
| --- | --- |
| Gemeinsame Produkt-/Testquelle |`f4e5fa752a4d7b5a203338e17d4aed5c56003ce7`, Tree `062d96219625317f54464036ee1ac578948e3b73` |
| Host-Continuity danach |`852e00b624536a0047e48f07ae83f50e23d2b1ef`, Tree `a0d12ab00e9c7aeac36b496d1509d768c33b8515`; Produktdateien unverändert |
| PR575 Voraussetzung |`6ca8a0182dd932994e0e6cdadb49e6eb3df894e3`, mit zwei Eltern in `4aac58a8fceacd8dd77bf383e3afb169c5a73c56` integriert |
| PR578 finale B-Übergabe |`58759111f3c3d7d4f4cb1e3d3406f8977623a496`, in `a59dc153920baa6ed35ca04ff12a9c21f70b4913` integriert; B-Produktstand `34a9a3eda60d5a807db025509e1305eb6308a82e` |
| KI-Grenze |Kanonische Quelle `618c0621c50a50051cafdd470215dc10dc1ab36f` als Elternquelle in `f4e5fa75` erhalten |
| Host-Continuity PR573 |`cd0f473ef172707299dfc5d5035892950e0bfe3f`, als zweiter Elternteil in `852e00b6` erhalten |
| Native Hub-/Sitzquelle |`54b775611e300e3b07b62a0815da434aa6c0aff0`, Elternquelle `0281237fa0a025ab855e4ccf6c465c582f9727ee` (PR248) |
| Native Continuity-Merge |`a21a8b3013bd5b114dc1bf81823d93bb8013fd1a`, Tree `160d98d121087a8d193ca628890f404bc6d27fb4`; zweiter ElternteilPR247 `6025663aac908667c3d4c58d0caf6af54eb5130e` |
| Aktiver Host-PCK-Pin |Unverändert `9616e292c468cea6022351d0eae527248b30d3bf`, Engine 4.6.3; neuer vollständiger nativer Export erforderlich |

Aktuelle erreichbare Zweige: [Host-PR579](https://github.com/Ullmann27/lumo-lernen/pull/579)
und [Native-PR251](https://github.com/Ullmann27/lumo-godot/pull/251).
Reine spätere Belegcommits sind aus ihren aktuellen Heads zu bestimmen.
Vor einer Versionsvergabe Remotezweige, Reservierungen und tatsächliche
Pakete erneut lesen. Die geänderten Produktbytes sind keine neue2110-APK.

## Erhaltene Grenzen und offene Integration

- Der einzelne bestätigte Sitzregressionserfolg oder die begrenzten
  Rückkehrprüfungen ersetzen keinen kompletten PCK-/Spiel-/Android-Lauf. Die
  genaue tatsächlich bestandene World-JVM-Suite umfasst37 Fälle; Zahlen
  unterschiedlicher Prüfschichten nicht zusammenzählen.
- Host-PR571 bleibt getrennt: Sein nativer checkpoint `a007bbf36393f4bd227e2caf551c19421607ef0a`
  enthält die erforderliche Datei `assets/kart/track_stage/clips/lumo_kart_action_v1.ogv`
  nicht. Ein CPU-Vorschaubild ist kein Ersatz. Vorhandener Startweg erhalten.
- Externe Chat-/Aufgaben-/alternative Sprachdienste sind im Kandidaten fest
  gesperrt. Die volle gemeinsame Flutter-/Paketprüfung dieser Änderungen ist
  wegen dokumentiertem Compiler-SIGKILL offen; die anderen Datenwege bleiben
  eigenständige Aufgaben.
- GitHub bleibt führend. Gleicher Tree bei anderer Commit-ID ist keine exakte
  Commitparität. GitLab-Transport und unabhängige vollständige Providerprüfung
  sind noch nicht nachgewiesen; lokale Git-Tests sind kein Ersatz.
- Render ist bevorzugt. Beobachtete Kontingentfehler rechtfertigen den bereits
  vorhandenen Alternativweg, keine kostenpflichtige Änderung und keine neue
  konkurrierende Produktion.

## Nachweise lesen

[Team A](team-a/HANDOFF.md), [Team B](team-b/HANDOFF.md),
[aktueller Prüfstatus](team-a/EVIDENCE.md) und
[offene Aufgaben](team-a/TASKS.md) unterscheiden tatsächliche Quelländerungen,
begrenzte bestandene Tests, gescheiterte Versuche und noch nicht ausgeführte
Pflichtprüfungen. Kein Storeupload und keine öffentliche Veröffentlichung.
