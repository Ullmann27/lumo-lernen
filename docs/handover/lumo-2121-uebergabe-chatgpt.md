# LUMO 2121 – Übergabe und Weiterbearbeitungs-Prompt (03.12.2026)

Diese Datei ist die Übergabe an die nächste KI (ChatGPT/Copilot). Der Prompt
unten ist direkt kopierbar. Alle Angaben sind am 03.12.2026 gegen die
Repositories geprüft; vor Arbeitsbeginn die Remote-Köpfe erneut lesen.

## Stand

| | Repository | Zweig | Commit |
|---|---|---|---|
| Host (Flutter) | `Ullmann27/lumo-lernen` | `claude/lumo-120min-candidate-8vwv09` | Quellstand der APK: `884e891968ebd6148fca729abc7f594c346ad764` |
| Nativ (Godot 4.6.3) | `Ullmann27/lumo-godot` | `claude/lumo-120min-candidate-8vwv09` | `6a9d198a785714f7a3dc96a2b13d94867d28f16e` |

- Beide Zweige liegen gleich auf GitHub und GitLab. Offene Draft-PRs:
  Host #607, Nativ #258. Kein Merge nach `main`, kein Release ohne Heinz.
- Version `0.15.23+2121`, Vorschau-Paketkennung
  `dev.ullmann.lumo.lumo_lernen.coachpreview`. Bau über den Workflow
  „Lumo Lernen Kart unified integration APK“ (läuft bei jedem Push auf den PR).
- Die Arbeitszweige `agent/kart-a-20261203`, `agent/kart-b-20261203`,
  `agent/kart-c-20261203` (nativ) und `agent/host-check-20261203` (Host) sind
  vollständig im Kandidatenzweig enthalten; sie existieren nur lokal und
  müssen nicht gesondert übernommen werden.

## APK 2121 (geprüft am 03.12.2026)

- GitHub-Actions-Lauf 47159242571, Artefakt `lumo-unified-arm64-verified`
  (Datei `Lumo-Lernen-Neu.apk`).
- 744.887.646 Bytes, SHA-256
  `15579189c159b8eaf14522e23978b786a882fdf1f73a2cf862951c40d43e07cb`
  (nach dem Herunterladen neu berechnet, stimmt mit `APK-SHA256.txt`).
- Paket `dev.ullmann.lumo.lumo_lernen.coachpreview`, Version `0.15.23`,
  Buildnummer 2121, arm64-v8a, Signaturzertifikat
  `a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702`
  (laut `APK-VERIFICATION.json` des Laufs; entspricht dem Projektprofil).
- Eingebettetes PCK `assets/lumo_game.pck`: 481.213.724 Bytes, SHA-256
  `af049f340d320ce666560c32bfd11c5a6da2e7d3963004174191eb70fb78c424`
  (aus der APK extrahiert und nachgerechnet), nativer Stand `6a9d198a`.
- Emulator-Schritt „Install and tour the exact APK“: erfolgreich (Lauf
  abgeschlossen mit `success`, Artefakt `lumo-unified-android-tour`:
  Installation, Onboarding, Startseite, Kart-Rennen Sonnenhafen, Pause,
  Rückkehr nach Flutter; kein FATAL/ANR im Logcat). Software-Renderer im
  Emulator, kein Nachweis für Bildrate. Auf einem echten Gerät ist nichts
  geprüft.
  Korrektur (Hinweis PR #607): Installiert wurde laut `install.txt` die
  **x86_64**-APK `candidate/dist/x86_64/Lumo-Lernen-Neu.apk` (748.062.267
  Bytes, SHA-256 `e6c3e263…80124491`) in einem x86_64-Emulator – nicht die
  ausgelieferte arm64-APK (`15579189…3e07cb`). Der Lauf ist ein UI-Prüfweg,
  kein ARM64-, Update- oder Fold7-Nachweis.

## In 2121 enthalten (gegenüber 2120)

Kart (nativ):
- Menü und Teilewerkstatt in königsblauer Farbwelt, sechs abgeschnittene
  Beschriftungen behoben, Bodenschein/Kantenlicht auf der Startbühne.
- Neue 21. Strecke „Sternwarten-Gipfel“ (`sternwarte_2700`, 2.736 m) mit
  Abkürzung „Gratweg“.
- Neue Renn-Effekte (`scripts/games/kart_fx/kart_fx_spectacle.gd`):
  Sternenschweif beim Turbo, Driftfunken mit Farbstufen, Bandenfunken,
  Landering, Konfetti bei Einsammeln/Treffer.
- Bauteil „Sternflügel“ (Meshy), Vorschaubilder Apex-Lagune/Tiefenrausch,
  schnelleres Laden der Rivalen.
- CI: Stage-2-Prüfwert und Kino-Materialprobe an den aktuellen Stand
  gebunden, Importbudget 600 s. Alle 36 Prüfungen auf `6a9d198a` grün.

Lernen (Host):
- Animierte Begrüßung am Start, Funkeln und atmender Goldrand, sichtbare
  XP-Leiste, Sternmoment bei richtiger Antwort, Glanzlicht der Lernleiste.
- Nachhilfe: aufgabenbezogene Tipps in drei Stufen (Uhr, Geld, Umfang,
  Fläche, schriftliches Rechnen, Bruchteil, Artikel, Mehrzahl, Zeitformen,
  Reime), Rückmeldesatz nennt die erkannte Verwechslung, Erklärtexte Deutsch
  nennen das Wort der Aufgabe.
- Behoben: Englisch „mum“ mit zwei richtigen Antworten, Rechtschreibtipps,
  „das sind 1 Silbe“.

## Nicht geprüft

- Kein Android-Gerät: Installation, Start, Bildrate, Ton, Touch sind offen.
- LUMO Cards aus der echten App: eine Runde, Sterne genau einmal, auch nach
  Neustart – offen (Auftrag von Heinz, nur am Gerät prüfbar).
- Darstellung der Aufgaben am Bildschirm (nur Datenzuordnung geprüft).

## Offene Punkte (nach Wirkung)

0. Zuerst Bedienbarkeit (PR #607, Kommentar von Ullmann27 vom 03.12.2026):
   Der Wisch-Fix `92457b18` + `565609ad` (`lib/widgets/fox/stage/lumo_actor_stage.dart`,
   Lumo zog die Seite alle 0,7 s zum Hilfeziel zurück) ist NICHT in APK 2121.
   Nächsten Kandidaten zuerst dafür abnehmen: dieselbe Lernaufgabe auf ARM64
   vor/nach der Änderung öffnen, während Lumo auf eine Hilfe zeigt mehrfach
   hoch/runter wischen, kurz pausieren, erneut wischen. Die Seite darf nicht
   zurückspringen, die Eingabe muss reagieren. Den getrennt gemeldeten Hänger
   nicht mit dem Wisch-Fix gleichsetzen, sondern separat reproduzieren
   (Aufgabe, Build, Zeitpunkt, sichtbare Dauer, Frame-/App-Log). Erst danach
   weitere visuelle Effekte als Fortschritt werten. Kein pauschales Rebasen
   oder Zusammenführen anderer PRs; #605/#606 sind bereits Vorfahren des
   2121-Hoststands.
1. Bordwerfer: getrenntes Waffensystem am Kart (eigener Slot, eigener Knopf,
   eigene Munition, nicht aus Item-Boxen), zuerst „Konfettikanone“ und
   „Seifenblasen-Werfer“, dann Magazine, dann drei Meisterkarts, die mit
   vorhandenen Lernsternen freigeschaltet werden. Nicht begonnen.
2. Teilewerkstatt im Handy-Querformat: nach Antippen eines Teils zeigen die
   Kacheln nur beschnittene Bilder ohne Namen/Preis (vorbestehend).
   Seitenleiste der Steckplätze fehlt.
3. Tipp 3 „Zehner und Einer“ (`lib/core/task_hint_service.dart`): Die
   Transferfrage soll bei Zehner-Fragen die Zehnerziffer variieren
   (57 → 67), bei Einer-Fragen die Einerziffer (57 → 58); zweistellig
   bleiben, auch bei 10 und 99; S8-Prüfung in
   `test/task_hint_structure_test.dart` beibehalten (PR #607, Kommentar
   vom 03.12.).
4. `lib/domain/learning/error_detective.dart:141–150`: 13 − 5 = 18 wird als
   Stellenwertfehler statt als Additionsfehler eingeordnet. Ändert die
   Fehlerstatistik im Lernprofil – nur mit Freigabe von Heinz.
5. Themen ohne eigene Darstellungsdaten: Zahlenmauer, Marktstand,
   Uhr-Abenteuer, Symmetrie, Gerade/ungerade, Verdoppeln/Halbieren, Längen,
   Teile von „Diagramme lesen“.
6. Strecke Sternwarte: Abkürzung bringt nur ca. 0,9 s je Runde (Ziel ca.
   2 s), Felsgrat grob, Sternensee kaum sichtbar;
   `kart_full_field_regression --track=sternwarte_2700` verlangt 8
   Landungen, die Strecke hat 3 Sprünge je Runde.
7. Vorbestehend rot (nicht in der CI-Pflichtmenge): 
   `kart_drive_feedback_regression` (7 Fehler „variant rebuild frees
   nozzle/tyre nodes“), `kart_track_passage_regression` (lianenaffe,
   lufttaxi, Kiri-Treffer), `kart_modular_parts_regression`.
8. Design-Ziel 2b Rest: Fuchs im Kart, aufleuchtender Schriftzug,
   hereingleitende Navigation, gesprochene Begrüßung.
9. Musik (zwei Varianten), Aufwertung von Cards und Schach, Website-Adresse
   in der App-Hilfe (wartet auf Heinz).
10. Nativ: Der Ausschluss `assets/creative/lumo_world/meshy/*_0.png` in
    `.gitignore` soll durch eine bytegeprüfte Bereinigung mit Negativtest
    ersetzt werden (Prüfhinweis PR #607).

## Weiterbearbeitungs-Prompt (kopierbar)

```text
Du arbeitest am Projekt LUMO (Lern-App für Volksschulkinder, Österreich).
Host: github.com/Ullmann27/lumo-lernen (Flutter). Nativ: github.com/Ullmann27/lumo-godot (Godot 4.6.3).
Arbeitszweig in beiden Repositories: claude/lumo-120min-candidate-8vwv09
(Host-PR #607, Nativ-PR #258, beide Draft). Ausgang: der aktuelle Kopf des
Zweigs (mindestens 565609ad), Nativ 6a9d198a. Lies zuerst CLAUDE.md und AGENTS.md
in beiden Repositories und docs/handover/lumo-2121-uebergabe-chatgpt.md im Host.

Regeln (verbindlich):
- Kein Merge nach main, kein Force-Push, kein Release, keine neue Signatur.
- Jeden Commit auf GitHub UND GitLab pushen; keine Zweige liegen lassen.
- Keine Änderung an Sternen, XP, Lernfortschritt, Profilen, Spielständen,
  Preisen (14,99 / 9,99 / Gratisangebot) ohne ausdrückliche Freigabe von Heinz.
- LUMO Cards: Regeln und Design unverändert. Original-Lumo, Baby Lumo
  (violetter Hoodie, gelber Stern) und das Kart-Hauptmenü im Kern erhalten.
- Keine neuen Pakete, keine bezahlten Dienste, keine Schlüssel im Repository.
- scripts/games/kart_production_vehicle.gd (nativ) nicht ändern (SHA-gebunden).
- Tests nie abschalten oder abschwächen. flutter analyze ohne Fehler,
  flutter test ohne Fehlschläge. Kleine Commits, eine Sache je Commit.
- Nur melden, was geprüft ist; implementiert, getestet und am Gerät bestätigt
  getrennt nennen. Ein Headless-Test belegt kein flüssiges Fahren.
- Eine APK nur bauen und liefern, wenn alles Beauftragte enthalten ist.
  Neue APK = neue Buildnummer (nächste: 2122) in pubspec.yaml,
  config/intelligence-2-0-apk-request.json und
  config/android-version-reservations.json; nativen Commit in
  config/godot-source.json binden.

Aufgaben in dieser Reihenfolge:
0. Bedienbarkeit zuerst: Wisch-Fix 92457b18 + 565609ad (nicht in 2121;
   auch früher kurzer Wisch, Tests hoch und quer) im nächsten
   Kandidaten am ARM64-Gerät abnehmen; den gemeldeten Hänger getrennt
   reproduzieren und mit Log belegen (Details in Punkt 0 der Übergabe).
1. Tipp 3 „Zehner und Einer“: Transferfrage variiert bei Zehner-Fragen die
   Zehnerziffer, bei Einer-Fragen die Einerziffer; zweistellig auch bei 10
   und 99; S8-Test bleibt. Mit Tests.
2. Teilewerkstatt Handy-Querformat (2340x1080, Dichte 2,625): Kacheln nach
   Teilwahl wieder mit Bild, Name und Preis; mit gerendertem Vorher/Nachher.
3. Bordwerfer am Kart: eigener Slot, eigener HUD-Knopf (mind. 48 dp), eigene
   Munition durch saubere Runden, getrennt vom Item-System der Strecke;
   „Konfettikanone“ und „Seifenblasen-Werfer“; danach Magazine und drei
   Meisterkarts, freigeschaltet mit vorhandenen Lernsternen. Kindgerecht,
   keine realistischen Waffen. Mit Regressionstest und Rennbildern.
4. Strecke Sternwarten-Gipfel: Abkürzung auf ca. 2 s Vorteil, Sternensee
   sichtbar, Felsgrat feiner.
5. Darstellungen für Zahlenmauer, Symmetrie, Längen, Gerade/ungerade,
   Verdoppeln/Halbieren ergänzen.
6. Heinz fragen: Fehlereinordnung 13 − 5 = 18 (error_detective) ändern?
   Website-Adresse für die App-Hilfe?
Danach: voller Testlauf, beide Plattformen pushen, APK 2122 bauen, Paket,
Version, SHA-256, Signatur und eingebettetes PCK prüfen, Heinz die Datei geben.
Am Gerät prüfen lassen: Start, ein Kart-Rennen, LUMO Cards eine Runde mit
Sternen genau einmal (auch nach Neustart).
```
