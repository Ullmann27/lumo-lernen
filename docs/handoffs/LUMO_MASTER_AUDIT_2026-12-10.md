# LUMO Master-Audit: Arbeitsprotokoll vom 10.12.2026

Dieses Protokoll hält fest, was am 10.12.2026 auf dem Arbeitszweig
`claude/lumo-120min-candidate-8vwv09` (Host `Ullmann27/lumo-lernen`, nativ
`Ullmann27/lumo-godot`) geändert, geprüft und offen gelassen wurde. Es ist ein
Arbeitsstand, keine Produktfreigabe. Es wurde keine APK gebaut, nichts
veröffentlicht, nichts nach `main` zusammengeführt.

## 1. Wiederherstellungspunkte

| Repository | Stand vor den Arbeiten des 10.12. | Stand bei Abschluss dieses Protokolls |
|---|---|---|
| `lumo-lernen` | `43bc816bd40d26a48a3eedb381fd3c8943ae94bf` | `b45804effb252f53e105717f9b0b30c1066c8361` |
| `lumo-godot` | `f7b2cc4fc86dd858159679d9db03c4b1f68f40c8` | `a25bc40e52b52e327c81d6e1c105e17ea5d24986` |

Beide Stände liegen auf GitHub. Es gab keinen Force-Push und keine gelöschten
Zweige. Rückkehr zum alten Stand ist jederzeit über die Commits oben möglich.

## 2. Was sich geändert hat

### Lern-App (Host)

| Bereich | Commits | Inhalt |
|---|---|---|
| „Lumo erklärt“ zu jeder Aufgabe | `8c2197b79` bis `eb3c95b71` | Erklärungen je Fach mit Lösungsschutz, Tipps zur einzelnen Aufgabe, Tafel mit Weg und Holo-Bild |
| Holo-Lernflächen | `5f5537467`, `9c51e484a`, `a1bac3ec5`, `af7fe9aaf` | Flächen-Labor, Holo-Stunde zu Umfang und Flächeninhalt, Zahlenvergleich bis 999 |
| Schultests und Noten | `8e3cead5e` bis `5d28ce3c2` | Notenmodell 1–5 als Orientierungsnote, eigene Ablage, Rückmeldung ans Kind ohne Notenwörter, Karte im Elternbereich |
| Holo-Denktest | `773569774`, `7b732dfef`, `61856ecf3`, `d88ff51a8` | Rätsel für räumliches Denken, Denkprofil je Bereich mit Hinweis „kein normierter IQ-Wert“ |
| Einstieg beim App-Start | `b41ef49f3` | Einstiegsvideo gleitet in die App, überspringbar |
| Schreiben | `e54058c04`, `e6453eafd` | Wort-Schreibcoach und Buchstaben-Deckblatt im selben Gewand |
| Tutorial | `bef90f364`, `b45804eff` | Geführte erste Runde an echten Bedienelementen, eigener Übungsstand ohne Sterne, XP und Noten |
| Korrekturen | `c509f8072`, `44d16a7eb`, `423d459a0`, `21b0ef67e`, `16e6a0ba7` u. a. | Zehner-Werkstatt wieder erreichbar, Rechteck-Maße, zwei falsche Sachunterrichtsfragen, Satzglieder-Karten |

### Spiele (nativ)

| Bereich | Commits | Inhalt |
|---|---|---|
| Rhythm Party | `0164b1d2`, `2c7602c1`, `ae375d60`, `4c8cc13c` | Eigene produzierte Musik, vier gesungene Lieder, Stimmungsleiste, Sternenfieber, Fan-Karriere mit Rängen und Lied-Medaillen |
| Lumo Kart, Hauptmenü | `0f183d05`, `a03e597e`, `f29952cf` | Startbühne mit LED-Wand der gewählten Strecke, Glanzlauf, Einblenden, Bildfahrt; zwei veraltete Menü-Tests an das Menü vom 08.12. angepasst |
| Lumo Kart, Sonnenhafen | `ae5c12be`, `fd1fb4d3` | Küstenabschnitt 470–985 m neu gestaltet, Aufnahmewerkzeuge |
| Lumo Cards | `d9d66a9d`, `a25bc40e` | Neue Zahlenkarten, lebendige Spielauswahl, Kopfzeile passt auf 360 dp |
| Lumo World | `a269b4a4`, `c06195ea` | Lichterkompass als Gesamtziel in Szene, HUD, Karte und Spielstand |

## 3. Prüfbelege

### Host

- `flutter analyze`: keine Fehler (393 Hinweise und Warnungen im Bestand).
- `flutter test`, gesamte Reihe in zwei Läufen, weil der erste Lauf am
  Zeitlimit des Hintergrundlaufs endete: Lauf 1 (382 Testdateien) ohne
  Fehlschlag bis zum Abbruch bei 4030 bestandenen Tests; Lauf 2 (die übrigen
  361 Dateien) 2733 bestanden, 118 übersprungen, Exit 0; die 18 beim Abbruch
  aktiven Dateien einzeln nachgeholt, 100 bestanden.
- `test/tutorial/lumo_tutorial_flow_test.dart`: 12 von 12.
- Rundgang durch das Tutorial in der Linux-Desktop-Fassung mit Aufzeichnung.

### Nativ (Godot 4.6.3, kopflos, sofern nicht anders genannt)

| Test | Ergebnis |
|---|---|
| `rhythm_career_regression` (neu) | 24 Prüfungen, bestanden |
| `rhythm_party_regression`, `rhythm_tour_regression`, `rhythm_tour_play_regression`, `rhythm_menu_fit_regression`, `rhythm_music_regression`, `first_run_guide_rhythm_regression` | bestanden (2118 / 87 / 21 / 12 Stücke / 56) |
| `kart_hub_showcase_regression` | 101 Prüfungen, bestanden |
| `kart_preview_return_readiness_regression` | 279 Prüfungen, 0 Fehler, 30 Menü-Rückkehren |
| `kart_neon_home_regression` | 3609 Prüfungen, bestanden |
| `kart_neon_readability_regression` | 1117 Prüfungen, bestanden |
| `kart_seated_grip_stability_regression` | bestanden, größte Fingerabweichung 0,06° |
| `cards_rules_regression` | 212968 Prüfungen, 0 Fehler |
| `cards_table_regression`, `cards_durchspiel_regression`, `cards_safe_area_regression`, `cards_opening_regression` | 0 Fehler |

Kart-Menü, Kartentisch, Spielauswahl und Rhythm Party wurden zusätzlich mit
echtem Renderer (Software-Renderer, kein Gerät) in Hoch-, Quer- und
Fold-Format gerendert und am Bild beurteilt.

Geänderte Testerwartungen im nativen Teil: nur `kart_neon_home_regression` und
`kart_neon_readability_regression`. Beide schlugen schon am unveränderten Stand
fehl, weil sie das Menü vor dem Umbau vom 08.12. (`15a30591`) erwarteten. Jede
Änderung ist im Commit-Text von `f29952cf` einzeln begründet; kein nativer Test
wurde abgeschaltet oder übersprungen. Im Host passt `224f802a2` den
Kart-Rundgang an dasselbe neue Menü an.

## 4. Bekannte offene Punkte

- **Kein Gerät:** Nichts davon ist auf einem Android-Gerät bestätigt. Es gibt
  keinen neuen APK-Kandidaten.
- **Vorbestehend rot, unverändert:** `kart_scenery_quality_regression` (20
  Fehler) und `kart_track_theme_world_regression` (42 von 94).
- **Kart „Fahrzeug verschwindet aus der Menü-Vorschau“:** In 30 kopflosen
  Rückkehren nicht aufgetreten. Nachtrag: Der Lauf mit 30 tatsächlich
  gefahrenen Rennen und Renderer (X11, OpenGL) ist abgeschlossen: 339
  Prüfungen, 0 Fehler, 60 Runden, das Kart stand nach jeder Rückkehr in der
  Vorschau. Die zwei protokollierten Reparaturen gehören zu den absichtlich
  eingespielten Fehlern am Testanfang. Am Android-Gerät ist das nicht
  bestätigt.
- **Lumo Cards, Nachtrag:** Wertung mit gestaffelten Zeilen, hochzählenden
  Punkten und Sternenregen (nativ `3feb06c9`), Tisch-Effekte (`e3677ad2`),
  matte Tischkarten (`bbe11d96`). Ein Lauf von `cards_durchspiel_regression`
  schlug unter hoher Rechnerlast an der Echtzeit-Tempomessung fehl (163
  Prüfungen, 1 Fehler), die Wiederholung bestand mit 219/0; der Commit-Text von
  `bbe11d96` nennt den Test als bestanden, obwohl der Lauf davor rot war.
- **Website und Filme, Nachtrag:** Website V12 und fünf neu gebaute Filme sind
  als Dateien übergeben; veröffentlicht ist auf der Live-Adresse nichts.
- **`config/godot-source.json`** zeigt noch auf den älteren nativen Stand; die
  nativen Änderungen des 10.12. sind erst nach neuer Bindung und neuem Build in
  einer APK enthalten.
- **Tutorial:** keine Aufnahmen der Original-Stimme für die neuen Sätze; der
  Demo-Anruf nimmt Eingaben nur per Tippen; bestehende Profile starten das
  Tutorial nicht von selbst.
- **Rhythm Party:** Die Musik wurde gemessen, nicht abgehört.
- **Nicht begonnen:** vollständige Funktionsmatrix aller Bereiche mit
  Bildschirmfoto-Rundgang, dichtere Stadt und Alltagsleben in Lumo World,
  Vertical Slice einer Kart-Strecke über Sonnenhafen hinaus, Fahrzeug-Feinschliff,
  weitere Kartenspiele, kritische Sichtung von Jump-and-Run, Sternenpfad und
  Rennstrecken.

## 5. Grenzen, die eingehalten wurden

Keine Käufe, keine neuen Abos, keine Änderung an Abrechnung, Signatur oder
Produktionszugängen. Keine Schlüssel oder privaten Adressen in Quelltext oder
Dokumentation. Keine Änderung an der Vergabe von Sternen, XP oder
Lernfortschritt. Keine neue Kamera-, Mikrofon- oder Cloudpflicht für Kinder.
Keine bestehenden Funktionen, Spiele oder Zweige gelöscht.
