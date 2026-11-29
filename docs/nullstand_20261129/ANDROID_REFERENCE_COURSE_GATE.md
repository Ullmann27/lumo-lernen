# Pflichtstationen für Apex-Lagune und Tiefenrausch

## Stand und tatsächlicher Nachweis

Die bestehende Android-Tour ist um zwei verpflichtende Stationen erweitert. Der
Host-Ausgangspunkt ist `57d98caeee6e7adfcd6554080929a9a4324ecd47`. Dieser Patch
ändert weder Versionsnummer, Native-Pin noch APK-Request und fügt keinen neuen
Workflow oder Testzugang im Produktcode hinzu.

Die lokale kleine Python-Suite besteht mit 18 Tests. Sie prüft synthetische
OCR-/Bild-/Sitzungsgegenbeispiele und die tatsächliche Stationsfunktion mit
ersetzter Geräte-Ein-/Ausgabe. Sie ist **kein Android-Abnahmenachweis**. Ein
Android-Emulatorlauf gegen den endgültigen, gebauten Kandidaten steht noch aus.
Rohprotokoll und genaue Dateihashes liegen in
`evidence/host/android-reference-contracts.log` und
`evidence/host/android-reference-contracts.json`.

## Weg durch das vorhandene Produkt

Jede Station beginnt in Flutter und öffnet über die sichtbare Spiele-Navigation
die vorhandene Lumo-Kart-Karte. Die Tour drückt die tatsächlich beobachtete
Schaltfläche „Strecken“, wählt die gesuchte Kursbeschriftung und drückt den
sichtbaren Start-Footer. Sie setzt keine Launch-Option, schreibt keine native
Sitzung und verwendet keine Debug-Auswahl.

Die Auswahl nutzt die vorhandene `creative_android_probe.native_tap`-Prüfung:
vollständiger aktueller Screenshot, OCR-Beschriftung, zwei stabile Zielbeobachtungen,
unveränderte Quelldatei und erst danach ein Druck innerhalb der beobachteten
Beschriftung. Beide Touchjournale und ihre letzten zwei Originalbilder müssen
auch bei der anschließenden Belegprüfung vorhanden und unverändert sein.

Offscreen liegende Kurse werden in der realen Liste gesucht. Der Produktvertrag
stammt aus `kart_spatial_menu.gd` und `kart_track_stage.gd` im Native-Projekt:
Der Tab heißt „Strecken“, der Footer „Rennen starten“ beziehungsweise „START“;
die Kurskarten zeigen ihren Fortschritt als `0/3 · …` bis `3/3 · …`. Die große
Vorschau verwendet dagegen „0 von 3 Zielen“. Im kurzen Querformat ist die
Überschrift „Rennwelten“ absichtlich ausgeblendet und daher keine Voraussetzung.

Ein Scrollgestus benötigt mindestens zwei getrennte, aktuelle Fortschrittszeilen
zwischen beobachtetem Tab und Footer. Doppelte OCR-Masken derselben Zeile zählen
nicht als weitere Karte. Anfang und Ende liegen innerhalb der tatsächlich
gemessenen Zeilen, in ihrer gemeinsamen Textspalte. Zwei stabile Beobachtungen,
erneute Quelldateiprüfung, maximal 16 Gesten und ein begrenztes Zeitfenster sind
Pflicht. Fehlende oder mehrdeutige Geometrie löst keinen Ersatzdruck aus.

## Wann ein Referenzstart besteht

Für jede der beiden Stationen sind alle folgenden Beobachtungen erforderlich:

- Neue, nicht leere Renn-ID gegenüber der zuvor gelesenen Spielspeicherung;
  eine alte Sitzung darf lediglich während des Ladens noch sichtbar sein.
- Exakt `apex_lagune` beziehungsweise `tiefenrausch`, Modus `race`, noch nicht
  beendet, Countdown abgelaufen und eine seit mindestens einer Sekunde laufende
  Rennuhr. Eine zweite Leseprobe muss dieselbe Identität und eine weitergelaufene
  Uhr zeigen. Ein neu gestarteter falscher Kurs wird sofort abgelehnt.
- Neuer `race_world_ready`-Eintrag für genau diesen Kurs und Modus im Protokoll
  des tatsächlich ermittelten Godot-Prozesses. Ein bereits vorhandener Marker
  genügt nicht. Die Prozess-ID muss den Start überleben.
- Tatsächliches gerendertes Rennbild mit dem bestehenden HUD-/Bildqualitätsgate.
  Die Belegprüfung liest das PNG erneut und berechnet die Bildqualitätsmerkmale
  erneut. Screenshot- und Logdateien sind durch Größe und SHA-256 gebunden.
- Keine im vorhandenen Tour-Crashprüfer erkannte LUMO-Fatalmeldung und eine
  sichtbare Rückkehr in Flutter im Hochformat. Rückkehr und Diagnose werden
  auch nach einem fehlgeschlagenen Auswahl-/Startschritt versucht und protokolliert.

Ein Fly-over darf ausschließlich über seine aktuell beobachtete Beschriftung
„Tippen zum Überspringen“ übersprungen werden. Der ältere pauschale Vorschautap
des bisherigen Sonnenhafen-Pfads wird in diesen neuen Stationen nicht benutzt.

Die spätere Lern-/Profil-Persistenzkontrolle der Tour läuft nach beiden Stationen.
Die Berichte müssen außerdem eine zusammenhängende Reihenfolge zeigen: Der
zweite Kurs muss als vorherige Renn-ID die erste Referenzfahrt benennen.

## Verbindliche Integration und verbleibende Grenze

Der bestehende Job `android-tour` setzt `LUMO_ANDROID_REFERENCE_COURSES=1`.
Damit werden beide Stationen ausgeführt und zu harten Tourbedingungen. Der
anschließende Prüfer `tools/android_qa/kart_reference_evidence.py tour` lehnt
deaktivierte, fehlende, doppelte oder fehlgeschlagene Stationen ab, liest die
Originalbelege erneut und erzeugt `tour/REFERENCE-COURSE-STARTS.json`. Auch die
bisherige Paketierung der Android-Belege verlangt daraus beide Kurskennungen.
Die Zahl von sieben Jobdefinitionen bleibt unverändert.

Diese Stationen belegen bei einem tatsächlichen erfolgreichen Androidlauf die
Auswahl, einen begonnenen laufenden Kurs, sichtbare Bilder, die Crashkontrolle
und den Rückweg. Sie behaupten keine zwei abgeschlossenen Runden, keine
physische Fold-7-Abnahme, keine 60 FPS auf einem Gerät und keine hörbare Ausgabe.
Fehlende oder anders erkannte Beschriftungen im ersten echten Lauf sind eine
konkrete offene UI-Probe; sie werden nicht durch erfundene Koordinaten kaschiert.
