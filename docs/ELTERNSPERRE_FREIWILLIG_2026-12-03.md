# Freiwillige Elternsperre und Hilfe „Erste Schritte“ – 3. Dezember 2026

Heinz' Auftrag vom 3.12.2026 ergänzt die Vorgabe vom 3.10.2026
(`docs/PIN_FREI_2026-10-03.md`): Eltern sollen den Elternbereich mit einer
eigenen PIN absperren können, wenn sie das wollen. Außerdem soll die App eine
gut sichtbare Hilfe haben, die zur Anleitung auf der Website führt.

## Was gleich bleibt

- Ohne Zutun der Eltern ist der Elternbereich offen. Es gibt keine
  voreingestellte PIN, keinen Wiederherstellungscode und keine Rechenfrage.
- Die alten Namen der früheren Pflichtsperre bleiben in `lib/` verboten
  (`scripts/lumo_repair_guard.sh`). `test/pin_free_access_test.dart` ist
  unverändert und besteht.
- Lernstände, Sterne, Profile, Journal und Belohnungen werden von der Sperre
  nicht berührt.

## Elternsperre

| Punkt | Umsetzung |
| --- | --- |
| Einschalten | Elternbereich → „Gerät und Sicherheit“ → „Mit PIN absperren“. 4 bis 6 Ziffern, zweimal eingeben. |
| Ausschalten, PIN ändern | Nur mit der aktuellen PIN. |
| Wirkung | Jeder Weg in den Elternbereich fragt die PIN ab (`_AppShellState._navigateTo`). Die Freigabe endet, sobald der Bereich verlassen wird. |
| Falsche PIN | Nach 5 falschen Eingaben 30 Sekunden Pause. |
| PIN vergessen | „PIN vergessen?“ → „In 24 Stunden aufheben“. Danach ist die Sperre aus; die Eltern sehen einen Hinweis. Die richtige PIN bricht das ab. |
| Speicherung | Nur ein gesalzener Prüfwert unter `lumo_parent_pin_lock_v1`, nie die PIN. Die lokale Sicherung lässt den Eintrag aus. |
| Unlesbarer Eintrag | Gilt als „Sperre aus“. Niemand wird ausgesperrt. |

Dateien: `lib/core/parent_lock.dart`, `lib/widgets/parent_lock_dialog.dart`,
`lib/features/settings/parent_lock_card.dart`, Anschluss in
`lib/app/app_shell.dart` und `lib/features/settings/settings_content.dart`.

Grenzen: Die Sperre ist ein Kinderschutz und keine Verschlüsselung. Wer die
Geräteuhr vorstellt, verkürzt die Wartezeit von 24 Stunden. Die App sperrt beim
Wechsel in eine andere App nicht neu ab, damit das Speichern einer Sicherung
über den Dateidialog des Geräts weiter funktioniert.

## Hilfe „Erste Schritte“

- Startseite: Kachel „Hilfe“ als erste Kachel der Fächerreihe.
- Elternbereich: Knopf „Hilfe: Erste Schritte“ über dem Intro-Knopf.
- Inhalt: fünf Schritte für den Anfang, sieben Einstellungen für Eltern mit
  dem Namen des jeweiligen Abschnitts, Intro erneut ansehen, „Zum
  Elternbereich“.
- Website: Der Knopf „Anleitung auf der Website“ erscheint nur, wenn eine
  https-Adresse gesetzt ist (`LumoHelpScreen.website`, Bauwert
  `LUMO_WEBSITE_URL`). Er öffnet `#anleitung` im Browser. Bei eingeschalteter
  Sperre fragt er vorher die PIN ab. Die Seite `#anleitung` (Zweig
  `website-familie`) zeigt dieselben Schritte.
- Bauwert: `scripts/build_unified_apk.sh` reicht die Umgebungsvariable
  `LUMO_WEBSITE_URL` an den Bau weiter. Leer bedeutet: kein Website-Knopf.
  Ein Wert, der nicht mit `https://` beginnt, bricht den Bau ab. Im Skript und
  im Code steht kein Standardwert, damit keine Vorschauadresse versehentlich
  ausgeliefert wird (`test/help/lumo_help_screen_test.dart`).
- Offen: Heinz gibt die Adresse für den jeweiligen Bau frei. Bis dahin fehlt
  der Website-Knopf in der App.

Dateien: `lib/features/help/lumo_help_screen.dart`, Anschluss in
`lib/features/home/home_content.dart` und
`lib/features/home/widgets/lumo_subject_register.dart`.

## Geänderte Prüfung

`test/state_persistence_regression_test.dart` verlangte bisher, dass im
Elternbereich das Wort „PIN“ nicht vorkommt. Der Schalter „Mit PIN absperren“
steht jetzt dort. Die Prüfung verlangt stattdessen: kein PIN-Eingabefeld, Sperre
aus, Schalter zeigt „Aus: Der Elternbereich ist offen.“

## Stand der Prüfung

Geprüft im Linux-Arbeitscontainer mit Widget-Tests (`test/parent_lock_test.dart`,
`test/help/lumo_help_screen_test.dart`) und Bildern aus dem echten Widget-Baum
(`test/design/hilfe_elternsperre_capture_test.dart`). Nicht geprüft: Android-Gerät,
Bildschirmtastatur, das Öffnen des Browsers auf dem Gerät. Die Website-Adresse
ist noch nicht freigegeben; bis dahin fehlt der Website-Knopf in der App.
