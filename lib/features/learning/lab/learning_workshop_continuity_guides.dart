part of 'learning_workshop_catalog.dart';

// Original offline explanations for the exact uncovered mathematics units
// recorded in catalog-inventory-2f8-v1.json. Existing guides remain separate.
const _continuityMathGuides = <WorkshopGuide>[
  WorkshopGuide(
    id: "guide-g1-continuity-mengenvergleich",
    grade: 1,
    subject: "Mathematik",
    unit: "Mengenvergleich",
    title: "Was ist mehr?",
    goal: "Du vergleichst zwei Mengen und findest den Unterschied.",
    steps: [
      WorkshopStep(
        "Paare legen",
        "Lege gedanklich 5 blaue und 3 rote Steine in zwei Reihen. Zu jedem roten Stein kommt genau ein blauer Stein.",
        ["Blau: 5 Steine", "Rot: 3 Steine", "Ein Paar: blau und rot"],
      ),
      WorkshopStep(
        "Übrige Steine finden",
        "Drei blaue Steine haben einen roten Partner. Zwei blaue Steine bleiben ohne Partner. Deshalb gibt es mehr blaue Steine.",
        ["3 Paare", "2 blaue Steine übrig"],
      ),
      WorkshopStep(
        "Den Unterschied nennen",
        "Es sind 2 blaue Steine mehr. Die Reihen können weit auseinanderliegen oder eng beisammen: Die Anzahl bleibt gleich.",
        ["5 ist mehr als 3", "Unterschied: 2"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Beide Mengen zählen",
        "Du kannst auch jede Farbe einzeln zählen. Merke dir 5 blaue und 3 rote Steine.",
        ["Blau: 5", "Rot: 3"],
      ),
      WorkshopStep(
        "Bis zur größeren Zahl zählen",
        "Zähle von 3 weiter: 4, 5. Das sind zwei Schritte. Also sind es 2 blaue Steine mehr.",
        ["3 → 4 → 5", "2 Schritte"],
      ),
    ],
    mistake: "Verbinde immer einen blauen mit einem roten Stein. Zähle dann nur die Steine ohne Partner.",
    challenge: "Es liegen 7 blaue und 4 rote Steine da. Wie viele blaue Steine sind es mehr?",
    answers: ["3", "drei"],
    answerExplanation: "Vier Paare sind möglich. Von den 7 blauen Steinen bleiben 3 übrig: 7 − 4 = 3.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["11", "elf"],
        message: "11 ist die Anzahl aller Steine zusammen. Gesucht ist der Unterschied: Bilde zuerst 4 Paare.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-continuity-zahlwort",
    grade: 1,
    subject: "Mathematik",
    unit: "Zahl in Worten",
    title: "Eine Zahl, zwei Schreibweisen",
    goal: "Du verbindest eine Ziffer mit ihrem Zahlwort.",
    steps: [
      WorkshopStep(
        "Die Menge zählen",
        "Stell dir 7 Perlen vor. Berühre beim Zählen jede Perle genau einmal: eins, zwei, drei, vier, fünf, sechs, sieben.",
        ["7 Perlen", "Letztes Zahlwort: sieben"],
      ),
      WorkshopStep(
        "Die Ziffer erkennen",
        "Für diese Anzahl schreiben wir die Ziffer 7. Sie ist ein kurzes Zeichen für die sieben Perlen.",
        ["Ziffer: 7", "Anzahl: sieben"],
      ),
      WorkshopStep(
        "Das Zahlwort schreiben",
        "Als Wort schreiben wir sieben. Die Ziffer 7 und das Wort sieben meinen dieselbe Anzahl.",
        ["7", "sieben", "Gleiche Anzahl"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Mit Fingern zeigen",
        "Zeige an einer Hand 5 Finger und an der anderen 2. Zusammen sind es 7 Finger.",
        ["5 Finger", "2 Finger", "5 + 2 = 7"],
      ),
      WorkshopStep(
        "Benennen und zuordnen",
        "Sprich sieben und stelle dir die Ziffer 7 dazu vor. So verbindest du Menge, gesprochenes Wort und Zeichen.",
        ["Fingerbild: 7", "Zahlwort: sieben"],
      ),
    ],
    mistake: "Gesucht ist das geschriebene Zahlwort. Sprich die Zahl zuerst laut oder leise und schreibe dann das Wort.",
    challenge: "Schreibe die Zahl 8 als Wort.",
    answers: ["acht"],
    answerExplanation: "Die Ziffer 8 steht für die Anzahl acht. Das gesuchte Zahlwort lautet acht.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["8"],
        message: "8 ist die Ziffer. Schreibe ihren Namen mit Buchstaben: acht.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-continuity-zahlenstrahl",
    model: WorkshopNumberLineModel(
      id: 'vier-einerspruenge', title: 'Vier Sprünge von der Zwei',
      instruction: 'Tippe jeweils auf die nächste Zahl oder gehe mit den Tasten vor. Jeder Bogen zählt als ein Sprung.',
      start: 2, change: 4, maximum: 10, unitHops: true,
    ),
    grade: 1,
    subject: "Mathematik",
    unit: "Zahlenstrahl",
    title: "Sprünge auf dem Zahlenstrahl",
    goal: "Du findest eine Zahl mit gleich großen Einer-Sprüngen.",
    steps: [
      WorkshopStep(
        "Den Start finden",
        "Stell dir einen Zahlenstrahl vor: 0, 1, 2, 3 und so weiter, mit gleichen Abständen. Beginne bei 2.",
        ["Gleiche Abstände", "Start: 2"],
      ),
      WorkshopStep(
        "Viermal nach rechts springen",
        "Ein Sprung nach rechts führt zur nächsten Zahl. Springe von 2 nach 3, dann nach 4, nach 5 und nach 6.",
        ["2 → 3 → 4 → 5 → 6", "4 Sprünge"],
      ),
      WorkshopStep(
        "Das Ziel ablesen",
        "Du landest bei 6. Der Start bei 2 war noch kein Sprung. Vier Sprünge bedeuten: 2 + 4 = 6.",
        ["Start: 2", "Dazu: 4", "Ziel: 6"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Mit Steinen beginnen",
        "Lege 2 Steine hin. Das ist deine Startmenge, wie der Start bei 2 auf dem Zahlenstrahl.",
        ["Startmenge: 2"],
      ),
      WorkshopStep(
        "Vier Steine dazulegen",
        "Lege einzeln 4 weitere Steine dazu. Zähle danach alle Steine: 6. Dazulegen und nach rechts springen führen zum gleichen Ergebnis.",
        ["2 + 4", "Insgesamt: 6"],
      ),
    ],
    mistake: "Zähle die Sprünge, nicht den Startpunkt. Der erste Sprung beginnt erst, wenn du zur nächsten Zahl gehst.",
    challenge: "Du startest bei 3 und springst 5 Einer-Sprünge nach rechts. Bei welcher Zahl landest du?",
    answers: ["8", "acht"],
    answerExplanation: "Die fünf Sprünge führen zu 4, 5, 6, 7 und 8. Also ist 3 + 5 = 8.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["7", "sieben"],
        message: "Von 3 nach 4 ist der erste Sprung. Zähle weiter, bis du wirklich fünf Sprünge gemacht hast.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-continuity-vergleichen",
    grade: 1,
    subject: "Mathematik",
    unit: "Größer, kleiner, gleich",
    title: "Das passende Vergleichszeichen",
    goal: "Du setzt kleiner, größer oder gleich zwischen zwei Zahlen.",
    steps: [
      WorkshopStep(
        "Die Mengen vergleichen",
        "Vergleiche 7 Steine mit 4 Steinen. Bei 7 liegen mehr Steine. Die Zahl 7 ist größer als 4.",
        ["Links: 7", "Rechts: 4"],
      ),
      WorkshopStep(
        "Das Zeichen ausrichten",
        "Die weite Öffnung des Zeichens zeigt zur größeren Zahl. Deshalb schreiben wir 7 > 4 und lesen: sieben ist größer als vier.",
        ["7 > 4", "Öffnung bei 7"],
      ),
      WorkshopStep(
        "Gleich erkennen",
        "Sind beide Mengen gleich groß, passt das Gleichheitszeichen. Zum Beispiel: 4 = 4. Es bedeutet, dass beide Seiten gleich viel sind.",
        ["4 = 4", "Beide Seiten gleich viel"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Zahlen auf einer Linie suchen",
        "Auf dem Zahlenstrahl liegt 7 weiter rechts als 4. Die weiter rechts liegende Zahl ist hier größer.",
        ["4 … 7", "Rechts liegt die größere Zahl"],
      ),
      WorkshopStep(
        "Von links nach rechts lesen",
        "Liest du zuerst 4 und dann 7, heißt es: vier ist kleiner als sieben. Dazu passt 4 < 7.",
        ["4 < 7", "Öffnung bei 7"],
      ),
    ],
    mistake: "Prüfe zuerst, welche Zahl größer ist. Die weite Öffnung zeigt immer zu dieser Zahl.",
    challenge: "Welches Zeichen fehlt: 6 __ 9? Schreibe <, > oder =.",
    answers: ["<", "kleiner als"],
    answerExplanation: "6 ist kleiner als 9. Die weite Öffnung zeigt zur 9: 6 < 9.",
    responseHints: [
      WorkshopResponseHint(
        answers: [">", "größer als"],
        message: "Bei 6 > 9 würde die Öffnung zur 6 zeigen. Die größere Zahl ist aber 9.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-continuity-minus20",
    grade: 1,
    subject: "Mathematik",
    unit: "Minus bis 20",
    title: "Beim Wegnehmen über die 10",
    goal: "Du zerlegst eine Minusaufgabe in zwei leichte Schritte.",
    steps: [
      WorkshopStep(
        "Bis zur 10 zurückgehen",
        "Bei 13 − 5 nimmst du zuerst 3 weg. Von 13 kommst du so zur 10.",
        ["13 − 3 = 10", "Von 5 schon weggenommen: 3"],
      ),
      WorkshopStep(
        "Den Rest wegnehmen",
        "Die 5 bestehen aus 3 und 2. Du musst also noch 2 wegnehmen: 10 − 2 = 8.",
        ["5 = 3 + 2", "10 − 2 = 8"],
      ),
      WorkshopStep(
        "Das Ergebnis nennen",
        "Zusammen hast du 5 weggenommen. Es bleiben 8. Prüfe: 8 und 5 zusammen ergeben wieder 13.",
        ["13 − 5 = 8", "8 + 5 = 13"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Die passende Plusaufgabe suchen",
        "Frage stattdessen: Wie viel fehlt von 5 bis 13? Von 5 bis 10 fehlen 5.",
        ["5 + 5 = 10"],
      ),
      WorkshopStep(
        "Weiter bis 13 ergänzen",
        "Von 10 bis 13 fehlen noch 3. Zusammen fehlen 5 + 3 = 8. Deshalb ist auch 13 − 5 = 8.",
        ["10 + 3 = 13", "5 + 3 = 8"],
      ),
    ],
    mistake: "Behalte im Blick, wie viel du insgesamt wegnehmen sollst. Nach dem Weg bis 10 fehlt oft noch ein zweiter Schritt.",
    challenge: "Wie viel ist 15 − 6?",
    answers: ["9", "neun"],
    answerExplanation: "15 − 5 = 10. Von den 6 ist noch 1 übrig: 10 − 1 = 9.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["10", "zehn"],
        message: "Bis 10 hast du erst 5 weggenommen. Von den gefragten 6 fehlt noch 1.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-continuity-zahlenmauer",
    grade: 1,
    subject: "Mathematik",
    unit: "Zahlenmauer",
    title: "Eine Zahlenmauer bauen",
    goal: "Du addierst immer zwei Nachbarsteine zum Stein darüber.",
    steps: [
      WorkshopStep(
        "Die untere Reihe lesen",
        "Unten stehen von links nach rechts 2, 4 und 1. Jeder Stein darüber gehört zu den beiden Steinen direkt unter ihm.",
        ["Unten: 2 | 4 | 1"],
      ),
      WorkshopStep(
        "Die mittlere Reihe bauen",
        "Über 2 und 4 steht 6. Über 4 und 1 steht 5. Die 4 wird dabei für beide Nachbarpaare gebraucht.",
        ["2 + 4 = 6", "4 + 1 = 5", "Mitte: 6 | 5"],
      ),
      WorkshopStep(
        "Das Dach ausrechnen",
        "Ganz oben werden die beiden mittleren Steine zusammengezählt: 6 + 5 = 11.",
        ["Dach: 11", "6 + 5 = 11"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Die unteren Zahlen untersuchen",
        "Im Dach kommen die äußeren Zahlen 2 und 1 einmal vor. Die mittlere 4 kommt zweimal vor, weil sie zu beiden Paaren gehört.",
        ["Außen: 2 und 1", "Mitte zweimal: 4 und 4"],
      ),
      WorkshopStep(
        "Anders zusammenzählen",
        "Rechne zuerst 2 + 1 = 3 und 4 + 4 = 8. Dann ergibt 3 + 8 ebenfalls 11.",
        ["2 + 1 = 3", "4 + 4 = 8", "3 + 8 = 11"],
      ),
    ],
    mistake: "Addiere nur zwei Steine, die direkt nebeneinander unter dem gesuchten Stein stehen. Arbeite Reihe für Reihe.",
    challenge: "Unten in einer Zahlenmauer stehen 1, 3 und 2. Welche Zahl steht ganz oben?",
    answers: ["9", "neun"],
    answerExplanation: "In der Mitte stehen 1 + 3 = 4 und 3 + 2 = 5. Das Dach ist 4 + 5 = 9.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["6", "sechs"],
        message: "6 ist die Summe der unteren Reihe. Für das Dach brauchst du zuerst die zwei mittleren Steine 4 und 5.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-continuity-geld",
    grade: 1,
    subject: "Mathematik",
    unit: "Geld",
    title: "Münzwerte zusammenzählen",
    goal: "Du zählst den Wert von Euro-Münzen.",
    steps: [
      WorkshopStep(
        "Die Werte lesen",
        "Vor dir liegen eine 2-Euro-Münze, noch eine 2-Euro-Münze und eine 1-Euro-Münze. Lies den Wert jeder Münze.",
        ["2 Euro", "2 Euro", "1 Euro"],
      ),
      WorkshopStep(
        "Die Werte addieren",
        "Die beiden 2-Euro-Münzen ergeben 4 Euro. Mit 1 Euro dazu sind es 5 Euro.",
        ["2 + 2 = 4", "4 + 1 = 5"],
      ),
      WorkshopStep(
        "Menge und Wert unterscheiden",
        "Es sind 3 Münzen, aber ihr Gesamtwert ist 5 Euro. Eine Münze kann mehr als 1 Euro wert sein.",
        ["Anzahl: 3 Münzen", "Wert: 5 Euro"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Gedanklich wechseln",
        "Tausche jede 2-Euro-Münze gegen zwei 1-Euro-Münzen. Der Geldwert bleibt dabei gleich.",
        ["2 Euro = 1 Euro + 1 Euro"],
      ),
      WorkshopStep(
        "Ein-Euro-Münzen zählen",
        "Jetzt sind es 2 + 2 + 1 Ein-Euro-Münzen. Das sind 5 Euro.",
        ["1 + 1 + 1 + 1 + 1", "5 Euro"],
      ),
    ],
    mistake: "Zähle die aufgedruckten Werte zusammen. Die Anzahl der Münzen allein sagt noch nicht, wie viel Geld du hast.",
    challenge: "Du hast eine 2-Euro-Münze und zwei 1-Euro-Münzen. Wie viele Euro sind das zusammen?",
    answers: ["4", "4 Euro", "4 €", "vier"],
    answerExplanation: "2 + 1 + 1 = 4. Die drei Münzen sind zusammen 4 Euro wert.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["3", "3 Euro", "drei"],
        message: "Es sind 3 Münzen. Eine davon zählt aber 2 Euro: Rechne 2 + 1 + 1.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-continuity-marktstand",
    grade: 1,
    subject: "Mathematik",
    unit: "Marktstand",
    title: "Preis und Rückgeld",
    goal: "Du findest den Gesamtpreis und das passende Rückgeld.",
    steps: [
      WorkshopStep(
        "Preise zusammenzählen",
        "Ein Obstbeutel kostet 3 Euro, ein Saft 2 Euro. Zusammen kosten beide 3 + 2 = 5 Euro.",
        ["Obst: 3 Euro", "Saft: 2 Euro", "Preis: 5 Euro"],
      ),
      WorkshopStep(
        "Bezahlen",
        "Du gibst 10 Euro. Davon werden die 5 Euro für deinen Einkauf bezahlt.",
        ["Gegeben: 10 Euro", "Preis: 5 Euro"],
      ),
      WorkshopStep(
        "Rückgeld ausrechnen",
        "Rechne 10 − 5 = 5. Du bekommst 5 Euro zurück. Preis und Rückgeld ergeben zusammen wieder 10 Euro.",
        ["Rückgeld: 5 Euro", "5 + 5 = 10"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Beim Preis beginnen",
        "Du kannst das Rückgeld auch durch Ergänzen finden. Beginne bei den 5 Euro, die der Einkauf kostet.",
        ["Start: 5 Euro"],
      ),
      WorkshopStep(
        "Bis zum gegebenen Geld ergänzen",
        "Zähle weiter bis 10: 6, 7, 8, 9, 10. Das sind 5 weitere Euro und damit 5 Euro Rückgeld.",
        ["5 → 10", "Dazu: 5 Euro"],
      ),
    ],
    mistake: "Unterscheide den Preis von dem Geld, das du gibst. Rückgeld ist das, was nach dem Bezahlen von deinem Geld übrig bleibt.",
    challenge: "Ein Apfelbeutel kostet 2 Euro, ein Brot 4 Euro. Du gibst 10 Euro. Wie viele Euro bekommst du zurück?",
    answers: ["4", "4 Euro", "4 €", "vier"],
    answerExplanation: "Der Preis ist 2 + 4 = 6 Euro. Das Rückgeld ist 10 − 6 = 4 Euro.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["6", "6 Euro", "sechs"],
        message: "6 Euro ist der Einkaufspreis. Gesucht ist das Rückgeld: Wie viel fehlt von 6 bis 10?",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-continuity-zeit",
    grade: 1,
    subject: "Mathematik",
    unit: "Zeit",
    title: "Volle Stunden auf der Uhr",
    goal: "Du liest volle Stunden an einer Zeigeruhr ab.",
    steps: [
      WorkshopStep(
        "Die Zeiger unterscheiden",
        "Der kurze Zeiger zeigt die Stunde. Der lange Zeiger zeigt die Minuten. Bei einer vollen Stunde steht der lange Zeiger auf 12.",
        ["Kurz: Stunden", "Lang: Minuten", "Volle Stunde: lang auf 12"],
      ),
      WorkshopStep(
        "Den kurzen Zeiger lesen",
        "Steht der kurze Zeiger genau auf 4 und der lange auf 12, ist es 4 Uhr.",
        ["Kurzer Zeiger: 4", "Langer Zeiger: 12"],
      ),
      WorkshopStep(
        "Die Uhrzeit aufschreiben",
        "4 Uhr kannst du auch 4:00 schreiben. Die beiden Nullen stehen für null Minuten nach der vollen Stunde.",
        ["4 Uhr", "4:00"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Von einer bekannten Stunde starten",
        "Stell dir zuerst 3 Uhr vor: kurzer Zeiger auf 3, langer auf 12.",
        ["Start: 3:00"],
      ),
      WorkshopStep(
        "Eine Stunde später denken",
        "Nach einer Stunde hat der lange Zeiger eine ganze Runde gemacht. Der kurze steht jetzt auf 4. Es ist 4 Uhr.",
        ["Eine Stunde später", "Ziel: 4:00"],
      ),
    ],
    mistake: "Für die Stunde liest du den kurzen Zeiger. Der lange Zeiger auf 12 zeigt nur, dass es eine volle Stunde ist.",
    challenge: "Am Morgen steht der lange Zeiger auf 12, der kurze genau auf 7. Wie spät ist es?",
    answers: ["7", "7 Uhr", "7:00", "07:00", "sieben Uhr"],
    answerExplanation: "Der kurze Zeiger zeigt 7. Der lange Zeiger auf 12 bedeutet null Minuten. Am Morgen ist das 7 Uhr; am Abend wäre es 19 Uhr.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["12", "12 Uhr", "zwölf Uhr"],
        message: "Der lange Zeiger steht auf 12. Für die Stunde brauchst du den kurzen Zeiger; er steht auf 7.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-continuity-formen",
    grade: 1,
    subject: "Mathematik",
    unit: "Geometrie Formen",
    title: "Ein Dreieck erkennen",
    goal: "Du erkennst flache Formen an ihren Ecken und Seiten.",
    steps: [
      WorkshopStep(
        "Den Rand betrachten",
        "Ein Dreieck ist geschlossen. Sein Rand besteht aus 3 geraden Seiten.",
        ["Dreieck", "3 gerade Seiten", "Geschlossener Rand"],
      ),
      WorkshopStep(
        "Die Ecken zählen",
        "An jeder Stelle, an der zwei Seiten zusammentreffen, liegt eine Ecke. Beim Dreieck findest du 3 Ecken.",
        ["Ecke 1", "Ecke 2", "Ecke 3"],
      ),
      WorkshopStep(
        "Mit anderen Formen vergleichen",
        "Ein Quadrat hat 4 Ecken. Ein Kreis hat keine Ecken und keine geraden Seiten. Das Dreieck behält seine 3 Ecken auch, wenn du es drehst.",
        ["Dreieck: 3 Ecken", "Quadrat: 4 Ecken", "Kreis: 0 Ecken"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Mit Stäbchen bauen",
        "Stell dir 3 gerade Stäbchen vor. Lege ihre Enden so aneinander, dass eine geschlossene Form entsteht.",
        ["3 Stäbchen", "Enden treffen sich"],
      ),
      WorkshopStep(
        "Die Treffpunkte suchen",
        "Die 3 Treffpunkte sind die Ecken. So kannst du das Dreieck auch durch Bauen erkennen.",
        ["3 Treffpunkte", "3 Ecken"],
      ),
    ],
    mistake: "Zähle die Ecken am Rand einmal rundherum. Beginne an einer Ecke und zähle diese am Ende nicht noch einmal.",
    challenge: "Welche flache Form hat 3 Ecken und 3 gerade Seiten?",
    answers: ["Dreieck", "ein Dreieck"],
    answerExplanation: "Ein Dreieck hat genau 3 Ecken und 3 gerade Seiten.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["Quadrat", "ein Quadrat"],
        message: "Ein Quadrat hat 4 Ecken. Gesucht ist die Form mit 3 Ecken.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-continuity-formen-nachzeichnen",
    grade: 1,
    subject: "Mathematik",
    unit: "Formen Nachzeichnen",
    title: "Eine Form schließen",
    goal: "Du zeichnest Seiten so, dass sie sich zu einer Form verbinden.",
    steps: [
      WorkshopStep(
        "Einen Startpunkt wählen",
        "Zeichne auf Papier eine kurze gerade Strecke. Sie wird die erste Seite eines Quadrats.",
        ["Startpunkt", "Erste gerade Seite"],
      ),
      WorkshopStep(
        "Vier gleiche Seiten zeichnen",
        "Zeichne drei weitere gleich lange Seiten. An jeder Ecke biegst du wie an einer rechtwinkligen Papierecke ab.",
        ["4 gleich lange Seiten", "4 rechte Winkel"],
      ),
      WorkshopStep(
        "Den Rand schließen",
        "Das Ende der vierten Seite trifft den Startpunkt. Jetzt ist das Quadrat geschlossen. Fahre den Rand mit dem Finger nach.",
        ["Ende trifft Start", "Geschlossenes Quadrat"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Die Form zuerst legen",
        "Lege vier gleich lange Stäbchen zu einem Quadrat. Achte auf Ecken wie die Ecke eines Blattes Papier.",
        ["4 Stäbchen", "Ecken wie eine Papierecke"],
      ),
      WorkshopStep(
        "Den gelegten Rand nachfahren",
        "Fahre mit dem Finger von einer Ecke zur nächsten. Danach kannst du dieselben vier Wege auf Papier zeichnen.",
        ["Ecke für Ecke", "Wieder am Start"],
      ),
    ],
    mistake: "Jede Seite verbindet zwei Nachbarecken. Die letzte Seite führt zurück zum Start, damit keine Lücke bleibt.",
    challenge: "Wie viele gerade Seiten zeichnest du für ein geschlossenes Dreieck?",
    answers: ["3", "drei"],
    answerExplanation: "Drei gerade Seiten verbinden die drei Ecken eines Dreiecks. Die dritte Seite führt zurück zum Start.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["4", "vier"],
        message: "Vier Seiten passen zum Quadrat. Für das gefragte Dreieck brauchst du drei.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-continuity-symmetrie",
    grade: 1,
    subject: "Mathematik",
    unit: "Symmetrie",
    title: "Ein Muster spiegeln",
    goal: "Du setzt passende Punkte auf die andere Seite einer Spiegelachse.",
    steps: [
      WorkshopStep(
        "Die Spiegelachse finden",
        "Stell dir eine senkrechte Linie auf kariertem Papier vor. Links davon liegen 3 Punkte. Die Linie ist die Spiegelachse.",
        ["Senkrechte Spiegelachse", "Links: 3 Punkte"],
      ),
      WorkshopStep(
        "Partnerpunkte setzen",
        "Jeder Punkt bekommt rechts einen Partner auf gleicher Höhe. Ein Punkt 2 Kästchen links liegt als Spiegelpunkt 2 Kästchen rechts.",
        ["Gleiche Höhe", "Gleicher Abstand zur Achse"],
      ),
      WorkshopStep(
        "Das ganze Muster prüfen",
        "Zu den 3 linken Punkten gehören 3 rechte Punkte. Die Anzahl allein reicht nicht: Auch Höhe und Abstand müssen passen.",
        ["Links: 3", "Rechts: 3", "Passende Punktpaare"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Papier falten",
        "Du kannst ein Blatt an der Spiegelachse falten. Denke dir die drei linken Punkte beim Falten auf die rechte Hälfte.",
        ["Falten an der Achse"],
      ),
      WorkshopStep(
        "Deckung vergleichen",
        "Liegen beide Hälften aufeinander, müssen die Partnerpunkte genau übereinanderliegen. So prüfst du die Spiegelung.",
        ["Punkt trifft Partnerpunkt", "Beide Hälften passen"],
      ),
    ],
    mistake: "Spiegle jeden Punkt auf gleicher Höhe und mit gleichem Abstand zur Achse. Verschiebe das Muster nicht einfach irgendwohin.",
    challenge: "Links von einer Spiegelachse stehen 2 Sterne. Wie viele Partnersterne brauchst du rechts?",
    answers: ["2", "zwei"],
    answerExplanation: "Jeder der zwei Sterne bekommt genau einen Partner. Rechts brauchst du deshalb 2 Sterne.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["4", "vier"],
        message: "Mit beiden Seiten zusammen sind es 4 Sterne. Gefragt sind nur die Partnersterne rechts.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-continuity-textaufgaben",
    grade: 1,
    subject: "Mathematik",
    unit: "Textaufgaben",
    title: "Was bleibt übrig?",
    goal: "Du findest die passende Rechnung zu einer Wegnehmgeschichte.",
    steps: [
      WorkshopStep(
        "Die Geschichte verstehen",
        "Lumo hat 6 Äpfel und gibt 2 davon ab. Gesucht ist die Anzahl, die bei Lumo bleibt.",
        ["Am Anfang: 6 Äpfel", "Abgegeben: 2"],
      ),
      WorkshopStep(
        "Das Wegnehmen zeigen",
        "Stell dir 6 Punkte vor. Streiche 2 davon durch. Zähle die nicht durchgestrichenen Punkte: 4.",
        ["6 Punkte", "2 weg", "4 bleiben"],
      ),
      WorkshopStep(
        "Rechnung und Antwort verbinden",
        "Die passende Rechnung lautet 6 − 2 = 4. Der Antwortsatz lautet: Lumo bleiben 4 Äpfel.",
        ["6 − 2 = 4", "4 Äpfel bleiben"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Mit dem abgegebenen Teil starten",
        "Du kannst auch fragen: 2 Äpfel sind abgegeben. Wie viele müssen dazukommen, damit es wieder die ursprünglichen 6 sind?",
        ["2 + ? = 6"],
      ),
      WorkshopStep(
        "Die fehlende Menge ergänzen",
        "Von 2 bis 6 fehlen 4. Das sind genau die Äpfel, die bei Lumo geblieben sind.",
        ["2 + 4 = 6", "Verblieben: 4"],
      ),
    ],
    mistake: "Frage: Wird etwas mehr oder wird etwas weggenommen? Zeichne die Geschichte, bevor du rechnest.",
    challenge: "Du hast 9 Stifte und gibst 3 davon ab. Wie viele Stifte bleiben dir?",
    answers: ["6", "sechs", "6 Stifte"],
    answerExplanation: "Drei Stifte gehen weg: 9 − 3 = 6. Dir bleiben 6 Stifte.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["12", "zwölf", "12 Stifte"],
        message: "Hier kommen keine Stifte dazu. Drei gehen von deinen neun Stiften weg.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-continuity-rechengeschichten",
    grade: 1,
    subject: "Mathematik",
    unit: "Rechengeschichten",
    title: "Wenn etwas dazukommt",
    goal: "Du übersetzt eine Dazukommgeschichte in eine Plusaufgabe.",
    steps: [
      WorkshopStep(
        "Die erste Gruppe merken",
        "Auf einem Teich schwimmen 4 Enten. Das ist die Gruppe am Anfang.",
        ["Am Anfang: 4 Enten"],
      ),
      WorkshopStep(
        "Die zweite Gruppe dazunehmen",
        "3 weitere Enten schwimmen dazu. Keine Ente geht weg. Beide Gruppen gehören jetzt zusammen.",
        ["Dazu: 3 Enten", "Alle bleiben"],
      ),
      WorkshopStep(
        "Alle zusammen zählen",
        "Rechne 4 + 3 = 7. Jetzt schwimmen 7 Enten auf dem Teich.",
        ["4 + 3 = 7", "Insgesamt: 7 Enten"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Die Gruppen vertauschen",
        "Stell dir zuerst die 3 angekommenen Enten vor. Nimm dann die 4 anderen dazu.",
        ["Erst 3", "Dann 4 dazu"],
      ),
      WorkshopStep(
        "Das gleiche Ganze finden",
        "3 + 4 ergibt ebenfalls 7. Beim Zusammenzählen bleibt das Ergebnis gleich, wenn du die beiden Gruppen vertauschst.",
        ["3 + 4 = 7", "4 + 3 = 7"],
      ),
    ],
    mistake: "Achte auf die Handlung: Kommt eine Gruppe dazu und bleibt die erste da, werden beide Gruppen zusammengezählt.",
    challenge: "Auf dem Teich sind 5 Enten. 2 Enten kommen dazu. Wie viele Enten sind es jetzt?",
    answers: ["7", "sieben", "7 Enten"],
    answerExplanation: "Die zwei Enten kommen zu den fünf dazu: 5 + 2 = 7.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["3", "drei", "3 Enten"],
        message: "5 − 2 wäre eine Wegnehmgeschichte. Hier kommen zwei Enten dazu.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-continuity-platzhalter",
    grade: 1,
    subject: "Mathematik",
    unit: "Platzhalter-Rätsel",
    title: "Die fehlende Zahl finden",
    goal: "Du findest einen unbekannten Teil einer Plusaufgabe.",
    steps: [
      WorkshopStep(
        "Die ganze Aufgabe lesen",
        "In □ + 3 = 8 fehlt die erste Zahl. Zusammen mit 3 soll sie genau 8 ergeben.",
        ["□ + 3 = 8", "Das Ganze: 8"],
      ),
      WorkshopStep(
        "Von 3 bis 8 ergänzen",
        "Zähle von 3 weiter bis 8: 4, 5, 6, 7, 8. Das sind 5 Schritte. Die fehlende Zahl ist 5.",
        ["3 → 8", "Dazu fehlen 5"],
      ),
      WorkshopStep(
        "Die Zahl einsetzen",
        "Setze 5 in das Kästchen ein. 5 + 3 = 8 stimmt. Beide Seiten sind gleich groß.",
        ["5 + 3 = 8", "Probe stimmt"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Das Ganze legen",
        "Lege 8 gedachte Steine hin. Teile sie in eine Gruppe mit 3 und eine noch unbekannte Gruppe.",
        ["Ganzes: 8", "Bekannter Teil: 3"],
      ),
      WorkshopStep(
        "Den übrigen Teil zählen",
        "Nimm die 3 bekannten Steine weg. Es bleiben 5. Diese 5 gehören in das Kästchen.",
        ["8 − 3 = 5", "Fehlender Teil: 5"],
      ),
    ],
    mistake: "Das Kästchen ist eine fehlende Zahl, kein Rechenzeichen. Setze deine Antwort ein und prüfe, ob die Gleichung stimmt.",
    challenge: "Welche Zahl gehört in das Kästchen: 4 + □ = 10?",
    answers: ["6", "sechs"],
    answerExplanation: "Von 4 bis 10 fehlen 6. Die Probe lautet: 4 + 6 = 10.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["14", "vierzehn"],
        message: "10 ist bereits das Ganze. Suche den Teil, der zusammen mit 4 genau 10 ergibt.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-continuity-zahlenraetsel",
    grade: 1,
    subject: "Mathematik",
    unit: "Zahlenrätsel",
    title: "Zwischen zwei Zahlen",
    goal: "Du nutzt mehrere Hinweise, um eine Zahl zu finden.",
    steps: [
      WorkshopStep(
        "Den ersten Hinweis lesen",
        "Die gesuchte ganze Zahl ist größer als 5. Damit kommen zuerst 6, 7, 8 und weitere Zahlen infrage.",
        ["Größer als 5", "Die 5 selbst zählt nicht"],
      ),
      WorkshopStep(
        "Den zweiten Hinweis nutzen",
        "Sie ist zugleich kleiner als 7. Von den passenden ganzen Zahlen bleibt nur die 6 übrig.",
        ["Kleiner als 7", "5 < 6 < 7"],
      ),
      WorkshopStep(
        "Beide Hinweise prüfen",
        "6 ist größer als 5 und kleiner als 7. Nur wenn beide Hinweise stimmen, passt die Zahl.",
        ["6 > 5", "6 < 7"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Nachbarn suchen",
        "Suche die Zahl direkt nach 5. Sie heißt 6.",
        ["Nach 5 kommt 6"],
      ),
      WorkshopStep(
        "Von der anderen Seite schauen",
        "Suche nun die Zahl direkt vor 7. Auch das ist 6. Beide Nachbarhinweise führen zur gleichen Zahl.",
        ["Vor 7 kommt 6", "Gesuchte Zahl: 6"],
      ),
    ],
    mistake: "Prüfe jeden Hinweis einzeln. Größer als und kleiner als schließen die genannte Randzahl selbst aus.",
    challenge: "Welche ganze Zahl ist größer als 7 und kleiner als 9?",
    answers: ["8", "acht"],
    answerExplanation: "8 liegt zwischen 7 und 9: 8 ist größer als 7 und kleiner als 9.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["7", "sieben"],
        message: "Gesucht ist eine Zahl, die größer als 7 ist. Die 7 selbst erfüllt diesen Hinweis noch nicht.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-continuity-strichlisten",
    grade: 1,
    subject: "Mathematik",
    unit: "Strichlisten und Tabellen",
    title: "Aus Strichen werden Zahlen",
    goal: "Du liest Anzahlen aus einer einfachen Strichliste oder Tabelle.",
    steps: [
      WorkshopStep(
        "Für jedes Stück einen Strich",
        "Zähle 3 Äpfel und 2 Birnen. Für jeden Apfel kommt ein Strich in die Apfelzeile, für jede Birne einer in die Birnenzeile.",
        ["Äpfel: 3 Striche", "Birnen: 2 Striche"],
      ),
      WorkshopStep(
        "Die Anzahlen eintragen",
        "Zähle die Striche jeder Zeile. In der Tabelle steht bei Äpfeln die Zahl 3 und bei Birnen die Zahl 2.",
        ["Äpfel: 3", "Birnen: 2"],
      ),
      WorkshopStep(
        "Eine Frage beantworten",
        "Wie viele Früchte sind es zusammen? Addiere die beiden Zeilen: 3 + 2 = 5.",
        ["3 Äpfel + 2 Birnen", "Zusammen: 5 Früchte"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Nach Sorten ordnen",
        "Du kannst die Früchte auch zuerst in zwei Gruppen legen: eine Apfelgruppe und eine Birnengruppe.",
        ["Gruppe Äpfel", "Gruppe Birnen"],
      ),
      WorkshopStep(
        "Gruppen zählen und zusammenlegen",
        "Zähle 3 und 2. Lege beide Gruppen wieder zusammen und zähle alle 5. Die Tabelle beschreibt dieselben Mengen.",
        ["3 + 2 = 5", "Alle Früchte: 5"],
      ),
    ],
    mistake: "Lies zuerst die Zeilenbeschriftung. Für die Gesamtzahl brauchst du die Anzahlen aus allen genannten Zeilen.",
    challenge: "In einer Tabelle steht: rote Steine 4, blaue Steine 3. Wie viele Steine sind es zusammen?",
    answers: ["7", "sieben", "7 Steine"],
    answerExplanation: "Die beiden Zeilen beschreiben verschiedene Steine. Zusammen sind es 4 + 3 = 7.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["4", "vier", "4 Steine"],
        message: "4 steht nur in der roten Zeile. Nimm die 3 blauen Steine noch dazu.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-continuity-gerade-ungerade",
    grade: 2,
    subject: "Mathematik",
    unit: "Gerade und ungerade",
    title: "Bleibt jemand ohne Partner?",
    goal: "Du erkennst gerade und ungerade ganze Zahlen.",
    steps: [
      WorkshopStep(
        "Paare bilden",
        "Stell dir 14 Steine vor. Lege immer zwei zusammen. Es entstehen 7 Paare, und kein Stein bleibt allein.",
        ["14 Steine", "7 Paare", "Keiner übrig"],
      ),
      WorkshopStep(
        "Gerade benennen",
        "Eine Anzahl heißt gerade, wenn du sie vollständig in Zweierpaare aufteilen kannst. Deshalb ist 14 gerade.",
        ["14 = 7 + 7", "14 ist gerade"],
      ),
      WorkshopStep(
        "Einen Stein dazulegen",
        "Bei 15 Steinen bleibt nach dem Paarbilden ein Stein allein. Deshalb ist 15 ungerade.",
        ["15 = 14 + 1", "1 Stein übrig", "15 ist ungerade"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Auf die Einer schauen",
        "Zehn Steine bilden schon 5 Paare. Bei einer zweistelligen Zahl entscheidet deshalb die Einerziffer, ob am Ende ein Stein übrig bleibt.",
        ["10: 5 Paare", "14: Einerziffer 4"],
      ),
      WorkshopStep(
        "Die Endziffer prüfen",
        "0, 2, 4, 6 und 8 sind gerade Einerziffern. 1, 3, 5, 7 und 9 sind ungerade. 14 endet auf 4; 15 endet auf 5.",
        ["Gerade: 0, 2, 4, 6, 8", "Ungerade: 1, 3, 5, 7, 9"],
      ),
    ],
    mistake: "Bilde Zweierpaare oder prüfe die letzte Ziffer. Bei einer ungeraden Anzahl bleibt genau ein Stein ohne Partner.",
    challenge: "Ist 27 gerade oder ungerade?",
    answers: ["ungerade"],
    answerExplanation: "27 endet auf 7. Nach dem Bilden von Zweierpaaren bleibt ein Stein übrig. 27 ist ungerade.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["gerade"],
        message: "Die 20 bilden vollständige Paare. Prüfe nun die 7 übrigen Steine: Einer bleibt ohne Partner.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-continuity-plus20",
    grade: 2,
    subject: "Mathematik",
    unit: "Plus bis 20",
    title: "Mit der 10 oder dem Doppelten rechnen",
    goal: "Du findest zwei Wege für eine Plusaufgabe über die 10.",
    steps: [
      WorkshopStep(
        "Bis zur 10 auffüllen",
        "Bei 7 + 6 fehlen von 7 bis 10 genau 3. Teile die 6 deshalb in 3 und 3.",
        ["6 = 3 + 3", "7 + 3 = 10"],
      ),
      WorkshopStep(
        "Den Rest dazunehmen",
        "Von den 6 hast du bereits 3 verwendet. Nimm noch die anderen 3 dazu: 10 + 3 = 13.",
        ["10 + 3 = 13"],
      ),
      WorkshopStep(
        "Die ganze Rechnung prüfen",
        "Beide Teile zusammen sind wieder 6. Deshalb gilt 7 + 6 = 13.",
        ["7 + 3 + 3 = 13", "7 + 6 = 13"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Eine Verdopplung nutzen",
        "6 + 6 kennst du vielleicht schon: Das ergibt 12.",
        ["6 + 6 = 12"],
      ),
      WorkshopStep(
        "Den Unterschied ergänzen",
        "In 7 + 6 ist die erste Zahl um 1 größer. Nimm zu 12 noch 1 dazu. So erhältst du wieder 13.",
        ["7 = 6 + 1", "12 + 1 = 13"],
      ),
    ],
    mistake: "Wenn du eine Zahl zerlegst, müssen ihre Teile zusammen wieder die ursprüngliche Zahl ergeben.",
    challenge: "Wie viel ist 8 + 7?",
    answers: ["15", "fünfzehn"],
    answerExplanation: "8 + 2 = 10; von den 7 bleiben noch 5. Also ist 10 + 5 = 15. Auch 7 + 7 + 1 ergibt 15.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["14", "vierzehn"],
        message: "7 + 7 ist 14. Bei 8 + 7 ist die erste Zahl um 1 größer; nimm dieses eine noch dazu.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-continuity-minus20",
    model: WorkshopNumberLineModel(
      id: 'rueckweg-ueber-zehn', title: 'Von der 15 über die Zehn',
      instruction: 'Gehe acht Schritte zurück: erst bis zur Zehn, dann den Rest. Die Bögen zeigen deinen Weg.',
      start: 15, change: -8,
    ),
    grade: 2,
    subject: "Mathematik",
    unit: "Minus bis 20",
    title: "Zurückrechnen und ergänzen",
    goal: "Du löst eine Minusaufgabe mit Zehnerübergang.",
    steps: [
      WorkshopStep(
        "Erst bis zur 10",
        "Bei 15 − 8 gehst du zuerst 5 zurück. So erreichst du die 10.",
        ["15 − 5 = 10"],
      ),
      WorkshopStep(
        "Die übrigen Schritte gehen",
        "Die 8 bestehen aus 5 und 3. Nach den ersten 5 fehlen also noch 3 Schritte zurück.",
        ["8 = 5 + 3", "10 − 3 = 7"],
      ),
      WorkshopStep(
        "Mit Plus prüfen",
        "15 − 8 = 7. Rechne zur Kontrolle 7 + 8. Du kommst wieder zur 15.",
        ["15 − 8 = 7", "7 + 8 = 15"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Die Lücke als Plusaufgabe sehen",
        "Frage: Was muss zu 8 dazukommen, damit es 15 wird? Von 8 bis 10 fehlen 2.",
        ["8 + 2 = 10"],
      ),
      WorkshopStep(
        "Weiter bis zur Zielzahl",
        "Von 10 bis 15 fehlen 5. Zusammen sind es 2 + 5 = 7. Das ist der gesuchte Unterschied.",
        ["10 + 5 = 15", "2 + 5 = 7"],
      ),
    ],
    mistake: "Schreibe auf, wie viel du schon weggenommen hast. Erst wenn alle Teile zusammen die abzuziehende Zahl ergeben, bist du fertig.",
    challenge: "Wie viel ist 14 − 9?",
    answers: ["5", "fünf"],
    answerExplanation: "14 − 4 = 10. Von den 9 fehlen noch 5: 10 − 5 = 5. Die Probe lautet 5 + 9 = 14.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["6", "sechs"],
        message: "Von 14 bis 10 gehst du 4 zurück. Von insgesamt 9 Schritten bleiben dann noch 5 Schritte.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-continuity-plus100",
    model: WorkshopStepSumModel(
      id: "rechenkarten-g2-continuity-plus100", title: "Rechnen mit Zwischenstopps",
      instruction: "Zerlege die zweite Zahl. Beginne mit dem größten Stellenwert und setze die Rechenkarten nacheinander ein.",
      start: 38, change: 25, moves: [20, 5],
    ),
    grade: 2,
    subject: "Mathematik",
    unit: "Plus bis 100",
    title: "Zehner und Einer dazunehmen",
    goal: "Du addierst zweistellige Zahlen in passenden Schritten.",
    steps: [
      WorkshopStep(
        "Den zweiten Summanden zerlegen",
        "Bei 38 + 25 zerlegst du die 25 in 20 und 5. Die 38 bleibt zunächst ganz.",
        ["25 = 20 + 5"],
      ),
      WorkshopStep(
        "Zuerst die Zehner addieren",
        "Nimm zu 38 zuerst 20 dazu. Das ergibt 58.",
        ["38 + 20 = 58"],
      ),
      WorkshopStep(
        "Dann die Einer addieren",
        "Nimm nun 5 dazu: 58 + 5 = 63. Also ist 38 + 25 = 63.",
        ["58 + 5 = 63", "38 + 25 = 63"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Zur runden Zahl umverteilen",
        "Nimm 2 von den 25 und gib sie zu den 38. So werden aus den beiden Gruppen 40 und 23. Zusammen bleibt es gleich viel.",
        ["38 + 2 = 40", "25 − 2 = 23"],
      ),
      WorkshopStep(
        "Die neue Aufgabe lösen",
        "Jetzt rechnest du 40 + 23 = 63. Die Gesamtmenge hat sich beim Umverteilen nicht geändert.",
        ["40 + 23 = 63"],
      ),
    ],
    mistake: "Trenne Zehner und Einer deutlich. Wenn du etwas umverteilst, muss es bei einer Gruppe dazukommen und bei der anderen weggehen.",
    challenge: "Wie viel ist 47 + 26?",
    answers: ["73", "dreiundsiebzig"],
    answerExplanation: "47 + 20 = 67. Dann 67 + 6 = 73.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["63", "dreiundsechzig"],
        message: "47 + 20 ist bereits 67. Mit den weiteren 6 muss das Ergebnis noch größer werden.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-continuity-minus100",
    model: WorkshopStepSumModel(
      id: "rechenkarten-g2-continuity-minus100", title: "Rechnen mit Zwischenstopps",
      instruction: "Zerlege die zweite Zahl. Beginne mit dem größten Stellenwert und setze die Rechenkarten nacheinander ein.",
      start: 62, change: -28, moves: [-20, -8],
    ),
    grade: 2,
    subject: "Mathematik",
    unit: "Minus bis 100",
    title: "In Schritten wegnehmen",
    goal: "Du subtrahierst zweistellige Zahlen und prüfst durch Ergänzen.",
    steps: [
      WorkshopStep(
        "Die wegzunehmende Zahl zerlegen",
        "Bei 62 − 28 zerlegst du die 28 in 20 und 8.",
        ["28 = 20 + 8"],
      ),
      WorkshopStep(
        "Zehner und Einer wegnehmen",
        "Rechne erst 62 − 20 = 42. Nimm dann 8 weg: 42 − 8 = 34.",
        ["62 − 20 = 42", "42 − 8 = 34"],
      ),
      WorkshopStep(
        "Das Ergebnis prüfen",
        "34 und die weggenommenen 28 ergeben zusammen wieder 62. Damit passt das Ergebnis.",
        ["62 − 28 = 34", "34 + 28 = 62"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Von der kleineren Zahl starten",
        "Du kannst den Unterschied auch von 28 aus finden. Ergänze 2 bis zur 30 und 30 bis zur 60.",
        ["28 + 2 = 30", "30 + 30 = 60"],
      ),
      WorkshopStep(
        "Die letzten Schritte ergänzen",
        "Von 60 bis 62 fehlen 2. Alle Ergänzungen zusammen sind 2 + 30 + 2 = 34.",
        ["60 + 2 = 62", "Unterschied: 34"],
      ),
    ],
    mistake: "Bei Minus müssen beide Teile weggenommen werden. Prüfe danach mit Plus: Ergebnis und weggenommene Zahl ergeben den Startwert.",
    challenge: "Wie viel ist 71 − 36?",
    answers: ["35", "fünfunddreißig"],
    answerExplanation: "71 − 30 = 41. Danach ist 41 − 6 = 35. Die Probe: 35 + 36 = 71.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["45", "fünfundvierzig"],
        message: "Nach 71 − 30 bleiben 41. Wenn du jetzt noch 6 wegnimmst, muss das Ergebnis kleiner als 41 sein.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-continuity-verdoppeln-halbieren",
    grade: 2,
    subject: "Mathematik",
    unit: "Verdoppeln und Halbieren",
    title: "Zwei gleich große Teile",
    goal: "Du halbierst eine gerade Anzahl und prüfst mit Verdoppeln.",
    steps: [
      WorkshopStep(
        "Gerecht auf zwei Gruppen verteilen",
        "Verteile 18 gedachte Plättchen abwechselnd auf zwei Gruppen. Beide Gruppen sollen gleich groß sein.",
        ["Insgesamt: 18", "2 gleiche Gruppen"],
      ),
      WorkshopStep(
        "Eine Hälfte zählen",
        "In jeder Gruppe liegen 9 Plättchen. Die Hälfte von 18 ist deshalb 9.",
        ["Hälfte: 9", "Andere Hälfte: 9"],
      ),
      WorkshopStep(
        "Wieder verdoppeln",
        "Lege die zwei Neunergruppen zusammen. 9 + 9 = 18. Verdoppeln macht das Halbieren rückgängig.",
        ["9 + 9 = 18", "Das Doppelte von 9: 18"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "In leichte Teile zerlegen",
        "Zerlege 18 in 10 und 8. Die Hälfte von 10 ist 5. Die Hälfte von 8 ist 4.",
        ["18 = 10 + 8", "10 halbiert: 5", "8 halbiert: 4"],
      ),
      WorkshopStep(
        "Die halben Teile verbinden",
        "Nimm eine Hälfte von jedem Teil: 5 + 4 = 9. Das ergibt eine Hälfte der ganzen 18.",
        ["5 + 4 = 9"],
      ),
    ],
    mistake: "Beim Halbieren brauchst du zwei gleich große Teile. Eine Hälfte ist nur einer dieser Teile.",
    challenge: "Was ist die Hälfte von 16?",
    answers: ["8", "acht"],
    answerExplanation: "16 lässt sich in 8 und 8 aufteilen. Deshalb ist die Hälfte von 16 gleich 8.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["32", "zweiunddreißig"],
        message: "32 ist das Doppelte von 16. Zum Halbieren verteilst du die 16 auf zwei gleich große Gruppen.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-continuity-einmaleins-vorbereitung",
    grade: 2,
    subject: "Mathematik",
    unit: "Einmaleins Vorbereitung",
    title: "Gleich große Gruppen zählen",
    goal: "Du erkennst eine Malaufgabe als wiederholtes Addieren.",
    steps: [
      WorkshopStep(
        "Die Gruppen sehen",
        "Auf 3 Tellern liegen jeweils 4 Apfelstücke. Die Teller sind die Gruppen; jede Gruppe enthält gleich viele Stücke.",
        ["3 Teller", "Je Teller: 4 Stücke"],
      ),
      WorkshopStep(
        "Alle Gruppen addieren",
        "Zähle für jeden Teller eine 4: 4 + 4 + 4 = 12.",
        ["4 + 4 + 4 = 12"],
      ),
      WorkshopStep(
        "Die Malaufgabe schreiben",
        "Drei Gruppen mit je vier Stück heißen 3 mal 4. Wir schreiben 3 × 4 = 12.",
        ["3 × 4 = 12", "Insgesamt: 12 Stücke"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Ein Punktefeld anordnen",
        "Ordne die 12 Stücke gedanklich in 3 Reihen mit jeweils 4 Punkten. Jede Reihe entspricht einem Teller.",
        ["3 Reihen", "4 Punkte je Reihe"],
      ),
      WorkshopStep(
        "Spalten statt Reihen zählen",
        "Das Feld hat auch 4 Spalten mit je 3 Punkten. 3 + 3 + 3 + 3 ergibt ebenfalls 12.",
        ["4 Spalten mit je 3", "4 × 3 = 12"],
      ),
    ],
    mistake: "Unterscheide die Anzahl der Gruppen von der Anzahl in jeder Gruppe. Addiere die gleiche Gruppengröße so oft, wie es Gruppen gibt.",
    challenge: "Auf 5 Tellern liegen jeweils 3 Apfelstücke. Wie viele Apfelstücke sind es zusammen?",
    answers: ["15", "fünfzehn", "15 Apfelstücke"],
    answerExplanation: "Fünf Dreiergruppen ergeben 3 + 3 + 3 + 3 + 3 = 15. Also ist 5 × 3 = 15.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["8", "acht"],
        message: "5 + 3 zählt nicht die Stücke auf allen Tellern. Du brauchst fünf Gruppen mit jeweils 3 Stück.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-continuity-geld-wechseln",
    grade: 2,
    subject: "Mathematik",
    unit: "Geld wechseln",
    title: "Gleicher Wert, andere Münzen",
    goal: "Du wechselst einen Euro in kleinere Münzen.",
    steps: [
      WorkshopStep(
        "Euro und Cent verbinden",
        "1 Euro ist gleich viel wert wie 100 Cent. Beim Wechseln soll der Wert gleich bleiben.",
        ["1 Euro = 100 Cent"],
      ),
      WorkshopStep(
        "Mit 50-Cent-Münzen wechseln",
        "Zwei 50-Cent-Münzen ergeben 50 + 50 = 100 Cent. Du kannst 1 Euro deshalb gegen diese zwei Münzen tauschen.",
        ["50 Cent + 50 Cent", "Zusammen: 100 Cent"],
      ),
      WorkshopStep(
        "Den Wert prüfen",
        "Vor dem Wechseln hast du 1 Euro, danach 100 Cent. Die Münzanzahl ist anders, der Geldwert bleibt gleich.",
        ["Vorher: 1 Euro", "Nachher: 2 × 50 Cent"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Kleinere Schritte wählen",
        "Du kannst denselben Euro auch mit 10-Cent-Münzen legen. Zähle in Zehnerschritten.",
        ["10, 20, 30, 40, 50 Cent"],
      ),
      WorkshopStep(
        "Bis 100 Cent weiterzählen",
        "Mit 60, 70, 80, 90 und 100 erreichst du zehn Münzen. Zehn 10-Cent-Münzen sind ebenfalls 1 Euro wert.",
        ["10 × 10 Cent", "100 Cent = 1 Euro"],
      ),
    ],
    mistake: "Gesucht ist entweder der Wert oder die Anzahl der Münzen. Lies genau und prüfe, ob alle Münzwerte zusammen 100 Cent ergeben.",
    challenge: "Wie viele 20-Cent-Münzen brauchst du für genau 1 Euro?",
    answers: ["5", "fünf", "5 Münzen"],
    answerExplanation: "20, 40, 60, 80, 100: Fünf 20-Cent-Münzen ergeben 100 Cent und damit 1 Euro.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["20", "zwanzig"],
        message: "20 Cent ist der Wert einer Münze. Zähle, wie viele solcher Münzen du bis 100 Cent brauchst.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-continuity-uhr-abenteuer",
    grade: 2,
    subject: "Mathematik",
    unit: "Uhr-Abenteuer",
    title: "Was bedeutet halb neun?",
    goal: "Du verbindest eine halbe Stunde mit der passenden Uhrzeit.",
    steps: [
      WorkshopStep(
        "Eine halbe Stunde erkennen",
        "Bei 8:30 sind seit 8 Uhr genau 30 Minuten vergangen. Das ist eine halbe Stunde.",
        ["8:00 + 30 Minuten", "8:30"],
      ),
      WorkshopStep(
        "Die Zeiger zuordnen",
        "Der lange Zeiger steht auf 6. Der kurze steht zwischen 8 und 9, denn die Stunde von 8 bis 9 ist zur Hälfte vorbei.",
        ["Langer Zeiger: 6", "Kurzer Zeiger: zwischen 8 und 9"],
      ),
      WorkshopStep(
        "Die Uhrzeit benennen",
        "Wir sagen halb neun. Die nächste volle Stunde ist 9 Uhr, und bis dahin fehlt noch eine halbe Stunde.",
        ["8:30", "halb neun", "Nächste volle Stunde: 9"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Von der nächsten Stunde zurückdenken",
        "Beginne gedanklich bei 9:00. Gehe eine halbe Stunde zurück.",
        ["Start: 9:00", "30 Minuten zurück"],
      ),
      WorkshopStep(
        "Den Namen erklären",
        "Du kommst bei 8:30 an. Halb neun liegt also eine halbe Stunde vor neun Uhr.",
        ["9:00 − 30 Minuten = 8:30", "halb neun"],
      ),
    ],
    mistake: "Bei halb nennen wir die nächste volle Stunde. Der kurze Zeiger hat diese Zahl noch nicht ganz erreicht.",
    challenge: "Wie sagst du 9:30 mit dem Wort halb?",
    answers: ["halb zehn", "halb 10"],
    answerExplanation: "9:30 liegt eine halbe Stunde vor 10:00. Deshalb heißt diese Uhrzeit halb zehn.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["halb neun", "halb 9"],
        message: "Halb neun wäre 8:30. Bei 9:30 ist die nächste volle Stunde bereits 10 Uhr.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-continuity-laengen",
    grade: 2,
    subject: "Mathematik",
    unit: "Längen",
    title: "Länge statt Endzahl messen",
    goal: "Du misst eine Strecke auch dann, wenn sie nicht bei null beginnt.",
    steps: [
      WorkshopStep(
        "Beide Enden ablesen",
        "Ein Band beginnt am Lineal bei 2 cm und endet bei 8 cm. Lies beide Markierungen ab.",
        ["Anfang: 2 cm", "Ende: 8 cm"],
      ),
      WorkshopStep(
        "Den Abstand berechnen",
        "Die Länge ist der Abstand zwischen den Markierungen. Rechne 8 − 2 = 6.",
        ["8 cm − 2 cm = 6 cm"],
      ),
      WorkshopStep(
        "Die Einheit nennen",
        "Das Band ist 6 cm lang. Die 8 am rechten Ende ist nur eine Markierung, nicht automatisch die Länge.",
        ["Länge: 6 cm"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Die Zentimeterstücke zählen",
        "Zähle die Abschnitte von 2 bis 3, von 3 bis 4 und immer so weiter bis 8.",
        ["2 → 3 → 4 → 5 → 6 → 7 → 8"],
      ),
      WorkshopStep(
        "Abschnitte zusammenfassen",
        "Du zählst 6 Abschnitte von jeweils 1 cm. Zusammen sind das 6 cm.",
        ["6 Abschnitte", "Je 1 cm", "Zusammen: 6 cm"],
      ),
    ],
    mistake: "Liest du nicht ab null, ziehst du die Anfangsmarkierung von der Endmarkierung ab. Zähle die Zwischenräume, nicht die Striche.",
    challenge: "Ein Streifen beginnt bei 4 cm und endet bei 9 cm. Wie viele Zentimeter ist er lang?",
    answers: ["5", "5 cm", "5 Zentimeter", "fünf"],
    answerExplanation: "Zwischen 4 und 9 liegen 5 Zentimeter: 9 − 4 = 5.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["9", "9 cm", "neun"],
        message: "9 cm ist die Endmarkierung. Der Streifen beginnt erst bei 4 cm; dieser Anfang muss berücksichtigt werden.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-continuity-formen-nachzeichnen",
    grade: 2,
    subject: "Mathematik",
    unit: "Formen Nachzeichnen",
    title: "Ein Rechteck zeichnen",
    goal: "Du zeichnest ein Rechteck mit passenden Seiten und rechten Winkeln.",
    steps: [
      WorkshopStep(
        "Die erste Seite zeichnen",
        "Zeichne auf kariertem Papier 4 Kästchen nach rechts. Das ist die obere Seite deines Rechtecks.",
        ["Oben: 4 Kästchen"],
      ),
      WorkshopStep(
        "Im rechten Winkel weitergehen",
        "Gehe 2 Kästchen nach unten, 4 nach links und 2 nach oben. Folge dabei den Linien des karierten Papiers.",
        ["Rechts: 2", "Unten: 4", "Links: 2"],
      ),
      WorkshopStep(
        "Die Form prüfen",
        "Du bist wieder am Start. Gegenüberliegende Seiten sind gleich lang. Alle vier Ecken sind rechte Winkel.",
        ["Oben = unten", "Links = rechts", "4 rechte Winkel"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Vier Ecken markieren",
        "Markiere zuerst zwei Punkte mit 4 Kästchen Abstand auf einer waagrechten Linie. Setze unter jeden Punkt einen weiteren, jeweils 2 Kästchen tiefer.",
        ["Obere Ecken: Abstand 4", "Untere Ecken: jeweils 2 tiefer"],
      ),
      WorkshopStep(
        "Nachbarecken verbinden",
        "Verbinde die vier Nachbarecken einmal rundherum. So entsteht dasselbe Rechteck, ohne dass du den ganzen Weg am Stück zeichnest.",
        ["Vier Verbindungen", "Geschlossener Rand"],
      ),
    ],
    mistake: "Bei einem Rechteck sind die gegenüberliegenden Seiten gleich lang. Prüfe zusätzlich alle vier rechten Winkel.",
    challenge: "Bei einem Rechteck ist die obere Seite 6 cm und die rechte Seite 3 cm lang. Wie lang ist die untere Seite?",
    answers: ["6", "6 cm", "6 Zentimeter", "sechs"],
    answerExplanation: "Die untere Seite liegt der oberen gegenüber. Deshalb ist sie ebenfalls 6 cm lang.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["3", "3 cm", "drei"],
        message: "3 cm gehört zur rechten und linken Seite. Die untere Seite ist so lang wie die obere.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-continuity-textaufgaben",
    grade: 2,
    subject: "Mathematik",
    unit: "Textaufgaben",
    title: "Erst aussteigen, dann einsteigen",
    goal: "Du verarbeitest zwei Veränderungen in einer Sachaufgabe.",
    steps: [
      WorkshopStep(
        "Die Ausgangsmenge notieren",
        "Im Bus sitzen 24 Fahrgäste. An einer Haltestelle steigen 7 aus und danach 5 ein.",
        ["Start: 24", "Aussteigen: 7", "Einsteigen: 5"],
      ),
      WorkshopStep(
        "Das Aussteigen rechnen",
        "Beim Aussteigen wird die Anzahl kleiner: 24 − 7 = 17.",
        ["24 − 7 = 17"],
      ),
      WorkshopStep(
        "Das Einsteigen rechnen",
        "Nun kommen 5 hinzu: 17 + 5 = 22. Danach sitzen 22 Fahrgäste im Bus.",
        ["17 + 5 = 22", "Danach: 22 Fahrgäste"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Die Veränderungen vergleichen",
        "7 steigen aus, 5 steigen ein. Insgesamt gehen damit 2 mehr hinaus, als hineinkommen.",
        ["7 − 5 = 2", "Insgesamt 2 weniger"],
      ),
      WorkshopStep(
        "Nur die Gesamtänderung rechnen",
        "Ziehe diese 2 von den anfänglichen 24 ab: 24 − 2 = 22. Du erhältst dieselbe Endzahl.",
        ["24 − 2 = 22"],
      ),
    ],
    mistake: "Ordne jeder Handlung ein Rechenzeichen zu. Aussteigen verringert die Anzahl, Einsteigen erhöht sie.",
    challenge: "Im Bus sitzen 18 Fahrgäste. 5 steigen aus, danach 3 ein. Wie viele Fahrgäste sitzen dann im Bus?",
    answers: ["16", "sechzehn", "16 Fahrgäste"],
    answerExplanation: "18 − 5 = 13. Danach kommen 3 dazu: 13 + 3 = 16.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["26", "sechsundzwanzig"],
        message: "Die 5 aussteigenden Fahrgäste werden nicht dazugerechnet. Ziehe sie zuerst von 18 ab.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-continuity-datenwerkstatt",
    grade: 2,
    subject: "Mathematik",
    unit: "Datenwerkstatt",
    title: "Eine Befragung auswerten",
    goal: "Du liest eine Tabelle und vergleichst die Anzahlen.",
    steps: [
      WorkshopStep(
        "Die Frage und die Gruppen lesen",
        "12 Kinder nennen jeweils genau ein Lieblingstier. 6 wählen Katzen, 4 Hunde und 2 Vögel.",
        ["Katzen: 6", "Hunde: 4", "Vögel: 2"],
      ),
      WorkshopStep(
        "Die Werte vergleichen",
        "Vergleiche die Zahlen 6, 4 und 2. Die größte Zahl ist 6. Deshalb haben Katzen in dieser Befragung die meisten Stimmen.",
        ["6 > 4 > 2", "Meiste Stimmen: Katzen"],
      ),
      WorkshopStep(
        "Die Gesamtzahl prüfen",
        "Addiere alle Stimmen: 6 + 4 + 2 = 12. Das passt zu den 12 Kindern, wenn jedes genau einmal gewählt hat.",
        ["6 + 4 + 2 = 12", "Ein Kind: eine Stimme"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Eine Stimme als Baustein zeigen",
        "Stell für jede Stimme einen gleich großen Baustein hin. So entstehen Türme mit 6, 4 und 2 Bausteinen.",
        ["Ein Baustein = eine Stimme", "Höhen: 6, 4, 2"],
      ),
      WorkshopStep(
        "Die Türme vergleichen",
        "Der höchste Turm gehört zu den Katzen. Er zeigt dieselbe größte Anzahl wie die Tabelle.",
        ["Höchster Turm: Katzen", "6 Stimmen"],
      ),
    ],
    mistake: "Lies zuerst, wofür eine Zeile oder ein Zeichen steht. Vergleiche dann die Anzahlen, nicht die Länge der Wörter.",
    challenge: "Eine Eisumfrage ergibt: Erdbeere 5 Stimmen, Schoko 8, Vanille 3. Welche Sorte hat die meisten Stimmen?",
    answers: ["Schoko", "Schokolade", "Schokoladeneis"],
    answerExplanation: "8 ist größer als 5 und 3. Schoko hat deshalb die meisten Stimmen.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["Erdbeere", "Erdbeereis"],
        message: "Erdbeere hat 5 Stimmen. Vergleiche diese Zahl mit den 8 Stimmen für Schoko.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-continuity-plus100",
    model: WorkshopStepSumModel(
      id: "rechenkarten-g3-continuity-plus100", title: "Rechnen mit Zwischenstopps",
      instruction: "Nutze zuerst die runde Nachbarzahl. Gleiche danach aus, was du zu viel verändert hast.",
      start: 46, change: 28, moves: [30, -2],
    ),
    grade: 3,
    subject: "Mathematik",
    unit: "Plus bis 100",
    title: "Eine Nachbaraufgabe nutzen",
    goal: "Du vereinfachst eine Addition und gleichst den Unterschied aus.",
    steps: [
      WorkshopStep(
        "Eine runde Nachbarzahl finden",
        "Bei 46 + 28 liegt die 28 nahe bei 30. Mit 30 lässt sich leicht rechnen.",
        ["28 + 2 = 30"],
      ),
      WorkshopStep(
        "Die leichtere Aufgabe rechnen",
        "Rechne zunächst 46 + 30 = 76. Dabei hast du aber 2 zu viel dazugenommen.",
        ["46 + 30 = 76", "2 zu viel"],
      ),
      WorkshopStep(
        "Den Ausgleich machen",
        "Nimm die zusätzlichen 2 wieder weg: 76 − 2 = 74. Also ist 46 + 28 = 74.",
        ["76 − 2 = 74", "46 + 28 = 74"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Beide Zahlen nach Stellen zerlegen",
        "Zerlege 46 in 40 und 6 sowie 28 in 20 und 8. Addiere die Zehner: 40 + 20 = 60.",
        ["46 = 40 + 6", "28 = 20 + 8", "Zehner: 60"],
      ),
      WorkshopStep(
        "Einer und Zehner verbinden",
        "Die Einer ergeben 6 + 8 = 14. Mit den 60 zusammen sind es 74.",
        ["6 + 8 = 14", "60 + 14 = 74"],
      ),
    ],
    mistake: "Eine leichtere Nachbaraufgabe darfst du nutzen. Gleiche aber genau aus, was du zu viel oder zu wenig dazugenommen hast.",
    challenge: "Wie viel ist 57 + 26?",
    answers: ["83", "dreiundachtzig"],
    answerExplanation: "57 + 20 = 77 und 77 + 6 = 83. Auch 50 + 20 + 7 + 6 ergibt 83.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["73", "dreiundsiebzig"],
        message: "Die Zehner ergeben 70. Die Einer 7 + 6 ergeben 13, also noch einen Zehner und 3 Einer.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-continuity-minus100",
    model: WorkshopStepSumModel(
      id: "rechenkarten-g3-continuity-minus100", title: "Rechnen mit Zwischenstopps",
      instruction: "Nutze zuerst die runde Nachbarzahl. Gleiche danach aus, was du zu viel verändert hast.",
      start: 83, change: -47, moves: [-50, 3],
    ),
    grade: 3,
    subject: "Mathematik",
    unit: "Minus bis 100",
    title: "Etwas zu viel wegnehmen und ausgleichen",
    goal: "Du nutzt eine runde Zahl zum Subtrahieren.",
    steps: [
      WorkshopStep(
        "Zur runden Zahl schauen",
        "Bei 83 − 47 ist 50 eine leichte Nachbarzahl. Die 50 ist um 3 größer als die 47.",
        ["47 + 3 = 50"],
      ),
      WorkshopStep(
        "Zunächst 50 wegnehmen",
        "Rechne 83 − 50 = 33. Damit hast du 3 zu viel weggenommen.",
        ["83 − 50 = 33", "3 zu viel weg"],
      ),
      WorkshopStep(
        "Die 3 zurückgeben",
        "Gib die 3 wieder dazu: 33 + 3 = 36. Deshalb ist 83 − 47 = 36.",
        ["33 + 3 = 36", "83 − 47 = 36"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Von 47 aus ergänzen",
        "Ergänze von 47 bis 50 mit 3 und von 50 bis 80 mit 30.",
        ["47 + 3 = 50", "50 + 30 = 80"],
      ),
      WorkshopStep(
        "Den Abstand vollständig zählen",
        "Von 80 bis 83 fehlen noch 3. Insgesamt sind es 3 + 30 + 3 = 36.",
        ["80 + 3 = 83", "Abstand: 36"],
      ),
    ],
    mistake: "Wenn du zu viel weggenommen hast, gibst du den Unterschied wieder dazu. Prüfe das Ergebnis mit der passenden Plusaufgabe.",
    challenge: "Wie viel ist 92 − 58?",
    answers: ["34", "vierunddreißig"],
    answerExplanation: "92 − 60 = 32. Dabei wurden 2 zu viel weggenommen. Gib sie zurück: 32 + 2 = 34.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["44", "vierundvierzig"],
        message: "92 − 60 ergibt 32. Die 58 ist nur um 2 kleiner als 60; du musst also 2 und nicht 12 zurückgeben.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-continuity-plus1000",
    model: WorkshopStepSumModel(
      id: "rechenkarten-g3-continuity-plus1000", title: "Rechnen mit Zwischenstopps",
      instruction: "Zerlege die zweite Zahl. Beginne mit dem größten Stellenwert und setze die Rechenkarten nacheinander ein.",
      start: 375, change: 248, moves: [200, 40, 8],
    ),
    grade: 3,
    subject: "Mathematik",
    unit: "Plus bis 1000",
    title: "Hunderter, Zehner und Einer addieren",
    goal: "Du addierst dreistellige Zahlen schrittweise.",
    steps: [
      WorkshopStep(
        "Die zweite Zahl zerlegen",
        "Bei 375 + 248 zerlegst du die 248 in 200, 40 und 8.",
        ["248 = 200 + 40 + 8"],
      ),
      WorkshopStep(
        "Hunderter und Zehner addieren",
        "Rechne 375 + 200 = 575. Nimm dann 40 dazu: 575 + 40 = 615.",
        ["375 + 200 = 575", "575 + 40 = 615"],
      ),
      WorkshopStep(
        "Die Einer ergänzen",
        "Nimm zuletzt 8 dazu: 615 + 8 = 623. Damit hast du die ganzen 248 addiert.",
        ["615 + 8 = 623", "375 + 248 = 623"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Eine nahe runde Zahl nutzen",
        "248 liegt nur 2 unter 250. Rechne daher zunächst 375 + 250. Mit 200 und 50 dazu erhältst du 625.",
        ["375 + 200 = 575", "575 + 50 = 625"],
      ),
      WorkshopStep(
        "Den Unterschied ausgleichen",
        "Du hast 2 zu viel addiert. Ziehe sie ab: 625 − 2 = 623.",
        ["625 − 2 = 623"],
      ),
    ],
    mistake: "Notiere Zwischenergebnisse. So bleiben alle Hunderter, Zehner und Einer erhalten, auch wenn ein neuer Hunderter entsteht.",
    challenge: "Wie viel ist 468 + 257?",
    answers: ["725", "siebenhundertfünfundzwanzig"],
    answerExplanation: "468 + 200 = 668, dann + 50 = 718 und + 7 = 725.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["715"],
        message: "Nach 468 + 200 + 50 stehst du bereits bei 718. Mit 7 weiteren Einern erreichst du den nächsten Zehner und noch 5 Einer.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-continuity-minus1000",
    model: WorkshopStepSumModel(
      id: "rechenkarten-g3-continuity-minus1000", title: "Rechnen mit Zwischenstopps",
      instruction: "Zerlege die zweite Zahl. Beginne mit dem größten Stellenwert und setze die Rechenkarten nacheinander ein.",
      start: 703, change: -268, moves: [-200, -60, -8],
    ),
    grade: 3,
    subject: "Mathematik",
    unit: "Minus bis 1000",
    title: "Große Minusaufgaben in Teile zerlegen",
    goal: "Du subtrahierst Hunderter, Zehner und Einer nacheinander.",
    steps: [
      WorkshopStep(
        "Die abzuziehende Zahl zerlegen",
        "Bei 703 − 268 bestehen die 268 aus 200, 60 und 8.",
        ["268 = 200 + 60 + 8"],
      ),
      WorkshopStep(
        "Die größeren Teile abziehen",
        "Rechne 703 − 200 = 503. Nimm danach 60 weg: 503 − 60 = 443.",
        ["703 − 200 = 503", "503 − 60 = 443"],
      ),
      WorkshopStep(
        "Die Einer abziehen",
        "Nimm zuletzt 8 weg: 443 − 8 = 435. Das Ergebnis ist 435.",
        ["443 − 8 = 435", "703 − 268 = 435"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Bis zu runden Zahlen ergänzen",
        "Beginne bei 268. Bis 300 fehlen 32, von 300 bis 700 fehlen 400.",
        ["268 + 32 = 300", "300 + 400 = 700"],
      ),
      WorkshopStep(
        "Die Ergänzungen addieren",
        "Von 700 bis 703 fehlen 3. Der ganze Abstand ist 32 + 400 + 3 = 435.",
        ["700 + 3 = 703", "32 + 400 + 3 = 435"],
      ),
    ],
    mistake: "Eine Null in der Startzahl bedeutet nicht, dass du einen Teil der Aufgabe weglassen darfst. Rechne jeden Teil und prüfe mit Plus.",
    challenge: "Wie viel ist 804 − 356?",
    answers: ["448", "vierhundertachtundvierzig"],
    answerExplanation: "804 − 300 = 504, danach − 50 = 454 und − 6 = 448. Die Probe: 448 + 356 = 804.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["548"],
        message: "Schon 804 − 300 ergibt 504. Nach weiteren 56 weniger muss dein Ergebnis unter 504 liegen.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-continuity-einmaleins",
    grade: 3,
    subject: "Mathematik",
    unit: "Einmaleins",
    title: "Schwierige Malaufgaben zerlegen",
    goal: "Du leitest eine Malaufgabe aus bekannten Aufgaben ab.",
    steps: [
      WorkshopStep(
        "Die Gruppen zerlegen",
        "Bei 7 × 8 brauchst du sieben Achtergruppen. Teile sie in fünf Achtergruppen und zwei Achtergruppen.",
        ["7 = 5 + 2", "7 × 8 = 5 × 8 + 2 × 8"],
      ),
      WorkshopStep(
        "Bekannte Aufgaben rechnen",
        "Fünfmal 8 ergibt 40. Zweimal 8 ergibt 16.",
        ["5 × 8 = 40", "2 × 8 = 16"],
      ),
      WorkshopStep(
        "Die Teilprodukte verbinden",
        "Addiere 40 und 16: Das ergibt 56. Also ist 7 × 8 = 56.",
        ["40 + 16 = 56", "7 × 8 = 56"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Mit zehn Gruppen beginnen",
        "Zehn Achtergruppen sind 80. Für sieben Gruppen brauchst du drei Gruppen weniger.",
        ["10 × 8 = 80", "10 − 3 = 7"],
      ),
      WorkshopStep(
        "Die überzähligen Gruppen abziehen",
        "Drei Achtergruppen sind 24. Ziehe sie ab: 80 − 24 = 56.",
        ["3 × 8 = 24", "80 − 24 = 56"],
      ),
    ],
    mistake: "Zerlege die Anzahl der Gruppen. Die Größe jeder Gruppe bleibt gleich. Addiere oder subtrahiere dann die Teilprodukte.",
    challenge: "Wie viel ist 6 × 9?",
    answers: ["54", "vierundfünfzig"],
    answerExplanation: "5 × 9 = 45 und 1 × 9 = 9. Zusammen ergeben sechs Neunergruppen 45 + 9 = 54.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["15", "fünfzehn"],
        message: "6 + 9 ist eine Plusaufgabe. Für 6 × 9 brauchst du sechs Gruppen mit jeweils 9.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-continuity-schriftlich-minus",
    grade: 3,
    subject: "Mathematik",
    unit: "Schriftliche Subtraktion",
    title: "Über eine Null hinweg entbündeln",
    goal: "Du subtrahierst schriftlich und tauschst Stellenwerte passend um.",
    steps: [
      WorkshopStep(
        "Die Stellen untereinander schreiben",
        "Schreibe 402 über 178: Hunderter unter Hunderter, Zehner unter Zehner, Einer unter Einer. 2 Einer reichen nicht, um 8 Einer wegzunehmen.",
        ["402 = 4 H + 0 Z + 2 E", "178 = 1 H + 7 Z + 8 E"],
      ),
      WorkshopStep(
        "Einen Hunderter umtauschen",
        "Tausche 1 Hunderter in 10 Zehner. Tausche davon 1 Zehner in 10 Einer. Nun sind die 402 als 3 Hunderter, 9 Zehner und 12 Einer dargestellt.",
        ["4 H + 0 Z + 2 E", "3 H + 10 Z + 2 E", "3 H + 9 Z + 12 E"],
      ),
      WorkshopStep(
        "Spalte für Spalte abziehen",
        "Einer: 12 − 8 = 4. Zehner: 9 − 7 = 2. Hunderter: 3 − 1 = 2. Das Ergebnis heißt 224.",
        ["E: 4", "Z: 2", "H: 2", "402 − 178 = 224"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Den Abstand zur runden Zahl suchen",
        "Statt schriftlich wegzunehmen kannst du von 178 ergänzen: Bis 200 fehlen 22, bis 400 weitere 200.",
        ["178 + 22 = 200", "200 + 200 = 400"],
      ),
      WorkshopStep(
        "Bis 402 vervollständigen",
        "Nimm noch 2 dazu. Die gesamte Ergänzung beträgt 22 + 200 + 2 = 224.",
        ["400 + 2 = 402", "22 + 200 + 2 = 224"],
      ),
    ],
    mistake: "Beim Entbündeln ändert sich die Darstellung, nicht der Gesamtwert. Notiere die neuen Stellenwerte und ziehe dann unten von oben ab.",
    challenge: "Wie viel ist 503 − 278?",
    answers: ["225", "zweihundertfünfundzwanzig"],
    answerExplanation: "503 lässt sich als 4 Hunderter, 9 Zehner und 13 Einer darstellen. 13 − 8 = 5, 9 − 7 = 2 und 4 − 2 = 2. Das ergibt 225.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["375"],
        message: "In der Einerstelle darfst du nicht 8 − 3 rechnen. Tausche zuerst so um, dass oben genügend Einer stehen.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-continuity-brueche-vorbereitung",
    model: WorkshopFractionModel(
      id: "pizza-viertel",
      title: "Eine Pizza, gleich große Stücke",
      instruction: "Markiere drei von vier Stücken. Halbiere jedes Stück: Was bleibt gleich? Was ändert sich?",
      numerator: 3,
      denominator: 4,
      divisions: [4, 6, 8],
    ),
    grade: 3,
    subject: "Mathematik",
    unit: "Brüche Vorbereitung",
    title: "Teile eines Ganzen beschreiben",
    goal: "Du schreibst einen Bruch zu gleich großen Teilen.",
    steps: [
      WorkshopStep(
        "Das Ganze gleichmäßig teilen",
        "Eine runde Pizza wird in 4 gleich große Stücke geteilt. Alle vier Stücke zusammen bilden eine ganze Pizza.",
        ["Ein Ganzes", "4 gleich große Teile"],
      ),
      WorkshopStep(
        "Die ausgewählten Teile zählen",
        "3 der 4 Stücke liegen auf deinem Teller. Du hast 3 von insgesamt 4 gleich großen Teilen.",
        ["Ausgewählt: 3", "Insgesamt: 4"],
      ),
      WorkshopStep(
        "Den Bruch aufschreiben",
        "Schreibe 3/4 und lies drei Viertel. Unten steht die Anzahl der gleich großen Teile des Ganzen. Oben steht, wie viele davon gemeint sind.",
        ["3/4", "Oben: 3 ausgewählt", "Unten: 4 Teile im Ganzen"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Einen Papierstreifen verwenden",
        "Teile einen Papierstreifen in vier gleich lange Abschnitte. Jeder Abschnitt ist ein Viertel des ganzen Streifens.",
        ["Streifen: 4 gleich große Abschnitte"],
      ),
      WorkshopStep(
        "Drei Abschnitte markieren",
        "Markiere drei davon. Auch diese Darstellung zeigt 3/4, obwohl das Ganze keine runde Pizza ist.",
        ["3 markiert von 4", "3/4"],
      ),
    ],
    mistake: "Die Teile müssen gleich groß sein. Unten zählt die ganze Einteilung, oben nur die ausgewählten Teile.",
    challenge: "Ein Streifen ist in 6 gleich große Teile geteilt. 4 sind gefärbt. Schreibe den Bruch mit 6 als unterer Zahl.",
    answers: ["4/6", "4 / 6", "vier Sechstel"],
    answerExplanation: "Von 6 gleich großen Teilen sind 4 gefärbt. Mit der verlangten unteren Zahl 6 heißt der Bruch 4/6.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["6/4", "6 / 4"],
        message: "Unten soll die Einteilung des Ganzen stehen: 6 Teile. Oben stehen die 4 gefärbten Teile.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-continuity-geld100",
    grade: 3,
    subject: "Mathematik",
    unit: "Geld bis 100 Euro",
    title: "Euro und Cent genau verrechnen",
    goal: "Du addierst Preise mit Cent und berechnest das Rückgeld.",
    steps: [
      WorkshopStep(
        "Preise nach Euro und Cent ordnen",
        "Ein Buch kostet 7,80 Euro und ein Heft 2,45 Euro. Die Euro ergeben 9 Euro; die Cent ergeben 80 + 45 = 125 Cent.",
        ["7 Euro + 2 Euro = 9 Euro", "80 Cent + 45 Cent = 125 Cent"],
      ),
      WorkshopStep(
        "100 Cent umtauschen",
        "125 Cent sind 1 Euro und 25 Cent. Mit den 9 Euro zusammen kostet der Einkauf 10,25 Euro.",
        ["125 Cent = 1 Euro 25 Cent", "Gesamtpreis: 10,25 Euro"],
      ),
      WorkshopStep(
        "Das Rückgeld finden",
        "Du bezahlst mit 20 Euro. 20,00 − 10,25 = 9,75. Du bekommst 9,75 Euro zurück.",
        ["20,00 − 10,25 = 9,75", "Rückgeld: 9,75 Euro"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Vom Preis bis zum nächsten Euro ergänzen",
        "Beginne beim Gesamtpreis 10,25 Euro. Bis zu 11 Euro fehlen 75 Cent.",
        ["10,25 + 0,75 = 11,00"],
      ),
      WorkshopStep(
        "Bis zum gegebenen Betrag ergänzen",
        "Von 11 bis 20 Euro fehlen 9 Euro. Zusammen sind das 9 Euro und 75 Cent Rückgeld.",
        ["11 + 9 = 20", "9 Euro + 75 Cent = 9,75 Euro"],
      ),
    ],
    mistake: "100 Cent ergeben 1 Euro. Halte Euro und Cent auseinander und prüfe: Preis plus Rückgeld muss den bezahlten Betrag ergeben.",
    challenge: "Ein Einkauf kostet 6,70 Euro und 3,85 Euro. Du gibst 20 Euro. Wie viel Rückgeld bekommst du?",
    answers: ["9,45", "9.45", "9,45 Euro", "9.45 Euro", "9,45 €", "9.45 €", "9 Euro 45 Cent"],
    answerExplanation: "6,70 + 3,85 = 10,55 Euro. 20,00 − 10,55 = 9,45 Euro. Die Probe: 10,55 + 9,45 = 20,00.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["10,55", "10.55", "10,55 Euro"],
        message: "10,55 Euro ist der Gesamtpreis. Ergänze von diesem Preis bis zu den gegebenen 20 Euro.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-continuity-massen",
    grade: 3,
    subject: "Mathematik",
    unit: "Massen Kilogramm und Gramm",
    title: "Kilogramm und Gramm verbinden",
    goal: "Du rechnest Massen mit gleichen Einheiten zusammen.",
    steps: [
      WorkshopStep(
        "Die Einheiten umrechnen",
        "Ein Paket wiegt 1 kg 250 g, ein zweites 750 g. 1 kg sind 1000 g. Das erste Paket wiegt deshalb 1250 g.",
        ["1 kg = 1000 g", "1 kg 250 g = 1250 g"],
      ),
      WorkshopStep(
        "Die Gramm addieren",
        "Beide Werte stehen nun in Gramm: 1250 g + 750 g = 2000 g.",
        ["1250 g + 750 g = 2000 g"],
      ),
      WorkshopStep(
        "Wieder Kilogramm lesen",
        "2000 g entsprechen 2 kg. Zusammen wiegen die Pakete 2 kg.",
        ["2000 g = 2 kg"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Die Grammteile passend bündeln",
        "Betrachte zuerst nur die 250 g und die 750 g. Zusammen ergeben sie genau 1000 g, also 1 kg.",
        ["250 g + 750 g = 1000 g", "Das ist 1 kg"],
      ),
      WorkshopStep(
        "Die Kilogramm zusammenzählen",
        "Zu diesem neuen Kilogramm kommt das bereits vorhandene 1 kg. Zusammen sind es 2 kg.",
        ["1 kg + 1 kg = 2 kg"],
      ),
    ],
    mistake: "Addiere nur Zahlen mit derselben Einheit. Ein Kilogramm zählt als 1000 Gramm, nicht als 100 Gramm.",
    challenge: "Ein Paket wiegt 2 kg 300 g, ein weiteres 850 g. Wie viele Gramm wiegen beide zusammen?",
    answers: ["3150", "3 150", "3150 g", "3 150 g", "3150 Gramm"],
    answerExplanation: "2 kg 300 g sind 2300 g. Mit 850 g dazu sind es 2300 + 850 = 3150 g.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["1150", "1150 g", "1150 Gramm"],
        message: "300 g + 850 g sind 1150 g. Die zusätzlichen 2 kg, also 2000 g, gehören ebenfalls zum Gesamtgewicht.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-continuity-umfang",
    grade: 3,
    subject: "Mathematik",
    unit: "Umfang",
    title: "Einmal um das Rechteck",
    goal: "Du bestimmst die Länge des ganzen Randes.",
    steps: [
      WorkshopStep(
        "Alle Seiten kennen",
        "Ein Rechteck ist 6 cm lang und 4 cm breit. Die gegenüberliegenden Seiten sind gleich lang.",
        ["Oben und unten: je 6 cm", "Links und rechts: je 4 cm"],
      ),
      WorkshopStep(
        "Einmal rundherum gehen",
        "Beginne an einer Ecke und gehe den ganzen Rand entlang. Du gehst 6 cm, 4 cm, 6 cm und 4 cm.",
        ["6 + 4 + 6 + 4"],
      ),
      WorkshopStep(
        "Die Randlänge addieren",
        "Alle vier Seiten ergeben zusammen 20 cm. Diese gesamte Randlänge heißt Umfang.",
        ["6 + 4 + 6 + 4 = 20", "Umfang: 20 cm"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Eine Länge und eine Breite verbinden",
        "Eine lange und eine kurze Seite ergeben 6 + 4 = 10 cm.",
        ["6 cm + 4 cm = 10 cm"],
      ),
      WorkshopStep(
        "Das Seitenpaar verdoppeln",
        "Dieses Paar kommt zweimal vor. Rechne 2 × 10 cm = 20 cm.",
        ["2 × (6 + 4) = 20", "Umfang: 20 cm"],
      ),
    ],
    mistake: "Der Umfang ist der ganze Rand. Rechne alle Seitenlängen zusammen; Länge mal Breite beantwortet eine andere Frage.",
    challenge: "Ein Rechteck ist 8 cm lang und 5 cm breit. Wie viele Zentimeter beträgt sein Umfang?",
    answers: ["26", "26 cm", "26 Zentimeter", "sechsundzwanzig"],
    answerExplanation: "8 + 5 + 8 + 5 = 26. Auch 2 × (8 + 5) ergibt 26 cm.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["40", "40 cm"],
        message: "8 × 5 ergibt den Flächeninhalt in Quadratzentimetern. Für den Umfang addierst du die vier Randseiten.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-continuity-vergleichen",
    grade: 4,
    subject: "Mathematik",
    unit: "Vergleichen",
    title: "Die erste verschiedene Stelle entscheidet",
    goal: "Du vergleichst große Zahlen nach ihrem Stellenwert.",
    steps: [
      WorkshopStep(
        "Gleiche Stellen untereinander setzen",
        "Vergleiche 58 240 und 57 980. Beide Zahlen haben fünf Ziffern. Beginne bei den Zehntausendern: Beide haben dort eine 5.",
        ["58 240", "57 980", "Zehntausender: gleich"],
      ),
      WorkshopStep(
        "Die erste verschiedene Stelle finden",
        "Bei den Tausendern stehen 8 und 7. Acht Tausender sind mehr als sieben Tausender. Damit steht die größere Zahl schon fest.",
        ["Tausender: 8 > 7"],
      ),
      WorkshopStep(
        "Das Zeichen einsetzen",
        "58 240 ist größer als 57 980. Die kleineren Stellen rechts können den Unterschied bei den Tausendern nicht aufheben.",
        ["58 240 > 57 980"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Eine passende Grenze wählen",
        "Nimm 58 000 als Vergleichsmarke. 58 240 liegt darüber; 57 980 liegt darunter.",
        ["57 980 < 58 000", "58 240 > 58 000"],
      ),
      WorkshopStep(
        "Die Reihenfolge daraus lesen",
        "Auf der Zahlengeraden liegt zuerst 57 980, dann 58 000 und danach 58 240. Also ist 58 240 die größere Zahl.",
        ["57 980 < 58 000 < 58 240"],
      ),
    ],
    mistake: "Vergleiche von der größten Stelle aus. Sobald zwei Ziffern verschieden sind, entscheidet deren Stellenwert.",
    challenge: "Welches Zeichen fehlt: 64 230 __ 64 032? Schreibe <, > oder =.",
    answers: [">", "größer als", "groesser als"],
    answerExplanation: "Zehntausender und Tausender sind gleich. Bei den Hundertern steht 2 gegenüber 0. Deshalb gilt 64 230 > 64 032.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["<", "kleiner als"],
        message: "Beginne links. Nach den gleichen Ziffern 6 und 4 ist die Hunderterstelle entscheidend: 2 Hunderter sind mehr als 0.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-continuity-million",
    grade: 4,
    subject: "Mathematik",
    unit: "Zahlenraum bis 1 Million",
    title: "Stellenwerte mit Platzhaltern",
    goal: "Du setzt eine große Zahl aus ihren Stellenwerten zusammen.",
    steps: [
      WorkshopStep(
        "Die Stellen benennen",
        "Die Zahl 407 025 hat 4 Hunderttausender, 0 Zehntausender, 7 Tausender, 0 Hunderter, 2 Zehner und 5 Einer.",
        ["HT: 4 | ZT: 0 | T: 7", "H: 0 | Z: 2 | E: 5"],
      ),
      WorkshopStep(
        "Die Werte zerlegen",
        "Schreibe 400 000 + 7 000 + 20 + 5. Jede Ziffer trägt den Wert ihrer Stelle.",
        ["407 025 = 400 000 + 7 000 + 20 + 5"],
      ),
      WorkshopStep(
        "Die Nullen erhalten",
        "Die Nullen halten die unbesetzten Stellen frei. Ohne sie würde etwa die 7 an einer anderen Stelle stehen und einen anderen Wert bekommen.",
        ["Zehntausender: 0", "Hunderter: 0", "Zahl: 407 025"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Tausendergruppen bilden",
        "Lies 407 025 als 407 Tausender und 25 Einer. 407 Tausender sind 407 000.",
        ["407 × 1000 = 407 000"],
      ),
      WorkshopStep(
        "Die Restgruppe ergänzen",
        "Nimm die 25 dazu: 407 000 + 25 = 407 025. Die letzte Dreiergruppe schreibst du als 025, damit die Stellen erhalten bleiben.",
        ["407 | 025", "407 000 + 25 = 407 025"],
      ),
    ],
    mistake: "Schreibe jede Stelle in der richtigen Reihenfolge. Nicht besetzte Stellen brauchen innerhalb der Zahl eine Null.",
    challenge: "Welche Zahl besteht aus 6 Hunderttausendern, 3 Tausendern, 4 Zehnern und 2 Einern?",
    answers: ["603042", "603 042", "603.042"],
    answerExplanation: "600 000 + 3 000 + 40 + 2 = 603 042. Zehntausender und Hunderter sind unbesetzt und stehen deshalb als 0 in der Zahl.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["630042", "630 042", "630.042"],
        message: "In 630 042 zählt die 3 als drei Zehntausender. Gefragt sind drei Tausender; die Zehntausenderstelle bleibt 0.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-continuity-plus10000",
    model: WorkshopStepSumModel(
      id: "rechenkarten-g4-continuity-plus10000", title: "Rechnen mit Zwischenstopps",
      instruction: "Zerlege die zweite Zahl. Beginne mit dem größten Stellenwert und setze die Rechenkarten nacheinander ein.",
      start: 3687, change: 2546, moves: [2000, 500, 40, 6],
    ),
    grade: 4,
    subject: "Mathematik",
    unit: "Plus bis 10000",
    title: "Mehrere Stellenübergänge addieren",
    goal: "Du addierst vierstellige Zahlen mit erhaltenen Überträgen.",
    steps: [
      WorkshopStep(
        "Den zweiten Summanden zerlegen",
        "Bei 3 687 + 2 546 zerlegst du 2 546 in 2 000, 500, 40 und 6.",
        ["2 546 = 2 000 + 500 + 40 + 6"],
      ),
      WorkshopStep(
        "Tausender und Hunderter addieren",
        "Rechne 3 687 + 2 000 = 5 687. Danach ergeben 500 dazu die Zahl 6 187.",
        ["3 687 + 2 000 = 5 687", "5 687 + 500 = 6 187"],
      ),
      WorkshopStep(
        "Zehner und Einer ergänzen",
        "Mit 40 dazu kommst du auf 6 227, mit weiteren 6 auf 6 233.",
        ["6 187 + 40 = 6 227", "6 227 + 6 = 6 233"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Schriftlich bei den Einern beginnen",
        "Schreibe gleiche Stellen untereinander. 7 + 6 = 13: notiere 3 Einer und übertrage 1 Zehner. Dann 8 + 4 + 1 = 13 Zehner: notiere 3 Zehner und übertrage 1 Hunderter.",
        ["Einer: 13 → 3, Übertrag 1 Z", "Zehner: 13 → 3, Übertrag 1 H"],
      ),
      WorkshopStep(
        "Die höheren Stellen abschließen",
        "Bei den Hundertern rechnest du 6 + 5 + 1 = 12: notiere 2 und übertrage 1 Tausender. Bei den Tausendern ergibt 3 + 2 + 1 die 6. Das Ergebnis ist 6 233.",
        ["Hunderter: 12 → 2, Übertrag 1 T", "Tausender: 6", "Ergebnis: 6 233"],
      ),
    ],
    mistake: "Ein Übertrag gehört immer zur nächsthöheren Stelle. Notiere ihn, damit kein Zehner, Hunderter oder Tausender verloren geht.",
    challenge: "Wie viel ist 4 758 + 1 867?",
    answers: ["6625", "6 625", "6.625"],
    answerExplanation: "Einer: 8 + 7 = 15. Zehner: 5 + 6 + 1 = 12. Hunderter: 7 + 8 + 1 = 16. Tausender: 4 + 1 + 1 = 6. Das ergibt 6 625.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["5515", "5 515", "5.515"],
        message: "Schon 8 + 7 erzeugt einen zusätzlichen Zehner. Dieser muss in der Zehnerspalte mitgerechnet werden; ebenso die weiteren Überträge.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-continuity-minus10000",
    model: WorkshopStepSumModel(
      id: "rechenkarten-g4-continuity-minus10000", title: "Rechnen mit Zwischenstopps",
      instruction: "Zerlege die zweite Zahl. Beginne mit dem größten Stellenwert und setze die Rechenkarten nacheinander ein.",
      start: 6004, change: -2786, moves: [-2000, -700, -80, -6],
    ),
    grade: 4,
    subject: "Mathematik",
    unit: "Minus bis 10000",
    title: "Über mehrere Stellen zurückrechnen",
    goal: "Du löst eine große Subtraktion mit klaren Zwischenergebnissen.",
    steps: [
      WorkshopStep(
        "Die abzuziehende Zahl zerlegen",
        "Bei 6 004 − 2 786 zerlegst du 2 786 in 2 000, 700, 80 und 6.",
        ["2 786 = 2 000 + 700 + 80 + 6"],
      ),
      WorkshopStep(
        "Die großen Teile abziehen",
        "Ziehe zuerst 2 000 ab: 6 004 − 2 000 = 4 004. Danach ziehst du 700 ab und erhältst 3 304.",
        ["6 004 − 2 000 = 4 004", "4 004 − 700 = 3 304"],
      ),
      WorkshopStep(
        "Die kleinen Teile abziehen",
        "Nun 80 weniger: 3 224. Dann noch 6 weniger: 3 218. Das ist der gesuchte Unterschied.",
        ["3 304 − 80 = 3 224", "3 224 − 6 = 3 218"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Von unten zu runden Zahlen ergänzen",
        "Von 2 786 bis 2 800 fehlen 14. Bis 3 000 fehlen weitere 200.",
        ["2 786 + 14 = 2 800", "2 800 + 200 = 3 000"],
      ),
      WorkshopStep(
        "Bis zur oberen Zahl ergänzen",
        "Von 3 000 bis 6 000 fehlen 3 000 und bis 6 004 noch 4. Addiere alle Ergänzungen: 14 + 200 + 3 000 + 4 = 3 218.",
        ["3 000 + 3 000 + 4 = 6 004", "Abstand: 3 218"],
      ),
    ],
    mistake: "Notiere jede Zwischenzahl vollständig. Mit der Probe Ergebnis plus abgezogene Zahl muss wieder die Startzahl entstehen.",
    challenge: "Wie viel ist 7 003 − 4 587?",
    answers: ["2416", "2 416", "2.416"],
    answerExplanation: "Von 4 587 bis 4 600 fehlen 13, bis 5 000 weitere 400, bis 7 000 weitere 2 000 und bis 7 003 noch 3. Zusammen: 2 416.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["2415", "2 415", "2.415"],
        message: "Prüfe mit Plus: 4 587 + 2 415 ergibt 7 002. Die Zielzahl ist aber 7 003; ein Einer fehlt noch.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-continuity-schriftlich-mal",
    grade: 4,
    subject: "Mathematik",
    unit: "Schriftliche Multiplikation",
    title: "Stellenweise multiplizieren",
    goal: "Du multiplizierst eine mehrstellige Zahl mit einer einstelligen Zahl.",
    steps: [
      WorkshopStep(
        "Bei den Einern beginnen",
        "Rechne 243 × 6. Zuerst die Einer: 3 × 6 = 18. Schreibe 8 in die Einerstelle und merke 1 Zehner als Übertrag.",
        ["3 × 6 = 18", "Einer: 8", "Übertrag: 1 Z"],
      ),
      WorkshopStep(
        "Die Zehner mit Übertrag rechnen",
        "4 Zehner mal 6 sind 24 Zehner. Mit dem gemerkten Zehner sind es 25 Zehner. Schreibe 5 Zehner und merke 2 Hunderter.",
        ["4 × 6 + 1 = 25", "Zehner: 5", "Übertrag: 2 H"],
      ),
      WorkshopStep(
        "Die Hunderter abschließen",
        "2 Hunderter mal 6 sind 12 Hunderter. Mit den 2 übertragenen sind es 14 Hunderter. Das ganze Ergebnis heißt 1 458.",
        ["2 × 6 + 2 = 14", "243 × 6 = 1 458"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Die Zahl zerlegen",
        "243 besteht aus 200, 40 und 3. Multipliziere jeden Teil mit 6: 1 200, 240 und 18.",
        ["200 × 6 = 1 200", "40 × 6 = 240", "3 × 6 = 18"],
      ),
      WorkshopStep(
        "Die Teilprodukte addieren",
        "Addiere die drei Ergebnisse: 1 200 + 240 + 18 = 1 458.",
        ["1 200 + 240 + 18 = 1 458"],
      ),
    ],
    mistake: "Der Übertrag kommt nach dem Multiplizieren der nächsten Stelle dazu. Er wird nicht vergessen und nicht noch einmal mitmultipliziert.",
    challenge: "Wie viel ist 326 × 4?",
    answers: ["1304", "1 304", "1.304"],
    answerExplanation: "6 × 4 = 24: 4 Einer, Übertrag 2 Zehner. 2 × 4 + 2 = 10: 0 Zehner, Übertrag 1 Hunderter. 3 × 4 + 1 = 13. Ergebnis: 1 304.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["1284", "1 284", "1.284"],
        message: "Aus 6 × 4 = 24 bleiben 2 Zehner als Übertrag. Rechne sie bei 2 × 4 noch dazu.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-continuity-schriftlich-geteilt",
    grade: 4,
    subject: "Mathematik",
    unit: "Schriftliche Division",
    title: "Stellenweise gerecht verteilen",
    goal: "Du dividierst eine dreistellige Zahl ohne Rest.",
    steps: [
      WorkshopStep(
        "Die Hunderter verteilen",
        "Rechne 864 : 4. Acht Hunderter verteilt auf vier Gruppen ergeben je 2 Hunderter. Die Probe 2 × 4 = 8 lässt hier keinen Rest.",
        ["8 H : 4 = 2 H", "8 − 8 = 0"],
      ),
      WorkshopStep(
        "Die Zehner verteilen",
        "Die 6 Zehner ergeben je 1 Zehner pro Gruppe. Vier Zehner sind verteilt, 2 Zehner bleiben übrig.",
        ["6 Z : 4: je 1 Z", "6 − 4 = 2 Z Rest"],
      ),
      WorkshopStep(
        "Den Rest in Einer tauschen",
        "Die 2 Zehner sind 20 Einer. Zusammen mit den 4 Einern sind es 24. 24 : 4 = 6. Jede Gruppe erhält 216; der Rest ist 0.",
        ["20 E + 4 E = 24 E", "24 : 4 = 6", "864 : 4 = 216"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Passende Teilmengen wählen",
        "Zerlege 864 in 800 und 64. Beide Teile lassen sich ohne Rest durch 4 teilen.",
        ["864 = 800 + 64"],
      ),
      WorkshopStep(
        "Die Teilergebnisse verbinden",
        "800 : 4 = 200 und 64 : 4 = 16. Addiere 200 + 16 = 216. Die Probe 216 × 4 ergibt 864.",
        ["800 : 4 = 200", "64 : 4 = 16", "200 + 16 = 216"],
      ),
    ],
    mistake: "Ein Rest aus einer Stelle wird in Einheiten der nächsten Stelle umgetauscht. Schreibe jede Ergebnisstelle auf, auch wenn dort eine Null steht.",
    challenge: "Wie viel ist 936 : 3?",
    answers: ["312", "dreihundertzwölf"],
    answerExplanation: "9 Hunderter : 3 = 3 Hunderter, 3 Zehner : 3 = 1 Zehner und 6 Einer : 3 = 2 Einer. Das ergibt 312.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["302"],
        message: "Die 3 Zehner werden auf 3 Gruppen verteilt. Jede Gruppe bekommt 1 Zehner. Die Zehnerstelle ist deshalb 1.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-continuity-brueche-erweitern",
    model: WorkshopFractionModel(
      id: "drittel-in-sechstel",
      title: "Aus Dritteln werden Sechstel",
      instruction: "Markiere zwei Drittel. Wie viele Sechstel bedecken dieselbe Fläche? Halbiere jedes Stück und prüfe deine Vermutung.",
      numerator: 2,
      denominator: 3,
      divisions: [3, 6],
    ),
    grade: 4,
    subject: "Mathematik",
    unit: "Brüche erweitern",
    title: "Mehr Teile, gleicher Anteil",
    goal: "Du erweiterst Zähler und Nenner mit derselben Zahl.",
    steps: [
      WorkshopStep(
        "Den Ausgangsbruch verstehen",
        "2/3 bedeutet: Von drei gleich großen Teilen eines Ganzen sind zwei ausgewählt.",
        ["2/3", "2 ausgewählt von 3"],
      ),
      WorkshopStep(
        "Zähler und Nenner multiplizieren",
        "Erweitere mit 2: Multipliziere die obere Zahl 2 und die untere Zahl 3 jeweils mit 2. So entstehen oben 4 und unten 6.",
        ["Zähler: 2 × 2 = 4", "Nenner: 3 × 2 = 6"],
      ),
      WorkshopStep(
        "Den gleichen Anteil erklären",
        "Aus 2/3 wird 4/6. Jeder ursprüngliche Teil wurde in zwei gleich große Teile zerlegt. Das Ganze und der ausgewählte Anteil bleiben gleich groß.",
        ["2/3 = 4/6", "Doppelt so viele, halb so große Teile"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Ein Rechteck in Drittel teilen",
        "Stell dir ein Rechteck mit drei gleich breiten Spalten vor. Zwei Spalten sind gefärbt.",
        ["3 Spalten", "2 gefärbt"],
      ),
      WorkshopStep(
        "Eine zusätzliche Teilung zeichnen",
        "Ziehe durch die Mitte eine waagrechte Linie. Jetzt gibt es sechs gleich große Felder, davon vier gefärbte. Die Farbe bedeckt weiterhin genau dieselbe Fläche.",
        ["6 Felder", "4 gefärbt", "Gleicher Anteil"],
      ),
    ],
    mistake: "Erweitern heißt mit derselben positiven ganzen Zahl oben und unten multiplizieren. Eine Zahl dazuzählen würde den Anteil meist verändern.",
    challenge: "Erweitere 3/4 mit 3. Welcher Bruch entsteht? Schreibe ihn mit 12 als unterer Zahl.",
    answers: ["9/12", "9 / 12", "neun Zwölftel", "neun zwoelftel"],
    answerExplanation: "3 × 3 = 9 und 4 × 3 = 12. Deshalb gilt 3/4 = 9/12.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["6/7", "6 / 7"],
        message: "6/7 entsteht durch jeweils 3 dazuzählen. Beim Erweitern mit 3 wird oben und unten mit 3 multipliziert.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-continuity-zeit-dauer",
    grade: 4,
    subject: "Mathematik",
    unit: "Zeit Minuten und Stunden",
    title: "Eine Zeitspanne berechnen",
    goal: "Du berechnest eine Dauer über volle Stunden hinweg.",
    steps: [
      WorkshopStep(
        "Bis zur nächsten vollen Stunde",
        "Eine Fahrt beginnt um 8:45 und endet am selben Tag um 10:20. Von 8:45 bis 9:00 vergehen 15 Minuten.",
        ["8:45 → 9:00", "15 Minuten"],
      ),
      WorkshopStep(
        "Die übrigen Abschnitte zählen",
        "Von 9:00 bis 10:00 vergeht 1 Stunde, also 60 Minuten. Von 10:00 bis 10:20 kommen 20 Minuten dazu.",
        ["9:00 → 10:00: 60 Minuten", "10:00 → 10:20: 20 Minuten"],
      ),
      WorkshopStep(
        "Die Dauer zusammenfassen",
        "15 + 60 + 20 = 95 Minuten. Das sind 1 Stunde und 35 Minuten.",
        ["Dauer: 95 Minuten", "95 = 60 + 35", "1 Stunde 35 Minuten"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Beide Uhrzeiten in Minuten umrechnen",
        "Zähle die Minuten seit Mitternacht: 8 × 60 + 45 = 525 und 10 × 60 + 20 = 620.",
        ["8:45: 525 Minuten", "10:20: 620 Minuten"],
      ),
      WorkshopStep(
        "Die Differenz bilden",
        "Ziehe 525 von 620 ab. Der Abstand beträgt 95 Minuten, also dieselbe Fahrtdauer.",
        ["620 − 525 = 95 Minuten"],
      ),
    ],
    mistake: "Eine Stunde hat 60 Minuten. Uhrzeiten und Dezimalzahlen funktionieren deshalb nicht mit derselben Stellenaufteilung.",
    challenge: "Ein Ausflug beginnt um 14:20 und endet am selben Tag um 16:05. Wie viele Minuten dauert er?",
    answers: ["105", "105 Minuten", "105 min", "einhundertfünf", "hundertfünf"],
    answerExplanation: "Bis 15:00 vergehen 40 Minuten, bis 16:00 weitere 60 und dann noch 5. Zusammen sind das 105 Minuten.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["145", "145 Minuten", "145 min"],
        message: "1 Stunde und 45 Minuten sind nicht 145 Minuten. Die Stunde zählt 60 Minuten: 60 + 45 = 105.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-continuity-hohlmasse",
    grade: 4,
    subject: "Mathematik",
    unit: "Hohlmaße Liter und Milliliter",
    title: "Flüssigkeitsmengen zusammenrechnen",
    goal: "Du rechnest Liter und Milliliter in derselben Einheit.",
    steps: [
      WorkshopStep(
        "In Milliliter umrechnen",
        "In einem Gefäß sind 2 l 350 ml. Du gießt 750 ml dazu. 1 l sind 1000 ml; der Anfangswert ist also 2350 ml.",
        ["1 l = 1000 ml", "2 l 350 ml = 2350 ml"],
      ),
      WorkshopStep(
        "Die Mengen addieren",
        "Rechne mit gleichen Einheiten: 2350 ml + 750 ml = 3100 ml.",
        ["2350 + 750 = 3100 ml"],
      ),
      WorkshopStep(
        "Wieder Liter und Milliliter nennen",
        "3100 ml sind 3 l und 100 ml. Beide Schreibweisen bezeichnen dieselbe Flüssigkeitsmenge.",
        ["3100 ml = 3 l 100 ml"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Nur die Milliliterteile verbinden",
        "Addiere zuerst 350 ml + 750 ml = 1100 ml. Das sind 1 l und 100 ml.",
        ["350 + 750 = 1100 ml", "1100 ml = 1 l 100 ml"],
      ),
      WorkshopStep(
        "Die vorhandenen Liter ergänzen",
        "Nimm die ursprünglichen 2 l dazu: 2 l + 1 l 100 ml = 3 l 100 ml.",
        ["2 l + 1 l 100 ml", "3 l 100 ml"],
      ),
    ],
    mistake: "Rechne gleiche Einheiten zusammen. Sobald 1000 ml erreicht sind, kannst du sie als 1 l bündeln.",
    challenge: "Du hast 1 l 600 ml Saft und gießt 850 ml dazu. Wie viele Milliliter sind es zusammen?",
    answers: ["2450", "2 450", "2450 ml", "2 450 ml", "2450 Milliliter"],
    answerExplanation: "1 l 600 ml sind 1600 ml. 1600 + 850 = 2450 ml.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["1450", "1450 ml", "1450 Milliliter"],
        message: "600 ml + 850 ml sind 1450 ml. Der bereits vorhandene Liter gehört ebenfalls dazu und zählt weitere 1000 ml.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-continuity-symmetrieachsen",
    grade: 4,
    subject: "Mathematik",
    unit: "Symmetrieachsen",
    title: "Welche Faltlinien passen genau?",
    goal: "Du untersuchst die Symmetrieachsen eines Rechtecks und eines Quadrats.",
    steps: [
      WorkshopStep(
        "Ein bestimmtes Rechteck betrachten",
        "Stell dir ein Rechteck mit 6 cm Länge und 4 cm Breite vor. Eine Symmetrieachse teilt es so, dass beide Hälften beim Falten genau aufeinanderpassen.",
        ["Rechteck: 6 cm × 4 cm", "Falten: Hälften decken sich"],
      ),
      WorkshopStep(
        "Durch die Mitte falten",
        "Eine senkrechte Linie durch die Mitte passt. Eine waagrechte Linie durch die Mitte passt ebenfalls. Das sind zwei Symmetrieachsen.",
        ["Senkrechte Mittellinie", "Waagrechte Mittellinie", "2 Achsen"],
      ),
      WorkshopStep(
        "Die Diagonale prüfen",
        "Bei diesem Rechteck sind Länge und Breite verschieden. Beim Falten entlang einer Diagonale passen die Ränder nicht vollständig aufeinander. Die Diagonale ist hier keine Symmetrieachse.",
        ["6 cm sind nicht 4 cm", "Diagonale: hier keine Achse"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Passende Ecken suchen",
        "Prüfe die senkrechte Mittellinie ohne Falten: Die obere linke und obere rechte Ecke liegen auf gleicher Höhe und gleich weit von der Linie entfernt. Unten gilt dasselbe.",
        ["Linke Ecke ↔ rechte Ecke", "Gleicher Abstand"],
      ),
      WorkshopStep(
        "Die andere Richtung prüfen",
        "Bei der waagrechten Mittellinie passen obere und untere Ecken zusammen. Auch die Seiten werden jeweils auf passende Seiten gespiegelt.",
        ["Obere Ecke ↔ untere Ecke", "Zweite Achse bestätigt"],
      ),
    ],
    mistake: "Eine Linie durch die Mitte ist nur dann eine Symmetrieachse, wenn alle Teile beim Spiegeln genau passen. Prüfe auch die Ränder.",
    challenge: "Wie viele Symmetrieachsen hat ein Quadrat?",
    answers: ["4", "vier"],
    answerExplanation: "Ein Quadrat hat zwei Mittellinien und zwei Diagonalen als Symmetrieachsen. Zusammen sind das 4.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["2", "zwei"],
        message: "Die beiden Mittellinien stimmen. Beim Quadrat passen wegen der gleich langen Seiten zusätzlich beide Diagonalen.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-continuity-sachaufgaben-drei",
    grade: 4,
    subject: "Mathematik",
    unit: "Sachaufgaben drei Schritte",
    title: "Drei Schritte in der richtigen Reihenfolge",
    goal: "Du planst eine Sachaufgabe mit Mal, Minus und Geteilt.",
    steps: [
      WorkshopStep(
        "Die Gesamtmenge finden",
        "In 3 Schachteln liegen jeweils 24 Sticker. Insgesamt sind das 3 × 24 = 72 Sticker.",
        ["3 Schachteln", "Je 24 Sticker", "Gesamt: 72"],
      ),
      WorkshopStep(
        "Den abgegebenen Teil abziehen",
        "18 Sticker werden weggegeben. Übrig bleiben 72 − 18 = 54 Sticker.",
        ["72 − 18 = 54"],
      ),
      WorkshopStep(
        "Den Rest gleich verteilen",
        "Die übrigen 54 Sticker werden auf 6 Kinder gleich verteilt. 54 : 6 = 9. Jedes Kind bekommt 9 Sticker.",
        ["54 : 6 = 9", "Je Kind: 9"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Die Anteile pro Kind vergleichen",
        "Rechne zuerst gedanklich den Anteil pro Kind vor dem Weggeben: 72 : 6 = 12. Die 18 weggegebenen Sticker entsprechen bei gleicher Verteilung 18 : 6 = 3 je Kind.",
        ["Vorher rechnerisch: 12 je Kind", "Abzug rechnerisch: 3 je Kind"],
      ),
      WorkshopStep(
        "Den Unterschied pro Kind bilden",
        "Ziehe die beiden Anteile voneinander ab: 12 − 3 = 9. Das ist ein anderer Rechenweg für dieselbe Restverteilung.",
        ["12 − 3 = 9", "Je Kind: 9"],
      ),
    ],
    mistake: "Notiere, was jede Zwischenzahl bedeutet. Gesamtmenge, verbleibende Menge und Anteil pro Kind sind unterschiedliche Antworten.",
    challenge: "In 4 Schachteln sind jeweils 18 Sticker. 12 Sticker werden weggegeben. Der Rest wird gleich auf 5 Kinder verteilt. Wie viele Sticker bekommt jedes Kind?",
    answers: ["12", "zwölf", "12 Sticker"],
    answerExplanation: "4 × 18 = 72. Nach dem Weggeben bleiben 72 − 12 = 60. Gleich verteilt: 60 : 5 = 12 Sticker pro Kind.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["60", "sechzig", "60 Sticker"],
        message: "60 Sticker bleiben insgesamt übrig. Teile sie noch gleich auf die 5 Kinder auf.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-continuity-diagramme",
    grade: 4,
    subject: "Mathematik",
    unit: "Diagramme lesen",
    title: "Erst die Zeichenerklärung lesen",
    goal: "Du liest ein Bilddiagramm mit mehreren Einheiten pro Zeichen.",
    steps: [
      WorkshopStep(
        "Die Bedeutung eines Zeichens klären",
        "Ein Schulwegdiagramm verwendet Quadrate. Ein Quadrat steht für 2 Kinder. Beim Bus sind 4 Quadrate, beim Fußweg 3 und beim Fahrrad 2.",
        ["1 Quadrat = 2 Kinder", "Bus: 4 | Fußweg: 3 | Fahrrad: 2"],
      ),
      WorkshopStep(
        "Die Zeichen in Kinder umrechnen",
        "Bus: 4 × 2 = 8 Kinder. Fußweg: 3 × 2 = 6. Fahrrad: 2 × 2 = 4.",
        ["Bus: 8 Kinder", "Fußweg: 6 Kinder", "Fahrrad: 4 Kinder"],
      ),
      WorkshopStep(
        "Einen Unterschied bestimmen",
        "Wie viele Kinder fahren mehr mit dem Bus, als zu Fuß gehen? Rechne 8 − 6 = 2 Kinder.",
        ["8 − 6 = 2", "2 Kinder mehr"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Erst die Zeichen vergleichen",
        "Beim Bus steht genau ein Quadrat mehr als beim Fußweg: 4 − 3 = 1.",
        ["4 Quadrate − 3 Quadrate = 1 Quadrat"],
      ),
      WorkshopStep(
        "Den Zeichenunterschied umrechnen",
        "Ein Quadrat bedeutet 2 Kinder. Deshalb entspricht der Unterschied von einem Quadrat genau 2 Kindern.",
        ["1 × 2 = 2 Kinder"],
      ),
    ],
    mistake: "Ein Zeichen kann für mehr als eine Person stehen. Rechne mit der Zeichenerklärung um und nenne die gesuchte Einheit.",
    challenge: "In einem Diagramm bedeutet 1 Quadrat genau 3 Kinder. Beim Schwimmen stehen 4 Quadrate, beim Tanzen 2. Wie viele Kinder sind beim Schwimmen mehr?",
    answers: ["6", "sechs", "6 Kinder"],
    answerExplanation: "Schwimmen: 4 × 3 = 12 Kinder. Tanzen: 2 × 3 = 6. Der Unterschied ist 12 − 6 = 6 Kinder.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["2", "zwei", "2 Kinder"],
        message: "Der Unterschied beträgt 2 Quadrate. Jedes Quadrat steht für 3 Kinder; rechne noch 2 × 3.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-continuity-mittelwert",
    grade: 4,
    subject: "Mathematik",
    unit: "Mittelwert",
    title: "Eine gleichmäßige Verteilung finden",
    goal: "Du berechnest den Mittelwert mehrerer Anzahlen.",
    steps: [
      WorkshopStep(
        "Die Werte zusammentragen",
        "In drei Schachteln liegen 6, 8 und 10 Murmeln. Der Mittelwert beschreibt, wie viele in jeder Schachtel wären, wenn du alle gleich verteilst.",
        ["Schachteln: 6, 8, 10", "Gesucht: gleiche Anzahl"],
      ),
      WorkshopStep(
        "Alle Werte addieren",
        "Zähle alle Murmeln zusammen: 6 + 8 + 10 = 24.",
        ["Summe: 24"],
      ),
      WorkshopStep(
        "Durch die Anzahl der Werte teilen",
        "Es gibt 3 Schachteln. 24 : 3 = 8. Der Mittelwert der drei Anzahlen ist 8.",
        ["Anzahl der Werte: 3", "24 : 3 = 8", "Mittelwert: 8"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Vom vollen zum leeren Gefäß umverteilen",
        "Nimm 2 Murmeln aus der Schachtel mit 10 und lege sie in die Schachtel mit 6. Die mittlere Schachtel bleibt bei 8.",
        ["6 + 2 = 8", "10 − 2 = 8"],
      ),
      WorkshopStep(
        "Die gleiche Verteilung ablesen",
        "Nun liegen in allen drei Schachteln 8 Murmeln. Die Gesamtzahl 24 ist gleich geblieben. Die ausgeglichene Anzahl ist der Mittelwert.",
        ["8, 8, 8", "Mittelwert: 8"],
      ),
    ],
    mistake: "Addiere alle Werte und teile durch deren Anzahl. Der Mittelwert ist nicht automatisch der mittlere Wert einer sortierten Liste.",
    challenge: "Wie groß ist der Mittelwert der drei Zahlen 4, 8 und 9?",
    answers: ["7", "sieben"],
    answerExplanation: "4 + 8 + 9 = 21. Es sind drei Zahlen: 21 : 3 = 7. Der Mittelwert ist 7.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["21", "einundzwanzig"],
        message: "21 ist die Summe. Für den Mittelwert teilst du diese Summe noch durch die Anzahl der Werte: durch 3.",
      ),
    ],
  ),
];

