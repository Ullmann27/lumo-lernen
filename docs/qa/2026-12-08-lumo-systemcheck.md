# LUMO-Systemcheck – 8. Dezember 2026

**Referenz:** signierte Test-APK 0.15.23+2134, Produktbasis
`aed0bc45605259cc14854dd6a47fbe96e44a6e20`, Android / ARM64, Godot
`b004b1e10034ceff9371d441ef0797b5e5b010a4`. Kein Neubau für diesen Zwischenstand.

## Schule und Sprachabdeckung

Reproduzierbare Stichprobe: acht Aufgaben je Fach-/Klassen-/Themenkombination,
vier Klassen, acht Fächer, 454 Kombinationen, 3.632 Aufgaben, keine
Generatorfehler. Alle lieferten den vollständigen Aufgabentext. Die
Originalstimme hat im bestehenden Katalog 248 nichtleere Tondateien. In der
Stichprobe passen davon nur 24 Originalaufnahmen zu vollständigen Aufgaben.
Mit eindeutig gleichwertigem Rechenwortlaut stehen 80 Aufgaben zur Verfügung.
Das ist Katalogabdeckung, kein Hörtest und keine Abdeckung aller dynamischen
Aufgaben. Die übrigen Fächer der Stichprobe fanden keine vollständige Aufnahme.
Aufgabenvarianten außerhalb dieser acht Samples sind nicht inventarisiert.

Vor dem Patch war automatisches Lesen auf Klasse 1–2 beschränkt und ein Teil
der falschen Antworten brach die Vorleserückmeldung durch eine Änderung der
Versuchsidentität im nächsten Frame ab. Der Patch übergibt den ganzen Prompt
für alle Klassen, wahrt „Stopp“, die Elternoptionen und den stillen Modus,
ordnet Rückmeldung erst nach der neuen Versuchsidentität ein, und nutzt bei
gängigen Rechenaufgaben gleichwertige Originalaufnahmen, wenn der konkrete
Clip verifiziert ist. Sonderzeichen im Rechenausdruck werden bei der Prüfung
der Stimmenzuordnung nicht gleichgesetzt. Mathe und Silben haben konkrete
Umformulierungen; Textaufgaben behalten alle Ausgangsdaten. Manche neue Sätze
sind noch nicht als Originalaufnahme vorhanden. Die App darf keine andere
Stimme als die Website-Stimme für diese neuen Vorlesewege ausgeben.

Die 19 eigenen Übungsbildschirme (20 registrierte Themen) sind getrennt zu
prüfen. Ihr Quellstand wurde gegen 2134 abgeglichen. Eigene Wege umgehen teils
das gemeinsame automatische Vorlesen. Beispiel Verkehr: ein Fehlversuch
spricht sofort die Lösung statt einer zweiten Fragestellung. Diktat muss
das Zielwort vorlesen, aber nicht die Schreibweise zeigen oder buchstabieren.
In Prüfungsmodi darf nur die Aufgabe vorgelesen werden, keine Hilfestellung.

**Lokal:** 18 Text-/Zuordnungsprüfungen, 37 Flutter-Widgetprüfungen im
Nachhilfe-/Übungsablauf, statische Analyse ohne Fehler. Der Widget-Test nutzt
eine simulierte Audioausgabe; Original-Katalog und Medienexistenz werden
separat geprüft. Kein aktueller Android-Hörtest.

## Auslieferungsstand 2134, keine APK-Abnahme des Patches

- Flutter: 4.890 bestanden, 195 übersprungen; separater Intelligenzjob
  1.081 bestanden, 2 übersprungen. Nicht addieren, da Teilmengen möglich.
- Kart: 22 Strecken/38 Starts im vorhandenen CI-Test, 204 Prüfungen.
  Das ist kein Beleg für die 3D-Vorschau nach mehreren Fahrten auf Fold7.
- Welt: Weltzustand, Atlas, Wiederaufnahme und Missionsintegrität: native
  Tests bestanden. Weltall: Saturnvideo mit dem tatsächlich gepackten
  Spielstand 16 Prüfungen beim Kaltstart, 19 nach Kart; drei Filme vorhanden.
- Kernspiele und Kontrolle: native Gruppen grün, darunter Motorstimmen,
  Eltern-Stummschaltung nach Neustart und gespeicherte Kart-Grafikeinstellung.
- Identität: APK vollständig rückgelesen; Paket, ARM64, Zertifikat, SHA-256,
  16-KiB-ZIP-Ausrichtung und SHA-256 des eingebetteten Godot-Pakets stimmen.
- Android-Tour: GitLab lud genau die APK, startete mangels KVM aber kein
  Android. Fold7 hat bereits die leere Kart-Vorschau als Gerätebefund gezeigt.
- Live-Anruf mit Kindern und reale Bezahlung sind nicht freigegeben oder
  verifiziert. Kinderdaten nicht für Tests übertragen. Eltern-/Minuten-
  Simulation ist kein erfolgreicher Kauf oder Live-Anruf.

## Nächste Freigabeschritte

1. Original-Ton für die tatsächlich erreichbaren statischen Aufgaben und
   klar abgegrenzte Varianten bankweise produzieren und prüfen. Dynamische
   Generatoren brauchen eine gesonderte, nachweisbare Audioabdeckung; ein
   Zufallssample und ein Lautsprecherbutton reichen nicht.
2. Eigenständige Module über denselben Sprachstandard prüfen; Übungen mit
   Zielwort oder Bildern nach ihrer Aufgabenart behandeln.
3. Kart auf mehreren Rückwegen zum Hauptmenü prüfen, Fingerpose und die
   neue Menühierarchie im Bild nachweisen; dann vorhandene Lern-, Weltall-
   und Kernspielprüfungen mit dem gemeinsamen Kandidaten wiederholen.
4. Eine gemeinsame APK erst nach dem vereinbarten größeren Paket, nicht
   nach diesem einzelnen Zwischenstand. GitLab-Minuten bis dahin nicht nutzen.

## Geräteabnahme der gemeinsamen ARM64-APK: Audio und Kernspiele

**Status: offen.** Diese Zeilen ergänzen die bestehenden Prüfungen und ersetzen
keine der drei Systemprüfrunden. Die Standard-Android-Tour läuft auf einem
x86_64-Pixel-5-Emulator mit `-noaudio`. Sie kann Navigation und UI belegen,
nicht hörbaren Ton. Ein erfolgreicher Dateihash, ein ausgelöster Player und
ein grüner Godot-Test zählen jeweils nicht als Hörbeleg. Der aktuelle
Tourcode spielt zudem weder Memory noch Vier Gewinnt bis zum Ende.

Belege immer am gleichen signierten Kandidaten erfassen: Buildnummer, APK-
SHA-256, Gerät und Android-Version, Audioausgabe (z. B. Gerätelautsprecher),
Testprofil und Beobachtung. Fold7 und Tab A11+ getrennt protokollieren. Mit
einem frischen lokalen Erwachsenen-Testprofil arbeiten; keine Kinderdaten,
kein echter Kauf und kein Live-Anruf nötig.

| Physischer Test | Bestanden nur wenn | Stand |
| --- | --- | --- |
| Originalstimme, Lernmenü und Weltall | Bekannter deutscher Fuchs-Referenzclip und eine im Kandidaten nachweislich vertonte Aufgabe mit Hinweis sind vollständig, korrekt und verständlich hörbar; Menü-Musik lässt Sprache verständlich, Cockpit-Ton stoppt beim Verlassen, Stummschalten wirkt und bleibt beim erneuten Öffnen erhalten. Fehlender Originalclip bleibt „nicht vertont“. | Offen |
| Memory und Vier Gewinnt | Je eine Runde am Gerät beginnen, pausieren, wieder öffnen, denselben Spielstand bis zum Ergebnis spielen, Rückkehr zu Flutter prüfen und nach erneutem Öffnen genau eine gutgeschriebene Belohnung nachweisen. | Offen |

Die vorhandenen lokalen Dart-/Godot-Zweiprozessprüfungen für Memory und Vier
Gewinnt werden mit fixierten Ständen vorab als Regel-/Übergabenachweis
verwendet, sobald die passende Testumgebung verfügbar ist. Datei-IPC ersetzt
nicht den Android-Transport. Alte APK-Identitäten der Geräteprüfer nicht auf
einen neuen Kandidaten übertragen. Die Puzzle-OGG-Warnung beim unmittelbaren
Prozessende separat von freigegebenen Szenen im laufenden Spiel und von der
Geräteabnahme protokollieren.
