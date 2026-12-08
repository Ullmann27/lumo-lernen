/// Deutsche Silbentrennung für die Tafel (Silbenbögen), offline.
///
/// Reihenfolge der Quellen:
/// 1. geprüfte Wortlisten der App (`LumoCallLesson.syllablesOf`) – siehe
///    Aufrufer,
/// 2. kuratierte Ausnahmen hier ([_ausnahmen]),
/// 3. die Schulregel „ein Mitlaut geht zur nächsten Silbe, von mehreren
///    Mitlauten nur der letzte; ch, ck, sch, ph, th, qu bleiben zusammen“.
///
/// Regel-Ergebnisse sind nur dann [LumoSilben.sicher], wenn das Wort keine
/// typischen Stolpersteine enthält (lange Zusammensetzungen, Fremdwörter,
/// Vokalfolgen außerhalb der Zwielaute). Sonst fragt LUMO nach und klatscht
/// gemeinsam, statt zu raten.
library;

class LumoSilben {
  const LumoSilben(this.teile, {required this.sicher, required this.quelle});

  final List<String> teile;
  final bool sicher;

  /// 'liste', 'ausnahme' oder 'regel'.
  final String quelle;

  @override
  String toString() => '${teile.join('-')} ($quelle${sicher ? '' : ', unsicher'})';
}

const _ausnahmen = <String, List<String>>{
  'familie': ['Fa', 'mi', 'lie'],
  'ferien': ['Fe', 'ri', 'en'],
  'linie': ['Li', 'nie'],
  'spielecke': ['Spiel', 'e', 'cke'],
  'theater': ['The', 'a', 'ter'],
  'museum': ['Mu', 'se', 'um'],
  'radio': ['Ra', 'di', 'o'],
  'zoo': ['Zoo'],
  'auto': ['Au', 'to'],
  'pizza': ['Piz', 'za'],
  'baby': ['Ba', 'by'],
  'pony': ['Po', 'ny'],
  'computer': ['Com', 'pu', 'ter'],
  'handy': ['Han', 'dy'],
  'party': ['Par', 'ty'],
  'eichhörnchen': ['Eich', 'hörn', 'chen'],
  'erdbeere': ['Erd', 'bee', 're'],
  'schneemann': ['Schnee', 'mann'],
  'haustür': ['Haus', 'tür'],
  'hausaufgabe': ['Haus', 'auf', 'ga', 'be'],
  'kindergarten': ['Kin', 'der', 'gar', 'ten'],
  'geburtstag': ['Ge', 'burts', 'tag'],
  'marille': ['Ma', 'ril', 'le'],
  'palatschinke': ['Pa', 'lat', 'schin', 'ke'],
  'paradeiser': ['Pa', 'ra', 'dei', 'ser'],
  'erdäpfel': ['Erd', 'äp', 'fel'],
  'jause': ['Jau', 'se'],
  'semmel': ['Sem', 'mel'],
  'sackerl': ['Sa', 'ckerl'],
  'schularbeit': ['Schul', 'ar', 'beit'],
  'beamer': ['Bea', 'mer'],
  'fußball': ['Fuß', 'ball'],
  'regenbogen': ['Re', 'gen', 'bo', 'gen'],
  'schmetterling': ['Schmet', 'ter', 'ling'],
  'ameise': ['A', 'mei', 'se'],
  'ei': ['Ei'],
};

const _zwielaute = ['eie', 'aue', 'ei', 'ai', 'au', 'eu', 'äu', 'ie', 'ee', 'aa', 'oo'];
const _vokale = 'aeiouäöüy';
const _verbunden = ['sch', 'ch', 'ck', 'ph', 'th', 'qu'];

bool _istVokal(String c) => _vokale.contains(c);

/// Zerlegt das Wort in Silben. `null` bei leerem oder ungültigem Wort.
LumoSilben? lumoSilbentrennung(String wort) {
  final w = wort.trim();
  if (!RegExp(r'^[A-Za-zÄÖÜäöüß]{1,24}$').hasMatch(w)) return null;
  final lower = w.toLowerCase();
  final aus = _ausnahmen[lower];
  if (aus != null) {
    return LumoSilben(_schreibweise(w, aus), sicher: true, quelle: 'ausnahme');
  }
  // 1) Vokalkerne finden (Zwielaute bleiben zusammen; „eie“/„aue“ → ei|e).
  final kerne = <(int, int)>[];
  var i = 0;
  while (i < lower.length) {
    if (!_istVokal(lower[i]) || (lower[i] == 'u' && i > 0 && lower[i - 1] == 'q')) {
      i++;
      continue;
    }
    var len = 1;
    for (final z in _zwielaute) {
      if (z.length == 2 && lower.startsWith(z, i)) {
        len = 2;
        break;
      }
    }
    kerne.add((i, i + len));
    i += len;
  }
  if (kerne.isEmpty) return null;
  if (kerne.length == 1) {
    return LumoSilben([w], sicher: true, quelle: 'regel');
  }
  // 2) Grenzen zwischen den Kernen setzen.
  final grenzen = <int>[];
  for (var k = 0; k < kerne.length - 1; k++) {
    final von = kerne[k].$2, bis = kerne[k + 1].$1;
    if (von == bis) {
      grenzen.add(von); // Vokal trifft Vokal: The-a-ter
      continue;
    }
    // Mitlaut-Einheiten von links nach rechts bilden.
    final einheiten = <int>[]; // Startindizes
    var p = von;
    while (p < bis) {
      einheiten.add(p);
      var step = 1;
      for (final v in _verbunden) {
        if (lower.startsWith(v, p) && p + v.length <= bis) {
          step = v.length;
          break;
        }
      }
      p += step;
    }
    grenzen.add(einheiten.last);
  }
  final teile = <String>[];
  var start = 0;
  for (final g in grenzen) {
    teile.add(w.substring(start, g));
    start = g;
  }
  teile.add(w.substring(start));
  return LumoSilben(teile, sicher: _regelSicher(lower, kerne.length), quelle: 'regel');
}

List<String> _schreibweise(String original, List<String> teile) {
  final out = <String>[];
  var pos = 0;
  for (final t in teile) {
    out.add(original.substring(pos, pos + t.length));
    pos += t.length;
  }
  return out;
}

/// Wann die Regel verlässlich ist: kurze, „deutsch gebaute“ Wörter.
bool _regelSicher(String w, int silben) {
  w = w.replaceAll('qu', 'qw');
  if (silben > 4 || w.length > 11) return false; // mögliche Zusammensetzung
  if (RegExp(r'[yc](?![hk])').hasMatch(w)) return false; // Fremdwort-Hinweis
  if (RegExp(r'[aeiouäöü]{2}').allMatches(w).any((m) =>
      !_zwielaute.contains(m[0]))) {
    return false; // Hiatus (Ra-di-o) nur aus der Ausnahmeliste
  }
  if (RegExp(r'ie[aeiouäöü]|ie$').hasMatch(w) && w.length > 5 && w.endsWith('ie')) {
    return false; // Fa-mi-lie
  }
  // Typische Fugen von Zusammensetzungen mit Selbstlaut danach (Spiel-ecke).
  if (RegExp(r'(haus|spiel|schul|kinder|fuß|hand|tür|baum|schnee)[aeiouäöü][a-zäöüß]{2,}').hasMatch(w)) {
    return false;
  }
  return true;
}
