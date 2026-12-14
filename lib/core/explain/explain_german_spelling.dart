import 'explain_german_kit.dart';
import 'explain_text.dart';
import 'lumo_explain_model.dart';

/// Rechtschreibung: Schreibweisen vergleichen, Namenwörter großschreiben,
/// Satzzeichen, Wortende verlängern, St/Sp/Sch.
LumoTaskExplanation? explainSpelling(ExplainInput t) {
  final p = t.prompt;
  if (p.startsWith('Schau das Bild an:') && p.contains('Wortanfang')) {
    return explainStSp(t);
  }
  final ending = RegExp(
          r'^Verlängere das Wort: (\S+)\. Welcher Buchstabe fehlt in „([^“]+)“\?$')
      .firstMatch(p);
  if (ending != null) return _wordEnding(t, ending[1]!, ending[2]!);
  final mark = RegExp(r'^Setze das übliche Satzzeichen für diesen (\S+): „(.+)“$')
      .firstMatch(p);
  if (mark != null) return _punctuation(t, mark[1]!, mark[2]!);
  final capital =
      RegExp(r'^Welches Wort muss groß geschrieben werden\?\n„(.+)“$')
          .firstMatch(p);
  if (capital != null) return explainCapitalNoun(t, capital[1]!);
  final lines = p.split('\n');
  if (lines.length == 2 && lines[0].contains('___')) {
    return explainVariants(t, context: lines[0].trim());
  }
  if (t.choices.length >= 2 && _looksLikeVariants(t)) {
    return explainVariants(t);
  }
  return null;
}

bool _looksLikeVariants(ExplainInput t) {
  final a = t.answer.toLowerCase();
  if (a.contains(' ') || a.length < 2) return false;
  return t.choices.every((c) =>
      !c.contains(' ') &&
      c.isNotEmpty &&
      (c[0].toLowerCase() == a[0] || c.length >= a.length - 2));
}

// ─── Schreibweisen ─────────────────────────────────────────────────────

class _Hit {
  const _Hit(this.cat, this.pos, [this.len = 1]);
  final String cat;
  final int pos;
  final int len;
}

const _priority = <String>[
  'ie', 'doppel', 'ck', 'tz', 'fuge', 'dehnH', 'doppelVokal', 'auslaut',
  'igich', 'ss', 'vf', 'eu', 'ae', 'langI', 'kurzI', 'sch', 'ch', 'schp',
  'erA', 'eWeg', 'keinH', 'einfach', 'einVokal', 'other',
];

bool _cons(String ch) => 'bcdfghjklmnpqrstvwxzß'.contains(ch);

/// Findet, worin sich die falsche Schreibweise [wrong] von [answer]
/// unterscheidet, wenn es genau eine bekannte Stelle ist.
List<_Hit> _hits(String answer, String wrong) {
  final a = answer.toLowerCase(), w = wrong.toLowerCase();
  final out = <_Hit>[];
  String rep(int i, int len, String by) => a.replaceRange(i, i + len, by);
  bool any(int i, int len, List<String> by) =>
      by.any((b) => rep(i, len, b) == w);
  for (var i = 0; i < a.length; i++) {
    final ch = a[i];
    final prev = i > 0 ? a[i - 1] : '';
    final next = i + 1 < a.length ? a[i + 1] : '';
    final two = '$ch$next';
    final vowel = Gk.isVowel(ch);
    if (two == 'ie' && any(i, 2, ['i', 'ih', 'y', 'ieh', 'iee', 'ii', 'ü'])) {
      out.add(_Hit('ie', i, 2));
    }
    if (ch == 'i' &&
        prev != 'e' &&
        next != 'e' &&
        any(i, 1, ['ie', 'ih', 'ieh', 'y'])) {
      // Langes i ohne „ie“: am Wortanfang und in Fremdwörtern.
      final after = i + 2 < a.length ? a[i + 2] : '';
      final sch = a.startsWith('sch', i + 1) && i + 4 < a.length;
      final open = (_cons(next) && Gk.isVowel(after)) ||
          (sch && Gk.isVowel(a[i + 4]));
      out.add(_Hit(open ? 'langI' : 'kurzI', i));
    }
    if (_cons(ch) && next == ch) {
      if (any(i, 2, [ch, '$ch$ch$ch'])) {
        out.add(_Hit(Gk.isVowel(prev) ? 'doppel' : 'fuge', i, 2));
      }
      if (ch == 's' && any(i, 2, ['ß'])) out.add(_Hit('ss', i, 2));
    }
    if (two == 'ck' && any(i, 2, ['k', 'kk', 'cck', 'ckk'])) {
      out.add(_Hit('ck', i, 2));
    }
    if (two == 'tz' && any(i, 2, ['z', 'zz', 'ttz', 'ts'])) {
      out.add(_Hit('tz', i, 2));
    }
    if (ch == 'ß' && any(i, 1, ['ss', 's'])) out.add(_Hit('ss', i));
    if (ch == 's' &&
        prev != 's' &&
        next != 's' &&
        next != 'c' &&
        any(i, 1, ['ß', 'ss'])) {
      out.add(_Hit('ss', i));
    }
    if (_cons(ch) && ch != 's' && next != ch && prev != ch && two != 'ch' &&
        '$prev$ch' != 'ch') {
      if (any(i, 1, ['$ch$ch'])) out.add(_Hit('einfach', i));
    }
    if (ch == 'h' && Gk.isVowel(prev) && any(i, 1, ['', prev])) {
      out.add(_Hit('dehnH', i - 1, 2));
    }
    if (vowel && next != 'h' && next != ch && any(i, 1, ['${ch}h'])) {
      out.add(_Hit('keinH', i));
    }
    if (vowel && next == ch && any(i, 2, [ch, '${ch}h', '${ch}h$ch'])) {
      out.add(_Hit('doppelVokal', i, 2));
    }
    if (vowel && next != ch && prev != ch && any(i, 1, ['$ch$ch'])) {
      out.add(_Hit('einVokal', i));
    }
    const twin = {'d': 't', 'g': 'k', 'b': 'p', 't': 'd', 'k': 'g', 'p': 'b'};
    if (twin.containsKey(ch) &&
        !Gk.isVowel(next) &&
        next != 'r' &&
        next != 'l' &&
        i > 0 &&
        any(i, 1, [twin[ch]!])) {
      out.add(_Hit('auslaut', i));
    }
    if ((ch == 'v' && any(i, 1, ['f'])) || (ch == 'f' && any(i, 1, ['v']))) {
      out.add(_Hit('vf', i));
    }
    if (two == 'eu' && any(i, 2, ['oi', 'oy', 'äu'])) out.add(_Hit('eu', i, 2));
    if (two == 'äu' && any(i, 2, ['eu', 'oi'])) out.add(_Hit('eu', i, 2));
    if ((ch == 'ä' && next != 'u' && any(i, 1, ['e'])) ||
        (ch == 'e' && prev != 'i' && next != 'u' && next != 'i' && any(i, 1, ['ä']))) {
      out.add(_Hit('ae', i));
    }
    if (a.startsWith('sch', i) && any(i, 3, ['sh', 'ch'])) {
      out.add(_Hit('sch', i, 3));
    }
    if (two == 'ch' && prev != 's' && any(i, 2, ['h', 'c', 'chh', 'cch', 'g', 'k'])) {
      out.add(_Hit('ch', i, 2));
    }
    if (ch == 'e' && i > 0 && _cons(prev) && any(i, 1, [''])) {
      out.add(_Hit('eWeg', i));
    }
  }
  if (a.endsWith('ig') && w == '${a.substring(0, a.length - 2)}ich') {
    out.add(_Hit('igich', a.length - 2, 2));
  }
  if (a.endsWith('lich') && w == '${a.substring(0, a.length - 4)}lig') {
    out.add(_Hit('igich', a.length - 4, 4));
  }
  if (a.endsWith('er') && w == '${a.substring(0, a.length - 2)}a') {
    out.add(_Hit('erA', a.length - 2, 2));
  }
  if ((a.startsWith('sp') || a.startsWith('st')) && w == 'sch${a.substring(1)}') {
    out.add(const _Hit('schp', 0, 2));
  }
  return out;
}

String _commonPrefix(List<String> words) {
  var p = words.first;
  for (final w in words) {
    var i = 0;
    while (i < p.length && i < w.length && p[i].toLowerCase() == w[i].toLowerCase()) {
      i++;
    }
    p = p.substring(0, i);
  }
  return p;
}

String _commonSuffix(List<String> words, int skip) {
  var s = words.first.substring(skip);
  for (final w in words) {
    final rest = w.substring(skip);
    var i = 0;
    while (i < s.length &&
        i < rest.length &&
        s[s.length - 1 - i].toLowerCase() ==
            rest[rest.length - 1 - i].toLowerCase()) {
      i++;
    }
    s = s.substring(s.length - i);
  }
  return s;
}

/// Zwei Beispielwörter (kurz, lang), die nicht auf den Karten stehen.
List<String> _pair(ExplainInput t, List<List<String>> options) {
  final cards = {for (final c in t.choices) c.toLowerCase()};
  for (final o in options) {
    if (o.every((w) => !cards.contains(w.toLowerCase()))) return o;
  }
  return options.last;
}

const _shortLong = <String, List<List<String>>>{
  'a': [['Ball', 'Tal'], ['Kamm', 'Kran']],
  'e': [['Bett', 'Beet'], ['Welle', 'Weg']],
  'i': [['Mitte', 'Miete'], ['Schiff', 'schief']],
  'o': [['Sonne', 'Sohn'], ['Rolle', 'Rose']],
  'u': [['Mutter', 'Mut'], ['Suppe', 'Schule']],
  'ä': [['Kämme', 'Käse'], ['Bälle', 'Bär']],
  'ö': [['Löffel', 'Löwe'], ['Hölle', 'Höhle']],
  'ü': [['Hütte', 'Hüte'], ['Müll', 'Mühle']],
};

LumoTaskExplanation explainVariants(ExplainInput t, {String? context}) {
  final answer = t.answer.trim();
  final wrong = [
    for (final c in t.choices)
      if (c.trim() != answer) c.trim(),
  ];
  final hits = <_Hit>[for (final w in wrong) ..._hits(answer, w)];
  final forceI = t.unit == 'ie oder i';
  _Hit? main;
  for (final cat in [if (forceI) ...['ie', 'langI', 'kurzI'], ..._priority]) {
    for (final h in hits) {
      if (h.cat == cat) {
        main = h;
        break;
      }
    }
    if (main != null) break;
  }
  final cat = main?.cat ?? 'other';
  final a = answer.toLowerCase();
  final pos = main?.pos ?? 0;
  final hot = main == null ? '' : a.substring(pos, pos + main.len);
  final before = pos > 0 ? a[pos - 1] : '';
  final afterIndex = pos + (main?.len ?? 1);
  final after = afterIndex < a.length ? a[afterIndex] : '';

  final all = t.choices.map((c) => c.trim()).toList();
  final prefix = _commonPrefix(all);
  final suffix = prefix.length >= all.map((c) => c.length).reduce((x, y) => x < y ? x : y)
      ? ''
      : _commonSuffix(all, prefix.length);
  final where = prefix.isEmpty
      ? 'am Wortanfang'
      : suffix.isEmpty
          ? 'am Wortende'
          : 'in der Wortmitte';
  final gapWord = '${prefix}_$suffix';
  final cardsUnd = Gk.cardsUnd(t);
  final cardsOder = Gk.cardsOder(t);

  final goal = context != null
      ? [
          'Du suchst die richtige Schreibweise für das Wort in der Lücke: '
              '„$context“',
          'Du suchst, wie das fehlende Wort im Satz richtig geschrieben wird: '
              '$cardsOder.',
        ]
      : 'Du suchst die Karte, auf der das Wort richtig geschrieben ist: '
          '$cardsOder.';
  final start = prefix.length >= 2
      ? 'Alle Karten beginnen mit „$prefix“. Erst danach unterscheiden sie '
          'sich. Schau genau auf diese Stelle.'
      : 'Die Karten unterscheiden sich $where. Schau genau auf diese Stelle.';
  final s1 = context != null
      ? [
          'Lies den Satz „$context“ und sprich das fehlende Wort laut. $start',
          'Sprich das Wort für die Lücke laut und lies dann $cardsUnd. $start',
        ]
      : 'Lies die Karten $cardsUnd langsam. $start';

  String way, probe, rule;
  var check = 'Lies deine Karte laut und langsam. Klingt sie genau wie das '
      'Wort, das du meinst, und steht jeder Laut da?';
  switch (cat) {
    case 'ie':
    case 'kurzI':
      final ex = _pair(t, const [['Tier', 'Kind'], ['Lied', 'Tisch'], ['Brief', 'Mitte']]);
      way = 'Langes oder kurzes i?';
      probe = 'Sprich das Wort langsam und hör auf das i: Klingt es lang wie '
          'in „${ex[0]}“ oder kurz wie in „${ex[1]}“?';
      final low = [for (final w in wrong) w.toLowerCase()];
      final ih = low.any((w) => RegExp('ih(?!r\$|m\$|n\$)').hasMatch(w));
      final ii = low.any((w) => w.contains('ii') || w.contains('iee'));
      rule = 'Ein langes i schreibst du meistens „ie“, ein kurzes i nur „i“. '
          '${ih ? '„ih“ gibt es fast nur bei „ihr“, „ihm“ und „ihn“. ' : ''}'
          '${ii ? 'Ein doppeltes i oder „iee“ gibt es nicht. ' : ''}'
          'Wie klingt das i in deinem Wort?';
      check = 'Sprich das Wort noch einmal und zieh das i extra lang. Klingt '
          'es dann immer noch richtig?';
    case 'langI':
      final ex = _pair(t, const [['Tiger', 'Kino'], ['Kilo', 'Bibel']]);
      way = 'Langes i ohne „ie“';
      probe = 'Sprich das Wort langsam und hör auf das i. Es klingt lang. '
          'Trotzdem schreiben nicht alle Karten „ie“.';
      rule = 'Meist schreibst du ein langes i als „ie“. Aber am Wortanfang '
          'steht nie „ie“, und in manchen Wörtern wie „${ex[0]}“ und '
          '„${ex[1]}“ bleibt es beim einfachen „i“. Trifft das auf dein Wort '
          'zu?';
      check = 'Stell dir das Wort gedruckt vor, in einem Buch oder auf einem '
          'Schild. Welche Karte sieht genauso aus?';
    case 'doppel':
    case 'ck':
    case 'tz':
      final ex = _pair(t, _shortLong[before] ?? const [['Ball', 'Tal'], ['Kamm', 'Kran']]);
      final letter = cat == 'doppel' ? hot[0] : hot;
      way = 'Kurzer oder langer Selbstlaut?';
      probe = 'Hör auf das „$before“ vor dem „$letter“: Sprichst du es kurz '
          'wie in „${ex[0]}“ oder lang wie in „${ex[1]}“?';
      rule = cat == 'ck'
          ? 'Nach einem kurzen Selbstlaut schreibst du „ck“ und niemals '
              '„kk“. Nach einem langen Selbstlaut steht nur „k“. Wie klingt '
              'das „$before“ in deinem Wort?'
          : cat == 'tz'
              ? 'Nach einem kurzen Selbstlaut schreibst du „tz“ und niemals '
                  '„zz“. Nach einem langen Selbstlaut steht nur „z“. Wie '
                  'klingt das „$before“ in deinem Wort?'
              : 'Nach einem kurzen Selbstlaut schreibst du den Mitlaut '
                  'doppelt, nach einem langen nur einfach. Dreimal '
                  'hintereinander steht er nie. Wie klingt das „$before“ in '
                  'deinem Wort?';
      check = 'Sprich das Wort noch einmal: Ist das „$before“ kurz und knapp '
          'oder lang gezogen? Passt deine Karte dazu?';
    case 'fuge':
      way = 'Wort in zwei Teile zerlegen';
      probe = 'Das Wort ist aus zwei Wörtern zusammengesetzt. Sprich es '
          'langsam: Wo endet das erste Wort, wo beginnt das zweite?';
      rule = 'Schreib beide Teile vollständig auf, auch wenn an der Nahtstelle '
          'zweimal derselbe Buchstabe steht. Welche Karte lässt beim '
          'Zusammensetzen nichts weg?';
    case 'dehnH':
      final ex = _pair(t, const [['Zahl', 'Lohn'], ['Kohle', 'Bühne']]);
      final doubled = wrong.any((w) => RegExp(r'(aa|ee|oo|uu|ii)h').hasMatch(w.toLowerCase()));
      way = 'Das stumme h finden';
      probe = 'Sprich das Wort und hör auf das „${hot[0]}“: Es klingt lang. '
          'Ein h danach hörst du nicht – es zeigt nur, dass der Selbstlaut '
          'lang ist.';
      rule = 'lmnr'.contains(after) && after.isNotEmpty
          ? 'Das stumme h steht oft vor l, m, n oder r – wie in „${ex[0]}“ '
              'und „${ex[1]}“. Welcher Buchstabe folgt in deinem Wort auf '
              'den langen Selbstlaut?'
          : 'Manche Wörter haben nach dem langen Selbstlaut ein stummes h. '
              'Denk an verwandte Wörter aus derselben Wortfamilie: Sie '
              'schreiben diese Stelle gleich. Fällt dir eines ein?';
      if (doubled) {
        rule = 'Ein doppelter Selbstlaut und dazu noch ein h: Das gibt es im '
            'Deutschen nicht. $rule';
      }
      check = 'Kennst du ein verwandtes Wort aus derselben Wortfamilie? Es '
          'schreibt sich an dieser Stelle genauso.';
    case 'doppelVokal':
      way = 'Merkwort mit langem Selbstlaut';
      probe = 'Sprich das Wort und hör auf das „${hot[0]}“: Es klingt lang. '
          'Die Karten schreiben diese Länge verschieden: einfach, doppelt '
          'oder mit h.';
      rule = 'Für dieses lange „${hot[0]}“ gibt es keine Regel zum Hören. '
          'Stell dir vor, wo du das Wort schon gelesen hast: in einem Buch, '
          'auf einem Schild, im Heft. Welche Schreibung sieht vertraut aus?';
      check = 'Schreib das Wort mit dem Finger in die Luft. Welche Karte '
          'sieht genauso aus wie dein Luftwort?';
    case 'auslaut':
      const twin = {'d': 't', 'g': 'k', 'b': 'p', 't': 'd', 'k': 'g', 'p': 'b'};
      final soft = 'dgb'.contains(hot) ? hot : twin[hot]!;
      final hard = twin[soft]!;
      final noun = answer[0] != answer[0].toLowerCase();
      way = 'Verlängern und hinhören';
      probe = after.isEmpty
          ? noun
              ? 'Am Wortende klingen „$soft“ und „$hard“ fast gleich. '
                  'Verlängere das Wort: Bilde die Mehrzahl und sprich sie '
                  'langsam in Silben.'
              : 'Am Wortende klingen „$soft“ und „$hard“ fast gleich. '
                  'Verlängere das Wort: Häng ein „e“ oder „en“ an und sprich '
                  'es langsam in Silben.'
          : 'Vor einem anderen Mitlaut klingen „$soft“ und „$hard“ fast '
              'gleich. Such ein verwandtes, längeres Wort, in dem danach ein '
              'Selbstlaut kommt.';
      rule = 'In der längeren Form hörst du den Laut deutlich: weich wie '
          '„$soft“ oder hart wie „$hard“? Genau so schreibst du ihn auch in '
          'deinem Wort.';
      check = 'Sprich die verlängerte Form noch einmal. Passt der Buchstabe '
          'auf deiner Karte zu dem Laut, den du hörst?';
    case 'igich':
      way = 'Verlängern: -ig oder -ich?';
      probe = 'Am Wortende klingen „-ig“ und „-ich“ gleich. Verlängere das '
          'Wort: Häng ein „e“ an und sprich es langsam.';
      rule = 'Hörst du in der verlängerten Form ein „g“ oder ein „ch“? Genau '
          'so schreibst du auch das Wortende – selbst wenn beides ohne '
          'Verlängerung gleich klingt.';
      check = 'Sprich die verlängerte Form noch einmal. Passt das Wortende '
          'auf deiner Karte zu dem Laut, den du hörst?';
    case 'ss':
      way = 's, ss oder ß?';
      probe = 'Die Karten unterscheiden sich beim s-Laut. Hör zuerst auf den '
          'Selbstlaut davor: Klingt er kurz oder lang? Auch „au“, „ei“ und '
          '„eu“ zählen als lang.';
      rule = 'Nach einem kurzen Selbstlaut steht „ss“. Nach einem langen '
          'Selbstlaut und nach „au“, „ei“, „eu“ steht nie „ss“ – dort bleibt '
          '„s“ oder „ß“. Verlängere das Wort: Klingt das s dann weich oder '
          'scharf?';
      check = 'Sprich das Wort noch einmal: Passt die Länge des Selbstlauts '
          'zu dem s-Laut auf deiner Karte?';
    case 'vf':
      way = 'F oder V?';
      probe = 'Die Karten unterscheiden sich beim Laut „f“. Er kann als F '
          'oder als V geschrieben sein. Hören kannst du den Unterschied '
          'nicht.';
      rule = 'Die meisten Wörter mit diesem Laut schreibst du mit F. Mit V '
          'schreibst du nur wenige Merkwörter, die du in der Schule als '
          'V-Wörter lernst. Gehört dein Wort zu dieser kleinen Gruppe?';
      check = 'Schreib das Wort mit dem Finger in die Luft. Sieht es so aus, '
          'wie du es aus Büchern kennst?';
    case 'eu':
      way = 'eu, äu oder oi?';
      probe = 'Im Wort hörst du den Laut „oi“. So schreibt man ihn im '
          'Deutschen aber fast nie. Welche Karten schreiben ihn anders?';
      rule = 'Den Laut „oi“ schreibst du „eu“ oder „äu“. „äu“ nimmst du nur, '
          'wenn es ein verwandtes Wort mit „au“ gibt – wie bei „Haus“ und '
          '„Häuser“. Gibt es das bei deinem Wort?';
    case 'ae':
      way = 'ä oder e?';
      probe = 'Die Karten unterscheiden sich bei „ä“ und „e“. Beide klingen '
          'fast gleich. Hören allein reicht nicht.';
      rule = 'Ein „ä“ kommt meistens von einem „a“. Such ein verwandtes Wort '
          'oder die Einzahl: Steht dort ein „a“, schreibst du „ä“ – sonst '
          '„e“. Was findest du?';
    case 'sch':
      way = 'sch hat drei Buchstaben';
      probe = 'Hör auf den Zischlaut im Wort. Im Deutschen schreibst du ihn '
          'mit drei Buchstaben, die zusammengehören.';
      rule = 'Der Zischlaut besteht aus s, c und h – immer alle drei. '
          'Schau bei jeder Karte nach: Fehlt irgendwo einer davon?';
    case 'schp':
      way = 'Sp und St am Wortanfang';
      probe = 'Sprich den Wortanfang langsam. Du hörst „schp“ oder „scht“. '
          'Geschrieben wird das aber anders.';
      rule = 'Am Wortanfang schreibst du nur „Sp“ oder „St“, auch wenn es '
          'wie „Schp“ oder „Scht“ klingt. Welche Karte hält sich daran?';
    case 'erA':
      way = 'Das Wortende deutlich sprechen';
      probe = 'Sprich das Wortende extra deutlich. Beim schnellen Sprechen '
          'klingt es fast wie ein „a“.';
      rule = 'Was am Wortende wie „a“ klingt, schreibst du bei solchen '
          'Wörtern „-er“. Denk an „Mutter“ oder „Wasser“. Wie endet dein '
          'Wort?';
    case 'eWeg':
      way = 'In Silben sprechen';
      probe = 'Sprich das Wort langsam in Silben und klatsche dazu. In jeder '
          'Silbe muss ein Selbstlaut stehen: a, e, i, o oder u.';
      rule = 'Prüf bei jeder Karte Silbe für Silbe: Hat auch die letzte '
          'Silbe einen Selbstlaut? Das „e“ darin hörst du beim schnellen '
          'Sprechen kaum.';
    case 'keinH':
      way = 'Braucht das Wort ein h?';
      probe = 'Sprich das Wort und hör auf das „$hot“. Manche Karten setzen '
          'danach ein h, andere nicht. Hören kannst du dieses h nicht.';
      final beforeLmnr = hits.any((h) =>
          h.cat == 'keinH' &&
          h.pos + h.len < a.length &&
          'lmnr'.contains(a[h.pos + h.len]));
      rule = beforeLmnr || ('lmnr'.contains(after) && after.isNotEmpty)
          ? 'Nicht jeder lange Selbstlaut bekommt ein h. Stell dir vor, wo '
              'du das Wort schon gelesen hast: in einem Buch, im Heft, auf '
              'einem Schild. Welche Schreibung sieht vertraut aus?'
          : 'Ein stummes h steht fast nur vor l, m, n oder r. Schau, welcher '
              'Buchstabe in deinem Wort nach dem „$hot“ kommt. Passt dort '
              'ein h?';
    case 'einVokal':
      final ex = _pair(t, const [['Meer', 'Boot'], ['Tee', 'Zoo']]);
      way = 'Ein Selbstlaut genügt meistens';
      probe = 'Sprich das Wort und hör auf das „$hot“. Eine Karte schreibt '
          'es doppelt, eine andere nur einmal.';
      rule = 'Doppelte Selbstlaute sind im Deutschen selten. Es gibt nur '
          'wenige Merkwörter wie „${ex[0]}“ und „${ex[1]}“. Ein doppeltes i '
          'oder u gibt es gar nicht. Ist dein Wort so ein Merkwort?';
    case 'einfach':
      way = 'In Silben sprechen';
      probe = Gk.isVowel(before)
          ? 'Sprich das Wort in Silben und klatsche dazu. Hör auf das '
              '„$before“ vor dem „$hot“: Ist es kurz und betont – oder lang '
              'oder nur schwach?'
          : 'Sprich das Wort in Silben und klatsche dazu. Achte auf das '
              '„$hot“: Eine Karte schreibt es doppelt.';
      rule = 'Ein Mitlaut wird nur nach einem kurzen, betonten Selbstlaut '
          'verdoppelt – und nicht, wenn gleich ein anderer Mitlaut folgt. '
          'Wie ist das beim „$hot“ in deinem Wort?';
    case 'ch':
      way = 'c und h gehören zusammen';
      probe = 'Sprich das Wort langsam und hör auf den Laut nach dem '
          '„$before“. Er klingt wie ein leises Fauchen.';
      rule = 'Diesen Laut schreibst du mit zwei Buchstaben: „c“ und „h“. '
          'Beide gehören zusammen, und jeder steht nur einmal da. Schau bei '
          'jeder Karte nach: Fehlt einer oder ist einer doppelt?';
    default:
      way = 'Laut für Laut prüfen';
      probe = 'Leg zwei Karten nebeneinander: ${Ex.q(all[0])} und '
          '${Ex.q(all[1])}. Vergleiche sie Buchstabe für Buchstabe. An '
          'welcher Stelle sind sie verschieden?';
      rule = 'Sprich das Wort langsam in Silben und klatsche dazu. Zeig bei '
          'jeder Silbe auf die Buchstaben der Karte. Bei welcher Karte bleibt '
          'kein Buchstabe übrig und fehlt keiner?';
  }
  // Unterscheiden sich die Karten an einer zweiten Stelle, prüft das Kind
  // diese beim Kontrollieren.
  const extra = <String, String>{
    'ie': 'Prüf auch das i: Klingt es lang, schreibst du meistens „ie“.',
    'kurzI': 'Prüf auch das i: Klingt es kurz, schreibst du nur „i“.',
    'doppel': 'Prüf auch den doppelten Mitlaut: Er steht nur nach einem '
        'kurzen Selbstlaut.',
    'ck': 'Prüf auch das „ck“: Es steht nur nach einem kurzen Selbstlaut.',
    'tz': 'Prüf auch das „tz“: Es steht nur nach einem kurzen Selbstlaut.',
    'einfach': 'Prüf auch die Mitlaute: Verdoppelt wird nur nach einem '
        'kurzen, betonten Selbstlaut.',
    'dehnH': 'Prüf auch das stumme h: Du hörst es nicht. Verwandte Wörter '
        'schreiben es aber gleich.',
    'keinH': 'Prüf auch, ob ein h zu viel ist: Nicht jeder lange '
        'Selbstlaut bekommt ein h.',
    'doppelVokal': 'Prüf auch den langen Selbstlaut: Doppelt steht er nur in '
        'wenigen Merkwörtern.',
    'einVokal': 'Prüf auch die Selbstlaute: Doppelt stehen sie nur in '
        'wenigen Merkwörtern, i und u nie.',
    'auslaut': 'Prüf auch die Laute, die hart oder weich klingen: Verlängere '
        'das Wort, dann hörst du sie genau.',
    'igich': 'Prüf auch das Wortende: Verlängere das Wort. Hörst du dann „g“ '
        'oder „ch“?',
    'ss': 'Prüf auch den s-Laut: Nach einem kurzen Selbstlaut steht „ss“, '
        'nach einem langen „s“ oder „ß“.',
    'ae': 'Prüf auch „ä“ und „e“: Ein „ä“ kommt meistens von einem '
        'verwandten Wort mit „a“.',
    'eWeg': 'Prüf auch jede Silbe: In jeder muss ein Selbstlaut stehen.',
  };
  final families = <String, String>{
    'kurzI': 'ie', 'langI': 'ie', 'ck': 'doppel', 'tz': 'doppel',
  };
  String fam(String c) => families[c] ?? c;
  for (final h in hits) {
    if (fam(h.cat) != fam(cat) && extra.containsKey(h.cat)) {
      check = '${extra[h.cat]} Lies deine Karte zum Schluss laut und langsam.';
      break;
    }
  }
  return Gk.build(
    t,
    way: way,
    goal: goal,
    s1: s1,
    s2: [probe, '$probe Vergleiche dabei $cardsUnd.'],
    s3: [rule, '$rule ($cardsOder)'],
    check: [check, 'Lies $cardsUnd noch einmal laut. Welche Karte klingt und '
        'sieht aus wie das Wort, das du meinst?'],
    anchors: [
      if (context != null) context,
      Gk.cardsLabel(t),
      if (prefix.length >= 2 || suffix.length >= 2) gapWord,
    ],
    model: WordModel(
      prefix.isEmpty && suffix.isEmpty ? '___' : gapWord,
      marks: [
        WordMark(prefix.length, prefix.length + 1, WordRole.gap),
      ],
      chips: t.choices,
      caption: way,
    ),
  );
}

// ─── Namenwort großschreiben ───────────────────────────────────────────

const _companions = <String>{
  'der', 'die', 'das', 'den', 'dem', 'ein', 'eine', 'einen', 'einem', 'einer',
  'mein', 'meine', 'meinen', 'meinem', 'meiner', 'dein', 'deine', 'deinen',
  'sein', 'seine', 'seinen', 'unser', 'unsere',
};

/// Ein klein geschriebenes Namenwort im Satz finden (Rechtschreibung „Gross
/// und klein“ und Deutsch „Großschreibung“).
LumoTaskExplanation explainCapitalNoun(ExplainInput t, String sentence) {
  final cards = Gk.cardsPlain(t);
  final words = Gk.words(sentence);
  final at = words.indexWhere((w) => w.toLowerCase() == t.answer.toLowerCase());
  final begl = <String>[
    for (final w in words)
      if (_companions.contains(w.toLowerCase())) w,
  ];
  bool comp(int i) => i >= 0 && _companions.contains(words[i].toLowerCase());
  final led = at > 0 && (comp(at - 1) || comp(at - 2));
  final list = Ex.und([for (final b in begl.toSet()) Ex.q(b)]);
  final s3 = led
      ? 'Im Satz ${begl.toSet().length == 1 ? 'steht der Begleiter' : 'stehen die Begleiter'} '
          '$list. Nach einem Begleiter kommt ein Namenwort – manchmal steht '
          'noch ein Wiewort dazwischen. Welches Wort danach ist klein '
          'geschrieben?'
      : 'Vor dem gesuchten Namenwort steht in diesem Satz kein Begleiter. '
          'Setz selbst einen davor: Zu welchem klein geschriebenen Wort im '
          'Satz passt „der“, „die“ oder „das“?';
  return Gk.build(
    t,
    way: 'Namenwort mit Begleiter-Probe',
    goal: 'Du suchst im Satz „$sentence“ das Namenwort, das noch klein '
        'geschrieben ist. Es muss groß geschrieben werden.',
    s1: 'Lies „$sentence“ Wort für Wort. Namenwörter sind Namen für Menschen, '
        'Tiere, Pflanzen und Dinge. Welche Wörter im Satz sind solche Namen?',
    s2: 'Mach die Begleiter-Probe mit den Karten $cards: Vor ein Namenwort '
        'kannst du „der“, „die“ oder „das“ sagen. Bei welcher Karte klingt '
        'das richtig?',
    s3: s3,
    check: 'Schau im Satz „$sentence“ nach: Beginnt dein Namenwort dort mit '
        'einem kleinen Buchstaben? Dann muss es groß geschrieben werden.',
    anchors: [sentence, 'Namenwort', 'groß geschrieben'],
    model: SentenceModel(
      sentence,
      focus: begl.toSet().toList(),
      question: 'Der, die oder das?',
    ),
  );
}

// ─── Satzzeichen ───────────────────────────────────────────────────────

LumoTaskExplanation _punctuation(ExplainInput t, String kind, String sentence) {
  final first = Gk.words(sentence).first;
  const askWords = {
    'wer', 'was', 'wo', 'wohin', 'woher', 'wann', 'wie', 'warum', 'wieso',
    'welche', 'welcher', 'welches',
  };
  final s2 = askWords.contains(first.toLowerCase())
      ? 'Schau auf das erste Wort: „$first“ – mit so einem Wort kann eine '
          'Frage beginnen, aber auch ein Staunen. Sprich „$sentence“ laut: '
          'Willst du etwas wissen oder staunst du?'
      : 'Sprich „$sentence“ laut. Bleibt deine Stimme am Ende ruhig, geht '
          'sie fragend nach oben oder wird sie laut und kräftig?';
  return Gk.build(
    t,
    way: 'Erzählen, fragen oder rufen?',
    goal: 'Du suchst das Satzzeichen, das am Ende von „$sentence“ stehen '
        'muss.',
    s1: 'Das Wort „$kind“ in der Aufgabe hilft dir. Überleg, was so ein '
        'Satz will: etwas erzählen, etwas wissen oder etwas laut rufen?',
    s2: s2,
    s3: 'Der Punkt steht nach einem Satz, der etwas erzählt. Das Fragezeichen '
        'steht nach einer Frage. Das Rufzeichen steht nach einem Ausruf oder '
        'Befehl. Ist „$sentence“ eine Erzählung, eine Frage oder ein '
        'Ausruf?',
    check: 'Lies „$sentence“ mit deinem Satzzeichen laut vor. Klingt deine '
        'Stimme so, wie es zu diesem Zeichen gehört?',
    anchors: [kind, sentence],
    model: SentenceModel(
      '$sentence _',
      focus: [first, '_'],
      question: 'erzählen, fragen oder rufen?',
    ),
  );
}

// ─── Wortende verlängern ───────────────────────────────────────────────

LumoTaskExplanation _wordEnding(ExplainInput t, String long, String gap) {
  final letters = t.choices.join(', ');
  return Gk.build(
    t,
    way: 'Verlängern und hinhören',
    goal: 'Du suchst den letzten Buchstaben von „$gap“. Das lange Wort '
        '„$long“ hilft dir dabei.',
    s1: 'Sprich das lange Wort „$long“ langsam und deutlich. Am Ende von '
        '„$gap“ hörst du den Laut nicht genau, im langen Wort schon.',
    s2: 'Sprich „$long“ in Silben und klatsche dazu. Mit welchem Laut '
        'beginnt die letzte Silbe?',
    s3: 'Klingt dieser Laut in „$long“ weich oder hart? Weich sind b, d, g '
        '– hart sind p, t, k. Vergleiche mit den Karten: $letters.',
    check: 'Setz deinen Buchstaben in die Lücke von „$gap“. Hörst du ihn in '
        '„$long“ an derselben Stelle?',
    anchors: [long, '„$gap“'],
    model: WordModel(
      gap,
      marks: [WordMark(gap.length - 1, gap.length, WordRole.gap)],
      chips: t.choices,
      caption: long,
    ),
  );
}

// ─── St, Sp oder Sch ───────────────────────────────────────────────────

LumoTaskExplanation explainStSp(ExplainInput t) {
  final lines = t.prompt.split('\n');
  final picture = lines.first.replaceFirst('Schau das Bild an:', '').trim();
  final gap = lines.last.replaceFirst('Was fehlt am Wortanfang?', '').trim();
  final rest = gap.replaceAll('_', '');
  return Gk.build(
    t,
    way: 'Wortanfang abhören',
    goal: 'Du suchst die Buchstaben, die am Wortanfang von „$gap“ fehlen.',
    s1: 'Schau das Bild $picture an und sag laut, was du siehst. Sprich den '
        'Wortanfang ganz langsam.',
    s2: 'Hör genau hin, was gleich nach dem Zischen am Wortanfang kommt: '
        'ein „t“, ein „p“ oder schon „$rest“?',
    s3: 'Für „$gap“ gilt: Am Wortanfang schreibst du nie „Scht“ oder „Schp“. '
        'Hörst du „scht“, schreibst du St. Hörst du „schp“, schreibst du Sp. '
        'Hörst du nur das Zischen, schreibst du Sch.',
    check: 'Setz deine Buchstaben vor „$rest“ und lies das ganze Wort laut. '
        'Passt es zum Bild $picture und zum Wortanfang, den du hörst?',
    anchors: ['Wortanfang $gap', picture],
    model: WordModel(
      gap,
      marks: const [WordMark(0, 2, WordRole.gap)],
      chips: t.choices,
      caption: picture,
    ),
  );
}
