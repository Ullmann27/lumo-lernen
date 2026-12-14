# Baby-Lumo: Flanke/Hüfte beim Armheben und Schulter beim Mischen (6.12.2026, Folge zu #612)

Ausgang: `b290d00f`. Die Gesichtskorrektur aus #612 bleibt unverändert (`steady_face.py --check` meldet 0).

## 1. Flanke und Hüfte ziehen beim Armheben mit

Ursache: Meshy hatte Unterarm und Hand in die Hoodie-Flanke gewichtet (612 Rumpfpunkte, bis 84 %) und Hüfte und Beine in Ärmel und Pfoten (791 Punkte, bis 55 %). Rumpf und Ärmel haben im Netz keine gemeinsamen Dreiecke.

Korrektur (`tools/baby_tutor/free_arms.py`): 619 Rumpfpunkte verlieren Unterarm und Hand, der Oberarm läuft am Rumpf zwischen y 0,95 und 0,85 aus; 791 Ärmel- und Pfotenpunkte verlieren Hüfte und Beine. Kein Kopfpunkt und kein Bewegungsbild geändert. `meshy_motion.bin`: `6da4aca8…` → `273d2a27437d262c9bffbaf04bb4654651a68aa8c61c488df8a5c62fa5be0892`.

| Clip | Flankenhub über die Hüfte vorher → nachher | Rumpfkanten über 1,5-fach | Ärmelkanten über 1,5-fach |
| --- | --- | --- | --- |
| tafel_hop | 0,51 → 0,11 | 981 → 571 | 1041 → 471 |
| tafel_wave | 0,56 → 0,04 | 721 → 354 | 643 → 310 |
| tafel_think | 0,48 → 0,04 | 912 → 546 | 761 → 457 |
| tafel_show | 0,31 → 0,07 | 819 → 206 | 733 → 388 |
| tafel_yes | 0,37 → 0,06 | 1088 → 473 | 867 → 474 |

Flankenhub: größte Höhe eines Rumpfpunkts zwischen y 0,55 und 0,80 über seiner Lage an der Hüfte, in Modelleinheiten (Figur 2,0 hoch). Kanten: Zahl der Netzkanten, die sich im Clip mehr als 1,5-fach dehnen oder stauchen.

Nicht besser geworden: Die größte Einzelkante am Rumpf dehnt sich bei `tafel_hop` 19-fach statt 11-fach (bei den anderen vier Clips sinkt sie). In `tafel_idle` steigen die Rumpfkanten über 1,5-fach von 112 auf 139. Ärmel tragen weiter Wirbelsäulengewicht (190 Punkte mit mindestens 10 %). In `tafel_wave` Bild 16 liegt die winkende Pfote jetzt sichtbar an der Wange; vorher war sie verzogen.

## 2. Schulter löst sich beim Mischen

Ursache: `blendTutorJoint` normiert die Drehung und mischt die Verschiebung linear; der Drehpunkt wandert.

Korrektur: `meshy_motion.json` enthält jetzt Ruhelage (`pivots`) und Elternknochen (`parents`) der 26 Gelenke (`tools/baby_tutor/joint_pivots.py`). `blendTutorPose` in `baby_tutor_motion.dart` mischt die Drehungen wie bisher und hängt danach jedes Gelenk an seinen Elternknochen. Beide Aufrufstellen (zwischen zwei Bildern, Übergang zwischen zwei Gesten) verwenden es. Der ältere Satz `motion.json` hat keine Gelenkpunkte und verhält sich wie bisher.

Größter Abstand von Schulter- und Oberarmgelenk zu ihrem Elternknochen (`python tools/baby_tutor/joint_pivots.py measure`):

| Fall | vorher | nachher |
| --- | --- | --- |
| zwischen zwei Bildern, tafel_wave | 0,127 | 0,000 |
| zwischen zwei Bildern, tafel_think | 0,080 | 0,000 |
| zwischen zwei Bildern, tafel_hop | 0,064 | 0,000 |
| tafel_wave Mitte → tafel_idle, 25/50/75 % | 0,518 / 0,700 / 0,415 | 0,000 |
| tafel_hop Mitte → tafel_yes, 25/50/75 % | 0,280 / 0,372 / 0,257 | 0,000 |
| tafel_think Mitte → tafel_hop, 25/50/75 % | 0,342 / 0,476 / 0,313 | 0,000 |

Über alle Gelenke bleibt 0,008; so viel steckt schon in den gespeicherten Bildern. An den Enden (0 % und 100 %) weicht die gemischte Haltung höchstens 1,2e-6 von der gespeicherten ab.

## 3. Gesicht und Hals

Gespeicherte Bilder: Augenabstand und Wangenbreite wie in #612 (höchstens 0,5 % und 0,1 %); die Kopfgewichte sind Byte für Byte gleich, die Halsdehnung dort also unverändert (z. B. `tafel_think` 6,4-fach).

Beim Mischen (Kanten an Kopf und Hals, größte Dehnung / Zahl über 1,5-fach, Stand #612 → jetzt):

| Fall | Stand #612 | jetzt |
| --- | --- | --- |
| zwischen zwei Bildern, tafel_think | 6,07 / 167 | 6,03 / 167 |
| tafel_wave → tafel_idle 50 % | 6,04 / 165 | 2,06 / 18 |
| tafel_hop → tafel_yes 75 % | 22,19 / 70 | 1,97 / 12 |
| tafel_think → tafel_hop 25 % | 5,28 / 165 | 3,60 / 96 |
| tafel_talk_open → tafel_yes 25 % | 3,23 / 45 | 3,04 / 53 |

Augenabstand und Wangenbreite bleiben in allen 15 gemessenen Mischfällen bei höchstens 0,2 % und 0,0 %.

## Bilder

- `arme_tafel_hop_bild18_vorher_nachher.png`: links Stand #612, rechts jetzt.
- `mischen_wave_idle_50_stand612_neueGewichte_neueMischung.png`: Übergang `tafel_wave` Mitte → `tafel_idle` bei 50 %; links Stand #612, Mitte neue Gewichte mit alter Mischung, rechts neue Gewichte mit neuer Mischung.

Die Bilder und alle Mischwerte stammen aus einer Python-Nachrechnung von Painter und Mischformel. Sie sind kein Flutter-Bild.

## Geprüft und nicht geprüft

- Gelaufen: `python3 -m unittest tools/baby_tutor/test_arm_rig.py tools/baby_tutor/test_steady_face.py` (6 Tests grün; zwei davon schlagen mit der Hauttabelle von #612 fehl), `free_arms.py --check`, `steady_face.py --check`, `joint_pivots.py --check` (je 0).
- Nicht gelaufen: `flutter analyze`, `flutter test`. Kein Flutter-/Dart-SDK in der Umgebung. `blendTutorPose` und die drei Dart-Tests in `test/learning/baby_tutor_stage_test.dart` sind ungeprüfter Dart-Code. `bake_meshy_motion.py` ist nur übersetzt (numpy fehlt). Kein Gerät, keine APK.
