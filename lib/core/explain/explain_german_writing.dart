import '../primary_school_word_data.dart';
import 'explain_german_kit.dart';
import 'explain_text.dart';
import 'lumo_explain_model.dart';

/// Schreiben: Buchstaben, Wörter, Sätze, Ziffern und Zahlwörter. Die
/// Strichfolgen entsprechen den Schreibvorlagen der App.
LumoTaskExplanation? explainWriting(ExplainInput t) {
  final p = t.prompt.trim();
  RegExpMatch? m;
  m = RegExp(r'^Spure den Buchstaben (\S) nach\.$').firstMatch(p);
  if (m != null) return _glyph(t, m[1]!, trace: true);
  m = RegExp(r'^Die Zahl (\d+) als Zahlwort\. Schreibe das Wort: (\S+)$')
      .firstMatch(p);
  if (m != null) return _numberWord(t, m[1]!, m[2]!);
  m = RegExp(r'^Schreibe die Zahl (\d+)\b').firstMatch(p);
  if (m != null) return _digits(t, m[1]!);
  m = RegExp(r'^Schreibe das Wort: (\S+)$').firstMatch(p);
  if (m != null) return _word(t, m[1]!);
  m = RegExp(r'^Schreibe: (.+)$').firstMatch(p);
  if (m != null) {
    final target = m[1]!.trim();
    if (target.runes.length == 1) return _glyph(t, target, trace: false);
    if (!target.contains(' ')) return _word(t, target);
    return _sentence(t, target);
  }
  return null;
}

class _Glyph {
  const _Glyph(this.start, this.strokes, this.tip);
  final String start, strokes, tip;
}

const _lower = <String, _Glyph>{
  'a': _Glyph(
      'rechts, knapp unter der Mittellinie',
      'Zieh zuerst den runden Bauch nach links herum, bis er zu ist. Setz '
          'dann rechts einen kurzen geraden Strich nach unten an.',
      'Der Bauch ist rund und ganz geschlossen. Der Strich rechts berührt '
          'ihn und endet auf der Grundlinie.'),
  'b': _Glyph(
      'ganz oben an der oberen Linie',
      'Zieh zuerst den langen geraden Strich von oben bis zur Grundlinie. '
          'Häng dann rechts unten den runden Bauch an.',
      'Der Bauch sitzt rechts vom Strich und reicht nur bis zur Mittellinie '
          'hinauf. Sitzt er links, wird es ein „d“.'),
  'c': _Glyph(
      'rechts oben, knapp unter der Mittellinie',
      'Zieh einen Bogen nach links herum und unten wieder ein Stück nach '
          'rechts. Alles in einem Zug.',
      'Der Bogen bleibt rechts offen – wie ein Mund, der nach rechts schaut. '
          'Er wird kein ganzer Kreis.'),
  'd': _Glyph(
      'rechts, knapp unter der Mittellinie',
      'Zieh zuerst den runden Bauch nach links herum. Setz dann rechts den '
          'langen Strich an: von ganz oben gerade hinunter zur Grundlinie.',
      'Der Bauch sitzt links vom langen Strich. Sitzt er rechts, wird es '
          'ein „b“.'),
  'e': _Glyph(
      'links, in der Mitte zwischen Mittellinie und Grundlinie',
      'Zieh zuerst einen kleinen Strich nach rechts. Fahr dann ohne '
          'abzusetzen nach oben, rund nach links herum und unten wieder '
          'nach rechts.',
      'Die kleine Schlaufe oben ist geschlossen. Unten rechts bleibt der '
          'Buchstabe offen.'),
  'f': _Glyph(
      'rechts oben, an der oberen Linie',
      'Zieh oben einen kleinen Bogen nach links und dann gerade hinunter '
          'bis zur Grundlinie. Setz danach den kurzen Querstrich an.',
      'Der Querstrich liegt genau auf der Mittellinie. Oben hat der '
          'Buchstabe einen kleinen Bogen wie ein Spazierstock.'),
  'g': _Glyph(
      'rechts, knapp unter der Mittellinie',
      'Zieh zuerst den runden Bauch nach links herum. Setz dann rechts den '
          'Strich an: gerade hinunter unter die Grundlinie, mit einem Haken '
          'nach links.',
      'Der Bauch sitzt zwischen Mittellinie und Grundlinie. Nur der Haken '
          'taucht darunter – wie in einen Keller.'),
  'h': _Glyph(
      'ganz oben an der oberen Linie',
      'Zieh zuerst den langen geraden Strich bis zur Grundlinie. Setz dann '
          'am Strich einen Bogen an: nach rechts hinauf zur Mittellinie und '
          'gerade hinunter.',
      'Der Bogen ist nur halb so hoch wie der lange Strich. Beide Füße '
          'stehen auf der Grundlinie.'),
  'i': _Glyph(
      'an der Mittellinie',
      'Zieh einen kurzen geraden Strich von der Mittellinie bis zur '
          'Grundlinie. Setz zum Schluss den Punkt darüber.',
      'Der Punkt schwebt knapp über dem Strich und berührt ihn nicht. Er '
          'ist nur ein kleiner Tupfer.'),
  'j': _Glyph(
      'an der Mittellinie',
      'Zieh den Strich gerade hinunter, bis unter die Grundlinie, und mach '
          'unten einen Haken nach links. Setz zum Schluss den Punkt darüber.',
      'Der Haken geht nach links und liegt unter der Grundlinie. Der Punkt '
          'sitzt genau über dem Strich.'),
  'k': _Glyph(
      'ganz oben an der oberen Linie',
      'Zieh zuerst den langen geraden Strich. Dann kommt ein schräger '
          'Strich von rechts zum langen Strich, zuletzt einer von dort nach '
          'rechts unten.',
      'Die zwei schrägen Striche treffen sich am langen Strich. Sie sind '
          'viel kürzer als er.'),
  'l': _Glyph(
      'ganz oben an der oberen Linie',
      'Zieh einen langen geraden Strich von oben bis zur Grundlinie. Mehr '
          'braucht dieser Buchstabe nicht.',
      'Der Strich steht gerade wie ein Mast. Er ist so hoch wie ein großer '
          'Buchstabe.'),
  'm': _Glyph(
      'an der Mittellinie',
      'Zieh zuerst einen kurzen Strich hinunter zur Grundlinie. Setz dann '
          'zwei Bögen an: Jeder geht oben herum und gerade hinunter.',
      'Der Buchstabe hat zwei Bögen und drei Füße. Alle drei stehen auf der '
          'Grundlinie.'),
  'n': _Glyph(
      'an der Mittellinie',
      'Zieh zuerst einen kurzen Strich hinunter zur Grundlinie. Setz dann '
          'einen Bogen an: oben herum und gerade hinunter.',
      'Der Buchstabe hat nur einen Bogen und zwei Füße. Mit zwei Bögen wäre '
          'es ein „m“.'),
  'o': _Glyph(
      'oben an der Mittellinie',
      'Zieh einen runden Kreis nach links herum, bis du wieder am Anfang '
          'ankommst. Alles in einem Zug.',
      'Der Kreis ist rund wie ein Ball und ganz geschlossen. Er füllt den '
          'Platz zwischen Mittellinie und Grundlinie.'),
  'p': _Glyph(
      'an der Mittellinie',
      'Zieh zuerst den Strich gerade hinunter, bis unter die Grundlinie. '
          'Setz dann oben rechts den runden Bauch an.',
      'Der Bauch sitzt rechts und steht auf der Grundlinie. Nur der Strich '
          'taucht darunter.'),
  'q': _Glyph(
      'rechts, knapp unter der Mittellinie',
      'Zieh zuerst den runden Bauch nach links herum. Setz dann rechts '
          'einen geraden Strich an, der unter die Grundlinie reicht.',
      'Der Bauch sitzt links vom Strich. Der Strich bleibt gerade und hat '
          'keinen Haken nach links.'),
  'r': _Glyph(
      'an der Mittellinie',
      'Zieh zuerst einen kurzen Strich hinunter zur Grundlinie. Setz dann '
          'oben einen kleinen Bogen nach rechts an.',
      'Der Bogen ist nur ein kleiner Ast oben rechts. Geht er wieder '
          'hinunter, wird es ein „n“.'),
  's': _Glyph(
      'rechts oben, knapp unter der Mittellinie',
      'Zieh eine kleine Schlange: oben ein Bogen nach links, in der Mitte '
          'hinüber und unten ein Bogen nach rechts zurück.',
      'Die Schlange hat zwei Bögen: Der obere ist nach rechts offen, der '
          'untere nach links. Schreib sie in einem Zug.'),
  't': _Glyph(
      'ein Stück über der Mittellinie',
      'Zieh zuerst den Strich gerade hinunter und mach unten einen kleinen '
          'Haken nach rechts. Setz dann den Querstrich an.',
      'Der Querstrich liegt genau auf der Mittellinie. Der lange Strich '
          'ragt ein Stück darüber hinaus.'),
  'u': _Glyph(
      'links an der Mittellinie',
      'Zieh hinunter, unten rund herum und rechts wieder hinauf zur '
          'Mittellinie. Setz dann rechts einen kurzen Strich gerade hinunter.',
      'Oben bleibt der Buchstabe offen wie eine Schüssel. Unten ist er '
          'rund, nicht spitz – sonst wird es ein „v“.'),
  'v': _Glyph(
      'links an der Mittellinie',
      'Zieh schräg hinunter zur Grundlinie und von dort schräg wieder '
          'hinauf. Alles in einem Zug.',
      'Unten ist eine Spitze. Beide Striche sind gleich lang und enden oben '
          'an der Mittellinie.'),
  'w': _Glyph(
      'links an der Mittellinie',
      'Zieh im Zickzack: schräg hinunter, hinauf, noch einmal hinunter und '
          'wieder hinauf. Alles in einem Zug.',
      'Unten stehen zwei Spitzen auf der Grundlinie – wie zwei „v“ '
          'nebeneinander.'),
  'x': _Glyph(
      'links an der Mittellinie',
      'Zieh einen schrägen Strich von links oben nach rechts unten. Zieh '
          'dann den zweiten von rechts oben nach links unten.',
      'Die zwei Striche kreuzen sich genau in der Mitte. Beide sind gleich '
          'lang.'),
  'y': _Glyph(
      'links an der Mittellinie',
      'Zieh zuerst einen kurzen schrägen Strich nach rechts unten zur '
          'Grundlinie. Zieh dann den langen schrägen Strich von rechts oben '
          'bis unter die Grundlinie.',
      'Die zwei Striche treffen sich auf der Grundlinie. Nur der lange '
          'Strich taucht darunter.'),
  'z': _Glyph(
      'links an der Mittellinie',
      'Zieh einen Strich nach rechts, dann schräg hinunter nach links und '
          'unten wieder nach rechts. Alles in einem Zug.',
      'Oben und unten liegen zwei gerade Striche: einer auf der '
          'Mittellinie, einer auf der Grundlinie.'),
  'ß': _Glyph(
      'unten auf der Grundlinie',
      'Zieh gerade hinauf bis zur oberen Linie, oben rund nach rechts und '
          'dann in zwei Bäuchen wieder hinunter. Alles in einem Zug.',
      'Rechts sitzen zwei Bäuche übereinander. Links steht der lange gerade '
          'Strich.'),
};

const _upper = <String, _Glyph>{
  'A': _Glyph(
      'links unten auf der Grundlinie',
      'Zieh schräg hinauf zur Spitze. Zieh dann von der Spitze schräg '
          'hinunter nach rechts. Zuletzt kommt der Querstrich.',
      'Die Spitze ist oben in der Mitte. Der Querstrich verbindet die '
          'beiden Beine.'),
  'B': _Glyph(
      'links oben',
      'Zieh zuerst den geraden Strich hinunter. Dann kommt der obere Bogen '
          'bis zur Mitte, zuletzt der untere Bogen bis zur Grundlinie.',
      'Rechts sitzen zwei Bäuche übereinander. Beide berühren den geraden '
          'Strich.'),
  'C': _Glyph(
      'rechts oben',
      'Zieh einen großen Bogen nach links herum und unten wieder ein Stück '
          'nach rechts. Alles in einem Zug.',
      'Der Bogen bleibt rechts offen. Er reicht von der oberen Linie bis '
          'zur Grundlinie.'),
  'D': _Glyph(
      'links oben',
      'Zieh zuerst den geraden Strich hinunter. Zieh dann von oben einen '
          'großen Bogen nach rechts bis unten zum Strich.',
      'Es gibt nur einen großen Bauch. Er ist oben und unten am Strich '
          'geschlossen.'),
  'E': _Glyph(
      'links oben',
      'Zieh zuerst den geraden Strich hinunter. Dann kommen drei '
          'Querstriche nach rechts: oben, in der Mitte und unten.',
      'Der mittlere Querstrich ist ein bisschen kürzer als die anderen '
          'zwei.'),
  'F': _Glyph(
      'links oben',
      'Zieh zuerst den geraden Strich hinunter. Dann kommen zwei '
          'Querstriche nach rechts: oben und in der Mitte.',
      'Unten gibt es keinen Querstrich – sonst wäre es ein „E“.'),
  'G': _Glyph(
      'rechts oben',
      'Zieh einen großen Bogen nach links herum wie beim „C“. Fahr dann '
          'rechts hinauf bis zur Mitte und mach einen kurzen Strich nach '
          'innen.',
      'Der kurze Strich in der Mitte zeigt nach links. Ohne ihn wäre es ein '
          '„C“.'),
  'H': _Glyph(
      'links oben',
      'Zieh zuerst links einen geraden Strich hinunter, dann rechts einen '
          'zweiten. Zuletzt verbindet ein Querstrich beide in der Mitte.',
      'Die zwei langen Striche stehen gerade und sind gleich hoch.'),
  'I': _Glyph(
      'oben in der Mitte',
      'Zieh zuerst den geraden Strich hinunter. Setz dann oben und unten je '
          'einen kurzen Querstrich an.',
      'Der lange Strich steht gerade. Die kleinen Querstriche oben und '
          'unten sind gleich lang.'),
  'J': _Glyph(
      'rechts oben',
      'Zieh gerade hinunter und mach unten einen Bogen nach links. Alles in '
          'einem Zug.',
      'Der Bogen unten geht nach links und steht auf der Grundlinie.'),
  'K': _Glyph(
      'links oben',
      'Zieh zuerst den geraden Strich hinunter. Dann kommt ein schräger '
          'Strich von rechts oben zur Mitte, zuletzt einer von der Mitte '
          'nach rechts unten.',
      'Die zwei schrägen Striche treffen sich in der Mitte am geraden '
          'Strich.'),
  'L': _Glyph(
      'links oben',
      'Zieh gerade hinunter bis zur Grundlinie und dann nach rechts. Alles '
          'in einem Zug.',
      'Unten ist eine Ecke, kein Bogen. Der untere Strich liegt auf der '
          'Grundlinie.'),
  'M': _Glyph(
      'links unten auf der Grundlinie',
      'Zieh gerade hinauf, schräg hinunter zur Mitte, schräg wieder hinauf '
          'und rechts gerade hinunter.',
      'Oben sind zwei Spitzen. Die beiden Außenstriche stehen gerade.'),
  'N': _Glyph(
      'links unten auf der Grundlinie',
      'Zieh gerade hinauf, dann schräg hinunter nach rechts unten und '
          'zuletzt rechts gerade hinauf.',
      'Der schräge Strich läuft von links oben nach rechts unten.'),
  'O': _Glyph(
      'oben in der Mitte',
      'Zieh einen großen runden Kreis nach links herum, bis du wieder oben '
          'ankommst. Alles in einem Zug.',
      'Der Kreis ist ganz geschlossen und reicht von der oberen Linie bis '
          'zur Grundlinie.'),
  'P': _Glyph(
      'links oben',
      'Zieh zuerst den geraden Strich hinunter. Setz dann oben einen Bogen '
          'an, der in der Mitte zum Strich zurückkommt.',
      'Nur oben gibt es einen Bauch. Unten bleibt der Strich allein.'),
  'Q': _Glyph(
      'oben in der Mitte',
      'Zieh zuerst einen großen Kreis wie beim „O“. Setz dann rechts unten '
          'einen kurzen schrägen Strich an.',
      'Erst der kleine schräge Strich rechts unten macht aus dem Kreis '
          'diesen Buchstaben.'),
  'R': _Glyph(
      'links oben',
      'Zieh zuerst den geraden Strich hinunter. Dann kommt oben ein Bogen '
          'bis zur Mitte, zuletzt ein schräges Bein nach rechts unten.',
      'Das schräge Bein beginnt in der Mitte und endet rechts unten auf der '
          'Grundlinie.'),
  'S': _Glyph(
      'rechts oben',
      'Zieh eine Schlange: oben ein Bogen nach links, in der Mitte hinüber '
          'und unten ein Bogen nach rechts zurück. Alles in einem Zug.',
      'Die Schlange hat zwei Bögen. Der obere ist nach rechts offen, der '
          'untere nach links.'),
  'T': _Glyph(
      'links oben',
      'Zieh zuerst den Querstrich oben von links nach rechts. Zieh dann von '
          'seiner Mitte gerade hinunter bis zur Grundlinie.',
      'Der lange Strich hängt genau in der Mitte des Querstrichs.'),
  'U': _Glyph(
      'links oben',
      'Zieh gerade hinunter, unten rund herum und rechts wieder hinauf. '
          'Alles in einem Zug.',
      'Unten ist der Buchstabe rund, oben bleibt er offen. Beide Seiten '
          'sind gleich hoch.'),
  'V': _Glyph(
      'links oben',
      'Zieh schräg hinunter zur Spitze auf der Grundlinie und von dort '
          'schräg wieder hinauf.',
      'Unten in der Mitte ist eine Spitze. Beide Striche sind gleich lang.'),
  'W': _Glyph(
      'links oben',
      'Zieh im Zickzack: schräg hinunter, hinauf, noch einmal hinunter und '
          'wieder hinauf. Alles in einem Zug.',
      'Unten stehen zwei Spitzen auf der Grundlinie.'),
  'X': _Glyph(
      'links oben',
      'Zieh einen schrägen Strich von links oben nach rechts unten. Zieh '
          'dann den zweiten von rechts oben nach links unten.',
      'Die zwei Striche kreuzen sich genau in der Mitte.'),
  'Y': _Glyph(
      'links oben',
      'Zieh zuerst einen schrägen Strich von links oben zur Mitte. Zieh '
          'dann von rechts oben schräg zur Mitte und gerade hinunter.',
      'Die zwei schrägen Striche treffen sich in der Mitte. Von dort geht '
          'ein gerader Strich zur Grundlinie.'),
  'Z': _Glyph(
      'links oben',
      'Zieh einen Strich nach rechts, dann schräg hinunter nach links unten '
          'und unten wieder nach rechts. Alles in einem Zug.',
      'Oben und unten liegen zwei gerade Striche. Der schräge Strich '
          'verbindet sie.'),
};

const _umlautBase = {'ä': 'a', 'ö': 'o', 'ü': 'u', 'Ä': 'A', 'Ö': 'O', 'Ü': 'U'};
const _ascenders = 'bdfhkltß';
const _descenders = 'gjpqy';

bool _isUpper(String ch) => ch != ch.toLowerCase() && ch == ch.toUpperCase();

LumoTaskExplanation _glyph(ExplainInput t, String letter, {required bool trace}) {
  final base = _umlautBase[letter] ?? letter;
  final umlaut = base != letter;
  final upper = _isUpper(letter);
  final data = (upper ? _upper : _lower)[base] ??
      const _Glyph(
          'oben links',
          'Fahr die Vorlage langsam mit dem Finger nach und merk dir, wo ein '
              'Strich beginnt und wo er endet.',
          'Schreib langsam und setz den Stift nur dort ab, wo auch die '
              'Vorlage absetzt.');
  final kind = upper ? 'großen Buchstaben' : 'kleinen Buchstaben';
  final String size, sizeCheck;
  if (upper) {
    size = 'Er ist groß: Er reicht von der oberen Linie bis zur Grundlinie.';
    sizeCheck = 'Reicht er von der oberen Linie bis zur Grundlinie?';
  } else if (_descenders.contains(base)) {
    size = 'Ein Teil taucht unter die Grundlinie. Das ist die Linie, auf '
        'der die Buchstaben stehen.';
    sizeCheck = 'Taucht der untere Teil unter die Grundlinie?';
  } else if (_ascenders.contains(base)) {
    size = 'Er ist ein langer Buchstabe: Er ragt über die Mittellinie '
        'hinauf.';
    sizeCheck = 'Ragt er über die Mittellinie hinauf?';
  } else {
    size = 'Er ist klein: Er passt genau zwischen Mittellinie und '
        'Grundlinie.';
    sizeCheck = 'Passt er genau zwischen Mittellinie und Grundlinie?';
  }
  final swing = t.unit.startsWith('Schwung');
  final goal = trace
      ? 'Du spurst den $kind „$letter“ nach: langsam und in der richtigen '
          'Reihenfolge der Striche.'
      : swing
          ? 'Du übst den Schwung beim $kind „$letter“: rund, locker und '
              'ohne zu zittern.'
          : 'Du schreibst den $kind „$letter“ sauber zwischen die Linien.';
  final dots = umlaut
      ? ' Setz zum Schluss zwei Punkte nebeneinander darüber.'
      : '';
  final tip = umlaut
      ? 'Die zwei Punkte sitzen nebeneinander knapp über dem Buchstaben. '
          'Ohne sie wäre es nur ein „$base“. ${data.tip}'
      : data.tip;
  return Gk.build(
    t,
    way: 'Ansetzen, Strichfolge, Größe',
    goal: goal,
    s1: 'Schau dir den $kind „$letter“ genau an. $size Setz den Stift hier '
        'an: ${data.start}.',
    s2: [
      'Jetzt die Striche für „$letter“. ${data.strokes}$dots',
      '${data.strokes}$dots',
    ],
    s3: [
      'Darauf kommt es bei „$letter“ an: $tip',
      tip,
      data.tip,
    ],
    check: 'Vergleiche deinen Buchstaben „$letter“ mit der Vorlage: '
        '$sizeCheck Stimmt die Reihenfolge der Striche? Tippe erst dann auf '
        '„Fertig“.',
    anchors: [
      trace ? 'Buchstaben $letter nachspuren' : 'Buchstabe $letter',
      'Start: ${data.start}',
    ],
    model: WordModel(
      letter,
      marks: [WordMark(0, letter.length, upper ? WordRole.capital : WordRole.sound)],
      caption: 'Start: ${Ex.label(data.start, 40)}',
    ),
  );
}

// ─── Wörter ────────────────────────────────────────────────────────────

class _Spot {
  const _Spot(this.start, this.end, this.note);
  final int start, end;
  final String note;
}

List<_Spot> _spots(String word) {
  final w = word.toLowerCase();
  final out = <_Spot>[];
  final used = List<bool>.filled(w.length, false);
  void add(int at, int len, String note) {
    for (var i = at; i < at + len; i++) {
      if (used[i]) return;
    }
    for (var i = at; i < at + len; i++) {
      used[i] = true;
    }
    out.add(_Spot(at, at + len, note));
  }

  void each(String part, String note, {bool startOnly = false}) {
    var from = 0;
    while (true) {
      final at = w.indexOf(part, from);
      if (at < 0) break;
      if (!startOnly || at == 0) add(at, part.length, note);
      from = at + 1;
    }
  }

  each('sch', '„sch“ sind drei Buchstaben für einen Laut');
  each('ck', '„ck“ steht nach einem kurzen Selbstlaut');
  each('tz', '„tz“ steht nach einem kurzen Selbstlaut');
  each('qu', 'nach „q“ kommt immer ein „u“');
  each('st', 'am Anfang sprichst du „scht“, schreibst aber „st“',
      startOnly: true);
  each('sp', 'am Anfang sprichst du „schp“, schreibst aber „sp“',
      startOnly: true);
  each('ie', 'das lange i schreibst du „ie“');
  each('äu', '„äu“ klingt wie „eu“');
  each('eu', '„eu“ klingt wie „oi“');
  each('ei', '„ei“ klingt wie „ai“');
  each('ch', '„ch“ sind zwei Buchstaben für einen Laut');
  each('ß', 'scharfes „ß“ nach einem langen Selbstlaut');
  each('rh', 'hier steht ein stummes „h“ nach dem „r“');
  each('th', 'hier steht ein stummes „h“ nach dem „t“');
  each('ph', '„ph“ klingt wie „f“');
  for (var i = 0; i + 1 < w.length; i++) {
    if (w[i] == w[i + 1] && !used[i] && !used[i + 1]) {
      add(
          i,
          2,
          Gk.isVowel(w[i])
              ? 'doppeltes „${w[i]}${w[i]}“ für den langen Selbstlaut'
              : 'doppeltes „${w[i]}${w[i]}“ nach einem kurzen Selbstlaut');
    }
  }
  for (var i = 1; i + 1 < w.length; i++) {
    if (w[i] == 'h' &&
        !used[i] &&
        Gk.isVowel(w[i - 1]) &&
        'lmnr'.contains(w[i + 1])) {
      add(i, 1, 'ein stummes „h“ macht den Selbstlaut lang');
    }
  }
  for (var i = 0; i < w.length; i++) {
    if ('äöü'.contains(w[i]) && !used[i]) {
      add(i, 1, '„${w[i]}“ bekommt zwei Punkte');
    }
  }
  for (var i = 0; i < w.length; i++) {
    if (used[i]) continue;
    if (w[i] == 'x') add(i, 1, 'du hörst „ks“, schreibst aber „x“');
    if (w[i] == 'y') {
      add(i, 1, 'du schreibst „y“, auch wenn du „ü“ oder „i“ hörst');
    }
    if (w[i] == 'v') add(i, 1, 'du hörst „f“ oder „w“, schreibst aber „v“');
  }
  if (w.length > 2 && 'dgb'.contains(w[w.length - 1]) && !used[w.length - 1]) {
    final hard = {'d': 't', 'g': 'k', 'b': 'p'}[w[w.length - 1]]!;
    add(w.length - 1, 1,
        'am Ende hörst du „$hard“, schreibst aber „${w[w.length - 1]}“');
  }
  out.sort((a, b) => a.start.compareTo(b.start));
  return out;
}

String _heights(String word) {
  final low = word.toLowerCase();
  final up = <String>{}, down = <String>{};
  for (var i = 1; i < low.length; i++) {
    if (_ascenders.contains(low[i])) up.add(low[i]);
    if (_descenders.contains(low[i])) down.add(low[i]);
  }
  final a = Ex.und(up.map(Ex.q).toList());
  final d = Ex.und(down.map(Ex.q).toList());
  if (up.isNotEmpty && down.isNotEmpty) {
    return 'Nach oben ${up.length == 1 ? 'ragt' : 'ragen'} $a, unter die '
        'Grundlinie ${down.length == 1 ? 'taucht' : 'tauchen'} $d.';
  }
  if (up.isNotEmpty) {
    return 'Nach oben ${up.length == 1 ? 'ragt' : 'ragen'} $a. Kein '
        'Buchstabe taucht unter die Grundlinie.';
  }
  if (down.isNotEmpty) {
    return 'Unter die Grundlinie ${down.length == 1 ? 'taucht' : 'tauchen'} '
        '$d. Die anderen kleinen Buchstaben bleiben zwischen den Linien.';
  }
  return 'Alle kleinen Buchstaben sind gleich hoch: Sie bleiben zwischen '
      'Mittellinie und Grundlinie.';
}

LumoTaskExplanation _word(ExplainInput t, String word) {
  final n = word.runes.length;
  final capital = _isUpper(word[0]);
  final spots = _spots(word);
  final known = PrimarySchoolWordData.syllablesFor(word);
  final syllables =
      known != null && known.join().toLowerCase() == word.toLowerCase()
          ? known
          : null;
  final groups = Gk.vowelGroups(word);
  final String s2;
  if (syllables != null && syllables.length > 1) {
    s2 = 'Sprich „$word“ in Silben und schreib Silbe für Silbe: '
        '${syllables.join(' – ')}. In jeder Silbe steckt ein Selbstlaut.';
  } else if ((syllables != null && syllables.length == 1) || groups <= 1) {
    s2 = 'Das Wort „$word“ hat nur eine Silbe. Sprich es ganz langsam, '
        'Laut für Laut, und schreib zu jedem Laut den Buchstaben.';
  } else {
    s2 = 'Klatsch „$word“ in Silben und schreib Silbe für Silbe. In jeder '
        'Silbe steckt ein Selbstlaut. Sprich leise mit.';
  }
  final notes = spots.take(2).map((s) {
    final part = word.substring(s.start, s.end);
    return s.note.startsWith('„') || s.note.startsWith('doppeltes')
        ? s.note
        : '„$part“: ${s.note}';
  }).toList();
  final s3 = notes.isEmpty
      ? 'Achte bei „$word“ auf die Höhe der Buchstaben. ${_heights(word)}'
      : 'Schwierige ${notes.length == 1 ? 'Stelle' : 'Stellen'} in „$word“: '
          '${notes.join('; ')}. Schau genau hin, bevor du schreibst.';
  final start = capital
      ? 'Es beginnt mit einem großen „${word[0]}“, weil es ein Namenwort '
          'ist.'
      : 'Es beginnt mit einem kleinen „${word[0]}“.';
  return Gk.build(
    t,
    way: 'Lesen, in Silben sprechen, schreiben',
    goal: 'Du schreibst das Wort „$word“ sauber und ohne Fehler ab.',
    s1: 'Lies „$word“ zuerst genau. $start Zähl die Buchstaben: Es sind '
        '$n.',
    s2: s2,
    s3: s3,
    check: 'Vergleiche dein Wort Buchstabe für Buchstabe mit „$word“: Sind '
        'es $n Buchstaben? Ist der Anfang '
        '${capital ? 'groß' : 'klein'}? ${notes.isEmpty ? 'Stehen alle '
            'Buchstaben auf der Grundlinie?' : 'Stimmt die schwierige '
            'Stelle?'}',
    anchors: [
      word,
      if (syllables != null && syllables.length > 1) syllables.join(' – '),
      '$n Buchstaben',
    ],
    model: WordModel(
      word,
      marks: [
        if (capital) const WordMark(0, 1, WordRole.capital),
        for (final s in spots.take(2))
          if (!(capital && s.start == 0))
            WordMark(s.start, s.end, WordRole.sound),
      ],
      caption: '$n Buchstaben',
    ),
  );
}

// ─── Zahlwörter ────────────────────────────────────────────────────────

const _numberParts = <String, List<String>>{
  'dreizehn': ['drei', 'zehn'],
  'vierzehn': ['vier', 'zehn'],
  'fünfzehn': ['fünf', 'zehn'],
  'sechzehn': ['sech', 'zehn'],
  'siebzehn': ['sieb', 'zehn'],
  'achtzehn': ['acht', 'zehn'],
  'neunzehn': ['neun', 'zehn'],
  'zwanzig': ['zwan', 'zig'],
  'dreißig': ['drei', 'ßig'],
  'vierzig': ['vier', 'zig'],
  'fünfzig': ['fünf', 'zig'],
  'sechzig': ['sech', 'zig'],
  'siebzig': ['sieb', 'zig'],
  'achtzig': ['acht', 'zig'],
  'neunzig': ['neun', 'zig'],
  'zweihundert': ['zwei', 'hundert'],
  'fünfhundert': ['fünf', 'hundert'],
};

const _numberTip = <String, String>{
  'elf': 'Das Wort ist kurz: nur drei Buchstaben. Am Ende steht ein „f“, '
      'kein „v“.',
  'zwölf': 'In der Mitte steht „ö“ mit zwei Punkten. Am Ende steht ein „f“.',
  'sechzehn': 'Achtung: „sechs“ verliert hier sein „s“. Es heißt „sech“ + '
      '„zehn“.',
  'siebzehn': 'Achtung: „sieben“ wird hier kurz. Es heißt „sieb“ + „zehn“, '
      'ohne „en“.',
  'sechzig': 'Achtung: „sechs“ verliert hier sein „s“. Es heißt „sech“ + '
      '„zig“.',
  'siebzig': 'Achtung: „sieben“ wird hier kurz. Es heißt „sieb“ + „zig“, '
      'ohne „en“.',
  'dreißig': 'Achtung: Nur hier steht „ßig“ mit scharfem „ß“. Alle anderen '
      'Zehner enden auf „zig“.',
  'zwanzig': 'Achtung: Es heißt „zwan“ und nicht „zwei“. Am Ende steht „g“, '
      'auch wenn du „ch“ hörst.',
  'hundert': 'Am Ende steht „t“. In der Mitte hörst du „d“ – und schreibst '
      'es auch so.',
  'tausend': 'Am Anfang steht „au“. Am Ende schreibst du „d“, auch wenn du '
      '„t“ hörst.',
};

LumoTaskExplanation _numberWord(ExplainInput t, String number, String word) {
  final n = word.runes.length;
  var parts = _numberParts[word];
  if (parts == null) {
    final m = RegExp(r'^(ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun)und'
            r'(\w+[zß]ig)$', unicode: true)
        .firstMatch(word);
    if (m != null) parts = [m[1]!, 'und', m[2]!];
  }
  final joined = parts?.map(Ex.q).join(' + ');
  final String s2;
  if (parts != null && parts.length == 3) {
    s2 = 'Das Zahlwort hat drei Teile: $joined. Du sprichst zuerst die '
        'Einer, dann „und“, dann die Zehner – genau so schreibst du es.';
  } else if (parts != null) {
    s2 = 'Das Zahlwort hat zwei Teile: $joined. Schreib zuerst den ersten '
        'Teil und häng den zweiten ohne Lücke an.';
  } else {
    s2 = 'Sprich „$word“ ganz langsam und schreib zu jedem Laut den '
        'Buchstaben. Das Wort hat $n Buchstaben.';
  }
  final spots = _spots(word);
  String tipFor(String w) =>
      _numberTip[w] ??
      (w.endsWith('zig')
          ? 'Am Ende steht „zig“ mit „g“, auch wenn du „ch“ hörst.'
          : w.endsWith('zehn')
              ? 'In „zehn“ steht ein stummes „h“ nach dem „e“. Du hörst es '
                  'nicht, schreibst es aber.'
              : w.endsWith('hundert')
                  ? 'Am Ende von „hundert“ steht „t“. In der Mitte hörst du '
                      '„d“ – und schreibst es auch so.'
                  : spots.isNotEmpty
                      ? 'Schwierige Stelle: ${spots.first.note}.'
                      : 'Achte auf jeden Buchstaben: $n sind es.');
  final String tip;
  if (parts != null && parts.length == 3) {
    tip = parts[0] == 'sechs' && parts[2] == 'sechzig'
        ? 'Zwischen den drei Teilen ist keine Lücke. Vorne steht „sechs“ mit '
            '„s“ am Ende, hinten „sechzig“ ohne dieses „s“.'
        : parts[0] == 'sieben' && parts[2] == 'siebzig'
            ? 'Zwischen den drei Teilen ist keine Lücke. Vorne steht '
                '„sieben“ ganz, hinten „siebzig“ ohne „en“.'
            : 'Zwischen den drei Teilen ist keine Lücke. '
                '${tipFor(parts[2])}';
  } else {
    tip = tipFor(word);
  }
  return Gk.build(
    t,
    way: 'Zahlwort in Teile zerlegen',
    goal: 'Du schreibst die Zahl $number als Zahlwort: „$word“.',
    s1: 'Lies das Zahlwort für $number genau: „$word“. Zahlwörter schreibst '
        'du klein und in einem Wort, ohne Lücke.',
    s2: s2,
    s3: tip,
    check: 'Vergleiche dein Zahlwort mit „$word“: klein geschrieben, ein '
        'Wort, $n Buchstaben? Lies es laut – hörst du die Zahl $number?',
    anchors: ['Zahl $number', word, if (joined != null) parts!.join(' + ')],
    model: parts != null
        ? SequenceModel(parts, connector: '+')
        : WordModel(word, caption: '$n Buchstaben'),
  );
}

// ─── Ziffern ───────────────────────────────────────────────────────────

const _digit = <String, _Glyph>{
  '0': _Glyph(
      'oben in der Mitte',
      'Zieh einen hohen, schmalen Kreis nach links herum, bis du wieder '
          'oben ankommst.',
      'Der Kreis ist ganz geschlossen. Er ist eher schmal als breit – wie '
          'ein Ei, das steht.'),
  '1': _Glyph(
      'links, ein Stück unter der oberen Linie',
      'Zieh einen kurzen schrägen Strich nach rechts oben. Zieh dann von '
          'dort gerade hinunter bis zur Grundlinie.',
      'Der kurze Strich ist das Fähnchen. Der lange Strich steht ganz '
          'gerade.'),
  '2': _Glyph(
      'links oben',
      'Zieh oben einen Bogen nach rechts herum, dann schräg hinunter nach '
          'links unten und zuletzt gerade nach rechts.',
      'Oben ist die Ziffer rund. Unten liegt ein gerader Strich auf der '
          'Grundlinie.'),
  '3': _Glyph(
      'links oben',
      'Zieh zwei Bögen nach rechts: zuerst den oberen bis zur Mitte, dann '
          'den unteren bis zur Grundlinie.',
      'Die zwei Bögen treffen sich in der Mitte. Links bleibt die Ziffer '
          'offen.'),
  '4': _Glyph(
      'oben, ein Stück links von der Mitte',
      'Zieh schräg hinunter nach links und dann gerade nach rechts. Setz '
          'neu an und zieh rechts einen geraden Strich von oben bis unten.',
      'Der lange Strich kreuzt den Querstrich. Die Ziffer hat Ecken und '
          'keine Bögen.'),
  '5': _Glyph(
      'rechts oben',
      'Zieh oben nach links, dann ein Stück gerade hinunter und zuletzt '
          'einen runden Bauch nach rechts herum. Alles in einem Zug.',
      'Oben liegt ein gerades Dach, unten sitzt ein runder Bauch. Der Bauch '
          'bleibt links offen.'),
  '6': _Glyph(
      'rechts oben',
      'Zieh einen großen Bogen nach links hinunter und mach unten eine '
          'kleine Schlaufe, die sich schließt.',
      'Die Schlaufe sitzt unten und ist geschlossen. Oben bleibt die Ziffer '
          'offen.'),
  '7': _Glyph(
      'links oben',
      'Zieh oben gerade nach rechts und dann schräg hinunter nach links '
          'unten.',
      'Oben liegt ein gerader Strich. Der schräge Strich endet unten auf '
          'der Grundlinie.'),
  '8': _Glyph(
      'oben in der Mitte',
      'Zieh eine Schlange wie beim „S“ hinunter und fahr dann im Bogen '
          'wieder hinauf bis zum Anfang.',
      'Zwei geschlossene Kreise sitzen übereinander. In der Mitte kreuzt '
          'sich die Linie.'),
  '9': _Glyph(
      'rechts, in der oberen Hälfte',
      'Zieh zuerst oben einen Kreis nach links herum. Fahr dann rechts '
          'hinunter und mach unten einen Bogen nach links.',
      'Der Kreis sitzt oben und ist geschlossen. Der Stiel geht rechts '
          'hinunter.'),
};

LumoTaskExplanation _digits(ExplainInput t, String number) {
  if (number.length == 1) {
    final d = _digit[number]!;
    return Gk.build(
      t,
      way: 'Ansetzen, Strichfolge, Form',
      goal: 'Du schreibst die Zahl $number schön und langsam – so groß wie '
          'einen großen Buchstaben.',
      s1: 'Schau dir die $number genau an. Sie reicht von der oberen Linie '
          'bis zur Grundlinie. Setz den Stift hier an: ${d.start}.',
      s2: 'Jetzt die Striche für die $number. ${d.strokes}',
      s3: 'Darauf kommt es bei der $number an: ${d.tip}',
      check: 'Vergleiche deine $number mit der Vorlage: Steht sie auf der '
          'Grundlinie? Hast du langsam geschrieben, ohne zu zittern? Tippe '
          'erst dann auf „Fertig“.',
      anchors: ['Zahl $number', 'schön und langsam', 'Start: ${d.start}'],
      model: WordModel(
        number,
        marks: const [WordMark(0, 1, WordRole.sound)],
        caption: 'Start: ${Ex.label(d.start, 40)}',
      ),
    );
  }
  final digits = number.split('');
  final first = digits.first, last = digits.last;
  final hard = last == '1' || last == '0' ? first : last;
  final value = int.tryParse(number) ?? 0;
  final spoken = value >= 13 && value <= 19
      ? ' Beim Sprechen hörst du zuerst die $last. Schreib trotzdem zuerst '
          'links die $first.'
      : '';
  final names = digits.length == 2
      ? 'links die $first für die Zehner, rechts die $last für die Einer'
      : 'eine Ziffer nach der anderen, von links nach rechts';
  return Gk.build(
    t,
    way: 'Ziffer für Ziffer, von links nach rechts',
    goal: 'Du schreibst die Zahl $number schön und langsam. Sie hat '
        '${digits.length} Ziffern.',
    s1: 'Schau dir die $number genau an. Du schreibst $names.$spoken',
    s2: 'Jetzt die Striche für die $hard. Setz ${_digit[hard]!.start} an. '
        '${_digit[hard]!.strokes}',
    s3: 'Beide Ziffern der $number sind gleich hoch und stehen auf der '
        'Grundlinie. Sie stehen nah beisammen, berühren sich aber nicht. '
        '${_digit[hard]!.tip}',
    check: first == last
        ? 'Vergleiche deine $number mit der Vorlage: Stehen zwei gleiche '
            'Ziffern nebeneinander? Sind beide gleich hoch? Tippe erst dann '
            'auf „Fertig“.'
        : 'Vergleiche deine $number mit der Vorlage: Steht links die '
            '$first und rechts die $last? Sind beide Ziffern gleich hoch? '
            'Tippe erst dann auf „Fertig“.',
    anchors: ['Zahl $number', 'schön und langsam', '$first und $last'],
    model: SequenceModel(digits, connector: ''),
  );
}

// ─── Sätze ─────────────────────────────────────────────────────────────

LumoTaskExplanation _sentence(ExplainInput t, String sentence) {
  final words = Gk.words(sentence);
  final n = words.length;
  final first = words.isEmpty ? '' : words.first;
  final bare = sentence.replaceAll(RegExp('[“"]'), '').trim();
  final endChar = bare.isEmpty ? '.' : bare[bare.length - 1];
  final end = switch (endChar) {
    '?' => 'ein Fragezeichen',
    '!' => 'ein Rufzeichen',
    _ => 'ein Punkt',
  };
  final speech = sentence.contains('„');
  final speechFirst = sentence.startsWith('„');
  final commas = ','.allMatches(sentence).length;
  // Namenwörter mitten im Satz (nicht am Satz- oder Redeanfang).
  final nouns = <String>[];
  final raw = sentence.split(' ');
  for (var i = 1; i < raw.length; i++) {
    final w = Gk.words(raw[i]);
    if (w.isEmpty) continue;
    if (raw[i].startsWith('„')) continue;
    if (_isUpper(w.first[0]) && !nouns.contains(w.first)) nouns.add(w.first);
  }
  final nounText = nouns.isEmpty
      ? (speech && !speechFirst
          ? 'Auch das erste Wort der Rede ist groß.'
          : 'Alle anderen Wörter sind klein.')
      : nouns.length == 1
          ? 'Mitten im Satz ist auch ${Ex.q(nouns.first)} groß – ein '
              'Namenwort oder Name.'
          : 'Mitten im Satz sind auch '
              '${Ex.und(nouns.take(4).map(Ex.q).toList())} groß – '
              'Namenwörter oder Namen.';
  // Das Wort mit der schwierigsten Stelle.
  String? hardWord, hardNote;
  for (final w in words) {
    final spots = _spots(w);
    if (spots.isEmpty) continue;
    if (hardWord == null || w.length > hardWord.length) {
      hardWord = w;
      hardNote = spots.first.note;
    }
  }
  final spoken = RegExp('„[^“]*“').firstMatch(sentence)?[0];
  final beforeColon = raw
      .firstWhere((r) => r.endsWith(':'), orElse: () => '$first:')
      .replaceAll(':', '');
  final String s3;
  if (speech) {
    s3 = speechFirst
        ? 'Die gesprochenen Wörter stehen zwischen Anführungszeichen: unten '
            '„ am Anfang, oben “ am Ende. Danach kommt ein Beistrich und '
            'der Begleitsatz mit „${words.length >= 2 ? words[n - 2] : first}“.'
        : 'Nach „$beforeColon“ steht ein Doppelpunkt. Dann beginnt die '
            'Rede groß. Sie steht zwischen Anführungszeichen: unten „ am '
            'Anfang, oben “ am Ende.';
  } else if (commas > 0) {
    final before = [
      for (final r in raw)
        if (r.endsWith(',')) r.substring(0, r.length - 1),
    ];
    final dass = words.contains('dass')
        ? ' „dass“ schreibst du hier mit zwei s.'
        : '';
    s3 = 'In diesem Satz ${commas == 1 ? 'steht ein Beistrich' : 'stehen '
            '$commas Beistriche'} (Komma): nach '
        '${Ex.und(before.map(Ex.q).toList())}. Schreib '
        '${commas == 1 ? 'ihn' : 'sie'} unten an die Grundlinie, gleich '
        'nach dem Wort.$dass';
  } else if (hardWord != null) {
    s3 = 'Lass zwischen den Wörtern eine Lücke, so breit wie ein Finger. '
        'Schau dir „$hardWord“ genau an: $hardNote.';
  } else {
    s3 = 'Lass zwischen den Wörtern eine Lücke, so breit wie ein Finger. '
        'Schreib Wort für Wort ab: Lies ein Wort, merk es dir, schreib es '
        'ganz – dann erst das nächste.';
  }
  return Gk.build(
    t,
    way: 'Wort für Wort abschreiben',
    goal: [
      if (!speech) 'Du schreibst den Satz genau ab: „$sentence“',
      if (speech)
        'Du schreibst den Satz mit der direkten Rede genau ab – mit allen '
            '$n Wörtern und Zeichen.',
      'Du schreibst den Satz genau ab – mit allen $n Wörtern und Zeichen.',
    ],
    s1: [
      if (!speech)
        'Lies den Satz zuerst laut: „$sentence“ Er hat $n Wörter. Zähl sie '
            'beim Lesen mit den Fingern mit.',
      if (speech && spoken != null)
        'Lies den Satz zuerst laut. Er hat $n Wörter. Gesprochen wird: '
            '$spoken Zähl die Wörter beim Lesen mit den Fingern mit.',
      'Lies den Satz zuerst laut. Er hat $n Wörter und beginnt mit '
          '„$first“. Zähl die Wörter beim Lesen mit den Fingern mit.',
    ],
    s2: 'Der Satz beginnt groß: „$first“. $nounText Am Ende steht $end.',
    s3: s3,
    check: 'Vergleiche Wort für Wort mit der Vorlage: Sind es $n Wörter? '
        'Beginnt der Satz groß mit „$first“? Steht am Ende $end?',
    anchors: [sentence, '$n Wörter', 'Am Ende: $end'],
    model: SentenceModel(
      sentence,
      focus: [if (first.isNotEmpty) first, ...nouns.take(3)],
      question: 'Groß am Anfang? Zeichen am Ende?',
    ),
  );
}
