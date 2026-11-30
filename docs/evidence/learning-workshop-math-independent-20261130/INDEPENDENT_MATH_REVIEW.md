# Unabhängiger Inhaltsreview: 53 Mathematikguides

## Ergebnis

Alle 53 Aufgaben wurden einzeln fachlich geprüft. Der einzige konkrete Befund war die fehlende Tageszeit bei der Zeigeruhr-Aufgabe; die durch den Parent ergänzte Morgenangabe und Erklärung sind unabhängig zurückgelesen und lösen ihn. Im abschließend gelesenen Quellstand bleibt kein fachlicher Befund offen.

- Quell-SHA-256: `fecbef3b2ae77df882c8b2fc5685c5a9e5e9bad80b36a73cc8f60981000d8cc3`.
- Die eigene Rechenliste wurde ohne Lesen des Selbstprüfberichts des Autors erstellt.
- 53 Challenges, 148 akzeptierte Antwortvarianten und 118 konkrete Fehlantwortvarianten einzeln geprüft.
- 98 zusätzlich formulierte Rechenidentitäten der Muster- und Alternativwege tatsächlich mit exakter Ganzzahl-/Bruch-/Centrechnung ausgeführt.
- Der unabhängige Dart-Literalparser bestätigt vollständige Feldgleichheit zwischen tatsächlicher Partdatei und strukturiertem Inhalt.

## Befund und Abschluss

**MATH-CONTENT-001 – `guide-g1-continuity-zeit`: geschlossen.** Die ursprüngliche Beschreibung der Zeigerstellung unterschied 07:00 und 19:00 nicht. Jetzt heißt es in der Frage „Am Morgen“; die Erklärung nennt ausdrücklich die Abendalternative 19 Uhr. Die akzeptierten 7-Uhr-Varianten sind dadurch eindeutig.

Die Antwortalias-Ergänzung „hundertfünf“ bei `guide-g4-continuity-zeit-dauer` ist richtig. Der semantische Vergleich zur ursprünglich vollständig gelesenen Fassung zeigt ausschließlich diese Alias-Ergänzung sowie die beiden Uhrtextänderungen.

## Einzelbewertungen

Geldwerte werden in der unabhängigen Oracle in Cent gerechnet. Brüche werden auf ihren Wert und zusätzlich auf die ausdrücklich verlangte Nennerform geprüft.

### guide-g1-continuity-mengenvergleich

**Aufgabe:** Es liegen 7 blaue und 4 rote Steine da. Wie viele blaue Steine sind es mehr?

**Eigene Berechnung:** `7 - 4` → **3**.

**Akzeptierte Varianten:** `3`, `drei`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 5 − 3 = 2; das paarweise Zuordnen lässt genau zwei blaue Steine übrig.

**Alternative:** Die zwei Schritte von 3 zu 5 messen denselben Unterschied.

**Konkrete Fehlantwortkorrektur:** 11 ist die Summe 7 + 4, nicht der gefragte Unterschied; die Korrektur durch Paarbildung ist passend.

### guide-g1-continuity-zahlwort

**Aufgabe:** Schreibe die Zahl 8 als Wort.

**Eigene Berechnung:** `8` → **8**.

**Akzeptierte Varianten:** `acht`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** Sieben Objekte, Ziffer 7 und Zahlwort sieben bezeichnen dieselbe Anzahl.

**Alternative:** Fünf und zwei Finger ergeben ebenfalls sieben.

**Konkrete Fehlantwortkorrektur:** 8 ist zahlenmäßig richtig, erfüllt aber die ausdrücklich verlangte Wortform nicht; die Rückmeldung erklärt genau diesen Formatunterschied.

### guide-g1-continuity-zahlenstrahl

**Aufgabe:** Du startest bei 3 und springst 5 Einer-Sprünge nach rechts. Bei welcher Zahl landest du?

**Eigene Berechnung:** `3 + 5` → **8**.

**Akzeptierte Varianten:** `8`, `acht`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** Von 2 führen vier Einheitssprünge über 3, 4 und 5 zu 6; der Startpunkt wird nicht als Sprung gezählt.

**Alternative:** Das Weiterzählen der vier Zielzahlen hält die Schrittzahl konstant.

**Konkrete Fehlantwortkorrektur:** Das Legen von zwei Ausgangssteinen und vier zusätzlichen Steinen stellt dieselbe Addition 2 + 4 = 6 konkret als Mengenvereinigung dar.

### guide-g1-continuity-vergleichen

**Aufgabe:** Welches Zeichen fehlt: 6 __ 9? Schreibe <, > oder =.

**Eigene Berechnung:** `6 < 9` → **<**.

**Akzeptierte Varianten:** `<`, `kleiner als`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 7 > 4, 4 = 4 und die Orientierung der offenen Zeichenseite sind richtig.

**Alternative:** Auf dem Zahlenstrahl liegt 4 links von 7, also 4 < 7.

**Konkrete Fehlantwortkorrektur:** Das vorgeschlagene > ist umgekehrt; die Öffnung muss zur größeren 9 zeigen.

### guide-g1-continuity-minus20

**Aufgabe:** Wie viel ist 15 − 6?

**Eigene Berechnung:** `15 - 6` → **9**.

**Akzeptierte Varianten:** `9`, `neun`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 13 − 5 = (13 − 3) − 2 = 8; die Zerlegung 5 = 3 + 2 ist korrekt.

**Alternative:** 5 + 5 + 3 = 13; die Ergänzungen 5 + 3 ergeben den Abstand 8.

**Konkrete Fehlantwortkorrektur:** 10 entsteht nach dem Abziehen von nur fünf statt sechs; ein weiterer Einer ergibt 9.

### guide-g1-continuity-zahlenmauer

**Aufgabe:** Unten in einer Zahlenmauer stehen 1, 3 und 2. Welche Zahl steht ganz oben?

**Eigene Berechnung:** `(1 + 3) + (3 + 2)` → **9**.

**Akzeptierte Varianten:** `9`, `neun`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** Aus 2, 4, 1 entstehen 6 und 5, darüber 11; jede obere Zahl addiert genau ihre zwei Nachbarn.

**Alternative:** Die obere Zahl ist 2 + 2·4 + 1 = 11; der mittlere Grundstein wird zweimal gezählt.

**Konkrete Fehlantwortkorrektur:** 6 ist nur 1 + 3 + 2; die Zwischenreihe 4, 5 muss zur Spitze 9 addiert werden.

### guide-g1-continuity-geld

**Aufgabe:** Du hast eine 2-Euro-Münze und zwei 1-Euro-Münzen. Wie viele Euro sind das zusammen?

**Eigene Berechnung:** `2 + 1 + 1` → **4**.

**Akzeptierte Varianten:** `4`, `4 Euro`, `4 €`, `vier`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 2 + 2 + 1 = 5 Euro bei drei Münzen; Wert und Münzanzahl werden unterschieden.

**Alternative:** Fünf Ein-Euro-Münzen haben denselben Gesamtwert 5 Euro.

**Konkrete Fehlantwortkorrektur:** 3 zählt nur die drei Münzen; ihre Werte summieren sich zu 4 Euro.

### guide-g1-continuity-marktstand

**Aufgabe:** Ein Apfelbeutel kostet 2 Euro, ein Brot 4 Euro. Du gibst 10 Euro. Wie viele Euro bekommst du zurück?

**Eigene Berechnung:** `10 - (2 + 4)` → **4**.

**Akzeptierte Varianten:** `4`, `4 Euro`, `4 €`, `vier`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** Die Musterkosten 3 + 2 = 5 Euro und das Wechselgeld 10 − 5 = 5 Euro stimmen.

**Alternative:** Ergänzen vom Preis 5 bis zum Zahlbetrag 10 liefert ebenfalls 5 Euro.

**Konkrete Fehlantwortkorrektur:** 6 ist der Gesamtpreis, nicht das Wechselgeld; bis 10 fehlen 4 Euro.

### guide-g1-continuity-zeit

**Aufgabe:** Am Morgen steht der lange Zeiger auf 12, der kurze genau auf 7. Wie spät ist es?

**Eigene Berechnung:** `7` → **7**.

**Akzeptierte Varianten:** `7`, `7 Uhr`, `7:00`, `07:00`, `sieben Uhr`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** Kurzer Zeiger auf 4 und langer auf 12 beschreibt 4 Uhr im 12-Stunden-Zifferblatt; :00 bezeichnet null Minuten.

**Alternative:** Eine volle Umdrehung des Minutenzeigers führt von der Stundenanzeige 3 zu 4.

**Konkrete Fehlantwortkorrektur:** 12 liest fälschlich den Minutenzeiger als Stunde; der kurze Zeiger zeigt 7. Die nach dem Review ergänzte Morgenangabe schließt 19:00 aus, und die Erklärung grenzt beide Tageszeiten ausdrücklich ab.

### guide-g1-continuity-formen

**Aufgabe:** Welche flache Form hat 3 Ecken und 3 gerade Seiten?

**Eigene Berechnung:** `triangle` → **Dreieck**.

**Akzeptierte Varianten:** `Dreieck`, `ein Dreieck`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** Ein Dreieck besitzt drei gerade Seiten und drei Ecken; Quadrat und Kreis werden richtig abgegrenzt.

**Alternative:** Drei passend verbundene Stäbe bilden dieselbe geschlossene dreiseitige Form.

**Konkrete Fehlantwortkorrektur:** Quadrat hat vier statt drei Ecken; die Korrektur nennt das entscheidende Merkmal.

### guide-g1-continuity-formen-nachzeichnen

**Aufgabe:** Wie viele gerade Seiten zeichnest du für ein geschlossenes Dreieck?

**Eigene Berechnung:** `3` → **3**.

**Akzeptierte Varianten:** `3`, `drei`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** Das Quadrat wird mit vier gleich langen Seiten und vier rechten Winkeln geschlossen; die Merkmale reichen gemeinsam aus.

**Alternative:** Vier gleiche Stäbe können unter den ausdrücklich vorgesehenen rechten Winkeln dieselbe Quadratgrenze bilden.

**Konkrete Fehlantwortkorrektur:** 4 gehört zum Quadrat; am Dreieck sind drei Randstrecken abzuzählen.

### guide-g1-continuity-symmetrie

**Aufgabe:** Links von einer Spiegelachse stehen 2 Sterne. Wie viele Partnersterne brauchst du rechts?

**Eigene Berechnung:** `2` → **2**.

**Akzeptierte Varianten:** `2`, `zwei`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** Jeder der drei Punkte erhält rechts einen Partner auf derselben Höhe und im gleichen Abstand zur senkrechten Achse.

**Alternative:** Falten prüft die Deckungsgleichheit statt nur die Punktzahl; das ist ein eigenständiger Spiegeltest.

**Konkrete Fehlantwortkorrektur:** 4 zählt beide Seiten zusammen; gefragt sind ausschließlich die zwei rechten Spiegelpartner.

### guide-g1-continuity-textaufgaben

**Aufgabe:** Du hast 9 Stifte und gibst 3 davon ab. Wie viele Stifte bleiben dir?

**Eigene Berechnung:** `9 - 3` → **6**.

**Akzeptierte Varianten:** `6`, `sechs`, `6 Stifte`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 6 − 2 = 4 verbliebene Äpfel; Abgabe und Rest werden korrekt modelliert.

**Alternative:** Die Ergänzungsaufgabe 2 + □ = 6 ergibt dieselben vier verbleibenden Äpfel.

**Konkrete Fehlantwortkorrektur:** 12 addiert die abgegebenen Stifte; Abgeben reduziert 9 auf 6.

### guide-g1-continuity-rechengeschichten

**Aufgabe:** Auf dem Teich sind 5 Enten. 2 Enten kommen dazu. Wie viele Enten sind es jetzt?

**Eigene Berechnung:** `5 + 2` → **7**.

**Akzeptierte Varianten:** `7`, `sieben`, `7 Enten`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 4 + 3 = 7; das Dazukommen wird richtig als Addition erklärt.

**Alternative:** 3 + 4 = 7 nutzt zulässig die Vertauschung der Summanden.

**Konkrete Fehlantwortkorrektur:** 3 entsteht durch Subtraktion; zwei zusätzliche Enten erhöhen die Anzahl von fünf auf sieben.

### guide-g1-continuity-platzhalter

**Aufgabe:** Welche Zahl gehört in das Kästchen: 4 + □ = 10?

**Eigene Berechnung:** `10 - 4` → **6**.

**Akzeptierte Varianten:** `6`, `sechs`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** □ + 3 = 8 wird mit fünf ergänzt und durch 5 + 3 = 8 geprüft.

**Alternative:** 8 − 3 = 5 ist die passende Umkehraufgabe.

**Konkrete Fehlantwortkorrektur:** 14 addiert einen Teil zur bereits vollständigen Gesamtzahl; der fehlende Teil ist 10 − 4 = 6.

### guide-g1-continuity-zahlenraetsel

**Aufgabe:** Welche ganze Zahl ist größer als 7 und kleiner als 9?

**Eigene Berechnung:** `8` → **8**.

**Akzeptierte Varianten:** `8`, `acht`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** Unter ganzen Zahlen erfüllt nur 6 die beiden Bedingungen >5 und <7.

**Alternative:** Nachfolger von 5 und Vorgänger von 7 treffen sich bei 6.

**Konkrete Fehlantwortkorrektur:** 7 erfüllt die strikte Bedingung größer als 7 nicht; nur 8 bleibt übrig.

### guide-g1-continuity-strichlisten

**Aufgabe:** In einer Tabelle steht: rote Steine 4, blaue Steine 3. Wie viele Steine sind es zusammen?

**Eigene Berechnung:** `4 + 3` → **7**.

**Akzeptierte Varianten:** `7`, `sieben`, `7 Steine`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** Drei Apfel- und zwei Birnenstriche ergeben fünf Einträge.

**Alternative:** Das getrennte Zählen beider Gruppen und anschließende Zusammenfassen liefert dieselbe Gesamtzahl.

**Konkrete Fehlantwortkorrektur:** 4 berücksichtigt nur die roten Steine; die drei blauen müssen hinzukommen.

### guide-g2-continuity-gerade-ungerade

**Aufgabe:** Ist 27 gerade oder ungerade?

**Eigene Berechnung:** `27 % 2` → **ungerade**.

**Akzeptierte Varianten:** `ungerade`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 14 bildet sieben vollständige Zweierpaare; 15 lässt einen Rest.

**Alternative:** Die Einerstellenregel 0, 2, 4, 6, 8 für gerade natürliche Zahlen folgt aus der Teilbarkeit der Zehner durch zwei.

**Konkrete Fehlantwortkorrektur:** Bei 27 bilden die 20 einen geraden Anteil, sieben lassen einen Rest; gerade ist deshalb falsch.

### guide-g2-continuity-plus20

**Aufgabe:** Wie viel ist 8 + 7?

**Eigene Berechnung:** `8 + 7` → **15**.

**Akzeptierte Varianten:** `15`, `fünfzehn`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 7 + 6 wird mit 6 = 3 + 3 über 10 zu 13 ergänzt.

**Alternative:** 6 + 6 + 1 = 13 nutzt eine nahe Verdopplung.

**Konkrete Fehlantwortkorrektur:** 14 ist 7 + 7; der erste Summand 8 ist um eins größer, daher 15.

### guide-g2-continuity-minus20

**Aufgabe:** Wie viel ist 14 − 9?

**Eigene Berechnung:** `14 - 9` → **5**.

**Akzeptierte Varianten:** `5`, `fünf`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 15 − 8 = 15 − 5 − 3 = 7.

**Alternative:** Von 8 zu 10 fehlen zwei, bis 15 fünf; insgesamt sieben.

**Konkrete Fehlantwortkorrektur:** Nach vier Schritten von 14 zu 10 müssen noch fünf der neun abgezogen werden; das ergibt 5 statt 6.

### guide-g2-continuity-plus100

**Aufgabe:** Wie viel ist 47 + 26?

**Eigene Berechnung:** `47 + 26` → **73**.

**Akzeptierte Varianten:** `73`, `dreiundsiebzig`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 38 + 20 + 5 = 58 + 5 = 63.

**Alternative:** Das Übertragen von zwei Einern zwischen den Summanden erhält die Summe: 38 + 25 = 40 + 23.

**Konkrete Fehlantwortkorrektur:** Bereits 47 + 20 = 67; das Addieren weiterer sechs kann nicht 63 ergeben, sondern 73.

### guide-g2-continuity-minus100

**Aufgabe:** Wie viel ist 71 − 36?

**Eigene Berechnung:** `71 - 36` → **35**.

**Akzeptierte Varianten:** `35`, `fünfunddreißig`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 62 − 20 − 8 = 42 − 8 = 34.

**Alternative:** 28 + 2 + 30 + 2 = 62; die Ergänzungen summieren sich zu 34.

**Konkrete Fehlantwortkorrektur:** 71 − 30 = 41; weitere sechs weniger ergeben 35, nicht 45.

### guide-g2-continuity-verdoppeln-halbieren

**Aufgabe:** Was ist die Hälfte von 16?

**Eigene Berechnung:** `16 // 2` → **8**.

**Akzeptierte Varianten:** `8`, `acht`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 18 wird in zwei gleich große Gruppen zu je neun zerlegt; 9 + 9 = 18.

**Alternative:** 10/2 + 8/2 = 5 + 4 = 9; die Zerlegung ist mit der Halbierung verträglich.

**Konkrete Fehlantwortkorrektur:** 32 verdoppelt 16; beim Halbieren sind zwei gleich große Gruppen zu je acht verlangt.

### guide-g2-continuity-einmaleins-vorbereitung

**Aufgabe:** Auf 5 Tellern liegen jeweils 3 Apfelstücke. Wie viele Apfelstücke sind es zusammen?

**Eigene Berechnung:** `5 * 3` → **15**.

**Akzeptierte Varianten:** `15`, `fünfzehn`, `15 Apfelstücke`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 3 Gruppen mit je 4 ergeben 4 + 4 + 4 = 12.

**Alternative:** Das Drehen des Rechteckfeldes zeigt 3·4 = 4·3 = 12.

**Konkrete Fehlantwortkorrektur:** 8 addiert Gruppenzahl und Gruppengröße; fünf Dreiergruppen ergeben 15.

### guide-g2-continuity-geld-wechseln

**Aufgabe:** Wie viele 20-Cent-Münzen brauchst du für genau 1 Euro?

**Eigene Berechnung:** `100 // 20` → **5**.

**Akzeptierte Varianten:** `5`, `fünf`, `5 Münzen`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 1 Euro = 100 Cent; zweimal 50 Cent ergibt genau einen Euro.

**Alternative:** Zehn Zehn-Cent-Münzen ergeben ebenfalls 100 Cent.

**Konkrete Fehlantwortkorrektur:** 20 benennt den Wert einer Münze; fünf solche Münzen ergeben 100 Cent.

### guide-g2-continuity-uhr-abenteuer

**Aufgabe:** Wie sagst du 9:30 mit dem Wort halb?

**Eigene Berechnung:** `half_before_10` → **halb zehn**.

**Akzeptierte Varianten:** `halb zehn`, `halb 10`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 8:30 liegt eine halbe Stunde vor 9 Uhr und heißt halb neun; die Zeigerpositionen passen.

**Alternative:** 9:00 minus 30 Minuten ergibt 8:30.

**Konkrete Fehlantwortkorrektur:** Halb neun bezeichnet 8:30; nach 9:00 ist die kommende volle Stunde 10, daher halb zehn.

### guide-g2-continuity-laengen

**Aufgabe:** Ein Streifen beginnt bei 4 cm und endet bei 9 cm. Wie viele Zentimeter ist er lang?

**Eigene Berechnung:** `9 - 4` → **5**.

**Akzeptierte Varianten:** `5`, `5 cm`, `5 Zentimeter`, `fünf`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** Zwischen 2 cm und 8 cm liegen sechs Zentimeter; der Endwert allein ist keine Länge.

**Alternative:** Das Abzählen der sechs Einheitsintervalle bestätigt die Differenz.

**Konkrete Fehlantwortkorrektur:** 9 ist nur der Endwert; nach Abzug des Anfangswerts 4 beträgt die Länge 5 cm.

### guide-g2-continuity-formen-nachzeichnen

**Aufgabe:** Bei einem Rechteck ist die obere Seite 6 cm und die rechte Seite 3 cm lang. Wie lang ist die untere Seite?

**Eigene Berechnung:** `6` → **6**.

**Akzeptierte Varianten:** `6`, `6 cm`, `6 Zentimeter`, `sechs`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** Vier Kästchen rechts, zwei unten, vier links und zwei oben schließen ein Rechteck mit gleichen gegenüberliegenden Seiten.

**Alternative:** Die vier Eckpunkte beschreiben dieselbe rechteckige Grenze.

**Konkrete Fehlantwortkorrektur:** 3 cm gehört zur senkrechten Seitenlänge; die untere Seite liegt der 6-cm-Seite gegenüber.

### guide-g2-continuity-textaufgaben

**Aufgabe:** Im Bus sitzen 18 Fahrgäste. 5 steigen aus, danach 3 ein. Wie viele Fahrgäste sitzen dann im Bus?

**Eigene Berechnung:** `18 - 5 + 3` → **16**.

**Akzeptierte Varianten:** `16`, `sechzehn`, `16 Fahrgäste`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 24 − 7 + 5 = 22; zeitliche Reihenfolge und beide Änderungen bleiben erhalten.

**Alternative:** Sieben hinaus und fünf hinein ergeben netto zwei weniger: 24 − 2 = 22.

**Konkrete Fehlantwortkorrektur:** 26 addiert die Aussteigenden; nach 18 − 5 + 3 bleiben 16.

### guide-g2-continuity-datenwerkstatt

**Aufgabe:** Eine Eisumfrage ergibt: Erdbeere 5 Stimmen, Schoko 8, Vanille 3. Welche Sorte hat die meisten Stimmen?

**Eigene Berechnung:** `max_category` → **Schoko**.

**Akzeptierte Varianten:** `Schoko`, `Schokolade`, `Schokoladeneis`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 6 + 4 + 2 = 12 bei genau einer Stimme je Kind; Katzen mit sechs sind die größte Kategorie.

**Alternative:** Ein Block je Stimme stellt dieselben Häufigkeiten ohne Skalenwechsel dar.

**Konkrete Fehlantwortkorrektur:** Erdbeere mit fünf liegt unter Schoko mit acht; die größte Stimmenzahl ist entscheidend.

### guide-g3-continuity-plus100

**Aufgabe:** Wie viel ist 57 + 26?

**Eigene Berechnung:** `57 + 26` → **83**.

**Akzeptierte Varianten:** `83`, `dreiundachtzig`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 46 + 28 = 46 + 30 − 2 = 74.

**Alternative:** 40 + 20 + 6 + 8 = 60 + 14 = 74.

**Konkrete Fehlantwortkorrektur:** 7 + 6 = 13 Einer enthalten einen zusätzlichen Zehner; 73 unterschlägt diesen Zehner.

### guide-g3-continuity-minus100

**Aufgabe:** Wie viel ist 92 − 58?

**Eigene Berechnung:** `92 - 58` → **34**.

**Akzeptierte Varianten:** `34`, `vierunddreißig`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 83 − 47 = 83 − 50 + 3 = 36; die Überabnahme wird wieder ergänzt.

**Alternative:** 47 + 3 + 30 + 3 = 83; der gesamte Abstand ist 36.

**Konkrete Fehlantwortkorrektur:** 92 − 60 = 32; weil nur 58 wegfallen, werden genau zwei ergänzt, also 34.

### guide-g3-continuity-plus1000

**Aufgabe:** Wie viel ist 468 + 257?

**Eigene Berechnung:** `468 + 257` → **725**.

**Akzeptierte Varianten:** `725`, `siebenhundertfünfundzwanzig`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 375 + 200 + 40 + 8 = 575 + 40 + 8 = 623.

**Alternative:** 375 + 250 − 2 = 623 erhält denselben Summanden 248.

**Konkrete Fehlantwortkorrektur:** Nach 468 + 250 = 718 fehlen noch sieben; 715 kann daraus nicht entstehen.

### guide-g3-continuity-minus1000

**Aufgabe:** Wie viel ist 804 − 356?

**Eigene Berechnung:** `804 - 356` → **448**.

**Akzeptierte Varianten:** `448`, `vierhundertachtundvierzig`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 703 − 200 − 60 − 8 = 503 − 60 − 8 = 435.

**Alternative:** 268 + 32 + 400 + 3 = 703; die Ergänzungen ergeben 435.

**Konkrete Fehlantwortkorrektur:** Schon 804 − 300 = 504; weitere 56 weniger müssen unter 504 liegen, konkret 448 statt 548.

### guide-g3-continuity-einmaleins

**Aufgabe:** Wie viel ist 6 × 9?

**Eigene Berechnung:** `6 * 9` → **54**.

**Akzeptierte Varianten:** `54`, `vierundfünfzig`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 7·8 = 5·8 + 2·8 = 40 + 16 = 56.

**Alternative:** 10·8 − 3·8 = 80 − 24 = 56.

**Konkrete Fehlantwortkorrektur:** 15 addiert die beiden Faktoren; sechs Neunergruppen ergeben 54.

### guide-g3-continuity-schriftlich-minus

**Aufgabe:** Wie viel ist 503 − 278?

**Eigene Berechnung:** `503 - 278` → **225**.

**Akzeptierte Varianten:** `225`, `zweihundertfünfundzwanzig`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 402 = 3H + 9Z + 12E nach zweimaligem Entbündeln; minus 178 ergibt 224.

**Alternative:** 178 + 22 + 200 + 2 = 402; der Abstand ist 224.

**Konkrete Fehlantwortkorrektur:** Unabhängiges Umdrehen kleinerer Ziffern verfälscht die Subtraktion; 503 = 4H + 9Z + 13E führt korrekt zu 225.

### guide-g3-continuity-brueche-vorbereitung

**Aufgabe:** Ein Streifen ist in 6 gleich große Teile geteilt. 4 sind gefärbt. Schreibe den Bruch mit 6 als unterer Zahl.

**Eigene Berechnung:** `Fraction(4, 6)` → **2/3**.

**Akzeptierte Varianten:** `4/6`, `4 / 6`, `vier Sechstel`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** Drei von vier gleich großen Pizzaanteilen bedeuten 3/4; Gleichgröße ist ausdrücklich Voraussetzung.

**Alternative:** Ein gleichmäßig in vier Teile zerlegter Streifen mit drei Markierungen zeigt denselben Anteil.

**Konkrete Fehlantwortkorrektur:** 6/4 vertauscht Gesamtzahl und markierten Anteil. 2/3 ist wertgleich, erfüllt aber nicht die ausdrücklich verlangte Nennerform 6.

### guide-g3-continuity-geld100

**Aufgabe:** Ein Einkauf kostet 6,70 Euro und 3,85 Euro. Du gibst 20 Euro. Wie viel Rückgeld bekommst du?

**Eigene Berechnung:** `2000 - (670 + 385)` → **945**.

**Akzeptierte Varianten:** `9,45`, `9.45`, `9,45 Euro`, `9.45 Euro`, `9,45 €`, `9.45 €`, `9 Euro 45 Cent`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 780 + 245 = 1025 Cent; 2000 − 1025 = 975 Cent Wechselgeld.

**Alternative:** Von 10,25 auf 11 fehlen 0,75 Euro, bis 20 weitere 9; insgesamt 9,75 Euro.

**Konkrete Fehlantwortkorrektur:** 10,55 Euro ist der Preis; das Wechselgeld ist 20 − 10,55 = 9,45 Euro.

### guide-g3-continuity-massen

**Aufgabe:** Ein Paket wiegt 2 kg 300 g, ein weiteres 850 g. Wie viele Gramm wiegen beide zusammen?

**Eigene Berechnung:** `2 * 1000 + 300 + 850` → **3150**.

**Akzeptierte Varianten:** `3150`, `3 150`, `3150 g`, `3 150 g`, `3150 Gramm`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 1 kg 250 g + 750 g = 1250 g + 750 g = 2000 g = 2 kg.

**Alternative:** 250 g + 750 g bildet ein zusätzliches Kilogramm zur vorhandenen Ein-Kilogramm-Menge.

**Konkrete Fehlantwortkorrektur:** 1150 g zählt nur 300 + 850 und lässt die ursprünglichen 2000 g weg.

### guide-g3-continuity-umfang

**Aufgabe:** Ein Rechteck ist 8 cm lang und 5 cm breit. Wie viele Zentimeter beträgt sein Umfang?

**Eigene Berechnung:** `2 * (8 + 5)` → **26**.

**Akzeptierte Varianten:** `26`, `26 cm`, `26 Zentimeter`, `sechsundzwanzig`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 6 + 4 + 6 + 4 = 20 cm summiert alle Randseiten.

**Alternative:** 2·(6 + 4) = 20 cm nutzt die beiden gleichen Seitenpaare.

**Konkrete Fehlantwortkorrektur:** 40 = 8·5 berechnet den Flächeninhalt in cm²; der Umfang in cm beträgt 26.

### guide-g4-continuity-vergleichen

**Aufgabe:** Welches Zeichen fehlt: 64 230 __ 64 032? Schreibe <, > oder =.

**Eigene Berechnung:** `64230 > 64032` → **>**.

**Akzeptierte Varianten:** `>`, `größer als`, `groesser als`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 58 240 > 57 980; nach gleicher Zehntausenderstelle entscheiden die Tausender 8 > 7.

**Alternative:** 58 240 liegt über 58 000, 57 980 darunter.

**Konkrete Fehlantwortkorrektur:** Bei gleicher 64-Tausendergruppe unterscheiden sich zuerst die Hunderter: 2 > 0.

### guide-g4-continuity-million

**Aufgabe:** Welche Zahl besteht aus 6 Hunderttausendern, 3 Tausendern, 4 Zehnern und 2 Einern?

**Eigene Berechnung:** `6 * 100000 + 3 * 1000 + 4 * 10 + 2` → **603042**.

**Akzeptierte Varianten:** `603042`, `603 042`, `603.042`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 407 025 = 400 000 + 7 000 + 20 + 5; Zehntausender und Hunderter bleiben Null.

**Alternative:** 407 Tausend plus 25 bedeutet dieselbe Zahl 407 025.

**Konkrete Fehlantwortkorrektur:** 630 042 setzt die 3 auf die Zehntausenderstelle; verlangt sind nur 3000.

### guide-g4-continuity-plus10000

**Aufgabe:** Wie viel ist 4 758 + 1 867?

**Eigene Berechnung:** `4758 + 1867` → **6625**.

**Akzeptierte Varianten:** `6625`, `6 625`, `6.625`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 3687 + 2000 + 500 + 40 + 6 = 6233; alle Zwischenwerte 5687, 6187, 6227 stimmen.

**Alternative:** Schriftliche Überträge erzeugen 6233: 13 Einer, 13 Zehner, 12 Hunderter, 6 Tausender.

**Konkrete Fehlantwortkorrektur:** 5515 unterschlägt Überträge. Bei 4758 + 1867 ergeben 15 Einer, 12 Zehner, 16 Hunderter und 6 Tausender die 6625.

### guide-g4-continuity-minus10000

**Aufgabe:** Wie viel ist 7 003 − 4 587?

**Eigene Berechnung:** `7003 - 4587` → **2416**.

**Akzeptierte Varianten:** `2416`, `2 416`, `2.416`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 6004 − 2000 − 700 − 80 − 6 = 3218; Zwischenwerte 4004, 3304 und 3224 stimmen.

**Alternative:** 2786 + 14 + 200 + 3000 + 4 = 6004; Abstand 3218.

**Konkrete Fehlantwortkorrektur:** 4587 + 2415 = 7002 bleibt genau einen Einer unter 7003; 2416 ist richtig.

### guide-g4-continuity-schriftlich-mal

**Aufgabe:** Wie viel ist 326 × 4?

**Eigene Berechnung:** `326 * 4` → **1304**.

**Akzeptierte Varianten:** `1304`, `1 304`, `1.304`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 243·6: 18 Einer → 8E+1Z; 24Z+1Z=25Z → 5Z+2H; 12H+2H=14H, insgesamt 1458.

**Alternative:** 200·6 + 40·6 + 3·6 = 1200 + 240 + 18 = 1458.

**Konkrete Fehlantwortkorrektur:** 1284 verliert die zwei Zehner aus 6·4 = 24; einschließlich Übertrag entstehen 10 Zehner und schließlich 1304.

### guide-g4-continuity-schriftlich-geteilt

**Aufgabe:** Wie viel ist 936 : 3?

**Eigene Berechnung:** `936 // 3` → **312**.

**Akzeptierte Varianten:** `312`, `dreihundertzwölf`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 864/4 = 216; die zwei verbleibenden Zehner werden mit vier Einern zu 24 Einern entbündelt.

**Alternative:** 800/4 + 64/4 = 200 + 16 = 216.

**Konkrete Fehlantwortkorrektur:** 302 unterschlägt den Zehneranteil 30/3 = 10; 900/3 + 30/3 + 6/3 = 312.

### guide-g4-continuity-brueche-erweitern

**Aufgabe:** Erweitere 3/4 mit 3. Welcher Bruch entsteht? Schreibe ihn mit 12 als unterer Zahl.

**Eigene Berechnung:** `Fraction(3 * 3, 4 * 3)` → **3/4**.

**Akzeptierte Varianten:** `9/12`, `9 / 12`, `neun Zwölftel`, `neun zwoelftel`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 2/3 wird durch Multiplikation beider Zahlen mit 2 zu 4/6; der Anteil bleibt erhalten.

**Alternative:** Das Halbieren jedes der drei gleich großen Stücke erzeugt sechs Stücke, davon vier markiert.

**Konkrete Fehlantwortkorrektur:** 6/7 addiert drei zu Zähler und Nenner. Erweitern multipliziert beide mit demselben positiven ganzzahligen Faktor: 9/12.

### guide-g4-continuity-zeit-dauer

**Aufgabe:** Ein Ausflug beginnt um 14:20 und endet am selben Tag um 16:05. Wie viele Minuten dauert er?

**Eigene Berechnung:** `(16 * 60 + 5) - (14 * 60 + 20)` → **105**.

**Akzeptierte Varianten:** `105`, `105 Minuten`, `105 min`, `einhundertfünf`, `hundertfünf`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 8:45 bis 10:20 = 15 + 60 + 20 = 95 Minuten = 1 Stunde 35 Minuten.

**Alternative:** 10·60+20 − (8·60+45) = 620 − 525 = 95 Minuten.

**Konkrete Fehlantwortkorrektur:** 145 interpretiert 1 Stunde 45 Minuten fälschlich dezimal; 60 + 45 = 105 Minuten.

### guide-g4-continuity-hohlmasse

**Aufgabe:** Du hast 1 l 600 ml Saft und gießt 850 ml dazu. Wie viele Milliliter sind es zusammen?

**Eigene Berechnung:** `1000 + 600 + 850` → **2450**.

**Akzeptierte Varianten:** `2450`, `2 450`, `2450 ml`, `2 450 ml`, `2450 Milliliter`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 2 l 350 ml + 750 ml = 2350 + 750 = 3100 ml = 3 l 100 ml.

**Alternative:** 350 + 750 = 1100 ml; zusammen mit 2 l sind es 3100 ml.

**Konkrete Fehlantwortkorrektur:** 1450 ml zählt nur 600 + 850; der vorhandene Liter liefert weitere 1000 ml.

### guide-g4-continuity-symmetrieachsen

**Aufgabe:** Wie viele Symmetrieachsen hat ein Quadrat?

**Eigene Berechnung:** `4` → **4**.

**Akzeptierte Varianten:** `4`, `vier`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** Ein ausdrücklich nicht quadratisches 6×4-Rechteck hat genau die horizontale und vertikale Mittellinie als Spiegelachsen.

**Alternative:** Die Paarung gegenüberliegender Ecken bestätigt diese beiden Achsen; Diagonalen vertauschen ungleiche Seitenlängen.

**Konkrete Fehlantwortkorrektur:** 2 erfasst nur die Mittellinien. Beim Quadrat sind zusätzlich beide Diagonalen Spiegelachsen, insgesamt vier.

### guide-g4-continuity-sachaufgaben-drei

**Aufgabe:** In 4 Schachteln sind jeweils 18 Sticker. 12 Sticker werden weggegeben. Der Rest wird gleich auf 5 Kinder verteilt. Wie viele Sticker bekommt jedes Kind?

**Eigene Berechnung:** `(4 * 18 - 12) // 5` → **12**.

**Akzeptierte Varianten:** `12`, `zwölf`, `12 Sticker`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** 3·24 = 72; 72 − 18 = 54; 54/6 = 9 pro Kind.

**Alternative:** 72/6 − 18/6 = 12 − 3 = 9; beide Mengen sind in diesem Beispiel gleichmäßig durch sechs teilbar.

**Konkrete Fehlantwortkorrektur:** 60 ist die verbliebene Gesamtzahl; pro Kind sind es erst nach 60/5 = 12.

### guide-g4-continuity-diagramme

**Aufgabe:** In einem Diagramm bedeutet 1 Quadrat genau 3 Kinder. Beim Schwimmen stehen 4 Quadrate, beim Tanzen 2. Wie viele Kinder sind beim Schwimmen mehr?

**Eigene Berechnung:** `(4 - 2) * 3` → **6**.

**Akzeptierte Varianten:** `6`, `sechs`, `6 Kinder`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** Bei zwei Kindern je Kästchen stehen 4, 3 und 2 Kästchen für 8, 6 und 4; der erste Unterschied beträgt zwei Kinder.

**Alternative:** Ein Kästchen Unterschied wird mit dem Maßstab zwei Kinder multipliziert.

**Konkrete Fehlantwortkorrektur:** 2 bezeichnet die Kästchendifferenz; der Maßstab drei Kinder je Kästchen ergibt sechs Kinder.

### guide-g4-continuity-mittelwert

**Aufgabe:** Wie groß ist der Mittelwert der drei Zahlen 4, 8 und 9?

**Eigene Berechnung:** `Fraction(4 + 8 + 9, 3)` → **7**.

**Akzeptierte Varianten:** `7`, `sieben`. Alle auf Bedeutung, Einheit und verlangte Form geprüft.

**Hauptweg:** (6 + 8 + 10)/3 = 24/3 = 8; Summe und Anzahl werden getrennt bestimmt.

**Alternative:** Das Umverteilen von zwei Einheiten von 10 zu 6 ergibt 8,8,8 und erhält die Summe 24.

**Konkrete Fehlantwortkorrektur:** 21 ist nur die Summe; geteilt durch die drei Werte ergibt sie sieben. Die Abgrenzung zum bloßen mittleren Wert ist korrekt.

## Grenzen

Dies ist ein fachlicher Inhaltsreview mit ausgeführter unabhängiger Python-Rechenprüfung. Er ist keine Flutter-, Widget-, Android- oder vollständige Produktabnahme. UI-/Integrationsprüfungen werden vom Parent getrennt ausgeführt. Der Reviewer hat keine Produktdatei verändert.
