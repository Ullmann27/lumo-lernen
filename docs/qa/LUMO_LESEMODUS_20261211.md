# LUMO – aktiver Lesemodus hört wirklich zu (11.12.2026)

Anlass: Heinz meldet nach der Geräteprüfung, dass Lumo jeden Satz mit „Ich habe
dich nicht gut verstanden“ beantwortet und die Wortmarkierung dem Lesen nur
verzögert folgt. Betroffen ist „Aktiv Lesen“ (`ReadingContent`), nicht der
separate Reading Buddy.

## Ursachen im Code

- Seit dem Umbau vom 09.12. wurde ein Endergebnis nur bei einer gemeldeten
  Konfidenz von mindestens 0,75 ausgewertet. Die Offline-Erkennung von Android
  liefert meist keinen Wert (Plugin meldet -1) oder 0. Damit endete fast jeder
  Satz als „nicht gut verstanden“.
- Ein Endergebnis mit Leerzeichen am Rand wurde als fremdes Ergebnis verworfen.
- Die Lesespur brach beim ersten nicht passenden Wort ab und blieb dort stehen.
- Nach dem letzten Wort wartete Lumo die lange Stillepause der Erkennung
  (angefordert 6 s) ab.

## Änderung

- Der bekannte Satz wird Wort für Wort geprüft. Ein passender Satz zählt auch
  ohne Konfidenzwert. Eine von der Erkennung selbst gemeldete niedrige
  Konfidenz (unter 0,5) macht aus einem nicht passenden Satz keinen Lesefehler.
- Liegt das Hauptergebnis nahe am Satz und passt eine der eigenen Alternativen
  der Erkennung, wird diese verwendet.
- Neuer Mitleser `ReadingLiveFollower`: geht mit jedem gehörten Wort weiter,
  überspringt Füllwörter und verpasste Wörter, erkennt getrennt oder zusammen
  erkannte Wörter und Ziffern. Die Spur springt innerhalb einer Aufnahme nicht
  zurück. Gelesene Wörter erhalten eine ruhige türkise Spur.
- Sind alle Wörter gehört, fragt Lumo nach 0,7 s das Endergebnis ab. Eine
  korrigierte Vorschau ohne vollständigen Satz bricht das ab. Bewertet wird
  weiterhin nur das Endergebnis.
- Unverändert: Sterne, Bewertungsregeln des Analysators, Übungswort erst nach
  zwei gleichen Treffern, Lesen ohne Mikrofon, Eltern- und Mikrofongrenzen,
  keine Cloud-Erkennung.

## Prüfung

Flutter-Tests am Rechner: Mitleser 9/9, Lesemodus 22/22 (darunter 6 neue
Fälle; Gegenprobe mit der alten Konfidenzsperre: 4 davon scheitern), weitere
Lese-, Sprach- und Intro-Tests 66 bestanden. Bildaufnahme mit halb gelesenem
Satz in drei Größen gesichtet. Echtes Mikrofon, Kinderstimmen und Fold7
bleiben offen, bis die APK auf dem Gerät geprüft ist.
