import 'lumo_explain_model.dart';

/// Prüft eine Erklärung, bevor ein Kind sie sieht: Form, Bezug zur Aufgabe und
/// vor allem, dass kein Text die Lösung verrät. Dieselben Regeln laufen in den
/// Tests über den ganzen Aufgabenkatalog.
abstract final class LumoExplainGuard {
  static const maxText = 230;
  static const minText = 18;

  /// Sätze, die zu jeder Aufgabe passen würden und deshalb nichts erklären.
  static const boilerplate = <String>[
    'Probiere jede Antwort einzeln',
    'Schließe zuerst eine unpassende Antwort aus',
    'Achte auf die Stelle, nach der gefragt wird',
    'Vergleiche jede Möglichkeit mit dem, was du',
    'Lies, was genau gesucht wird',
    'entscheidenden Wort in der Frage',
  ];

  static final _number = RegExp(r'\d+(?:[.,:]\d+)*');
  static final _reveal = RegExp(
    r'(lösung|antwort|ergebnis)\s+(ist|lautet|heißt)\b|\brichtig ist\b',
    caseSensitive: false,
  );

  static bool safe(ExplainInput task, LumoTaskExplanation e) =>
      problems(task, e).isEmpty;

  /// Leere Liste heißt: Die Erklärung darf gezeigt werden.
  static List<String> problems(ExplainInput task, LumoTaskExplanation e) {
    final out = <String>[];
    if (e.steps.length != 3) out.add('steps: genau drei Stufen nötig');
    final texts = <String, String>{
      'goal': e.goal,
      for (var i = 0; i < e.steps.length; i++) 'step${i + 1}': e.steps[i],
      'check': e.check,
    };
    for (final entry in texts.entries) {
      final text = entry.value.trim();
      if (text.length < minText) out.add('${entry.key}: zu kurz');
      if (text.length > maxText) {
        out.add('${entry.key}: ${text.length} Zeichen, höchstens $maxText');
      }
      for (final phrase in boilerplate) {
        if (text.contains(phrase)) out.add('${entry.key}: Floskel „$phrase“');
      }
      if (_reveal.hasMatch(text)) out.add('${entry.key}: nennt eine Lösung');
      final leak = _leak(task, text);
      if (leak != null) out.add('${entry.key}: $leak');
    }
    for (var i = 0; i < e.steps.length; i++) {
      for (var j = i + 1; j < e.steps.length; j++) {
        final a = e.steps[i].trim(), b = e.steps[j].trim();
        if (a == b || b.startsWith(a) || a.startsWith(b)) {
          out.add('step${i + 1}/step${j + 1}: keine neue Stufe');
        }
      }
    }
    if (e.way.trim().isEmpty || e.way.length > 44) {
      out.add('way: 1 bis 44 Zeichen');
    }
    // Der Name des Wegs steht auf der Tafel, also gilt auch für ihn:
    // keine Lösung.
    final wayLeak = _leak(task, e.way);
    if (wayLeak != null) out.add('way: $wayLeak');
    if (e.anchors.isEmpty || e.anchors.length > 4) {
      out.add('anchors: ein bis vier Etiketten');
    }
    for (final anchor in e.anchors) {
      if (anchor.trim().isEmpty || anchor.length > 30) {
        out.add('anchor „$anchor“: 1 bis 30 Zeichen');
      }
      final leak = _leak(task, anchor);
      if (leak != null) out.add('anchor „$anchor“: $leak');
    }
    final tokens = taskTokens(task);
    // Aufgaben wie „Wie spät ist es?“ tragen ihre Angaben im Bild, nicht im
    // Text. Dort gibt es nichts, worauf sich ein Etikett beziehen könnte.
    if (_tokensOf(task.prompt).length >= 2) {
      final related = texts.values.where((t) => _shares(t, tokens)).length;
      if (related < 2) {
        out.add('bezug: nur $related von ${texts.length} Texten nennen etwas '
            'aus der Aufgabe');
      }
      if (!e.anchors.any((a) => _shares(a, tokens))) {
        out.add('bezug: kein Etikett stammt aus der Aufgabe');
      }
    }
    return out;
  }

  static final _word = RegExp(r'[A-Za-zÄÖÜäöüß]{4,}');
  static const _stop = <String>{
    'welche', 'welcher', 'welches', 'welchen', 'wort', 'wörter', 'zahl',
    'zahlen', 'aufgabe', 'finde', 'wähle', 'richtige', 'richtig', 'passt',
    'nicht', 'viele', 'mehr', 'eine', 'einen', 'einer', 'einem', 'dieser',
    'diese', 'dieses', 'oder', 'sind', 'wird', 'heißt', 'kommt', 'nach',
    'dann', 'noch', 'schau', 'bild', 'lumo', 'fips', 'sagt', 'zeigt',
    'gehört', 'gehören', 'lücke', 'fehlt', 'schreibe', 'rechne', 'sich',
    'auch', 'hier', 'dort', 'wenn', 'dass', 'aber', 'kann', 'macht', 'machen',
    'hast', 'habe', 'haben', 'wurde', 'ihre', 'seine', 'unter', 'über',
    'bedeutet', 'deutsch', 'englisch', 'englische', 'satz', 'sätze',
  };

  /// Zahlen und Inhaltswörter der Aufgabe samt Antwortkarten.
  static Set<String> taskTokens(ExplainInput task) =>
      _tokensOf('${task.prompt} ${task.choices.join(' ')}');

  static Set<String> _tokensOf(String source) {
    return {
      for (final m in _number.allMatches(source)) m[0]!,
      for (final m in _word.allMatches(source))
        if (!_stop.contains(m[0]!.toLowerCase())) m[0]!.toLowerCase(),
    };
  }

  static bool _shares(String text, Set<String> tokens) {
    for (final m in _number.allMatches(text)) {
      if (tokens.contains(m[0])) return true;
    }
    for (final m in _word.allMatches(text)) {
      if (tokens.contains(m[0]!.toLowerCase())) return true;
    }
    return false;
  }

  static bool _hasPhrase(String text, String phrase) {
    final p = phrase.trim();
    if (p.isEmpty) return false;
    final pattern = RegExp(
      '(?<![A-Za-zÄÖÜäöüß0-9])${RegExp.escape(p)}(?![A-Za-zÄÖÜäöüß0-9])',
      caseSensitive: false,
    );
    return pattern.hasMatch(text);
  }

  /// Ob [text] die Lösung von [task] verraten würde.
  static bool leaks(ExplainInput task, String text) =>
      _leak(task, text) != null || _reveal.hasMatch(text);

  /// Grund, warum [text] die Lösung verrät, oder null.
  static String? _leak(ExplainInput task, String text) {
    final answer = task.answer.trim();
    if (answer.isEmpty || task.handwriting) return null;
    final others = [
      for (final c in task.choices)
        if (c.trim().toLowerCase() != answer.toLowerCase()) c.trim(),
    ];
    // Schreib- und Nachspuraufgaben haben nur „Fertig“ als Karte.
    if (task.choices.length <= 1 && !_number.hasMatch(answer)) return null;
    final numeric = RegExp(r'^\D{0,3}\d').hasMatch(answer);
    if (numeric) {
      final inPrompt = {
        for (final m in _number.allMatches(task.prompt)) m[0]!,
      };
      for (final m in _number.allMatches(answer)) {
        final value = m[0]!;
        if (inPrompt.contains(value)) continue;
        final shown = {for (final n in _number.allMatches(text)) n[0]!};
        if (!shown.contains(value)) continue;
        // Alle Antwortkarten neutral nebeneinander zu nennen verrät nichts.
        final neutral = others.any((o) =>
            _number.allMatches(o).any((n) => shown.contains(n[0])));
        if (!neutral) return 'nennt die Lösung $value';
      }
      return null;
    }
    if (_hasPhrase(text, answer)) {
      final neutral = others.any((o) => _hasPhrase(text, o));
      if (!neutral) return 'nennt die Lösung „$answer“';
    }
    return null;
  }
}
