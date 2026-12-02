# Baby-LUMO in der Kugelwerkstatt

Die Lernszene öffnet sich in Klasse 1 über **Mit Baby-Lumo üben → Kugelwerkstatt mit Tim**. Sie verwendet die reguläre Aufgabeninstanz, Antwortauswertung und Fortschrittsspeicherung. Die antippbare HTML-Datei aus der Übergabe ist eine separate Vorschau.

## Herkunft und Reproduktion

- Die Geometrie, Textur und Gesichtsformen kommen aus dem violetten Projektmodell `tools/baby_tutor/media/Baby-LUMO.glb` und dem dazugehörigen mobilen Mesh. Die 13 Körperbewegungen stammen aus der Blender-Arbeit in der bereitgestellten Godot-Probe. Das Originalarchiv `LUMO_Codex_Uebergabe.zip` hat SHA-256 `70ea5dd080d1a6f23fa28873ae3e2e91f8b0ada306e5583741a1cc8043e24d22`.
- Mit Python, NumPy und SciPy erzeugt `python tools/baby_tutor/retarget_learning_motion.py /pfad/zur/Probe/LUMO_Lerncoach_Rig.glb tools/baby_tutor/media/Baby-LUMO.glb assets/baby_tutor/mesh.json ausgabe` das animierte GLB und die beiden mobilen Bewegungsdateien. In der APK liegen die Geometrie und die Bewegungstabellen unter `assets/baby_tutor/`. Der Flutter-Renderer wendet die Knochenmatrizen auf die Gesichtsformen an. Ruhige Darstellung, unterbrochene Wiedergabe und fehlende 3D-Daten haben einen eigenen Darstellungsweg.
- Das Ausgangsrig mit Fliegerbrille hat 67 Knochen. Das violette Modell verwendet 27 gewichtete Knochen, darunter drei Fingerbereiche je Pfote, je ein Ohr und ein Zehenbereich sowie zwei Schweifknochen. Die Pfoten bleiben stilisiert. Lider, Blick und Mund verwenden die vorhandenen Blendshapes.
- Die sechs Werkstattzeilen stammen aus dem bestehenden lokalen deutschen F2-Stimmprofil von LUMO (Supertonic 3). Die Mundformen wurden aus der **dekodierten jeweiligen Aufnahme** mit Rhubarb 1.14, Erkennung `phonetic`, abgeleitet und mit 20 Bildern pro Sekunde im vorhandenen Stimmkatalog gespeichert. Körperclips haben keinen Sprachkanal. Tim verwendet die vorhandene gezeichnete Figur.
- Maßgebliche Flutter-Prüfungen sind `test/learning/lumo_marble_tutor_test.dart`, `test/learning/honest_practice_flow_test.dart` und `test/learning/baby_tutor_3d_test.dart`. Sie decken getrennt Bewegungsdaten, Audio-Besitz und die Antwortauswertung in der echten Lernansicht ab.

Die erste Tafel steht im selben Blickfeld rechts neben der Figur. In der Frontansicht zeigt die anatomisch linke Pfote nach Bildschirm-rechts. Der Zeigegipfel bleibt sichtbar, bis das Kind weitergeht. Nach der richtigen Antwort verbleibt die Werkstatt bei der gesprochenen Auflösung. „Nächste Aufgabe“ wechselt über den normalen Aufgabenfortschritt.
