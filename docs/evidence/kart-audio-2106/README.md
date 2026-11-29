# Originalbelege zur Audio-Testversion 2106

## Build und Prüflauf

Die installierbare APK stammt aus Hostcommit `26251284f14943ff6741ab3f7af9ef27f03e3811` mit Godot-Pin `b28667005e1db285c69b4142565b11c23b86ad12`. [Run 46292922004](https://github.com/Ullmann27/lumo-lernen/actions/runs/46292922004) ist in Versuch 2 erfolgreich. Der erste Versuch scheiterte ausschließlich am Ressourcenabschluss des Racing-Jobs. APK und erfolgreiche Android-Tour wurden für Versuch 2 übernommen; ihre IDs, Größen und Digests blieben identisch.

## Inhalt

- `android/`: zehn vollständig und unverändert aus dem ursprünglichen Android-Artefakt entnommene JSON-Dateien. Die Herkunft, ZIP-CRC-Prüfung und einzelnen SHA-256-Werte stehen in `android/provenance.json`. Die dort ebenfalls aufgeführte große Datei `native-starts.json` wurde geprüft, aber nicht hier dupliziert; das originale verbindliche `NATIVE-GAME-STARTS.json` ist enthalten.
- `host/attempt-1-final-evidence.json` und `host/attempt-2-final-evidence.json`: getrennte Zustände und Jobidentitäten. Die API vergibt für übernommene erfolgreiche Jobs in der Ansicht des zweiten Versuchs neue Job-IDs; das bedeutet keinen erneuten APK-Bau oder Android-Lauf.
- `host/*-excerpt.log`: ausgewählte Originalzeilen abgeschlossener Jobs. Diese Dateien sind ausdrücklich Auszüge, nicht die vollständigen Jobprotokolle. Die vollständigen Protokolle sind über die verlinkten ursprünglichen Jobs erreichbar.
- `host/original-racing-retry.zip`: vollständiges unverändertes Originalartefakt 15325960893, lokal vollständig erneut gehasht: 29.164 Bytes, SHA-256 `ac536a1c9b7a544f6cff648348b8b7cbd940b3ce55fc378fb18a9e5b28cc9d67`.
- Die endgültigen nativen CI-Belege sind getrennt nach Review-Head und tatsächlichem Checkout archiviert. Die Audio-Prüfprojekt-PCKs aus Push und PR werden nicht mit dem vollständigen APK-PCK gleichgesetzt.

## Grenzen

Die Android-Prüfung verwendet einen x86_64-Emulator mit künstlichen Testprofilen. ARM64 enthält dasselbe PCK. Physische Audiowiedergabe, Geräteleistung/60 FPS und ein abgeschlossenes Zwei-Runden-Rennen mit Belohnung sind dadurch nicht nachgewiesen. Die Abweichung des Eltern-Hilfezählers und die nicht blockierende Core-Memory-Warnung sind im Abnahmebericht ausdrücklich dokumentiert.
