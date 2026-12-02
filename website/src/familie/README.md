# LUMO Familienvorschau

Ausgangspunkt ist der private Website-Stand `e6f895f4b8b9a99a3fa00d317f645fdd03c21401`. Der Builder liest das Originalmedienobjekt aus Git, rekonstruiert beide archivierten V7-Fassungen und prüft ihre SHA-256-Werte. Er übernimmt die Wissenswelt, Modell- und Kartsteuerung, Fachdemos, Kompass, Feedbacklogik, Aufgaben und Denkstützen. Das Wissenslabor der Tutor-Fassung hat den eigenen Einstieg `#wissenslabor`.

## Lokaler Build

```sh
python3 website/src/familie/build.py
```

Die fertige Website liegt unter `website/dist/LUMO-Website-V7.html`. Abbildungen und Programmcode sind eingebettet. Die deutsche Untertiteldatei wird in den Medienordner geschrieben und für den lokalen Dateimodus auch eingebettet. Zum Abspielen der Filme gehören die separat gesicherten Originaldateien in diesen Ordner.

```text
website/dist/
  LUMO-Website-V7.html
  medien/lumo-vorschau.mp4
  medien/lumo.vtt
  medien/original.mp4
```

Beide Wiedergaben beginnen erst nach Auswahl. Der interne Browser-Test verwendet einen vorübergehenden HTTP-Server auf der Loopback-Adresse. Die historische `website/index.html` gehört zur Originalsicherung.

## Browserprüfung

```sh
python3 website/src/v7/test_v7.py website/dist/LUMO-Website-V7.html
python3 website/src/familie/test_preview.py
```

Voraussetzungen sind Python, Playwright, Chromium unter `/usr/bin/chromium`, beide Filme und das Git-Originalobjekt. Die Ergebnisse unter `tests/` betreffen die Browser-Vorschau. Die sechs Fenstergrößen überprüfen unter anderem Bedienung, Navigation und Überlauf. Faltgeräte werden durch schmale und aufgeklappte Fenstergrößen angenähert. Hardware, Screenreader, reale lokale Stimmen, eine Android-App und öffentliche Rechts- oder Tarifabnahme sind separate Prüfschritte.

## Lokale Originalfassungen

| Fassung | Bytes | SHA-256 |
| --- | ---: | --- |
| V7 | 6.453.396 | `f252f774fca8d7b2531b743def29ca4250b424cd95caeea3542f15ea1f483dac` |
| V7(1) mit visuellem Tutor | 6.417.209 | `f23a13de132af539c86ef168e5eb41c176785d1734ed5592e4d014b0ff9dfd75` |

Die vollständigen lokalen Originale liegen in `website/originale/`. Die Rekonstruktionsanleitung für den Archivstand steht in `website/RESTORE-V7.md`.
