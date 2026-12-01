part of 'learning_workshop_catalog.dart';

// Local spelling and writing-preparation guides. Text answers verify the
// stated text checkpoint, never motor skill, handwriting quality or mastery.
const _writingWorkshopGuides = <WorkshopGuide>[
  WorkshopGuide(
    id: "guide-g1-writing-frequent",
    grade: 1,
    subject: "Rechtschreibung",
    unit: "Haeufige Woerter",
    title: "Das kleine Wort und",
    goal: "Du merkst dir die Schreibung eines häufigen Verbindungswortes.",
    steps: [
      WorkshopStep(
          "Im Satz finden",
          "Lies: Mia und Lumo lesen. Und verbindet hier die beiden Namen.",
          ["Mia und Lumo"]),
      WorkshopStep(
          "Buchstaben ansehen",
          "Und besteht aus u, n und d. Am Ende schreiben wir d, auch wenn es wie t klingt.",
          ["u | n | d"]),
      WorkshopStep(
          "Das Wort behalten",
          "Sprich und, schaue hin, decke es ab und schreibe es aus dem Gedächtnis. Vergleiche danach.",
          ["ansehen → abdecken → schreiben → prüfen"]),
    ],
    alternativeSteps: [
      WorkshopStep("Wortkarte nutzen",
          "Schreibe und auf eine Karte und markiere d.", ["un[d]"]),
      WorkshopStep(
          "In einem neuen Satz prüfen",
          "Lies: Sonne und Mond. Das Wort und bleibt gleich.",
          ["Sonne und Mond"]),
    ],
    mistake: "Bei diesem Wort hilft das genaue Merken der drei Buchstaben.",
    challenge: "Schreibe das Verbindungswort richtig: und oder unt?",
    answers: ["und"],
    answerExplanation: "Das häufige Wort wird und mit d geschrieben.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["unt"],
          message:
              "Am Wortende hörst du nicht jeden Schreibunterschied. Merke dir und mit d."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-writing-double",
    grade: 1,
    subject: "Rechtschreibung",
    unit: "Doppelmitlaut",
    title: "Der Ball hat zwei l",
    goal: "Du erkennst die doppelte Buchstabenschreibung in Ball.",
    steps: [
      WorkshopStep("Das Wort lesen",
          "Lies Ball. Das Wort nennt einen Spielgegenstand.", ["Ball"]),
      WorkshopStep(
          "Die schwierige Stelle sehen",
          "Nach a stehen zwei l. Beide Buchstaben gehören zur richtigen Schreibweise.",
          ["Ba + ll"]),
      WorkshopStep("Mit der Vorlage vergleichen",
          "Schreibe Ball und kontrolliere am Ende beide l.", ["B | a | l | l"]),
    ],
    alternativeSteps: [
      WorkshopStep("Buchstaben legen",
          "Lege vier Karten mit B, a, l und l nebeneinander.", ["B a l l"]),
      WorkshopStep(
          "Die Endstelle markieren",
          "Markiere ll in einer gemeinsamen Farbe. So merkst du dir die Doppelstelle.",
          ["Ba[ll]"]),
    ],
    mistake:
        "Höre nicht nur auf den Klang. In Ball müssen zwei l geschrieben werden.",
    challenge:
        "Welche Schreibweise ist richtig: Ball oder Bal? Schreibe das richtige Wort.",
    answers: ["Ball"],
    answerExplanation: "Ball wird mit zwei l geschrieben.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Bal"],
          message: "In der Vorlage steht am Ende ll. Ergänze das zweite l."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-writing-length",
    grade: 1,
    subject: "Rechtschreibung",
    unit: "Dehnungen",
    title: "Das h in Zahn merken",
    goal: "Du lernst eine Wortschreibung mit nicht hörbarem h.",
    steps: [
      WorkshopStep(
          "Das Wort sprechen", "Sprich Zahn. Das a klingt lang.", ["Zahn"]),
      WorkshopStep(
          "Die Buchstaben ansehen",
          "Zahn wird Z–a–h–n geschrieben. Das h hat hier keinen eigenen hörbaren h-Laut.",
          ["Z | a | h | n"]),
      WorkshopStep(
          "Das Wortbild merken",
          "Merke dir Zahn mit h zwischen a und n. Nicht jedes lange a wird so geschrieben.",
          ["Za[h]n"]),
    ],
    alternativeSteps: [
      WorkshopStep("Die Stelle farbig markieren",
          "Schreibe Zahn und markiere das h.", ["Zahn mit h"]),
      WorkshopStep(
          "Mit einem verwandten Wort verbinden",
          "Auch Zähne enthält h. Die Wortfamilie hilft beim Erinnern.",
          ["Zahn → Zähne"]),
    ],
    mistake:
        "Ein langer Laut allein entscheidet nicht über alle Schreibweisen. Bei Zahn gehört das h dazu.",
    challenge: "Welche Schreibweise passt: Zahn oder Zan?",
    answers: ["Zahn"],
    answerExplanation: "Zahn wird mit h zwischen a und n geschrieben.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Zan"],
          message:
              "Vergleiche mit der Vorlage Zahn. Zwischen a und n fehlt dir das h."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-writing-punctuation",
    grade: 1,
    subject: "Rechtschreibung",
    unit: "Satzzeichen",
    title: "Ein Aussagesatz bekommt einen Punkt",
    goal: "Du wählst das passende Ende für eine einfache Aussage.",
    steps: [
      WorkshopStep(
          "Die Aussage lesen",
          "Lies: Mia malt ein Bild. Dieser Satz erzählt etwas und fragt nicht.",
          ["Mia malt ein Bild."]),
      WorkshopStep(
          "Das Ende erkennen",
          "Am Ende dieser ruhigen Aussage steht ein Punkt. Danach kann ein neuer Satz beginnen.",
          ["."]),
      WorkshopStep(
          "Mit einer Frage vergleichen",
          "Malt Mia ein Bild? ist eine Frage und hat ein Fragezeichen.",
          ["Aussage: .", "Frage: ?"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Beide Sätze sprechen",
          "Sprich die Aussage und danach die Frage. Vergleiche anschließend ihre Satzzeichen.",
          ["Mia malt.", "Malt Mia?"]),
      WorkshopStep(
          "Zeichenkarten zuordnen",
          "Lege den Punkt zur Aussage und das Fragezeichen zur Frage.",
          [". | ?"]),
    ],
    mistake: "Prüfe, ob der Satz etwas aussagt oder eine Frage stellt.",
    challenge:
        "Welches Zeichen beendet die einfache Aussage „Lumo liest ein Buch__“? Schreibe Punkt oder Fragezeichen oder das passende Zeichen.",
    answers: [".", "Punkt"],
    answerExplanation:
        "Die einfache Aussage Lumo liest ein Buch. endet hier mit einem Punkt.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["?", "Fragezeichen"],
          message:
              "Der Satz stellt keine Frage. Für diese Aussage passt der Punkt."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-writing-word-end",
    grade: 1,
    subject: "Rechtschreibung",
    unit: "Wortende",
    title: "Hund mit Hunde prüfen",
    goal: "Du verlängerst ein Wort, um seinen letzten Buchstaben zu prüfen.",
    steps: [
      WorkshopStep(
          "Das Wort sprechen",
          "Am Ende von Hund klingt der letzte Laut wie t. Geschrieben wird trotzdem d.",
          ["Hund"]),
      WorkshopStep(
          "Das Wort verlängern",
          "Bilde die Mehrzahl Hunde. Nun hörst du das d vor dem e deutlicher.",
          ["Hund → Hunde"]),
      WorkshopStep("Die Schreibung übernehmen",
          "Das d aus Hunde bleibt auch in Hund erhalten.", ["Hunde → Hund"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Ein und viele vergleichen",
          "Sage ein Hund und viele Hunde nacheinander.",
          ["ein Hund", "viele Hunde"]),
      WorkshopStep(
          "Den Wortstamm markieren",
          "Markiere Hund in beiden Formen. Dieser gemeinsame Teil hilft dir beim Schreiben.",
          ["Hund", "Hund-e"]),
    ],
    mistake:
        "Entscheide nicht allein nach dem letzten Laut. Verlängere das Wort.",
    challenge:
        "Welcher Buchstabe gehört ans Ende von Hun_: d oder t? Denke an Hunde.",
    answers: ["d"],
    answerExplanation: "Die Verlängerung Hunde zeigt das d.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["t"],
          message:
              "Am Ende hört es sich ähnlich wie t an. In Hunde hörst du den gesuchten Buchstaben d."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-writing-st-sp",
    grade: 1,
    subject: "Rechtschreibung",
    unit: "St oder Sp",
    title: "Spiel beginnt mit Sp",
    goal: "Du merkst dir die Anfangsschreibung eines bekannten Wortes.",
    steps: [
      WorkshopStep(
          "Das Wort erkennen",
          "Lies Spiel. Das Namenwort beginnt mit den Buchstaben S und p.",
          ["Spiel"]),
      WorkshopStep(
          "Den Anfang markieren",
          "Sp gehört hier zusammen an den Wortanfang. Schreibe nicht Schp.",
          ["Sp + iel"]),
      WorkshopStep(
          "Ein weiteres Beispiel prüfen",
          "Auch Spinne beginnt mit Sp. Beide Wörter helfen dir, diesen Anfang wiederzuerkennen.",
          ["Spiel", "Spinne"]),
    ],
    alternativeSteps: [
      WorkshopStep("Anfang und Rest legen",
          "Lege die Karte Sp vor iel. Lies das ganze Wort.", ["Sp | iel"]),
      WorkshopStep(
          "Mit St vergleichen",
          "Stein beginnt anders: St. Achte auf den zweiten Buchstaben.",
          ["Sp", "St"]),
    ],
    mistake: "Prüfe besonders den zweiten Buchstaben des Wortanfangs.",
    challenge:
        "Was fehlt am Anfang von ___iel für das Namenwort Spiel? Schreibe Sp oder St.",
    answers: ["Sp"],
    answerExplanation: "Spiel beginnt mit Sp.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["St", "Schp"],
          message:
              "St würde nicht Spiel ergeben. Die richtige Anfangsgruppe lautet Sp."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-writing-frequent",
    grade: 2,
    subject: "Rechtschreibung",
    unit: "Haeufige Woerter",
    title: "Heute als Merkwort",
    goal:
        "Du schreibst ein häufiges Wort für die Zeit nach seiner richtigen Vorlage.",
    steps: [
      WorkshopStep(
          "Die Bedeutung lesen",
          "Heute meint den jetzigen Tag. In Heute üben wir steht es am Satzanfang.",
          ["heute"]),
      WorkshopStep(
          "Das Wortbild prüfen",
          "In der Mitte stehen e und u. Die richtige Schreibung lautet heute.",
          ["h | eu | t | e"]),
      WorkshopStep(
          "Aus dem Gedächtnis schreiben",
          "Schaue das Wort an, decke es ab und schreibe es. Vergleiche besonders eu.",
          ["h[eu]te"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Eine kurze Wortkarte nutzen",
          "Schreibe heute auf eine Karte. Drehe sie um und nenne die Buchstaben.",
          ["h e u t e"]),
      WorkshopStep(
          "In einen Satz einsetzen",
          "Lies: Wir lesen heute. Hier steht „heute“ nicht am Satzanfang und ist kein Namenwort. Deshalb bleibt es klein.",
          ["Wir lesen heute."]),
    ],
    mistake: "Für den Laut in der Mitte braucht dieses Wort eu, nicht ei.",
    challenge: "Welche Schreibweise passt zum jetzigen Tag: heute oder heite?",
    answers: ["heute"],
    answerExplanation: "Heute wird mit eu geschrieben.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["heite"],
          message: "Vergleiche die Wortmitte: Es heißt heute mit eu."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-writing-capital",
    grade: 2,
    subject: "Rechtschreibung",
    unit: "Gross und klein",
    title: "Das Namenwort im Satz bleibt groß",
    goal: "Du schreibst ein Nomen auch mitten im Satz groß.",
    steps: [
      WorkshopStep(
          "Den Satz lesen",
          "Lies: Ich treffe meinen Freund. Freund ist das Namenwort.",
          ["meinen Freund"]),
      WorkshopStep(
          "Den großen Anfang erkennen",
          "Freund beginnt mit F. Der Platz mitten im Satz ändert diese Großschreibung nicht.",
          ["Freund"]),
      WorkshopStep("Den Rest klein schreiben",
          "Die übrigen Buchstaben reund bleiben klein.", ["F + reund"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Die Wortgruppe prüfen",
          "Sage der Freund und meinen Freund. In beiden Gruppen bleibt Freund ein Nomen.",
          ["der Freund", "meinen Freund"]),
      WorkshopStep(
          "Nur einen Buchstaben ändern",
          "Verbessere freund, indem du f durch F ersetzt.",
          ["freund → Freund"]),
    ],
    mistake: "Hier wird nur der Anfang des Namenworts großgeschrieben.",
    challenge:
        "Schreibe freund als Namenwort: erster Buchstabe groß, alle anderen klein.",
    answers: ["Freund"],
    answerExplanation: "Die richtige Form ist Freund mit großem F.",
    caseSensitive: true,
    responseHints: [
      WorkshopResponseHint(
          answers: ["freund", "FREUND"],
          message: "Schreibe F groß und reund klein: Freund."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-writing-double",
    grade: 2,
    subject: "Rechtschreibung",
    unit: "Doppelmitlaut",
    title: "Sonne mit Doppel-n",
    goal: "Du merkst und prüfst einen Doppelmitlaut.",
    steps: [
      WorkshopStep("Das Wort langsam lesen",
          "Sonne ist ein Namenwort. Das o wird kurz gesprochen.", ["Sonne"]),
      WorkshopStep(
          "Die Doppelstelle erkennen",
          "Nach o stehen zwei n. Die Schreibweise lautet S–o–n–n–e.",
          ["So + nn + e"]),
      WorkshopStep(
          "Mit der Vorlage kontrollieren",
          "Vergleiche dein Wort Buchstabe für Buchstabe mit Sonne.",
          ["S | o | n | n | e"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Die Silben sprechen",
          "Sprich Son–ne. Der Wortaufbau hilft dir, die Doppelstelle zu sehen.",
          ["Son–ne"]),
      WorkshopStep(
          "Die Mitte hervorheben",
          "Markiere nur nn und schreibe anschließend das ganze Wort erneut.",
          ["So[nn]e"]),
    ],
    mistake: "In diesem Wort darf das zweite n nicht fehlen.",
    challenge: "Schreibe die richtige Form: Sonne oder Sone.",
    answers: ["Sonne"],
    answerExplanation: "Sonne wird mit nn geschrieben.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Sone"],
          message: "Nach dem kurzen o stehen in Sonne zwei n."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-writing-length",
    grade: 2,
    subject: "Rechtschreibung",
    unit: "Dehnungen",
    title: "Die Wortfamilie von fahren",
    goal: "Du behältst ein nicht hörbares h beim Schreiben bei.",
    steps: [
      WorkshopStep("Die Grundform ansehen",
          "Fahren enthält h zwischen a und r. Das a klingt lang.", ["fahren"]),
      WorkshopStep(
          "Verwandte Formen vergleichen",
          "Auch fährt und Fahrt enthalten h. Der gemeinsame Wortstamm hilft beim Erinnern.",
          ["fahren", "fährt", "Fahrt"]),
      WorkshopStep("Genau übertragen",
          "Schreibe fahren und prüfe a–h–r in der Wortmitte.", ["fa[h]ren"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Eine Familienkarte erstellen",
          "Ordne fahren, fährt und Fahrt nebeneinander und markiere jeweils h.",
          ["Wortfamilie fahren"]),
      WorkshopStep(
          "Ohne Vorlage erinnern",
          "Decke fahren kurz ab, schreibe es und vergleiche danach mit der Karte.",
          ["schreiben → vergleichen"]),
    ],
    mistake:
        "Das h wird hier nicht als eigener Laut gesprochen, gehört aber zur Schreibung.",
    challenge: "Welche Schreibweise ist richtig: fahren oder faren?",
    answers: ["fahren"],
    answerExplanation: "Fahren wird mit h zwischen a und r geschrieben.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["faren"],
          message: "Die Wortfamilie fahren, fährt, Fahrt enthält jeweils h."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-writing-punctuation",
    grade: 2,
    subject: "Rechtschreibung",
    unit: "Satzzeichen",
    title: "Eine Frage erkennen",
    goal: "Du setzt das Fragezeichen bei einer echten Frage.",
    steps: [
      WorkshopStep(
          "Den Fragesatz lesen",
          "Lies: Wo ist mein Buch? Der Satz fragt nach einem Ort.",
          ["Wo ist mein Buch?"]),
      WorkshopStep("Das Zeichen zuordnen",
          "Eine geschriebene Frage endet hier mit einem Fragezeichen.", ["?"]),
      WorkshopStep(
          "Mit der Antwort vergleichen",
          "Das Buch liegt hier. ist die Antwort und endet als einfache Aussage mit einem Punkt.",
          ["Frage: ?", "Antwort: ."]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Frage und Antwort spielen",
          "Eine Figur fragt Wo ist mein Buch? Eine andere antwortet Es liegt hier.",
          ["fragen", "antworten"]),
      WorkshopStep(
          "Die Absicht prüfen",
          "Möchte der Satz eine Information erfragen? Dann passt in diesem Beispiel das Fragezeichen.",
          ["Information erfragen"]),
    ],
    mistake: "Achte auf die Absicht des vollständigen Satzes.",
    challenge:
        "Welches Satzzeichen fehlt in „Wo ist mein Buch__“? Schreibe das Zeichen oder seinen Namen.",
    answers: ["?", "Fragezeichen"],
    answerExplanation:
        "Wo ist mein Buch? ist eine Frage und braucht hier ein Fragezeichen.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: [".", "Punkt"],
          message:
              "Der Satz fragt nach dem Ort. Dafür steht am Ende ein Fragezeichen."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-writing-st-sp",
    grade: 2,
    subject: "Rechtschreibung",
    unit: "St oder Sp",
    title: "Straße beginnt mit St",
    goal: "Du unterscheidest St und Sp im Wortanfang.",
    steps: [
      WorkshopStep(
          "Die Vorlage lesen",
          "Lies Straße. Das Wort beginnt mit St, danach folgt r.",
          ["St + raße"]),
      WorkshopStep(
          "Mit einem anderen Anfang vergleichen",
          "Spiel beginnt mit Sp. Nach S steht dort p, in Straße steht t.",
          ["Straße: St", "Spiel: Sp"]),
      WorkshopStep("Das ganze Wort prüfen",
          "Setze St vor raße und lies Straße.", ["St + raße = Straße"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Anfangskarten sortieren",
          "Ordne Straße und Stein zu St, Spiel und Spinne zu Sp.",
          ["St: Straße, Stein", "Sp: Spiel, Spinne"]),
      WorkshopStep(
          "Die zweite Stelle markieren",
          "Markiere das t in Straße. Es hilft beim Unterscheiden.",
          ["S[t]raße"]),
    ],
    mistake:
        "Prüfe den zweiten Buchstaben statt nur den ähnlichen Anfangsklang.",
    challenge: "Ergänze ___raße zu Straße. Schreibe St oder Sp.",
    answers: ["St"],
    answerExplanation: "Straße beginnt mit St.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Sp"],
          message:
              "Die richtige Vorlage lautet Straße. Der zweite Buchstabe ist t."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-writing-frequent",
    grade: 3,
    subject: "Rechtschreibung",
    unit: "Haeufige Woerter",
    title: "Vielleicht genau schreiben",
    goal: "Du merkst dir ein häufiges Wort in gut erkennbaren Teilen.",
    steps: [
      WorkshopStep(
          "Das Wort verstehen",
          "Vielleicht drückt aus, dass etwas möglich, aber nicht sicher ist.",
          ["Vielleicht regnet es."]),
      WorkshopStep(
          "Eine Merkhilfe nutzen",
          "Als Schreibhilfe kannst du viel und leicht nebeneinanderlegen: viel + leicht ergibt vielleicht.",
          ["viel + leicht"]),
      WorkshopStep(
          "Die Mitte prüfen",
          "Dadurch stehen in der Mitte zwei l. Schreibe vielleicht als ein Wort.",
          ["vie[ll]eicht"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Wortteile abdecken",
          "Lies zuerst viel, dann leicht. Decke die Vorlage ab und verbinde beide Teile beim Schreiben.",
          ["viel | leicht"]),
      WorkshopStep(
          "Im Satz nachprüfen",
          "Lies: Vielleicht kommt Mia. Prüfe jedes Stück an der vollständigen Vorlage.",
          ["Vielleicht kommt Mia."]),
    ],
    mistake:
        "Lass in der Mitte kein l weg. Die Schreibhilfe besteht aus viel und leicht.",
    challenge: "Welche Form ist richtig: vielleicht oder vieleicht?",
    answers: ["vielleicht"],
    answerExplanation: "Vielleicht wird mit zwei l in der Mitte geschrieben.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["vieleicht"],
          message:
              "Viel endet mit l und leicht beginnt mit l. Zusammen stehen zwei l."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-writing-capital",
    grade: 3,
    subject: "Rechtschreibung",
    unit: "Gross und klein",
    title: "Wenn eine Tätigkeit als Nomen erscheint",
    goal: "Du erkennst die Großschreibung in einer bestimmten Wortgruppe.",
    steps: [
      WorkshopStep(
          "Eine Tätigkeit nennen",
          "In Kinder spielen ist spielen ein Verb und kleingeschrieben.",
          ["Kinder spielen."]),
      WorkshopStep(
          "Als Namenwort verwenden",
          "In nach dem Spielen wird die Tätigkeit wie ein Nomen verwendet. Spielen beginnt hier groß.",
          ["nach dem Spielen"]),
      WorkshopStep(
          "Die Wortgruppe prüfen",
          "Der Begleiter dem zeigt in diesem Beispiel die nominale Verwendung. Entscheidend ist der ganze Zusammenhang.",
          ["dem Spielen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Zwei Sätze vergleichen",
          "Lies Kinder spielen und Nach dem Spielen räumen sie auf. Suche jeweils die Form von spielen.",
          ["spielen", "dem Spielen"]),
      WorkshopStep(
          "Die konkrete Gruppe übertragen",
          "Schreibe nach dem Spielen ab und markiere das große S.",
          ["nach dem [S]pielen"]),
    ],
    mistake:
        "Nicht jede Form von spielen wird groß. Prüfe die ausdrücklich genannte Wortgruppe.",
    challenge:
        "Ergänze nach dem ___ mit Spielen: erster Buchstabe groß, der Rest klein.",
    answers: ["Spielen"],
    answerExplanation:
        "In nach dem Spielen wird Spielen als Nomen gebraucht und beginnt groß.",
    caseSensitive: true,
    responseHints: [
      WorkshopResponseHint(
          answers: ["spielen", "SPIELEN"],
          message:
              "In dieser Wortgruppe folgt die nominale Form Spielen mit großem S."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-writing-length",
    grade: 3,
    subject: "Rechtschreibung",
    unit: "Dehnungen",
    title: "Saal hat zwei a",
    goal: "Du erkennst eine besondere Schreibung eines langen Vokals.",
    steps: [
      WorkshopStep(
          "Die Bedeutung lesen",
          "Ein Saal ist ein großer Raum, zum Beispiel für eine Veranstaltung.",
          ["Saal"]),
      WorkshopStep(
          "Die doppelte Stelle sehen",
          "Das lange a wird in diesem Wort mit aa geschrieben.",
          ["S + aa + l"]),
      WorkshopStep(
          "Keine allgemeine Verdopplung erfinden",
          "Andere Wörter mit langem a haben andere Schreibungen. Merke dir deshalb das vollständige Wort Saal.",
          ["Saal: aa", "Tal: a"]),
    ],
    alternativeSteps: [
      WorkshopStep("Buchstaben legen",
          "Lege S, a, a und l als vier Karten nebeneinander.", ["S a a l"]),
      WorkshopStep(
          "Das Wort im Satz prüfen",
          "Lies: Wir treffen uns im Saal. Vergleiche das geschriebene Wort mit der Vorlage.",
          ["im Saal"]),
    ],
    mistake:
        "In diesem Wort gehören zwei a dazu. Verdopple nicht automatisch jeden langen Vokal.",
    challenge:
        "Welches Wort bezeichnet den großen Raum richtig: Saal oder Sal?",
    answers: ["Saal"],
    answerExplanation: "Der große Raum heißt Saal und wird mit aa geschrieben.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Sal"],
          message: "Die richtige Vorlage ist Saal mit zwei a."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-writing-punctuation",
    grade: 3,
    subject: "Rechtschreibung",
    unit: "Satzzeichen",
    title: "Frage und Aufforderung unterscheiden",
    goal: "Du wählst das Satzzeichen für eine ausdrücklich gestellte Frage.",
    steps: [
      WorkshopStep(
          "Die Frage lesen",
          "Kommst du morgen? fragt, ob jemand am nächsten Tag kommt.",
          ["Kommst du morgen?"]),
      WorkshopStep(
          "Mit einer Aufforderung vergleichen",
          "Komm morgen! fordert zum Kommen auf. Wortstellung und Satzabsicht unterscheiden sich.",
          ["Komm morgen!"]),
      WorkshopStep(
          "Das passende Zeichen wählen",
          "Die Frage erhält ein Fragezeichen. Die Aufforderung im Beispiel erhält ein Rufzeichen.",
          ["Frage: ?", "Aufforderung: !"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Beide Rollen spielen",
          "Stelle zuerst die Frage und sprich danach die Aufforderung. Vergleiche ihre Absicht.",
          ["fragen", "auffordern"]),
      WorkshopStep(
          "Den Satzanfang prüfen",
          "Kommst du fragt hier nach einer Information. Lies trotzdem den ganzen Satz.",
          ["Kommst du …?"]),
    ],
    mistake:
        "Ein Rufzeichen macht aus diesem ausdrücklich gefragten Satz nicht die gewünschte Frage.",
    challenge:
        "Welches Zeichen beendet die Frage Kommst du morgen? Schreibe das Zeichen oder seinen Namen.",
    answers: ["?", "Fragezeichen"],
    answerExplanation: "Die Frage endet mit einem Fragezeichen.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["!", "Rufzeichen", "Ausrufezeichen"],
          message:
              "Ein Rufzeichen gehört zur hier verglichenen Aufforderung. Gesucht ist das Zeichen für die Frage."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-writing-word-end",
    grade: 3,
    subject: "Rechtschreibung",
    unit: "Wortende",
    title: "Rad und Rat unterscheiden",
    goal: "Du prüfst den letzten Buchstaben mit Bedeutung und Verlängerung.",
    steps: [
      WorkshopStep(
          "Zwei Wörter vergleichen",
          "Rad und Rat klingen am Ende gleich. Ein Rad gehört zum Fahrrad; ein Rat ist ein Tipp.",
          ["Rad: Fahrrad", "Rat: Tipp"]),
      WorkshopStep(
          "Das Wort verlängern",
          "Die Mehrzahl Räder zeigt das d von Rad. Für Rat hilft das verwandte Wort raten: Jemandem einen Rat geben heißt auch, jemandem etwas zu raten.",
          ["Rad → Räder"]),
      WorkshopStep(
          "Die Bedeutung beachten",
          "Welche Schreibung passt, hängt davon ab, welches Wort du meinst.",
          ["Fahrrad → Rad"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Ein Bild als Bedeutungsanker nutzen",
          "Stelle dir ein Fahrrad mit zwei Rädern vor. Verbinde dieses Bild mit Rad.",
          ["zwei Räder"]),
      WorkshopStep(
          "Ein und viele sprechen",
          "Sage ein Rad und viele Räder. Höre auf den Laut vor er in Räder.",
          ["Rad – Räder"]),
    ],
    mistake:
        "Beide Schreibungen existieren. Entscheide nach Bedeutung und einer passenden Verlängerung.",
    challenge:
        "Gemeint ist ein Teil des Fahrrads. Welche Schreibung passt: Rad oder Rat?",
    answers: ["Rad"],
    answerExplanation:
        "Zum Fahrrad gehört ein Rad. Die Mehrzahl Räder zeigt das d.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Rat"],
          message:
              "Rat bedeutet hier ein Tipp. Beim Fahrrad ist Rad mit d gemeint."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-writing-st-sp",
    grade: 3,
    subject: "Rechtschreibung",
    unit: "St oder Sp",
    title: "Spiegel mit Sp",
    goal: "Du prüfst eine Wortanfangsgruppe an einer vollständigen Vorlage.",
    steps: [
      WorkshopStep("Das Wort lesen",
          "Spiegel beginnt mit Sp. Danach folgen iegel.", ["Sp + iegel"]),
      WorkshopStep(
          "Den Unterschied sehen",
          "St und Sp unterscheiden sich im zweiten Buchstaben. Für Spiegel brauchst du p.",
          ["St ≠ Sp"]),
      WorkshopStep(
          "Die ganze Schreibung kontrollieren",
          "Lies Spiegel nach dem Einsetzen vollständig, nicht nur den Anfang.",
          ["Spiegel"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Die Anfangsgruppe abdecken",
          "Schreibe Spiegel auf und decke Sp ab. Ergänze die Gruppe aus dem Gedächtnis.",
          ["___iegel"]),
      WorkshopStep(
          "Mit einem verwandten Wort prüfen",
          "Auch spiegeln beginnt mit sp. Die gemeinsame Wortfamilie hilft.",
          ["Spiegel", "spiegeln"]),
    ],
    mistake:
        "Vergleiche die vollständige Wortfamilie, wenn dir der Anfang unsicher ist.",
    challenge: "Was ergänzt ___iegel zu Spiegel: St oder Sp?",
    answers: ["Sp"],
    answerExplanation: "Spiegel beginnt mit Sp.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["St"],
          message: "Der zweite Buchstabe muss p sein: Spiegel."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-writing-frequent",
    grade: 4,
    subject: "Rechtschreibung",
    unit: "Haeufige Woerter",
    title: "Nämlich ohne zusätzliches h in der Mitte",
    goal: "Du kontrollierst eine häufige Fehlerstelle gezielt.",
    steps: [
      WorkshopStep(
          "Die Wortform lesen",
          "Die richtige Schreibung lautet nämlich. Zwischen ä und m steht kein h.",
          ["nämlich"]),
      WorkshopStep(
          "Die Fehlerstelle eingrenzen",
          "Nähmlich wäre falsch. Das h am Ende gehört dagegen zur Buchstabengruppe ch und bleibt erhalten.",
          ["nä + mlich", "ch am Ende"]),
      WorkshopStep(
          "Gezielt vergleichen",
          "Kontrolliere nur die Stelle ä–m und danach das vollständige Wort.",
          ["n | ä | m | l | i | c | h"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Eine Merkkarte schreiben",
          "Markiere ä und m direkt nebeneinander. Lasse das ch am Ende unverändert.",
          ["nä[m]lich"]),
      WorkshopStep(
          "Abdecken und prüfen",
          "Schreibe nämlich aus dem Gedächtnis und vergleiche die Mitte mit der Vorlage.",
          ["nämlich"]),
    ],
    mistake:
        "Entferne nicht jedes h: Nur zwischen ä und m gehört keines hin. Das h in ch bleibt.",
    challenge: "Welche Schreibweise ist richtig: nämlich oder nähmlich?",
    answers: ["nämlich"],
    answerExplanation:
        "Nämlich hat kein h zwischen ä und m; das ch am Ende bleibt.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["nähmlich", "nämlic"],
          message:
              "Prüfe genau die Mitte: ä wird direkt von m gefolgt. Am Ende steht weiterhin ch."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-writing-capital",
    grade: 4,
    subject: "Rechtschreibung",
    unit: "Gross und klein",
    title: "Etwas Schönes",
    goal:
        "Du erkennst eine Eigenschaft, die in einer Wortgruppe als Nomen gebraucht wird.",
    steps: [
      WorkshopStep(
          "Die normale Eigenschaft lesen",
          "In ein schönes Bild beschreibt schönes das Nomen Bild und beginnt klein.",
          ["ein schönes Bild"]),
      WorkshopStep(
          "Die nominale Verwendung erkennen",
          "In etwas Schönes steht Schönes selbst für etwas. Es wird hier als Nomen verwendet und beginnt groß.",
          ["etwas Schönes"]),
      WorkshopStep(
          "Den Kontext erhalten",
          "Die Schreibweise hängt von der konkreten Wortgruppe ab. Nicht jedes Vorkommen von schön wird groß.",
          ["schönes Bild", "etwas Schönes"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Zwei Gruppen vergleichen",
          "Stelle ein schönes Lied und etwas Schönes gegenüber. In der zweiten Gruppe steht kein eigenes Nomen wie Lied dahinter.",
          ["schönes Lied", "etwas Schönes"]),
      WorkshopStep(
          "Nur die richtige Form einsetzen",
          "Schreibe die Wortgruppe etwas Schönes und prüfe S am Anfang.",
          ["etwas [S]chönes"]),
    ],
    mistake:
        "Beurteile die vollständige Wortgruppe. Hier wird die Eigenschaft wie ein Nomen gebraucht.",
    challenge:
        "Schreibe die fehlende Form in etwas ___: Schönes mit großem Anfang und sonst kleinen Buchstaben.",
    answers: ["Schönes"],
    answerExplanation:
        "In etwas Schönes wird Schönes nominal verwendet und beginnt groß.",
    caseSensitive: true,
    responseHints: [
      WorkshopResponseHint(
          answers: ["schönes", "SCHÖNES"],
          message:
              "Für diese Wortgruppe brauchst du großes S und kleine übrige Buchstaben: Schönes."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-writing-double",
    grade: 4,
    subject: "Rechtschreibung",
    unit: "Doppelmitlaut",
    title: "Der Wortstamm renn bleibt erhalten",
    goal: "Du überträgst eine Doppelstelle in eine gebeugte Verbform.",
    steps: [
      WorkshopStep(
          "Die Grundform lesen",
          "Rennen wird mit nn geschrieben. Der Wortstamm lautet renn.",
          ["renn + en"]),
      WorkshopStep(
          "Die Form bilden",
          "In er rennt fällt en weg und t kommt dazu. Die beiden n bleiben im Stamm erhalten.",
          ["renn + t = rennt"]),
      WorkshopStep(
          "Genau kontrollieren",
          "Rennt enthält zwei n und ein t. Es werden weder ein n entfernt noch drei n geschrieben.",
          ["r | e | n | n | t"]),
    ],
    alternativeSteps: [
      WorkshopStep("Wortbausteine legen", "Lege renn vor t und lies rennt.",
          ["renn | t"]),
      WorkshopStep(
          "Mit einer zweiten Form vergleichen",
          "Wir rennen und er rennt enthalten denselben Stamm renn.",
          ["wir rennen", "er rennt"]),
    ],
    mistake:
        "Die Endung ändert sich, die Doppelstelle im Stamm bleibt hier bestehen.",
    challenge: "Ergänze richtig: Er ___. Wähle rennt oder rent.",
    answers: ["rennt"],
    answerExplanation: "Die Form er rennt enthält wie rennen zwei n.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["rent", "rennnt"],
          message:
              "Der Stamm ist renn mit genau zwei n. Dazu kommt ein t: rennt."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-writing-length",
    grade: 4,
    subject: "Rechtschreibung",
    unit: "Dehnungen",
    title: "Wieder bedeutet noch einmal",
    goal: "Du nutzt die Bedeutung für eine passende Schreibung.",
    steps: [
      WorkshopStep(
          "Die Bedeutung lesen",
          "Wieder bedeutet erneut oder noch einmal: Lumo liest den Satz wieder.",
          ["wieder = erneut"]),
      WorkshopStep("Die Schreibung prüfen",
          "Dieses Wort wird mit ie geschrieben.", ["w + ie + der"]),
      WorkshopStep(
          "Ein anderes Wort abgrenzen",
          "Wider ohne e kann gegen bedeuten, zum Beispiel in wider Erwarten. Das ist eine andere Bedeutung.",
          ["wieder: erneut", "wider: gegen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Eine Ersatzprobe machen",
          "Ersetze wieder im Beispielsatz durch noch einmal. Die Bedeutung bleibt erhalten.",
          ["Lumo liest noch einmal."]),
      WorkshopStep("Die passende Karte wählen",
          "Ordne erneut zur Karte wieder mit ie.", ["erneut → wieder"]),
    ],
    mistake: "Entscheide nach der Bedeutung im Satz. Hier ist erneut gemeint.",
    challenge:
        "Ergänze im Sinn von noch einmal: Ich lese den Satz ___. Schreibe wieder oder wider.",
    answers: ["wieder"],
    answerExplanation:
        "Für erneut oder noch einmal schreibt man wieder mit ie.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["wider"],
          message:
              "Wider ohne e hat eine andere Bedeutung. Hier passt wieder = noch einmal."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-writing-word-end",
    grade: 4,
    subject: "Rechtschreibung",
    unit: "Wortende",
    title: "Berg mit Berge prüfen",
    goal: "Du überprüfst einen Endkonsonanten durch Verlängern.",
    steps: [
      WorkshopStep(
          "Den Klang beachten",
          "Am Ende von Berg klingt der letzte Laut wie k. Die Schreibung lässt sich am Klang allein schwer unterscheiden.",
          ["Berg"]),
      WorkshopStep(
          "Die Mehrzahl bilden",
          "Berge verlängert das Wort. Vor e hörst du das g deutlicher.",
          ["Berg → Berge"]),
      WorkshopStep("Die Grundform schreiben", "Das g bleibt in Berg erhalten.",
          ["Berge → Berg"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Eine Wortfamilie sammeln",
          "Vergleiche Berg, Berge und bergig. Suche den gemeinsamen geschriebenen Teil.",
          ["Berg", "Berge", "bergig"]),
      WorkshopStep("Die letzte Stelle kontrollieren",
          "Schreibe Berg und erkläre die Endung mit Berge.", ["g wegen Berge"]),
    ],
    mistake:
        "Prüfe den letzten Buchstaben durch eine passende längere Wortform.",
    challenge:
        "Welcher Endbuchstabe gehört in Ber_: g oder k? Nutze die Mehrzahl Berge.",
    answers: ["g"],
    answerExplanation: "Die Verlängerung Berge zeigt das g.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["k"],
          message:
              "Am Ende klingt es ähnlich wie k. Vor dem e in Berge wird das g deutlich."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-writing-st-sp",
    grade: 4,
    subject: "Rechtschreibung",
    unit: "St oder Sp",
    title: "Sp bleibt in versprechen erhalten",
    goal: "Du erkennst eine Buchstabengruppe auch nach einer Vorsilbe.",
    steps: [
      WorkshopStep(
          "Das Grundwort lesen", "Sprechen beginnt mit sp.", ["sprechen"]),
      WorkshopStep(
          "Die Vorsilbe ergänzen",
          "Mit ver davor entsteht versprechen. Die Gruppe sp bleibt im Wort erhalten.",
          ["ver + sprechen"]),
      WorkshopStep(
          "Wortteile zum Prüfen nutzen",
          "Zerlege das Wort in ver und sprechen. So erkennst du die richtige Schreibung in der Mitte.",
          ["ver|sprechen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Die Vorsilbe abdecken",
          "Decke ver ab und lies den übrigen Teil sprechen.",
          ["ver + sprechen"]),
      WorkshopStep(
          "Die gesamte Form schreiben",
          "Setze die Teile wieder zusammen und prüfe s–p direkt nach ver.",
          ["versprechen"]),
    ],
    mistake:
        "Eine Vorsilbe verändert hier nicht die Anfangsschreibung des Grundworts sprechen.",
    challenge: "Ergänze ver___rechen zu versprechen. Schreibe sp oder st.",
    answers: ["sp"],
    answerExplanation: "Nach ver folgt der Wortteil sprechen mit sp.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["st"],
          message:
              "Das Grundwort lautet sprechen. Deshalb bleibt sp auch in versprechen erhalten."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-writing-word",
    grade: 1,
    subject: "Schreiben",
    unit: "Wort schreiben",
    title: "Ein Wort anschauen und übertragen",
    goal: "Du schreibst ein kurzes Wort nach einer sichtbaren Vorlage.",
    steps: [
      WorkshopStep(
          "Die Vorlage lesen",
          "Die Vorlage lautet Maus. Lies das ganze Wort, bevor du schreibst.",
          ["Maus"]),
      WorkshopStep(
          "Buchstaben übertragen",
          "Schreibe M, a, u und s in derselben Reihenfolge. Das Namenwort beginnt groß.",
          ["M | a | u | s"]),
      WorkshopStep(
          "Vergleichen",
          "Prüfe Anfang, Mitte und Ende an der Vorlage. In der Schreibübung kannst du danach die Form mit dem Stift oder Finger üben.",
          ["Vorlage ↔ eigenes Wort"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "In einem Zug merken",
          "Schaue Maus an, decke es ab und schreibe es. Decke die Vorlage zum Prüfen wieder auf.",
          ["anschauen", "abdecken", "prüfen"]),
      WorkshopStep(
          "Eine Stelle verbessern",
          "Wenn ein Buchstabe fehlt, vergleiche die Wörter von links nach rechts und ergänze die passende Stelle.",
          ["M a u s"]),
    ],
    mistake:
        "Übertrage alle vier Buchstaben in der richtigen Reihenfolge. Hier prüfen wir die getippte Wortform, nicht deine Handschrift.",
    challenge: "Schreibe die Vorlage genau ab, ohne Satzzeichen: Maus",
    answers: ["Maus"],
    answerExplanation: "Die Vorlage lautet Maus: großes M, danach a, u und s.",
    caseSensitive: true,
    responseHints: [
      WorkshopResponseHint(
          answers: ["maus", "Mus", "MAUS"],
          message:
              "Vergleiche jeden Buchstaben mit Maus. Nur M ist großgeschrieben."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-writing-sentence",
    grade: 1,
    subject: "Schreiben",
    unit: "Satz abschreiben",
    title: "Zwei Wörter und ein Punkt",
    goal: "Du überträgst eine kurze Satzvorlage mit Abständen.",
    steps: [
      WorkshopStep("Den Satz lesen",
          "Lies: Mia malt. Verstehe zuerst, was der Satz sagt.", ["Mia malt."]),
      WorkshopStep(
          "Wort für Wort schreiben",
          "Schreibe Mia, lasse einen Abstand und schreibe malt. Der Punkt schließt den Satz ab.",
          ["Mia | malt | ."]),
      WorkshopStep(
          "Die Vorlage vergleichen",
          "Prüfe großes M, alle Buchstaben, Wortabstand und Punkt. Die Handschrift übst du anschließend im vorhandenen Schreibbereich.",
          ["Anfang", "Abstand", "Endzeichen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Wörter auf Karten legen",
          "Lege Mia und malt nebeneinander und danach einen Punkt.",
          ["Mia", "malt", "."]),
      WorkshopStep(
          "Rückwärts kontrollieren",
          "Prüfe zuerst den Punkt, dann malt und zum Schluss Mia. So überliest du weniger leicht eine Stelle.",
          ["Ende → Anfang"]),
    ],
    mistake:
        "Achte auf den großen Anfang und den Punkt. Diese Textprüfung bewertet keine gezeichneten Buchstaben.",
    challenge: "Schreibe die Vorlage genau ab: Mia malt.",
    answers: ["Mia malt."],
    answerExplanation:
        "Die vollständige Vorlage hat großes M, zwei Wörter mit Abstand und einen Punkt.",
    caseSensitive: true,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Mia malt", "mia malt.", "Miamalt."],
          message:
              "Prüfe den großen Anfang, den Wortabstand und den abschließenden Punkt."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-writing-stroke",
    grade: 1,
    subject: "Schreiben",
    unit: "Schwunguebung",
    title: "Eine Welle in Ruhe vorbereiten",
    goal: "Du verstehst die Bewegungsfolge einer angeleiteten Schwungübung.",
    steps: [
      WorkshopStep(
          "Die Bewegungsfolge anschauen",
          "Für diese Übung geht die Linie zuerst nach oben und danach nach unten. Es entsteht eine Welle.",
          ["oben → unten"]),
      WorkshopStep(
          "Ohne Druck vormachen",
          "Zeichne die Welle zuerst langsam mit dem Finger in die Luft. Es geht um die Folge, nicht um Schnelligkeit.",
          ["langsam nach oben", "langsam nach unten"]),
      WorkshopStep(
          "Im Schreibbereich ausprobieren",
          "Öffne anschließend die Schwungübung. Dort kannst du die Bewegung tatsächlich zeichnen. Die Frage hier prüft nur die Anweisung.",
          ["Verstehen → Zeichnen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Richtungswörter sprechen",
          "Sage oben, unten im ruhigen Wechsel und bewege den Finger passend dazu.",
          ["oben", "unten"]),
      WorkshopStep(
          "Eine kurze Reihe üben",
          "Zeichne nur wenige Wellen und vergleiche die Folge. Mache eine Pause, wenn du möchtest.",
          ["kurze Reihe", "Pause möglich"]),
    ],
    mistake:
        "Folge der ausdrücklich vorgegebenen Bewegungsfolge. Der Textcheck beurteilt nicht die Qualität deiner Striche.",
    challenge:
        "In dieser Übung geht die Linie zuerst nach oben und danach nach ___. Schreibe oben oder unten.",
    answers: ["unten"],
    answerExplanation: "Die vorgegebene Folge lautet oben, dann unten.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["oben"],
          message:
              "Oben ist schon der erste Schritt. Danach folgt in dieser Übung unten."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-writing-numbers",
    grade: 1,
    subject: "Schreiben",
    unit: "Zahlen schreiben",
    title: "Ziffer und Zahlwort verbinden",
    goal: "Du überträgst das Zahlwort drei in die passende Ziffer.",
    steps: [
      WorkshopStep("Die Menge vorstellen",
          "Lege drei kleine Steine hin und zähle jeden einmal.", ["1, 2, 3"]),
      WorkshopStep(
          "Das Zeichen ansehen",
          "Die Ziffer 3 steht für die Anzahl drei. Schau die Vorlage genau an.",
          ["drei → 3"]),
      WorkshopStep(
          "Schreiben und Form üben",
          "Tippe zuerst 3. In der anschließenden Schreibübung kannst du ihre Form nachfahren und zeichnen.",
          ["3"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Finger als Hilfe nutzen",
          "Zeige drei Finger und ordne ihnen die Ziffer 3 zu.",
          ["drei Finger → 3"]),
      WorkshopStep(
          "Mit einer Nachbarzahl vergleichen",
          "2 steht für zwei, 3 für drei. Prüfe, welche Anzahl gefragt ist.",
          ["2 ≠ 3"]),
    ],
    mistake:
        "Gesucht ist die Ziffer, nicht das ausgeschriebene Zahlwort. Der Textcheck prüft keine Stiftbewegung.",
    challenge: "Schreibe die Ziffer zum Zahlwort drei.",
    answers: ["3"],
    answerExplanation: "Die Ziffer für drei lautet 3.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["2", "drei"],
          message:
              "Drei ist bereits das Zahlwort. Die Aufgabe möchte das Zahlzeichen 3."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-writing-letters",
    grade: 2,
    subject: "Schreiben",
    unit: "Buchstaben nachspuren",
    title: "b und B gehören zusammen",
    goal: "Du verbindest Klein- und Großbuchstaben vor dem Nachspuren.",
    steps: [
      WorkshopStep(
          "Die Formen ansehen",
          "Kleines b und großes B sehen unterschiedlich aus, gehören aber als Buchstabenpaar zusammen.",
          ["b ↔ B"]),
      WorkshopStep(
          "Die Vorlage prüfen",
          "Vergleiche die Rundungen und den senkrechten Teil an der gezeigten Schriftvorlage. Verwende genau die Form aus deiner Schreibübung.",
          ["klein: b", "groß: B"]),
      WorkshopStep(
          "Die Form nachfahren",
          "Öffne danach das Nachspuren. Folge dort der vorhandenen Vorlage; der Textcheck fragt nur nach dem Buchstabenpaar.",
          ["Vorlage → nachspuren"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Mit dem Finger in der Luft vorbereiten",
          "Fahre die gewählte Vorlagenform langsam nach, bevor du auf Papier oder Bildschirm schreibst.",
          ["langsam nachfahren"]),
      WorkshopStep(
          "Das Paar in Wörtern finden",
          "Suche b in schreiben und B in Buch. Du erkennst denselben Buchstaben in zwei Formen.",
          ["schreiben", "Buch"]),
    ],
    mistake: "Verwechsle b nicht mit d. Gesucht ist seine Großbuchstabenform.",
    challenge: "Schreibe den Großbuchstaben zum kleinen b.",
    answers: ["B"],
    answerExplanation: "Zu b gehört der Großbuchstabe B.",
    caseSensitive: true,
    responseHints: [
      WorkshopResponseHint(
          answers: ["b", "D", "d"],
          message: "D gehört zu d. Das Buchstabenpaar hier lautet b und B."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-writing-word",
    grade: 2,
    subject: "Schreiben",
    unit: "Wort schreiben",
    title: "Ein Wort mit Umlaut übertragen",
    goal: "Du schreibst eine sichtbare Wortvorlage mit allen Buchstaben ab.",
    steps: [
      WorkshopStep("Die Vorlage lesen",
          "Lies Bäume. Der Umlaut ä gehört zu dieser Mehrzahlform.", ["Bäume"]),
      WorkshopStep(
          "Die schwierige Stelle beachten",
          "Übertrage B, ä, u, m und e. Achte auch auf die Umlautpunkte.",
          ["B | ä | u | m | e"]),
      WorkshopStep(
          "Die getippte Form prüfen",
          "Vergleiche Bäume mit deiner Eingabe. In der anschließenden Schreibübung wird die Form gezeichnet; hier prüfen wir nur den Text.",
          ["Bäume"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Wortteile markieren",
          "Markiere Bäu und me als Schreibhilfe. Setze sie danach ohne Trennzeichen zusammen.",
          ["Bäu | me"]),
      WorkshopStep(
          "Einzahl zum Erinnern nutzen",
          "Baum wird in der Mehrzahl zu Bäume. Diese Verbindung hilft, ä zu behalten.",
          ["Baum → Bäume"]),
    ],
    mistake:
        "Achte auf den Umlaut und den großen Anfang. Übertrage die vorgegebene Form genau.",
    challenge: "Schreibe die Vorlage genau ab, ohne Satzzeichen: Bäume",
    answers: ["Bäume"],
    answerExplanation: "Die Vorlage Bäume enthält großes B und den Umlaut ä.",
    caseSensitive: true,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Baume", "bäume", "BÄUME"],
          message:
              "Vergleiche mit der Vorlage: großes B, danach äume klein und ä mit Umlautpunkten."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-writing-stroke",
    grade: 2,
    subject: "Schreiben",
    unit: "Schwunguebung",
    title: "Große und kleine Schlaufen abwechseln",
    goal: "Du hältst eine vorgegebene Folge in einer Schwungreihe ein.",
    steps: [
      WorkshopStep(
          "Die Regel lesen",
          "Für diese Reihe gilt: große Schlaufe, kleine Schlaufe, große Schlaufe, kleine Schlaufe.",
          ["groß – klein – groß – klein"]),
      WorkshopStep(
          "Die Bewegung vorbereiten",
          "Zeichne die Folge langsam mit dem Finger in die Luft. Entscheidend ist hier der Wechsel der Größe.",
          ["groß → klein"]),
      WorkshopStep(
          "Die echte Schreibübung nutzen",
          "Zeichne die Reihe danach im vorhandenen Schreibbereich. Der Textcheck prüft nur, ob du die Folge verstanden hast.",
          ["Muster verstehen", "Schlaufen zeichnen"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Zwei Karten nutzen",
          "Lege groß und klein wiederholt nebeneinander. Fahre mit dem Finger durch die Kartenfolge.",
          ["groß | klein | groß | klein"]),
      WorkshopStep(
          "Nach jeweils zwei stoppen",
          "Prüfe nach einer großen und einer kleinen Schlaufe, ob das Paar zur Vorlage passt.",
          ["ein Paar: groß + klein"]),
    ],
    mistake:
        "Wende genau das vorgegebene Wechselmuster an. Die Textantwort bewertet nicht die gezeichnete Form.",
    challenge:
        "Es gilt groß, klein, groß, klein. Welche Größe folgt in diesem Wechselmuster nach groß?",
    answers: ["klein"],
    answerExplanation:
        "In der festgelegten Folge wechseln große und kleine Schlaufen.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["groß"],
          message:
              "Nach einer großen folgt in diesem Muster eine kleine Schlaufe."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-writing-numbers",
    grade: 2,
    subject: "Schreiben",
    unit: "Zahlen schreiben",
    title: "14 und 41 unterscheiden",
    goal: "Du schreibst eine zweistellige Zahl in richtiger Stellenfolge.",
    steps: [
      WorkshopStep(
          "Die Stellen lesen",
          "14 besteht aus einem Zehner und vier Einern. Links steht der Zehner.",
          ["1 Zehner", "4 Einer"]),
      WorkshopStep(
          "Das Zahlwort verstehen",
          "Vierzehn heißt 14. Obwohl vier im Wort zuerst gesprochen wird, steht die 4 rechts bei den Einern.",
          ["vierzehn → 14"]),
      WorkshopStep(
          "Mit der Umkehrung vergleichen",
          "41 sind vier Zehner und ein Einer. Die Vertauschung ergibt eine andere Zahl.",
          ["14 ≠ 41"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Eine Stellentafel nutzen",
          "Schreibe Z über die linke und E über die rechte Stelle. Trage 1 und 4 ein.",
          ["Z | E", "1 | 4"]),
      WorkshopStep(
          "Mit Mengen prüfen",
          "Stelle dir eine Zehnerstange und vier einzelne Steine vor. Das sind 14.",
          ["10 + 4 = 14"]),
    ],
    mistake:
        "Behalte die Zehner links und die Einer rechts. Der Textcheck prüft die Zahlenfolge, nicht die Handschrift.",
    challenge: "Schreibe vierzehn mit Ziffern.",
    answers: ["14"],
    answerExplanation:
        "Vierzehn wird 14 geschrieben: ein Zehner und vier Einer.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["41", "vierzehn"],
          message:
              "41 ist einundvierzig. Für vierzehn brauchst du links 1 und rechts 4."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-writing-letters",
    grade: 3,
    subject: "Schreiben",
    unit: "Buchstaben nachspuren",
    title: "Umlautpunkte gehören zur Form",
    goal: "Du verbindest einen kleinen Umlaut mit seiner Großform.",
    steps: [
      WorkshopStep(
          "Die Zeichen vergleichen",
          "Ö und O sind verschiedene Buchstabenformen. Die zwei Punkte gehören zum Umlaut Ö.",
          ["O", "Ö"]),
      WorkshopStep(
          "Das Buchstabenpaar merken",
          "Zum kleinen ö gehört das große Ö. Beim Vergrößern bleiben die Umlautpunkte erhalten.",
          ["ö ↔ Ö"]),
      WorkshopStep(
          "Mit der Vorlage nachspuren",
          "Nutze danach die Originalvorlage im Schreibbereich. Der Textcheck erkennt nur die getippte Buchstabenform.",
          ["Vorlage → nachspuren"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Die Form in zwei Teilen sehen",
          "Betrachte zuerst den Grundkörper und danach die beiden Punkte. Beides gehört zum vollständigen Ö.",
          ["Grundkörper", "zwei Punkte"]),
      WorkshopStep(
          "Im Wort entdecken",
          "Suche Ö am Anfang von Österreich. Vergleiche es mit dem kleinen ö in schön.",
          ["Österreich", "schön"]),
    ],
    mistake: "Ein O ohne Punkte ist nicht derselbe Buchstabe wie Ö.",
    challenge: "Schreibe den Großbuchstaben zum kleinen ö.",
    answers: ["Ö"],
    answerExplanation: "Zum kleinen ö gehört das große Ö mit zwei Punkten.",
    caseSensitive: true,
    responseHints: [
      WorkshopResponseHint(
          answers: ["O", "ö"],
          message: "Behalte die zwei Punkte und wähle die Großform Ö."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-writing-word",
    grade: 3,
    subject: "Schreiben",
    unit: "Wort schreiben",
    title: "Ein zusammengesetztes Wort in Teilen schreiben",
    goal: "Du überträgst ein längeres Nomen ohne fehlende Wortteile.",
    steps: [
      WorkshopStep(
          "Die Vorlage zerlegen",
          "Haustür besteht aus Haus und Tür. Lies beide Teile nacheinander.",
          ["Haus", "Tür"]),
      WorkshopStep(
          "Als ein Wort schreiben",
          "Verbinde die Teile zu Haustür. In der Mitte steht kein Leerzeichen und Tür wird dort nicht mit großem T geschrieben.",
          ["Haustür"]),
      WorkshopStep(
          "Am Ende kontrollieren",
          "Prüfe großes H, vollständiges Haus und tür mit ü. Die Schreibform übst du im vorhandenen Schreibbereich.",
          ["H + aus + tür"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "In Portionen merken",
          "Decke die Vorlage ab und erinnere dich an Haus und tür. Verbinde die Teile beim Schreiben.",
          ["Haus | tür"]),
      WorkshopStep(
          "Vom Grundwort aus prüfen",
          "Tür ist der letzte Teil. Kontrolliere von dort rückwärts, ob auch Haus vollständig ist.",
          ["tür ← Haus"]),
    ],
    mistake:
        "Das zusammengesetzte Nomen wird zusammengeschrieben und beginnt nur am Wortanfang groß.",
    challenge: "Schreibe die Vorlage genau ab, ohne Satzzeichen: Haustür",
    answers: ["Haustür"],
    answerExplanation:
        "Haustür ist ein Wort mit großem H, kleinem t in der Mitte und ü.",
    caseSensitive: true,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Haus Tür", "Haustur", "hausTür", "haustür"],
          message:
              "Prüfe Wortabstand, Großschreibung und Umlaut an der Vorlage Haustür."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-writing-stroke",
    grade: 3,
    subject: "Schreiben",
    unit: "Schwunguebung",
    title: "Eine Reihe gleichmäßig fortsetzen",
    goal: "Du verstehst die festgelegte Arbeitsrichtung einer Schreibreihe.",
    steps: [
      WorkshopStep(
          "Den Start festlegen",
          "Für diese Übung beginnt die Reihe links und wird nach rechts fortgesetzt.",
          ["Start links → weiter rechts"]),
      WorkshopStep(
          "Die Form ruhig wiederholen",
          "Zeichne die vorgegebene Schleife langsam mehrfach. Vergleiche Abstände mit der Vorlage, ohne dich zu beeilen.",
          ["ruhige Wiederholung"]),
      WorkshopStep(
          "Im Schreibbereich prüfen",
          "Nutze die dortige Vorlage zum tatsächlichen Zeichnen. Der Textcheck fragt nur nach der Anweisung.",
          ["Zeichnen in der Schreibübung"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Start und Ziel markieren",
          "Lege einen Startpunkt links und ein Ziel rechts. Fahre die Richtung zuerst ohne Stift nach.",
          ["Start → Ziel"]),
      WorkshopStep(
          "In kurzen Abschnitten üben",
          "Zeichne wenige Formen und halte kurz an, um Abstände und Verlauf anzusehen.",
          ["kurzer Abschnitt", "vergleichen"]),
    ],
    mistake:
        "Beachte die hier vorgegebene Richtung. Das ist keine Bewertung deiner einzelnen Striche.",
    challenge:
        "In dieser Reihe beginnst du links und schreibst nach ___. Schreibe rechts oder links.",
    answers: ["rechts"],
    answerExplanation: "Die angegebene Richtung führt von links nach rechts.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["links"],
          message:
              "Links ist der Startpunkt. Von dort wird die Reihe nach rechts fortgesetzt."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-writing-numbers",
    grade: 3,
    subject: "Schreiben",
    unit: "Zahlen schreiben",
    title: "Die Null hält ihren Platz",
    goal: "Du schreibst eine dreistellige Zahl mit einer leeren Zehnerstelle.",
    steps: [
      WorkshopStep(
          "Die Zahl zerlegen",
          "205 besteht aus zwei Hundertern, null Zehnern und fünf Einern.",
          ["H: 2", "Z: 0", "E: 5"]),
      WorkshopStep(
          "Die Null schreiben",
          "Die 0 steht zwischen 2 und 5. Sie hält die Zehnerstelle frei.",
          ["2 | 0 | 5"]),
      WorkshopStep(
          "Mit einer anderen Zahl vergleichen",
          "Ohne 0 entstünde 25. Das wären zwei Zehner statt zwei Hunderter.",
          ["205 ≠ 25"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Eine Stellentafel zeichnen",
          "Trage 2, 0 und 5 in H, Z und E ein. Jede Stelle bekommt eine Ziffer.",
          ["H Z E", "2 0 5"]),
      WorkshopStep(
          "Die Summe prüfen",
          "200 + 0 + 5 ergibt 205. Lies die Zahl danach als zweihundertfünf.",
          ["200 + 0 + 5 = 205"]),
    ],
    mistake:
        "Lass die Null an der Zehnerstelle nicht weg. Hier wird die getippte Zahl geprüft, nicht die Stiftform.",
    challenge: "Schreibe zweihundertfünf mit Ziffern.",
    answers: ["205"],
    answerExplanation:
        "Zweihundertfünf wird 205 geschrieben, mit 0 an der Zehnerstelle.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["25", "250"],
          message:
              "25 und 250 verteilen die Stellen anders. Gesucht sind zwei Hunderter, null Zehner und fünf Einer."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-writing-letters",
    grade: 4,
    subject: "Schreiben",
    unit: "Buchstaben nachspuren",
    title: "Ä und A sorgfältig unterscheiden",
    goal: "Du überträgst einen Buchstaben mit seinen vollständigen Merkmalen.",
    steps: [
      WorkshopStep(
          "Die Formen ansehen",
          "A und Ä teilen einen Grundkörper. Die zwei Punkte machen daraus den Umlaut Ä.",
          ["A", "Ä"]),
      WorkshopStep(
          "Klein- und Großform verbinden",
          "Zum kleinen ä gehört das große Ä. Die Großschreibung entfernt die Punkte nicht.",
          ["ä ↔ Ä"]),
      WorkshopStep(
          "Nach der Vorlage zeichnen",
          "Öffne das vorhandene Nachspuren und nutze die dortige Schriftvorlage. Der Textcheck ist nur eine Zeichenprüfung.",
          ["Vorlage beibehalten"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Merkmale einzeln prüfen",
          "Vergleiche Grundkörper und Punkte getrennt. Zusammen bilden sie das gewünschte Zeichen.",
          ["Grundkörper + Punkte"]),
      WorkshopStep(
          "Im Wort wiederfinden",
          "Lies Äpfel und suche den Umlaut am Anfang. Vergleiche danach das kleine ä in Bäume.",
          ["Äpfel", "Bäume"]),
    ],
    mistake:
        "Übertrage alle Merkmale des Umlauts. Ein A ohne Punkte reicht hier nicht.",
    challenge: "Schreibe den Großbuchstaben zum kleinen ä.",
    answers: ["Ä"],
    answerExplanation: "Zum kleinen ä gehört das große Ä.",
    caseSensitive: true,
    responseHints: [
      WorkshopResponseHint(answers: [
        "A",
        "ä"
      ], message: "Der Umlaut braucht die zwei Punkte auch in der Großform Ä."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-writing-sentence",
    grade: 4,
    subject: "Schreiben",
    unit: "Satz abschreiben",
    title: "Eine Aufzählung genau übertragen",
    goal: "Du kopierst einen vollständigen Satz mit seinen Satzzeichen.",
    steps: [
      WorkshopStep(
          "Den Sinn lesen",
          "Die Vorlage lautet: Mia kauft Äpfel, Birnen und Brot. Lies den ganzen Satz vor dem Schreiben.",
          ["Mia kauft Äpfel, Birnen und Brot."]),
      WorkshopStep(
          "In Wortgruppen merken",
          "Merke dir Mia kauft und dann die Aufzählung. Zwischen Äpfel und Birnen steht ein Komma.",
          ["Mia kauft", "Äpfel, Birnen und Brot"]),
      WorkshopStep(
          "Mit der Vorlage vergleichen",
          "Prüfe Nomen, Umlaut, Komma, Wortabstände und den Punkt. Der Textcheck bewertet keine Handschriftqualität.",
          ["Äpfel,", "Birnen", "Brot."]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Abschnittweise abdecken",
          "Decke jeweils eine kurze Wortgruppe ab, schreibe sie und prüfe sie anschließend.",
          ["merken → schreiben → prüfen"]),
      WorkshopStep(
          "Zeichen gesondert suchen",
          "Kontrolliere nach den Wörtern nur noch Komma und Punkt.",
          ["Komma innen", "Punkt am Ende"]),
    ],
    mistake: "Übertrage die vorgegebenen Wörter und Zeichen vollständig.",
    challenge: "Schreibe genau ab: Mia kauft Äpfel, Birnen und Brot.",
    answers: ["Mia kauft Äpfel, Birnen und Brot."],
    answerExplanation:
        "Die Vorlage hat ein Komma nach Äpfel und einen Punkt am Ende. Die Nomen beginnen groß.",
    caseSensitive: true,
    responseHints: [
      WorkshopResponseHint(answers: [
        "Mia kauft Äpfel Birnen und Brot.",
        "Mia kauft Äpfel, Birnen und Brot",
        "Mia kauft äpfel, Birnen und Brot."
      ], message: "Vergleiche Komma, Endpunkt und großes Ä mit der Vorlage."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-writing-stroke",
    grade: 4,
    subject: "Schreiben",
    unit: "Schwunguebung",
    title: "Form und Abstand bewusst kontrollieren",
    goal:
        "Du planst eine kurze Schwungübung mit einer klaren Beobachtungsfrage.",
    steps: [
      WorkshopStep(
          "Ein Merkmal auswählen",
          "Für diese Übung sollen die Abstände zwischen den vorgegebenen Formen ungefähr gleich bleiben.",
          ["ähnliche Abstände"]),
      WorkshopStep(
          "Langsam vergleichen",
          "Zeichne wenige Formen im Schreibbereich und vergleiche die Zwischenräume mit der Vorlage.",
          ["zeichnen", "Zwischenräume ansehen"]),
      WorkshopStep(
          "Gezielt wiederholen",
          "Wiederhole einen kurzen Abschnitt und achte erneut nur auf die Abstände. Diese Textfrage prüft die Anweisung, nicht deine Motorik.",
          ["ein Merkmal üben"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Hilfspunkte verwenden",
          "Du kannst auf Papier gleichmäßig gesetzte Punkte als Orientierung für die Reihe nutzen.",
          ["Punktabstände als Hilfe"]),
      WorkshopStep(
          "Eine kurze Pause einlegen",
          "Halte nach einem Abschnitt an und entscheide, ob du ihn noch einmal in Ruhe probieren möchtest.",
          ["Pause", "erneut vergleichen"]),
    ],
    mistake:
        "Gesucht ist das beobachtete Merkmal der Anweisung, nicht eine Bewertung deiner gezeichneten Reihe.",
    challenge:
        "In dieser Übung sollen die Abstände ungefähr gleich bleiben. Welches Merkmal kontrollierst du: Abstände oder Schreibtempo?",
    answers: ["Abstände", "die Abstände"],
    answerExplanation:
        "Die Anweisung nennt ausdrücklich die Abstände zwischen den Formen.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["Schreibtempo", "Tempo"],
          message:
              "Schnelligkeit ist hier nicht das Prüfkriterium. Beobachtet werden die Abstände."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-writing-numbers",
    grade: 4,
    subject: "Schreiben",
    unit: "Zahlen schreiben",
    title: "Eine fünfstellige Zahl lesbar schreiben",
    goal: "Du überträgst ein Zahlwort mit einer Nullstelle korrekt in Ziffern.",
    steps: [
      WorkshopStep(
          "Die Zahl in Gruppen lesen",
          "Zwölftausenddreihundertvier besteht aus 12 Tausendern und 304.",
          ["12 Tausender", "304"]),
      WorkshopStep(
          "Die Nullstelle erhalten",
          "304 enthält keine Zehner, aber vier Einer. Die Null bleibt deshalb zwischen 3 und 4.",
          ["3 Hunderter", "0 Zehner", "4 Einer"]),
      WorkshopStep(
          "Die Zahl schreiben",
          "Ohne Gruppierung lautet die Zahl 12304. Ein Abstand oder ein Punkt kann die Tausendergruppe abtrennen.",
          ["12304", "12 304", "12.304"]),
    ],
    alternativeSteps: [
      WorkshopStep(
          "Eine Stellenreihe verwenden",
          "Trage die Ziffern von Zehntausender bis Einer ein: 1, 2, 3, 0, 4.",
          ["ZT T H Z E", "1 2 3 0 4"]),
      WorkshopStep(
          "Die Summe als Probe nutzen",
          "12000 + 300 + 4 ergibt 12304. Prüfe dabei, dass die Zehnerstelle 0 bleibt.",
          ["12000 + 300 + 4"]),
    ],
    mistake:
        "Behalte die Null an der Zehnerstelle. Ein Komma wäre hier keine Tausendertrennung in der geübten deutschen Schreibweise.",
    challenge:
        "Schreibe zwölftausenddreihundertvier mit Ziffern. Du darfst die Tausendergruppe mit Abstand oder Punkt abtrennen.",
    answers: ["12304", "12 304", "12.304"],
    answerExplanation:
        "Die Zahl lautet 12304, auch lesbar als 12 304 oder 12.304.",
    caseSensitive: false,
    responseHints: [
      WorkshopResponseHint(
          answers: ["1234", "12,304", "12340"],
          message:
              "Prüfe die Stellen: 1 Zehntausender, 2 Tausender, 3 Hunderter, 0 Zehner, 4 Einer."),
    ],
  ),
];
