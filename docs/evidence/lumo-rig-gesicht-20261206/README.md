# Baby-Lumo: Gesicht verzerrt bei erhobenen Armen (6.12.2026)

Basis: `3a171a8c6a0bde67370a2718d1d8da88166928aa`. Betroffen ist der 3D-Baby-Lumo an der Tafel und im Anruf (`assets/baby_tutor/meshy_motion.bin`, 26 Gelenke).

## Nachgewiesener Rigfehler

Meshys Auto-Rigging hat `LeftShoulder`/`LeftArm` und `RightShoulder`/`RightArm` bis ins Gesicht gewichtet: 2.193 von 2.735 Kopfpunkten trugen Armgewicht, 563 davon mindestens 25 %, höchstens 70 %. Auch Augen und Lippen waren betroffen. Jede Armbewegung zog deshalb Wangen und Augen mit.

## Korrektur

`tools/baby_tutor/steady_face.py` begrenzt den Armanteil von Kopfpunkten oberhalb der Naht zum Rumpf (y 1,19 bis 1,25 weich auslaufend) und gibt ihn dem Kopfknochen. 2.043 Kopfpunkte geändert, kein Punkt außerhalb des Kopfs, alle Bewegungsbilder Byte für Byte gleich.

| Datei | SHA-256 |
| --- | --- |
| vorher | `c95e3fc3df89e7986ccbc31e7dfcdd09c207e77b15f0b7dfce8f2eb8613edd77` |
| nachher | `6da4aca8b118c4eb075578a73b1646217b3aa8bd540808f426ab190bf6e088da` |

## Messwerte

Größte Abweichung von der Ruhehaltung über alle Bilder des Clips (`python tools/baby_tutor/test_steady_face.py measure [DATEI]`):

| Clip | Augenabstand vorher | nachher | Wangenbreite vorher | nachher |
| --- | --- | --- | --- | --- |
| tafel_hop | 13,0 % | 0,0 % | 24,8 % | 0,0 % |
| tafel_think | 10,6 % | 0,1 % | 8,7 % | 0,0 % |
| tafel_show | 7,9 % | 0,1 % | 10,2 % | 0,0 % |
| tafel_idle | 7,8 % | 0,1 % | 3,6 % | 0,0 % |
| tafel_talk_open | 7,7 % | 0,1 % | 6,8 % | 0,0 % |
| tafel_talk | 7,6 % | 0,1 % | 6,8 % | 0,0 % |
| tafel_point | 7,6 % | 0,5 % | 14,5 % | 0,1 % |
| tafel_sway | 6,9 % | 0,2 % | 7,1 % | 0,1 % |
| tafel_yes | 6,0 % | 0,2 % | 6,1 % | 0,0 % |
| tafel_write | 5,2 % | 0,2 % | 4,8 % | 0,1 % |
| tafel_wave | 5,2 % | 0,2 % | 9,6 % | 0,0 % |
| tafel_walk | 5,1 % | 0,2 % | 5,2 % | 0,0 % |

Nebenwirkung: Die Dehnung sitzt jetzt in der schmalen Zone an der Kopfunterseite. Größte Kantendehnung dort: `tafel_think` 6,4-fach (vorher 2,3-fach, über die ganze Wange verteilt), `tafel_yes` 4,5-fach, `tafel_hop` 3,0-fach. In den gesichteten Vergleichsbildern (`tafel_think` von vorn und aus ±0,9 rad, `tafel_hop` von vorn) ist dort kein Riss sichtbar; die Zone liegt unter der Wange.

## Bilder

Je Bild links Ruhehaltung, Mitte vorher, rechts nachher: `tafel_hop_bild18_ruhe_vorher_nachher.png`, `tafel_think_bild33_ruhe_vorher_nachher.png`.

Die Bilder stammen aus einem Software-Nachbau des App-Painters in reinem Python (gleiche Kamera, gleiche Hautformel, Flächenfarben statt Farbatlas). Sie sind kein Flutter-Bild und keine Geräteaufnahme.

## Geprüft und nicht geprüft

- Geprüft: `python3 -m unittest tools/baby_tutor/test_steady_face.py` (2 Tests grün), `python3 tools/baby_tutor/steady_face.py --check` (Rückgabewert 0), Byte-Vergleich vorher/nachher.
- Nicht geprüft: `flutter analyze` und `flutter test` (kein Flutter-SDK in dieser Umgebung, nichts nachgeladen). Der neue Dart-Test in `test/learning/baby_tutor_stage_test.dart` ist deshalb nicht ausgeführt. Die Einbindung in `bake_meshy_motion.py` ist nur übersetzt, nicht gelaufen (numpy fehlt). Kein Gerät, keine APK, kein Vergleich mit der Website.

## Weitere Befunde, nicht korrigiert

Punkt 1 und 2 sind im Folgeschritt bearbeitet: siehe `ARME_UND_UEBERBLENDUNG.md`.

1. **Arm hängt an Rumpf und Hüfte.** 513 von 1.331 Arm- und Pfotenpunkten tragen mindestens 10 % Gewicht von Hüfte, Wirbelsäule oder Bein (höchstens 98 %). 399 Rumpfpunkte unter y 0,9 tragen mindestens 10 % Unterarm- oder Handgewicht (höchstens 84 %) und werden bei `tafel_hop` bis 0,56 Einheiten mitgezogen (Figur: 2,0 hoch). Im Bild sind das die hochgezogenen Hoodie-Flanken.
2. **Gelenke lösen sich beim Überblenden.** `blendTutorJoint` normiert die Drehung, mischt die Verschiebung aber linear. Der Drehpunkt wandert: Schulter bis 0,69 Einheiten versetzt bei `tafel_wave` Mitte → `tafel_idle`, 0,65 bei `tafel_think` → `tafel_hop`, 0,41 bei `tafel_hop` Mitte → `tafel_yes`. Auch zwischen zwei gespeicherten Bildern: 0,13 bei `tafel_wave`, 0,08 bei `tafel_hop`. In den gespeicherten Bildern selbst liegt die Lücke bei 0,008.
3. **Übergang in den Stand.** Einmalige Gesten beginnen 0,006 Einheiten neben `tafel_idle` Bild 0 und enden 0,013 bis 0,074 daneben; `tafel_show` endet 0,12 daneben. `tafel_talk` und `tafel_talk_open` beginnen und enden 0,16 bis 0,31 daneben und hängen ganz an der Überblendung aus Punkt 2.
4. **Gehschleife.** Füße schließen exakt (Bild 15 = Bild 0), der Schweif springt am Schleifenende um 0,044. Die Standfußgeschwindigkeit schwankt zwischen 0,36 und 1,47 Einheiten/s bei festen 0,9 der App: Die Füße rutschen. 16 Bilder bei 15 Bildern/s sind für eine Serie grob.
5. **Drehung.** Es gibt keinen Drehclip. Die App dreht die Kamera 0,45 s lang um die Hochachse, während `tafel_wave` läuft; die Füße drehen ohne Schritt mit.
