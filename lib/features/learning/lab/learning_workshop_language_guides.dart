part of 'learning_workshop_catalog.dart';

// Original, local explanations for the remaining reading, English and logic
// catalog units. Examples are not claims of complete curriculum coverage.
const _languageWorkshopGuides = <WorkshopGuide>[
  WorkshopGuide(
    id: "guide-g1-language-read-words",
    grade: 1,
    subject: "Lesen",
    unit: "Woerter lesen",
    title: "Genau bis zum Wortende lesen",
    goal:
        "Du unterscheidest ähnliche Wörter und verbindest sie mit ihrer Bedeutung.",
    steps: [
      WorkshopStep(
        "Den Anfang hören",
        "Lies Maus langsam. Das M am Anfang klingt anders als das H in Haus.",
        ["Maus", "Haus"],
      ),
      WorkshopStep(
        "Das ganze Wort lesen",
        "Beide Wörter enden auf aus. Der unterschiedliche Anfang verändert die Bedeutung. Eine Maus ist ein Tier; ein Haus ist ein Gebäude.",
        ["M + aus", "H + aus"],
      ),
      WorkshopStep(
        "Die Beschreibung prüfen",
        "Lies: Darin wohnen Menschen. Dazu passt Haus. Schau nach dem ersten Laut auch auf den Rest des Wortes.",
        ["Menschen wohnen im Haus."],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Mit dem Finger mitgehen",
        "Fahre von links nach rechts unter dem Wort entlang. Sprich es erst langsam, dann als Ganzes.",
        ["links → rechts", "H–aus → Haus"],
      ),
      WorkshopStep(
        "Bedeutung vorspielen",
        "Stell dir eine Maus und ein Haus vor. Zeige auf das passende Wort und erkläre, woran du es erkannt hast.",
        ["Tier: Maus", "Gebäude: Haus"],
      ),
    ],
    mistake:
        "Lies das Wort vollständig. Ein ähnlicher Anfang reicht für die Antwort nicht aus.",
    challenge:
        "Lies: Darin schläfst du. Welches Wort passt: Bett, Brett oder Bart? Schreibe ein Wort.",
    answers: ["Bett"],
    answerExplanation:
        "Im Bett kannst du schlafen. Brett und Bart sehen ähnlich aus, bedeuten aber etwas anderes.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["Brett", "Bart"],
        message:
            "Lies besonders die Mitte: Bett hat kein r. Prüfe danach, in welchem Gegenstand man schläft.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-language-read-meaning",
    grade: 1,
    subject: "Lesen",
    unit: "Lesesinn",
    title: "Die Antwort im Satz entdecken",
    goal:
        "Du findest eine ausdrücklich genannte Information in einem kurzen Text.",
    steps: [
      WorkshopStep(
        "Den Satz ruhig lesen",
        "Lies: Mia legt den Ball in den Korb. Stell dir vor, was Mia tut.",
        ["Mia", "Ball", "Korb"],
      ),
      WorkshopStep(
        "Die Frage beachten",
        "Die Frage Wohin? sucht einen Ort. Wer? würde nach Mia fragen, Was? nach dem Ball.",
        ["Wer? Mia", "Wohin? in den Korb"],
      ),
      WorkshopStep(
        "Die passende Stelle finden",
        "Lies den Satz noch einmal. Die Wörter in den Korb beantworten die Ortsfrage.",
        ["Mia legt den Ball IN DEN KORB."],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Mit Gegenständen nachspielen",
        "Nimm einen kleinen Gegenstand und einen Behälter. Spiele das Hineinlegen nach.",
        ["Gegenstand", "Behälter"],
      ),
      WorkshopStep(
        "Die Antwort einsetzen",
        "Sprich den Satz mit deiner Antwort: Mia legt den Ball … . Passt der Ort zur Geschichte?",
        ["… in den Korb"],
      ),
    ],
    mistake: "Antworte auf die genaue Frage. Suche den gesuchten Ort im Satz.",
    challenge: "Lumo sitzt im Garten und liest. Wo sitzt Lumo?",
    answers: ["im Garten", "Garten", "in dem Garten"],
    answerExplanation: "Im Satz steht ausdrücklich: Lumo sitzt im Garten.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["Buch", "Lumo", "liest"],
        message:
            "Gefragt ist nicht, wer liest oder was Lumo tut. Suche die Wörter, die seinen Ort nennen.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-language-read-picture",
    grade: 1,
    subject: "Lesen",
    unit: "Bild und Wort",
    title: "Bild und Wort zusammenbringen",
    goal: "Du benennst ein vertrautes Bild und prüfst das Wort dazu.",
    steps: [
      WorkshopStep(
        "Das Bild benennen",
        "Im Modell siehst du eine Katze. Sag Katze und höre die beiden Sprechstücke Kat–ze.",
        ["Kat", "ze"],
      ),
      WorkshopStep(
        "Die Teile verbinden",
        "Lege Kat vor ze. Zusammen liest du Katze. Beide Teile gehören zu einem Wort.",
        ["Kat + ze = Katze"],
      ),
      WorkshopStep(
        "Ähnliche Wörter prüfen",
        "Katze und Tatze sind verschiedene Wörter. Eine Tatze ist eine Pfote; Katze nennt das ganze Tier.",
        ["Katze: Tier", "Tatze: Pfote"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Erst ohne Lesen beschreiben",
        "Beschreibe das Tier: Es hat Ohren, Schnurrhaare und Pfoten. Nenne dann seinen Namen.",
        ["Tier mit Schnurrhaaren"],
      ),
      WorkshopStep(
        "Wort für Wort vergleichen",
        "Lies Katze und Tatze laut oder leise. Achte auf den ersten Laut und gleiche ihn mit dem Bildnamen ab.",
        ["K… Katze", "T… Tatze"],
      ),
    ],
    mistake:
        "Ein Wort kann ähnlich aussehen und trotzdem etwas anderes bedeuten. Prüfe Bildname und Anfangslaut.",
    challenge:
        "Ein Bild zeigt das ganze Tier Katze. Welches Wort passt: Katze oder Tatze?",
    answers: ["Katze", "die Katze"],
    answerExplanation:
        "Katze nennt das ganze Tier. Tatze ist ein Wort für seine Pfote.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["Tatze"],
        message:
            "Tatze meint eine Pfote. Hier ist der Name des ganzen Tieres gefragt.",
      ),
    ],
    model: WorkshopTokensModel(
      id: "language-cat",
      title: "Baue den Bildnamen",
      instruction: "Lege die Silben zum Bild in der Reihenfolge Kat–ze.",
      target: "Katze",
      tokens: ["ze", "Kat"],
      targetOrder: [1, 0],
      pictureName: "Katze",
      separator: "",
      syllables: true,
    ),
  ),
  WorkshopGuide(
    id: "guide-g1-language-read-sequence",
    grade: 1,
    subject: "Lesen",
    unit: "Reihenfolge",
    title: "Erst, dann und zuletzt",
    goal: "Du ordnest drei ausdrücklich beschriebene Handlungen.",
    steps: [
      WorkshopStep(
        "Jede Handlung verstehen",
        "Lies: Lumo zieht zuerst die Socken an. Dann zieht er die Schuhe an. Zuletzt bindet er die Schuhe.",
        ["Socken", "Schuhe", "binden"],
      ),
      WorkshopStep(
        "Zeitwörter finden",
        "Zuerst markiert den Anfang. Dann nennt den nächsten Schritt. Zuletzt zeigt den Abschluss.",
        ["zuerst → dann → zuletzt"],
      ),
      WorkshopStep(
        "Die Reihenfolge erzählen",
        "Erzähle die drei Schritte noch einmal. Die Schuhe werden erst gebunden, wenn sie schon angezogen sind.",
        ["1 Socken", "2 Schuhe", "3 binden"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Drei Finger nutzen",
        "Halte für jede Handlung einen Finger hoch und nenne sie in der Reihenfolge aus dem Text.",
        ["Finger 1", "Finger 2", "Finger 3"],
      ),
      WorkshopStep(
        "Rückwärts prüfen",
        "Was passiert direkt vor dem Binden? Das Anziehen der Schuhe. So kannst du die Reihenfolge überprüfen.",
        ["Schuhe anziehen → binden"],
      ),
    ],
    mistake:
        "Nutze die Zeitwörter im Text. Antworte nur auf den gesuchten Schritt.",
    challenge:
        "Mia wäscht zuerst einen Apfel. Dann schneidet eine erwachsene Person ihn. Zuletzt isst Mia die Stücke. Was macht Mia zuerst?",
    answers: [
      "den Apfel waschen",
      "Apfel waschen",
      "waschen",
      "Sie wäscht den Apfel",
      "Mia wäscht den Apfel",
    ],
    answerExplanation:
        "Zuerst wäscht Mia den Apfel. Schneiden und Essen folgen im Text später.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["essen", "den Apfel essen", "schneiden"],
        message:
            "Diese Handlung kommt später. Suche im Text das Wort zuerst und lies die Handlung direkt danach.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-language-read-words",
    grade: 2,
    subject: "Lesen",
    unit: "Woerter lesen",
    title: "Lange Wörter in Teile teilen",
    goal: "Du liest ein zusammengesetztes Wort in sinnvollen Teilen.",
    steps: [
      WorkshopStep(
        "Bekannte Teile finden",
        "In Haustür stecken Haus und Tür. Lies beide Teile nacheinander.",
        ["Haus", "Tür"],
      ),
      WorkshopStep(
        "Das Wort zusammenlesen",
        "Sprich Haustür als Ganzes. Es ist eine Tür, die zu einem Haus gehört.",
        ["Haus + Tür = Haustür"],
      ),
      WorkshopStep(
        "Den letzten Teil beachten",
        "Der letzte Teil nennt hier den Gegenstand. Haustür ist eine Tür; Türhaus wäre ein anderes Wort.",
        ["Haustür → Tür"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Mit einer Karte abdecken",
        "Decke zunächst Tür ab und lies Haus. Decke danach Haus ab und lies Tür.",
        ["Haus | tür"],
      ),
      WorkshopStep(
        "In einem Satz verwenden",
        "Sprich: Ich öffne die Haustür. Prüfe, ob das gelesene Wort zum Satz passt.",
        ["Ich öffne die Haustür."],
      ),
    ],
    mistake:
        "Vertausche die Wortteile nicht. Lies zuerst den linken und danach den rechten Teil.",
    challenge:
        "Verbinde Regen und Schirm zu einem Wort. Wie heißt der Gegenstand?",
    answers: ["Regenschirm", "der Regenschirm"],
    answerExplanation:
        "Regen und Schirm ergeben Regenschirm. Der Gegenstand ist ein Schirm für Regen.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["Schirmregen", "Regen"],
        message:
            "Der Gegenstand ist ein Schirm. Das Wort beginnt mit Regen und endet mit schirm.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-language-read-sentences",
    grade: 2,
    subject: "Lesen",
    unit: "Sätze lesen",
    title: "Kleine Wörter ändern den Sinn",
    goal: "Du beachtest auch nicht, unter und neben beim Lesen.",
    steps: [
      WorkshopStep(
        "Den ganzen Satz lesen",
        "Lies: Der Ball liegt nicht unter dem Tisch, sondern neben dem Sessel.",
        ["nicht unter dem Tisch", "neben dem Sessel"],
      ),
      WorkshopStep(
        "Die Verneinung beachten",
        "Nicht sagt, welcher Ort ausgeschlossen ist. Du darfst beim Lesen dieses kleine Wort nicht übergehen.",
        ["nicht = hier ausgeschlossen"],
      ),
      WorkshopStep(
        "Den richtigen Ort finden",
        "Der zweite Satzteil nennt den tatsächlichen Ort: neben dem Sessel.",
        ["Ball → neben dem Sessel"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Beide Möglichkeiten zeigen",
        "Stell dir einen Ball unter dem Tisch und einen neben dem Sessel vor. Welches Bild passt zum ganzen Satz?",
        ["unter dem Tisch? nein", "neben dem Sessel? ja"],
      ),
      WorkshopStep(
        "Mit der Ortsfrage prüfen",
        "Frage: Wo liegt der Ball? Lies genau die Wörter hinter sondern noch einmal.",
        ["sondern neben dem Sessel"],
      ),
    ],
    mistake:
        "Lies auch kleine Wörter wie nicht. Das zuerst genannte Wort ist nicht automatisch die Lösung.",
    challenge:
        "Der Schlüssel liegt nicht im Korb, sondern auf dem Tisch. Wo liegt er?",
    answers: ["auf dem Tisch", "auf dem tisch", "Tisch", "auf einem Tisch"],
    answerExplanation:
        "Der Text schließt den Korb aus und nennt den Tisch als tatsächlichen Ort.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["im Korb", "Korb"],
        message:
            "Im Korb steht hinter nicht und ist ausgeschlossen. Lies weiter bis zum Wort sondern.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-language-read-meaning",
    grade: 2,
    subject: "Lesen",
    unit: "Lesesinn",
    title: "Einen Grund aus dem Text finden",
    goal: "Du verbindest eine Handlung mit ihrem genannten Grund.",
    steps: [
      WorkshopStep(
        "Beide Sätze lesen",
        "Lies: Der Weg ist nass. Mia zieht Gummistiefel an, damit ihre Füße trocken bleiben.",
        ["nasser Weg", "Gummistiefel"],
      ),
      WorkshopStep(
        "Handlung und Grund verbinden",
        "Mia zieht die Stiefel an. Der Text nennt ihr Ziel: trockene Füße.",
        ["Stiefel → Füße trocken"],
      ),
      WorkshopStep(
        "Nur passende Gründe verwenden",
        "Dass Mia vielleicht neue Schuhe mag, steht nicht im Text. Begründe deine Antwort mit den gelesenen Wörtern.",
        ["Beleg: damit ihre Füße trocken bleiben"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Die Warum-Frage stellen",
        "Frage: Warum nimmt Mia gerade Gummistiefel? Lies den Teil nach damit noch einmal.",
        ["Warum?", "damit …"],
      ),
      WorkshopStep(
        "Einen Weil-Satz bilden",
        "Antworte: Weil ihre Füße auf dem nassen Weg trocken bleiben sollen.",
        ["Handlung", "passender Grund"],
      ),
    ],
    mistake:
        "Erfinde keinen zusätzlichen Grund. Deine Antwort muss zu den Informationen im Text passen.",
    challenge:
        "Ben nimmt eine Trinkflasche mit, weil er auf der Wanderung Wasser trinken möchte. Was möchte Ben unterwegs trinken?",
    answers: ["Wasser", "wasser trinken"],
    answerExplanation:
        "Im Text steht, dass Ben Wasser trinken möchte. Über andere Getränke steht dort nichts.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["Saft", "Tee"],
        message:
            "Dieses Getränk nennt der Text nicht. Lies die Wörter direkt vor trinken möchte.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-language-read-picture",
    grade: 2,
    subject: "Lesen",
    unit: "Bild und Wort",
    title: "Den Bildnamen genau zusammensetzen",
    goal: "Du liest mehrere Silben und unterscheidest ähnliche Wörter.",
    steps: [
      WorkshopStep(
        "Das Bild benennen",
        "Das Modell zeigt eine Banane. Sprich Ba–na–ne und höre jedes Sprechstück.",
        ["Ba", "na", "ne"],
      ),
      WorkshopStep(
        "Die Reihenfolge legen",
        "Lege die drei Teile in der Reihenfolge Ba–na–ne. Lies danach das ganze Wort.",
        ["Banane"],
      ),
      WorkshopStep(
        "Nicht nach dem Anfang raten",
        "Bank und Banane beginnen beide mit Ban. Lies bis zum Wortende und vergleiche die Bedeutung.",
        ["Bank: Sitzplatz", "Banane: Frucht"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Silben klatschen",
        "Klatsche bei Ba, na und ne je einmal. Drei Klatscher helfen, keinen Teil zu vergessen.",
        ["1 Ba", "2 na", "3 ne"],
      ),
      WorkshopStep(
        "Wort im Satz prüfen",
        "Sprich: Ich schäle eine Banane. Passt das Wort Bank an dieselbe Stelle? Es hätte eine andere Bedeutung.",
        ["eine Banane schälen"],
      ),
    ],
    mistake:
        "Lies alle Silben. Der gemeinsame Anfang zweier Wörter sagt noch nicht, welches zum Bild passt.",
    challenge:
        "Die abgebildete Frucht heißt Banane. Welche Schreibweise passt: Banane oder Bank?",
    answers: ["Banane", "die Banane"],
    answerExplanation:
        "Banane bezeichnet die Frucht. Bank bezeichnet hier einen Sitzplatz.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["Bank"],
        message:
            "Bank endet schon nach einer Silbe. Der Fruchtname hat die drei Teile Ba–na–ne.",
      ),
    ],
    model: WorkshopTokensModel(
      id: "language-banana",
      title: "Lege Ba–na–ne",
      instruction: "Setze die drei Silben zum Bildnamen Banane zusammen.",
      target: "Banane",
      tokens: ["na", "ne", "Ba"],
      targetOrder: [2, 0, 1],
      pictureName: "Banane",
      separator: "",
      syllables: true,
    ),
  ),
  WorkshopGuide(
    id: "guide-g3-language-read-words",
    grade: 3,
    subject: "Lesen",
    unit: "Woerter lesen",
    title: "Wortteile als Lesehilfe nutzen",
    goal: "Du zerlegst ein langes Wort und erklärst seine Bedeutung.",
    steps: [
      WorkshopStep(
        "Bekannte Wörter entdecken",
        "In Fahrradhelm stecken Fahrrad und Helm. Suche zuerst solche vertrauten Teile.",
        ["Fahrrad", "Helm"],
      ),
      WorkshopStep(
        "Teile verbinden",
        "Ein Fahrradhelm ist ein Helm für das Fahrradfahren. Der letzte Wortteil nennt den Gegenstand.",
        ["Fahrrad + Helm = Fahrradhelm"],
      ),
      WorkshopStep(
        "Im Zusammenhang lesen",
        "Lies: Lea setzt ihren Fahrradhelm auf. Die Handlung aufsetzen passt zu einem Helm.",
        ["Lea setzt den Fahrradhelm auf."],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Von hinten aufschlüsseln",
        "Frage zuerst: Was ist es? Ein Helm. Frage dann: Wofür? Für das Fahrradfahren.",
        ["Was? Helm", "Wofür? Fahrrad"],
      ),
      WorkshopStep(
        "Die Bedeutung erklären",
        "Erkläre das ganze Wort mit mehreren Wörtern, ohne nur dieselben Silben zu wiederholen.",
        ["ein Helm zum Fahrradfahren"],
      ),
    ],
    mistake:
        "Bei einem zusammengesetzten Wort reicht ein bekanntes Teilwort nicht. Prüfe die gesamte Bedeutung.",
    challenge:
        "In welchem Wort steckt der Gegenstand Bürste: Zahnbürste oder Zahnlücke?",
    answers: ["Zahnbürste", "die Zahnbürste"],
    answerExplanation:
        "Zahnbürste besteht aus Zahn und Bürste. Eine Zahnlücke ist eine Lücke, keine Bürste.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["Zahnlücke"],
        message:
            "Lies den letzten Teil: Lücke und Bürste bezeichnen verschiedene Dinge.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-language-read-sentences",
    grade: 3,
    subject: "Lesen",
    unit: "Sätze lesen",
    title: "Wer tut was?",
    goal: "Du ordnest Handlungen den richtigen Personen zu.",
    steps: [
      WorkshopStep(
        "Beide Personen beachten",
        "Lies: Mia gibt Ben das Buch, weil Ben es lesen möchte. Zwei Personen kommen vor.",
        ["Mia", "Ben"],
      ),
      WorkshopStep(
        "Das Tätigkeitswort suchen",
        "Mia gibt. Ben möchte lesen. Verknüpfe jedes Tätigkeitswort mit der passenden Person.",
        ["Mia → gibt", "Ben → möchte lesen"],
      ),
      WorkshopStep(
        "Die Frage beantworten",
        "Auf Wer bekommt das Buch? antwortest du Ben. Auf Wer gibt es? antwortest du Mia.",
        ["geben: Mia", "bekommen: Ben"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Mit zwei Figuren nachspielen",
        "Nimm zwei Gegenstände als Figuren und bewege eine kleine Karte von Mia zu Ben.",
        ["Mia → Buch → Ben"],
      ),
      WorkshopStep(
        "Die Rollen in Worten prüfen",
        "Erzähle: Mia ist die Geberin. Ben ist der Empfänger. So bleiben die Rollen unterscheidbar.",
        ["Geberin", "Empfänger"],
      ),
    ],
    mistake:
        "Unterscheide, wer etwas gibt und wer etwas bekommt. Die erste Person ist nicht für jede Frage die Antwort.",
    challenge: "Lea leiht Ali ihren Stift. Wer bekommt den Stift?",
    answers: ["Ali"],
    answerExplanation: "Lea gibt ihren Stift an Ali. Ali bekommt ihn geliehen.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["Lea"],
        message:
            "Lea verleiht den Stift. Gefragt ist die Person, die ihn erhält.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-language-read-picture",
    grade: 3,
    subject: "Lesen",
    unit: "Bild und Wort",
    title: "Bildhinweis und Wortende prüfen",
    goal: "Du liest ein mehrsilbiges Wort und prüfst ähnliche Formen.",
    steps: [
      WorkshopStep(
        "Das Tier benennen",
        "Im Modell ist ein Elefant zu sehen. Sprich E–le–fant.",
        ["E", "le", "fant"],
      ),
      WorkshopStep(
        "Jede Silbe behalten",
        "Lege E, le und fant in dieser Reihenfolge. Die drei Silben ergeben Elefant.",
        ["Elefant"],
      ),
      WorkshopStep(
        "Ähnliche Wörter unterscheiden",
        "Elefant nennt ein Tier. Elegant beschreibt zum Beispiel eine anmutige Bewegung. Nur das erste Wort ist der Tiername.",
        ["Elefant: Tier", "elegant: Eigenschaft"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Auf auffällige Merkmale schauen",
        "Der Elefant hat einen Rüssel. Dieses Bildmerkmal hilft dir, den Namen zu finden.",
        ["Rüssel → Elefant"],
      ),
      WorkshopStep(
        "In zwei Sätzen vergleichen",
        "Lies: Ein Elefant läuft. Und: Sie bewegt sich elegant. Die Wörter erfüllen verschiedene Aufgaben.",
        ["Ein Elefant läuft.", "Sie bewegt sich elegant."],
      ),
    ],
    mistake:
        "Verwechsle ähnlich aussehende Wörter nicht. Suche den Namen des abgebildeten Tieres.",
    challenge:
        "Ein Bild zeigt ein Tier mit Rüssel. Welches Wort nennt dieses Tier: Elefant oder elegant?",
    answers: ["Elefant", "ein Elefant", "der Elefant"],
    answerExplanation: "Elefant ist der Tiername. Elegant ist kein Tiername.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["elegant"],
        message:
            "Elegant beschreibt eine Eigenschaft. Lies das Tierwort mit f und t am Ende: Elefant.",
      ),
    ],
    model: WorkshopTokensModel(
      id: "language-elephant",
      title: "Baue E–le–fant",
      instruction: "Lege den Bildnamen in der Reihenfolge E–le–fant.",
      target: "Elefant",
      tokens: ["fant", "E", "le"],
      targetOrder: [1, 2, 0],
      pictureName: "Elefant",
      separator: "",
      syllables: true,
    ),
  ),
  WorkshopGuide(
    id: "guide-g3-language-read-sequence",
    grade: 3,
    subject: "Lesen",
    unit: "Reihenfolge",
    title: "Vorher und nachher verbinden",
    goal: "Du ordnest Ereignisse anhand ausdrücklich genannter Beziehungen.",
    steps: [
      WorkshopStep(
        "Den Text lesen",
        "Lies: Nach dem Frühstück packt Lumo die Tasche. Bevor er losgeht, füllt er noch seine Flasche.",
        ["Frühstück", "Tasche", "Flasche", "losgehen"],
      ),
      WorkshopStep(
        "Zeitbeziehungen übersetzen",
        "Nach dem Frühstück bedeutet: Das Frühstück kommt vor dem Packen. Bevor er losgeht bedeutet: Das Füllen kommt vor dem Losgehen.",
        ["Frühstück → packen", "füllen → losgehen"],
      ),
      WorkshopStep(
        "Die ganze Folge prüfen",
        "Erzähle die Reihenfolge passend zum Text. Suche nicht nur die Reihenfolge der Wörter, sondern die beschriebenen Ereignisse.",
        ["essen → packen → füllen → losgehen"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Ereigniskarten legen",
        "Schreibe jede Handlung auf einen Zettel. Lege die Zettel mit den Zeitwörtern in eine Reihe.",
        ["eine Handlung pro Karte"],
      ),
      WorkshopStep(
        "Nachbarn kontrollieren",
        "Prüfe für jedes Paar: Was passiert vorher? Was danach? Lies bei Unsicherheit die passende Textstelle.",
        ["vorher | nachher"],
      ),
    ],
    mistake:
        "Das Wort bevor kann eine Handlung nennen, die erst später passiert. Achte auf die Beziehung zwischen beiden Handlungen.",
    challenge:
        "Bevor Mia den Brief einwirft, klebt sie die Briefmarke auf. Was macht sie zuerst?",
    answers: [
      "die Briefmarke aufkleben",
      "Briefmarke aufkleben",
      "Sie klebt die Briefmarke auf",
      "Mia klebt die Briefmarke auf",
      "aufkleben",
    ],
    answerExplanation:
        "Die Briefmarke wird aufgeklebt, bevor der Brief eingeworfen wird.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["den Brief einwerfen", "einwerfen"],
        message:
            "Einwerfen ist hier die spätere Handlung. Bevor verbindet sie mit dem früheren Aufkleben.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-language-read-words",
    grade: 4,
    subject: "Lesen",
    unit: "Woerter lesen",
    title: "Unbekannte Wörter aus dem Satz erschließen",
    goal: "Du nutzt Wortteile und einen passenden Satz als Bedeutungshilfe.",
    steps: [
      WorkshopStep(
        "Den ganzen Zusammenhang lesen",
        "Lies: Die Forscherin prüft das Trinkwasser. In Trinkwasser stecken trinken und Wasser.",
        ["trinken", "Wasser"],
      ),
      WorkshopStep(
        "Die Bedeutung vorsichtig erschließen",
        "Trinkwasser ist Wasser, das zum Trinken geeignet ist. Nicht jedes Wasser ist automatisch Trinkwasser.",
        ["Trinkwasser → zum Trinken geeignet"],
      ),
      WorkshopStep(
        "Die Vermutung am Satz prüfen",
        "Die Forscherin untersucht dieses Wasser. Passt deine Worterklärung zum Satz? Bei Unsicherheit hilft Nachfragen oder ein Wörterbuch.",
        ["Vermutung", "Satzprobe", "nachschlagen"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Das Grundwort suchen",
        "Wasser ist das Grundwort. Der vordere Teil beschreibt genauer, welche Art von Wasser gemeint ist.",
        ["Grundwort: Wasser"],
      ),
      WorkshopStep(
        "Mit einem ähnlichen Wort vergleichen",
        "Regenwasser und Trinkwasser enthalten beide Wasser. Die vorderen Teile geben verschiedene Informationen.",
        ["Regenwasser: Herkunft", "Trinkwasser: Eignung"],
      ),
    ],
    mistake:
        "Wortteile sind Hinweise. Prüfe ihre Bedeutung im Satz und behaupte nicht mehr, als der Text sagt.",
    challenge:
        "Im Satz steht: Das Regenwasser sammelt sich in einer Tonne. Welches Wortteil nennt die Herkunft des Wassers? Schreibe Regen oder Tonne.",
    answers: ["Regen"],
    answerExplanation:
        "In Regenwasser zeigt Regen die Herkunft. Tonne nennt den Behälter im Satz.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["Tonne"],
        message:
            "Die Tonne ist der Sammelbehälter. Die Herkunft steckt im zusammengesetzten Wort Regenwasser.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-language-read-sentences",
    grade: 4,
    subject: "Lesen",
    unit: "Sätze lesen",
    title: "Auch die Einschränkung mitlesen",
    goal: "Du unterscheidest alle, einige und nicht alle in einem Text.",
    steps: [
      WorkshopStep(
        "Auf Mengenwörter achten",
        "Lies: Einige Kinder gehen zu Fuß. Andere fahren mit dem Bus. Einige bedeutet hier einen Teil der Gruppe.",
        ["einige", "andere"],
      ),
      WorkshopStep(
        "Aussagen nicht vergrößern",
        "Aus einige gehen zu Fuß folgt nicht alle gehen zu Fuß. Der zweite Satz nennt eine andere Gruppe.",
        ["einige ≠ alle"],
      ),
      WorkshopStep(
        "Die genaue Aussage wählen",
        "Richtig ist: Ein Teil geht zu Fuß, ein anderer Teil fährt Bus. Über weitere Wege sagt der Text nichts.",
        ["Textaussage erhalten"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Zwei Gruppen vorstellen",
        "Lege für die Fußgruppe und die Busgruppe je eine Karte hin. Keine Karte steht automatisch für alle Kinder.",
        ["Fußgruppe", "Busgruppe"],
      ),
      WorkshopStep(
        "Übertreibungen erkennen",
        "Prüfe Wörter wie immer, nie und alle besonders. Sie brauchen einen passenden Beleg im Text.",
        ["immer?", "nie?", "alle?"],
      ),
    ],
    mistake:
        "Mache aus einer Aussage über einige keine Aussage über alle. Halte dich an die Formulierung.",
    challenge:
        "Im Text steht: Nicht alle Bücher sind ausgeliehen. Ist damit sicher, dass mindestens ein Buch nicht ausgeliehen ist? Antworte ja oder nein.",
    answers: ["ja"],
    answerExplanation:
        "Nicht alle ausgeliehen bedeutet, dass es mindestens ein Buch gibt, das nicht ausgeliehen ist. Wie viele es sind, bleibt offen.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["nein"],
        message:
            "Wenn wirklich jedes Buch ausgeliehen wäre, hieße es alle. Nicht alle schließt genau das aus.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-language-read-picture",
    grade: 4,
    subject: "Lesen",
    unit: "Bild und Wort",
    title: "Eine genaue Bildbeschreibung lesen",
    goal:
        "Du vergleichst ein Bildwort mit ausdrücklich genannten Eigenschaften.",
    steps: [
      WorkshopStep(
        "Das Objekt benennen",
        "Das Modell zeigt eine Karotte. Sprich Ka–rot–te und setze das Wort zusammen.",
        ["Ka", "rot", "te"],
      ),
      WorkshopStep(
        "Beschreibung und Bild abgleichen",
        "Eine typische orange Karotte ist länglich. Das Wort orange allein reicht aber nicht: Auch andere Dinge können orange sein.",
        ["Farbe", "Form", "Name"],
      ),
      WorkshopStep(
        "Mehrere Hinweise nutzen",
        "Lies: längliches Gemüse, Karotte. Nutze Name und Beschreibung gemeinsam, statt nur nach einer Farbe zu entscheiden.",
        ["länglich", "Gemüse", "Karotte"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Wörter ausschließen",
        "Vergleiche Karotte, Banane und Ball. Eine Banane ist eine Frucht; ein Ball ist ein Spielgegenstand.",
        ["Karotte: Gemüse", "Banane: Frucht", "Ball: Spielgegenstand"],
      ),
      WorkshopStep(
        "Die passende Aussage formulieren",
        "Beschreibe das Modell mit einem Satz. Trenne sichtbare Merkmale von Dingen, die du zusätzlich darüber weißt.",
        ["Ich sehe …", "Ich weiß außerdem …"],
      ),
    ],
    mistake:
        "Ein einzelnes Merkmal kann zu mehreren Bildern passen. Prüfe auch die gefragte Kategorie.",
    challenge:
        "Welche Bezeichnung passt zur Beschreibung längliches Gemüse: Karotte, Banane oder Ball?",
    answers: ["Karotte", "die Karotte", "eine Karotte"],
    answerExplanation:
        "Von den drei genannten Dingen ist die Karotte das längliche Gemüse.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["Banane", "Ball"],
        message:
            "Prüfe nicht nur die Form. Gesucht ist ein Gemüse; Banane und Ball gehören hier zu anderen Kategorien.",
      ),
    ],
    model: WorkshopTokensModel(
      id: "language-carrot",
      title: "Lege Ka–rot–te",
      instruction: "Setze den Bildnamen Karotte aus drei Silben zusammen.",
      target: "Karotte",
      tokens: ["te", "Ka", "rot"],
      targetOrder: [1, 2, 0],
      pictureName: "Karotte",
      separator: "",
      syllables: true,
    ),
  ),
  WorkshopGuide(
    id: "guide-g4-language-read-sequence",
    grade: 4,
    subject: "Lesen",
    unit: "Reihenfolge",
    title: "Die Zeitachse aus dem Text bauen",
    goal:
        "Du ordnest Ereignisse auch dann, wenn der Text mit dem Ende beginnt.",
    steps: [
      WorkshopStep(
        "Erzählreihenfolge erkennen",
        "Lies: Am Abend zeigte Lea das fertige Plakat. Am Morgen hatte sie Bilder gesammelt. Danach hatte sie die Bilder aufgeklebt.",
        ["Abend: zeigen", "Morgen: sammeln", "danach: aufkleben"],
      ),
      WorkshopStep(
        "Ereigniszeit bestimmen",
        "Das Zeigen wird zuerst erzählt, passiert aber am Abend. Sammeln und Aufkleben geschahen vorher.",
        ["erzählt zuerst ≠ geschieht zuerst"],
      ),
      WorkshopStep(
        "Eine Zeitachse legen",
        "Die Ereignisse lauten: sammeln, aufkleben, zeigen. Prüfe die Folge mit Morgen, danach und Abend.",
        ["sammeln → aufkleben → zeigen"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Zeitangaben markieren",
        "Suche zuerst alle Wörter, die eine Zeit oder Reihenfolge nennen. Verbinde jede Angabe mit ihrer Handlung.",
        ["am Morgen", "danach", "am Abend"],
      ),
      WorkshopStep(
        "Vom Ende zurückgehen",
        "Frage: Was musste vor dem Zeigen fertig sein? Das Aufkleben. Was kam davor? Das Sammeln.",
        ["zeigen ← aufkleben ← sammeln"],
      ),
    ],
    mistake:
        "Der erste Satz muss nicht das erste Ereignis schildern. Nutze die Zeitangaben.",
    challenge:
        "Am Abend liest Lumo seinen fertigen Brief vor. Am Morgen hat er ihn geschrieben. Am Nachmittag hat er ihn verbessert. Was hat Lumo am Nachmittag gemacht?",
    answers: [
      "den Brief verbessert",
      "Brief verbessert",
      "verbessert",
      "Er hat den Brief verbessert",
      "Lumo hat den Brief verbessert",
    ],
    answerExplanation:
        "Am Nachmittag hat Lumo den Brief verbessert. Schreiben war am Morgen, Vorlesen am Abend.",
    responseHints: [
      WorkshopResponseHint(
        answers: [
          "geschrieben",
          "den Brief geschrieben",
          "vorgelesen",
          "den Brief vorgelesen",
        ],
        message:
            "Ordne jede Handlung ihrer Tageszeit zu. Gefragt ist ausdrücklich der Nachmittag.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-language-english-colours",
    grade: 1,
    subject: "Englisch",
    unit: "Farben",
    title: "Farben auf Englisch entdecken",
    goal: "Du verbindest vertraute Farben mit ihren englischen Wörtern.",
    steps: [
      WorkshopStep(
        "Eine Farbe benennen",
        "Rot heißt auf Englisch red. Suche etwas Rotes und sprich red.",
        ["rot → red"],
      ),
      WorkshopStep(
        "Zwei Farben vergleichen",
        "Blau heißt blue, gelb heißt yellow. Zeige beim Sprechen jeweils auf die passende Farbe.",
        ["blau → blue", "gelb → yellow"],
      ),
      WorkshopStep(
        "Wort und Farbe verbinden",
        "Lies blue und stelle dir etwas Blaues vor. Die Wörter benennen die Farbe, nicht den Gegenstand.",
        ["blue = blau"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Farbkarten nutzen",
        "Male eine rote, eine blaue und eine gelbe Fläche. Lege die Wörter red, blue und yellow dazu.",
        ["red", "blue", "yellow"],
      ),
      WorkshopStep(
        "Kurz aus dem Kopf erinnern",
        "Decke ein Wort ab und versuche, es zu nennen. Schau danach nach und verbessere dich in Ruhe.",
        ["ansehen", "abdecken", "erinnern", "prüfen"],
      ),
    ],
    mistake:
        "Gesucht ist das englische Farbwort. Überlege zuerst, welche Farbe im Deutschen genannt wurde.",
    challenge: "Wie heißt blau auf Englisch? Schreibe ein Wort.",
    answers: ["blue"],
    answerExplanation: "Das englische Wort für blau lautet blue.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["red", "yellow", "blau"],
        message: "Red heißt rot, yellow heißt gelb. Für blau brauchst du blue.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-language-english-animals",
    grade: 1,
    subject: "Englisch",
    unit: "Tiere",
    title: "Hello, cat!",
    goal: "Du ordnest englische Tiernamen vertrauten Tieren zu.",
    steps: [
      WorkshopStep(
        "Zwei Tiernamen lernen",
        "Katze heißt cat, Hund heißt dog. Sage jedes Wort und stelle dir das passende Tier vor.",
        ["Katze → cat", "Hund → dog"],
      ),
      WorkshopStep(
        "Mit einem kurzen Satz verbinden",
        "A cat bedeutet eine Katze. A dog bedeutet ein Hund. Das kleine Wort a gehört vor den Tiernamen.",
        ["a cat", "a dog"],
      ),
      WorkshopStep(
        "Namen sicher unterscheiden",
        "Wenn du cat liest, denke an die Katze. Wenn du dog liest, denke an den Hund.",
        ["cat ≠ dog"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Die Tiere zeichnen",
        "Zeichne eine einfache Katze und einen Hund oder suche passende Bilder. Lege cat und dog dazu.",
        ["Bild Katze", "Bild Hund"],
      ),
      WorkshopStep(
        "Abwechselnd abfragen",
        "Nenne erst den deutschen, dann den englischen Tiernamen. Decke die Übersetzung kurz ab.",
        ["Katze? cat", "Hund? dog"],
      ),
    ],
    mistake:
        "Lies genau, welches Tier gefragt ist. Antworte mit seinem englischen Namen.",
    challenge: "Wie heißt Katze auf Englisch? Schreibe ein Wort.",
    answers: ["cat"],
    answerExplanation: "Katze heißt auf Englisch cat.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["dog", "Katze"],
        message:
            "Dog ist der Hund. Gesucht ist der englische Name der Katze: cat.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-language-english-family",
    grade: 1,
    subject: "Englisch",
    unit: "Familie",
    title: "Familienwörter verstehen",
    goal:
        "Du lernst englische Verwandtschaftswörter, ohne Angaben über deine Familie zu machen.",
    steps: [
      WorkshopStep(
        "Wörter zuordnen",
        "Mother bedeutet Mutter, father bedeutet Vater. Verschiedene Familien können unterschiedlich zusammengesetzt sein.",
        ["Mutter → mother", "Vater → father"],
      ),
      WorkshopStep(
        "Geschwister benennen",
        "Sister bedeutet Schwester, brother bedeutet Bruder. Wir lernen hier die Wörter an einer erfundenen Geschichte.",
        ["Schwester → sister", "Bruder → brother"],
      ),
      WorkshopStep(
        "Im Beispielsatz lesen",
        "Lies: Mia is my sister. Das bedeutet: Mia ist meine Schwester. Du musst dafür nichts über deine eigene Familie erzählen.",
        ["Mia is my sister."],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Mit erfundenen Figuren üben",
        "Zeichne zwei erfundene Geschwister. Ordne brother und sister nach der Beispielgeschichte zu.",
        ["erfundene Figuren", "brother", "sister"],
      ),
      WorkshopStep(
        "Wörter als Paare merken",
        "Lies Schwester – sister. Decke sister ab und erinnere dich an das Wort.",
        ["Schwester ↔ sister"],
      ),
    ],
    mistake:
        "Es geht nur um die Übersetzung des genannten Wortes, nicht um persönliche Angaben.",
    challenge: "Wie heißt Schwester auf Englisch? Schreibe ein Wort.",
    answers: ["sister"],
    answerExplanation: "Schwester heißt sister. Brother bedeutet Bruder.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["brother", "mother"],
        message:
            "Brother ist Bruder, mother ist Mutter. Das gesuchte Geschwisterwort lautet sister.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-language-english-numbers",
    grade: 1,
    subject: "Englisch",
    unit: "Zahlen",
    title: "One, two, three, four",
    goal: "Du verbindest kleine Mengen mit englischen Zahlwörtern.",
    steps: [
      WorkshopStep(
        "Mit Gegenständen zählen",
        "Lege einen Stein hin: one. Lege einen zweiten dazu: two. Das sind die englischen Wörter für eins und zwei.",
        ["1 → one", "2 → two"],
      ),
      WorkshopStep(
        "Weiterzählen",
        "Drei heißt three, vier heißt four. Berühre beim Zählen jeden Stein genau einmal.",
        ["3 → three", "4 → four"],
      ),
      WorkshopStep(
        "Wort und Zahl verbinden",
        "Die Ziffer 4 und das Wort four beschreiben dieselbe Anzahl.",
        ["4 = four"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Finger zeigen",
        "Zeige nacheinander einen, zwei, drei und vier Finger. Nenne dazu one, two, three, four.",
        ["one", "two", "three", "four"],
      ),
      WorkshopStep(
        "Andersherum üben",
        "Lies ein englisches Zahlwort und zeige die passende Anzahl Finger.",
        ["four → 4 Finger"],
      ),
    ],
    mistake:
        "Gefragt ist ein englisches Wort. Eine Ziffer zeigt zwar die Menge, übt aber das Zahlwort nicht.",
    challenge: "Wie heißt vier auf Englisch? Schreibe das Zahlwort.",
    answers: ["four"],
    answerExplanation:
        "Vier heißt four. Die Ziffer 4 benennt dieselbe Menge, ist aber kein ausgeschriebenes englisches Wort.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["4", "for", "three"],
        message:
            "For bedeutet nicht vier. Das Zahlwort hat die Buchstaben f–o–u–r: four.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-language-english-body",
    grade: 1,
    subject: "Englisch",
    unit: "Körper",
    title: "Eyes, nose and mouth",
    goal: "Du verstehst englische Wörter für vertraute Körperteile.",
    steps: [
      WorkshopStep(
        "Die Nase benennen",
        "Nose bedeutet Nase. Du kannst auf deine Nase zeigen oder sie auf einer Zeichnung suchen.",
        ["Nase → nose"],
      ),
      WorkshopStep(
        "Weitere Teile unterscheiden",
        "Mouth ist Mund. Eye ist Auge; eyes sind Augen. Ein angehängtes s zeigt hier die Mehrzahl.",
        ["Mund → mouth", "Auge → eye", "Augen → eyes"],
      ),
      WorkshopStep(
        "Wort und Stelle verbinden",
        "Lies nose und finde die Nase. Lies mouth und finde den Mund.",
        ["nose", "mouth"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Ein Gesicht zeichnen",
        "Zeichne Augen, Nase und Mund auf Papier. Du brauchst keine Kamera und kein Foto.",
        ["Zeichnung auf Papier"],
      ),
      WorkshopStep(
        "Wortkarten anlegen",
        "Ordne nose, mouth und eyes den gezeichneten Stellen zu.",
        ["nose → Nase", "mouth → Mund", "eyes → Augen"],
      ),
    ],
    mistake:
        "Wähle den Körperteil, nach dem gefragt wurde. Nase und Mund liegen nah beieinander, haben aber verschiedene Namen.",
    challenge: "Wie heißt Nase auf Englisch? Schreibe ein Wort.",
    answers: ["nose"],
    answerExplanation: "Nase heißt nose. Mouth bedeutet Mund.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["mouth", "eyes"],
        message:
            "Mouth ist der Mund und eyes sind die Augen. Die Nase heißt nose.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-language-english-school",
    grade: 1,
    subject: "Englisch",
    unit: "Schulsachen",
    title: "Mein erstes englisches Schulmäppchen",
    goal: "Du benennst einfache Schulsachen auf Englisch.",
    steps: [
      WorkshopStep(
        "Ein Buch erkennen",
        "Book bedeutet Buch. Schließe oder öffne ein Buch und sage book.",
        ["Buch → book"],
      ),
      WorkshopStep(
        "Zwei weitere Wörter merken",
        "Pencil heißt Bleistift, ruler heißt Lineal. Zeige beim Sprechen auf den passenden Gegenstand.",
        ["Bleistift → pencil", "Lineal → ruler"],
      ),
      WorkshopStep(
        "Wörter unterscheiden",
        "Book, pencil und ruler stehen für unterschiedliche Schulsachen. Der Gegenstand hilft dir beim Erinnern.",
        ["book", "pencil", "ruler"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Gegenstände auflegen",
        "Lege ein Buch, einen Bleistift und ein Lineal vor dich oder stelle sie dir vor.",
        ["Buch", "Bleistift", "Lineal"],
      ),
      WorkshopStep(
        "Eine Sache verdecken",
        "Verdecke einen Gegenstand. Nenne sein englisches Wort und prüfe anschließend.",
        ["erinnern", "nachsehen"],
      ),
    ],
    mistake: "Antworte mit dem englischen Namen des gesuchten Gegenstands.",
    challenge: "Wie heißt Buch auf Englisch? Schreibe ein Wort.",
    answers: ["book"],
    answerExplanation: "Book ist das englische Wort für Buch.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["pencil", "ruler", "Buch"],
        message: "Pencil ist Bleistift, ruler ist Lineal. Ein Buch heißt book.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-language-english-numbers",
    grade: 2,
    subject: "Englisch",
    unit: "Zahlen",
    title: "Elf und zwölf sicher unterscheiden",
    goal: "Du erkennst die besonderen englischen Zahlwörter eleven und twelve.",
    steps: [
      WorkshopStep(
        "Bei zehn beginnen",
        "Zehn heißt ten. Die nächsten Zahlwörter lauten eleven für elf und twelve für zwölf.",
        ["10 ten", "11 eleven", "12 twelve"],
      ),
      WorkshopStep(
        "Mengen vergleichen",
        "Elf sind zehn und eins. Zwölf sind zehn und zwei. Stelle dir eine volle Zehnerreihe und die übrigen Steine vor.",
        ["11 = 10 + 1", "12 = 10 + 2"],
      ),
      WorkshopStep(
        "Schreibweisen merken",
        "Eleven und twelve werden als ganze Wörter gelernt. Sie entstehen nicht durch einfaches Anhängen von one oder two.",
        ["eleven", "twelve"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Kartenpaare bilden",
        "Lege 11 zu eleven und 12 zu twelve. Sprich jedes Paar aus.",
        ["11 ↔ eleven", "12 ↔ twelve"],
      ),
      WorkshopStep(
        "Die Reihenfolge rückwärts nennen",
        "Sage twelve, eleven, ten. Prüfe dabei die passenden Zahlenkarten.",
        ["12 → 11 → 10"],
      ),
    ],
    mistake:
        "Verwechsle elf und zwölf nicht. Für zwölf brauchst du das ganze Wort twelve.",
    challenge: "Schreibe zwölf als englisches Zahlwort.",
    answers: ["twelve"],
    answerExplanation: "Zwölf heißt twelve. Eleven bedeutet elf.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["eleven", "12", "twelf"],
        message: "Eleven gehört zur 11. Das Wort zur 12 endet auf ve: twelve.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-language-english-toys",
    grade: 2,
    subject: "Englisch",
    unit: "Spielzeug",
    title: "This is a ball",
    goal: "Du verbindest Spielzeugwörter mit einem kurzen englischen Satz.",
    steps: [
      WorkshopStep(
        "Das Spielzeug benennen",
        "Ball heißt auch auf Englisch ball. Ein Drachen zum Spielen heißt kite.",
        ["Ball → ball", "Drachen → kite"],
      ),
      WorkshopStep(
        "Einen Satz bauen",
        "This is a ball bedeutet Das ist ein Ball. Lege die Wörter in genau dieser Reihenfolge.",
        ["This", "is", "a", "ball."],
      ),
      WorkshopStep(
        "Ein Wort austauschen",
        "Mit kite wird daraus This is a kite. Der Satzbau bleibt gleich; der genannte Gegenstand ändert sich.",
        ["This is a kite."],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Auf ein Spielzeug zeigen",
        "Zeige auf einen Ball oder auf sein Bild. Sage zuerst ball und danach This is a ball.",
        ["ball → This is a ball."],
      ),
      WorkshopStep(
        "Die Wortabstände prüfen",
        "Jedes Wort bekommt einen eigenen Platz. Ball bleibt ein Wort, auch wenn davor a steht.",
        ["This | is | a | ball."],
      ),
    ],
    mistake:
        "Gesucht ist der Name des Spielzeugs. This is leitet einen ganzen Satz ein.",
    challenge:
        "Wie heißt ein Ball auf Englisch? Schreibe nur das Wort für Ball.",
    answers: ["ball"],
    answerExplanation:
        "Das englische Wort lautet ball. Im Satz heißt es zum Beispiel This is a ball.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["kite", "This is"],
        message:
            "Kite ist ein Flugdrachen. This is ist ein Satzanfang. Gesucht ist ball.",
      ),
    ],
    model: WorkshopTokensModel(
      id: "language-ball-sentence",
      title: "Baue den englischen Satz",
      instruction:
          "Lege den vorgegebenen Satz This is a ball. aus den Wortkarten.",
      target: "This is a ball.",
      tokens: ["ball.", "This", "a", "is"],
      targetOrder: [1, 3, 2, 0],
      pictureName: "Ball",
      separator: " ",
      syllables: false,
    ),
  ),
  WorkshopGuide(
    id: "guide-g2-language-english-animals",
    grade: 2,
    subject: "Englisch",
    unit: "Tiere",
    title: "Neue Tierwörter kennenlernen",
    goal: "Du unterscheidest weitere englische Tiernamen.",
    steps: [
      WorkshopStep(
        "Pferd und Kaninchen benennen",
        "Horse bedeutet Pferd. Rabbit bedeutet Kaninchen. Verbinde die Wörter mit den jeweiligen Tieren.",
        ["Pferd → horse", "Kaninchen → rabbit"],
      ),
      WorkshopStep(
        "Ein drittes Tier ergänzen",
        "Turtle bedeutet Schildkröte. Diese drei Wörter gehören zu unterschiedlichen Tieren.",
        ["Schildkröte → turtle"],
      ),
      WorkshopStep(
        "Den Namen im Satz erkennen",
        "A horse is an animal heißt Ein Pferd ist ein Tier. Das Wort horse nennt hier das Pferd.",
        ["a horse", "ein Pferd"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Mit Bildern lernen",
        "Ordne je ein Tierbild zu horse, rabbit und turtle. Du kannst auch einfache Zeichnungen verwenden.",
        ["horse", "rabbit", "turtle"],
      ),
      WorkshopStep(
        "Gegenprobe machen",
        "Nenne das deutsche Wort zu horse. Wenn du Pferd sagen kannst, passt das Wortpaar.",
        ["horse ↔ Pferd"],
      ),
    ],
    mistake:
        "Antworte mit dem richtigen Tiernamen. Ein anderes Tierwort ist ebenfalls Englisch, passt aber nicht zur Frage.",
    challenge: "Wie heißt Pferd auf Englisch? Schreibe ein Wort.",
    answers: ["horse"],
    answerExplanation:
        "Pferd heißt horse. Rabbit ist Kaninchen und turtle ist Schildkröte.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["rabbit", "turtle"],
        message:
            "Diese Wörter bezeichnen andere Tiere. Der englische Name für Pferd lautet horse.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-language-english-school",
    grade: 3,
    subject: "Englisch",
    unit: "Schulsachen",
    title: "Ein Gegenstand, zwei englische Wörter",
    goal: "Du erkennst gebräuchliche Wortvarianten für Schulsachen.",
    steps: [
      WorkshopStep(
        "Den Gegenstand beschreiben",
        "Mit einem Radiergummi kannst du Bleistiftspuren entfernen. Das englische Wort eraser nennt diesen Gegenstand.",
        ["Radiergummi → eraser"],
      ),
      WorkshopStep(
        "Eine Variante kennenlernen",
        "Im britischen Englisch wird für Radiergummi auch rubber verwendet. In diesem Schulkontext passen beide Wörter.",
        ["eraser", "rubber"],
      ),
      WorkshopStep(
        "Den Kontext beachten",
        "Wörter können je nach Land und Zusammenhang verschieden gebraucht werden. Hier reden wir ausdrücklich über einen Radiergummi.",
        ["Schulkontext: Radiergummi"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Gegenstände paarweise vergleichen",
        "Pencil ist Bleistift, eraser ist Radiergummi. Das eine schreibt, das andere entfernt Bleistiftspuren.",
        ["pencil → schreiben", "eraser → radieren"],
      ),
      WorkshopStep(
        "Beide Varianten auf eine Karte schreiben",
        "Schreibe eraser und rubber auf dieselbe Gegenstandskarte. So musst du eine richtige Variante nicht verwerfen.",
        ["Radiergummi: eraser / rubber"],
      ),
    ],
    mistake:
        "Gesucht ist der Gegenstand zum Radieren. Für diesen Schulkontext sind eraser und rubber beide passende Wörter.",
    challenge:
        "Wie heißt Radiergummi auf Englisch? Schreibe eines der beiden hier gelernten Wörter.",
    answers: ["eraser", "rubber"],
    answerExplanation:
        "Eraser und im britischen Schulenglisch auch rubber sind passende Wörter für Radiergummi.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["pencil", "ruler"],
        message:
            "Pencil heißt Bleistift, ruler heißt Lineal. Gesucht ist eraser oder rubber.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-language-english-weather",
    grade: 3,
    subject: "Englisch",
    unit: "Wetter",
    title: "Über Regen sprechen",
    goal: "Du verstehst und bildest einen kurzen englischen Wettersatz.",
    steps: [
      WorkshopStep(
        "Den Regen benennen",
        "Rain bedeutet Regen. Der Satz It is raining bedeutet Es regnet gerade.",
        ["rain = Regen", "It is raining."],
      ),
      WorkshopStep(
        "Die Kurzform erkennen",
        "It is kann zu It’s oder mit geradem Zeichen zu It's verkürzt werden. It’s raining sagt inhaltlich dasselbe.",
        ["It is raining.", "It’s raining."],
      ),
      WorkshopStep(
        "Nomen und Satz unterscheiden",
        "Rain ist der Name des Wetters. Im gelernten Satz nach It is steht raining.",
        ["It is + raining"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Die Szene beschreiben",
        "Stelle dir vor, du schaust aus dem Fenster und Regentropfen fallen. Sage den Satz It is raining.",
        ["Regentropfen fallen"],
      ),
      WorkshopStep(
        "Langform und Kurzform vergleichen",
        "Sprich It is raining und It’s raining nacheinander. Beide beschreiben denselben Regen.",
        ["Langform", "Kurzform"],
      ),
    ],
    mistake:
        "Antworte mit einem vollständigen englischen Wettersatz. It is rain ist für diesen Satz nicht richtig.",
    challenge: "Übersetze mit dem hier gelernten Wettersatz: Es regnet gerade.",
    answers: [
      "It is raining",
      "It's raining",
      "It’s raining",
      "It is raining now",
      "It's raining now",
      "It’s raining now",
    ],
    answerExplanation:
        "It is raining und It’s raining beschreiben Regen, der gerade fällt. Now kann gerade ausdrücklich ergänzen.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["It is rain", "It raining", "rain"],
        message:
            "Nach It brauchst du is; bei diesem Satz folgt raining. Nutze It is raining oder It’s raining.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-language-english-food",
    grade: 3,
    subject: "Englisch",
    unit: "Essen",
    title: "Brot, Käse und Wasser",
    goal: "Du unterscheidest englische Wörter für vertraute Lebensmittel.",
    steps: [
      WorkshopStep(
        "Lebensmittel zuordnen",
        "Bread bedeutet Brot und cheese bedeutet Käse. Verbinde Wort und Gegenstand.",
        ["Brot → bread", "Käse → cheese"],
      ),
      WorkshopStep(
        "Ein Getränk ergänzen",
        "Water heißt Wasser. Das Wort nennt das Getränk, nicht den Becher.",
        ["Wasser → water"],
      ),
      WorkshopStep(
        "Im kurzen Satz verwenden",
        "I like bread bedeutet Ich mag Brot. Du kannst das Lebensmittel durch cheese ersetzen.",
        ["I like bread.", "I like cheese."],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Einen erfundenen Jausenteller zeichnen",
        "Zeichne Brot und Käse neben ein Glas Wasser. Beschrifte die Zeichnung mit bread, cheese und water.",
        ["bread", "cheese", "water"],
      ),
      WorkshopStep(
        "Ohne Vorlage erinnern",
        "Decke ein englisches Wort ab. Nenne es aus dem Kopf und prüfe danach deine Karte.",
        ["abdecken", "erinnern", "prüfen"],
      ),
    ],
    mistake:
        "Ein Lebensmittelwort passt nur dann, wenn es das ausdrücklich genannte Lebensmittel bezeichnet.",
    challenge: "Wie heißt Brot auf Englisch? Schreibe ein Wort.",
    answers: ["bread"],
    answerExplanation:
        "Brot heißt bread. Cheese ist Käse und water ist Wasser.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["cheese", "water", "Brot"],
        message:
            "Cheese und water bezeichnen andere Dinge. Das gesuchte Wort ist bread.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g3-language-english-daytime",
    grade: 3,
    subject: "Englisch",
    unit: "Tageszeit",
    title: "Passend zur Tageszeit grüßen",
    goal:
        "Du wählst eine englische Begrüßung für den genannten Tagesabschnitt.",
    steps: [
      WorkshopStep(
        "Am Morgen grüßen",
        "Good morning bedeutet Guten Morgen. Du kannst damit jemanden morgens begrüßen.",
        ["Morgen → Good morning!"],
      ),
      WorkshopStep(
        "Nachmittag und Abend unterscheiden",
        "Good afternoon passt zum Nachmittag. Good evening passt zum Abend.",
        ["Nachmittag → Good afternoon!", "Abend → Good evening!"],
      ),
      WorkshopStep(
        "Gute Nacht einordnen",
        "Good night wird zum Abschied am späten Abend oder vor dem Schlafen gesagt. Es ist nicht die übliche Begrüßung am Morgen.",
        ["Good night = Gute Nacht"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Eine Tageslinie legen",
        "Lege Morgen, Nachmittag und Abend nebeneinander und ordne die Begrüßungen zu.",
        ["morning → afternoon → evening"],
      ),
      WorkshopStep(
        "Eine kurze Szene spielen",
        "Eine erfundene Person kommt morgens ins Zimmer. Begrüße sie mit Good morning.",
        ["morgens ankommen", "Good morning!"],
      ),
    ],
    mistake:
        "Achte auf die genannte Tageszeit und darauf, ob du jemanden begrüßt oder dich verabschiedest.",
    challenge:
        "Welche hier gelernte englische Begrüßung bedeutet Guten Morgen?",
    answers: ["Good morning"],
    answerExplanation:
        "Good morning bedeutet Guten Morgen und passt als Begrüßung am Morgen.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["Good night", "Good evening", "Good afternoon"],
        message:
            "Good night gehört zur Nacht, Good evening zum Abend und Good afternoon zum Nachmittag. Gesucht ist Good morning.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-language-english-verbs",
    grade: 4,
    subject: "Englisch",
    unit: "Verben",
    title: "Nach can kommt die Grundform",
    goal: "Du bildest einen kurzen Satz mit can und einem Tätigkeitswort.",
    steps: [
      WorkshopStep(
        "Can verstehen",
        "I can swim bedeutet Ich kann schwimmen. Can drückt hier eine Fähigkeit aus.",
        ["I", "can", "swim."],
      ),
      WorkshopStep(
        "Das Verb unverändert lassen",
        "Nach can steht die Grundform: swim. Auch bei she heißt es She can swim, ohne s an swim.",
        ["I can swim.", "She can swim."],
      ),
      WorkshopStep(
        "Weitere Verben einsetzen",
        "I can read bedeutet Ich kann lesen. Tausche nur das Tätigkeitswort aus.",
        ["swim → schwimmen", "read → lesen"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Satzkarten legen",
        "Lege I, can und swim. zu dem vorgegebenen Satz. Prüfe anschließend die Wortabstände.",
        ["I | can | swim."],
      ),
      WorkshopStep(
        "Mit einem zweiten Satz vergleichen",
        "Vergleiche She swims mit She can swim. Im Satz mit can bleibt swim in der Grundform.",
        ["She swims.", "She can swim."],
      ),
    ],
    mistake:
        "Nach can verwendest du die Grundform des Verbs, ohne to und ohne zusätzliches s.",
    challenge: "Ergänze mit swim oder swims: She can ___.",
    answers: ["swim"],
    answerExplanation:
        "Nach can steht swim in der Grundform. Deshalb heißt es She can swim.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["swims", "to swim", "swimming"],
        message:
            "Can braucht hier die Grundform swim. Das zusätzliche s oder to gehört nicht in diese Lücke.",
      ),
    ],
    model: WorkshopTokensModel(
      id: "language-can-swim",
      title: "Lege I can swim.",
      instruction: "Baue genau den vorgegebenen englischen Satz I can swim.",
      target: "I can swim.",
      tokens: ["swim.", "I", "can"],
      targetOrder: [1, 2, 0],
      separator: " ",
      syllables: false,
    ),
  ),
  WorkshopGuide(
    id: "guide-g4-language-english-hobbies",
    grade: 4,
    subject: "Englisch",
    unit: "Hobbys",
    title: "Von einem Hobby erzählen",
    goal: "Du verstehst eine kurze Aussage mit like und einer Tätigkeit.",
    steps: [
      WorkshopStep(
        "Ein Hobby nennen",
        "I like swimming bedeutet Ich schwimme gern. Swimming nennt hier die Tätigkeit als Hobby.",
        ["I like swimming."],
      ),
      WorkshopStep(
        "Mit einem anderen Hobby vergleichen",
        "I like reading bedeutet Ich lese gern. Der Satzanfang I like bleibt gleich.",
        ["swimming → Schwimmen", "reading → Lesen"],
      ),
      WorkshopStep(
        "Die gewählte Form behalten",
        "In diesem Satzmuster folgt swimming oder reading. Es gibt auch andere richtige Satzmuster, zum Beispiel I like to swim.",
        ["I like swimming.", "I like to swim."],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Mit einer erfundenen Figur üben",
        "Lumo sagt I like reading. Du brauchst dabei keine persönlichen Angaben oder eigenen Hobbys aufzuschreiben.",
        ["Lumos Beispielsatz"],
      ),
      WorkshopStep(
        "Die beiden Muster vergleichen",
        "I like swimming und I like to swim sind beide möglich. In der Lücke nach I like ohne to wählst du swimming.",
        ["like + swimming", "like + to swim"],
      ),
    ],
    mistake:
        "Achte auf das vorgegebene Satzmuster. Eine andere vollständige Form kann richtig sein, passt aber nicht automatisch in dieselbe Lücke.",
    challenge: "Wähle swimming oder swims für die Lücke: I like ___.",
    answers: ["swimming"],
    answerExplanation:
        "I like swimming ist ein richtiger Satz. Swims passt nicht nach I like.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["swims"],
        message:
            "Swims passt zum Beispiel in She swims. Nach I like nimmst du in dieser Auswahl swimming.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-language-english-countries",
    grade: 4,
    subject: "Englisch",
    unit: "Länder",
    title: "Austria und Australia auseinanderhalten",
    goal: "Du unterscheidest zwei ähnlich geschriebene englische Ländernamen.",
    steps: [
      WorkshopStep(
        "Österreich benennen",
        "Österreich heißt auf Englisch Austria. Lies das ganze Wort genau.",
        ["Österreich → Austria"],
      ),
      WorkshopStep(
        "Australien unterscheiden",
        "Australien heißt Australia. Die beiden englischen Namen ähneln sich, bezeichnen aber unterschiedliche Länder.",
        ["Australien → Australia"],
      ),
      WorkshopStep(
        "Im Satz verwenden",
        "Lumo sagt in der Beispielgeschichte: I live in Austria. Das bedeutet Ich lebe in Österreich.",
        ["I live in Austria."],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Wörter nebeneinander vergleichen",
        "Lies Austria und Australia langsam. Achte auf die zusätzlichen Buchstaben in Australia.",
        ["Austria", "Australia"],
      ),
      WorkshopStep(
        "Die deutsche Bedeutung zurückprüfen",
        "Übersetze deine Antwort wieder ins Deutsche. Austria führt zu Österreich, Australia zu Australien.",
        ["Austria ↔ Österreich"],
      ),
    ],
    mistake:
        "Prüfe die vollständige Schreibweise. Austria und Australia sind keine zwei Varianten desselben Landes.",
    challenge: "Wie heißt Österreich auf Englisch? Schreibe den Ländernamen.",
    answers: ["Austria"],
    answerExplanation:
        "Österreich heißt Austria. Australia bedeutet Australien.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["Australia"],
        message:
            "Australia ist Australien. Für Österreich lautet der englische Name Austria.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g4-language-english-requests",
    grade: 4,
    subject: "Englisch",
    unit: "Alltagssätze",
    title: "Freundlich um Hilfe bitten",
    goal:
        "Du verstehst eine englische Bitte und baust einen vollständigen Fragesatz.",
    steps: [
      WorkshopStep(
        "Die Bitte verstehen",
        "Can you help me? bedeutet Kannst du mir helfen? Die Frage beginnt mit Can.",
        ["Can you help me?"],
      ),
      WorkshopStep(
        "Die Wörter zuordnen",
        "You meint die angesprochene Person. Help heißt helfen und me heißt hier mir.",
        ["you → du", "help → helfen", "me → mir"],
      ),
      WorkshopStep(
        "Freundlichkeit ergänzen",
        "Mit please kannst du bitte ergänzen: Can you help me, please? Die Bitte bleibt dieselbe.",
        ["Can you help me, please?"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Den Satz aus Karten bauen",
        "Lege Can, you, help und me? genau zum vorgegebenen Satz. Das Fragezeichen gehört an das Ende.",
        ["Can | you | help | me?"],
      ),
      WorkshopStep(
        "Frage und Antwort spielen",
        "Lumo fragt Can you help me? Eine andere Figur antwortet Yes. Beide sprechen über Hilfe.",
        ["Bitte: Can you help me?", "Antwort: Yes."],
      ),
    ],
    mistake:
        "Achte darauf, wer Hilfe erbittet und wer helfen soll. You und me haben verschiedene Rollen.",
    challenge:
        "Welches englische Wort bedeutet in Can you help me? das deutsche helfen?",
    answers: ["help"],
    answerExplanation:
        "Help bedeutet helfen. You ist die angesprochene Person und me die Person, die Hilfe erbittet.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["you", "me", "can"],
        message:
            "Gesucht ist das Tätigkeitswort helfen. Es steht zwischen you und me: help.",
      ),
    ],
    model: WorkshopTokensModel(
      id: "language-help-request",
      title: "Baue eine Bitte",
      instruction:
          "Lege den vorgegebenen Fragesatz Can you help me? in dieser Reihenfolge.",
      target: "Can you help me?",
      tokens: ["me?", "help", "Can", "you"],
      targetOrder: [2, 3, 1, 0],
      separator: " ",
      syllables: false,
    ),
  ),
  WorkshopGuide(
    id: "guide-g1-language-logic-order",
    grade: 1,
    subject: "Logik",
    unit: "Reihenfolgen",
    title: "Eine feste Reihenfolge nutzen",
    goal: "Du wendest eine vorgegebene Reihenfolge auf einen neuen Start an.",
    steps: [
      WorkshopStep(
        "Die Regel lesen",
        "Für dieses Spiel gilt: erst klatschen, dann stampfen, dann winken. Es ist eine vereinbarte Spielregel.",
        ["klatschen → stampfen → winken"],
      ),
      WorkshopStep(
        "Jeden Schritt genau einmal ausführen",
        "Führe die drei Bewegungen nacheinander aus. Wenn du nicht stampfen möchtest, zeige stattdessen auf die Wortkarte.",
        ["1 klatschen", "2 stampfen", "3 winken"],
      ),
      WorkshopStep(
        "Nach dem nächsten Schritt fragen",
        "Wenn du gerade geklatscht hast, folgt nach dieser Regel stampfen. Die Regel sagt, was als Nächstes kommt.",
        ["nach klatschen: stampfen"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Drei Karten legen",
        "Male für jede Handlung ein einfaches Zeichen. Lege die Karten in der vereinbarten Reihenfolge.",
        ["Karte 1", "Karte 2", "Karte 3"],
      ),
      WorkshopStep(
        "Mit dem Finger weitergehen",
        "Zeige auf die erste Karte und gehe genau einen Platz nach rechts. Lies dort den nächsten Schritt.",
        ["ein Platz weiter"],
      ),
    ],
    mistake:
        "Nutze die festgelegte Regel. Eine andere Reihenfolge kann ein anderes Spiel sein, ist hier aber nicht gefragt.",
    challenge:
        "Für dieses Spiel gilt: sitzen, aufstehen, winken. Was kommt direkt nach sitzen?",
    answers: ["aufstehen"],
    answerExplanation:
        "In der vorgegebenen Reihenfolge folgt auf sitzen direkt aufstehen.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["winken", "sitzen"],
        message:
            "Winken kommt erst an dritter Stelle. Nach der ersten Handlung folgt die zweite: aufstehen.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g1-language-logic-category",
    grade: 1,
    subject: "Logik",
    unit: "Was passt nicht?",
    title: "Die genannte Gruppe beachten",
    goal:
        "Du findest ein Element, das eine ausdrücklich genannte Eigenschaft nicht erfüllt.",
    steps: [
      WorkshopStep(
        "Die Gruppe benennen",
        "Die Regel lautet: Gesucht sind Tiere. In der Liste stehen Hund, Katze und Ball.",
        ["Gruppe: Tiere"],
      ),
      WorkshopStep(
        "Jedes Wort prüfen",
        "Hund und Katze sind Tiere. Ein Ball ist ein Spielgegenstand und kein Tier.",
        ["Hund: Tier", "Katze: Tier", "Ball: kein Tier"],
      ),
      WorkshopStep(
        "Das unpassende Wort nennen",
        "Nach der Regel Tiere passt Ball nicht. Mit einer anderen Regel könnte eine andere Gruppe entstehen.",
        ["Ball passt nicht zur Tiergruppe."],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Ja und nein zuordnen",
        "Frage bei jedem Wort: Ist es ein Tier? Lege es auf die Ja- oder Nein-Seite.",
        ["Ja: Hund, Katze", "Nein: Ball"],
      ),
      WorkshopStep(
        "Den Grund aussprechen",
        "Sage nicht nur Ball, sondern: Ball passt nicht, weil er kein Tier ist.",
        ["Antwort + Grund"],
      ),
    ],
    mistake:
        "Achte auf die ausdrücklich genannte Eigenschaft. Suche keinen anderen möglichen Unterschied.",
    challenge:
        "Die Gruppe heißt Tiere. Welches Wort passt nicht: Hund, Katze oder Tisch?",
    answers: ["Tisch", "der Tisch"],
    answerExplanation:
        "Der Tisch ist kein Tier. Hund und Katze gehören zur genannten Tiergruppe.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["Hund", "Katze"],
        message:
            "Hund und Katze sind beide Tiere. Gesucht ist das Wort für einen Gegenstand.",
      ),
    ],
  ),
  WorkshopGuide(
    id: "guide-g2-language-logic-code",
    grade: 2,
    subject: "Logik",
    unit: "Geheimcode",
    title: "Einen eindeutigen Code lesen",
    goal: "Du ersetzt jedes Zeichen nach einer vorgegebenen Tabelle.",
    steps: [
      WorkshopStep(
        "Die Zuordnung lesen",
        "Für diesen Code gilt: A bedeutet 1, B bedeutet 2 und C bedeutet 3. Die Tabelle gilt nur für dieses Rätsel.",
        ["A → 1", "B → 2", "C → 3"],
      ),
      WorkshopStep(
        "Zeichen einzeln ersetzen",
        "Der Code B A wird zu 2 1. Du ersetzt jedes Zeichen an seinem Platz.",
        ["B A → 2 1"],
      ),
      WorkshopStep(
        "Die Reihenfolge behalten",
        "2 1 ist hier eine Folge von zwei Codezahlen, keine Rechnung. Vertausche ihre Reihenfolge nicht.",
        ["erster Platz: 2", "zweiter Platz: 1"],
      ),
    ],
    alternativeSteps: [
      WorkshopStep(
        "Zwei Zeilen schreiben",
        "Schreibe den Buchstabencode oben und die passenden Zahlen direkt darunter.",
        ["oben: B A", "unten: 2 1"],
      ),
      WorkshopStep(
        "Rückwärts entschlüsseln",
        "Prüfe die Zahlenfolge 2 1 mit derselben Tabelle. Sie ergibt wieder B A.",
        ["2 1 → B A"],
      ),
    ],
    mistake:
        "Ersetze jedes Zeichen einzeln und behalte die Plätze bei. Rechne die Zahlen nicht zusammen.",
    challenge:
        "Es gilt A = 1, B = 2, C = 3. Welche Zahlenfolge gehört zu C A? Schreibe die beiden Zahlen mit einem Leerzeichen.",
    answers: ["3 1"],
    answerExplanation:
        "C wird durch 3 und A durch 1 ersetzt. Die Folge lautet 3 1.",
    responseHints: [
      WorkshopResponseHint(
        answers: ["1 3", "4", "31"],
        message:
            "Die Reihenfolge ist C zuerst, A danach. Schreibe 3 und 1 getrennt; die Zeichen sind hier keine Plusaufgabe.",
      ),
    ],
  ),
];
