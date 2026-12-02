# LUMO · Lernmedium „Kaltes Glas“

Das generierte Beispiel ergänzt die Station „Wasserdampf in der Luft“ im
interaktiven Wasserkreislauf in Flutter. Die fachliche Erklärung wird von der
App geliefert: An der Außenseite des kalten Glases kondensiert Wasserdampf aus
der Umgebungsluft. Das Bild ist eine Illustration, keine Messung oder
Originalaufnahme eines Versuchs. Das Medium ist optional, hat keinen Ton und
wird erst nach Antippen geladen. Bei reduzierter Bewegung steht ein Stillbild
zur Verfügung.

- Produktion: KI-generierter Clip über Higgsfield mit Kling 2.6. Es wurden
  keine externen Vorlagen, Personenaufnahmen, Stimmen oder Musik verwendet.
- Generation: 9ca99b7e-5685-4df7-a50b-c678381ab65e.
- Anbieterbedingungen: [Higgsfield Terms of Use](https://higgsfield.ai/terms-of-use-agreement).
- Master: stummes 1920 × 1080 H.264 MP4, 24 Bilder/s, 5,041667 s, 5.208.359
  Byte. SHA-256 `bc132f369cd3536bccaf7b4fdf6825eb73949cb11b1f0f209f25fb0270d61032`.
  Der Master ist nicht im App-Bundle.
- Offline-Animation: `assets/videos/lumo-kaltes-glas.webp`, 480 × 270,
  einmalige Wiedergabe mit 10 Bildern/s, 225.958 Byte. SHA-256
  `e9c12e8e20f4a0c962b9b0ddbdfab77891ca646751d9ad8cbe690beba79d9eb7`.
- Offline-Standbild: `assets/videos/lumo-kaltes-glas-still.webp`,
  640 × 360, 9.706 Byte. SHA-256
  `1f112d5d03e191095b04a918a33e73547a38994c580d1632e38767f1d4fe4c09`.
- Die Flutter-Tests prüfen die Medienwahl bei reduzierter Bewegung, den
  Anschluss am tatsächlichen Aufgabenrenderer und die Dekodierung beider
  Dateien. Die installierte Android-App wurde damit noch nicht geprüft.
