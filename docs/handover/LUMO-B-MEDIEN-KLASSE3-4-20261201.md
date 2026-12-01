# LUMO B · Medien Klasse 3/4 und Lernabenteuer – Handoff (1.12.2026)

Rolle: GROK-B – LUMO Character & Story Studio (Masterauftrag 01_MASTERPROMPT_GROK_LUMO_2026-12-01, Abschnitte 5/8/9/13).
Auftrag: Rest Phase B laut `docs/handover/AUFGABEN-AUDIT-20261124.md` (Commit 29c67bcb, Abschnitt „Bilder in Textaufgaben“).

## Basis

- Branch `lumo-b/medien-klasse3-4`, abgezweigt von `release/team-a-store-readiness-20261130` @ ba28ae6b (Head von PR #579).
- Grund: `main` (f53fb644) enthält weder `lib/features/learning/renderers/story_scene_images.dart` noch
  `assets/lumo_design/task_objects/story3d_*.webp`. Die Szenenbild-Zuordnung existiert erst ab der #579-Linie.
  Der Motion-Branch von Chef HAUPTBOT (`grok/motion-lernaufgaben-20261201` @ 507d4d0e) baut auf derselben Basis auf.
- Kein Merge nach main, kein Force-Push, nichts gelöscht.

## Schreibbereich (nur additiv)

- `assets/lumo_design/task_objects/story3d_k3_*.webp`, `story3d_k4_*.webp` (neue Szenenbilder)
- `assets/lumo_design/quest_scenes/*.webp` (neue Bilder für Lumo-Quest-Seiten)
- `lib/features/learning/renderers/story_scene_images.dart` (nur neue Zuordnungsregeln)
- `lib/features/story/quest_scene_images.dart` (eigene neue Komponente B, nicht das Widget von A)
- `lib/features/story/lumo_story_reader_screen.dart` (eine eingehängte Bildzeile für Quest-Seiten, sonst unverändert)
- `test/story_scene_images_test.dart`, `test/quest_scene_images_test.dart`
- `docs/handover/LUMO-B-MEDIEN-KLASSE3-4-20261201.md`, `docs/provenance/lumo-b-medien-20261201.json`

Nicht angefasst: `lib/widgets/design/lumo_task_motion.dart` (HAUPTBOT-Motion), Sternenkristalle (#580), Website.

## Stilquellen (nur gelesen)

- Vorhandene 21 `story3d_*.webp` (768×576, WebP, 29–95 KB): warmes 3D-Animationsfilm-Licht, Kinder im österreichischen Alltag, keine zählbaren Mengen.
- Lumo-Figur: `assets/lumo_design/fox/*.png` (orange-weißer Fuchs, Fliegerbrille auf dem Kopf, dunkelblaue Jacke mit cyanfarbenem „L“).
- Figma 0JFJoDxz7rZNKVNAvNYqxx, Node 7:75 (Screenshot über Figma-Connector), `/workspace/lumo-design-ziel/lumo-ziel-1..4.pdf`.
