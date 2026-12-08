# Tafel-Nachhilfe im LUMO-Anruf (Stand 8.12.2026)

Branch `grok/lumo-tafel-nachhilfe-20261208`, Draft-MR !434 gegen
`work/lumo-systemcheck-aufgabenstimme-20261208`.

## Was passiert

Das Kind schreibt oder sagt im Anruf eine Aufgabe. Die bestehende
Offline-Stunde (GuidedOfflineDialogue) bleibt zuerst dran. Nur was sie nicht
kennt („unknown/unclear“), prüft danach die neue **Offline-Aufgabenerkennung**
(`lib/domain/tutoring/tafel/`). Wird die Aufgabe sicher erkannt, zeichnet
`LumoBoardTutor` sie Schritt für Schritt auf die Tafel (`lumo.board.v1`),
und zwar synchron zur Sprache. Ist die Erkennung nicht sicher, fragt LUMO nach
(Auswahl), statt zu raten. Was gar nicht erkannt wird, geht wie bisher an den
Server (nur bei aktiver, freigegebener Sitzung) oder bekommt „nicht verstanden“.

Ausnahme: Bittet das Kind ausdrücklich um eine Merkhilfe („Wie merke ich mir
7 mal 8?“, „Trick“, „Eselsbrücke“), zeigt LUMO den Merkweg an der Tafel statt
der normalen Übungsstunde.

Es werden keine Kinderdaten an eine Cloud geschickt. Es gibt keinen Schlüssel
und keinen bezahlten Dienst.

## Fächer und Tafelbilder

| Gebiet | Beispiel | Tafel |
|---|---|---|
| Plus/Minus mit Zehnerübergang | „8 + 5“, „12 − 8“ | Zehnerstangen und Einer, Ergänzen (österreichisch) |
| Schriftlich +, −, × | „347 plus 285“, „503 − 278“, „124 · 3“ | Stellenwerttafel H/Z/E, Merkzahl, Stelle für Stelle, Probe |
| Dividieren | „84 : 4“ | von links teilen, Rest |
| Einmaleins-Merkhilfe | „Wie merke ich mir 7 mal 8?“ | Ankerreihe 1·/2·/5·/10·, Punktefeld 5·8 + 2·8, Tauschaufgabe, Merksprüche |
| Einmaleins-Reihe | „Siebenerreihe“ | Reihe mit Ankern |
| Silben | „Wie trennt man Rakete?“ | Silbenbögen; bei ungeprüften Wörtern (z. B. „Spielplatzecke“) wird gemeinsam geklatscht statt geraten |
| Wortarten | „Finde das Adjektiv: Der kleine Hund bellt.“ | Wortkarten markiert, Merkfrage („Wie ist etwas?“), Beispielsätze |
| Satzglieder | „Was ist das Subjekt in: Die Katze schläft.“ | Prädikat als Hilfe rot, Wer-/Was-Frage, Eselsbrücke |
| Sachaufgabe ohne Zeichen | „Im Bus sitzen 12 Kinder, 4 steigen aus. Wie viele bleiben?“ | Rückfrage zur Rechenart (Auswahl), danach Tafel |

## Schnittstelle (additiv)

`lumo.board.v1` hat neue Inhaltsarten, die in App und Server
(`server/lumo-ai-proxy/src/boardActions.js`) gleich geprüft werden:
`column` (rows, op, carry, result), `timesRow` (factor, mark, hide),
`array` (rows, cols, split, color) und `words` (parts, tags). Bestehende
Arten und Fixtures sind unverändert. Die gemeinsamen Abnahme-Fixtures sind nur
ergänzt worden.

## Offen / Entscheidungen

- Gerätetest am Fold7 steht aus. Die Bilder sind Host-Renderings
  (flutter test).
- Freie Fragen außerhalb der Erkennung: Ein KI-Anbieter ist nicht
  angeschlossen und braucht eine Freigabe (Datenschutz, Kosten).
- Die Sprachausgabe der neuen Sätze nutzt die bestehende Stimme. Fertige
  Original-Clips gibt es für diese Sätze noch nicht.
