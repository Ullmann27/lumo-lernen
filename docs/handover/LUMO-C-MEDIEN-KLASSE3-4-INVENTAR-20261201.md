# LUMO C · Medien Klasse 3/4 und Quests – Inventar und Werkzeug-/Lizenzbefund (1.12.2026)

Basis: `integration/lumo-grok-20261201` @ 3d1df304, Branch `lumo-c/medien-klasse3-4`.
Vorgänger: B-Handoff `docs/handover/LUMO-B-MEDIEN-KLASSE3-4-20261201.md` (cherry-pick -x fe3911bd).

## Ergebnis in Kürze

- **Keine neuen Bilder erzeugt.** Für den geforderten Bildstil gibt es auf der Box kein Werkzeug mit belegbarem, frei nutzbarem Lizenznachweis (Befund unten).
- **1 von 15 Plätzen gefüllt durch Wiederverwendung** eines bereits im Projekt verwendeten Bildes: Klasse 4 `_s3Buecherei` → `story3d_buecherei.webp` (dasselbe Bild nutzt schon die Klasse-3-Bücherei-Geschichte; es zeigt keine zählbaren Bücher). Kein neues Asset, keine neue Rechtefrage über den bestehenden Stand hinaus.
- 14 Plätze bleiben offen; sie zeigen weiterhin das Themen-Symbol (bestehender Fallback in `storySceneImageFor` → `null`).

## Inventar der 15 Plätze

Ziel-Format jeweils 768×576 WebP, ohne zählbare Mengen (Regel `StorySceneImage.depictedAmounts` in `lib/features/learning/renderers/story_scene_images.dart`).

| # | Platz | Datei:Zeile | Inhalt (fester Wortlaut-Anfang) | Bildidee ohne zählbare Mengen | Zielpfad | Status |
|---|---|---|---|---|---|---|
| 1 | Kl. 3 `_s2Papier` | lib/core/math_task_templates.dart:2058 | „Für die Bastelstunde gibt es # rote, # blaue und # gelbe Papierbögen …“ | Bastelstunde, Papierstapel in Schachtel/Mappe verdeckt | assets/lumo_design/task_objects/story3d_k3_papier.webp | offen (story3d_basteln.webp passt nicht: zeigt lose lila/rosa Bögen) |
| 2 | Kl. 3 `_s2Sessel` | …:2073 | „In der Klasse stehen # Tische mit je # Sesseln. # Sessel werden in den Turnsaal getragen …“ | Kinder tragen einen Sessel durch die Tür Richtung Turnsaal | …/story3d_k3_sessel.webp | offen |
| 3 | Kl. 3 `_s2Sticker` | …:2085 | „Anna hat # Sticker. Ben hat # Sticker mehr als Anna …“ | Anna und Ben vergleichen geschlossene Stickeralben | …/story3d_k3_sticker.webp | offen (story3d_sticker.webp zeigt Jonas mit Geschenk – andere Geschichte) |
| 4 | Kl. 4 `_s3Obstkiste` | …:2111 | „In einer Kiste liegen # Äpfel und # Birnen. Eine zweite Kiste …“ | zwei zugedeckte Obstkisten | …/story3d_k4_obstkiste.webp | offen |
| 5 | Kl. 4 `_s3Sterne` | …:2118 | „Die Klasse bastelt an # Tagen jeden Tag # gelbe und # blaue Sterne …“ | Klasse bastelt, Sterne in Schachtel | …/story3d_k4_sterne.webp | offen |
| 6 | Kl. 4 `_s3Flaschen` | …:2129 | „Für das Schulfest gibt es # Kisten mit je 6 Flaschen Saft …“ | Getränkestand beim Schulfest, Kisten unscharf/verdeckt | …/story3d_k4_flaschen.webp | offen |
| 7 | Kl. 4 `_s3Buecherei` | …:2142 | „In der Bücherei stehen # Bücher. Am Montag …“ | – | assets/lumo_design/task_objects/story3d_buecherei.webp (vorhanden) | **gefüllt (Wiederverwendung)** |
| 8 | Kl. 4 `_s3Sportfest` | …:2152 | „Beim Sportfest starten # Gruppen mit je # Kindern …“ | Startlinie/Ziel beim Sportfest, Kinder angeschnitten | …/story3d_k4_sportfest.webp | offen |
| 9 | Kl. 4 `_s3Einkauf` | …:2163 | „Tim kauft # Hefte um je # € und ein Buch …“ | Tim an der Kassa im Papiergeschäft | …/story3d_k4_einkauf.webp | offen |
| 10 | Kl. 4 `_s3Karten` | …:2177 | „# Sammelkarten werden gerecht an # Kinder verteilt …“ | Kinder tauschen Karten, Stapel verdeckt | …/story3d_k4_karten.webp | offen |
| 11 | Kl. 4 `_s3Zug` | …:2190 | „In einem Zug mit # Waggons sitzen # Erwachsene und # Kinder …“ | Bahnsteig, Zug angeschnitten (Waggonzahl nicht sichtbar) | …/story3d_k4_zug.webp | offen |
| 12 | Quest `q1_apfelgarten` | lib/core/lumo_quest_library.dart:57 | „Lumo und der Apfelgarten“ (Kl. 1) | Lumo im Apfelgarten | assets/lumo_design/quest_scenes/q1_apfelgarten.webp | offen |
| 13 | Quest `q2_baeckerei` | …:122 | „Lumo in der Bäckerei“ (Kl. 2) | Lumo in der Bäckerei | …/quest_scenes/q2_baeckerei.webp | offen |
| 14 | Quest `q3_schatzhoehle` | …:193 | „Lumo und die Schatzhöhle“ | Lumo mit Laterne in der Höhle | …/quest_scenes/q3_schatzhoehle.webp | offen |
| 15 | Quest `q4_sternenflug` | …:264 | „Lumo und der Sternenflug“ | Lumo im Raumschiff vor Sternenhimmel | …/quest_scenes/q4_sternenflug.webp | offen |

Für die Quests gibt es auf 3d1df304 noch keine Bild-Komponente; B plante `lib/features/story/quest_scene_images.dart` (siehe B-Handoff). Ohne Bilder habe ich sie nicht angelegt.

## Werkzeug- und Lizenzbefund

Stil-Referenz: Die vorhandenen `story3d_*.webp` (z. B. `story3d_k3_markt.webp`, `story3d_basteln.webp`) sind fotorealistisch wirkende 3D-Animationsfilm-Renderings mit Figuren. Laut `docs/release/2026-11-30/team-b/store/asset_inventory.json` haben sie den Rechte-Status `asset_specific_grant_and_package_membership_require_review` und keine Herkunftsbelege (`evidence_candidates: []`). Ihr Erzeugungswerkzeug ist im Repo nicht dokumentiert (Commits f4424142, c9bde18c, d0f0cadc von „Lumo HAUPTBOT“ nennen keins).

| Werkzeug | Verfügbar | Lizenz für Ausgabe belegbar? | Eignung für den Stil | Entscheidung |
|---|---|---|---|---|
| Blender 4.2.3 headless (`/workspace/tools/blender`) | ja | ja – Blender ist GPL; gerenderte Ausgaben gehören dem Nutzer (blender.org/about/license) | nein: ohne passende Figuren-/Szenenmodelle nur einfache prozedurale Szenen, deutlich anderer Look als die bestehenden Bilder → Stilbruch zum Original-Design | nicht genutzt |
| Python/Pillow/SVG → WebP aus Projekt-Assets (Fuchs-PNGs `assets/lumo_design/fox/*`) | ja (Pillow 13, WebP ok) | Herkunft der Fuchs-PNGs als Projekt-Original belegbar | nein: flache Collagen passen nicht zum 3D-Film-Look | nicht genutzt |
| Eingebauter Bildgenerator des Bots | ja | **nein** – keine Nutzungsbedingungen/Lizenzurkunde, die ich pro Bild als Nachweis ablegen kann | ja | **nicht genutzt (Lizenzregel)** |
| Runway, Higgsfield, Meshy u. a. | Runway-Connector vorhanden, aber nicht angemeldet | nur mit Konto/Abo; keine Credits kaufen | – | nicht genutzt |

**Konsequenz:** Ein neues Bild im passenden Stil ginge nur mit einem Bildgenerator. Für den habe ich keinen belegbaren Lizenznachweis. Mit Blender oder Pillow ließe sich die Lizenz sauber belegen, aber das Ergebnis würde das Original-Design brechen. Deshalb habe ich nichts erzeugt.

## Was Heinz/Leitung entscheiden muss

1. Einen Bildgenerator mit schriftlichen, kommerziell freien Nutzungsbedingungen freigeben (Konto/Plan von Heinz, keine Käufe durch Bots), dann je Bild Prompt, Werkzeug, Version, Datum, Nutzungsbedingungs-URL und SHA-256 nach dem Muster `docs/design/2026-10-12-board-games/ORIGINAL-ASSET-PROVENANCE.json` ablegen; **oder**
2. ausdrücklich einen abweichenden, prozeduralen Blender-Stil für diese 14 Plätze akzeptieren; **oder**
3. die 14 Plätze beim Themen-Symbol lassen (heutiger Zustand, im Test für Kl. 3 bereits als „bewusst“ vermerkt).

Maschinenlesbar: `docs/provenance/lumo-c-medien-befund-20261201.json`.
