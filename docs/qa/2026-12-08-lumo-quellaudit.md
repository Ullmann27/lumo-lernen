# LUMO: Quell-Audit, APK-Referenz 2134

**Ein reproduzierbarer Quellcheck, kein APK-, Bild-, Ton- oder Gerätetest.** Flutter: GitLab-Projekt 88341389, Commit `5683098f060a8558daec257edaa724e8a2795839`. Godot: GitLab-Projekt 88341388, Commit `b004b1e10034ceff9371d441ef0797b5e5b010a4`. Der Validator hat 650 Flutter- und 1.777 Godot-Textdateien aus diesen Revisionen analysiert, ohne ungelesene ausgewählte Textdateien. Er prüft statische Verweise anhand der exakten GitLab-Dateiliste (10.763 Flutter-Dateien, 10.757 Godot-Dateien). Text kam aus dem lokalen Git-Objektspeicher, einem SHA-verifizierten lokalen Treffer oder einem nachgeladenen und SHA-verifizierten Quellblob desselben Commits, niemals unbemerkt aus einem älteren Stand.

| Messwert (eindeutige Pfade) | Flutter | Godot |
|---|---:|---:|
| Statisch aufgelöst | 677 | 1.945 |
| Statisch nicht im Commit gefunden | 4 | 4 |
| Dynamischer Pfad, separat zu prüfen | 18 | 73 |
| Abweichende Groß-/Kleinschreibung | 0 | 0 |
| Geprüfte Godot-Importdefinitionen | – | 880 |
| Abweichende Import-Quellpfade | – | 0 |
| Generierte Godot-Cachepfade, nicht als fehlend gezählt | – | 879 |

## Die acht fehlenden Pfade, eingeordnet

1. **Drei optionale Flutter-Grafiken:** `lumo_math_cutout.png`, `lumo_story_library_cutout.png` und `lumo_story_starmap_cutout.png` fehlen in `assets/lumo_design/fox/`. Die Zuordnung in `lib/widgets/design/lumo_scene_art_panel.dart:33–39` kennzeichnet sie als optional; die Dateien für den Rückfall sind in Git und im Flutter-Manifest vorhanden. Kein leerer Bildschirm daraus nachgewiesen.
2. **Jump-&-Run-Manifest:** `assets/lumo_jump/fox/manifest.json:75` verweist auf `shadow/fox_shadow.png`, die nicht im Stand 2134 liegt. Kein statischer verarbeitender Dart-Aufruf für dieses Manifest nachgewiesen. Das ist eine zu klärende Referenz, kein belegter Grafikfehler.
3. **Kart:** Das High-Detail-Modell `lumo_kart_start_finish_gate_high.glb` aus `scripts/games/kart_meshy_start_gate.gd:4` fehlt. Der Startertor-Renderer prüft die optionale Datei und kann auf das eingecheckte Mobilmodell zurückfallen. Das betrifft nicht die Fahrzeugvorschau-Regression.
4. **Weltraum:** Die optionalen Cinematic-Dateien `startfilm.ogv` und `startfilm_end.webp` fehlen. `scripts/learning/weltraum/space_expedition.gd:323` fällt auf den Start in der Engine zurück (bzw. direktes Cockpit bei reduzierter Bewegung). Die optionalen Aufstiegsdateien sind nicht gleich den im Referenz-Build berichteten drei Lernfilmen. Flug, Bildqualität und Ton müssen getrennt geprüft werden. Der Quellstand bezeichnet seine In-Engine-Planetenclips ausdrücklich als ohne Anbieter und ohne aufgezeichnete Stimme (ebenda, Zeile 957); die geforderte deutschsprachige Begleitung während des Freiflugs ist damit nicht bestätigt. Der Flutter-Registereintrag „Weltall“, der Godot-Host-Allowlist-Eintrag `expedition` und die zugehörige Szene sind im Quellstand vorhanden. In der einsehbaren lokalen älteren Kopie fehlt dieser Eintrag im Host. Die ältere Kopie darf daher nicht als Build-Basis für einen Weltall-Einstieg ausgegeben werden.
5. **Native Stimme:** `sulafat_manifest.json` fehlt in `assets/audio/voice/`. `scripts/systems/audio_manager.gd:229` verweigert ohne explizit freigegebenen Stimmkatalog den alten eSpeak-Pfad. Keine ungeprüfte Stimme einschalten, um eine Warnung loszuwerden. Flutter-Sprachausgabe und die ausgewählte ElevenLabs-Stimme werden dadurch weder bestätigt noch widerlegt.

## Funktionsmatrix

Die JSON-Berichte unterscheiden Flutter-App-Bereiche, Startregister, Lernmodule, Portal-IDs, ausgewählte sichtbare Labels, native Einstiegspunkte, Szenen sowie Kart-Modi, Fahrzeuge, Fahrer, Schwierigkeitsgrade, Item-Datensätze und statisch lesbare Strecken. `source_present` und `statically_registered` sind nur Quellmerkmale. `reachable`, `operable`, `functional`, `audio`, `animation`, `persistence`, `restart`, `screen_sizes`, `bug_found`, `bug_fixed` und `fix_verified` laufen nicht automatisch grün: Sie stehen für diese statische Erhebung auf `not_run`, bis jeweils Laufzeitbelege vorliegen. Die Kontroll- und Streckenzeilen `literal_only` sind Kandidaten. Dynamisch aufgebaute Menüs, Lernaufgaben und Strecken erzeugen nicht zwingend literale Labels und sind noch separat zu inventarisieren. Dass ein Asset nicht direkt referenziert wird, ist kein Nachweis, dass es unbenutzt ist. Die Dateien unter `*-local.audit.json` zeigen den lokalen Arbeitsbaum mit Änderungen, nicht den Build 2134.

## Wiederholen

Python 3, für Pins zusätzlich Git. Lokal ohne Netzwerk:

```sh
python3 -m unittest -v test_lumo_system_audit
python3 lumo_system_audit.py --kind flutter --root /pfad/lumo-lernen --json flutter-local.audit.json
python3 lumo_system_audit.py --kind godot --root /pfad/lumo-godot --json godot-local.audit.json
```

Der Pin-Modus benötigt die bereitgestellte NDJSON-Dateiliste und die Textblobs aus dem exakten Checkout; optional ergänzen die zuvor SHA-verifizierten Textblobs unter `pinned/<kind>` einen unvollständigen Git-Objektspeicher. Beispiel:

```sh
python3 lumo_system_audit.py --kind flutter --root /pfad/lumo-lernen \
  --tree flutter.tree.ndjson --overlay pinned/flutter \
  --ref 5683098f060a8558daec257edaa724e8a2795839 --json flutter-2134.audit.json
python3 lumo_system_audit.py --kind godot --root /pfad/lumo-godot \
  --tree godot.tree.ndjson --overlay pinned/godot \
  --ref b004b1e10034ceff9371d441ef0797b5e5b010a4 --json godot-2134.audit.json
```

Sechs Python-Tests bestätigen unter anderem, dass Löschen, falsche Groß-/Kleinschreibung, ein nicht gepackter Unterordner, ein vertauschter Godot-Importpfad , eine entfernte Zielszene und der Wegfall der Expeditionsfreigabe trotz vorhandener Szene erkannt werden; Produktionscode wurde für diese Mutationen nicht verändert. Diese Prüfungen schauen auf Referenzen und Import-Metadaten, nicht auf den Binärinhalt großer Medien, Git-LFS-Auslieferung oder die Verwendbarkeit in einer exportierten APK.
