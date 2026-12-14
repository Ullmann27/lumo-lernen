/// Deutsche Zahlwörter → Zahl (0 bis 999 999), offline und deterministisch.
///
/// Versteht Ziffern („347“), zusammengesetzte Wörter („dreihundertsiebenundvierzig“,
/// „zweitausendeins“) und österreichische Varianten („zwo“ wird nicht geraten,
/// „zwoa“/„oans“ ebenfalls nicht – nur Hochdeutsch, damit nichts erfunden wird).
library;

const Map<String, int> _einer = {
  'null': 0,
  'eins': 1,
  'ein': 1,
  'eine': 1,
  'einen': 1,
  'zwei': 2,
  'drei': 3,
  'vier': 4,
  'fünf': 5,
  'fuenf': 5,
  'sechs': 6,
  'sieben': 7,
  'acht': 8,
  'neun': 9,
};

const Map<String, int> _zehnBisNeunzehn = {
  'zehn': 10,
  'elf': 11,
  'zwölf': 12,
  'zwoelf': 12,
  'dreizehn': 13,
  'vierzehn': 14,
  'fünfzehn': 15,
  'fuenfzehn': 15,
  'sechzehn': 16,
  'siebzehn': 17,
  'achtzehn': 18,
  'neunzehn': 19,
};

const Map<String, int> _zehner = {
  'zwanzig': 20,
  'dreißig': 30,
  'dreissig': 30,
  'vierzig': 40,
  'fünfzig': 50,
  'fuenfzig': 50,
  'sechzig': 60,
  'siebzig': 70,
  'achtzig': 80,
  'neunzig': 90,
};

int? _unter100(String w) {
  if (w.isEmpty) return null;
  if (_einer.containsKey(w)) return _einer[w];
  if (_zehnBisNeunzehn.containsKey(w)) return _zehnBisNeunzehn[w];
  if (_zehner.containsKey(w)) return _zehner[w];
  for (final z in _zehner.entries) {
    if (w.endsWith(z.key)) {
      final kopf = w.substring(0, w.length - z.key.length);
      if (!kopf.endsWith('und')) return null;
      final e = _einer[kopf.substring(0, kopf.length - 3)];
      if (e != null && e >= 1 && e <= 9) return z.value + e;
    }
  }
  return null;
}

int? _unter1000(String w) {
  if (w.isEmpty) return null;
  final i = w.indexOf('hundert');
  if (i < 0) return _unter100(w);
  final kopf = w.substring(0, i);
  final rest = w.substring(i + 'hundert'.length);
  final h = kopf.isEmpty ? 1 : _einer[kopf];
  if (h == null || h < 1 || h > 9) return null;
  if (rest.isEmpty) return h * 100;
  final r = _unter100(rest.startsWith('und') ? rest.substring(3) : rest);
  return r == null ? null : h * 100 + r;
}

/// Ein einzelnes Zahlwort (ohne Leerzeichen) oder Ziffern. `null`, wenn es
/// keine sichere Zahl ist.
int? lumoZahlAusWort(String wort) {
  final w = wort.trim().toLowerCase();
  if (w.isEmpty) return null;
  if (RegExp(r'^\d{1,6}$').hasMatch(w)) return int.parse(w);
  // Tausenderpunkt/Leerzeichen in Ziffern: 12.345
  if (RegExp(r'^\d{1,3}(\.\d{3})$').hasMatch(w)) {
    return int.parse(w.replaceAll('.', ''));
  }
  if (!RegExp(r'^[a-zäöüß]+$').hasMatch(w)) return null;
  final t = w.indexOf('tausend');
  if (t < 0) return _unter1000(w);
  final kopf = w.substring(0, t);
  final rest = w.substring(t + 'tausend'.length);
  final k = kopf.isEmpty ? 1 : _unter1000(kopf);
  if (k == null || k < 1) return null;
  if (rest.isEmpty) return k * 1000;
  final r = _unter1000(rest.startsWith('und') ? rest.substring(3) : rest);
  return r == null ? null : k * 1000 + r;
}

/// Ersetzt Zahlwörter in einem Satz durch Ziffern. „sieben mal acht“ →
/// „7 mal 8“, „siebenmal acht“ → „7 mal 8“, „drei hundert“ → „300“.
String lumoZahlwoerterZuZiffern(String text) {
  final tokens = text
      .replaceAllMapped(RegExp(r'(\d)([a-zA-ZäöüÄÖÜß])'), (m) => '${m[1]} ${m[2]}')
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty)
      .toList();
  final out = <String>[];
  for (var i = 0; i < tokens.length; i++) {
    var tok = tokens[i];
    final lower = tok.toLowerCase();
    // „siebenmal“ → „sieben“ + „mal“ (aber nicht „einmal“ allein als „1 mal“
    // ohne zweite Zahl – das entscheidet der Parser).
    final mal = RegExp(r'^([a-zäöüß]+)mal$').firstMatch(lower);
    if (mal != null && !mal[1]!.startsWith('ein') && lumoZahlAusWort(mal[1]!) != null) {
      out
        ..add('${lumoZahlAusWort(mal[1]!)}')
        ..add('mal');
      continue;
    }
    final kern = lower.replaceAll(RegExp(r'^[^\wäöüß]+|[^\wäöüß]+$'), '');
    final n = lumoZahlAusWort(kern);
    if (n != null && !RegExp(r'^(ein|eine|einen)$').hasMatch(kern)) {
      // „drei hundert“ / „zwei tausend“ zusammenziehen.
      if (out.isNotEmpty && RegExp(r'^\d+$').hasMatch(out.last) &&
          (kern == 'hundert' || kern == 'tausend')) {
        final prev = int.parse(out.removeLast());
        out.add('${prev * (kern == 'hundert' ? 100 : 1000)}');
        continue;
      }
      final trail = tok.substring(tok.toLowerCase().lastIndexOf(kern) + kern.length);
      out.add('$n$trail');
      continue;
    }
    tok = tokens[i];
    out.add(tok);
  }
  return out.join(' ');
}
