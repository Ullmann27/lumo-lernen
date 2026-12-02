# Baby-Lumo an der Rechentafel

Die Aufgabe `bridge-7-5` stammt aus dem vorhandenen Mathe-Katalog. Baby-Lumo zeigt den Weg von sieben über zehn weiter. Fünf eigene Sprachabschnitte begleiten Einstieg, erste und zweite Hilfe, falsche und richtige Antwort. Das Kind bedient die Aufgabe durch Tippen. Sprachaufnahmen von Kindern, Mikrofon und serverseitiger Dialog gehören nicht zum Ablauf.

## Figur und Einbettung

Designvorlage ist die im Projekt vorhandene Datei `assets/lumo_jump/fox/master/lumo_fox_master_512.png`. Der orange Fuchs, sein weißes Gesicht, der violette Hoodie und der gelbe Stern sind im erzeugten Volumen modelliert und texturiert. Auf der nativen Revision `55330e74de6d295d10fa3b9c95820cd37876489e` trägt `assets/characters/lumo_nextgen_chat3/Lumo-Learning-Animated.glb` das Rennoutfit. Der native Einstieg öffnet eine eigene Android-Activity. Für den Unterricht bleibt der Ablauf auf der Flutter-Lernroute. Der Painter projiziert das texturierte Dreiecksnetz aus wechselnden Blickwinkeln und verformt es pro Bild. Große und kleine Ansicht verwenden dasselbe Netz.

Die Produktionsdatei `media/Baby-LUMO.glb` lässt sich in Blender und Godot öffnen. Sie enthält eine Haut mit 17 Knochen, 18 Gesichts- und Körperformen, drei Bewegungsclips und eingebettete Materialtexturen. Der mobile Export in `assets/baby_tutor/` hat 7.445 Punkte, 11.902 Dreiecke, einen 1.024-Pixel-Farbatlas und die zugehörigen sparsamen Formänderungen. Die App verwendet diese Formänderungen für ihre Unterrichtsgesten. Die separate Produktionsdatei wird nicht in die APK gepackt.

Das Basismodell entstand aus einer Projektansicht mit **Higgsfield / Tripo H3.1 Image to 3D**, Standard, Textur/PBR, Ziel 12.000 Flächen, Produktionsauftrag `f9856276-8f75-4984-9164-c8c5fe290f30`. Die Gelenke, Mundformen, Blick- und Zeigebewegungen wurden nach dem Export lokal auf das Netz gesetzt. Die Material- und Ausgabeauffassung des Anbieters steht in Abschnitt 4.4. Die Referenz kommt aus dem Projektbestand. [Higgsfield-Nutzungsbedingungen](https://higgsfield.ai/terms-of-use-agreement) · [Erläuterung zu generierten Medien](https://higgsfield.ai/creator-hub/help-center/account/who-owns-my-generations-and-can-i-use-them-commercially)

## Sprachaufnahmen

Die zehn Sätze stehen in `media/sprachzeilen.json`. Produktionsweg war `scripts/voice/produce_lumo_supertonic_voice.py` mit dem bereits im Projekt festgelegten offiziellen Preset F2, Supertonic 3, 8 Schritten und Tempo 0,98. Je zwei lokal erzeugte Aufnahmen wurden mit 240 ms Pause verbunden, auf −18 LUFS normalisiert und als mono AAC ausgeliefert. Die Markierung des zweiten Satzes steht als `markMs` im Katalog. Rhubarb Lip Sync 1.14.0 im phonetischen Modus lieferte auf dem dekodierten AAC die Zeitmarken für Lippenverschluss, Vokale und Ruhe. Die Formen sind phonetische Schätzungen. Der tatsächlich gemeldete Audiowiedergabestand steuert die Darstellung. [Rhubarb](https://github.com/DanielSWolf/rhubarb-lip-sync/releases/tag/v1.14.0) · [Modelllizenz](https://huggingface.co/Supertone/supertonic-3/blob/main/LICENSE)

## Herkunft aus den Zweigen

PR 557 ist als Entwurf offen. Der Blob von `lib/widgets/fox/lumo_baby_conversation_avatar.dart`, die bisherigen Motion-/Lebenszyklustests und die Dokumentation entsprechen dem bestehenden Integrationsstand. Der Gesprächscontroller, der Fuchs-Painter und die Agent-Ansicht wurden seitdem weiterentwickelt. Der Gesprächsavatar nutzt eine Audiohüllkurve und bleibt am bisherigen Ort angeschlossen. Der Tafelunterricht verwendet eigene lokale Sprachpositionen und mehrere Mundformen. Der Quellvergleich erfolgte mit PR-Kopf `ebffaf2efad0c31fa169c7d9a1d784d94dceb131`. Flutter 606 und Godot 257 liefern die integrierte Ausgangsbasis. [PR 557](https://github.com/Ullmann27/lumo-lernen/pull/557) · [PR 606](https://github.com/Ullmann27/lumo-lernen/pull/606) · [Godot 257](https://github.com/Ullmann27/lumo-godot/pull/257)

Der Paketbau liest aus jeder erzeugten APK die acht Dateien für Mesh, Textur, Untertitel mit Mund-Cues und fünf Aufnahmen zurück. Er vergleicht ihre Bytes mit den Dateien des festgelegten Quellstands und schreibt die SHA-256-Werte in `dist/BABY-TUTOR-ASSETS.json`.
