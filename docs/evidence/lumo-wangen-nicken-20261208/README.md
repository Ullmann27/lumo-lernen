# LUMO anrufen: Wangen ziehen beim Nicken nach unten (8.12.2026)

Basis: `work/lumo-systemcheck-aufgabenstimme-20261208` @ `eb41ee8c44ac836af21f352bdfae7cdce4d7927d` (GitLab).
Auftrag: Heinz, Zusatz „Lumos Animation reparieren“ (Bot 4).

## Was „LUMO anrufen“ wirklich lädt

`lib/features/tutoring/lumo_call_screen.dart` → `LessonPresenter` → `BabyTutorModelView`
(`lib/widgets/baby_tutor/baby_tutor_mesh.dart`). Gezeichnet wird in Flutter selbst
(CustomPainter, `drawVertices`), kein Godot. Modell: `assets/baby_tutor/mesh.json`
(8.428 Punkte, Gruppen, 24 Morphs inkl. `nod` und Mundformen A/E/O/M/F/smile) mit
`albedo.webp`. Bewegung: `assets/baby_tutor/meshy_motion.bin/.json` (`TutorAct.set`,
26 Gelenke, Meshy-Rig). Im Anruf: Zuhören → `tafel_yes` (Nicken), Nachdenken →
`tafel_think`, Loben (`groundedPraise`) → `tafel_yes`, Sprechen → `tafel_talk`/`_open`.
Mundformen kommen aus der Stimme (`visemeAt`) bzw. `cues.json`. `assets/lumo_actor/`
(WebP-Sprites) und die Godot-Ordner `lumo_animated/`, `lumo_facial/`,
`lumo_nextgen_chat3/` werden vom Anruf nicht geladen.

## Ursache

Reihenfolge im Painter: Morphs (Nick-Morph, Mundformen, Lächeln, Blinzeln) auf die
Ruheform, danach Haut mit `meshy_motion.bin`. Kopfbewegung, Gesichtsmorphs und
Mund wirken also auf dieselben Punkte; entscheidend ist, an welchen Knochen diese
Punkte hängen.

`steady_face.py` (6.12.) hat die Armkette aus dem Gesicht genommen, aber nur über
einer waagrechten Naht bei y = 1,19 (weich bis 1,25). Kinn, Unterlippe und untere
Wangen reichen vorne bis y = 1,148. Im ausgelieferten Stand (`meshy_motion.bin`
SHA-256 `273d2a27…0892`) hingen deshalb noch **alle 132 Unterlippenpunkte und 114
untere Kopfpunkte** mit im Mittel 25 %, höchstens 70 % an LeftShoulder/LeftArm bzw.
RightShoulder/RightArm. Beim Nicken bewegen sich Kopf und Schultern verschieden:
die unteren Wangen blieben bis 0,142 Modelleinheiten (Figur 2,0 hoch, Kopf ≈ 0,87)
unter der Kopfbewegung hängen. Die bisherige Messung (Wangenbreite, Augenabstand)
sieht dieses senkrechte Ziehen nicht und blieb grün.

Mundformen bewegen nur Lippenpunkte (|x| ≤ 0,145) und ziehen die Wangen nicht
selbst. Weil die Unterlippe an den Schultern hing, wurde aber auch jede Mundform
beim Nicken mitverzogen.

## Korrektur (kleinstmöglich, am Original-LUMO)

`tools/baby_tutor/steady_jaw.py`: Gesichtspunkte (head, Lippen, Augen) verlieren
jeden Armanteil; Kragenpunkte mit Kopf- oder Halsanteil dürfen zwischen y 1,08 und
1,18 weich auslaufend immer weniger Armanteil tragen. Der Anteil geht im bisherigen
Verhältnis an Kopf und Hals (Hals bleibt, keine starren Wangen). 514 Punkte geändert,
nur Gewichtstabelle; alle Bewegungsbilder (Bytes ab 67.424) unverändert, Modell,
Morphs, Textur, Stimme unverändert. Neu: SHA-256 `713ebc89…f4a1`.
`bake_meshy_motion.py` wendet den Schritt nach `free_arms` an.

## Messung (`python3 tools/baby_tutor/test_steady_jaw.py measure [DATEI]`)

Siehe `messung_steady_jaw_vorher_nachher.txt` und `messung_kanten_und_wangen.txt`.
`tafel_yes` 0,1419 → 0,0264; `tafel_talk` 0,1125 → 0,0260; alle Clips ≤ 0,0323.
Der Rest stammt vom Halsanteil an der Kinnunterseite (gewollt, weiche Naht).
Wangenbreite/Augenabstand (`test_steady_face.py measure`) unverändert ≤ 0,5 %.
Kantendehnung (Kanten über y 1,0): 99,9-%-Wert in 11 von 12 Clips gleich oder besser
(`tafel_show` 2,21 → 2,32). Der Höchstwert einzelner Kanten steigt in `tafel_point`
(7,15 → 10,13), `tafel_write` (7,73 → 13,04), `tafel_wave` (3,37 → 9,56) und
`tafel_hop` (3,33 → 4,80); diese Kanten liegen am Kragen hinter/unter dem Kopf
(z −0,08…0,05, y 1,11…1,16), sinkt in `tafel_idle` (8,64 → 2,72) und `tafel_think`
(13,32 → 5,45). In den Clips ist dort keine sichtbare Kante aufgefallen; nicht auf
einem Gerät geprüft.

## Bewegte Bilder

Erzeugt mit dem echten App-Painter in `flutter test` (Flutter 3.44.9,
`test/learning/lumo_call_nod_capture_test.dart`, `LUMO_NOD_CAPTURE=<ordner>`),
400×400 je Seite, 12 Bilder/s, 40 Bilder (3,3 s): links vorher (`273d2a27…`),
rechts nachher (`713ebc89…`). Szenen: neutral (`tafel_idle`), zuhören (`tafel_yes`,
Zeile bridge wie im Anruf), nicken beim Loben (`tafel_yes` + Lächeln + Nick-Morph),
sprechen beim Nicken (`tafel_yes` + Mundformen aus `cues.json`/intro); je `vorn`
(Blickwinkel 0) und `seite` (1,05 rad).

Ehrliche Grenzen: Software-Rasterung im Flutter-Testlauf, nicht die Android-GPU
(Impeller/Skia) und kein Fold7. Ohne Anruf-Oberfläche, Tafel und Ton; Atmen/Blinzeln
über eine feste Uhr. Die Mundformen folgen den Cues, nicht der Live-Stimme.

## Weitere Befunde, nicht geändert

1. Der alte Morph `nod` (aus dem ersten Rig) bewegt die Unterlippe kaum
   (Restfehler zur starren Kopfdrehung bis 0,022 bei Gewicht 1). Im Anruf läuft er
   ruhig mit 0,10–0,18 mit und beim Loben mit 0,80 **zusätzlich** zum Knochen-Nicken
   `tafel_yes` (doppeltes Nicken, Unterlippe bleibt dann bis ≈ 0,018 zurück).
   Vorschlag fürs Sammelupdate: Morph-Nicken abschalten, solange ein Meshy-Clip läuft.
2. Prüfen auf dem Fold7 im echten Anruf steht aus.
