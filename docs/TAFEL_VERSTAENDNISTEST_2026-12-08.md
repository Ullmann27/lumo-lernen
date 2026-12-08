# Verständnistest Lumo-Anruf – Tafel-Nachhilfe (8.12.2026)

Echter Ablauf pro Satz: `GuidedOfflineDialogue.interpret` → `lumoTafelPruefen` → `LumoBoardTutor.start` (derselbe Weg wie im Anrufbildschirm für getippten Text und Sprache). Reine Host-Tests, keine Server-/KI-Anfrage, keine Kinderdaten.

**Ergebnis**
- Runde 1 (54 Sätze, Entwicklungsmenge): vorher **43/54 = 79,6 %** (mit meiner ersten, strengeren Bewertung 38/54 = 70,4 %), nachher **54/54 = 100 %**.
- Runde 2 (18 neue Sätze, erst nach dem Tuning geschrieben): **17/18 = 94,4 %** beim ersten Lauf (Fehlgriff: „wie schreibt man 56 durch 4 hin“ wurde als Rechtschreibfrage abgewiesen, danach behoben → 18/18).
- Vorsicht: Runde 1 wurde nach dem Fixen als Entwicklungsmenge benutzt, die 100 % sind daher nicht übertragbar. Die ehrliche Zahl für unbekannte Sätze ist Runde 2 (94,4 % vor Korrektur).
- „Treffer“ heißt: Lumo wählt das erwartete Tafelthema bzw. die Übungsstunde, die auf die genannten Zahlen/Wörter gebunden ist (`altlektion`), oder fragt bei fehlender Aufgabe gezielt nach (`clarify`), oder lehnt Dinge ohne Tafel ehrlich ab (`outOfRange`, Lücke). Ob die Tafel dann inhaltlich stimmt, prüfen die Tutor-Tests (25 Abläufe) und die Widget-Tests; hier wird nur die Erkennung bewertet.
- Lücken ohne Tafel (Brüche, Prozent, Potenzen, Rechtschreibung, Mehrzahl, Sachunterricht) zählen als Treffer, wenn Lumo es ehrlich sagt statt Falsches zu zeichnen – sie bleiben trotzdem Lücken für „egal welches Gebiet“.

## Runde 1 (Entwicklungsmenge)

| # | Satz | Gebiet | erwartet | vorher | nachher | Treffer nachher |
|---|---|---|---|---|---|---|
| 1 | sieben mal acht | Einmaleins | altlektion / multiplication / timesTrick | altlektion (ja) | altlektion | ja |
| 2 | wie geht 23 mal 4 ich check des ned | schriftlich × | written | written (ja) | written | ja |
| 3 | was is a Nomen | Wortarten | wordClass | wordClass (ja) | wordClass | ja |
| 4 | 3/4 plus 1/2 | Brüche (Lücke) | outOfRange | clarify (**nein**) | outOfRange | ja |
| 5 | ich weiß ned wie man Rakete trennt | Silben | syllables | syllables (ja) | syllables | ja |
| 6 | wie viel ist 8 plus 5 | Zehnerübergang | altlektion / bridgeTen | altlektion (ja) | altlektion | ja |
| 7 | zwölf minus sieben | Minus | altlektion / subtraction | altlektion (ja) | altlektion | ja |
| 8 | was ist dreizehn minus fünf | Minus | altlektion / subtraction | altlektion (ja) | altlektion | ja |
| 9 | 347 + 285 kann i ned | schriftlich + | written | written (ja) | written | ja |
| 10 | wie rechnet man 503 minus 278 | schriftlich − | written | written (ja) | written | ja |
| 11 | kannst du mir die Siebenerreihe zeigen | Reihe | timesRow / altlektion | altlektion (ja) | altlektion | ja |
| 12 | wie lernt man das kleine Einmaleins | Einmaleins allgemein | timesRow / clarify | keine (**nein**) | clarify | ja |
| 13 | 6 mal 7 merk ich mir nie | Merkhilfe | timesTrick | timesTrick (ja) | timesTrick | ja |
| 14 | was ist ein Adjektiv | Wortarten | wordClass | wordClass (ja) | wordClass | ja |
| 15 | Was ist das Verb in: Der Hund läuft schnell | Wortarten | wordClass | wordClass (ja) | wordClass | ja |
| 16 | wo ist das Subjekt im Satz Mama kocht Suppe | Satzglieder | sentencePart | sentencePart (ja) | sentencePart | ja |
| 17 | Was ist das Prädikat: Die Katze schläft auf dem Sofa | Satzglieder | sentencePart | sentencePart (ja) | sentencePart | ja |
| 18 | wie trennt man Schmetterling | Silben | syllables | syllables (ja) | syllables | ja |
| 19 | Silben von Banane | Silben | syllables / altlektion | altlektion (ja) | altlektion | ja |
| 20 | wie viele Silben hat Schokolade | Silben | syllables / altlektion | altlektion (ja) | altlektion | ja |
| 21 | trenn mal Fußball | Silben | syllables | syllables (ja) | syllables | ja |
| 22 | Lisa hat 12 Äpfel und gibt 5 weg. Wie viele hat sie noch? | Sachaufgabe | clarify / subtraction | clarify (ja) | clarify | ja |
| 23 | Tom hat 7 Autos und bekommt 6 dazu | Sachaufgabe | clarify / addition / bridgeTen | clarify (ja) | clarify | ja |
| 24 | In der Klasse sind 24 Kinder, immer 4 an einem Tisch, wie viele Tische sind das? | Sachaufgabe ÷ | clarify / division | clarify (ja) | clarify | ja |
| 25 | 84 durch 4 | Dividieren | written / division / altlektion | written (ja) | written | ja |
| 26 | 56 geteilt durch 7 | Dividieren | division / altlektion / written | altlektion (ja) | altlektion | ja |
| 27 | wieviel is neun mal sechs | Einmaleins | altlektion / multiplication / timesTrick | altlektion (ja) | altlektion | ja |
| 28 | was ist hundertzwanzig plus dreihundert | schriftlich + | written / addition | written (ja) | written | ja |
| 29 | 1000 minus 357 | schriftlich − | written | written (ja) | written | ja |
| 30 | ich versteh die Aufgabe 15 - 8 nicht | Minus | altlektion / subtraction / bridgeTen | altlektion (ja) | altlektion | ja |
| 31 | wie geht Plusrechnen mit Zehnerübergang | ohne Zahlen | clarify / altlektion / bridgeTen | keine (**nein**) | clarify | ja |
| 32 | ich versteh's immer noch nicht | ohne Kontext | clarify | keine (**nein**) | clarify | ja |
| 33 | anders erklären | ohne Kontext | clarify / steuerung:different | steuerung:different (ja) | steuerung:different | ja |
| 34 | ich brauch Hilfe bei Deutsch | Fach offen | clarify | keine (**nein**) | clarify | ja |
| 35 | Das Wort Auto, welche Wortart ist das | Wortarten | wordClass | keine (**nein**) | wordClass | ja |
| 36 | 4 mal 25 untereinander schreiben | schriftlich × | written / multiplication | written (ja) | written | ja |
| 37 | wieviel ist 2 hoch 3 | Potenzen (Lücke) | outOfRange | clarify (**nein**) | outOfRange | ja |
| 38 | 15 Prozent von 80 | Prozent (Lücke) | outOfRange | clarify (**nein**) | outOfRange | ja |
| 39 | was ist die Mehrzahl von Haus | Rechtschreibung/Grammatik (Lücke) | outOfRange | keine (**nein**) | outOfRange | ja |
| 40 | wie schreibt man Ferien | Rechtschreibung (Lücke) | outOfRange | keine (**nein**) | outOfRange | ja |
| 41 | Hallo Lumo | kein Auftrag | keine | keine (ja) | keine | ja |
| 42 | ich mag Fußball | kein Auftrag | keine | keine (ja) | keine | ja |
| 43 | Lumo i hob des Rechnen ned verstanden 8 + 7 | Dialekt | altlektion / bridgeTen | altlektion (ja) | altlektion | ja |
| 44 | was is vier mal fünfzehn | schriftlich × | written / multiplication | written (ja) | written | ja |
| 45 | achtmal sieben | Einmaleins | altlektion / multiplication / timesTrick | multiplication (ja) | multiplication | ja |
| 46 | wie viel is 100 geteilt durch 4 | Dividieren | division / altlektion / written | written (ja) | written | ja |
| 47 | Wortarten erklären | Wortarten | wordClass / clarify | keine (**nein**) | clarify | ja |
| 48 | welches Wort ist das Adjektiv: Die rote Rose blüht | Wortarten | wordClass | wordClass (ja) | wordClass | ja |
| 49 | zähl die Silben von Elefant | Silben | syllables | syllables (ja) | syllables | ja |
| 50 | dreimal vier | Einmaleins | altlektion / multiplication | multiplication (ja) | multiplication | ja |
| 51 | Einmaleins üben | Einmaleins allgemein | timesRow / clarify / altlektion | altlektion (ja) | altlektion | ja |
| 52 | wie geht des mit dem Malnehmen 36 mal 5 | schriftlich × | written | written (ja) | written | ja |
| 53 | was bedeutet Tunwort | Wortarten | wordClass | wordClass (ja) | wordClass | ja |
| 54 | sechsundvierzig plus siebenundzwanzig | schriftlich + | written / addition / altlektion | altlektion (ja) | altlektion | ja |

## Runde 2 (nicht angepasste Stichprobe, Stand vor der Korrektur: 17/18)

| # | Satz | Gebiet | erwartet | vorher | nachher | Treffer nachher |
|---|---|---|---|---|---|---|
| 1 | wie viel sind sieben mal sechs | Einmaleins | altlektion / multiplication / timesTrick | – (–) | altlektion | ja |
| 2 | Lumo kannst du mir bitte 18 plus 27 erklären | Plus | altlektion / written / addition | – (–) | altlektion | ja |
| 3 | i kenn mi bei 432 minus 187 ned aus | schriftlich − | written | – (–) | written | ja |
| 4 | wie schreibt man 56 durch 4 hin | Dividieren | altlektion / division / written | – (–) | written | ja |
| 5 | was ist ein Verb | Wortarten | wordClass | – (–) | wordClass | ja |
| 6 | Finde das Nomen: Der Vogel singt ein Lied | Wortarten | wordClass | – (–) | wordClass | ja |
| 7 | wie viele Silben hat Krokodil | Silben | syllables / altlektion | – (–) | syllables | ja |
| 8 | trenn Kaugummi bitte | Silben | syllables | – (–) | syllables | ja |
| 9 | Mia hat 3 Schachteln mit je 6 Stiften, wie viele Stifte sind das | Sachaufgabe × | clarify / multiplication | – (–) | clarify | ja |
| 10 | wer ist das Subjekt bei Der Hund frisst Knochen | Satzglieder | sentencePart | – (–) | sentencePart | ja |
| 11 | die Neunerreihe | Reihe | timesRow / altlektion | – (–) | altlektion | ja |
| 12 | wie rechnet man geteilt | ohne Zahlen | clarify / altlektion | – (–) | clarify | ja |
| 13 | ich kann nicht lesen | kein Rechnen | clarify / keine | – (–) | clarify | ja |
| 14 | wie ist das Wetter heute | kein Auftrag | keine | – (–) | keine | ja |
| 15 | 2/3 von 12 | Brüche (Lücke) | outOfRange | – (–) | outOfRange | ja |
| 16 | was ist 5 hoch 2 | Potenzen (Lücke) | outOfRange | – (–) | outOfRange | ja |
| 17 | wie schreibt man Schmetterling richtig | Rechtschreibung (Lücke) | outOfRange | – (–) | outOfRange | ja |
| 18 | ich möchte was über Tiere wissen | Sachunterricht (Lücke) | keine | – (–) | keine | ja |

(In Runde 2 steht „Treffer“ im Zustand NACH dem Fix des einen Fehlgriffs; erster Lauf: 17/18.)

## Hilfe passend zur Schwierigkeit (7 Ablaufprüfungen, alle grün)

| Situation | Erwartung | Ergebnis |
|---|---|---|
| 347 + 285, Kind: „ich versteh des ned“ | andere Antwort als die erste Frage, Stelle gemeinsam | grün |
| 7 mal 8 (Merkhilfe), falsche Antwort 45 | Hinweis zur Ankerreihe, anderer Text als vorher | grün |
| … danach „i versteh des ned“ | wieder andere Hilfe | grün |
| 8 + 5, „anders erklären“ | kleinere Schritte (Zehnerfeld) | grün |
| Silben Rakete, „anders erklären“ | langsamer, Tafel bleibt | grün |
| Adjektiv suchen, falsches Wort „Hund“, dann „ich check des ned“ | Hinweis, dann zeigt das gesuchte Wort „kleine“ | grün |
| Sachaufgabe „gibt 5 weg“ → „Es geht weg“ | Minus-Tafel | grün |
