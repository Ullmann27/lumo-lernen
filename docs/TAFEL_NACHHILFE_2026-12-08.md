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

## Ausbau 14.12.2026 (ergänzend)

Neue Inhaltsarten in `lumo.board.v1`, in App und Server gleich geprüft
(`lumo_board_schema.dart` ↔ `server/lumo-ai-proxy/src/boardActions.js`,
gemeinsame Fixture `test/lumo_call/board/fixtures/bausteine_turns.json`):
`fraction` `{num, den, shape, away, cut, pick, label, color}`,
`numberLine` `{from, to, start, hops, color}`, `money` `{cents}`,
`bars` `{labels, values, unit, style}`. Bestehende Arten, Fixtures und
Goldens sind unverändert.

| Gebiet | Beispiel | Tafel |
|---|---|---|
| Brüche plus/minus (gleicher Nenner) | „3/8 + 2/8“, „fünf achtel minus zwei achtel“ | Kreise mit Stücken; beim Minus fliegen die Stücke heraus, danach Ergebnis und „selbst bauen“ |
| Brüche vergleichen | „Was ist größer, 3/4 oder 2/3?“ | zwei gleich große Kreise, Auswahl |
| Gleichwertig, Kürzen, Erweitern | „Ist 2/8 gleich 1/4?“, „kürze 2/8“, „erweitere 1/4 mit 2“ | Stücke werden geteilt oder zusammengelegt (gestrichelte Schnitte) |
| Bruch selbst bauen | „Ich will einen Bruch bauen“ | Stücke antippen, „Fertig“ (≥ 48 dp) |
| Plus/Minus bis 100 am Zahlenstrahl | „37 + 25 am Zahlenstrahl“, „62 minus 25 Schritt für Schritt“, oder „Ich versteh das nicht“ während einer Plus-/Minus-Aufgabe | Sprung bis zum Zehner, Zehner, Rest; das Kind nennt jeden Landepunkt |
| Wissenstafeln | „Was sind Steuern?“, „Wie funktioniert Geld?“, „Warum kostet ein Eis Geld?“, „Wie spart man?“, „Was ist eine Wahl?“, „Was ist ein Gesetz?“, „Was ist Demokratie?“, „Was ist Wirtschaft?“ | feste Tafeln mit Ablauf, Münzen, Balken oder Zahlenstrahl; Kontrollfrage je Schritt |

Grenzen: Brüche mit verschiedenen Nennern beim Plus/Minus und „von“
laufen unverändert auf den bisherigen Wegen. Zahlenstrahl nur
bis 100. Wissenstafeln sind fest geschrieben; Zahlen darin sind als
„Stell dir vor“-Beispiele gekennzeichnet, keine echten Statistiken.

Staatskunde: „Was ist Politik?“ wird vom bestehenden Prüfer weiter
gesperrt. Nur wenn der einzige Sperrtreffer das Grundwort „Politik“ ist
(`LumoCallSafety.civicsBasics`), öffnet der Anruf die feste Offline-Tafel
„Gemeinsam entscheiden“; nie den Server. Parteien (auch Einzahl),
Politikerinnen und Politiker, Ämter, Wahlkampf und Wahlempfehlungen bleiben
beim festen Stopp-Satz. Die Tafeltexte enthalten das Sperrwort nicht.

Server (nur verifizierter Erwachsenen-Probeanruf): Die KI darf alle
Bausteine nutzen, Karten je Satz gestaffelt (`line` → `cue`), vollständige
Gleichungen werden mit ganzen Zahlen nachgerechnet und falsche Karten
verworfen. Kein Kinder-KI-Zugang; Verlauf unverändert drei Dialogwechsel.
