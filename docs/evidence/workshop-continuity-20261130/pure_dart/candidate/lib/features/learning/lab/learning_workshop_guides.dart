part of 'learning_workshop_catalog.dart';

// Original authored explanations, not copied curriculum text.
const _workshopGuides = <WorkshopGuide>[
  WorkshopGuide(
    id: "guide-g1-plus",
    grade: 1,
    subject: "Mathematik",
    unit: "Plus bis 10",
    title: "Plus heißt zusammenlegen",
    goal: "Zwei kleine Mengen verbinden und das Ergebnis erklären.",
    steps: [
      WorkshopStep(
          "Mengen sehen",
          "Lege drei Steine links und zwei rechts. Beide Mengen bleiben sichtbar.",
          ["3 Steine", "2 Steine"]),
      WorkshopStep(
          "Zusammenlegen",
          "Schiebe die beiden Gruppen zusammen. Du hast nichts weggenommen.",
          ["3", "+", "2"]),
      WorkshopStep(
          "Ergebnis prüfen",
          "Zähle oder erkenne die Gesamtmenge: fünf. Die Rechnung lautet 3 + 2 = 5.",
          ["3 + 2 = 5"]),
    ],
    mistake:
        "Zähle jeden Stein genau einmal. Der Plusstrich ist kein zusätzlicher Stein.",
    challenge:
        "Vier rote und zwei blaue Steine liegen zusammen. Wie viele sind es?",
    answers: ["6", "sechs"],
    answerExplanation: "4 + 2 = 6. Beide Gruppen gehören zur Gesamtmenge.",
  ),
  WorkshopGuide(
    id: "guide-g1-minus",
    grade: 1,
    subject: "Mathematik",
    unit: "Minus bis 10",
    title: "Minus heißt wegnehmen",
    goal: "Eine Ausgangsmenge und ihren Rest unterscheiden.",
    steps: [
      WorkshopStep(
          "Startmenge legen",
          "Lege sieben Plättchen. Sieben ist die Menge vor dem Wegnehmen.",
          ["7 Plättchen"]),
      WorkshopStep(
          "Etwas wegnehmen",
          "Schiebe drei Plättchen zur Seite. Diese drei zählen nicht mehr zum Rest.",
          ["7", "−", "3"]),
      WorkshopStep(
          "Rest erkennen",
          "Vier Plättchen bleiben liegen. Prüfe rückwärts: vier und drei ergeben wieder sieben.",
          ["7 − 3 = 4", "4 + 3 = 7"]),
    ],
    mistake:
        "Die weggenommenen Plättchen sind nicht die Antwort. Gefragt ist, was übrig bleibt.",
    challenge: "Du hast acht Plättchen und nimmst zwei weg. Wie viele bleiben?",
    answers: ["6", "sechs"],
    answerExplanation: "8 − 2 = 6. Die Probe lautet 6 + 2 = 8.",
  ),
  WorkshopGuide(
    id: "guide-g1-ten",
    model: WorkshopModels.bridge,
    grade: 1,
    subject: "Mathematik",
    unit: "Plus bis 20",
    title: "Über die Zehn bauen",
    goal: "Den zweiten Summanden passend zur Zehn zerlegen.",
    steps: [
      WorkshopStep(
          "Freie Plätze finden",
          "Acht Plättchen liegen im Zehnerfeld. Zwei Plätze fehlen bis zur Zehn.",
          ["8", "2 fehlen"]),
      WorkshopStep(
          "Zweite Menge teilen",
          "Für 8 + 5 zerlegst du die Fünf in zwei und drei. Zwei füllen das Feld.",
          ["5 = 2 + 3", "8 + 2 = 10"]),
      WorkshopStep(
          "Rest ergänzen",
          "Die drei übrigen Plättchen kommen zur Zehn dazu.",
          ["10 + 3 = 13", "8 + 5 = 13"]),
    ],
    mistake:
        "Nach der Zehn ist die Rechnung noch nicht fertig. Der restliche Teil gehört dazu.",
    challenge: "Rechne 9 + 4: erst bis zur Zehn, dann den Rest.",
    answers: ["13", "dreizehn"],
    answerExplanation: "9 + 1 = 10. Von vier bleiben drei: 10 + 3 = 13.",
  ),
  WorkshopGuide(
    id: "guide-g1-syllables",
    model: WorkshopModels.syllables,
    grade: 1,
    subject: "Deutsch",
    unit: "Silben",
    title: "Wörter in Sprechstücke teilen",
    goal: "Silben hören und wieder zu einem Wort verbinden.",
    steps: [
      WorkshopStep(
          "Wort langsam sprechen",
          "Sprich Banane langsam. Ziehe die Laute nicht einzeln auseinander.",
          ["Ba", "na", "ne"]),
      WorkshopStep(
          "Sprechstücke begleiten",
          "Klatsche einmal zu jedem Sprechstück: Ba – na – ne. Das sind drei Silben.",
          ["1: Ba", "2: na", "3: ne"]),
      WorkshopStep(
          "Wort verbinden",
          "Sprich die drei Teile wieder zusammen. Aus den Silben entsteht Banane.",
          ["Ba + na + ne", "Banane"]),
    ],
    mistake:
        "Zähle die Sprechstücke, nicht die Buchstaben. Sprich Ba, na und ne nacheinander und klatsche dazu.",
    challenge: "Wie viele Sprechstücke hörst du in To – ma – te?",
    answers: ["3", "drei"],
    answerExplanation: "To, ma und te sind drei Sprechstücke.",
  ),
  WorkshopGuide(
    id: "guide-g1-reading",
    grade: 1,
    subject: "Lesen",
    unit: "Sätze lesen",
    title: "Wer macht was?",
    goal: "In einem kurzen Satz eine konkrete Information finden.",
    steps: [
      WorkshopStep(
          "Satz lesen",
          "Lies den Satz: Der Hund schläft. Du darfst jedes Wort langsam lesen.",
          ["Der Hund", "schläft."]),
      WorkshopStep(
          "Frage stellen",
          "Frage: Wer schläft? Suche die Antwort im Satz, nicht in deiner Fantasie.",
          ["Wer?", "Der Hund"]),
      WorkshopStep(
          "Antwort prüfen",
          "Der Hund ist die Antwort auf Wer? Schläft sagt, was der Hund tut.",
          ["Wer: Hund", "Was: schläft"]),
    ],
    mistake:
        "Antworte mit der Information aus dem Satz. Ein anderes Tier kann auch schlafen, steht hier aber nicht.",
    challenge: "Lies: Die Katze springt. Wer springt? Schreibe das Tier.",
    answers: ["Katze", "die Katze"],
    answerExplanation:
        "Im Satz steht: Die Katze springt. Das Tier ist die Katze.",
  ),
  WorkshopGuide(
    id: "guide-g1-capitals",
    grade: 1,
    subject: "Rechtschreibung",
    unit: "Gross und klein",
    title: "Namenwörter beginnen groß",
    goal: "Ein Namenwort bewusst mit einem großen Buchstaben beginnen.",
    steps: [
      WorkshopStep(
          "Ding benennen",
          "Katze ist der Name für ein Tier. Solche Wörter heißen Namenwörter.",
          ["die Katze"]),
      WorkshopStep(
          "Anfang ansehen",
          "Das K am Anfang ist groß. Die übrigen Buchstaben bleiben klein.",
          ["K", "atze"]),
      WorkshopStep(
          "Schreibweise prüfen",
          "Schreibe Katze. Der Begleiter die hilft dir, das Namenwort zu erkennen.",
          ["die Katze", "Katze"]),
    ],
    mistake:
        "Nicht alle Buchstaben werden groß. Bei Katze ist nur der Anfangsbuchstabe groß.",
    challenge: "Schreibe das Namenwort richtig: katze",
    answers: ["Katze"],
    answerExplanation: "Katze beginnt mit einem großen K.",
    caseSensitive: true,
  ),
  WorkshopGuide(
    id: "guide-g1-writing",
    grade: 1,
    subject: "Schreiben",
    unit: "Buchstaben nachspuren",
    title: "Buchstaben bewusst schreiben",
    goal: "Eine Form anschauen, nachfahren und wiedererkennen.",
    steps: [
      WorkshopStep(
          "Form ansehen",
          "Schau dir das große A an. Zwei schräge Linien treffen sich oben.",
          ["A"]),
      WorkshopStep(
          "Bewegung vorbereiten",
          "Fahre die Form zuerst mit dem Finger in der Luft nach. Verbinde danach die Seiten mit einem Querstrich.",
          ["links schräg", "rechts schräg", "Querstrich"]),
      WorkshopStep(
          "In der Schreibwerkstatt üben",
          "Öffne danach die Übung. Dort kannst du die Form auf dem Bildschirm nachspuren.",
          ["anschauen", "nachspuren", "vergleichen"]),
    ],
    mistake:
        "Ein sauberer Anfang ist wichtiger als Schnelligkeit. Setze neu an, wenn deine Linie abweicht.",
    challenge: "Schreibe hier den Großbuchstaben zu a.",
    answers: ["A"],
    answerExplanation:
        "Der Großbuchstabe zu a ist A. Das Nachspuren erfolgt anschließend in der Schreibwerkstatt.",
    caseSensitive: true,
  ),
  WorkshopGuide(
    id: "guide-g1-plants",
    grade: 1,
    subject: "Sachunterricht",
    unit: "Pflanzen",
    title: "Eine Pflanze genau beobachten",
    goal: "Pflanzenteile beschreiben und mit einer Aufgabe verbinden.",
    steps: [
      WorkshopStep(
          "Von unten nach oben schauen",
          "Eine typische Blütenpflanze hat Wurzeln, einen Stängel, Blätter und manchmal Blüten.",
          ["Wurzel", "Stängel", "Blatt", "Blüte"]),
      WorkshopStep(
          "Wasserweg verfolgen",
          "Die Wurzeln nehmen Wasser aus dem Boden auf. Der Stängel leitet es weiter.",
          ["Boden", "Wurzel", "Stängel"]),
      WorkshopStep(
          "Blätter untersuchen",
          "Grüne Blätter nutzen Licht, Wasser und Luft, um Nahrung für die Pflanze herzustellen.",
          ["Licht", "Blatt", "Nahrung"]),
    ],
    mistake:
        "Eine Blüte ist nicht dasselbe wie ein Blatt. Schau auf Form, Ort und Aufgabe.",
    challenge: "Welcher Pflanzenteil nimmt Wasser aus dem Boden auf?",
    answers: ["Wurzel", "die Wurzel", "Wurzeln", "die Wurzeln"],
    answerExplanation: "Wurzeln nehmen Wasser aus dem Boden auf.",
  ),
  WorkshopGuide(
    id: "guide-g1-english",
    grade: 1,
    subject: "Englisch",
    unit: "Begruessung",
    title: "Hello, Lumo!",
    goal: "Eine einfache englische Begrüßung verstehen und verwenden.",
    steps: [
      WorkshopStep(
          "Begrüßen",
          "Hello heißt Hallo. Sprich das Wort ruhig und freundlich.",
          ["Hello!", "Hallo!"]),
      WorkshopStep(
          "Namen sagen",
          "I am Lumo bedeutet Ich bin Lumo. Du kannst Lumo durch deinen Namen ersetzen.",
          ["I am", "Lumo."]),
      WorkshopStep(
          "Verabschieden",
          "Goodbye heißt Auf Wiedersehen. Spiele Begrüßung und Abschied mit einer Person nach.",
          ["Hello!", "I am Lumo.", "Goodbye!"]),
    ],
    mistake:
        "Du musst nicht jedes Wort einzeln übersetzen. Merke dir eine ganze kurze Redewendung.",
    challenge: "Wie begrüßt du Lumo auf Englisch? Schreibe ein Wort.",
    answers: ["Hello", "Hi"],
    answerExplanation: "Hello und Hi sind englische Begrüßungen.",
  ),
  WorkshopGuide(
    id: "guide-g1-pattern",
    grade: 1,
    subject: "Logik",
    unit: "Muster",
    title: "Die Muster-Gruppe finden",
    goal: "Eine Wiederholung erkennen, bevor du sie fortsetzt.",
    steps: [
      WorkshopStep(
          "Reihe ansehen",
          "Kreis, Quadrat, Kreis, Quadrat: Zwei Formen wiederholen sich.",
          ["Kreis", "Quadrat", "Kreis", "Quadrat"]),
      WorkshopStep(
          "Gruppe markieren",
          "Die kleinste wiederkehrende Gruppe besteht hier aus Kreis und Quadrat.",
          ["Kreis · Quadrat", "Kreis · Quadrat"]),
      WorkshopStep(
          "Weiterführen",
          "Nach einem Quadrat beginnt dieselbe Gruppe erneut mit einem Kreis.",
          ["Kreis", "Quadrat", "Kreis"]),
    ],
    mistake:
        "Raten ist nicht nötig. Vergleiche die Stelle mit derselben Stelle der vorherigen Gruppe.",
    challenge: "Stern – Kreis – Stern – Kreis – Stern. Welche Form folgt?",
    answers: ["Kreis"],
    answerExplanation:
        "Die Gruppe Stern – Kreis wiederholt sich. Nach dem Stern kommt der Kreis.",
  ),
  WorkshopGuide(
    id: "guide-g2-place",
    model: WorkshopModels.placeValue,
    grade: 2,
    subject: "Mathematik",
    unit: "Zehner und Einer",
    title: "Zehner und Einer bauen",
    goal: "Zahlen in Bündel und einzelne Teile zerlegen.",
    steps: [
      WorkshopStep(
          "Bündel bilden",
          "Zehn einzelne Stäbchen kannst du zu einem Zehner bündeln.",
          ["10 Einer", "1 Zehner"]),
      WorkshopStep(
          "Zahl darstellen",
          "Die Zahl 34 besteht aus drei Zehnern und vier Einern.",
          ["30", "4", "34"]),
      WorkshopStep(
          "Stellen prüfen",
          "In 34 steht die Drei auf der Zehnerstelle. In 43 steht sie auf der Einerstelle.",
          ["34 = 30 + 4", "43 = 40 + 3"]),
    ],
    mistake:
        "Die Ziffern sind gleich wichtig, aber ihr Platz verändert ihren Wert.",
    challenge: "Welche Zahl besteht aus fünf Zehnern und zwei Einern?",
    answers: ["52", "zweiundfünfzig"],
    answerExplanation: "Fünf Zehner sind 50. Zwei Einer dazu ergeben 52.",
    alternativeSteps: [
      WorkshopStep(
          "Dasselbe mit losen Einern",
          "Öffne bei 34 eine Zehnerstange. Jetzt siehst du zwei Zehner und vierzehn Einer. Der Wert bleibt 34.",
          ["3 Zehner + 4 Einer", "2 Zehner + 14 Einer"]),
      WorkshopStep(
          "Wieder bündeln und prüfen",
          "Bündle zehn der vierzehn Einer wieder. Aus 20 + 14 wird 30 + 4. Beide Wege zeigen dieselbe Zahl.",
          ["20 + 14 = 34", "30 + 4 = 34"]),
    ],
    responseHints: [
      WorkshopResponseHint(
          answers: ["25", "fünfundzwanzig"],
          message: "25 hat zwei Zehner und fünf Einer. Gefragt sind fünf Zehner und zwei Einer. Prüfe, welche Ziffer zu welcher Stelle gehört."),
      WorkshopResponseHint(
          answers: ["7", "sieben"],
          message: "Du hast fünf Bündel und zwei einzelne Teile. Jedes Zehnerbündel zählt aber zehn: fünf Zehner haben zusammen den Wert 50."),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-times",
    model: WorkshopModels.times,
    grade: 2,
    subject: "Mathematik",
    unit: "Einmaleins",
    title: "Gleiche Gruppen, kurze Rechnung",
    goal: "Multiplikation aus wiederholter Addition aufbauen.",
    steps: [
      WorkshopStep(
          "Gleiche Gruppen legen",
          "Lege drei Gruppen mit je vier Plättchen. Alle Gruppen müssen gleich groß sein.",
          ["4", "4", "4"]),
      WorkshopStep("Addition lesen",
          "Du kannst 4 + 4 + 4 rechnen. Das ergibt zwölf.", ["4 + 4 + 4 = 12"]),
      WorkshopStep(
          "Malrechnung nutzen",
          "Drei Gruppen zu vier werden als 3 × 4 geschrieben. Beide Rechnungen beschreiben dieselbe Menge.",
          ["3 × 4 = 12"]),
    ],
    mistake:
        "Verwechsle 3 × 4 nicht mit 3 + 4. Beim Malnehmen gibt es drei vollständige Vierergruppen.",
    challenge:
        "Vier Gruppen enthalten je drei Steine. Wie viele Steine sind es?",
    answers: ["12", "zwölf"],
    answerExplanation: "3 + 3 + 3 + 3 = 12. Das ist 4 × 3.",
  ),
  WorkshopGuide(
    id: "guide-g2-clock",
    model: WorkshopModels.clock,
    grade: 2,
    subject: "Mathematik",
    unit: "Uhrzeit",
    title: "Die Uhr in Viertel teilen",
    goal: "Minuten und Stundenzeiger gemeinsam lesen.",
    steps: [
      WorkshopStep(
          "Zeiger unterscheiden",
          "Der lange Zeiger zeigt die Minuten. Der kurze zeigt die Stunde.",
          ["lang: Minuten", "kurz: Stunden"]),
      WorkshopStep(
          "Viertelstunden zählen",
          "Eine Runde hat 60 Minuten. Ein Viertel davon sind 15 Minuten.",
          ["3: 15 min", "6: 30 min", "9: 45 min"]),
      WorkshopStep(
          "Halbe Stunde lesen",
          "Bei 3:30 steht der lange Zeiger auf der 6. Der kurze steht zwischen 3 und 4.",
          ["3:30", "halb vier"]),
    ],
    mistake:
        "Halb vier bedeutet: Die halbe Stunde vor vier ist erreicht. Es ist noch nicht 4:30.",
    challenge: "Wie viele Minuten sind eine halbe Stunde?",
    answers: ["30", "dreißig", "30 Minuten"],
    answerExplanation:
        "Eine Stunde hat 60 Minuten. Die Hälfte davon sind 30 Minuten.",
  ),
  WorkshopGuide(
    id: "guide-g2-family",
    grade: 2,
    subject: "Deutsch",
    unit: "Wortfamilien",
    title: "Wortfamilien entdecken",
    goal: "Gemeinsame Wortbausteine in verwandten Wörtern erkennen.",
    steps: [
      WorkshopStep(
          "Verwandte Wörter sammeln",
          "Fahren, Fahrer und Fahrrad haben eine verwandte Bedeutung.",
          ["fahren", "Fahrer", "Fahrrad"]),
      WorkshopStep(
          "Gemeinsamen Teil finden",
          "In diesen Wörtern erkennst du den Wortstamm fahr. Er verbindet die Wortfamilie.",
          ["fahr", "Fahr-er", "Fahr-rad"]),
      WorkshopStep(
          "Bedeutung prüfen",
          "Ein ähnlicher Klang allein genügt nicht. Die Wörter sollen auch inhaltlich zusammengehören.",
          ["fahr", "sich fortbewegen"]),
    ],
    mistake:
        "Wortfamilie und Reim sind verschieden. Haus und Maus reimen sich, gehören aber nicht zur selben Wortfamilie.",
    challenge: "Welcher Wortstamm steckt in spielen, Spieler und Spielplatz?",
    answers: ["spiel", "Spiel"],
    answerExplanation: "Der gemeinsame Wortstamm ist spiel.",
  ),
  WorkshopGuide(
    id: "guide-g2-reading",
    grade: 2,
    subject: "Lesen",
    unit: "Reihenfolge",
    title: "Eine Geschichte ordnen",
    goal: "Signalwörter für die Reihenfolge in einem Text nutzen.",
    steps: [
      WorkshopStep(
          "Alles lesen",
          "Zuerst zieht Mia ihre Schuhe an. Danach geht sie hinaus. Zuletzt kommt sie am Spielplatz an.",
          ["zuerst", "danach", "zuletzt"]),
      WorkshopStep(
          "Ereignisse zuordnen",
          "Verbinde jede Handlung mit ihrem Platz in der Geschichte.",
          ["1 Schuhe", "2 hinausgehen", "3 Spielplatz"]),
      WorkshopStep(
          "Sinn prüfen",
          "Mia geht mit ihren Schuhen hinaus. Der Spielplatz wird erst nach dem Weg erreicht.",
          ["Anfang", "Weg", "Ziel"]),
    ],
    mistake:
        "Nutze die Angaben im Text. Eine Reihenfolge nur nach deinem Alltag zu raten kann hier falsch sein.",
    challenge:
        "Zuerst säen wir. Danach gießen wir. Zuletzt ernten wir. Was tun wir als Zweites?",
    answers: ["gießen", "giessen", "wir gießen", "wir giessen"],
    answerExplanation: "Danach kennzeichnet die zweite Handlung: gießen.",
  ),
  WorkshopGuide(
    id: "guide-g2-spelling",
    grade: 2,
    subject: "Rechtschreibung",
    unit: "Wortende",
    title: "Wörter verlängern",
    goal: "Die Endschreibung mit einer verwandten Wortform prüfen.",
    steps: [
      WorkshopStep(
          "Unsichere Stelle finden",
          "Bei Hund klingt das Ende oft wie t. Die Schreibung prüfen wir mit einer längeren Form.",
          ["Hund", "Ende prüfen"]),
      WorkshopStep(
          "Wort verlängern",
          "Bilde die Mehrzahl: Hunde. Jetzt hörst du das d deutlicher.",
          ["Hund", "Hunde"]),
      WorkshopStep(
          "Zurückschreiben",
          "Übernimm den Buchstaben d in Hund. Die Probe hilft dir auch bei anderen geeigneten Wörtern.",
          ["Hunde → Hund"]),
    ],
    mistake:
        "Schreibe nicht nur nach dem letzten gehörten Laut. Nutze eine passende verwandte Form.",
    challenge:
        "Verlängere Rad zu Räder. Welcher Buchstabe steht am Ende von Rad?",
    answers: ["d"],
    answerExplanation:
        "In Räder ist das d deutlicher zu hören. Deshalb endet Rad auf d.",
  ),
  WorkshopGuide(
    id: "guide-g2-writing",
    model: WorkshopModels.sentence,
    grade: 2,
    subject: "Schreiben",
    unit: "Satz abschreiben",
    title: "Wörter brauchen Abstand",
    goal: "Einen kurzen Satz aufmerksam in Sinnstücken abschreiben.",
    steps: [
      WorkshopStep(
          "Satz lesen",
          "Lies zuerst den ganzen Satz: Der Hund bellt. Verstehe, wer was tut.",
          ["Der", "Hund", "bellt."]),
      WorkshopStep(
          "Wortgruppen merken",
          "Merke dir Der Hund, schreibe es und lasse einen Abstand zwischen den Wörtern.",
          ["Der Hund", "bellt."]),
      WorkshopStep(
          "Vergleichen",
          "Prüfe Anfang, Wortabstände und Schlusspunkt. Vergleiche mit der Vorlage.",
          ["großer Anfang", "Abstände", "Punkt"]),
    ],
    mistake:
        "Zusammengeklebte Wörter sind schwer zu lesen. Lass nach jedem Wort einen gut sichtbaren Abstand.",
    challenge: "Schreibe mit Abständen und Punkt: DerHundbellt",
    answers: ["Der Hund bellt."],
    answerExplanation:
        "Der Hund bellt. enthält drei Wörter und endet mit einem Punkt.",
    caseSensitive: true,
  ),
  WorkshopGuide(
    id: "guide-g2-weather",
    grade: 2,
    subject: "Sachunterricht",
    unit: "Wetter",
    title: "Wetter beobachten statt raten",
    goal: "Beobachtungen beschreiben und über mehrere Tage vergleichen.",
    steps: [
      WorkshopStep(
          "Genau hinsehen",
          "Ist der Himmel wolkig? Regnet es? Bewegen sich die Blätter im Wind? Beschreibe, was du wahrnimmst.",
          ["Wolken", "Niederschlag", "Wind"]),
      WorkshopStep(
          "Messwert beachten",
          "Ein Thermometer zeigt eine Temperatur an. Der Wert gehört zum Ort und zum Zeitpunkt der Messung.",
          ["Ort", "Zeit", "Temperatur"]),
      WorkshopStep(
          "Vergleichen",
          "Notiere das Wetter an mehreren Tagen zur gleichen Zeit. So kannst du Veränderungen erkennen.",
          ["Montag", "Dienstag", "Mittwoch"]),
    ],
    mistake:
        "Wetter beschreibt einen Ort zu einer bestimmten Zeit. Eine einzelne kalte Stunde sagt nichts über einen ganzen Sommer.",
    challenge: "Welches Gerät benutzt du zum Messen der Temperatur?",
    answers: ["Thermometer", "das Thermometer"],
    answerExplanation: "Ein Thermometer misst die Temperatur.",
  ),
  WorkshopGuide(
    id: "guide-g2-english",
    grade: 2,
    subject: "Englisch",
    unit: "Körper",
    title: "Move and say",
    goal: "Körperwörter mit einer Bewegung verbinden.",
    steps: [
      WorkshopStep(
          "Wörter zeigen",
          "Head heißt Kopf. Hand heißt Hand. Foot heißt Fuß. Zeige jeweils auf den passenden Körperteil.",
          ["head", "hand", "foot"]),
      WorkshopStep(
          "Kurzen Auftrag verstehen",
          "Touch your head bedeutet Berühre deinen Kopf. Mache die Bewegung und sprich head dazu.",
          ["Touch your head."]),
      WorkshopStep(
          "Selbst wiederholen",
          "Lass eine Person ein Wort sagen und zeige darauf. Danach tauscht ihr die Rollen.",
          ["hören", "zeigen", "sprechen"]),
    ],
    mistake:
        "Zum Lernen darfst du Wort und Bewegung verbinden. Schnelles Nachsprechen ist weniger wichtig als Verstehen.",
    challenge: "Wie heißt Kopf auf Englisch?",
    answers: ["head"],
    answerExplanation: "Kopf heißt head.",
  ),
  WorkshopGuide(
    id: "guide-g2-logic",
    grade: 2,
    subject: "Logik",
    unit: "Zahlenmuster",
    title: "Zahlensprünge entdecken",
    goal: "Eine gleichbleibende Veränderung in einer Zahlenreihe prüfen.",
    steps: [
      WorkshopStep(
          "Nachbarn vergleichen",
          "In der Reihe 2, 4, 6, 8 steigt jede Zahl um zwei.",
          ["2", "4", "6", "8"]),
      WorkshopStep(
          "Regel prüfen",
          "Prüfe die Regel an mehreren Stellen: 2 + 2 = 4 und 6 + 2 = 8.",
          ["immer +2"]),
      WorkshopStep(
          "Regel anwenden",
          "Von acht springst du zwei weiter. Die nächste Zahl ist zehn.",
          ["8 + 2 = 10"]),
    ],
    mistake:
        "Eine Regel muss an allen gezeigten Übergängen passen, nicht nur an einem.",
    challenge: "5, 10, 15, 20: Setze mit derselben Schrittweite fort.",
    answers: ["25", "fünfundzwanzig"],
    answerExplanation: "Jeder Schritt ist +5. Auf 20 folgt 25.",
  ),
  WorkshopGuide(
    id: "guide-g3-division",
    model: WorkshopModels.division,
    grade: 3,
    subject: "Mathematik",
    unit: "Division einstellig",
    title: "Gerecht verteilen",
    goal: "Division als gleichmäßiges Verteilen verstehen.",
    steps: [
      WorkshopStep(
          "Menge und Gruppen klären",
          "Zwölf Plättchen sollen auf drei Teller verteilt werden.",
          ["12 Plättchen", "3 Teller"]),
      WorkshopStep(
          "Gleichmäßig verteilen",
          "Lege auf jeden Teller gleich viele. Am Ende liegen auf jedem Teller vier.",
          ["4", "4", "4"]),
      WorkshopStep(
          "Mit Mal prüfen",
          "12 : 3 = 4. Prüfe: Drei Teller mit je vier ergeben zwölf.",
          ["12 : 3 = 4", "3 × 4 = 12"]),
    ],
    mistake:
        "Die Zahl der Teller und die Anzahl je Teller sind verschiedene Angaben. Lies die Frage genau.",
    challenge:
        "15 Steine werden gleichmäßig auf 3 Gruppen verteilt. Wie viele liegen in jeder Gruppe?",
    answers: ["5", "fünf"],
    answerExplanation: "15 : 3 = 5. Drei Fünfergruppen ergeben wieder 15.",
  ),
  WorkshopGuide(
    id: "guide-g3-written",
    grade: 3,
    subject: "Mathematik",
    unit: "Schriftliche Addition",
    title: "Spalten richtig zusammenrechnen",
    goal: "Einer und Zehner beim schriftlichen Addieren zuordnen.",
    steps: [
      WorkshopStep(
          "Stellen ausrichten",
          "Schreibe 247 und 136 so untereinander, dass Einer unter Einern stehen.",
          ["H: 2 | 1", "Z: 4 | 3", "E: 7 | 6"]),
      WorkshopStep(
          "Bei den Einern starten",
          "7 + 6 = 13. Schreibe drei Einer und übertrage einen Zehner.",
          ["13 = 1 Z + 3 E"]),
      WorkshopStep(
          "Übertrag mitnehmen",
          "Zehner: 4 + 3 + 1 = 8. Hunderter: 2 + 1 = 3. Das Ergebnis ist 383.",
          ["247 + 136 = 383"]),
    ],
    mistake:
        "Der Übertrag gehört zur nächsten Stelle. Er darf nicht vergessen oder zweimal addiert werden.",
    challenge: "Rechne 128 + 145.",
    answers: ["273", "zweihundertdreiundsiebzig"],
    answerExplanation:
        "Einer: 8 + 5 = 13. Zehner: 2 + 4 + 1 = 7. Hunderter: 1 + 1 = 2. Ergebnis: 273.",
  ),
  WorkshopGuide(
    id: "guide-g3-story",
    grade: 3,
    subject: "Mathematik",
    unit: "Sachaufgaben zwei Schritte",
    title: "Textaufgaben in Schritte teilen",
    goal: "Gesuchte Größe, Angaben und Rechenschritte auseinanderhalten.",
    steps: [
      WorkshopStep(
          "Frage zuerst verstehen",
          "Lumo hat 12 Sticker, bekommt 7 dazu und verschenkt 4. Wie viele bleiben? Gesucht ist die Anzahl am Ende.",
          ["Start: 12", "dazu: 7", "weg: 4"]),
      WorkshopStep(
          "Zwischenergebnis bilden",
          "Rechne zuerst den Zugang: 12 + 7 = 19. Das ist ein Zwischenstand.",
          ["12 + 7 = 19"]),
      WorkshopStep(
          "Zweite Handlung rechnen",
          "Nun gehen vier weg: 19 − 4 = 15. Formuliere die Antwort mit Sticker.",
          ["19 − 4 = 15", "15 Sticker bleiben."]),
    ],
    mistake:
        "Nicht alle Zahlen werden einfach addiert. Jede Handlung im Text bestimmt den nächsten Schritt.",
    challenge:
        "Du hast 10 Murmeln, bekommst 6 und gibst 3 ab. Wie viele bleiben?",
    answers: ["13", "dreizehn", "13 Murmeln"],
    answerExplanation: "10 + 6 = 16 und 16 − 3 = 13. Es bleiben 13 Murmeln.",
  ),
  WorkshopGuide(
    id: "guide-g3-words",
    grade: 3,
    subject: "Deutsch",
    unit: "Wortarten",
    title: "Wörter im Satz erforschen",
    goal: "Namenwörter, Verben und Adjektive an ihrer Aufgabe unterscheiden.",
    steps: [
      WorkshopStep(
          "Satz ansehen",
          "Der flinke Fuchs rennt. Fuchs bezeichnet ein Tier. Es ist ein Namenwort.",
          ["der Fuchs"]),
      WorkshopStep(
          "Handlung finden",
          "Rennt sagt, was der Fuchs tut. Es ist eine Form des Verbs rennen.",
          ["Was tut er?", "rennt"]),
      WorkshopStep(
          "Eigenschaft finden",
          "Flink beschreibt, wie der Fuchs ist. Es ist ein Adjektiv oder Wiewort.",
          ["Wie ist er?", "flink"]),
    ],
    mistake:
        "Bestimme Wörter im Satz. Ein Wort kann in einem anderen Zusammenhang anders verwendet werden.",
    challenge:
        "Die kleine Katze schläft. Welches Wort sagt, was die Katze tut?",
    answers: ["schläft"],
    answerExplanation: "Schläft ist die Verbform, die die Handlung nennt.",
  ),
  WorkshopGuide(
    id: "guide-g3-reading",
    grade: 3,
    subject: "Lesen",
    unit: "Lesesinn",
    title: "Die Antwort im Text belegen",
    goal: "Eine Aussage mit einer passenden Textstelle überprüfen.",
    steps: [
      WorkshopStep(
          "Frage merken",
          "Lies: Noah nimmt einen Schirm mit, weil es regnet. Frage: Warum nimmt Noah den Schirm mit?",
          ["Warum?"]),
      WorkshopStep(
          "Beleg finden",
          "Die Textstelle weil es regnet nennt den Grund. Markiere gedanklich genau diese Wörter.",
          ["weil es regnet"]),
      WorkshopStep(
          "Mit Beleg antworten",
          "Noah nimmt den Schirm mit, weil es regnet. Du brauchst keine zusätzliche Geschichte zu erfinden.",
          ["Antwort + Textbeleg"]),
    ],
    mistake:
        "Deine Antwort soll zur Frage passen. Wer? fragt nach einer Person, Warum? nach einem Grund.",
    challenge:
        "Lena zieht eine Jacke an, weil es kalt ist. Warum zieht sie die Jacke an?",
    answers: ["weil es kalt ist", "es ist kalt", "kalt"],
    answerExplanation: "Der Text nennt als Grund die Kälte: weil es kalt ist.",
  ),
  WorkshopGuide(
    id: "guide-g3-spelling",
    grade: 3,
    subject: "Rechtschreibung",
    unit: "Doppelmitlaut",
    title: "Doppelmitlaute aufmerksam prüfen",
    goal: "Einen kurzen betonten Vokal und die folgende Schreibung betrachten.",
    steps: [
      WorkshopStep("Wort deutlich sprechen",
          "Sprich Sonne. Der betonte Vokal o ist kurz.", ["Son-ne"]),
      WorkshopStep(
          "Schreibung ansehen",
          "In Sonne folgt auf den kurzen Vokal ein doppeltes n. Vergleiche das gehörte Wort mit der geschriebenen Form.",
          ["Sonne", "nn"]),
      WorkshopStep(
          "Gesichertes Wort nutzen",
          "Merke dir Sonne als geprüftes Wort. Auch Sonnenlicht enthält denselben Wortbaustein.",
          ["Sonne", "Sonnenlicht"]),
    ],
    mistake:
        "Nicht jeder kurze Vokal bedeutet automatisch einen Doppelmitlaut. In Hund folgen zum Beispiel verschiedene Mitlaute.",
    challenge: "Welcher Mitlaut steht im Wort Sonne doppelt?",
    answers: ["n", "nn"],
    answerExplanation: "Das n steht in Sonne doppelt: nn.",
  ),
  WorkshopGuide(
    id: "guide-g3-writing",
    grade: 3,
    subject: "Schreiben",
    unit: "Satz abschreiben",
    title: "In Sinnstücken abschreiben",
    goal: "Lesen, merken, schreiben und vergleichen bewusst trennen.",
    steps: [
      WorkshopStep(
          "Sinnstück lesen",
          "Lies: Heute bauen wir einen Turm. Merke dir zuerst Heute bauen wir.",
          ["Heute bauen wir", "einen Turm."]),
      WorkshopStep(
          "Ohne Hin-und-her schreiben",
          "Schreibe das gemerkte Stück. Schau erst dann wieder zur Vorlage und nimm das nächste Stück.",
          ["lesen", "merken", "schreiben"]),
      WorkshopStep(
          "Eigene Kontrolle",
          "Vergleiche Wort für Wort. Prüfe besonders den großen Satzanfang und Turm als Namenwort.",
          ["Heute", "Turm", "Punkt"]),
    ],
    mistake:
        "Wer jeden Buchstaben einzeln kopiert, verliert leicht den Sinn. Wähle ein kurzes Stück, das du sicher behalten kannst.",
    challenge: "Schreibe genau: Heute bauen wir einen Turm.",
    answers: ["Heute bauen wir einen Turm."],
    answerExplanation:
        "Der Satz beginnt mit Heute, Turm wird großgeschrieben und am Ende steht ein Punkt.",
    caseSensitive: true,
  ),
  WorkshopGuide(
    id: "guide-g3-water",
    model: WorkshopModels.water,
    grade: 3,
    subject: "Sachunterricht",
    unit: "Wasserkreislauf",
    title: "Wasser verändert seinen Zustand",
    goal: "Verdunsten, Kondensieren und Niederschlag verbinden.",
    steps: [
      WorkshopStep(
          "Wasser verdunstet",
          "Flüssiges Wasser kann in die Luft übergehen. Wasserdampf selbst ist unsichtbar.",
          ["Wasser", "Wasserdampf"]),
      WorkshopStep(
          "Wasser kondensiert",
          "Kühlt feuchte Luft ab, können kleine Wassertröpfchen entstehen. Viele solcher Tröpfchen bilden Wolken.",
          ["Abkühlung", "Tröpfchen", "Wolke"]),
      WorkshopStep(
          "Wasser fällt zurück",
          "Wasser gelangt als Niederschlag zurück zum Boden. Es kann versickern oder über Gewässer weiterfließen.",
          ["Niederschlag", "Boden", "Gewässer"]),
    ],
    mistake:
        "Eine sichtbare weiße Wolke besteht nicht nur aus unsichtbarem Wasserdampf, sondern aus kleinen Tröpfchen oder Eiskristallen.",
    challenge: "Wie heißt der Übergang von flüssigem Wasser in Wasserdampf?",
    answers: ["Verdunsten", "Verdunstung"],
    answerExplanation:
        "Der Übergang heißt Verdunsten beziehungsweise Verdunstung.",
  ),
  WorkshopGuide(
    id: "guide-g3-english",
    grade: 3,
    subject: "Englisch",
    unit: "Alltagssätze",
    title: "May I have …?",
    goal: "Eine höfliche Bitte mit einem kurzen Satz bilden.",
    steps: [
      WorkshopStep(
          "Satz verstehen",
          "May I have an apple, please? bedeutet: Kann ich bitte einen Apfel haben?",
          ["May I have", "an apple", "please?"]),
      WorkshopStep(
          "Gegenstand wechseln",
          "Für ein Buch sagst du: May I have a book, please? Du tauschst den Gegenstand aus.",
          ["a book", "an apple"]),
      WorkshopStep(
          "Dialog spielen",
          "Eine Person bittet, die andere antwortet Here you are. Danach bedankst du dich mit Thank you.",
          ["Bitte", "Here you are.", "Thank you."]),
    ],
    mistake:
        "Please macht die Bitte höflich. Du kannst den Satz langsam und als ganze Redewendung üben.",
    challenge: "Welches englische Wort bedeutet bitte?",
    answers: ["please"],
    answerExplanation: "Please bedeutet bitte.",
  ),
  WorkshopGuide(
    id: "guide-g3-logic",
    grade: 3,
    subject: "Logik",
    unit: "Schlussfolgern",
    title: "Was folgt wirklich?",
    goal: "Eine Schlussfolgerung aus den gegebenen Aussagen ableiten.",
    steps: [
      WorkshopStep(
          "Aussagen sammeln",
          "Alle Karten in der roten Schachtel sind rund. Diese Karte liegt in der roten Schachtel.",
          ["alle dort: rund", "Karte liegt dort"]),
      WorkshopStep(
          "Gemeinsame Regel nutzen",
          "Weil die Regel für jede Karte dieser Schachtel gilt, muss auch diese Karte rund sein.",
          ["diese Karte: rund"]),
      WorkshopStep(
          "Grenze erkennen",
          "Über die Farbe der Karte wissen wir nichts. Rot beschreibt hier die Schachtel.",
          ["Form bekannt", "Farbe offen"]),
    ],
    mistake: "Ergänze keine Eigenschaft, die nicht aus den Aussagen folgt.",
    challenge:
        "Alle Steine im Beutel sind blau. Ein Stein kommt aus diesem Beutel. Welche Farbe hat er?",
    answers: ["blau"],
    answerExplanation:
        "Die Regel gilt für alle Steine im Beutel, also auch für diesen Stein.",
  ),
  WorkshopGuide(
    id: "guide-g4-fraction",
    model: WorkshopModels.fraction,
    grade: 4,
    subject: "Mathematik",
    unit: "Bruchrechnen einfach",
    title: "Bruchteile brauchen dasselbe Ganze",
    goal: "Zähler und Nenner an gleich großen Teilen erklären.",
    steps: [
      WorkshopStep(
          "Ganzes festlegen",
          "Teile einen Papierstreifen in vier gleich große Teile. Der Nenner vier beschreibt diese Teilung.",
          ["1 Ganzes", "4 gleiche Teile"]),
      WorkshopStep(
          "Teile auswählen",
          "Markiere drei Teile. Der Zähler drei zählt die markierten Teile.",
          ["3 markiert", "3/4"]),
      WorkshopStep(
          "Mit dem Ganzen vergleichen",
          "Vier Viertel sind ein Ganzes. Zu drei Vierteln fehlt noch ein Viertel.",
          ["3/4 + 1/4 = 1"]),
    ],
    mistake:
        "Vier unterschiedlich große Stücke sind keine Viertel. Die Teile müssen gleich groß sein.",
    challenge:
        "Ein Ganzes ist in acht gleich große Teile geteilt. Drei sind markiert. Schreibe den Bruch.",
    answers: ["3/8", "3 / 8"],
    answerExplanation:
        "Drei markierte Teile von insgesamt acht gleich großen Teilen sind 3/8.",
  ),
  WorkshopGuide(
    id: "guide-g4-area",
    grade: 4,
    subject: "Mathematik",
    unit: "Flächeninhalt",
    title: "Fläche mit Einheitsquadraten messen",
    goal: "Den bedeckten Innenraum vom Rand unterscheiden.",
    steps: [
      WorkshopStep(
          "Einheit wählen",
          "Ein Quadrat mit 1 cm Seitenlänge hat einen Flächeninhalt von 1 cm².",
          ["1 cm", "1 cm", "1 cm²"]),
      WorkshopStep(
          "Reihen legen",
          "Ein Rechteck mit 4 cm Länge und 3 cm Breite lässt sich mit drei Reihen zu vier Einheitsquadraten auslegen.",
          ["4", "4", "4"]),
      WorkshopStep(
          "Fläche berechnen",
          "4 × 3 = 12. Der Flächeninhalt ist 12 cm². Der Umfang würde den Rand beschreiben.",
          ["A = 12 cm²"]),
    ],
    mistake:
        "Für den Flächeninhalt zählst du Quadrate im Inneren. Längeneinheiten am Rand gehören zum Umfang.",
    challenge:
        "Ein Rechteck ist 5 cm lang und 2 cm breit. Wie viele cm² beträgt seine Fläche? Schreibe nur die Zahl.",
    answers: ["10", "zehn"],
    answerExplanation: "5 × 2 = 10. Die Fläche beträgt 10 cm².",
  ),
  WorkshopGuide(
    id: "guide-g4-decimal",
    grade: 4,
    subject: "Mathematik",
    unit: "Dezimalzahlen",
    title: "Kommazahlen am Geld entdecken",
    goal: "Freiwillige Vertiefung: Stellenwerte an Euro und Cent verstehen.",
    steps: [
      WorkshopStep(
          "Geldbetrag zerlegen",
          "2,50 Euro sind zwei Euro und fünfzig Cent. Ein Euro besteht aus hundert Cent.",
          ["2 Euro", "50 Cent"]),
      WorkshopStep(
          "Komma lesen",
          "Links vom Komma stehen hier ganze Euro. Rechts stehen Zehntel und Hundertstel eines Euro.",
          ["2,50 €", "250 Cent"]),
      WorkshopStep(
          "Gleichen Wert erkennen",
          "2,5 Euro und 2,50 Euro beschreiben denselben Geldbetrag. Die zusätzliche Null verändert den Wert nicht.",
          ["2,5 € = 2,50 €"]),
    ],
    mistake:
        "Vergleiche Kommazahlen nach ihren Stellenwerten, nicht nach der Länge der geschriebenen Zahl.",
    challenge: "Wie viele Cent sind 1,50 Euro?",
    answers: ["150", "150 Cent", "hundertfünfzig"],
    answerExplanation:
        "Ein Euro sind 100 Cent. Dazu kommen 50 Cent: insgesamt 150 Cent.",
    extension: true,
  ),
  WorkshopGuide(
    id: "guide-g4-cases",
    grade: 4,
    subject: "Deutsch",
    unit: "Die 4 Fälle",
    title: "Mit Fragen den Fall erkunden",
    goal: "Eine Namenwortgruppe über ihre Rolle im Satz untersuchen.",
    steps: [
      WorkshopStep(
          "Satz lesen",
          "Der Vater gibt dem Kind den Ball. Drei Namenwortgruppen haben verschiedene Aufgaben.",
          ["der Vater", "dem Kind", "den Ball"]),
      WorkshopStep(
          "Fragen stellen",
          "Wer gibt? Der Vater. Wem gibt er den Ball? Dem Kind. Wen oder was gibt er? Den Ball.",
          ["Wer?", "Wem?", "Wen oder was?"]),
      WorkshopStep(
          "Rolle benennen",
          "Die Frage Wem? führt zum dritten Fall, dem Dativ. Hier steht dem Kind im Dativ.",
          ["Wem? → dem Kind"]),
    ],
    mistake:
        "Die Frage muss zum ganzen Satz passen. Ein einzelner Begleiter ohne Satz reicht oft nicht zur Bestimmung.",
    challenge: "Mia hilft dem Bruder. Wem hilft Mia?",
    answers: ["dem Bruder"],
    answerExplanation:
        "Mia hilft dem Bruder. Dem Bruder beantwortet Wem? und steht im Dativ.",
  ),
  WorkshopGuide(
    id: "guide-g4-reading",
    grade: 4,
    subject: "Lesen",
    unit: "Lesesinn",
    title: "Aussage und Vermutung trennen",
    goal: "Prüfen, ob eine Information ausdrücklich im Text steht.",
    steps: [
      WorkshopStep(
          "Text aufmerksam lesen",
          "Im Text steht: Emil fährt mit dem Bus zur Schule. Mehr erfahren wir zunächst nicht.",
          ["Emil", "Bus", "Schule"]),
      WorkshopStep(
          "Gesicherte Aussage finden",
          "Gesichert ist, dass Emil mit dem Bus fährt. Ob es regnet oder wie lang die Fahrt dauert, steht nicht dort.",
          ["gesichert: Bus", "offen: Dauer"]),
      WorkshopStep(
          "Nachfrage formulieren",
          "Wenn du mehr wissen willst, formuliere eine Frage. Ergänze die fehlende Angabe nicht als Tatsache.",
          ["Wie lange dauert die Fahrt?"]),
    ],
    mistake:
        "Eine plausible Vermutung ist noch kein Textbeleg. Sage offen, wenn die Information fehlt.",
    challenge:
        "Text: Sara kauft Brot. Steht dort, wie viel das Brot kostet? Antworte ja oder nein.",
    answers: ["nein"],
    answerExplanation:
        "Der Preis wird im Text nicht genannt. Deshalb lautet die Antwort nein.",
  ),
  WorkshopGuide(
    id: "guide-g4-spelling",
    grade: 4,
    subject: "Rechtschreibung",
    unit: "Satzzeichen",
    title: "Satzende und Aussage prüfen",
    goal: "Punkt, Fragezeichen und Ausrufezeichen sinnvoll unterscheiden.",
    steps: [
      WorkshopStep(
          "Aussage lesen",
          "Lumo baut einen Turm. Der Satz teilt etwas mit und endet mit einem Punkt.",
          ["Aussage → ."]),
      WorkshopStep(
          "Frage erkennen",
          "Wo ist der Turm? Der Satz fragt nach einer Information und endet mit einem Fragezeichen.",
          ["Frage → ?"]),
      WorkshopStep(
          "Aufforderung beachten",
          "Pass auf! ist eine deutliche Aufforderung. Hier passt ein Ausrufezeichen.",
          ["Aufforderung → !"]),
    ],
    mistake:
        "Nicht jeder lange Satz ist eine Frage. Entscheidend ist, was der Satz ausdrücken soll.",
    challenge: "Welches Satzzeichen passt ans Ende: Wo liegt mein Heft",
    answers: ["?", "Fragezeichen"],
    answerExplanation:
        "Der Satz fragt nach dem Ort. Daher steht am Ende ein Fragezeichen.",
  ),
  WorkshopGuide(
    id: "guide-g4-writing",
    grade: 4,
    subject: "Schreiben",
    unit: "Wort schreiben",
    title: "Schwierige Wörter bewusst sichern",
    goal: "Ein Wort in Bausteinen merken und genau vergleichen.",
    steps: [
      WorkshopStep(
          "Wort ansehen",
          "Im Wort Fahrrad treffen die Wortbausteine Fahr und Rad zusammen. Es stehen zwei r hintereinander.",
          ["Fahr", "Rad", "Fahrrad"]),
      WorkshopStep(
          "Bausteine merken",
          "Sprich die Teile und merke dir besonders die Stelle rr. Schreibe danach das ganze Wort.",
          ["Fahr + Rad", "rr"]),
      WorkshopStep(
          "Mit Vorlage vergleichen",
          "Kontrolliere den großen Anfang, das h und die beiden r. Verbessere nur die abweichende Stelle.",
          ["F", "h", "rr"]),
    ],
    mistake:
        "Beim Zusammensetzen können gleiche Buchstaben aufeinandertreffen. Lass nicht aus Versehen einen weg.",
    challenge: "Schreibe das Wort von der Vorlage genau ab: Fahrrad",
    answers: ["Fahrrad"],
    answerExplanation:
        "Fahrrad hat ein großes F, ein h und zwei r hintereinander.",
    caseSensitive: true,
  ),
  WorkshopGuide(
    id: "guide-g4-electric",
    grade: 4,
    subject: "Sachunterricht",
    unit: "Stromkreise",
    title: "Ein geschlossener Stromkreis",
    goal: "An einem Batteriemodell den Stromweg nachvollziehen.",
    steps: [
      WorkshopStep(
          "Teile erkennen",
          "Ein einfaches Modell besteht aus Batterie, passenden Leitungen und einem passenden Lämpchen. Nutze nur ein vorgesehenes Batterie-Lernset mit erwachsener Begleitung.",
          ["Batterie", "Leitung", "Lämpchen"]),
      WorkshopStep(
          "Weg schließen",
          "Ein durchgehender leitender Weg verbindet beide Batteriepole über das Lämpchen. Dann kann Strom fließen.",
          ["Pol", "Lämpchen", "anderer Pol"]),
      WorkshopStep(
          "Unterbrechung erkennen",
          "Ein geöffneter Schalter unterbricht den Weg. Das Lämpchen leuchtet dann nicht.",
          ["offen: unterbrochen", "geschlossen: verbunden"]),
    ],
    mistake:
        "Eine Verbindung nur zu einem Batteriepol genügt nicht. Verwende keine Steckdose für Experimente.",
    challenge:
        "Ist ein Stromkreis bei geöffnetem Schalter geschlossen oder unterbrochen?",
    answers: ["unterbrochen", "offen"],
    answerExplanation: "Der geöffnete Schalter unterbricht den leitenden Weg.",
  ),
  WorkshopGuide(
    id: "guide-g4-english",
    grade: 4,
    subject: "Englisch",
    unit: "Wochentage",
    title: "A week in English",
    goal: "Wochentage in Reihenfolge und mit Alltagsplänen verbinden.",
    steps: [
      WorkshopStep(
          "Reihenfolge kennenlernen",
          "Die Woche beginnt in dieser Darstellung mit Monday und geht weiter mit Tuesday und Wednesday.",
          ["Monday", "Tuesday", "Wednesday"]),
      WorkshopStep(
          "Woche vervollständigen",
          "Es folgen Thursday, Friday, Saturday und Sunday.",
          ["Thursday", "Friday", "Saturday", "Sunday"]),
      WorkshopStep(
          "Im Satz verwenden",
          "On Monday I read. bedeutet: Am Montag lese ich. Setze einen anderen Tag ein und erzähle von deinem Plan.",
          ["On Monday", "I read."]),
    ],
    mistake:
        "Englische Wochentage werden großgeschrieben. Ihre Reihenfolge bleibt dieselbe, auch wenn du sie in einem anderen Satz verwendest.",
    challenge: "Welcher englische Wochentag kommt nach Tuesday?",
    answers: ["Wednesday"],
    answerExplanation: "Auf Tuesday folgt Wednesday.",
  ),
  WorkshopGuide(
    id: "guide-g4-logic",
    grade: 4,
    subject: "Logik",
    unit: "Regeln kombinieren",
    title: "Zwei Bedingungen gleichzeitig prüfen",
    goal: "Und-Verknüpfungen mit einer übersichtlichen Prüfliste lösen.",
    steps: [
      WorkshopStep(
          "Regeln getrennt lesen",
          "Gesucht ist eine Karte, die blau und rund ist. Beide Bedingungen müssen erfüllt sein.",
          ["blau?", "rund?"]),
      WorkshopStep(
          "Jede Karte prüfen",
          "Ein blaues Quadrat erfüllt nur blau. Ein roter Kreis erfüllt nur rund. Beide scheiden aus.",
          ["blaues Quadrat: nein", "roter Kreis: nein"]),
      WorkshopStep(
          "Gemeinsame Lösung wählen",
          "Ein blauer Kreis erfüllt beide Bedingungen gleichzeitig.",
          ["blauer Kreis: ja"]),
    ],
    mistake:
        "Bei und genügt nicht eine passende Eigenschaft. Prüfe jede genannte Bedingung.",
    challenge:
        "Gesucht ist rot und rund. Passt ein roter Kreis? Antworte ja oder nein.",
    answers: ["ja"],
    answerExplanation:
        "Der Kreis ist rot und rund. Beide Bedingungen sind erfüllt.",
  ),
];
