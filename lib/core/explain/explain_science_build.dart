import 'explain_text.dart';
import 'lumo_explain_guard.dart';
import 'lumo_explain_model.dart';

/// Gemeinsames Werkzeug für Sachunterricht, Englisch und Logik: wählt bei
/// jedem Text die erste Fassung, die die Lösung nicht verrät, nennt die
/// Antwortkarten neutral und sorgt für Etiketten aus der Aufgabe.
class WorldBuild {
  WorldBuild(this.t);
  final ExplainInput t;

  late final Set<String> _tokens = LumoExplainGuard.taskTokens(t);

  static final _wordToken = RegExp(r'[A-Za-zÄÖÜäöüß]{4,}');
  static final _numberToken = RegExp(r'\d+(?:[.,:]\d+)*');
  static final _sentenceEnd = RegExp(r'[.!?]$');

  bool ok(String text) {
    final s = text.trim();
    return s.length >= LumoExplainGuard.minText &&
        s.length <= LumoExplainGuard.maxText &&
        !LumoExplainGuard.leaks(t, s);
  }

  /// Erste Fassung, die passt; sonst die letzte.
  String pick(List<String> options) =>
      options.firstWhere(ok, orElse: () => options.last);

  bool get _plainCards => t.choices.every((c) =>
      !_sentenceEnd.hasMatch(c.trim()) &&
      !c.contains(',') &&
      !c.contains(' und ') &&
      !c.contains(' oder ') &&
      c.trim().split(' ').length <= 3);

  /// Alle Antwortkarten nebeneinander, ohne eine hervorzuheben.
  String get cardList => _plainCards
      ? Ex.oder(t.choices)
      : t.choices.map((c) => Ex.q(c.trim())).join(' – ');

  /// Satz, der alle Karten nennt, gefolgt von einer Leitfrage. Passen die
  /// Karten nicht in einen Tipp, bleibt die Leitfrage mit einem kurzen
  /// Vorspann stehen.
  String cards(String ask, {String lead = 'Geh alle Karten durch'}) {
    final list = cardList;
    final end = _sentenceEnd.hasMatch(list.replaceAll('“', '')) ? '' : '.';
    return pick([
      '$lead: $list$end $ask',
      'Lies alle ${t.choices.length} Karten langsam und ganz. $ask',
    ]);
  }

  bool shares(String text) {
    for (final m in _numberToken.allMatches(text)) {
      if (_tokens.contains(m[0])) return true;
    }
    for (final m in _wordToken.allMatches(text)) {
      if (_tokens.contains(m[0]!.toLowerCase())) return true;
    }
    return false;
  }

  /// Ein bis vier Etiketten ohne Lösung; mindestens eines stammt wörtlich aus
  /// der Aufgabe.
  List<String> anchors(Iterable<String> wanted) {
    final out = <String>[];
    for (final raw in wanted) {
      final label = Ex.label(raw);
      if (label.isEmpty || out.contains(label)) continue;
      if (LumoExplainGuard.leaks(t, label)) continue;
      out.add(label);
      if (out.length == 4) break;
    }
    if (!out.any(shares)) {
      final extra = _promptWord();
      if (extra != null) {
        if (out.length == 4) out.removeLast();
        out.add(extra);
      }
    }
    if (out.isEmpty) out.add(Ex.label(t.unit));
    return out;
  }

  /// Längstes Inhaltswort der Frage, das die Lösung nicht verrät.
  String? _promptWord() {
    String? best;
    for (final m in _wordToken.allMatches(t.prompt)) {
      final word = m[0]!;
      if (!_tokens.contains(word.toLowerCase())) continue;
      if (LumoExplainGuard.leaks(t, word)) continue;
      if (best == null || word.length > best.length) best = word;
    }
    return best;
  }

  LumoTaskExplanation make({
    required List<String> way,
    required List<String> goal,
    required List<String> s1,
    required List<String> s2,
    required List<String> s3,
    required List<String> check,
    required Iterable<String> anchors,
    ExplainModel? model,
  }) {
    final wayText = way.firstWhere(
      (w) => w.trim().isNotEmpty && w.length <= 44,
      orElse: () => Ex.label(way.last, 44),
    );
    final first = pick(s1);
    final second = _fresh(s2, [first]);
    final third = _fresh(s3, [first, second]);
    return LumoTaskExplanation(
      way: wayText,
      goal: pick(goal),
      steps: [first, second, third],
      check: pick(check),
      anchors: this.anchors(anchors),
      model: model,
    );
  }

  /// Wie [pick], aber nie eine Stufe, die eine frühere nur wiederholt.
  String _fresh(List<String> options, List<String> before) {
    bool repeats(String o) => before.any((b) {
          final x = o.trim(), y = b.trim();
          return x == y || x.startsWith(y) || y.startsWith(x);
        });
    return options.firstWhere(
      (o) => ok(o) && !repeats(o),
      orElse: () => pick(options),
    );
  }
}

/// Die eigentliche Frage einer Aufgabe: bei Texten mit Vorspann der letzte
/// Satz mit Fragezeichen.
String questionOf(String prompt) {
  final line = prompt.trim().split('\n').last.trim();
  final parts = RegExp(r'[^.!?]*[.!?]+').allMatches(line).toList();
  if (parts.length < 2) return line;
  for (final m in parts.reversed) {
    final s = m[0]!.trim();
    if (s.endsWith('?')) return s;
  }
  return line;
}
