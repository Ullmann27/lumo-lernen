# Baby-Lumo an der Rechentafel

Die Aufgabe `bridge-7-5` stammt aus dem vorhandenen Mathe-Katalog. Baby-Lumo zeigt den Weg von sieben über zehn weiter. Fünf eigene Sprachabschnitte begleiten Einstieg, erste und zweite Hilfe, falsche und richtige Antwort. Das Kind bedient die Aufgabe durch Tippen. Sprachaufnahmen von Kindern, Mikrofon und serverseitiger Dialog gehören nicht zum Ablauf.

## Figur und Einbettung

Designvorlage ist die im Projekt vorhandene Datei `assets/lumo_jump/fox/master/lumo_fox_master_512.png`. Der orange Fuchs, sein weißes Gesicht, der violette Hoodie und der gelbe Stern sind im erzeugten Volumen modelliert und texturiert. Auf der nativen Revision `55330e74de6d295d10fa3b9c95820cd37876489e` trägt `assets/characters/lumo_nextgen_chat3/Lumo-Learning-Animated.glb` das Rennoutfit. Der native Einstieg öffnet eine eigene Android-Activity. Für den Unterricht bleibt der Ablauf auf der Flutter-Lernroute. Der Painter projiziert das texturierte Dreiecksnetz aus wechselnden Blickwinkeln und verformt es pro Bild. Große und kleine Ansicht verwenden dasselbe Netz.

Die Produktionsdatei `media/Baby-LUMO.glb` lässt sich in Blender und Godot öffnen. Sie enthält eine Haut mit 17 Knochen, 24 Gesichts- und Körperformen, drei Bewegungsclips und eingebettete Materialtexturen. Die Ärmel sind am Unterarm vom Rumpf getrennt und über eigene Stoffringe neu aufgebaut. Schulter und Ellbogen führen die unverformte Pfote in fünf Gelenkstellungen von der Ruheposition an die Tafel. Der mobile Export in `assets/baby_tutor/` hat 8.428 Punkte, 13.550 Dreiecke, einen 1.024-Pixel-Farbatlas und die zugehörigen sparsamen Formänderungen. Die App verwendet diese Formänderungen für ihre Unterrichtsgesten. Die separate Produktionsdatei wird nicht in die APK gepackt.

Das Basismodell entstand aus einer Projektansicht mit **Higgsfield / Tripo H3.1 Image to 3D**, Standard, Textur/PBR, Ziel 12.000 Flächen, Produktionsauftrag `f9856276-8f75-4984-9164-c8c5fe290f30`. Die Gelenke, Mundformen, Blick- und Zeigebewegungen wurden nach dem Export lokal auf das Netz gesetzt. Die Material- und Ausgabeauffassung des Anbieters steht in Abschnitt 4.4. Die Referenz kommt aus dem Projektbestand. [Higgsfield-Nutzungsbedingungen](https://higgsfield.ai/terms-of-use-agreement) · [Erläuterung zu generierten Medien](https://higgsfield.ai/creator-hub/help-center/account/who-owns-my-generations-and-can-i-use-them-commercially)

In Godot 4.6.3-stable (7d41c59c4) wurde das eigene GLB separat importiert. Das Abspielen des Clips „Zur Tafel zeigen“ änderte die rechte Zeigeform nach 1,5 s von 0 auf 0,991. Der Blender-Import bestätigte in Blender 4.3.2 das Skelett, die PBR-Texturen und die sichtbaren Mundformen.

## Meshy-Skelett und Bewegungen an der Tafel

Seit dem 3.12.2026 bewegt sich Baby-Lumo an der Tafel mit einem Skelett und Bewegungen aus **Meshy** (Premium-Konto des Projekts, Auto-Rigging und Animation). Die Figur selbst ist unverändert: dasselbe Netz, dieselbe Textur, violetter Hoodie und gelber Stern. Meshy lieferte ein Zweibeiner-Skelett mit 24 Knochen samt Hautgewichten und darauf die Bewegungen. `bake_meshy_motion.py` bringt beides in das Format der App:

- `pack ROHORDNER` kürzt die Rohdateien von Meshy (je rund 5 MB mit Textur) auf Skelett, Hautgewichte und Bewegungsspuren. Das Ergebnis liegt in `media/meshy/` und lässt sich in Blender und Godot öffnen. Die Rohdateien und die Abruflinks kommen nicht ins Projekt.
- `bake` schreibt `assets/baby_tutor/meshy_motion.bin` und `meshy_motion.json` im Aufbau von `motion.bin`: Gelenke und Gewichte je Punkt, dann 15 Bilder pro Sekunde mit einer 3×4-Matrix je Gelenk.

Der Schweif hat im Meshy-Skelett keinen Knochen. Er behält seine zwei Gelenke aus dem bisherigen Skelett, folgt der Hüfte mit kurzer Verzögerung und wedelt leicht. Jede einmalige Geste beginnt und endet in der Ruhehaltung `tafel_idle`, damit Übergänge ohne Sprung bleiben.

| Clip in der App | Quelle bei Meshy | Auftrag |
| --- | --- | --- |
| Skelett und Gewichte, `tafel_walk` | Auto-Rigging, mitgelieferter Gang | `01a23b19-920b-72dc-9fa9-3e51246480b6` |
| `tafel_wave`, `tafel_talk`, `tafel_talk_open`, `tafel_show`, `tafel_yes`, `tafel_think`, `tafel_hop`, `tafel_sway` | Bibliothek: Big Wave Hello, Talk with Right Hand Open, Talk with Hands Open, Talk with Left Hand Raised, Agree Gesture, Confused Scratch, Hop with Arms Raised, Happy Sway Standing | `01a23b1c-7fd1-7786-bf27-082605b8e9d1` |
| `tafel_point` | Text zu Bewegung, auf das Skelett übertragen | `01a23b1c-8141-7446-a790-55dec9a4ed02`, `01a23b1f-cbfa-72c1-9de3-f17c60e2e5f4` |
| `tafel_write` | Text zu Bewegung, auf das Skelett übertragen | `01a23b1c-8498-75d9-b647-7167887eca8a`, `01a23b1f-ce83-71dc-b707-80c8f414075d` |
| `tafel_idle` | Bibliothek: Idle 3 | `01a23b27-3c83-72a6-9ab2-5d99c0cc9dc4` |

Der Bibliotheksauftrag enthält auch Motivational Cheer und Victory Cheer. Beide sind nicht eingebaut: Der Kopf kippt dabei weit nach hinten oder die Figur dreht sich vom Kind weg. Aus demselben Grund enden `tafel_show` und `tafel_think` vor dem letzten Teil der Meshy-Bewegung. Die erste Ruhehaltung „Idle“ (Auftrag `01a23b24-40b7-776f-9791-5414992bc056`) schaut sich um und zeigt dabei den Rücken; sie ist durch „Idle 3“ ersetzt und liegt nicht im Projekt.

`lib/widgets/baby_tutor/baby_tutor_stage.dart` wählt die Bewegung: Lumo läuft von links zur Tafel, dreht sich zum Kind und winkt. Er erklärt mit den Händen, solange seine Stimme hörbar ist, zeigt auf den markierten Teil, schreibt, solange die Kreide läuft, und reagiert auf richtige und falsche Antworten. Das gilt für die Tafel jeder Aufgabe (`TaskTutorBoard`, „Hilf mir“) und für das Klassenzimmer der Zehnerbrücke. Bei „Bewegungen reduzieren“ oder im ruhigen Modus läuft er nicht herein und nimmt eine einzige klare Haltung ein.

`steady_face.py` hält das Gesicht in Form: Meshys Auto-Rigging hatte Schulter- und Armknochen bis in Wangen, Lippen und Augen gewichtet (2.193 von 2.735 Kopfpunkten, bis 70 %). Bei erhobenen Armen schrumpfte die Wangenbreite um bis zu 24,8 % und der Augenabstand um bis zu 13 % (`tafel_hop`). Oberhalb der Naht zum Rumpf (y 1,19 bis 1,25) läuft der Armanteil jetzt weich aus und geht an den Kopfknochen; 2.043 Kopfpunkte sind geändert, Rumpf, Arme und alle Bewegungsbilder nicht. Danach bleiben Augenabstand und Wangenbreite in allen zwölf Clips innerhalb von 0,5 %. `bake` wendet die Korrektur bei jedem neuen Lauf an; `python steady_face.py --check` prüft die ausgelieferte Tabelle, `python -m unittest tools/baby_tutor/test_steady_face.py` misst die Proportionen.

`free_arms.py` trennt Arme und Rumpf: Meshy hatte Unterarm und Hand in die Hoodie-Flanke gewichtet (612 Rumpfpunkte, bis 84 %) und Hüfte und Beine in Ärmel und Pfoten (791 Punkte, bis 55 %). Bei erhobenen Armen stieg die Flanke bis 0,56 Einheiten über die Hüfte. Der Rumpf verliert jeden Anteil von Unterarm und Hand, der Oberarm läuft am Rumpf zwischen y 0,95 und 0,85 aus, Ärmel und Pfoten verlieren Hüfte und Beine. `joint_pivots.py` trägt Ruhelage und Elternknochen jedes Gelenks in `meshy_motion.json` ein. Damit hängt `blendTutorPose` jedes Gelenk nach dem Mischen zweier Haltungen wieder an seinen Elternknochen; vorher löste sich die Schulter beim Übergang um bis zu 0,70 Einheiten. `bake` wendet beides an. Prüfen: `python free_arms.py --check`, `python joint_pivots.py --check`, `python joint_pivots.py measure`, `python -m unittest tools/baby_tutor/test_arm_rig.py`.

`steady_jaw.py` löst Kinn, Unterlippe und untere Wangen von den Schultern (8.12.2026). Die Naht von `steady_face.py` liegt waagrecht bei y 1,19, das Gesicht reicht vorne aber bis y 1,148: alle 132 Unterlippenpunkte und 114 untere Kopfpunkte hingen weiter mit bis zu 70 % an LeftShoulder/LeftArm bzw. RightShoulder/RightArm. Beim Nicken (`tafel_yes`, im Anruf beim Zuhören und Loben) blieben die Wangen bis 0,142 Einheiten unter der Kopfbewegung hängen; die Breiten- und Augenmessung erfasst das senkrechte Ziehen nicht. Gesichtspunkte verlieren jetzt jeden Armanteil, Kragenpunkte mit Kopf- oder Halsanteil laufen zwischen y 1,08 und 1,18 weich aus; der Anteil geht im bisherigen Verhältnis an Kopf und Hals. Bewegungsbilder unverändert. `bake` wendet es an. Prüfen: `python steady_jaw.py --check`, `python -m unittest tools/baby_tutor/test_steady_jaw.py`, `python tools/baby_tutor/test_steady_jaw.py measure [ANDERE.bin]`.

`steady_nose.py` hält die Nase ruhig: Die Mundformen A, E, O, M, F und smile verschoben vorher auch die Nasenpunkte. Der Mund blendet jetzt zwischen allen Formen über, auch beim Schließen.

Geprüft ist das im Painter und im Widget der App (`test/learning/baby_tutor_stage_test.dart`, Bildfolgen mit `baby_tutor_look_capture_test.dart`). Eine Blender-Sichtung und ein Lauf auf einem Android-Gerät stehen aus.

## Sprachaufnahmen

Die zehn Sätze stehen in `media/sprachzeilen.json`. Produktionsweg war `scripts/voice/produce_lumo_supertonic_voice.py` mit dem bereits im Projekt festgelegten offiziellen Preset F2, Supertonic 3, 8 Schritten und Tempo 0,98. Je zwei lokal erzeugte Aufnahmen wurden mit 240 ms Pause verbunden, auf −18 LUFS normalisiert und als mono AAC ausgeliefert. Die Markierung des zweiten Satzes steht als `markMs` im Katalog. Rhubarb Lip Sync 1.14.0 im phonetischen Modus lieferte auf dem dekodierten AAC die Zeitmarken für Lippenverschluss, Vokale und Ruhe. Die Formen sind phonetische Schätzungen. Der tatsächlich gemeldete Audiowiedergabestand steuert die Darstellung. [Rhubarb](https://github.com/DanielSWolf/rhubarb-lip-sync/releases/tag/v1.14.0) · [Modelllizenz](https://huggingface.co/Supertone/supertonic-3/blob/main/LICENSE)

## Herkunft aus den Zweigen

PR 557 ist als Entwurf offen. Der Blob von `lib/widgets/fox/lumo_baby_conversation_avatar.dart`, die bisherigen Motion-/Lebenszyklustests und die Dokumentation entsprechen dem bestehenden Integrationsstand. Der Gesprächscontroller, der Fuchs-Painter und die Agent-Ansicht wurden seitdem weiterentwickelt. Der Gesprächsavatar nutzt eine Audiohüllkurve und bleibt am bisherigen Ort angeschlossen. Der Tafelunterricht verwendet eigene lokale Sprachpositionen und mehrere Mundformen. Der Quellvergleich erfolgte mit PR-Kopf `ebffaf2efad0c31fa169c7d9a1d784d94dceb131`. Flutter 606 und Godot 257 liefern die integrierte Ausgangsbasis. [PR 557](https://github.com/Ullmann27/lumo-lernen/pull/557) · [PR 606](https://github.com/Ullmann27/lumo-lernen/pull/606) · [Godot 257](https://github.com/Ullmann27/lumo-godot/pull/257)

Der Paketbau liest aus jeder erzeugten APK die Dateien für Mesh, Textur, Untertitel mit Mund-Cues, beide Bewegungssätze und fünf Aufnahmen zurück. Er vergleicht ihre Bytes mit den Dateien des festgelegten Quellstands und schreibt die SHA-256-Werte in `dist/BABY-TUTOR-ASSETS.json`.
