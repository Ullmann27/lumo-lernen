part of 'learning_workshop_catalog.dart';

// Authored local science and social-learning examples, with source review in
// docs/release/2026-11-30/team-b/SCIENCE_GUIDES.md. No personal child data needed.
const _scienceWorkshopGuides = <WorkshopGuide>[
  WorkshopGuide(
    id: "guide-g1-science-traffic-stop",
    grade: 1,
    subject: "Sachunterricht",
    unit: "Verkehr",
    title: "An der Ampel bewusst warten",
    goal: "Du unterscheidest Warten und Losgehen an einer Fußgängerampel.",
    steps: [
      WorkshopStep(
          "Den Weg unterscheiden",
          "Zeige im Modell den Gehsteig und die Fahrbahn. Auf dem Gehsteig gehen Menschen; auf der Fahrbahn fahren Fahrzeuge.",
          ["Gehsteig: gehen", "Fahrbahn: Fahrzeuge"]),
      WorkshopStep(
          "Das Signal lesen",
          "An der Fußgängerampel bedeutet Rot: nicht auf die Fahrbahn treten. Bleibe auf dem Gehsteig stehen.",
          ["Rot → warten"]),
      WorkshopStep(
          "Aufmerksam bleiben",
          "Auch bei Grün schauen wir auf den Verkehr. Übe den Schulweg gemeinsam mit einem Erwachsenen; ein Lichtsignal ersetzt das Aufpassen nicht.",
          ["Grün + Verkehr beachten"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Mit einer Spielfigur üben",
          "Zeichne Gehsteig und Straße auf Papier. Stelle eine Spielfigur an den Rand und lege eine rote Karte zur Ampel.",
          ["Papierstraße", "rote Karte"]),
      WorkshopStep(
          "Die Entscheidung begründen",
          "Sage: Ich warte, weil die Fußgängerampel rot ist. Die Figur bleibt auf dem Papiergehsteig.",
          ["Ich warte bei Rot."]),
    ],
    mistake: "Achte auf die Fußgängerampel, nicht auf eine Ampel für Autos.",
    challenge: "Die Fußgängerampel ist rot. Was passt: warten oder losgehen?",
    answers: ["warten", "stehen bleiben", "stehenbleiben"],
    answerExplanation:
        "Bei Rot betrittst du die Fahrbahn nicht. Du wartest auf dem Gehsteig.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["losgehen", "gehen"],
          message:
              "Rot bedeutet hier warten. Lass die Figur noch auf dem Gehsteig."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-science-community-turn",
    grade: 1,
    subject: "Sachunterricht",
    unit: "Familie und Gemeinschaft",
    title: "Eine gemeinsame Abmachung einhalten",
    goal:
        "Du erkennst, wie eine vereinbarte Reihenfolge beim Zusammenarbeiten hilft.",
    steps: [
      WorkshopStep(
          "Die Situation verstehen",
          "Nina und Lumo haben im Beispiel nur einen Ball. Beide möchten ihn benutzen. Niemand kann gleichzeitig allein damit spielen.",
          ["Nina", "Lumo", "1 Ball"]),
      WorkshopStep(
          "Eine Abmachung treffen",
          "Sie vereinbaren: Zuerst spielt Nina eine Runde, danach Lumo. Beide hören die Reihenfolge und stimmen ihr zu.",
          ["1 Nina", "2 Lumo"]),
      WorkshopStep(
          "Den Wechsel erkennen",
          "Ninas Runde ist vorbei. Jetzt bekommt Lumo den Ball. Verschiedene Familien und Gruppen können passende Abmachungen gemeinsam finden.",
          ["Ninas Runde fertig → Lumo"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Mit Karten ordnen",
          "Lege eine Karte mit Nina vor eine Karte mit Lumo. Schiebe einen Papierball nach der ersten Runde zur zweiten Karte.",
          ["Nina → Lumo"]),
      WorkshopStep(
          "Die Regel erzählen",
          "Erzähle die Abmachung mit zuerst und danach. Prüfe, ob beide an die Reihe kommen.",
          ["zuerst", "danach"]),
    ],
    mistake:
        "Nutze die Abmachung aus der Geschichte. Es geht nicht darum, wen du lieber magst.",
    challenge:
        "Nina spielt zuerst, danach Lumo. Ninas Runde ist vorbei. Wer ist jetzt dran? Schreibe nur den Namen.",
    answers: ["Lumo"],
    answerExplanation:
        "Nach der vereinbarten Reihenfolge kommt Lumo nach Nina an die Reihe.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Nina"],
          message: "Nina hatte ihre Runde schon. Schau auf den zweiten Platz."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-science-day-sequence",
    grade: 1,
    subject: "Sachunterricht",
    unit: "Zeit und Kalender",
    title: "Einen Tag in Abschnitte gliedern",
    goal: "Du ordnest Morgen, Mittag und Abend in der richtigen Reihenfolge.",
    steps: [
      WorkshopStep(
          "Den Morgen erkennen",
          "Im Beispiel beginnt Lumos Tag mit Aufstehen und Frühstücken. Diesen Tagesabschnitt nennen wir Morgen.",
          ["Morgen: Tagesbeginn"]),
      WorkshopStep(
          "Den Mittag einordnen",
          "Der Mittag liegt später als der Morgen. Eine Uhr hilft, die Zeit zu bestimmen; die Sonne ist nicht jeden Tag gleich gut sichtbar.",
          ["Morgen → Mittag"]),
      WorkshopStep(
          "Den Abend ergänzen",
          "Nach dem Nachmittag folgt der Abend. Auf den Abend und die Nacht folgt der nächste Morgen.",
          ["Morgen", "Mittag", "Nachmittag", "Abend"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Wortkarten legen",
          "Schreibe Morgen, Mittag und Abend auf drei Zettel. Lege sie von früh nach spät.",
          ["Morgen → Mittag → Abend"]),
      WorkshopStep(
          "Eine Beispielgeschichte erzählen",
          "Erfinde einen kurzen Tag mit diesen drei Wörtern für Tagesabschnitte. Deine Familie muss keinen bestimmten Tagesablauf haben.",
          ["Am Morgen …", "Am Mittag …", "Am Abend …"]),
    ],
    mistake: "Vergleiche die Reihenfolge innerhalb eines Tages.",
    challenge:
        "Welcher dieser Tagesabschnitte kommt zuletzt: Morgen, Mittag oder Abend?",
    answers: ["Abend", "der Abend", "abends"],
    answerExplanation:
        "Von den drei genannten Abschnitten liegt der Abend am spätesten.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Morgen", "Mittag"],
          message:
              "Morgen und Mittag liegen vor dem Abend. Gehe die drei Karten noch einmal durch."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-science-body-senses",
    grade: 1,
    subject: "Sachunterricht",
    unit: "Körper",
    title: "Körperteile und Wahrnehmung verbinden",
    goal: "Du ordnest einem Körperteil eine passende Aufgabe zu.",
    steps: [
      WorkshopStep(
          "Genau benennen",
          "Zeige an einer Zeichnung Augen, Ohren und Hände. Das sind verschiedene Teile des Körpers.",
          ["Augen", "Ohren", "Hände"]),
      WorkshopStep(
          "Aufgaben vergleichen",
          "Augen sind am Sehen beteiligt, Ohren am Hören. Mit der Haut können wir Berührungen wahrnehmen. Das Gehirn verarbeitet diese Informationen.",
          ["sehen: Augen", "hören: Ohren", "fühlen: Haut"]),
      WorkshopStep(
          "Unterschiede respektieren",
          "Menschen sehen, hören und fühlen unterschiedlich. Manche verwenden Hilfsmittel. Für unsere Zuordnung betrachten wir die typische Aufgabe eines Körperteils.",
          ["verschiedene Wahrnehmung", "passende Hilfen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Mit Wortpaaren arbeiten",
          "Lege die Wörter Ohr und Hören nebeneinander. Lege Auge und Sehen als zweites Paar.",
          ["Ohr — Hören", "Auge — Sehen"]),
      WorkshopStep(
          "Eine Möglichkeit ausschließen",
          "Vergleiche Ohr und Knie. Das Knie hilft bei Bewegung; das Ohr gehört zum Hören.",
          ["Knie: Bewegung", "Ohr: Hören"]),
    ],
    mistake: "Lies, nach welcher Aufgabe gefragt wird.",
    challenge: "Welcher Körperteil gehört zum Hören: Ohr oder Knie?",
    answers: ["Ohr", "das Ohr", "Ohren", "die Ohren"],
    answerExplanation:
        "Das Ohr nimmt Schall auf. Das Knie ist ein Gelenk und kein Hörorgan.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Knie", "das Knie"],
          message:
              "Mit dem Knie kann ein Bein gebeugt werden. Gesucht ist der Körperteil zum Hören."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-science-day-night",
    grade: 1,
    subject: "Sachunterricht",
    unit: "Tag und Nacht",
    title: "Warum es Tag und Nacht gibt",
    goal: "Du erklärst Tag und Nacht mit der Drehung der Erde.",
    steps: [
      WorkshopStep(
          "Licht und Schatten unterscheiden",
          "Eine Lampe beleuchtet eine Seite eines Balls. Die andere Seite liegt im Schatten. Der Ball steht im Modell für die Erde.",
          ["Lampe: Sonne", "Ball: Erde"]),
      WorkshopStep(
          "Die Erde drehen",
          "Stelle dir einen Punkt auf dem Ball vor. Durch das Drehen gelangt er von der hellen Seite auf die dunkle Seite.",
          ["helle Seite → dunkle Seite"]),
      WorkshopStep(
          "Tag und Nacht zuordnen",
          "Auf der zur Sonne gerichteten Erdseite ist Tag. Auf der abgewandten Seite ist Nacht. Die Sonne wird nachts nicht ausgeschaltet.",
          ["zur Sonne: Tag", "von der Sonne weg: Nacht"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Mit einer Zeichnung arbeiten",
          "Zeichne einen Kreis. Markiere eine Hälfte hell und eine dunkel. Zeichne einen Drehpfeil an den Kreis.",
          ["hell", "dunkel", "Drehung"]),
      WorkshopStep(
          "Den Modellpunkt verfolgen",
          "Lass den gezeichneten Punkt gedanklich mitdrehen. Sprich: Hier erhält er Sonnenlicht, dort gerade nicht.",
          ["Licht erhalten", "kein direktes Sonnenlicht"]),
    ],
    mistake:
        "Die Erde dreht sich. Es wird nicht dunkel, weil die Sonne aufhört zu leuchten.",
    challenge:
        "Welche Modellseite steht für Nacht: die beleuchtete Seite oder die Schattenseite?",
    answers: [
      "Schattenseite",
      "die Schattenseite",
      "abgewandte Seite",
      "die abgewandte Seite"
    ],
    answerExplanation:
        "Die von der Sonne abgewandte Seite erhält kein direktes Sonnenlicht. Dort ist Nacht.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["beleuchtete Seite", "die beleuchtete Seite"],
          message:
              "Die beleuchtete Seite hat Tag. Suche die Seite ohne direktes Sonnenlicht."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-science-weather-observe",
    grade: 1,
    subject: "Sachunterricht",
    unit: "Wetter",
    title: "Wetter beobachten statt raten",
    goal: "Du beschreibst eine Wetterbeobachtung mit passenden Wörtern.",
    steps: [
      WorkshopStep(
          "Den Himmel betrachten",
          "In unserer Beispielbeobachtung ist der Himmel voller Wolken. Wir notieren bewölkt. Das sagt noch nicht, ob es regnet.",
          ["Himmel: bewölkt"]),
      WorkshopStep(
          "Niederschlag erkennen",
          "Jetzt fallen Wassertropfen aus den Wolken. Dazu passt das Wort Regen. Wolken allein waren noch kein Regenbeweis.",
          ["fallende Wassertropfen: Regen"]),
      WorkshopStep(
          "Die Beobachtung festhalten",
          "Schreibe in ein erfundenes Wetterheft: Heute in unserem Beispiel ist es bewölkt und es regnet. Das ist keine echte Wettervorhersage.",
          ["Beispiel: bewölkt + Regen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Zwei Karten vergleichen",
          "Lege die Karten Wolken und Regentropfen getrennt hin. Zeige, welche Karte wirklich fallendes Wasser darstellt.",
          ["Wolken", "Regentropfen"]),
      WorkshopStep(
          "Einen Beobachtungssatz bilden",
          "Beschreibe nur dieses Beispiel. Wetter kann sich im Lauf eines Tages ändern; aus einer Beobachtung folgt kein immer.",
          ["Ich beobachte …"]),
    ],
    mistake: "Eine Wolke am Himmel allein ist noch kein Niederschlag am Boden.",
    challenge:
        "Aus den Wolken fallen flüssige Wassertropfen. Wie heißt dieser Niederschlag?",
    answers: ["Regen", "der Regen"],
    answerExplanation:
        "Flüssige Wassertropfen, die aus Wolken fallen, nennen wir Regen.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Schnee", "Wind"],
          message:
              "Schnee besteht aus Eiskristallen; Wind ist bewegte Luft. Hier fallen flüssige Tropfen."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-science-season-cycle",
    grade: 1,
    subject: "Sachunterricht",
    unit: "Jahreszeiten",
    title: "Die Jahreszeiten im Kreis ordnen",
    goal:
        "Du setzt die in Österreich üblichen vier Jahreszeiten in die richtige Reihenfolge.",
    steps: [
      WorkshopStep(
          "Vier Namen kennenlernen",
          "Die vier Jahreszeiten heißen Frühling, Sommer, Herbst und Winter. Wir betrachten die Reihenfolge für Österreich.",
          ["Frühling", "Sommer", "Herbst", "Winter"]),
      WorkshopStep(
          "Den Kreis schließen",
          "Nach dem Winter beginnt wieder der Frühling. Die Namen bilden einen Kreislauf, keine Liste mit einem endgültigen Ende.",
          ["Winter → Frühling"]),
      WorkshopStep(
          "Wetter nicht verwechseln",
          "Im Winter ist es bei uns meist kälter als im Sommer. Trotzdem schneit es nicht jeden Wintertag. Ein einzelner Regentag ist keine Jahreszeit.",
          ["Jahreszeit ≠ Wetter an einem Tag"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Vier Felder zeichnen",
          "Zeichne einen Kreis mit vier Feldern. Trage die Jahreszeiten nacheinander ein und verbinde das letzte Feld mit dem ersten.",
          ["Frühling → Sommer → Herbst → Winter"]),
      WorkshopStep(
          "Vorgänger und Nachfolger suchen",
          "Lege einen Finger auf Herbst. Gehe im Jahreskreis einen Schritt weiter.",
          ["Herbst → ?"]),
    ],
    mistake: "Folge der normalen Reihenfolge vorwärts, nicht rückwärts.",
    challenge: "Welche Jahreszeit folgt in Österreich auf den Herbst?",
    answers: ["Winter", "der Winter"],
    answerExplanation: "Im Jahreskreis folgt auf den Herbst der Winter.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Sommer"],
          message:
              "Sommer kommt vor dem Herbst. Gesucht ist die Jahreszeit danach."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-science-animal-feathers",
    grade: 1,
    subject: "Sachunterricht",
    unit: "Tiere",
    title: "Tiere an Merkmalen unterscheiden",
    goal: "Du nutzt ein sichtbares Merkmal, um zwei Tiere zu vergleichen.",
    steps: [
      WorkshopStep(
          "Zwei Tiere benennen",
          "Vergleiche einen Spatz und eine Katze. Beide sind Tiere, doch ihre Körper sind verschieden bedeckt.",
          ["Spatz", "Katze"]),
      WorkshopStep(
          "Das Merkmal prüfen",
          "Der Spatz hat Federn. Die Katze hat Fell. Federn sind ein Merkmal von Vögeln.",
          ["Spatz: Federn", "Katze: Fell"]),
      WorkshopStep(
          "Nicht vorschnell verallgemeinern",
          "Viele Vögel können fliegen, aber nicht alle. Ein Pinguin hat ebenfalls Federn. Für unsere Zuordnung ist deshalb Federn das bessere Merkmal.",
          ["Federn zeigen die Vogelgruppe."]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Merkmalskarten legen",
          "Lege die Karte Federn zum Spatz und die Karte Fell zur Katze.",
          ["Federn → Spatz", "Fell → Katze"]),
      WorkshopStep(
          "Mit Worten beschreiben",
          "Beschreibe den Spatz, ohne seinen Namen zu sagen: ein kleiner Vogel mit Federn. Prüfe, welche Karte passt.",
          ["kleiner Vogel", "Federn"]),
    ],
    mistake:
        "Achte auf die Körperbedeckung, nicht darauf, welches Tier du lieber magst.",
    challenge: "Welches Tier hat Federn: Spatz oder Katze?",
    answers: ["Spatz", "der Spatz"],
    answerExplanation:
        "Der Spatz ist ein Vogel und hat Federn. Die Katze hat Fell.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Katze", "die Katze"],
          message: "Die Katze hat Fell. Suche den Vogel."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-science-identity-interests",
    grade: 1,
    subject: "Sachunterricht",
    unit: "Wer bin ich?",
    title: "Eigene und fremde Vorlieben achten",
    goal:
        "Du unterscheidest eine Vorliebe von einer Aufgabe mit richtiger Lösung.",
    steps: [
      WorkshopStep(
          "Eine Vorliebe kennenlernen",
          "Die erfundene Figur Leni mag Blau. Die erfundene Figur Amir mag Grün. Beide beschreiben eine persönliche Vorliebe.",
          ["Leni: Blau", "Amir: Grün"]),
      WorkshopStep(
          "Unterschiede zulassen",
          "Bei einer Lieblingsfarbe gibt es keine Farbe, die für alle richtig ist. Menschen dürfen Verschiedenes mögen.",
          ["verschiedene Lieblingsfarben"]),
      WorkshopStep(
          "Die Information genau lesen",
          "Wenn wir nach Lenis Farbe fragen, nutzen wir Lenis Angabe. Deine eigene Lieblingsfarbe brauchst du dafür nicht einzugeben.",
          ["Gefragt: Leni", "Angabe: Blau"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Zwei Namenskarten nutzen",
          "Schreibe Leni und Amir auf zwei Karten und lege die genannten Farben dazu. Das sind Beispieldaten, keine Angaben über echte Kinder.",
          ["Leni — Blau", "Amir — Grün"]),
      WorkshopStep(
          "Eine andere Frage erkennen",
          "Vergleiche: Was mag Leni? und Was mag Amir? Die gesuchte Information hängt von der Frage ab.",
          ["Wer wird gefragt?"]),
    ],
    mistake:
        "Eine eigene Lieblingsfarbe ist nicht falsch. Hier wird aber nach der Beispielperson Leni gefragt.",
    challenge:
        "Im Beispiel mag Leni Blau und Amir Grün. Welche Farbe mag Leni? Schreibe nur den Farbnamen.",
    answers: ["Blau"],
    answerExplanation:
        "Lenis angegebene Vorliebe ist Blau. Grün gehört in dieser Geschichte zu Amir.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Grün", "Gruen"],
          message: "Grün gehört im Beispiel zu Amir. Schau auf Lenis Karte."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-science-weekday-cycle",
    grade: 1,
    subject: "Sachunterricht",
    unit: "Monate und Wochentage",
    title: "Tage und Monate auseinanderhalten",
    goal:
        "Du erkennst die Reihenfolge der Wochentage und unterscheidest sie von Monatsnamen.",
    steps: [
      WorkshopStep(
          "Die Woche ordnen",
          "Eine Woche hat sieben Tage: Montag, Dienstag, Mittwoch, Donnerstag, Freitag, Samstag und Sonntag.",
          ["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"]),
      WorkshopStep(
          "Wieder von vorne beginnen",
          "Nach Sonntag folgt wieder Montag. Dieser Wochenkreis läuft auch weiter, wenn ein neuer Monat beginnt.",
          ["Sonntag → Montag"]),
      WorkshopStep(
          "Monate unterscheiden",
          "Jänner und Februar sind Monatsnamen, keine Wochentage. Ein Monat enthält mehrere Wochen und hat nicht immer gleich viele Tage.",
          ["Wochentag: Freitag", "Monat: Jänner"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Sieben Karten legen",
          "Lege sieben beschriftete Karten in Reihenfolge. Beginne danach bei einem anderen Tag und gehe weiter.",
          ["Freitag → Samstag → Sonntag"]),
      WorkshopStep(
          "Die falsche Gruppe erkennen",
          "Vergleiche Samstag und März. Samstag gehört zur Woche; März gehört zu den zwölf Monaten.",
          ["Samstag: Wochentag", "März: Monat"]),
    ],
    mistake: "Gehe im Wochenkreis genau einen Tag weiter.",
    challenge: "Welcher Wochentag kommt direkt nach Freitag?",
    answers: ["Samstag", "Sonnabend"],
    answerExplanation:
        "Nach Freitag kommt Samstag. Sonnabend ist ein anderer Name für Samstag.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Sonntag", "Donnerstag"],
          message:
              "Sonntag ist erst zwei Tage später. Donnerstag liegt vor Freitag."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-science-calendar-grid",
    grade: 2,
    subject: "Sachunterricht",
    unit: "Zeit und Kalender",
    title: "Ein Datum im Wochenplan finden",
    goal:
        "Du verbindest in einem Beispielkalender eine Tageszahl mit dem passenden Wochentag.",
    steps: [
      WorkshopStep(
          "Die Überschriften lesen",
          "Unser erfundener Kalender beginnt in dieser Zeile mit Montag, dem 3. Darauf folgen Dienstag, der 4., und Mittwoch, der 5.",
          ["Mo 3", "Di 4", "Mi 5"]),
      WorkshopStep(
          "Die Reihe fortsetzen",
          "Donnerstag hat die Zahl 6, Freitag die 7, Samstag die 8 und Sonntag die 9. Jede Spalte steht für einen Wochentag.",
          ["Do 6", "Fr 7", "Sa 8", "So 9"]),
      WorkshopStep(
          "Datum und Tag verbinden",
          "Ein Termin am 7. liegt in diesem Beispiel unter Freitag. Die Zahl 7 bedeutet nicht immer Freitag: Ein anderer Monat kann anders beginnen.",
          ["Beispiel: 7. → Freitag"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Zwei Zeilen anlegen",
          "Schreibe die Wochentage in eine Zeile und die Zahlen 3 bis 9 genau darunter. Verbinde die zusammengehörenden Einträge.",
          ["Mo Di Mi Do Fr Sa So", "3  4  5  6  7  8  9"]),
      WorkshopStep(
          "Vom bekannten Tag weitergehen",
          "Beginne bei Montag, dem 3., und gehe einen Tag nach dem anderen weiter. Sprich Zahl und Tagesname gemeinsam.",
          ["3 Montag → 4 Dienstag → …"]),
    ],
    mistake:
        "Lies den Beispielkalender. Eine Tageszahl hat nicht in jedem Monat denselben Wochentag.",
    challenge:
        "Im Beispiel gilt: Mo 3, Di 4, Mi 5, Do 6, Fr 7. Welcher Wochentag ist der 7.?",
    answers: ["Freitag", "Fr", "Fr."],
    answerExplanation:
        "In diesem Beispiel steht die 7 unter Freitag. Es geht nicht um den aktuellen Monat.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Sonntag", "Donnerstag"],
          message:
              "Sonntag wäre in dieser Zeile der 9., Donnerstag der 6. Suche die Spalte mit der 7."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-science-traffic-visibility",
    grade: 2,
    subject: "Sachunterricht",
    unit: "Verkehr",
    title: "Einen übersichtlichen Übergang erkennen",
    goal: "Du erklärst, warum gute Sicht beim Überqueren wichtig ist.",
    steps: [
      WorkshopStep(
          "Zwei Stellen vergleichen",
          "Auf unserer Papierstraße verdecken geparkte Autos die Sicht an Stelle A. An Stelle B ist die Sicht auf den Verkehr frei.",
          ["A: Autos verdecken Sicht", "B: Sicht frei"]),
      WorkshopStep(
          "Beide Blickrichtungen beachten",
          "Zu Fuß müssen wir Fahrzeuge erkennen können. Auch Fahrende sollen uns sehen können. Zwischen hohen Fahrzeugen kann beides schwierig sein.",
          ["sehen", "gesehen werden"]),
      WorkshopStep(
          "Den Weg gemeinsam prüfen",
          "Plane den echten Schulweg mit einem Erwachsenen. Im Modell ist die übersichtliche Stelle B besser geeignet; zusätzlich gelten Ampeln und Verkehrsregeln.",
          ["Modellentscheidung: B"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Ein Hindernis im Modell legen",
          "Lege einen großen Papierblock vor eine gezeichnete Spielfigur. Beschreibe, was der Block verdeckt.",
          ["Hindernis → weniger Sicht"]),
      WorkshopStep(
          "Die Entscheidung begründen",
          "Sage: Ich wähle im Modell die Stelle mit freier Sicht. Gute Sicht allein erlaubt noch kein unachtsames Losgehen.",
          ["freie Sicht + Verkehr beachten"]),
    ],
    mistake: "Die kürzeste Strecke ist nicht automatisch die übersichtlichste.",
    challenge:
        "Welche Modellstelle bietet freie Sicht: A zwischen hohen geparkten Autos oder B ohne Sichthindernis? Schreibe A oder B.",
    answers: ["B", "Stelle B"],
    answerExplanation:
        "B ist ausdrücklich als Stelle ohne Sichthindernis beschrieben.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["A", "Stelle A"],
          message:
              "An Stelle A verdecken die hohen Autos die Sicht. Suche die andere Stelle."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-science-jobs-bread",
    grade: 2,
    subject: "Sachunterricht",
    unit: "Berufe",
    title: "Berufe an Tätigkeiten erkennen",
    goal: "Du ordnest eine konkrete Tätigkeit einem Beruf zu.",
    steps: [
      WorkshopStep(
          "Die Tätigkeit betrachten",
          "Eine Bäckerin mischt Zutaten zu Teig, formt Gebäck und backt es. Die Tätigkeit hilft uns, den Beruf zu erkennen.",
          ["Teig", "formen", "backen"]),
      WorkshopStep(
          "Andere Berufe vergleichen",
          "Eine Tischlerin verarbeitet Holz. Eine Lehrperson unterstützt beim Lernen. Alle Geschlechter können solche Berufe ausüben.",
          ["Holz: Tischlerei", "Lernen: Unterricht"]),
      WorkshopStep(
          "Werkzeug und Aufgabe verbinden",
          "Ein Gegenstand allein reicht nicht immer: Viele Menschen verwenden einen Stift. Hier sind Teig und das berufliche Brotbacken die entscheidenden Hinweise.",
          ["Tätigkeit vor Werkzeug"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Tätigkeitskarten sortieren",
          "Lege die Karten Brot backen, Holz bearbeiten und unterrichten zu den passenden Berufsbezeichnungen.",
          ["Bäckerei", "Tischlerei", "Schule"]),
      WorkshopStep(
          "Die Beschreibung nacherzählen",
          "Sage in einem Satz, was die Bäckerin in unserer Geschichte macht. Verwende das Wort Teig.",
          ["Aus Teig entsteht Brot."]),
    ],
    mistake:
        "Ordne die beschriebene Arbeit zu, nicht eine Person nach ihrem Geschlecht.",
    challenge:
        "Welcher Beruf passt zum beruflichen Brotbacken in einer Bäckerei?",
    answers: ["Bäcker", "Bäckerin", "Baecker", "Baeckerin"],
    answerExplanation:
        "Bäckerinnen und Bäcker stellen unter anderem Brot und Gebäck her.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Tischler", "Tischlerin"],
          message:
              "In der Tischlerei wird Holz verarbeitet. Hier geht es um Teig und Brot."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-science-body-joint",
    grade: 2,
    subject: "Sachunterricht",
    unit: "Körper",
    title: "Knochen, Gelenke und Muskeln unterscheiden",
    goal:
        "Du erkennst die Aufgabe des Ellenbogengelenks in einem einfachen Bewegungsmodell.",
    steps: [
      WorkshopStep(
          "Das Gerüst erkennen",
          "Knochen geben dem Körper Halt und schützen auch Organe. Ein einzelner starrer Knochen lässt sich nicht wie ein Gelenk knicken.",
          ["Knochen: Halt"]),
      WorkshopStep(
          "Die Verbindung finden",
          "Am Ellenbogen treffen Knochen aufeinander. Das Ellenbogengelenk ermöglicht unter anderem, den Arm zu beugen und zu strecken.",
          ["Ellenbogen: bewegliche Verbindung"]),
      WorkshopStep(
          "Muskeln einbeziehen",
          "Muskeln erzeugen die Kraft für Bewegungen. Knochen, Gelenke und Muskeln arbeiten zusammen; das Gelenk ist nicht selbst der Motor.",
          ["Muskeln bewegen", "Gelenk ermöglicht Bewegung"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Mit einer Zeichnung arbeiten",
          "Zeichne zwei Knochen als Striche und markiere ihren Treffpunkt. Zeichne einen gebeugten und einen gestreckten Arm daneben.",
          ["gestreckt", "gebeugt"]),
      WorkshopStep(
          "Aufgaben zuordnen",
          "Ordne Halt zum Knochen, bewegliche Verbindung zum Ellenbogengelenk und Kraft zur Muskulatur.",
          ["Knochen — Gelenk — Muskel"]),
    ],
    mistake: "Trenne die Verbindung der Knochen von der Kraft, die sie bewegt.",
    challenge:
        "Wie heißt die bewegliche Verbindung am Ellenbogen: Gelenk oder Muskel?",
    answers: ["Gelenk", "das Gelenk", "Ellenbogengelenk"],
    answerExplanation:
        "Das Ellenbogengelenk ist die bewegliche Verbindung. Muskeln liefern die Kraft für die Bewegung.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Muskel", "Muskeln"],
          message:
              "Der Muskel erzeugt Kraft. Gefragt ist die bewegliche Verbindung am Ellenbogen."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-science-community-vote",
    grade: 2,
    subject: "Sachunterricht",
    unit: "Familie und Gemeinschaft",
    title: "Eine kleine Abstimmung verstehen",
    goal: "Du wertest eine ausdrücklich vereinbarte Abstimmung aus.",
    steps: [
      WorkshopStep(
          "Die Frage festlegen",
          "Drei Kinder wählen im Beispiel ein gemeinsames Spiel. Sie vereinbaren vorher: Jede Person hat eine Stimme, die größere Stimmenzahl entscheidet diese Runde.",
          ["1 Person → 1 Stimme"]),
      WorkshopStep(
          "Stimmen sammeln",
          "Zwei Kinder wählen Memory, ein Kind wählt Ballspielen. Schreibe für jede Stimme einen Strich.",
          ["Memory: 2", "Ballspielen: 1"]),
      WorkshopStep(
          "Ergebnis und Rücksicht verbinden",
          "Memory hat mehr Stimmen und wird nach dieser Abmachung gewählt. Der andere Wunsch bleibt trotzdem wichtig; eine spätere Runde kann anders aussehen.",
          ["2 ist mehr als 1", "Wünsche weiter anhören"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Drei Plättchen verteilen",
          "Lege zwei Plättchen zur Karte Memory und eines zur Karte Ballspielen. Zähle beide Gruppen.",
          ["Memory ● ●", "Ballspielen ●"]),
      WorkshopStep(
          "Regel und Ergebnis trennen",
          "Erzähle zuerst die vereinbarte Regel und dann das Ergebnis. Nicht jede Entscheidung muss durch Abstimmen getroffen werden.",
          ["Regel → Stimmen → Ergebnis"]),
    ],
    mistake:
        "Gefragt ist die größere Stimmenzahl, nicht dein persönlicher Spielwunsch.",
    challenge:
        "Im vereinbarten Spielentscheid erhält Memory 2 Stimmen und Ballspielen 1. Welches Spiel hat mehr Stimmen?",
    answers: ["Memory"],
    answerExplanation:
        "Zwei Stimmen sind mehr als eine. In diesem Beispiel hat Memory die größere Stimmenzahl.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Ballspielen", "Ball"],
          message: "Ballspielen hat nur eine Stimme. Vergleiche 1 mit 2."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-science-plant-parts",
    grade: 2,
    subject: "Sachunterricht",
    unit: "Pflanzen",
    title: "Die Teile einer Bohnenpflanze verstehen",
    goal:
        "Du ordnest Wurzel, Stängel und Blättern unterschiedliche Aufgaben zu.",
    steps: [
      WorkshopStep(
          "Die Teile benennen",
          "Eine junge Bohnenpflanze hat Wurzeln, einen Stängel und Blätter. In unserer Zeichnung liegen die Wurzeln unter der Erde.",
          ["Wurzel", "Stängel", "Blätter"]),
      WorkshopStep(
          "Den Wasserweg verfolgen",
          "Die Wurzeln nehmen Wasser aus dem Boden auf. Leitungsbahnen transportieren es in weitere Pflanzenteile.",
          ["Boden → Wurzeln → Pflanze"]),
      WorkshopStep(
          "Blätter nicht vergessen",
          "Grüne Blätter nutzen Licht, um mit Wasser und einem Gas aus der Luft Zucker herzustellen. Die Pflanze ernährt sich nicht einfach vom Essen der Erde.",
          ["Blätter + Licht", "eigene Stoffe herstellen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Drei Beschriftungen legen",
          "Zeichne eine einfache Bohnenpflanze und ordne Wurzel, Stängel und Blatt zu. Für diese Aufgabe musst du keine Pflanze ausgraben.",
          ["unten: Wurzel", "Mitte: Stängel", "seitlich: Blätter"]),
      WorkshopStep(
          "Einen Pfeil ergänzen",
          "Zeichne einen Pfeil vom Wasser im Boden zur Wurzel. Er zeigt die Aufnahme, nicht die Richtung der Sonne.",
          ["Wasser → Wurzel"]),
    ],
    mistake: "Denke an den Pflanzenteil, der in unserem Modell im Boden liegt.",
    challenge:
        "Welcher Pflanzenteil nimmt bei der Bohnenpflanze Wasser aus dem Boden auf?",
    answers: ["Wurzel", "Wurzeln", "die Wurzel", "die Wurzeln"],
    answerExplanation: "Die Wurzeln nehmen das Wasser aus dem Boden auf.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Blüte", "Bluete", "Blatt", "Blätter"],
          message:
              "Blätter und Blüten liegen hier über der Erde. Verfolge den Wasserpfeil aus dem Boden."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-science-season-light",
    grade: 2,
    subject: "Sachunterricht",
    unit: "Jahreszeiten",
    title: "Tageslänge und Jahreszeit verbinden",
    goal:
        "Du vergleichst Sommer und Winter in Österreich, ohne einzelne Tage zu verallgemeinern.",
    steps: [
      WorkshopStep(
          "Lichtzeit vergleichen",
          "In Österreich sind die Tage im Sommer im Allgemeinen länger als im Winter. Mit Tag meinen wir hier die Zeit zwischen Sonnenaufgang und Sonnenuntergang.",
          ["Sommer: längere Lichtzeit", "Winter: kürzere Lichtzeit"]),
      WorkshopStep(
          "Die Ursache kennenlernen",
          "Die Erdachse ist geneigt. Während die Erde die Sonne umkreist, erhält die Nordhalbkugel im Jahreslauf unterschiedlich lange und unterschiedlich direkte Sonneneinstrahlung.",
          ["geneigte Erdachse", "Jahreslauf"]),
      WorkshopStep(
          "Wetter und Jahreszeit trennen",
          "Auch im Sommer kann es kalt und regnerisch sein. Ein einzelner Tag hebt den Jahreszeitenvergleich nicht auf.",
          ["ein Tag ≠ ganzer Sommer"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Zwei Zeitbalken zeichnen",
          "Zeichne einen längeren Balken für die sommerliche Lichtzeit und einen kürzeren für die winterliche. Es sind Vergleichsbalken ohne genaue Uhrzeiten.",
          ["Sommer: länger", "Winter: kürzer"]),
      WorkshopStep(
          "Eine falsche Erklärung prüfen",
          "Die Jahreszeiten entstehen nicht einfach dadurch, dass die Erde im Sommer näher an der Sonne wäre. Entscheidend ist hier die Neigung der Erdachse.",
          ["Neigung statt Nähe"]),
    ],
    mistake:
        "Wir vergleichen Österreich. Auf der Südhalbkugel verlaufen die Jahreszeiten anders.",
    challenge:
        "In Österreich: In welcher Jahreszeit ist die tägliche Lichtzeit im Allgemeinen länger, im Sommer oder im Winter?",
    answers: ["Sommer", "im Sommer"],
    answerExplanation:
        "Im österreichischen Sommer liegt mehr Zeit zwischen Sonnenaufgang und Sonnenuntergang.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Winter", "im Winter"],
          message:
              "Der österreichische Winter hat im Allgemeinen die kürzere Lichtzeit. Vergleiche die beiden Balken."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-science-animal-legs",
    grade: 2,
    subject: "Sachunterricht",
    unit: "Tiere",
    title: "Insekten und Spinnen vergleichen",
    goal:
        "Du unterscheidest den typischen Körperbau ausgewachsener Insekten und Spinnen.",
    steps: [
      WorkshopStep(
          "Die Beine zählen",
          "Zum Körperbau eines ausgewachsenen Insekts gehören sechs Beine: drei links und drei rechts.",
          ["3 + 3 = 6 Beine"]),
      WorkshopStep(
          "Mit einer Spinne vergleichen",
          "Eine Spinne gehört nicht zu den Insekten. Zu ihrem typischen Körperbau gehören acht Beine.",
          ["Spinne: 8 Beine"]),
      WorkshopStep(
          "Das passende Merkmal wählen",
          "Ein kleines Tier ist nicht automatisch ein Insekt. Vergleiche den Körperbau; bei Larven kann er anders aussehen als beim ausgewachsenen Tier.",
          ["Größe allein reicht nicht."]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Strichmodelle zeichnen",
          "Zeichne ein Insektenmodell mit drei Bein-Strichen auf jeder Seite. Zeichne daneben ein Spinnenmodell mit vier auf jeder Seite.",
          ["Insekt: 3 + 3", "Spinne: 4 + 4"]),
      WorkshopStep(
          "Gruppen statt Namen merken",
          "Ordne sechs Beine zur erwachsenen Insektengruppe und acht Beine zur Spinne. Fehlt durch eine Verletzung ein Bein, gehört das Tier weiterhin zu derselben Tiergruppe.",
          ["typischer Körperbau"]),
    ],
    mistake: "Spinnen und Insekten sind verschiedene Tiergruppen.",
    challenge: "Wie viele Beine gehören zum typischen Körperbau einer Spinne?",
    answers: ["8", "acht"],
    answerExplanation:
        "Eine Spinne hat im typischen Körperbau acht Beine. Ausgewachsene Insekten haben sechs.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["6", "sechs"],
          message:
              "Sechs gehört zu ausgewachsenen Insekten. Zähle im Spinnenmodell vier Beine auf jeder Seite."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-science-food-origin",
    grade: 3,
    subject: "Sachunterricht",
    unit: "Ernährung",
    title: "Lebensmittel und ihre Herkunft zuordnen",
    goal:
        "Du erkennst an konkreten Beispielen, ob ein Lebensmittel von einer Pflanze oder von einem Tier stammt.",
    steps: [
      WorkshopStep(
          "Ein Lebensmittel zurückverfolgen",
          "Haferflocken werden aus Haferkörnern hergestellt. Hafer ist eine Getreidepflanze. Die Form verändert sich bei der Verarbeitung, die pflanzliche Herkunft bleibt.",
          ["Haferpflanze → Korn → Haferflocken"]),
      WorkshopStep(
          "Eine andere Herkunft vergleichen",
          "Kuhmilch stammt von Kühen. Daraus kann zum Beispiel Kuhmilchjoghurt hergestellt werden. Ein verarbeitetes Lebensmittel kann auch mehrere Zutaten enthalten.",
          ["Kuh → Kuhmilch → Joghurt"]),
      WorkshopStep(
          "Genau auf die Angabe achten",
          "Betrachte im Beispiel reine Haferflocken und reine Kuhmilch. Wir vergleichen ihre Herkunft und bewerten keine Person oder Ernährungsweise.",
          ["Haferflocken: pflanzlich", "Kuhmilch: tierisch"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Zwei Ursprungskarten legen",
          "Lege die Karten Getreidepflanze und Kuh aus. Ordne Haferflocken und Kuhmilch zu.",
          ["Pflanze — Haferflocken", "Tier — Kuhmilch"]),
      WorkshopStep(
          "Die Verarbeitung mitdenken",
          "Erzähle den Weg vom Haferkorn zur Flocke. Verarbeiten bedeutet nicht, dass die ursprüngliche Zutat ein anderes Lebewesen wird.",
          ["Korn → Flocke"]),
    ],
    mistake:
        "Es geht um die Herkunft, nicht um eine Empfehlung, was du essen sollst.",
    challenge:
        "Welches Lebensmittel stammt aus Getreide: Haferflocken oder Kuhmilch?",
    answers: ["Haferflocken", "die Haferflocken"],
    answerExplanation:
        "Haferflocken entstehen aus Haferkörnern. Hafer gehört zum Getreide.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Kuhmilch", "Milch"],
          message:
              "Kuhmilch stammt von einem Tier. Suche das Produkt aus Haferkörnern."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-science-federal-capital",
    grade: 3,
    subject: "Sachunterricht",
    unit: "Bundesländer Österreichs",
    title: "Bundesland und Landeshauptstadt verbinden",
    goal:
        "Du unterscheidest ein österreichisches Bundesland von seiner Landeshauptstadt.",
    steps: [
      WorkshopStep(
          "Die Ebenen unterscheiden",
          "Österreich besteht aus neun Bundesländern. Niederösterreich ist eines davon. St. Pölten ist die Landeshauptstadt Niederösterreichs.",
          ["Österreich → Niederösterreich → St. Pölten"]),
      WorkshopStep(
          "Weitere Paare vergleichen",
          "Zu Oberösterreich gehört die Landeshauptstadt Linz, zur Steiermark Graz und zu Tirol Innsbruck. Ein Stadtname ist nicht automatisch ein Bundeslandname.",
          ["Oberösterreich — Linz", "Steiermark — Graz", "Tirol — Innsbruck"]),
      WorkshopStep(
          "Den Sonderfall Wien erkennen",
          "Wien ist zugleich ein Bundesland und die Bundeshauptstadt Österreichs. Es ist aber nicht die heutige Landeshauptstadt Niederösterreichs.",
          ["Wien: Bundesland + Bundeshauptstadt"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Paarkarten legen",
          "Schreibe Niederösterreich und St. Pölten auf zwei Karten und verbinde sie. Lege Oberösterreich und Linz als zweites Paar.",
          ["Niederösterreich — St. Pölten", "Oberösterreich — Linz"]),
      WorkshopStep(
          "Die genaue Frage lesen",
          "Bundeshauptstadt fragt nach ganz Österreich. Landeshauptstadt Niederösterreichs fragt nach einem bestimmten Bundesland.",
          ["Bund: Österreich", "Land: Niederösterreich"]),
    ],
    mistake:
        "Verwechsle die Landeshauptstadt nicht mit der Bundeshauptstadt Österreichs.",
    challenge: "Wie heißt die Landeshauptstadt Niederösterreichs?",
    answers: [
      "St. Pölten",
      "St Pölten",
      "Sankt Pölten",
      "St. Poelten",
      "St Poelten",
      "Sankt Poelten"
    ],
    answerExplanation: "St. Pölten ist die Landeshauptstadt Niederösterreichs.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Wien", "Linz"],
          message:
              "Wien ist die Bundeshauptstadt; Linz gehört zu Oberösterreich. Suche das Paar mit Niederösterreich."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-science-traffic-blindspot",
    grade: 3,
    subject: "Sachunterricht",
    unit: "Verkehr",
    title: "Einen toten Winkel verstehen",
    goal: "Du erkennst, dass große Fahrzeuge Bereiche verdecken können.",
    steps: [
      WorkshopStep(
          "Sicht aus einer Position prüfen",
          "Eine Person am Steuer kann nicht jeden Bereich rund um ein großes Fahrzeug direkt oder über Spiegel sehen. Solche nicht einsehbaren Bereiche heißen tote Winkel.",
          ["Fahrzeug", "nicht einsehbarer Bereich"]),
      WorkshopStep(
          "Eine falsche Annahme prüfen",
          "Nur weil du das Fahrzeug siehst, muss die fahrende Person dich noch nicht sehen. Besonders neben oder hinter großen Fahrzeugen kann die Sicht fehlen.",
          ["Ich sehe das Fahrzeug ≠ ich werde gesehen"]),
      WorkshopStep(
          "Im Modell Abstand halten",
          "Auf der Zeichnung bleibt die Spielfigur außerhalb des verdeckten Bereichs. Auf echten Wegen beachtest du den Verkehr und die mit Erwachsenen geübten sicheren Wege.",
          ["Sicht prüfen", "sicheren Weg wählen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Mit einer Sichtblende arbeiten",
          "Lege auf Papier einen Block zwischen einen Fahrerpunkt und eine Fußgängerfigur. Prüfe, welche Linie der Block unterbricht.",
          ["Fahrerpunkt — Hindernis — Figur"]),
      WorkshopStep(
          "Den Satz verbessern",
          "Ersetze: Die Fahrerin sieht mich sicher. Sage: Das weiß ich nicht allein dadurch, dass ich das Fahrzeug sehe.",
          ["Sicht nicht voraussetzen"]),
    ],
    mistake:
        "Die Fahrzeuggröße und Sichtgrenzen sind entscheidend. Ein Spiegel beseitigt nicht automatisch jeden verdeckten Bereich.",
    challenge:
        "Kann eine Person am Steuer eines großen Fahrzeugs immer jeden Bereich rund um das Fahrzeug sehen? Antworte ja oder nein.",
    answers: ["nein"],
    answerExplanation:
        "Nein. Tote Winkel sind Bereiche, die von der Fahrerposition nicht eingesehen werden können.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["ja"],
          message:
              "Ein toter Winkel ist gerade ein nicht einsehbarer Bereich. Deshalb ist immer hier falsch."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-science-plant-flower-fruit",
    grade: 3,
    subject: "Sachunterricht",
    unit: "Pflanzen",
    title: "Von der Blüte zum Apfel",
    goal:
        "Du unterscheidest Blüte, Frucht und Samen am Beispiel eines Apfelbaums.",
    steps: [
      WorkshopStep(
          "Die Blüte betrachten",
          "Ein Apfelbaum bildet Blüten. Sie gehören zur Fortpflanzung der Pflanze und sind noch keine reifen Äpfel.",
          ["Apfelblüte"]),
      WorkshopStep(
          "Bestäubung und Befruchtung einordnen",
          "Insekten können Pollen zwischen Blüten übertragen. Nach Bestäubung und erfolgreicher Befruchtung kann sich eine Frucht mit Samen entwickeln.",
          ["Pollenübertragung", "Befruchtung", "Fruchtentwicklung"]),
      WorkshopStep(
          "Frucht und Samen unterscheiden",
          "Der Apfel ist die Frucht. In seinem Inneren liegen Kerne, also Samen. Aus einem Samen kann unter passenden Bedingungen eine neue Pflanze wachsen.",
          ["Apfel: Frucht", "Kern: Samen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Die Bilderfolge in Wörtern legen",
          "Lege die Karten Blüte, junger Apfel und reifer Apfel hintereinander. Ergänze einen Samen als Teil der Frucht.",
          ["Blüte → junger Apfel → reifer Apfel"]),
      WorkshopStep(
          "Zwei Begriffe vergleichen",
          "Erkläre: Ein Apfel ist nicht nur ein einzelner Samen. Die Kerne befinden sich in der Frucht.",
          ["Frucht enthält Samen"]),
    ],
    mistake:
        "Trenne die Frucht vom Samen in ihrem Inneren. Nicht jede Blüte bildet tatsächlich eine reife Frucht.",
    challenge:
        "Was entwickelt sich beim Apfelbaum nach erfolgreicher Bestäubung und Befruchtung: eine Frucht oder ein Stein?",
    answers: ["Frucht", "eine Frucht", "Apfel", "ein Apfel"],
    answerExplanation:
        "Aus der Apfelblüte kann eine Frucht entstehen: der Apfel mit seinen Samen.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Stein", "ein Stein"],
          message:
              "Ein Stein gehört nicht zu diesem Entwicklungsgang. Der Apfel ist die Frucht des Baums."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-science-body-heart-lungs",
    grade: 3,
    subject: "Sachunterricht",
    unit: "Körper",
    title: "Herz und Lunge arbeiten zusammen",
    goal: "Du unterscheidest Bluttransport und Gasaustausch.",
    steps: [
      WorkshopStep(
          "Die Herzaufgabe erkennen",
          "Das Herz ist ein Muskel, der Blut durch Gefäße pumpt. Das Blut transportiert unter anderem Sauerstoff und Nährstoffe.",
          ["Herz → Blut wird bewegt"]),
      WorkshopStep(
          "Die Lungenaufgabe erkennen",
          "In der Lunge gelangt Sauerstoff aus der Atemluft ins Blut. Kohlendioxid wird vom Blut an die Atemluft abgegeben.",
          ["Lunge: Gasaustausch"]),
      WorkshopStep(
          "Beide Aufgaben verbinden",
          "Das Blut wird zwischen Herz, Lunge und Körper weiterbewegt. Die Lunge ist nicht die Blutpumpe und das Herz ersetzt nicht den Gasaustausch.",
          ["Herz: pumpen", "Lunge: Gase austauschen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Aufgabenkarten verbinden",
          "Lege Pumpe zum Herz und Gasaustausch zur Lunge. Erzähle zu jedem Paar einen kurzen Satz.",
          ["Herz — Pumpe", "Lunge — Gasaustausch"]),
      WorkshopStep(
          "Den Unterschied erklären",
          "Stelle dir einen Transportweg vor: Eine Pumpe bewegt die Flüssigkeit, an einer anderen Stelle werden Stoffe ausgetauscht. Das ist nur ein vereinfachtes Modell.",
          ["bewegen", "austauschen"]),
    ],
    mistake:
        "Ordne die richtige Aufgabe zu: Blut bewegen oder Gase austauschen.",
    challenge: "Welches Organ pumpt Blut durch die Blutgefäße?",
    answers: ["Herz", "das Herz"],
    answerExplanation:
        "Das Herz pumpt das Blut. In der Lunge findet der Gasaustausch statt.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Lunge", "die Lunge"],
          message:
              "Die Lunge ermöglicht den Gasaustausch. Gesucht ist die Pumpe des Blutkreislaufs."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-science-calendar-month-end",
    grade: 3,
    subject: "Sachunterricht",
    unit: "Zeit und Kalender",
    title: "Einen Monatswechsel lesen",
    goal: "Du führst die Datumsfolge am Ende eines Monats richtig weiter.",
    steps: [
      WorkshopStep(
          "Die Monatslänge beachten",
          "Der April hat 30 Tage. Der letzte Apriltag trägt deshalb die Zahl 30, nicht 31.",
          ["April: 30 Tage"]),
      WorkshopStep(
          "Die letzten Tage ordnen",
          "Lege die Karten 28. April, 29. April und 30. April in Reihenfolge. Die nächste Tageszahl gehört bereits zum neuen Monat.",
          ["28. April → 29. April → 30. April"]),
      WorkshopStep(
          "Den neuen Monat beginnen",
          "Auf April folgt Mai. Nach dem 30. April kommt der 1. Mai. Die Tageszählung beginnt im neuen Monat wieder bei 1.",
          ["30. April → 1. Mai"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Zwei Monatsfelder zeichnen",
          "Zeichne ein Feld April und eines Mai. Setze 30 ans Ende des ersten Felds und 1 an den Anfang des zweiten.",
          ["April | Mai", "30 | 1"]),
      WorkshopStep(
          "Eine falsche Fortsetzung prüfen",
          "Prüfe 31. April am Kalender. Dieser Tag existiert nicht, weil April nur 30 Tage hat.",
          ["Kein 31. April"]),
    ],
    mistake:
        "Zähle nicht einfach über die Monatsgrenze hinaus. Prüfe zuerst die Länge des Monats.",
    challenge:
        "Welches Datum folgt auf den 30. April? Schreibe die Tageszahl und den Monatsnamen.",
    answers: ["1. Mai", "1 Mai", "erster Mai", "der 1. Mai", "der erste Mai"],
    answerExplanation: "Nach dem letzten Apriltag beginnt Mai mit dem 1. Mai.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["31. April", "31 April"],
          message:
              "April endet mit dem 30. Tag. Wechsle jetzt zum nächsten Monat."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-science-weather-table",
    grade: 3,
    subject: "Sachunterricht",
    unit: "Wetter",
    title: "Messwerte statt Wettergefühle vergleichen",
    goal:
        "Du liest Temperaturen mit gleicher Einheit aus einer kleinen Beispieltabelle.",
    steps: [
      WorkshopStep(
          "Die Messgröße benennen",
          "Temperatur wird hier in Grad Celsius angegeben. Unsere erfundenen Messwerte stammen jeweils vom gleichen Ort und derselben Tageszeit.",
          ["Einheit: °C", "gleicher Vergleichszeitpunkt"]),
      WorkshopStep(
          "Drei Werte lesen",
          "Im Beispiel stehen Montag 9 °C, Dienstag 12 °C und Mittwoch 10 °C. Lies jeden Tagesnamen zusammen mit seinem Wert.",
          ["Montag: 9 °C", "Dienstag: 12 °C", "Mittwoch: 10 °C"]),
      WorkshopStep(
          "Den größten Wert finden",
          "Vergleiche die Zahlen: 12 ist größer als 10 und 9. Deshalb hat Dienstag in dieser Tabelle die höchste Temperatur.",
          ["9 < 10 < 12"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Zahlen ordnen",
          "Schreibe 9, 12 und 10 auf Karten und ordne sie von klein nach groß. Lege danach die Tagesnamen wieder dazu.",
          ["9 → 10 → 12"]),
      WorkshopStep(
          "Die Aussage begrenzen",
          "Sage: Dienstag ist in diesen drei Messungen am wärmsten. Daraus folgt keine Vorhersage für einen kommenden Dienstag.",
          ["Beispielmessung, keine Vorhersage"]),
    ],
    mistake: "Wähle die größte Zahl, nicht automatisch den letzten Tag.",
    challenge:
        "Montag 9 °C, Dienstag 12 °C, Mittwoch 10 °C: Welcher Tag hat in der Tabelle die höchste Temperatur?",
    answers: ["Dienstag", "Di", "Di."],
    answerExplanation:
        "12 °C ist der größte der drei Werte und steht bei Dienstag.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Mittwoch", "Montag"],
          message:
              "Mittwoch hat 10 °C und Montag 9 °C. Der Wert 12 °C ist höher."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-science-community-listen",
    grade: 3,
    subject: "Sachunterricht",
    unit: "Familie und Gemeinschaft",
    title: "Eine Gesprächsregel anwenden",
    goal: "Du erkennst, wie eine vereinbarte Regel das Zuhören ermöglicht.",
    steps: [
      WorkshopStep(
          "Die Gesprächssituation verstehen",
          "Eine Gruppe bespricht einen gemeinsamen Ausflug. Verschiedene Menschen können verschiedene Wünsche haben; die Wünsche sollen zuerst verständlich werden.",
          ["verschiedene Wünsche", "gemeinsames Gespräch"]),
      WorkshopStep(
          "Die Regel festlegen",
          "Die Gruppe vereinbart: Wer gerade spricht, darf den Gedanken beenden. Danach kommt die nächste Person an die Reihe.",
          ["ausreden lassen", "danach antworten"]),
      WorkshopStep(
          "Zuhören und Zustimmen unterscheiden",
          "Zuhören bedeutet nicht, dass du allem zustimmen musst. Du kannst anschließend ruhig eine andere Idee nennen und begründen.",
          ["zuhören ≠ immer zustimmen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Mit einem Gesprächszeichen üben",
          "In einem erfundenen Rollenspiel zeigt eine Karte, wer gerade spricht. Die andere Figur wartet, bis der Satz beendet ist.",
          ["Sprechen", "Zuhören", "Wechsel"]),
      WorkshopStep(
          "Zwei Antworten vergleichen",
          "Vergleiche A: Ich lasse dich ausreden. und B: Ich unterbreche sofort. Nur A hält die vereinbarte Regel ein.",
          ["A: ausreden lassen", "B: sofort unterbrechen"]),
    ],
    mistake:
        "Es geht um die vereinbarte Gesprächsregel, nicht darum, ob du derselben Meinung bist.",
    challenge:
        "Welche Antwort hält die vereinbarte Gesprächsregel ein: A ausreden lassen oder B sofort unterbrechen? Schreibe A oder B.",
    answers: ["A", "ausreden lassen"],
    answerExplanation:
        "A lässt die sprechende Person den Gedanken beenden. Danach kann die andere Person antworten.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["B", "unterbrechen", "sofort unterbrechen"],
          message:
              "Sofortiges Unterbrechen verletzt diese Abmachung. Warte erst das Ende des Gedankens ab."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-science-jobs-chain",
    grade: 3,
    subject: "Sachunterricht",
    unit: "Berufe",
    title: "Arbeitsschritte auf dem Weg zum Brot",
    goal: "Du erkennst, wie unterschiedliche Tätigkeiten zusammenwirken.",
    steps: [
      WorkshopStep(
          "Den Rohstoff finden",
          "Getreide wird auf einem Feld angebaut und geerntet. Landwirtinnen und Landwirte übernehmen viele Aufgaben rund um diesen Anbau.",
          ["Feld → Getreidekörner"]),
      WorkshopStep(
          "Die Verarbeitung unterscheiden",
          "In einer Mühle werden zum Beispiel Weizenkörner zu Mehl gemahlen. Mahlen und Backen sind unterschiedliche Arbeitsschritte.",
          ["Mühle: Körner → Mehl"]),
      WorkshopStep(
          "Das Produkt herstellen",
          "In einer Bäckerei wird aus Mehl und weiteren Zutaten Teig hergestellt und zu Brot gebacken. Viele Tätigkeiten tragen so zu einem Produkt bei.",
          ["Bäckerei: Mehl → Teig → Brot"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Ortskarten ordnen",
          "Lege Feld, Mühle und Bäckerei in diese Reihenfolge. Ordne Getreide, Mehl und Brot dazu.",
          ["Feld — Getreide", "Mühle — Mehl", "Bäckerei — Brot"]),
      WorkshopStep(
          "Einen fehlenden Schritt suchen",
          "Die Kette lautet Getreidekörner, dann Mehl, dann Brot. Suche den Ort, an dem aus Körnern Mehl wird.",
          ["Körner → ? → Mehl"]),
    ],
    mistake: "Verwechsle das Mahlen nicht mit dem Backen.",
    challenge:
        "An welchem der drei Orte werden Weizenkörner zu Mehl gemahlen: Feld, Mühle oder Bäckerei?",
    answers: ["Mühle", "die Mühle", "Muehle", "die Muehle"],
    answerExplanation:
        "Die Mühle mahlt die Körner zu Mehl. Das Feld liefert das Getreide; die Bäckerei verarbeitet Mehl weiter.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Feld", "Bäckerei", "Baeckerei"],
          message: "Hier ist der Mahlvorgang gefragt. Ordne ihm die Mühle zu."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-science-animal-metamorphosis",
    grade: 3,
    subject: "Sachunterricht",
    unit: "Tiere",
    title: "Die Entwicklung eines Schmetterlings ordnen",
    goal: "Du erkennst Ei, Raupe, Puppe und Falter als Entwicklungsstadien.",
    steps: [
      WorkshopStep(
          "Am Ei beginnen",
          "Aus einem Schmetterlingsei schlüpft eine Raupe. Sie wächst und häutet sich. Raupe und späterer Falter sind Entwicklungsstadien desselben Tieres.",
          ["Ei → Raupe"]),
      WorkshopStep(
          "Die Verwandlung einordnen",
          "Nach dem Raupenstadium folgt das Puppenstadium. Äußerlich wirkt eine Puppe ruhig; im Inneren findet eine umfangreiche Verwandlung statt.",
          ["Raupe → Puppe"]),
      WorkshopStep(
          "Den Falter erkennen",
          "Aus der Puppe schlüpft der Falter. Ein erwachsenes Weibchen kann Eier legen, sodass eine neue Generation beginnt.",
          ["Puppe → Falter → neue Eier"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Vier Karten legen",
          "Lege Ei, Raupe, Puppe und Falter in Reihenfolge. Verbinde die letzte Karte mit neuen Eiern, um den Lebenszyklus darzustellen.",
          ["Ei → Raupe → Puppe → Falter"]),
      WorkshopStep(
          "Das fehlende Glied finden",
          "Zwischen Raupe und Falter fehlt eine Karte. Prüfe die Reihenfolge, statt eine Raupe direkt mit Flügeln zu zeichnen.",
          ["Raupe → ? → Falter"]),
    ],
    mistake: "Die Verwandlung hat mehrere Stadien. Das Ei liegt vor der Raupe.",
    challenge:
        "Welches Stadium liegt beim Schmetterling zwischen Raupe und Falter?",
    answers: ["Puppe", "die Puppe", "Puppenstadium", "das Puppenstadium"],
    answerExplanation: "Zwischen Raupe und Falter liegt das Puppenstadium.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Ei", "Falter", "Schmetterling"],
          message:
              "Das Ei steht am Anfang; der Falter kommt danach. Gesucht ist das Stadium dazwischen."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-science-austria-route",
    grade: 3,
    subject: "Sachunterricht",
    unit: "Österreich-Reise",
    title: "Städte einer Lernreise zuordnen",
    goal:
        "Du verbindest österreichische Städte mit den passenden Bundesländern.",
    steps: [
      WorkshopStep(
          "Eine erfundene Lernroute lesen",
          "Unsere erfundene Lernreise besucht Innsbruck, Salzburg, Linz und Wien. Wir ordnen die Städte den Bundesländern zu.",
          ["Innsbruck → Salzburg → Linz → Wien"]),
      WorkshopStep(
          "Städte und Länder verbinden",
          "Innsbruck liegt in Tirol. Salzburg ist Stadt und Landeshauptstadt des gleichnamigen Bundeslands. Linz ist die Landeshauptstadt Oberösterreichs.",
          [
            "Innsbruck — Tirol",
            "Salzburg — Salzburg",
            "Linz — Oberösterreich"
          ]),
      WorkshopStep(
          "Den letzten Halt einordnen",
          "Wien ist Stadt, Bundesland und Bundeshauptstadt. Die Namen einer Route sagen allein noch nichts über die benötigte Reisezeit aus.",
          ["Wien: Stadt + Bundesland"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Paare auf Karten legen",
          "Schreibe Linz auf eine Stadtkarte und Oberösterreich auf eine Bundeslandkarte. Verbinde die beiden und vergleiche mit Innsbruck und Tirol.",
          ["Linz — Oberösterreich", "Innsbruck — Tirol"]),
      WorkshopStep(
          "Nach dem Halt fragen",
          "Stelle dir vor, Lumo steht bei der Karte Linz. Suche dazu das Bundesland, nicht den nächsten Halt der Route.",
          ["gesucht: Bundesland"]),
    ],
    mistake:
        "Ein Stadtname und ein Bundeslandname können verschieden sein. Lies das passende Paar.",
    challenge: "Lumo besucht Linz. In welchem Bundesland liegt diese Stadt?",
    answers: ["Oberösterreich", "Oberoesterreich"],
    answerExplanation:
        "Linz liegt in Oberösterreich und ist dessen Landeshauptstadt.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Niederösterreich", "Niederoesterreich", "Tirol"],
          message:
              "Niederösterreich hat St. Pölten als Landeshauptstadt; Innsbruck gehört zu Tirol. Linz gehört zu Oberösterreich."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-science-ecosystem",
    grade: 4,
    subject: "Sachunterricht",
    unit: "Ökosysteme",
    title: "Lebewesen und Umwelt zusammen betrachten",
    goal:
        "Du unterscheidest lebende Bestandteile eines Ökosystems von unbelebten Umweltbedingungen.",
    steps: [
      WorkshopStep(
          "Den Lebensraum betrachten",
          "In einem Teich leben zum Beispiel Wasserpflanzen, Tiere und sehr kleine Lebewesen. Zum Lebensraum gehören auch Wasser, Licht und Temperatur.",
          ["Lebewesen", "Wasser", "Licht", "Temperatur"]),
      WorkshopStep(
          "Zusammenhänge erkennen",
          "Pflanzen nutzen Licht; Tiere benötigen passende Lebensbedingungen und Nahrung. Ein Ökosystem umfasst das Zusammenspiel der Lebewesen mit ihrer Umwelt.",
          ["Lebewesen ↔ Umwelt"]),
      WorkshopStep(
          "Lebend und unbelebt trennen",
          "Ein Frosch ist ein Lebewesen. Sonnenlicht ist kein Lebewesen, beeinflusst aber den Lebensraum. Unbelebt bedeutet nicht unwichtig.",
          ["Frosch: lebend", "Sonnenlicht: unbelebt"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Zwei Gruppen bilden",
          "Lege die Karten Frosch und Wasserpflanze zur Gruppe Lebewesen. Lege Licht und Temperatur zu den unbelebten Umweltbedingungen.",
          ["Lebewesen", "Umweltbedingungen"]),
      WorkshopStep(
          "Eine Veränderung durchdenken",
          "Stelle dir vor, über einen längeren Zeitraum erreicht weniger Licht den Teich. Überlege, welche Pflanzen davon betroffen sein könnten. Das ist eine begründete Frage, kein fertiges Messergebnis.",
          ["Weniger Licht: Was könnte sich ändern?"]),
    ],
    mistake: "Unbelebte Bestandteile können für Lebewesen sehr wichtig sein.",
    challenge:
        "Was ist eine unbelebte Umweltbedingung: Sonnenlicht oder Frosch?",
    answers: ["Sonnenlicht", "das Sonnenlicht", "Licht"],
    answerExplanation:
        "Sonnenlicht ist kein Lebewesen. Es wirkt als Umweltbedingung auf Lebewesen im Teich.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Frosch", "der Frosch"],
          message:
              "Der Frosch ist ein Tier und damit ein Lebewesen. Gesucht ist die unbelebte Bedingung."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-science-history-timeline",
    grade: 4,
    subject: "Sachunterricht",
    unit: "Geschichte",
    title: "Drei historische Ereignisse zeitlich ordnen",
    goal:
        "Du liest eine einfache Zeitleiste und trennst Ereignis und Jahreszahl.",
    steps: [
      WorkshopStep(
          "Jahreszahl und Ereignis verbinden",
          "1918 wurde in Österreich die Erste Republik ausgerufen. Die Jahreszahl hilft, dieses Ereignis zeitlich einzuordnen.",
          ["1918: Erste Republik ausgerufen"]),
      WorkshopStep(
          "Spätere Ereignisse ergänzen",
          "1955 wurde der österreichische Staatsvertrag unterzeichnet. 1995 trat Österreich der Europäischen Union bei. Das sind unterschiedliche Ereignisse.",
          ["1955: Staatsvertrag unterzeichnet", "1995: EU-Beitritt"]),
      WorkshopStep(
          "Die Reihenfolge prüfen",
          "Auf der Zeitleiste steht 1918 vor 1955 und 1955 vor 1995. Diese drei Punkte sind ein Ausschnitt und erzählen nicht die ganze Geschichte Österreichs.",
          ["1918 → 1955 → 1995"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Jahreskarten sortieren",
          "Lege die Karten 1995, 1918 und 1955 von der kleinsten zur größten Jahreszahl. Ergänze danach die Ereignisnamen.",
          ["früher → später"]),
      WorkshopStep(
          "Mit Quellen arbeiten",
          "Die Ereignisse lassen sich in historischen Dokumenten und Erklärungen des österreichischen Parlaments nachlesen. Eine Zeitleiste ist eine geordnete Darstellung dieser Informationen.",
          ["Quelle → Datum → Einordnung"]),
    ],
    mistake:
        "Eine spätere Jahreszahl macht ein Ereignis nicht wichtiger. Gefragt ist nur die zeitliche Reihenfolge.",
    challenge: "Welches Jahr liegt am frühesten: 1918, 1955 oder 1995?",
    answers: ["1918"],
    answerExplanation:
        "1918 ist die kleinste der drei Jahreszahlen und liegt deshalb am frühesten.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["1955", "1995"],
          message:
              "Beide Jahreszahlen liegen nach 1918. Ordne die Zahlen aufsteigend."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-science-austria-geography",
    grade: 4,
    subject: "Sachunterricht",
    unit: "Geografie Österreich",
    title: "Staat, Bundesland und Richtung unterscheiden",
    goal:
        "Du erkennst Österreichs Nachbarstaaten als andere Staaten und liest eine einfache Kartenrichtung.",
    steps: [
      WorkshopStep(
          "Die Größenebenen trennen",
          "Niederösterreich ist ein Bundesland innerhalb Österreichs. Deutschland ist ein anderer Staat und grenzt an Österreich.",
          [
            "Österreich enthält Niederösterreich",
            "Deutschland ist Nachbarstaat"
          ]),
      WorkshopStep(
          "Nachbarstaaten kennenlernen",
          "An Österreich grenzen Deutschland, Tschechien, die Slowakei, Ungarn, Slowenien, Italien, die Schweiz und Liechtenstein.",
          ["8 Nachbarstaaten"]),
      WorkshopStep(
          "Eine Karte bewusst lesen",
          "Auf einer eingenordeten Beispielkarte zeigt oben nach Norden und rechts nach Osten. Prüfe immer den Nordpfeil; nicht jede gedrehte Karte hat Norden oben.",
          ["Nordpfeil prüfen", "Norden ↑", "Osten →"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Zwei Kartenarten bilden",
          "Lege Niederösterreich und Tirol zu Bundesländer Österreichs. Lege Deutschland und Italien zu Nachbarstaaten.",
          ["Bundesland", "Nachbarstaat"]),
      WorkshopStep(
          "Die Blickrichtung prüfen",
          "Drehe eine selbst gezeichnete Karte auf dem Tisch. Der eingezeichnete Nordpfeil dreht sich mit; Norden bleibt nicht automatisch am oberen Papierrand.",
          ["Karte gedreht → Nordpfeil beachten"]),
    ],
    mistake: "Unterscheide einen Teil Österreichs von einem anderen Staat.",
    challenge:
        "Welche Angabe bezeichnet einen Nachbarstaat Österreichs: Deutschland oder Niederösterreich?",
    answers: ["Deutschland"],
    answerExplanation:
        "Deutschland ist ein Nachbarstaat. Niederösterreich gehört als Bundesland zu Österreich.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Niederösterreich", "Niederoesterreich"],
          message:
              "Niederösterreich liegt innerhalb Österreichs. Gesucht ist der andere Staat."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-science-continents-oceans",
    grade: 4,
    subject: "Sachunterricht",
    unit: "Kontinente und Ozeane",
    title: "Landbereiche und Ozeane unterscheiden",
    goal:
        "Du erkennst Kontinentnamen und Ozeannamen als unterschiedliche geografische Bezeichnungen.",
    steps: [
      WorkshopStep(
          "Das verwendete Schulmodell kennen",
          "Wir verwenden hier ein Schulmodell mit sieben Kontinentbereichen: Europa, Asien, Afrika, Nordamerika, Südamerika, Antarktika und Australien/Ozeanien. Andere Einteilungen fassen Bereiche anders zusammen.",
          [
            "Europa",
            "Asien",
            "Afrika",
            "Nordamerika",
            "Südamerika",
            "Antarktika",
            "Australien/Ozeanien"
          ]),
      WorkshopStep(
          "Ozeannamen zuordnen",
          "Der Atlantik, Pazifik, Indische, Arktische und Südliche Ozean bezeichnen große Meeresbereiche. Sie sind Teile eines zusammenhängenden Weltmeers.",
          ["5 benannte Ozeanbereiche", "1 verbundenes Weltmeer"]),
      WorkshopStep(
          "Die Begriffe auseinanderhalten",
          "Europa bezeichnet in unserem Modell einen Kontinentbereich. Atlantik bezeichnet einen Ozean. Österreich liegt in Europa und ist selbst kein Kontinent.",
          ["Österreich: Staat", "Europa: Kontinent", "Atlantik: Ozean"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Namenskarten sortieren",
          "Lege Europa und Afrika zur Gruppe Kontinente. Lege Atlantik und Pazifik zur Gruppe Ozeane.",
          ["Landbereiche", "Meeresbereiche"]),
      WorkshopStep(
          "Die genaue Frage prüfen",
          "Fragt eine Aufgabe nach einem Ozean, suche einen Meeresnamen. Ein Staatenname wie Österreich beantwortet diese Frage nicht.",
          ["Ozean gesucht → Meeresname"]),
    ],
    mistake:
        "Die Zahl und Benennung von Kontinenten hängen von der Einteilung ab; Atlantik ist dabei kein Kontinentname.",
    challenge: "Welcher Name bezeichnet einen Ozean: Atlantik oder Europa?",
    answers: [
      "Atlantik",
      "der Atlantik",
      "Atlantischer Ozean",
      "der Atlantische Ozean"
    ],
    answerExplanation:
        "Der Atlantik ist ein Ozeanbereich. Europa ist im verwendeten Modell ein Kontinent.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["Europa"],
          message:
              "Europa bezeichnet hier Land, keinen Ozean. Suche den Meeresnamen."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-science-diagram-key",
    grade: 4,
    subject: "Sachunterricht",
    unit: "Diagramme lesen",
    title: "Eine Zeichenerklärung im Diagramm nutzen",
    goal:
        "Du übersetzt die Zeichen eines Bilddiagramms in die dargestellte Anzahl.",
    steps: [
      WorkshopStep(
          "Die Legende zuerst lesen",
          "In unserem erfundenen Pflanzendiagramm steht jeder Kreis für zwei Pflanzen. Ein Kreis bedeutet also nicht eine Pflanze.",
          ["● = 2 Pflanzen"]),
      WorkshopStep(
          "Die Daten ablesen",
          "Bei Bohnen stehen drei Kreise, bei Erbsen zwei. Das ergibt sechs Bohnenpflanzen und vier Erbsenpflanzen.",
          ["Bohnen: ● ● ●", "Erbsen: ● ●", "3 × 2 = 6", "2 × 2 = 4"]),
      WorkshopStep(
          "Den Unterschied berechnen",
          "Vergleiche die dargestellten Anzahlen: 6 minus 4 ergibt 2. Der Unterschied von einem Kreis bedeutet hier zwei Pflanzen.",
          ["6 − 4 = 2 Pflanzen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Jedes Zeichen ersetzen",
          "Ersetze auf Papier jeden Kreis gedanklich durch zwei kleine Plättchen. Zähle die beiden Mengen danach.",
          ["3 Zeichen → 6", "2 Zeichen → 4"]),
      WorkshopStep(
          "Direkt mit der Legende prüfen",
          "Ein Kreis Unterschied und zwei Pflanzen pro Kreis ergeben zwei Pflanzen Unterschied. Prüfe das mit der Subtraktion.",
          ["1 × 2 = 2", "6 − 4 = 2"]),
    ],
    mistake:
        "Lies zuerst die Legende. Anzahl der Kreise und Anzahl der Pflanzen sind verschieden.",
    challenge:
        "Ein Kreis steht für 2 Pflanzen. Bohnen haben 3 Kreise, Erbsen 2. Wie viele Bohnenpflanzen gibt es mehr als Erbsenpflanzen?",
    answers: ["2", "zwei", "2 Pflanzen", "zwei Pflanzen"],
    answerExplanation:
        "Ein Kreis Unterschied entspricht zwei Pflanzen. Es sind 6 Bohnenpflanzen und 4 Erbsenpflanzen.",
    responseHints: [
      WorkshopResponseHint(
          answers: ["1", "eins", "1 Pflanze", "eine Pflanze"],
          message:
              "Ein Kreis ist zwar der Zeichenunterschied, steht aber laut Legende für zwei Pflanzen."),
    ],
  ),
];
