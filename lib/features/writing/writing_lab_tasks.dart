/// Authored, unambiguous examples. No network or student data is needed.
/// The orthography examples follow the Rat für deutsche Rechtschreibung.
enum WritingLabTopic { capitalization, commas, grammar }

class WritingLabTask {
  const WritingLabTask.choice(
      this.sentence, this.options, int answer, this.hint, this.explanation)
      : correct = const {},
        answerIndex = answer,
        joins = const [],
        noCommaReason = null;

  const WritingLabTask.commas(
      this.joins, this.correct, this.hint, this.explanation,
      {this.noCommaReason})
      : sentence = '',
        options = const [],
        answerIndex = -1;

  final String sentence;
  final List<String> options;
  final int answerIndex;
  final List<String> joins;
  final Set<int> correct;
  final String hint;
  final String explanation;
  final Map<int, String>? noCommaReason;

  bool get isComma => joins.isNotEmpty;

  bool matches(Set<int> selection) => isComma
      ? selection.length == correct.length && selection.containsAll(correct)
      : selection.length == 1 && selection.contains(answerIndex);

  String feedback(Set<int> selection) {
    if (!isComma || matches(selection)) return explanation;
    for (final entry in (noCommaReason ?? <int, String>{}).entries) {
      if (selection.contains(entry.key)) return entry.value;
    }
    if (selection.any((i) => !correct.contains(i))) {
      return 'An einer markierten Stelle ist kein Beistrich nötig. $explanation';
    }
    return 'An einer Stelle fehlt noch ein Beistrich. $explanation';
  }
}

const writingLabTasks = {
  WritingLabTopic.capitalization: [
    WritingLabTask.choice(
        'Der ___ bellt.',
        ['hund', 'Hund'],
        1,
        'Achte auf den Begleiter „der“. Was bellt?',
        'Hund ist hier ein Namenwort. Der Begleiter „der“ hilft dir.'),
    WritingLabTask.choice(
        '___ gehen wir in den Park.',
        ['heute', 'Heute'],
        1,
        'Schau, wo die Lücke im Satz steht.',
        'Heute steht ganz am Satzanfang. Dort beginnt das erste Wort groß.'),
    WritingLabTask.choice(
        'Die Kinder ___ im Hof.',
        ['spielen', 'Spielen'],
        0,
        'Frag: Was tun die Kinder?',
        '„spielen“ sagt hier, was die Kinder tun. In diesem Satz schreibt man es klein.'),
    WritingLabTask.choice(
        'Der ___ Ball rollt.',
        ['Rote', 'rote'],
        1,
        'Das gesuchte Wort beschreibt, wie der Ball aussieht.',
        '„rote“ beschreibt den Ball. Es steht hier klein. „Ball“ ist das Namenwort.'),
    WritingLabTask.choice(
        'Wir kaufen einen ___.',
        ['Apfel', 'apfel'],
        0,
        'Was kaufen wir? „einen“ ist der Begleiter.',
        '„Apfel“ bezeichnet hier etwas, das wir kaufen. Das Namenwort beginnt groß.'),
    WritingLabTask.choice(
        'Beim ___ tönt es laut.',
        ['klatschen', 'Klatschen'],
        1,
        '„Beim“ kann man hier in „bei dem“ auflösen.',
        '„Klatschen“ wird hier wie ein Namenwort gebraucht: beim Klatschen.'),
    WritingLabTask.choice(
        'Mia ___ nach Hause.',
        ['Läuft', 'läuft'],
        1,
        'Frag: Was tut Mia?',
        '„läuft“ ist hier das Tunwort. Es steht mitten im Satz und bleibt klein.'),
    WritingLabTask.choice(
        'In ___ fließt die Donau.',
        ['Wien', 'wien'],
        0,
        'Gesucht ist der Name einer Stadt.',
        '„Wien“ ist ein Ortsname und beginnt mit einem großen W.'),
  ],
  WritingLabTopic.commas: [
    WritingLabTask.commas(
      ['Wir holen Äpfel', 'Birnen', 'und Nüsse.'],
      {0},
      'Suche die drei Dinge. Zwei davon verbindet „und“.',
      'Zwischen Äpfel und Birnen steht ein Beistrich. „und“ verbindet die letzten beiden Dinge.',
      noCommaReason: {
        1: 'In dieser Aufzählung steht vor „und“ kein Beistrich.'
      },
    ),
    WritingLabTask.commas(
        ['Ich ziehe eine Jacke an', 'weil es regnet.'],
        {0},
        '„weil“ beginnt hier die Begründung.',
        'Der Beistrich trennt „Ich ziehe eine Jacke an“ vom Nebensatz mit „weil“.'),
    WritingLabTask.commas(
        ['Wenn es schneit', 'bauen wir einen Schneemann.'],
        {0},
        'Der Teil mit „wenn“ steht vorn. Wo endet er?',
        'Nach „Wenn es schneit“ kommt ein Beistrich. Danach folgt, was wir tun.'),
    WritingLabTask.commas(
        ['Wir holen Brot', 'und Käse.'],
        {},
        'Verbindet „und“ hier zwei Dinge oder zwei Sätze?',
        'Hier verbindet „und“ zwei Dinge. Du brauchst keinen Beistrich.',
        noCommaReason: {
          0: 'Hier steht vor „und“ kein Beistrich. Es verbindet nur Brot und Käse.'
        }),
    WritingLabTask.commas([
      'Der Hund',
      'der dort sitzt',
      'gehört Mia.'
    ], {
      0,
      1
    }, 'Der mittlere Teil beschreibt den Hund. Finde seinen Anfang und sein Ende.',
        'Der eingeschobene Satz „der dort sitzt“ bekommt vorne und hinten einen Beistrich.'),
    WritingLabTask.commas(
        ['Ich weiß', 'dass morgen die Schule beginnt.'],
        {0},
        'Mit „dass“ beginnt hier eine neue Satzeinheit.',
        'Vor dem Nebensatz „dass morgen die Schule beginnt“ steht ein Beistrich.'),
    WritingLabTask.commas(
        ['Rot', 'Blau', 'Gelb', 'und Grün stehen zur Wahl.'],
        {0, 1},
        'Vier Farben: Welche werden durch „und“ verbunden?',
        'Die Farben stehen in einer Reihe. Zwischen Rot und Blau und zwischen Blau und Gelb steht ein Beistrich.',
        noCommaReason: {
          2: 'In dieser Farbenreihe steht vor „und“ kein Beistrich.'
        }),
    WritingLabTask.commas(
        ['Mia zeichnet', 'während Ben liest.'],
        {0},
        'Ben tut noch etwas. Der zweite Teil beginnt mit „während“.',
        'Ein Beistrich trennt Mias Satzteil vom Nebensatz mit „während“.'),
  ],
  WritingLabTopic.grammar: [
    WritingLabTask.choice(
        'Was tut der Hund? · Der kleine Hund bellt.',
        ['kleine', 'Hund', 'bellt'],
        2,
        'Suche das Wort, das sagt, was passiert.',
        '„bellt“ sagt, was der Hund tut. Es ist hier das Prädikat.'),
    WritingLabTask.choice(
        'Wie ist der Ball? · Der runde Ball rollt.',
        ['runde', 'Ball', 'rollt'],
        0,
        'Suche ein Wort, das den Ball beschreibt.',
        '„runde“ sagt, wie der Ball aussieht. Es ist ein Eigenschaftswort (Adjektiv).'),
    WritingLabTask.choice(
        'Wer rennt? · Mia rennt zum Bus.',
        ['rennt', 'Mia', 'Bus'],
        1,
        'Frag, wer etwas tut.',
        'Mia rennt. „Mia“ ist deshalb das Subjekt in diesem Satz.'),
    WritingLabTask.choice(
        'Was tut Lumo? · Lumo malt einen Stern.',
        ['Stern', 'Lumo', 'malt'],
        2,
        'Suche das Tunwort.',
        '„malt“ ist das Tunwort und hier zugleich das Prädikat.'),
    WritingLabTask.choice(
        'Wie ist die Tasse? · Die blaue Tasse steht am Fenster.',
        ['steht', 'blaue', 'Tasse'],
        1,
        'Welches Wort nennt eine Eigenschaft?',
        '„blaue“ gibt die Farbe an. Es ist hier das Adjektiv.'),
    WritingLabTask.choice(
        'Wer spielt? · Die Kinder spielen im Garten.',
        ['Die Kinder', 'spielen', 'im Garten'],
        0,
        'Wer ist mit der Frage gemeint?',
        '„Die Kinder“ ist die Antwort auf „Wer spielt?“. Zusammen bilden diese Wörter das Subjekt.'),
  ],
};
