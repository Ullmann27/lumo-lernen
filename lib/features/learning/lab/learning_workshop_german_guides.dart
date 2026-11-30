part of 'learning_workshop_catalog.dart';

// Authored German-language guides for the exact existing class/topic catalog.
const _germanWorkshopGuides = <WorkshopGuide>[
  WorkshopGuide(
    id: "guide-g1-german-letter-sound",
    grade: 1,
    subject: "Deutsch",
    unit: "Buchstaben-Lautierung",
    title: "Laute verbinden statt Buchstabennamen aufsagen",
    goal: "Du verbindest einen geschriebenen Buchstaben mit seinem Laut.",
    steps: [
      WorkshopStep(
          "Den Laut hören",
          "Der Buchstabe M kann am Wortanfang den Laut mmm darstellen. Sein Buchstabenname Em ist nicht derselbe wie dieser Laut.",
          ["Laut: mmm", "Name: Em"]),
      WorkshopStep(
          "Laute verbinden",
          "Sprich mmm und aaa ohne lange Pause. Zusammen hörst du ma. So kannst du erste Wörter erlesen.",
          ["m + a → ma"]),
      WorkshopStep(
          "Im Wort entdecken",
          "Maus beginnt mit demselben m-Laut. Beim Lesen hilft der Laut, nicht das Aufsagen von Em–a.",
          ["Maus beginnt mit m"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Den Mund beobachten",
          "Schließe bei mmm sanft die Lippen. Bei aaa öffnest du den Mund. Du brauchst dazu keine Kamera.",
          ["mmm → aaa"]),
      WorkshopStep(
          "Mit einem Wort prüfen",
          "Sprich Mama langsam und höre das m an beiden Silbenanfängen.",
          ["Ma–ma"]),
    ],
    mistake:
        "Unterscheide Laut und Buchstabenname. Gesucht ist der Buchstabe zum genannten Laut.",
    challenge: "Welcher Buchstabe steht am Anfang von Maus? Schreibe M oder S.",
    answers: ["M"],
    answerExplanation: "Maus beginnt mit M und mit dem m-Laut.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["S"],
          message:
              "S gehört nicht zum m-Laut. Vergleiche den Anfang von Maus und Mama."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-german-rhymes",
    grade: 1,
    subject: "Deutsch",
    unit: "Reime",
    title: "Reime am Klang erkennen",
    goal: "Du vergleichst den Klang am Ende zweier Wörter.",
    steps: [
      WorkshopStep(
          "Zwei Wörter sprechen",
          "Sprich Haus und Maus. Ab au klingen beide Enden gleich. Deshalb reimen sie sich.",
          ["Haus", "Maus"]),
      WorkshopStep(
          "Den Anfang wechseln",
          "Der Anfang darf bei einem Reimpaar verschieden sein. Hier ändern sich h und m, der Reimklang aus bleibt.",
          ["H–aus", "M–aus"]),
      WorkshopStep(
          "Nicht nur Buchstaben zählen",
          "Haus und Hand beginnen gleich, reimen sich aber nicht. Entscheidend ist der passende Endklang.",
          ["Haus ≠ Hand"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Ein Satzpaar bilden",
          "Sprich: Im Haus ist eine Maus. Höre auf die Enden der beiden Namenwörter.",
          ["Haus – Maus"]),
      WorkshopStep(
          "Wörter einzeln vergleichen",
          "Halte nach Haus kurz inne und sage dann jedes mögliche Reimwort. Welche Enden klingen gleich?",
          ["sprechen", "vergleichen"]),
    ],
    mistake: "Ein gleicher Anfang ist kein Reim. Höre auf den Endklang.",
    challenge: "Welches Wort reimt sich auf Haus: Maus oder Hand?",
    answers: ["Maus"],
    answerExplanation: "Haus und Maus haben denselben Reimklang aus.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Hand"],
          message:
              "Hand beginnt ähnlich wie Haus, endet aber anders. Maus hat den passenden Endklang."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-german-initial-sound",
    grade: 1,
    subject: "Deutsch",
    unit: "Anfangslaute",
    title: "Den ersten Laut finden",
    goal: "Du hörst auf den Beginn eines gesprochenen Wortes.",
    steps: [
      WorkshopStep(
          "Ein Wort langsam sprechen",
          "Sprich Lama und halte beim ersten Laut kurz an: lll. Der erste Laut ist l.",
          ["lll–ama"]),
      WorkshopStep(
          "Ähnliche Anfänge suchen",
          "Lampe beginnt ebenfalls mit l. Maus beginnt mit m und gehört nicht zu dieser Lautgruppe.",
          ["Lama", "Lampe", "Maus"]),
      WorkshopStep(
          "Laut und Stelle verbinden",
          "Anfang bedeutet ganz vorn. Ein Laut in der Mitte zählt für diese Frage nicht.",
          ["erste Stelle"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Ein Zeichen legen",
          "Lege eine Karte mit L hin. Nenne Lama und Lampe dazu.",
          ["L → Lama, Lampe"]),
      WorkshopStep(
          "Nur den Anfang verlängern",
          "Ziehe den ersten Laut von Lama ein wenig: lllama. Du hörst l, bevor der Rest kommt.",
          ["lll…"]),
    ],
    mistake: "Achte auf den allerersten Laut, nicht auf einen späteren Laut.",
    challenge: "Welcher Laut steht am Anfang von Maus? Schreibe m oder l.",
    answers: ["m"],
    answerExplanation: "Maus beginnt mit dem m-Laut.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["l"],
          message:
              "Der l-Laut beginnt Lama. Sprich Maus langsam und höre den ersten Laut."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-german-final-sound",
    grade: 1,
    subject: "Deutsch",
    unit: "Endlaute",
    title: "Bis zum letzten Laut zuhören",
    goal: "Du unterscheidest Anfang und Ende eines Wortes.",
    steps: [
      WorkshopStep("Das Wort ganz sprechen",
          "Sprich Bus langsam. Ganz am Ende hörst du sss.", ["Bu–sss"]),
      WorkshopStep(
          "Die Position beachten",
          "B steht am Anfang. Der s-Laut kommt zuletzt. Beides gehört zum Wort, aber an verschiedene Stellen.",
          ["Anfang: b", "Ende: s"]),
      WorkshopStep(
          "Mit einem zweiten Wort vergleichen",
          "Auch Maus endet mit s. Bus und Maus haben also denselben Endlaut.",
          ["Bus → s", "Maus → s"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Den letzten Laut verlängern",
          "Sage Bussss und lass den letzten Laut einen Moment länger klingen.",
          ["Bussss"]),
      WorkshopStep(
          "Anfang und Ende zeigen",
          "Zeige bei b nach links und bei s nach rechts. Rechts ist hier das Wortende.",
          ["b … s"]),
    ],
    mistake:
        "Gesucht ist der letzte hörbare Laut. Lies und sprich bis zum Ende.",
    challenge: "Welchen Laut hörst du am Ende von Bus? Schreibe b oder s.",
    answers: ["s"],
    answerExplanation: "Bus endet mit dem s-Laut; b steht am Anfang.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["b"],
          message: "B ist der Anfang. Sprich weiter bis zum letzten Laut sss."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-german-word-picture",
    grade: 1,
    subject: "Deutsch",
    unit: "Wort-Bild-Zuordnung",
    title: "Ein Wort benennt ein Bild",
    goal: "Du prüfst, welches Wort zum beschriebenen Bild gehört.",
    steps: [
      WorkshopStep(
          "Das Motiv nennen",
          "Ein Bild zeigt einen Hund. Sprich Hund und stelle dir das ganze Tier vor.",
          ["Bild: Hund"]),
      WorkshopStep(
          "Das Wort lesen",
          "Lies Hund vom ersten bis zum letzten Buchstaben. Der Name gehört zum Tier.",
          ["H–u–n–d"]),
      WorkshopStep(
          "Ähnliche Wörter vergleichen",
          "Hand sieht ähnlich aus, nennt aber einen Körperteil. Es passt nicht zum Hundebild.",
          ["Hund: Tier", "Hand: Körperteil"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Eine Zeichnung nutzen",
          "Zeichne einen Hund oder suche ein vorhandenes Tierbild. Lege die Wortkarte Hund dazu.",
          ["Hund + Tierbild"]),
      WorkshopStep(
          "Den Unterschied erklären",
          "Zeige auf den unterschiedlichen Buchstaben in Hund und Hand. Der Austausch verändert das Wort.",
          ["u ≠ a"]),
    ],
    mistake:
        "Prüfe die Bedeutung und alle Buchstaben. Ein ähnliches Wort kann etwas anderes bezeichnen.",
    challenge:
        "Das beschriebene Bild zeigt einen Hund. Welches Wort passt: Hund oder Hand?",
    answers: ["Hund", "der Hund"],
    answerExplanation: "Hund nennt das Tier; Hand nennt einen Körperteil.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Hand"],
          message: "Hand ist ein Körperteil. Der Tiername enthält u: Hund."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-german-first-sentence",
    grade: 1,
    subject: "Deutsch",
    unit: "Erste Sätze",
    title: "Wörter erzählen zusammen etwas",
    goal: "Du liest einen kurzen Satz und findest seine Handlung.",
    steps: [
      WorkshopStep(
          "Den Satz lesen",
          "Lies: Die Katze schläft. Drei Wörter erzählen zusammen etwas über die Katze.",
          ["Die | Katze | schläft."]),
      WorkshopStep(
          "Die Handlung finden",
          "Frage: Was tut die Katze? Das Wort schläft beantwortet die Frage.",
          ["Katze → schläft"]),
      WorkshopStep(
          "Abstände behalten",
          "Zwischen den Wörtern bleibt ein Abstand. Der Punkt zeigt das Ende des Satzes.",
          ["Wortabstände", "Punkt"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Die Handlung vorspielen",
          "Stelle Schlafen dar und sage den ganzen Satz dazu.",
          ["Die Katze schläft."]),
      WorkshopStep(
          "Ein Wort austauschen",
          "Mit läuft entsteht Die Katze läuft. Ein einziges Wort verändert die Handlung.",
          ["schläft → läuft"]),
    ],
    mistake: "Gesucht ist die Handlung, nicht der Name des Tieres.",
    challenge:
        "Lies: Der Hund bellt. Welches Wort sagt, was der Hund tut? Schreibe ein Wort.",
    answers: ["bellt"],
    answerExplanation: "Bellt beschreibt die Handlung des Hundes.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Hund", "Der"],
          message:
              "Hund nennt das Tier. Lies das letzte Wort: Es sagt, was der Hund tut."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-german-article",
    grade: 1,
    subject: "Deutsch",
    unit: "Artikel",
    title: "Der, die oder das?",
    goal: "Du verbindest ein Namenwort mit seinem bestimmten Begleiter.",
    steps: [
      WorkshopStep(
          "Wörter mit Begleiter lernen",
          "Wir sagen der Ball, die Sonne und das Haus. Lerne den Begleiter gleich mit dem Namenwort.",
          ["der Ball", "die Sonne", "das Haus"]),
      WorkshopStep(
          "Den Begleiter erkennen",
          "Der, die und das stehen hier vor einem Namenwort. Sie heißen bestimmte Artikel oder Begleiter.",
          ["der", "die", "das"]),
      WorkshopStep(
          "Ein bekanntes Paar merken",
          "Das Buch gehört als Wortpaar zusammen. Der Begleiter sagt nichts darüber, wem das Buch gehört.",
          ["das Buch"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Wortpaare sprechen",
          "Sprich die vollständigen Paare, nicht nur den einzelnen Begleiter.",
          ["der Ball", "das Buch"]),
      WorkshopStep(
          "Eine Karte abdecken",
          "Decke in das Buch den Begleiter ab und erinnere dich an das Paar.",
          ["___ Buch"]),
    ],
    mistake:
        "Wähle den passenden Begleiter zum vorgegebenen Namenwort in der Einzahl.",
    challenge:
        "Welcher Begleiter gehört hier in die Einzahl: ___ Buch? Schreibe der, die oder das.",
    answers: ["das"],
    answerExplanation: "In der Einzahl heißt es das Buch.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["der", "die"],
          message:
              "Die Bücher wäre Mehrzahl. Hier ist ein einzelnes Buch gemeint: das Buch."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-german-word-detective",
    grade: 1,
    subject: "Deutsch",
    unit: "Wortdetektiv",
    title: "Buchstaben genau untersuchen",
    goal: "Du prüfst eine ausdrücklich genannte Eigenschaft eines Wortes.",
    steps: [
      WorkshopStep(
          "Die Suchregel lesen",
          "Die Regel lautet: Finde ein Wort mit vier Buchstaben. Maus hat M, a, u und s.",
          ["M | a | u | s"]),
      WorkshopStep(
          "Jeden Buchstaben einmal zählen",
          "Maus hat vier Buchstaben. Die beiden Buchstaben a und u werden einzeln gezählt, auch wenn sie zusammen einen Laut bilden.",
          ["4 Buchstaben"]),
      WorkshopStep(
          "Mit einem längeren Wort vergleichen",
          "Blume hat fünf Buchstaben. Für diese Suchregel passt Maus.",
          ["Maus: 4", "Blume: 5"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Für jeden Buchstaben einen Stein legen",
          "Lege beim Lesen von Maus vier kleine Steine hin. Ein Stein steht für einen Buchstaben.",
          ["M a u s → 4 Steine"]),
      WorkshopStep(
          "Die Frage kontrollieren",
          "Hier zählen wir Buchstaben, nicht Silben. Maus hat eine Silbe, aber vier Buchstaben.",
          ["1 Silbe", "4 Buchstaben"]),
    ],
    mistake: "Prüfe, ob die Aufgabe nach Buchstaben oder Silben fragt.",
    challenge: "Welches Wort hat vier Buchstaben: Maus oder Blume?",
    answers: ["Maus"],
    answerExplanation: "Maus hat vier Buchstaben. Blume hat fünf.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Blume"],
          message: "Zähle B, l, u, m, e einzeln: Das sind fünf Buchstaben."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-german-syllable-riddle",
    grade: 1,
    subject: "Deutsch",
    unit: "Silbenrätsel",
    title: "Aus Silben ein Wort bauen",
    goal: "Du ordnest vorgegebene Sprechstücke zu einem bekannten Wort.",
    steps: [
      WorkshopStep(
          "Die Teile sprechen",
          "Sprich Ba, na und ne einzeln. Jedes Stück ist eine Silbe des gesuchten Wortes.",
          ["Ba", "na", "ne"]),
      WorkshopStep(
          "Richtig anordnen",
          "In der Reihenfolge Ba–na–ne entsteht Banane. Ein Vertauschen verändert den Klang.",
          ["Ba → na → ne"]),
      WorkshopStep(
          "Das ganze Wort prüfen",
          "Sprich Banane ohne Trennpausen. Es ist der Name einer Frucht.",
          ["Banane"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Drei Karten legen",
          "Schreibe jede Silbe auf eine Karte und schiebe sie zur richtigen Reihenfolge zusammen.",
          ["Ba | na | ne"]),
      WorkshopStep(
          "Silben klatschen",
          "Klatsche bei Ba, na und ne jeweils einmal. So vergisst du kein Sprechstück.",
          ["drei Klatscher"]),
    ],
    mistake:
        "Benutze alle vorgegebenen Silben genau einmal und behalte die passende Reihenfolge.",
    challenge:
        "Welches Wort entsteht aus Ba–na–ne? Schreibe es ohne Trennstriche.",
    answers: ["Banane"],
    answerExplanation: "Die drei Silben ergeben zusammen Banane.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Bank", "Ba-na-ne"],
          message:
              "Schreibe die drei Silben als ein ganzes Wort zusammen: Banane."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-german-article-riddle",
    grade: 1,
    subject: "Deutsch",
    unit: "Begleiter-Rätsel",
    title: "Den Begleiter mit dem Namenwort prüfen",
    goal: "Du wählst einen Begleiter für ein bestimmtes Wort.",
    steps: [
      WorkshopStep(
          "Ein bekanntes Paar hören",
          "Sprich die Blume. Die ist hier der Begleiter zum Namenwort Blume.",
          ["die Blume"]),
      WorkshopStep(
          "Mit anderen Paaren vergleichen",
          "Der Baum und das Blatt haben andere Begleiter. Der gemeinsame Gartenort bestimmt den Begleiter nicht.",
          ["der Baum", "das Blatt"]),
      WorkshopStep(
          "Das ganze Paar merken",
          "Prüfe immer das vollständige Wortpaar. Blume steht in dieser Aufgabe in der Einzahl.",
          ["eine Blume → die Blume"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Gartenkarten nutzen",
          "Schreibe Baum, Blatt und Blume auf Karten. Lege jeweils den gelernten Begleiter dazu.",
          ["der | Baum", "das | Blatt", "die | Blume"]),
      WorkshopStep(
          "Laut oder leise prüfen",
          "Sprich die Blume einmal vollständig. Übertrage danach nur den Begleiter in die Lücke.",
          ["die Blume → die"]),
    ],
    mistake:
        "Wähle nach dem genauen Namenwort, nicht nach seinem Thema oder Aussehen.",
    challenge:
        "Ergänze den bestimmten Begleiter: ___ Blume. Schreibe der, die oder das.",
    answers: ["die"],
    answerExplanation: "In der Einzahl heißt es die Blume.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["der", "das"],
          message:
              "Der Baum und das Blatt sind andere Wortpaare. Hier passt die Blume."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-german-opposite-story",
    grade: 1,
    subject: "Deutsch",
    unit: "Gegenteil-Geschichten",
    title: "Gegensätze in einer kleinen Geschichte",
    goal: "Du vergleichst zwei ausdrücklich gegensätzliche Eigenschaften.",
    steps: [
      WorkshopStep(
          "Die Situation lesen",
          "Ein Becher fühlt sich warm an, ein anderer kalt. Warm und kalt sind hier Gegensätze.",
          ["warm ↔ kalt"]),
      WorkshopStep(
          "Die Eigenschaft austauschen",
          "Wenn aus warm kalt wird, ändert sich die Temperaturbeschreibung. Das Wort Becher bleibt gleich.",
          ["warmer Becher", "kalter Becher"]),
      WorkshopStep(
          "Die gesuchte Beziehung nutzen",
          "Ein anderes Wort wie rund wäre auch eine Eigenschaft, aber kein Temperaturgegensatz zu warm.",
          ["Temperatur: warm / kalt"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Zwei Karten zuordnen",
          "Lege warm und kalt gegenüber. Benutze keine heißen Gegenstände; die Wortkarten reichen.",
          ["warm | kalt"]),
      WorkshopStep(
          "Mit einem Satz prüfen",
          "Ergänze: Dieser ist warm, jener ist kalt. So hörst du den Gegensatz im Zusammenhang.",
          ["warm – kalt"]),
    ],
    mistake: "Gesucht ist eine gegenteilige Eigenschaft derselben Art.",
    challenge: "Welches Wort ist hier der Gegensatz zu warm: kalt oder rund?",
    answers: ["kalt"],
    answerExplanation:
        "Kalt ist der Temperaturgegensatz zu warm. Rund beschreibt eine Form.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["rund"],
          message:
              "Rund sagt etwas über die Form. Der Temperaturgegensatz lautet kalt."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-german-plural",
    grade: 2,
    subject: "Deutsch",
    unit: "Einzahl und Mehrzahl",
    title: "Aus einem werden mehrere",
    goal: "Du bildest die Mehrzahl eines vertrauten Namenwortes.",
    steps: [
      WorkshopStep(
          "Einzahl erkennen",
          "Ein Ball ist ein einzelner Gegenstand. Dafür verwenden wir die Einzahl Ball.",
          ["ein Ball"]),
      WorkshopStep(
          "Die Mehrzahl bilden",
          "Bei mehreren heißt es Bälle. Dabei wird a zu ä und e kommt dazu.",
          ["Ball → Bälle"]),
      WorkshopStep(
          "Nicht immer dieselbe Endung wählen",
          "Kind wird zu Kinder und Hund zu Hunde. Lerne die Mehrzahl am vollständigen Wort.",
          ["Kind → Kinder", "Hund → Hunde"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Mengen gegenüberstellen",
          "Zeichne einen Ball und daneben drei Bälle. Beschrifte beide Bilder.",
          ["1 Ball", "3 Bälle"]),
      WorkshopStep(
          "Die Form im Satz prüfen",
          "Sprich: Hier liegt ein Ball. Hier liegen drei Bälle.",
          ["ein Ball", "drei Bälle"]),
    ],
    mistake:
        "Die Mehrzahl kann auch einen Umlaut brauchen. Hänge nicht immer nur ein s an.",
    challenge: "Ergänze: ein Ball – zwei ___. Schreibe das fehlende Wort.",
    answers: ["Bälle"],
    answerExplanation: "Die Mehrzahl von Ball lautet Bälle.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Balle", "Balls", "Ball"],
          message: "Aus a wird ä und ein e kommt dazu: Bälle."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-german-diminutive",
    grade: 2,
    subject: "Deutsch",
    unit: "Verkleinerungsform",
    title: "Mit chen wird etwas klein",
    goal: "Du bildest eine Verkleinerungsform mit der vorgegebenen Endung.",
    steps: [
      WorkshopStep(
          "Die Bedeutung entdecken",
          "Ein Häuschen ist ein kleines Haus. Die Endung chen bildet hier die Verkleinerungsform.",
          ["Haus → Häuschen"]),
      WorkshopStep(
          "Den Umlaut beachten",
          "Bei Haus verändert sich au zu äu. Es heißt Häuschen, nicht Hauschen.",
          ["au → äu"]),
      WorkshopStep(
          "Den Begleiter prüfen",
          "Verkleinerungsformen mit chen haben den Begleiter das: das Häuschen, das Hündchen.",
          ["das Häuschen", "das Hündchen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Wortteile zusammenlegen",
          "Lege Häus und chen als Karten zusammen. Lies das ganze Wort.",
          ["Häus + chen"]),
      WorkshopStep(
          "Bedeutung erklären",
          "Erkläre Häuschen mit kleines Haus. So prüfst du, ob die neue Form noch zum Grundwort gehört.",
          ["Häuschen = kleines Haus"]),
    ],
    mistake: "Achte auf die verlangte Endung chen und auf den Umlaut.",
    challenge: "Bilde aus Haus die Verkleinerungsform mit chen.",
    answers: ["Häuschen", "das Häuschen"],
    answerExplanation:
        "Haus wird mit chen zu Häuschen; au verändert sich zu äu.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Hauschen", "Häuser"],
          message:
              "Häuser ist die Mehrzahl. Gesucht ist die kleine Form mit chen: Häuschen."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-german-opposites",
    grade: 2,
    subject: "Deutsch",
    unit: "Gegenteile",
    title: "Eine Eigenschaft umkehren",
    goal: "Du findest ein passendes Gegensatzpaar im genannten Zusammenhang.",
    steps: [
      WorkshopStep(
          "Den Zusammenhang lesen",
          "Eine Brücke kann breit oder schmal sein. Diese Wörter vergleichen ihre Breite.",
          ["breit ↔ schmal"]),
      WorkshopStep(
          "Dieselbe Eigenschaft vergleichen",
          "Kurz vergleicht die Länge, nicht die Breite. Für den Gegensatz zu breit brauchen wir schmal.",
          ["Breite: breit / schmal", "Länge: lang / kurz"]),
      WorkshopStep(
          "Im Satz prüfen",
          "Lies: Dieser Weg ist breit, jener Weg ist schmal. Beide Wörter passen zur gleichen Eigenschaft.",
          ["breiter Weg", "schmaler Weg"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Zwei Wege zeichnen",
          "Zeichne zwei gleich lange Wege, einen breit und einen schmal. So ändert sich nur die Breite.",
          ["gleiche Länge", "andere Breite"]),
      WorkshopStep(
          "Die passende Frage stellen",
          "Wie breit ist der Weg? Diese Frage führt zum richtigen Gegensatzpaar.",
          ["Wie breit?"]),
    ],
    mistake:
        "Vergleiche dieselbe Eigenschaft. Breite und Länge sind unterschiedliche Merkmale.",
    challenge: "Welches Wort ist der Gegensatz zu breit: schmal oder kurz?",
    answers: ["schmal"],
    answerExplanation:
        "Schmal ist der Gegensatz zu breit. Kurz gehört zur Länge.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["kurz"],
          message:
              "Kurz beschreibt Länge. Hier vergleichen wir die Breite: breit und schmal."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-german-categories",
    grade: 2,
    subject: "Deutsch",
    unit: "Oberbegriffe",
    title: "Viele Wörter unter einem Dach",
    goal: "Du findest einen gemeinsamen Oberbegriff.",
    steps: [
      WorkshopStep(
          "Die Einzelwörter lesen",
          "Apfel, Birne und Banane sind verschiedene Früchte. In der Küche fassen wir sie als Obst zusammen.",
          ["Apfel", "Birne", "Banane"]),
      WorkshopStep(
          "Den Oberbegriff erkennen",
          "Obst ist der gemeinsame Oberbegriff. Er nennt die Gruppe statt eines einzelnen Beispiels.",
          ["Obst"]),
      WorkshopStep(
          "Gruppe und Beispiel unterscheiden",
          "Apfel ist ein Beispiel für Obst. Obst ist kein einzelner Apfel.",
          ["Gruppe → Beispiel"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Eine Sortierfläche zeichnen",
          "Schreibe Obst oben auf ein Blatt und ordne Apfel, Birne und Banane darunter an.",
          ["Obst: Apfel, Birne, Banane"]),
      WorkshopStep(
          "Mit einem Gegenbeispiel prüfen",
          "Ein Sessel ist kein Obst. Er passt nicht unter diesen Oberbegriff.",
          ["Sessel ≠ Obst"]),
    ],
    mistake:
        "Gesucht ist der Name der ganzen Gruppe, nicht eines ihrer Beispiele.",
    challenge:
        "Welcher Oberbegriff passt zu Hund, Katze und Pferd: Tiere oder Möbel?",
    answers: ["Tiere"],
    answerExplanation:
        "Hund, Katze und Pferd sind Tiere. Möbel ist ein anderer Oberbegriff.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Möbel", "Hund"],
          message:
              "Hund ist nur ein Beispiel. Der gemeinsame Oberbegriff aller drei lautet Tiere."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-german-nouns",
    grade: 2,
    subject: "Deutsch",
    unit: "Namenwoerter",
    title: "Namenwörter finden",
    goal: "Du erkennst ein Namenwort und seine Großschreibung.",
    steps: [
      WorkshopStep(
          "Dinge und Lebewesen benennen",
          "Hund, Kind und Tisch sind Namenwörter. Sie heißen auch Nomen.",
          ["Hund", "Kind", "Tisch"]),
      WorkshopStep(
          "Mit einem Begleiter prüfen",
          "Der Hund, das Kind und der Tisch sind passende Wortgruppen. Ein Begleiter kann beim Erkennen helfen.",
          ["der Hund", "das Kind", "der Tisch"]),
      WorkshopStep(
          "Auch Gefühle benennen",
          "Auch Freude ist ein Nomen, obwohl du sie nicht anfassen kannst. Namenwörter beginnen groß.",
          ["die Freude"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Ein Wort in einen Satz setzen",
          "Lies: Der Hund schläft. Hund benennt das Tier; schläft beschreibt hier seine Tätigkeit.",
          ["Hund → Name", "schläft → Verb"]),
      WorkshopStep(
          "Die Wortgruppe sprechen",
          "Sprich der Tisch und suche den großen Anfang des Namenworts.",
          ["der Tisch"]),
    ],
    mistake:
        "Nicht nur anfassbare Dinge haben Namenwörter. Prüfe Bedeutung und Wortgruppe.",
    challenge: "Welches Wort ist ein Namenwort: Tisch, laufen oder leise?",
    answers: ["Tisch"],
    answerExplanation: "Tisch benennt einen Gegenstand und ist ein Nomen.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["laufen", "leise"],
          message:
              "Laufen ist hier ein Verb, leise beschreibt eine Eigenschaft. Tisch ist das gesuchte Namenwort."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-german-verbs",
    grade: 2,
    subject: "Deutsch",
    unit: "Tunwoerter",
    title: "Was geschieht?",
    goal: "Du erkennst ein Verb für eine beschriebene Tätigkeit.",
    steps: [
      WorkshopStep(
          "Die Handlung beobachten",
          "Lies: Mia malt. Malt sagt, was Mia tut. Die Grundform heißt malen.",
          ["Mia malt.", "malen"]),
      WorkshopStep(
          "Weitere Tätigkeiten nennen",
          "Laufen, lesen und springen sind ebenfalls Verben. Verben können Handlungen und auch Zustände beschreiben.",
          ["laufen", "lesen", "springen"]),
      WorkshopStep(
          "Person und Verb verbinden",
          "Bei ich heißt es ich male, bei Mia heißt es Mia malt. Das Verb passt sich der Person an.",
          ["ich male", "Mia malt"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Eine Handlung darstellen",
          "Stelle Malen ohne Stift dar. Nenne zuerst malen, dann den Satz Ich male.",
          ["malen → Ich male."]),
      WorkshopStep(
          "Im Satz suchen",
          "Frage zu Mia malt: Was tut Mia? Die Antwort führt zum Verb malt.",
          ["Was tut sie?"]),
    ],
    mistake:
        "Gesucht ist das Wort für die Tätigkeit, nicht die handelnde Person.",
    challenge: "Welches Wort ist ein Tunwort: lesen, Buch oder schön?",
    answers: ["lesen"],
    answerExplanation: "Lesen ist ein Verb und bezeichnet hier eine Tätigkeit.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Buch", "schön"],
          message:
              "Buch ist ein Nomen, schön eine Eigenschaft. Lesen ist das gesuchte Verb."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-german-adjectives",
    grade: 2,
    subject: "Deutsch",
    unit: "Wiewoerter",
    title: "Wie ist etwas?",
    goal: "Du erkennst ein Wort, das eine Eigenschaft beschreibt.",
    steps: [
      WorkshopStep(
          "Ein Ding beschreiben",
          "Lies: Der Ball ist rund. Rund sagt, wie der Ball ist.",
          ["Ball → rund"]),
      WorkshopStep(
          "Eigenschaften vergleichen",
          "Ein Ball kann rot oder blau sein. Diese Wörter beschreiben Farben als Eigenschaften.",
          ["rot", "blau"]),
      WorkshopStep(
          "Die Frage nutzen",
          "Frage Wie ist der Ball? Auf diese Frage passt rund. Ball selbst nennt den Gegenstand.",
          ["Wie? rund"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Einen Gegenstand betrachten",
          "Beschreibe einen ungefährlichen Alltagsgegenstand nach Farbe oder Form.",
          ["Farbe", "Form"]),
      WorkshopStep(
          "Wortarten gegenüberstellen",
          "Ball benennt, rollen beschreibt eine Tätigkeit und rund eine Eigenschaft.",
          ["Ball / rollen / rund"]),
    ],
    mistake:
        "Ein Namenwort und eine Tätigkeit beantworten nicht dieselbe Frage wie eine Eigenschaft.",
    challenge:
        "Welches Wort beschreibt eine Eigenschaft: weich, Kissen oder schlafen?",
    answers: ["weich"],
    answerExplanation:
        "Weich beschreibt eine Eigenschaft, zum Beispiel die eines Kissens.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Kissen", "schlafen"],
          message:
              "Kissen benennt einen Gegenstand und schlafen eine Tätigkeit. Wie ist das Kissen? Weich."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-german-compounds",
    grade: 2,
    subject: "Deutsch",
    unit: "Wörter zusammensetzen",
    title: "Zwei Wörter ergeben ein neues",
    goal: "Du setzt passende Wörter zusammen und erklärst das Ergebnis.",
    steps: [
      WorkshopStep(
          "Die Teile lesen",
          "Haus und Tür sind zwei Namenwörter. Zusammen ergeben sie Haustür.",
          ["Haus", "Tür"]),
      WorkshopStep(
          "Zusammenschreiben",
          "Die Teile werden zu einem Wort verbunden. In der Mitte steht kein Leerzeichen.",
          ["Haus + Tür = Haustür"]),
      WorkshopStep(
          "Die Bedeutung erklären",
          "Eine Haustür ist eine Tür an einem Haus. Der letzte Teil bestimmt hier, was der Gegenstand ist.",
          ["Haustür → Tür"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Wortkarten zusammenschieben",
          "Schiebe die Karte Haus direkt vor Tür. Schreibe anschließend Haustür als ein Wort.",
          ["Haus|tür"]),
      WorkshopStep(
          "Den Satz ergänzen",
          "Sprich: Ich öffne die Haustür. Der Satz zeigt, was das zusammengesetzte Wort bedeutet.",
          ["Ich öffne die Haustür."]),
    ],
    mistake:
        "Behalte die Reihenfolge bei und schreibe das zusammengesetzte Wort zusammen.",
    challenge: "Verbinde Schul und Tasche zu einem Wort.",
    answers: ["Schultasche", "die Schultasche"],
    answerExplanation: "Schul und Tasche werden zu Schultasche verbunden.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Taschenschul", "Schul Tasche"],
          message:
              "Das gesuchte Namenwort beginnt mit Schul und endet mit tasche, ohne Leerzeichen."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-german-word-class-hunt",
    grade: 2,
    subject: "Deutsch",
    unit: "Wortarten-Jagd",
    title: "Drei Wortarten auseinanderhalten",
    goal: "Du ordnest ein Wort nach seiner Aufgabe ein.",
    steps: [
      WorkshopStep(
          "Drei Wörter vergleichen",
          "Hund, rennen und schnell gehören zu unterschiedlichen Wortarten.",
          ["Hund", "rennen", "schnell"]),
      WorkshopStep(
          "Passende Fragen stellen",
          "Hund benennt ein Tier. Rennen ist eine Tätigkeit. Schnell beschreibt, wie etwas ist oder geschieht.",
          ["Nomen", "Verb", "Adjektiv"]),
      WorkshopStep(
          "Die gesuchte Wortart finden",
          "Wenn die Aufgabe nach einem Verb fragt, wählst du rennen.",
          ["Verb → rennen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Drei Ablageplätze nutzen",
          "Lege die Überschriften Namenwort, Tunwort und Wiewort auf den Tisch und ordne die Beispiele zu.",
          ["Hund | rennen | schnell"]),
      WorkshopStep(
          "Einen Satz bilden",
          "Lies: Der Hund kann schnell rennen. Jedes Wort hat seine eigene Aufgabe im Satz.",
          ["Der Hund kann schnell rennen."]),
    ],
    mistake:
        "Prüfe zuerst die gesuchte Wortart. Ein Wort kann gut zum Thema passen und trotzdem zur falschen Wortart gehören.",
    challenge: "Welches Wort ist hier ein Verb: Katze, springen oder klein?",
    answers: ["springen"],
    answerExplanation:
        "Springen ist das Verb; Katze ist ein Nomen und klein ein Adjektiv.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Katze", "klein"],
          message:
              "Gesucht ist eine Tätigkeit. Katze benennt und klein beschreibt; springen ist das Verb."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-german-sentence-building",
    grade: 2,
    subject: "Deutsch",
    unit: "Satzbaustelle",
    title: "Sätze sinnvoll zusammensetzen",
    goal:
        "Du setzt eine vorgegebene Aussage zu einem verständlichen Satz zusammen.",
    steps: [
      WorkshopStep(
          "Die Karten lesen",
          "Die Karten heißen Der, Hund und bellt. Wir bauen die Aussage Der Hund bellt.",
          ["Der", "Hund", "bellt."]),
      WorkshopStep(
          "Zusammengehörige Teile ordnen",
          "Der gehört vor Hund. Bellt beschreibt die Handlung des Hundes.",
          ["Der Hund | bellt."]),
      WorkshopStep(
          "Satzanfang und Ende prüfen",
          "Der Satz beginnt groß und endet hier mit einem Punkt. Zwischen den Wörtern bleiben Abstände.",
          ["Der Hund bellt."]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Die Aussage sprechen",
          "Sprich zuerst den vollständigen Satz und lege danach die Karten passend dazu.",
          ["sprechen → legen"]),
      WorkshopStep(
          "Die Wer-Frage nutzen",
          "Wer bellt? Der Hund. Was tut er? Er bellt. Diese Gruppen helfen beim Bauen.",
          ["Wer? Der Hund", "Was tut er? bellt"]),
    ],
    mistake:
        "Baue die ausdrücklich verlangte Aussage. Eine andere Wortstellung kann eine Frage oder einen anderen Satz ergeben.",
    challenge:
        "Ergänze die Aussage Der Hund ___. Welches Wort passt: bellt oder bellen?",
    answers: ["bellt"],
    answerExplanation: "Zu der Hund in der Einzahl passt die Verbform bellt.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["bellen"],
          message:
              "Bellen ist die Grundform. In dieser Aussage braucht der Hund die Form bellt."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-german-synonyms",
    grade: 3,
    subject: "Deutsch",
    unit: "Synonyme",
    title: "Ähnliche Bedeutungen finden",
    goal: "Du prüfst ähnliche Wörter im passenden Satz.",
    steps: [
      WorkshopStep(
          "Wörter vergleichen",
          "Froh und glücklich können in vielen Sätzen eine ähnliche Bedeutung haben. Solche Wörter heißen Synonyme.",
          ["froh ≈ glücklich"]),
      WorkshopStep(
          "Den Satz prüfen",
          "In Mia ist froh kann glücklich ähnlich passen. Nicht jedes ähnliche Wort passt aber in jeden Zusammenhang.",
          ["Mia ist froh.", "Mia ist glücklich."]),
      WorkshopStep(
          "Gegensätze ausschließen",
          "Traurig ist hier kein ähnliches Wort, sondern beschreibt eine andere Gefühlslage.",
          ["glücklich ≠ traurig"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Den Austausch ausprobieren",
          "Lies denselben Satz mit beiden Wörtern. Bleibt die gemeinte Aussage ungefähr erhalten?",
          ["Satzprobe"]),
      WorkshopStep(
          "Die Bedeutung erklären",
          "Erkläre die Wörter ohne sie nur zu wiederholen: Beide können ein angenehmes Gefühl beschreiben.",
          ["ähnliche Bedeutung"]),
    ],
    mistake:
        "Nutze den Satz als Hilfe. Ähnliche Bedeutung heißt nicht, dass Wörter immer überall austauschbar sind.",
    challenge:
        "Welches Wort bedeutet im Satz Mia ist froh etwas Ähnliches: glücklich oder traurig?",
    answers: ["glücklich"],
    answerExplanation:
        "Glücklich hat in diesem Satz eine ähnliche Bedeutung wie froh.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["traurig"],
          message:
              "Traurig beschreibt hier eine andere Gefühlslage. Das ähnliche Wort ist glücklich."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-german-tenses",
    grade: 3,
    subject: "Deutsch",
    unit: "Zeitformen",
    title: "Heute oder gestern?",
    goal: "Du ordnest eine Verbform ihrem zeitlichen Zusammenhang zu.",
    steps: [
      WorkshopStep(
          "Gegenwart erkennen",
          "Lies: Heute spiele ich im Garten. Spiele ist hier die Gegenwartsform, das Präsens.",
          ["heute: ich spiele"]),
      WorkshopStep(
          "Vergangenheit bilden",
          "Lies: Gestern habe ich im Garten gespielt. Habe gespielt steht hier im Perfekt.",
          ["gestern: ich habe gespielt"]),
      WorkshopStep(
          "Beide Teile behalten",
          "Zum Perfekt gehören in diesem Beispiel die beiden Teile „habe“ und „gespielt“. Nur „gespielt“ ergibt noch keinen vollständigen Satz.",
          ["habe + gespielt"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Eine Zeitlinie nutzen",
          "Lege gestern links und heute rechts. Ordne die beiden Beispielsätze zu.",
          ["gestern | heute"]),
      WorkshopStep(
          "Den Satz vervollständigen",
          "Sage Ich habe gespielt und prüfe, ob beide Verbteile vorhanden sind.",
          ["Ich habe gespielt."]),
    ],
    mistake:
        "Achte bei dieser Vergangenheitsform auf Hilfsverb und Partizip zusammen.",
    challenge:
        "Ergänze das Perfekt: Gestern habe ich im Garten ___. Schreibe gespielt oder spiele.",
    answers: ["gespielt"],
    answerExplanation: "Habe gespielt ist hier die Perfektform.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["spiele"],
          message:
              "Spiele ist die Gegenwartsform. Nach habe passt hier das Partizip gespielt."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-german-comparison",
    grade: 3,
    subject: "Deutsch",
    unit: "Steigerung",
    title: "Eigenschaften vergleichen",
    goal: "Du bildest eine passende Vergleichsform.",
    steps: [
      WorkshopStep(
          "Die Grundform nennen",
          "Ein Turm ist hoch. Hoch ist die Grundform der Eigenschaft.",
          ["hoch"]),
      WorkshopStep(
          "Zwei Dinge vergleichen",
          "Ein anderer Turm ist höher. Höher ist die Vergleichsform zu hoch.",
          ["hoch → höher"]),
      WorkshopStep(
          "Die höchste Stufe bilden",
          "Von mehreren Türmen kann einer am höchsten sein. Diese Steigerung verändert das Wort.",
          ["hoch – höher – am höchsten"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Drei Türme zeichnen",
          "Zeichne drei verschieden hohe Türme und ordne hoch, höher und am höchsten passend zu.",
          ["hoch", "höher", "am höchsten"]),
      WorkshopStep(
          "Einen Vergleichssatz lesen",
          "Lies: Dieser Turm ist höher als jener. Als verbindet hier die verglichenen Dinge.",
          ["höher als"]),
    ],
    mistake:
        "Nicht jede Steigerung entsteht durch bloßes Anhängen. Bei hoch verändert sich die Form.",
    challenge: "Ergänze: hoch – ___ – am höchsten.",
    answers: ["höher"],
    answerExplanation: "Die mittlere Vergleichsform von hoch lautet höher.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["hocher", "höchster", "hoch"],
          message: "Die Steigerungsreihe lautet hoch, höher, am höchsten."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-german-verb-forms",
    grade: 3,
    subject: "Deutsch",
    unit: "Verbformen",
    title: "Das Verb passt zur Person",
    goal: "Du wählst die Verbform passend zu ich oder du.",
    steps: [
      WorkshopStep(
          "Die Person bestimmen",
          "Lies: Ich fahre. Ich bezeichnet die sprechende Person.",
          ["ich fahre"]),
      WorkshopStep(
          "Die Form wechseln",
          "Mit du heißt es du fährst. Bei diesem Verb verändert sich auch a zu ä.",
          ["du fährst"]),
      WorkshopStep(
          "Den vollständigen Satz prüfen",
          "Du fährst mit dem Rad ist ein passender Satz. Du fahre verbindet die Formen nicht richtig.",
          ["Du fährst mit dem Rad."]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Eine kleine Tabelle bauen",
          "Schreibe ich neben fahre und du neben fährst. Lerne die Person immer mit.",
          ["ich | fahre", "du | fährst"]),
      WorkshopStep(
          "Ein Gespräch nachspielen",
          "Eine Figur sagt Ich fahre. Die andere beschreibt sie mit Du fährst.",
          ["Ich fahre. → Du fährst."]),
    ],
    mistake:
        "Prüfe zuerst die Person. Bei fahren verändert sich in du fährst zusätzlich der Vokal.",
    challenge: "Ergänze: Du ___ mit dem Rad. Schreibe fährst oder fahre.",
    answers: ["fährst"],
    answerExplanation: "Zu du gehört die Verbform fährst.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["fahre", "fahrst"],
          message:
              "Fahre gehört zu ich. Zu du lautet die Form mit Umlaut und st: fährst."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-german-nom-akk",
    grade: 3,
    subject: "Deutsch",
    unit: "Wer-Fall und Wen-Fall",
    title: "Wer handelt, wen betrifft es?",
    goal:
        "Du unterscheidest Nominativ und Akkusativ an einer eindeutigen Satzfrage.",
    steps: [
      WorkshopStep(
          "Den Satz lesen",
          "Lies: Der Hund sieht den Ball. Der Hund handelt; den Ball sieht er.",
          ["Der Hund", "sieht", "den Ball"]),
      WorkshopStep(
          "Die Wer-Frage stellen",
          "Wer sieht den Ball? Der Hund. „Der Hund“ steht im Wer-Fall, dem Nominativ.",
          ["Wer? der Hund"]),
      WorkshopStep(
          "Die Wen-Frage stellen",
          "Wen oder was sieht der Hund? Den Ball. „den Ball“ steht im Wen-Fall, dem Akkusativ.",
          ["Wen oder was? den Ball"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Die Satzteile markieren",
          "Markiere der Hund und den Ball in zwei verschiedenen Farben. Stelle zu jedem Teil die passende Frage.",
          ["Wer?", "Wen oder was?"]),
      WorkshopStep(
          "Mit einem anderen Nomen prüfen",
          "Der Hund sieht den Hasen. Auch „den Hasen“ beantwortet die Frage „Wen oder was?“",
          ["den Hasen → Akkusativ"]),
    ],
    mistake:
        "Benutze die Frage zum Satzteil im vollständigen Satz, nicht nur den einzelnen Begleiter.",
    challenge:
        "Im Satz „Der Hund sieht den Ball“ steht „den Ball“ in welchem Fall: Nominativ oder Akkusativ?",
    answers: ["Akkusativ", "Wen-Fall", "Wenfall", "4. Fall", "vierter Fall"],
    answerExplanation:
        "Wen oder was sieht der Hund? Den Ball. Das ist der Akkusativ.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Nominativ", "Wer-Fall"],
          message:
              "Nominativ beantwortet hier Wer? Der Hund. „den Ball“ beantwortet die Frage „Wen oder was?“"),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-german-capitals",
    grade: 3,
    subject: "Deutsch",
    unit: "Großschreibung",
    title: "Ein Namenwort richtig beginnen",
    goal: "Du schreibst den Anfang eines Namenwortes groß.",
    steps: [
      WorkshopStep(
          "Das Nomen erkennen",
          "In der Satzgruppe der hund ist Hund das Namenwort. Der Begleiter hilft beim Erkennen.",
          ["der hund"]),
      WorkshopStep(
          "Den Anfang verbessern",
          "Nomen beginnen groß. Aus hund wird Hund; die übrigen Buchstaben bleiben klein.",
          ["h → H", "Hund"]),
      WorkshopStep(
          "Die Schreibweise im Satz prüfen",
          "Lies: Der Hund schläft. Hund bleibt auch mitten im Satz groß.",
          ["Der Hund schläft."]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Mit einer Buchstabenkarte arbeiten",
          "Tausche nur die erste Karte h gegen H aus. Lasse u, n und d unverändert.",
          ["H | u | n | d"]),
      WorkshopStep(
          "Ein zweites Beispiel vergleichen",
          "Ebenso wird aus die katze die Katze. Die Regel betrifft den Anfang des Nomens.",
          ["katze → Katze"]),
    ],
    mistake:
        "Verbessere nur den ersten Buchstaben. Schreibe nicht das ganze Wort in Großbuchstaben.",
    challenge:
        "Schreibe hund als Namenwort richtig: nur der erste Buchstabe groß, der Rest klein.",
    answers: ["Hund"],
    answerExplanation:
        "Das Namenwort wird Hund geschrieben: großes H, danach u, n und d klein.",
    caseSensitive: true,
    responseHints: [
      WorkshopResponseHint(
          answers: ["hund", "HUND"],
          message:
              "Hier üben wir großes H am Anfang und kleine übrige Buchstaben: Hund."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-german-ie-i",
    grade: 3,
    subject: "Deutsch",
    unit: "ie oder i",
    title: "Das lange i in Biene",
    goal: "Du merkst dir die passende Schreibweise eines häufigen Wortes.",
    steps: [
      WorkshopStep(
          "Das Wort sprechen",
          "Sprich Biene. Das i klingt lang. In diesem Wort schreiben wir dafür ie.",
          ["Biene"]),
      WorkshopStep(
          "Die Buchstaben prüfen",
          "Biene hat nach B die Buchstaben i und e. Sie gehören hier zur Schreibung des langen i-Lauts.",
          ["B + ie + ne"]),
      WorkshopStep(
          "Nicht jede Lautregel verallgemeinern",
          "Viele lange i-Laute werden mit ie geschrieben. Es gibt Ausnahmen, deshalb lernst du auch das vollständige Wort.",
          ["Biene: ie"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Die schwierige Stelle markieren",
          "Schreibe Biene und markiere ie in einer Farbe. Lies dann das ganze Wort.",
          ["B[ie]ne"]),
      WorkshopStep(
          "Ein verwandtes Beispiel merken",
          "Tier hat ebenfalls ie für einen langen i-Laut. Vergleiche beide Schreibbilder.",
          ["Biene", "Tier"]),
    ],
    mistake:
        "Antworte mit den fehlenden Buchstaben, nicht mit einer geratenen allgemeinen Regel.",
    challenge:
        "Welche Buchstaben fehlen in B__ne für das Tier Biene: i oder ie?",
    answers: ["ie"],
    answerExplanation: "Biene wird mit ie geschrieben.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["i"], message: "In Biene gehört zum i ein e: B + ie + ne."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-german-sentence-parts",
    grade: 4,
    subject: "Deutsch",
    unit: "Satzglieder",
    title: "Zusammengehörige Wörter verschieben",
    goal:
        "Du erkennst ein Satzglied anhand einer Frage und einer Umstellprobe.",
    steps: [
      WorkshopStep(
          "Den Satz lesen",
          "Lies: Die Kinder lesen im Garten. „Die Kinder“ beantwortet die Frage „Wer liest?“",
          ["Die Kinder | lesen | im Garten"]),
      WorkshopStep(
          "Die Gruppe zusammenhalten",
          "Die Wörter die und Kinder bleiben bei einer Umstellung als Gruppe zusammen.",
          ["Im Garten lesen die Kinder."]),
      WorkshopStep(
          "Das Subjekt benennen",
          "„Die Kinder“ ist das Subjekt. Es nennt hier, wer etwas tut. Das Subjekt kann aus mehreren Wörtern bestehen.",
          ["Wer? die Kinder"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Die Frage stellen",
          "Frage Wer oder was liest im Garten? Antworte mit der vollständigen Wortgruppe.",
          ["Wer oder was?"]),
      WorkshopStep(
          "Eine Umstellprobe machen",
          "Stelle im Garten an den Anfang. „Die Kinder“ bleibt eine zusammengehörige Gruppe.",
          ["Im Garten | lesen | die Kinder."]),
    ],
    mistake:
        "Nenne das vollständige Satzglied, nicht nur ein einzelnes Wort daraus.",
    challenge:
        "Welches Satzglied beantwortet im Satz „Die Kinder lesen im Garten“ die Frage „Wer liest?“ Schreibe die ganze Wortgruppe.",
    answers: ["die Kinder"],
    answerExplanation:
        "Die vollständige Wortgruppe „die Kinder“ ist hier das Subjekt.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Kinder", "im Garten"],
          message:
              "„Kinder“ allein lässt den Begleiter weg. Das ganze Satzglied lautet „die Kinder“."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-german-direct-speech",
    grade: 4,
    subject: "Deutsch",
    unit: "Direkte Rede",
    title: "Gesprochenes mit Zeichen kenntlich machen",
    goal: "Du erkennst den Doppelpunkt vor einer angekündigten direkten Rede.",
    steps: [
      WorkshopStep(
          "Den Begleitsatz lesen",
          "Mia sagt kündigt an, wer spricht. Danach folgt in diesem Beispiel die genaue Äußerung.",
          ["Mia sagt"]),
      WorkshopStep(
          "Den Doppelpunkt setzen",
          "Vor der angekündigten direkten Rede steht hier ein Doppelpunkt. Danach beginnt das Zitat.",
          ["Mia sagt: „Ich komme.“"]),
      WorkshopStep(
          "Die Grenzen beachten",
          "Anführungszeichen zeigen Anfang und Ende der gesprochenen Wörter. Der Begleitsatz gehört nicht in diese Zeichen.",
          ["Begleitsatz: „Rede“"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Zwei Rollen sprechen",
          "Eine Person liest Mia sagt, eine andere Ich komme. So hörst du den Wechsel zwischen Erzählen und Sprechen.",
          ["Erzähler", "sprechende Figur"]),
      WorkshopStep(
          "Nur die Lücke prüfen",
          "Suche die Stelle zwischen sagt und dem ersten Anführungszeichen. Dort steht in diesem Muster der Doppelpunkt.",
          ["sagt: „"]),
    ],
    mistake:
        "Hier steht der Begleitsatz vor der direkten Rede. Prüfe genau dieses Satzmuster.",
    challenge:
        "Welches Satzzeichen fehlt nach sagt: Mia sagt__ „Ich komme.“? Schreibe das Zeichen oder seinen Namen.",
    answers: [":", "Doppelpunkt"],
    answerExplanation:
        "Der vorausgehende Begleitsatz wird hier mit einem Doppelpunkt abgeschlossen.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: [";", "Komma", ",", "."],
          message:
              "Ein Doppelpunkt kündigt hier die direkte Rede an: Mia sagt: „Ich komme.“"),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-german-commas",
    grade: 4,
    subject: "Deutsch",
    unit: "Kommas in Aufzählungen",
    title: "Eine Aufzählung gliedern",
    goal: "Du setzt ein Komma zwischen gleichrangige aufgezählte Wörter.",
    steps: [
      WorkshopStep(
          "Die Einzelteile erkennen",
          "Lies: Ich mag Äpfel, Birnen und Kirschen. Drei Obstsorten werden aufgezählt.",
          ["Äpfel", "Birnen", "Kirschen"]),
      WorkshopStep(
          "Das Komma setzen",
          "Zwischen Äpfel und Birnen steht ein Komma. Vor dem verbindenden und braucht diese einfache Aufzählung kein Komma.",
          ["Äpfel, Birnen und Kirschen"]),
      WorkshopStep(
          "Die Aussage erhalten",
          "Das Komma trennt die gleichrangigen Teile, ohne den Satz zu beenden.",
          ["Komma: gliedern", "Punkt: Satzende"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Mit Karten legen",
          "Lege jede Obstsorte auf eine Karte. Zwischen die ersten beiden legst du ein Komma, vor die letzte und.",
          ["Äpfel | , | Birnen | und | Kirschen"]),
      WorkshopStep(
          "Laut lesen",
          "Lies die Liste in einem ruhigen Zug. Prüfe danach die Zeichen im geschriebenen Satz.",
          ["Ich mag Äpfel, Birnen und Kirschen."]),
    ],
    mistake:
        "Ein Punkt würde den Satz hier vorzeitig beenden. Gesucht ist ein Zeichen innerhalb der Aufzählung.",
    challenge:
        "Welches Satzzeichen fehlt: Ich mag Äpfel__ Birnen und Kirschen. Schreibe das Zeichen oder seinen Namen.",
    answers: [",", "Komma", "Beistrich"],
    answerExplanation:
        "Ein Komma beziehungsweise Beistrich trennt Äpfel und Birnen in dieser Aufzählung.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: [".", "Punkt", ":"],
          message:
              "Der Satz läuft nach Äpfel weiter. Innerhalb dieser Aufzählung passt ein Komma."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-german-compounds",
    grade: 4,
    subject: "Deutsch",
    unit: "Zusammensetzungen",
    title: "Das Grundwort bestimmt den Gegenstand",
    goal:
        "Du untersuchst Bedeutung und Begleiter eines zusammengesetzten Nomens.",
    steps: [
      WorkshopStep(
          "Die Wörter zerlegen",
          "Tischbein enthält Tisch und Bein. Ein Tischbein ist ein Bein eines Tisches.",
          ["Tisch + Bein"]),
      WorkshopStep(
          "Das Grundwort bestimmen",
          "Bein steht am Ende und ist das Grundwort. Der erste Teil beschreibt genauer, wozu das Bein gehört.",
          ["Grundwort: Bein"]),
      WorkshopStep(
          "Den Begleiter ableiten",
          "Es heißt das Bein und deshalb auch das Tischbein. Das Grundwort bestimmt hier den Begleiter.",
          ["das Bein → das Tischbein"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Eine Bedeutungserklärung schreiben",
          "Ersetze das zusammengesetzte Wort durch Bein eines Tisches. So kannst du die Teile zuordnen.",
          ["Tischbein = Bein eines Tisches"]),
      WorkshopStep(
          "Mit Haustür vergleichen",
          "Aus „die Tür“ wird im zusammengesetzten Beispiel „die Haustür“. Auch hier kommt der Begleiter vom letzten Wortteil.",
          ["die Tür → die Haustür"]),
    ],
    mistake:
        "Für den Begleiter hilft das letzte Wort, nicht der erste Teil der Zusammensetzung.",
    challenge: "Welcher Begleiter gehört zu Tischbein: der, die oder das?",
    answers: ["das"],
    answerExplanation:
        "Das Grundwort Bein hat den Begleiter das. Deshalb heißt es das Tischbein.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["der", "die"],
          message:
              "Der Tisch steht zwar am Anfang, aber das Grundwort am Ende ist Bein: das Tischbein."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-german-dass-das",
    grade: 4,
    subject: "Deutsch",
    unit: "dass oder das",
    title: "Ein Begleiter oder eine Verbindung?",
    goal: "Du unterscheidest das von dass in zwei klaren Satzmustern.",
    steps: [
      WorkshopStep(
          "Das als Begleiter erkennen",
          "In das Buch begleitet das ein Nomen. Es wird mit einem s geschrieben.",
          ["das Buch"]),
      WorkshopStep(
          "Dass als Verbindung erkennen",
          "In Ich weiß, dass du kommst verbindet dass den folgenden Satz mit Ich weiß. Es wird mit ss geschrieben.",
          ["Ich weiß, dass du kommst."]),
      WorkshopStep(
          "Den Zusammenhang prüfen",
          "Frage nicht nur nach dem Klang, denn beide Wörter klingen gleich. Prüfe ihre Aufgabe im Satz.",
          ["gleicher Klang", "andere Aufgabe"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Die Sätze vergleichen",
          "Lege das Buch neben dass du kommst. Nur in der ersten Gruppe folgt direkt das begleitete Nomen.",
          ["das + Buch", "dass + du kommst"]),
      WorkshopStep(
          "Eine Ersatzprobe nutzen",
          "Bei Das Buch ist neu kannst du sagen Dieses Buch ist neu. Im Beispielsatz Ich weiß, dass du kommst geht dieser Austausch nicht.",
          ["Dieses Buch ist neu."]),
    ],
    mistake:
        "Der Klang allein entscheidet nicht. Lies den ganzen Satz und prüfe die Aufgabe des Wortes.",
    challenge: "Ergänze mit das oder dass: Ich weiß, ___ du kommst.",
    answers: ["dass"],
    answerExplanation:
        "Hier verbindet dass den Nebensatz du kommst mit Ich weiß.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["das"],
          message:
              "In dieser Verbindung steht kein begleitendes das vor einem Nomen. Es heißt Ich weiß, dass du kommst."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-german-adverbs",
    grade: 4,
    subject: "Deutsch",
    unit: "Umstandswörter",
    title: "Wann, wo und wie?",
    goal: "Du erkennst ein Wort, das einen zeitlichen Umstand nennt.",
    steps: [
      WorkshopStep(
          "Eine Zeitangabe entdecken",
          "Lies: Gestern spielte Mia im Garten. Gestern beantwortet die Frage Wann?",
          ["Wann? gestern"]),
      WorkshopStep(
          "Weitere Umstände unterscheiden",
          "Hier kann einen Ort nennen. Gerne kann beschreiben, auf welche Weise oder mit welcher Haltung etwas geschieht.",
          ["Wo? hier", "Wie? gerne"]),
      WorkshopStep(
          "Genau zur Frage antworten",
          "Bei Wann? suchst du eine Zeitangabe. Der Name Mia beantwortet eine andere Frage.",
          ["Wann? ≠ Wer?"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Fragekarten anlegen",
          "Lege Wann?, Wo? und Wer? vor den Satz. Ordne gestern, im Garten und Mia zu.",
          ["Wann? gestern", "Wo? im Garten", "Wer? Mia"]),
      WorkshopStep(
          "Den Satz verändern",
          "Ersetze gestern durch heute. Die Zeit ändert sich, die genannte Person bleibt gleich.",
          ["gestern → heute"]),
    ],
    mistake:
        "Gesucht ist ein zeitlicher Umstand. Ort und Person sind andere Informationen.",
    challenge:
        "Welches Wort beantwortet im Satz Heute liest Lumo hier die Frage Wann? Schreibe ein Wort.",
    answers: ["Heute"],
    answerExplanation:
        "Heute ist die Zeitangabe. Hier nennt einen Ort und Lumo eine Person.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["hier", "Lumo"],
          message: "Hier beantwortet Wo? und Lumo Wer? Für Wann? passt heute."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-german-past-perfect",
    grade: 4,
    subject: "Deutsch",
    unit: "Vorvergangenheit",
    title: "Was war schon vorher passiert?",
    goal: "Du erkennst die Vorvergangenheit in einem eindeutigen Ablauf.",
    steps: [
      WorkshopStep(
          "Zwei Ereignisse lesen",
          "Lies: Nachdem Mia gegessen hatte, ging sie hinaus. Das Essen war vor dem Hinausgehen fertig.",
          ["erst essen", "danach hinausgehen"]),
      WorkshopStep(
          "Die frühere Handlung markieren",
          "Gegessen hatte steht hier im Plusquamperfekt, der Vorvergangenheit.",
          ["hatte + gegessen"]),
      WorkshopStep(
          "Mit dem Perfekt vergleichen",
          "Sie hat gegessen ist Perfekt. Sie hatte gegessen ist Plusquamperfekt. Das Hilfsverb macht hier den Unterschied.",
          ["hat gegessen", "hatte gegessen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Eine Zeitlinie zeichnen",
          "Lege Essen links und Hinausgehen rechts. Beides liegt in der Vergangenheit, das Essen noch davor.",
          ["essen → hinausgehen"]),
      WorkshopStep(
          "Die Verbteile zusammensetzen",
          "Verbinde hatte mit gegessen und war mit gegangen. Diese Wortgruppen können Vorvergangenheit ausdrücken.",
          ["hatte gegessen", "war gegangen"]),
    ],
    mistake:
        "Unterscheide hat und hatte. Für die Vorvergangenheit im gegebenen Satz wird hatte gebraucht.",
    challenge:
        "Ergänze die Vorvergangenheit: Mia ___ schon gegessen, bevor sie hinausging. Schreibe hat oder hatte.",
    answers: ["hatte"],
    answerExplanation:
        "Hatte gegessen ist hier die Vorvergangenheit und beschreibt die frühere Handlung.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["hat"],
          message:
              "Hat gegessen ist Perfekt. Für die verlangte Vorvergangenheit lautet es hatte gegessen."),
    ],
  ),
];
