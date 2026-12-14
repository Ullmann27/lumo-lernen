# Android-Abnahme: Kart-Start und Ruckler während der Fahrt

Stand: 9. Dezember 2026. **Prüfplan, kein Gerätebeleg und keine Freigabe.**

## Vergleich

- A: vorhandene APK 2136, Godot 89da4f8eec6d389c0579f9ff0329f4b2b17854c3.
- B: nächste gemeinsame APK nur nach Quell-/Paketprüfung; erwarteter Kart-Stand enthält Vorschau, Terrain und Rennkamera (zuletzt 2e3b042110ee79197cd5462fe2ee2715c5880c58). Exakte tatsächlich gebaute Quelle, Signatur und Prüfsumme festhalten.
- Fold7 und Tab A11+ getrennt auswerten. Pro Gerät APK, Android, Bildschirmmodus, Grafikprofil, Bildwiederholrate, Temperaturzustand, Akkustand und Stromsparmodus festhalten. Gleiche Strecke, Kart, Gegnerzahl, Eingabefolge und Kamerasicht. Keine echten Käufe, keine privaten Kinderprofile, keine Löschung vorhandener Spielstände.
- Je drei Kaltstarts (Prozess noch nicht im Speicher), drei Warmstarts und drei Rennen auf Bergwelt als Kontrollstrecke. Pro Lauf Menü-Tap, sichtbare Vorschau, erste steuerbare Bewegung und die ersten 30 Sekunden dokumentieren. Eine gerade kontaktfreie Passage, eine Kurve, ein Boost und eine Kollision getrennt markieren.

## Getrennte Messwerte

1. **Start:** Zeit vom Tippen bis zur ersten sichtbaren Reaktion, bis zur Vorschau und bis zur ersten steuerbaren Bewegung. Den reinen Streckenaufbau nicht mit der Ladezeit bis zur ersten Fahrt gleichsetzen. Anzahl der Intervalle über 50 und 100 ms separat dokumentieren.
2. **Bildausgabe:** Android-FrameTimeline/Perfetto, soweit das Gerät die Daten liefert. Median, p95/p99 und Bilder über 33,3 / 50 / 100 ms pro Lauf berichten. Bildschirmaufnahme separat erstellen, damit ihre Last die Hauptmessung nicht verändert.
3. **Kart und Kamera:** Geradeausfahrt ohne Lenkeingabe analysieren. Kamera und Kart relativ zur Fahrbahn getrennt vergleichen; Fahrphysik-Ticks, Kollisionen und Render-Intervalle auf derselben Zeitachse markieren. Boost, Scrollen im Menü, Pause und Rückkehr in ein neues Rennen prüfen. Kein Versatz durch doppelt angewandte Fahreffekte; kein Gleiten nach echtem Positionssprung.

## Vorläufige Kriterien für B

- Auf Fold7 mit bestätigtem 60-FPS-Profil p95 ≤20 ms und p99 ≤33,3 ms anstreben; am Tab im 30-FPS-Profil p95 ≤38 ms und p99 ≤50 ms. Das sind Ziele, keine gemessenen Zusagen. Ein Tab-Profil mit 60 FPS getrennt ausweisen und nicht mit 30 FPS vergleichen.
- B darf die mediane Zeit bis zur Fahrt, p95/p99 oder die Zahl sichtbarer kontaktfreier Sprünge gegenüber A nicht verschlechtern. Wiederholte Hänger über 100 ms nach dem Start sind ein Blocker, sofern sie im kontrollierten Wiederholungslauf reproduzierbar sind.
- Wenn Bildzeiten gleichmäßig sind, aber nur die Ansicht zuckt, Kamera anhand der Positionsdaten weiter prüfen. Wenn Bildzeiten stocken, ohne dass Kameraposition oder Physik auffällig sind, Darstellung/CPU/Render-Pfad getrennt untersuchen. Ohne Gerätedaten nicht auf eine Einzelursache schließen.
- Die Abnahme getrennt von Rekursions-, Headless- und Widget-Tests dokumentieren. Keine APK-Freigabe allein aus dem vorliegenden Prüfplan.
