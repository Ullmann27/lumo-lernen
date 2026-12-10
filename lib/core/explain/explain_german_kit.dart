import 'explain_text.dart';
import 'lumo_explain_guard.dart';
import 'lumo_explain_model.dart';

/// Gemeinsames Werkzeug für die Deutsch-Erklärungen: Wörter aus der Aufgabe
/// holen, Texte gegen das Verraten der Lösung absichern und die Erklärung
/// zusammensetzen.
abstract final class Gk {
  static final _number = RegExp(r'\d+(?:[.,:]\d+)*');
  static const _letters = 'A-Za-zÄÖÜäöüß';
  static const vowels = 'aeiouäöüyAEIOUÄÖÜY';

  static bool hasPhrase(String text, String phrase) {
    final p = phrase.trim();
    if (p.isEmpty) return false;
    return RegExp(
      '(?<![${_letters}0-9])${RegExp.escape(p)}(?![${_letters}0-9])',
      caseSensitive: false,
    ).hasMatch(text);
  }

  /// Dieselbe Regel wie in der Schutzprüfung: Die Lösung darf nur genannt
  /// werden, wenn im selben Text auch eine andere Antwortkarte steht.
  static bool leaks(ExplainInput t, String text) {
    final answer = t.answer.trim();
    if (answer.isEmpty || t.handwriting) return false;
    final others = [
      for (final c in t.choices)
        if (c.trim().toLowerCase() != answer.toLowerCase()) c.trim(),
    ];
    if (t.choices.length <= 1 && !_number.hasMatch(answer)) return false;
    if (RegExp(r'^\D{0,3}\d').hasMatch(answer)) {
      final inPrompt = {for (final m in _number.allMatches(t.prompt)) m[0]!};
      final shown = {for (final n in _number.allMatches(text)) n[0]!};
      for (final m in _number.allMatches(answer)) {
        final value = m[0]!;
        if (inPrompt.contains(value) || !shown.contains(value)) continue;
        final neutral = others.any(
            (o) => _number.allMatches(o).any((n) => shown.contains(n[0])));
        if (!neutral) return true;
      }
      return false;
    }
    if (hasPhrase(text, answer)) {
      return !others.any((o) => hasPhrase(text, o));
    }
    return false;
  }

  /// Erste Fassung, die nichts verrät und nicht zu lang ist.
  static String pick(ExplainInput t, Object variants) {
    if (variants is String) return variants;
    final list = variants as List<String>;
    for (final v in list) {
      if (v.length <= 230 && !leaks(t, v)) return v;
    }
    return list.last;
  }

  /// Hängt die Antwortkarten an, wenn [text] sonst wie eine Lösung aussähe.
  /// Gedacht für Aufgaben, deren Lösung ein Allerweltswort ist („der“, „du“).
  static String safe(ExplainInput t, String text) {
    if (!leaks(t, text)) return text;
    final cards = t.choices.map(Ex.q).join(', ');
    for (final tail in [' Karten: $cards.', ' ($cards)']) {
      if (text.length + tail.length <= 230) return '$text$tail';
    }
    return text;
  }

  /// Ob [text] ein Inhaltswort oder eine Zahl der Aufgabe nennt.
  static bool shares(ExplainInput t, String text) {
    final tokens = LumoExplainGuard.taskTokens(t);
    for (final m in _number.allMatches(text)) {
      if (tokens.contains(m[0])) return true;
    }
    for (final m in RegExp('[$_letters]{4,}').allMatches(text)) {
      if (tokens.contains(m[0]!.toLowerCase())) return true;
    }
    return false;
  }

  /// Setzt die Erklärung zusammen. Jeder Text darf eine Liste von Fassungen
  /// sein: Die erste, die die Lösung nicht verrät, wird genommen. Mit
  /// [neutral] werden bei Allerweltswörtern als Lösung die Karten angehängt.
  static LumoTaskExplanation build(
    ExplainInput t, {
    required Object way,
    required Object goal,
    required Object s1,
    required Object s2,
    required Object s3,
    required Object check,
    required List<String> anchors,
    ExplainModel? model,
    bool neutral = false,
  }) {
    String text(Object v) => neutral ? safe(t, pick(t, v)) : pick(t, v);
    final labels = <String>[];
    void add(String raw, {bool front = false}) {
      final label = Ex.label(raw);
      if (label.isEmpty || labels.contains(label) || leaks(t, label)) return;
      if (front) {
        labels.insert(0, label);
        if (labels.length > 4) labels.removeLast();
      } else if (labels.length < 4) {
        labels.add(label);
      }
    }

    for (final raw in anchors) {
      add(raw);
    }
    if (!t.handwriting && !labels.any((l) => shares(t, l))) {
      // Mindestens ein Etikett muss aus der Aufgabe stammen.
      final candidates = <String>[
        cardsLabel(t),
        ...Ex.quoted(t.prompt),
        for (final m in RegExp('[$_letters]{4,}').allMatches(t.prompt)) m[0]!,
        for (final c in t.choices) c,
      ];
      for (final c in candidates) {
        final label = Ex.label(c);
        if (label.isNotEmpty && shares(t, label) && !leaks(t, label)) {
          add(c, front: true);
          break;
        }
      }
    }
    if (labels.isEmpty) labels.add(Ex.label(t.unit));
    var name = pick(t, way);
    if (name.length > 44) name = name.substring(0, 44);
    return LumoTaskExplanation(
      way: name,
      goal: text(goal),
      steps: [text(s1), text(s2), text(s3)],
      check: text(check),
      anchors: labels,
      model: model,
    );
  }

  /// Alle Antwortkarten in Anführungszeichen: „A“, „B“ oder „C“.
  static String cardsOder(ExplainInput t) =>
      Ex.oder([for (final c in t.choices) Ex.q(c)]);

  static String cardsUnd(ExplainInput t) =>
      Ex.und([for (final c in t.choices) Ex.q(c)]);

  /// Karten ohne Anführungszeichen, mit Beistrich getrennt.
  static String cardsPlain(ExplainInput t) => t.choices.join(', ');

  /// Etikett mit mindestens zwei Karten, damit es nichts verrät.
  static String cardsLabel(ExplainInput t) {
    var out = '';
    var count = 0;
    for (final c in t.choices) {
      final next = out.isEmpty ? c : '$out · $c';
      if (next.length > 30) break;
      out = next;
      count++;
    }
    return count >= 2 ? out : '';
  }

  static bool isVowel(String ch) => ch.isNotEmpty && vowels.contains(ch);

  static String lowerFirst(String s) =>
      s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);

  /// Wörter eines Satzes ohne Satzzeichen.
  static List<String> words(String sentence) => [
        for (final m in RegExp('[${_letters}0-9]+').allMatches(sentence)) m[0]!,
      ];

  /// Sätze eines kurzen Textes.
  static List<String> sentences(String text) => [
        for (final m in RegExp(r'[^.!?]+[.!?]+[“"]?').allMatches(text))
          m[0]!.trim(),
      ].where((s) => s.isNotEmpty).toList();

  static const articles = <String>{
    'der', 'die', 'das', 'den', 'dem', 'des', 'ein', 'eine', 'einen',
    'einem', 'einer', 'eines',
  };

  /// Anzahl der Selbstlaut-Gruppen (au, ei, eu, ie … zählen als eine).
  static int vowelGroups(String word) {
    final w = word.toLowerCase();
    var count = 0;
    var i = 0;
    const pairs = ['au', 'ei', 'eu', 'äu', 'ie', 'ai', 'aa', 'ee', 'oo'];
    while (i < w.length) {
      if (isVowel(w[i])) {
        count++;
        if (i + 1 < w.length && pairs.contains(w.substring(i, i + 2))) i++;
      }
      i++;
    }
    return count;
  }
}
