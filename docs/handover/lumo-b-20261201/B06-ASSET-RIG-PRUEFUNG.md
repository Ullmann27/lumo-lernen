# B06 – Asset- und Rigprüfung Baby-LUMO / LUMO (nur lesend), 01.12.2026

Lumo B (Grok Bot), Masterauftrag B06. **Reine Leseprüfung:** Es wurden keine Medien erzeugt, keine Renderings,
keine Exporte und keine Änderungen an Modellen gespeichert. Medienproduktion (Meshy/Blender) gehört zu Bot C.

## Werkzeug
- Blender **5.2.3 LTS** (hash e13b728c6880), lokal `/home/box/sdk/blender-5.2.3-linux-x64/blender`,
  Hintergrundmodus: `blender -b --factory-startup -P blender_inspect_readonly.py -- <datei>`.
- Skript: [`b06/blender_inspect_readonly.py`](b06/blender_inspect_readonly.py) (öffnet/importiert, zählt, speichert nie).
- Rohdaten je Datei: `b06/*.json`; Eingabe-Hashes: [`b06/inputs.sha256`](b06/inputs.sha256).

## Wichtigste Feststellung: Baby-LUMO ist in Flutter eine 2D-Figur
- Baby-LUMO im Flutter-Lernhost ist **2D**: `lib/widgets/fox/lumo_animated_fox.dart` zeichnet die
  Sprite-Sheets `assets/lumo_jump/fox/sprite_sheets/fox_idle_sheet_transparent.png` und
  `fox_run_sheet_transparent.png` (je 2172×724 RGBA) sowie `assets/lumo_sprite_pack/cheer/cheer_01..08.png`
  (je 512×512 RGBA). Der Code sagt selbst: „This is a 2D sprite animation, not a 3D skeleton or phoneme lip-sync.“
- Ausdrücke (vorhanden): `idle, greet, think, explain, celebrate, comfort` (Enum `LumoFoxExpression`), umgesetzt
  als kleine verankerte Kopf-/Pfoten-/Schweifbewegungen plus 8-Frame-Jubel (< 1,4 s).
- Speicherbedarf dekodiert (berechnet, nicht gemessen): 2 × 2172·724·4 B ≈ 12,6 MB + 8 × 512·512·4 B ≈ 8,4 MB
  ≈ **21 MB RGBA**, einmal gecacht (`_FoxArt._cache`) für alle Avatare. Dateigröße zusammen 2,7 MB.
- **In keinem der beiden Repositories wurde ein 3D-Modell von Baby-LUMO (violetter Pullover) gefunden.**
  Die 3D-Modelle unten sind die Godot-LUMO-Figur (Smart-Rig). Ob sie optisch Baby-LUMO entsprechen, wurde
  nicht geprüft (dafür wäre ein Render nötig, und Renders macht Bot C).

## Geprüfte 3D-Dateien (Ullmann27/lumo-godot)
| Datei | Quelle | Dreiecke gesamt | Knochen | Shape Keys | Aktionen (Dauer) | Texturen |
|---|---|---|---|---|---|---|
| `assets/characters/lumo_animated/Lumo-Animated-Mobile.glb` | `main` @ 2061202a (Blob 53cb01bf) | 30 080 (Körper 30 000 + Icosphere 80) | 65, Wurzel `Root`, inkl. TailBase…TailTip, **keine Ohrknochen** | keine | agree_nod 1,6 s, celebrate 2,0 s, greeting_wave 2,0 s, idle 3,0 s, point_portal 1,6 s, 4 × kart_* 1,0 s | 3 × 1024² |
| `docs/design/2026-10-10-animation/editable/Lumo-Animated-Mobile.blend` | `main` (Blob c8df6f54) | 30 000 | 65 | keine | wie oben, Szene 30 fps (idle 1–91 = 3,0 s) | 3 × 1024² |
| `assets/characters/lumo_facial/Lumo-Facial-Mobile.glb` | **nur** Branch `lumo-kart/menu-strecken-20261117` @ b5956d33 (lokale Kopie), nicht auf `main` | 34 400 (Körper 30 000 + Lider 4 320 + Icosphere 80) | 65 | Körper: LookLeft/Right/Up/Down, JawArticulation; Lider: 8 Blink-Stufen | wie Animated-Mobile | 3 × 1024² |
| `assets/lumo_next/character/Lumo-Learning.glb` | **nur** Branch `lumo-kart/menu-strecken-20261117` @ b5956d33, nicht auf `main` | 35 563 (Körper 30 213 + Lider 4 320 + Gesicht 950 + Icosphere 80) | **67**, inkl. **Ear.L/Ear.R** und Schweif | Körper 17 (Blick, Kiefer, Viseme AA/EE/OH/OU/MBP …), Gesicht 12 (Neutral, AA, EE, OH, OU, MBP, FV, L, TH, Smile, Concern), Lider 11 | 23 Aktionen, u. a. greeting 3,2 s, listening 6,4 s, thinking 5,2 s, explain 4,6 s, point 2,8 s, encourage 3,2 s, celebrate 2,0 s, celebrate_step 2,4 s, idle_breathe 8,0 s, focused_input 9,0 s, unsure 2,6 s, farewell 2,5 s | albedo + normal 1024² |
| `docs/design/2026-10-10-rivals/existing-lumo/candidate/mobile/Lumo-Meshy-Mobile-30k.glb` | `main` (Blob c95c1d36) | 29 999 | **kein Rig** | keine | keine | 3 × 1024² |
| `docs/design/2026-10-10-animation/source/Lumo-Meshy-Smart-Rig-Original.glb` | `main` (Blob e087758e) | 107 466 | 65, generische Namen `Bone_000…` | keine | keine | 3 × 2048² |

Dauer = (Frame-Ende − Frame-Anfang) / 24 fps beim glTF-Import (Blender rechnet glTF-Zeit in Szenen-Frames um).

## Bewertung im Hinblick auf 60 FPS auf dem Galaxy Z Fold7 (Einschätzung, keine Messung)
- **2D-Baby-LUMO (heutiger Flutter-Weg):** eine Avatar-Instanz pro Bildschirm, ein gemeinsamer Bild-Cache,
  Ticker pausiert bei inaktiver Route/Hintergrund/reduzierter Bewegung (`_animate` in `lumo_animated_fox.dart`).
  Die neuen B05/B08-Komponenten fügen **keine** zusätzliche Animation, kein Asset und keine zweite Figur hinzu.
  Für 60 FPS gibt es keinen Grund zur Sorge aus der Asset-Seite; **ein Profile-Mode-Nachweis auf dem Gerät fehlt.**
- **3D in Godot:** 30–36 k Dreiecke, 65–67 Knochen und 1024²-Texturen sind für eine einzelne Figur auf aktueller
  Android-Oberklasse-Hardware üblich. Shape Keys (bis 17 auf dem 30k-Körper) kosten Skinning-/Morph-Zeit und
  sollten im Godot-Profiler geprüft werden. `Lumo-Meshy-Smart-Rig-Original.glb` (107 k Dreiecke, 2048²) ist nur
  Quellmaterial und für die mobile Laufzeit **nicht** geeignet.
- **Nicht geprüft:** Fußgleiten, Pose-Sprünge, Clipping, Loop-Nahtstellen (bräuchten Bildprüfung/Render → Bot C
  bzw. Godot-Profiler), Lizenzen der Meshy-Quellen (siehe bestehende Lizenzinventare in den Repos).

## Folgerungen für B07 (Rokoko/Retargeting), sobald Zugänge da sind
- Zielrig für Retargeting: `SmartRigArmature` aus `Lumo-Learning.glb` (einziges Rig mit Ohrknochen und Visemen);
  Schweif (5 Knochen) und Ohren separat behandeln, da ein humanoider Rokoko-Export sie nicht enthält.
- Es gibt **keinen bestätigten Rokoko-Export und keinen articy-Runtime-Import** (02, Z. 19); die alten Kits
  `LUMO_Articy_Rokoko_Entwicklungspaket.zip` und `LUMO_Marketing_Production_Kit.zip` fehlen (02, Z. 32).
- Die Flutter-App bleibt bis zu einem geprüften Kandidaten beim 2D-Weg (Masterauftrag §8: „integriere zunächst
  vorhandene 2D-Motion/Asset-Fallbacks und liefere 3D als getrennten geprüften Kandidaten“).
