# LUMO-Schreiblabor · 9. Dezember 2026

Ausgangspunkt: privater Flutter-Stand fe7a75b21f029a2e08856ed9e057a32c57f2d831.
Ein eigener großer Einstieg unter Deutsch und die Akademie-Karte führen in das
Schreiblabor. Geschichten mit vorgegebenen Wörtern behalten den direkten
Schreibcoach; Wortdiktat und bestehende Profile bleiben erhalten.

- Freihand: Bei einem Fehler erklärt Lumo den konkreten Befund und zeichnet vor.
  Das Kind kann Striche ergänzen, den letzten Strich rückgängig machen, an der
  Spur üben oder frei neu beginnen. Nachspuren allein beendet die Aufgabe nicht
  und löst keine Belohnung aus. Nach einem freien Treffer bleibt Weiter manuell.
- Formprüfung: Lokaler Abgleich gespeicherter Strichformen, kein cloudbasiertes
  oder trainiertes Handschriftmodell. b/d werden nur dann gezielt bemängelt,
  wenn die verwechselte Form mit Abstand besser passt. Offene O/o/0 bleiben
  unvollständig. Runden und punktgenaue Eingabe werden nicht als Klick-Quiz
  simuliert. Keine Handstriche verlassen das Gerät.
- Sprachmissionen: 8 Groß-/Klein-Aufgaben, 8 Beistrichaufgaben, 6 Satz-Detektiv-
  Aufgaben. Üben bietet eine Denkfrage und Korrektur im selben Satz; im Test
  zählt der erste Versuch und danach folgt die Erklärung. Beistrichaufgaben
  lassen echte Positionen setzen/entfernen und enthalten auch einen Satz ohne
  Beistrich. Kein freier Aufsatzkorrektor.
- Grundlage: [Amtliches Regelwerk des Rats für deutsche Rechtschreibung](https://grammis.ids-mannheim.de/rechtschreibung).
- Bestehende Originalclips darf der Freihandcoach abspielen, ohne Ersatzstimme
  bei fehlender Aufnahme. Die neuen Sprachmissionen zeigen ihre Erklärungen
  derzeit als Text. Keine neue Sprachaufnahme und keinerlei Live-KI-Freigabe.

Prüfbeleg: Im alten Stand fehlte die Schreiblabor-Route; ein geschriebenes Muster-d war als b
akzeptiert. Die neuen Regressionstests reproduzieren das und prüfen den
Korrekturfluss. 68 gezielte Flutter-Tests und vier Capture-Läufe auf logischen
Telefon- und Fold-Größen bestanden. Die daraus erzeugten fünf Bilder sind
gerenderte App-Ansichten, keine echten Fold7-Fotos. Kein Android-Bau, keine
Geräte- oder Storefreigabe. Die Handschriftqualität echter Kinder mit Finger
und Stift und weitere altersgerechte Sprachaufnahmen bleiben zu prüfen.
