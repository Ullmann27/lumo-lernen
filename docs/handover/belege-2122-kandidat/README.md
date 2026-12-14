# LUMO auf dem Handyformat · Vergleich mit 2120

| Bildschirm | Nachweis |
|---|---|
| Startseite | [Hochformat](start-hoch.jpg) und [Querformat](start-quer.jpg). Im Querformat sind beide Lernstarts gleichzeitig erreichbar. |
| Lernen → Uhr lernen | [Stummer Film](uhr-einflug.mp4). Die Uhrzeit gleitet ins Bild. Die vier Antwortfelder bleiben an ihrem Platz. Links läuft 2120, rechts der Kandidat. |
| Kart → Werkstatt → Flügel → Hecklippe | [Vorher und nachher](teilewerkstatt-quer.jpg). Die ausgewählte Kachel zeigt das Teil, den Namen und sechs Sterne. |
| Kart → Rennen | [Messung aller 21 Strecken](strecken.csv). Je zwei Runden mit gleichem Startwert auf „Gemütlich“. |

**Quellen.** 2120 verwendet Flutter `241ce2f7` und Godot `45c1d0a9`. Die Änderungen liegen im [Flutter-Draft #607](https://github.com/Ullmann27/lumo-lernen/pull/607) und im [Godot-Draft #258](https://github.com/Ullmann27/lumo-godot/pull/258). Geprüfter Flutter-Produktcode `b406cf6e`, nativer Stand `a17a798a`. Der Gesamtstreckentest lief auf `c7b3353`. Der spätere Sternensee und die Handhaltung wurden separat geprüft.

**Lokale Prüfung.** Flutter 3.44.9 mit 4.754 bestandenen und 194 übersprungenen Tests. Analyzer mit null Fehlern, vier Warnungen und 329 weiteren Hinweisen. Die Vorher/Nachher-Ansichten stammen aus den echten Flutter-Screens mit Testprofil und aus der Godot-4.6.3-Werkstatt. Die Lernbilder wurden bei 1080 × 2400 und 2400 × 1080 gerendert. Die Werkstatt wird bei 2400 × 1080 mit simuliertem Touch verglichen. Der Film zeigt 26 aufeinanderfolgende Flutter-Frames bei 25 Bildern pro Sekunde und anschließend das Ruhebild.

**Android-Abnahme offen.** Ausgeliefert ist 2121. Der Host bindet weiterhin den nativen Stand `6a9d198a`. Die ARM64-Wischprüfung, die getrennte Reproduktion des Hängers und der Fold7-Gerätetest sind offen. Für diese Änderungen liegt keine installierte APK vor. Bordwerfer, Magazine und drei Meisterkarts stehen aus.
