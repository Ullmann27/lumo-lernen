# Rücklesen der tatsächlich umgesetzten Datenflussänderungen

Stand 30. November 2026. Gelesener HEAD: `0b8335f730e0ac4d18ad8e778db74c2ff20da658`; zusätzlich wurden die zu diesem Zeitpunkt vorhandenen Arbeitskopieänderungen gelesen. `final_source_hashes.json` identifiziert die exakten untersuchten Bytes. Diese Datei ist kein Ersatz für den erneuten Abgleich nach Integration weiterer Änderungen.

## Gegenüber der Baseline konkret verbessert

- **D09, Aufgabenbildhilfe:** `LumoVisualAidService` importiert keinen HTTP-Client mehr, `shouldUsePaidImage` liefert immer false, `buildAid` erstellt die vorhandene lokale Erklärung und speichert nur den lokalen Themenverlauf. Der latente Namens-/Aufgaben-Uploadpfad zu `/visual-aid` wurde aus diesem Dienst entfernt. Der konkrete Lernscreen setzte `aiProxyEnabled` schon zuvor auf false; ein tatsächlicher Upload wurde nicht beobachtet. Die öffentliche Signatur bleibt kompatibel; ein Parameter `childName` führt hier nicht mehr zu einer externen Übertragung.
- **D10, Lehrerbildanfrage:** `LumoTeacherScreen._generateImage` verwendet `LocalTeacherPicture.forPrompt` und stellt vorhandene Appbilder mit `Image.asset` dar. Ein unbekanntes Motiv führt zu einer lokalen Erklärung mit Beispielmotiven. Im gelesenen Bildschirm gibt es keinen `Image.network`-Aufruf mehr. Die alte URL-Hilfsmethode in `lumo_image_generator.dart` bleibt Codebestand und darf nicht aus dem Dateinamen allein als aktiver Datenweg bezeichnet werden.
- **D07, Chatverlauf:** Vor der Übertragung werden Verlaufseinträge auf die Rollen user/assistant, nichtleeren Text, höchstens 1.200 Zeichen, Inhaltsfilter und bekannte Profilnamensbestandteile geprüft. Diese zusätzliche Minimierung ist keine vollständige Anonymisierung neuer Freitexte, Extras oder fremder Personennamen.
- **D08, generierte Aufgaben:** Struktur/Längen werden geprüft; Prompt, Lösung, Erklärung, Visualisierung und jede angebotene Antwort durchlaufen den Inhaltsfilter. Das ersetzt keine fachliche Prüfung jeder generierten Aufgabe oder vertragliche Anbieterfreigabe für Kinder.
- **Sprachsteuerung:** Tutor-Narration besitzt Besitz-/Abbruchgrenzen und bleibt von einer gerade anderen Ansicht zugeordneten Stimme getrennt. Das ist eine Interaktionsverbesserung, keine Veränderung der Cloudanbieter-/SDK-Erhebungserklärung.

## Nachweise und Grenzen

B2 hat `DATA_FLOWS.md` zu D04/D07/D08/D09/D10/D11 kritisch gegengelesen und den Methodennamen `fetchTaskBatch` korrigiert. Der eingesehene erste gezielte Testlauf zeigt die Durchläufe zu lokaler Bildhilfe, Proxytransport und Narration; sein Widgetteil war beim Rücklesen noch nicht vollständig abgeschlossen. Der abschließende Teststatus gehört in die zentrale `EVIDENCE.md` und wird hier nicht vorweggenommen.

Der eigene Dokumentationsaudit wurde mit `validate_store_packet.py --pub-cache /workspace/scratch/e8eb9d539d2f/runtime/pub-cache` ausgeführt: Exit 0, kein Befund. Er bestätigt 677/677 originale Hostassets gegen Git-Blob und Größe, 99/99 genaue Hosted-Archiv-/Lizenzbelege, alle 103 Lockeinträge, Store-Feldlängen und eine HTML-Datei ohne externe Ressourcen/Skripte. `VALIDATION.json` enthält die Einzelwerte. Er prüft keine Android-Laufzeit und keine rechtliche Gesamtfreigabe.

## Weiterhin offen

Cloudchat, Aufgabenbatch und alternativer Sprachproxy sind durch diese Bildhilfereparatur nicht automatisch entfernt. Ihre tatsächliche Kandidatenfreigabe, geeignete Anbietergrundlage für Kinder, Retention/Löschung, ggf. Drittlandverarbeitung und eine passende In-App-Meldefunktion müssen belegt oder die betreffenden Wege wirksam gesperrt werden. Eine Default-off-Einstellung allein ist keine dauerhafte Kandidatensperre. Root/Team A entscheiden und prüfen die endgültige Konfiguration.

Mikrofon-Fallback, ML-Kit-Diagnostik, nativer Mehrspieler-/Spielcode, vollständige Datenlöschung, eingebautes Notice-Bundle und tatsächliche APK-/AAB-/PCK-Mitgliedschaft wurden nicht auf einem Android-Gerät geprüft. Entsprechend bleibt die globale Erklärung „keine Daten erhoben“ unvorbereitet.
