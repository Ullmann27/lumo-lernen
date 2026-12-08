/// Child-facing German narration. Never uses the answer, answer options,
/// profile details or a model to rewrite a prompt.
abstract final class LumoTaskNarration {
  /// The general voice catalog ignores punctuation. Validate its resolved
  /// recordings again with arithmetic/comparison signs kept significant.
  static bool matchesRecording(String candidate, Iterable<String> clipTexts) =>
      _spokenKey(candidate) == _spokenKey(clipTexts.join(' '));

  static String _spokenKey(String text) => text
      .toLowerCase()
      .replaceAll('−', '-')
      .replaceAll('×', '*')
      .replaceAll('·', '*')
      .replaceAll('÷', '/')
      .replaceAllMapped(RegExp(r'(?<=\d)[,.](?=\d)'), (_) => ' decimal ')
      .replaceAllMapped(RegExp(r'(?<=\d)\s*([-+*/:<>=])\s*(?=\d|\?)'),
          (match) => ' operator${match.group(1)!.codeUnitAt(0)} ')
      .replaceAll(RegExp(r'[^a-z0-9äöüß]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static const twinIntro = 'Jetzt probierst du eine ähnliche Aufgabe allein.';

  static String read(String prompt, {bool twin = false}) {
    final text = prompt.trim();
    if (text.isEmpty || !twin) return text;
    return '$twinIntro $text';
  }

  static final _arithmetic = RegExp(
    r'^([0-9]+)\s*([+\-−×·*:÷])\s*([0-9]+)\s*=\s*\?$',
  );

  /// Match existing studio recordings without treating wording from an
  /// unrelated task as interchangeable. Only bare, unambiguous expressions.
  static List<String> recordingAlternatives(String prompt,
      {bool twin = false}) {
    final original = read(prompt, twin: twin);
    if (twin) return [original];
    final m = _arithmetic.firstMatch(original);
    if (m == null) return [original];
    final a = m.group(1), b = m.group(3);
    return [
      original,
      switch (m.group(2)) {
        '+' => '$a plus $b - wie viel ist das?',
        '-' || '−' => '$a minus $b. Wie viele bleiben?',
        '×' || '·' || '*' => '$a mal $b. Wie viel ist das?',
        ':' || '÷' => '$a geteilt durch $b. Wie viel ist das?',
        _ => original,
      },
    ];
  }

  static String retry(
    String prompt, {
    required String unit,
    required int attempt,
  }) {
    final text = prompt.trim();
    if (text.isEmpty) return text;
    final expression = _arithmetic.firstMatch(text);
    if (expression != null && attempt <= 1) {
      final a = expression.group(1);
      final b = expression.group(3);
      return switch (expression.group(2)) {
        '+' => 'Wenn du zu $a noch $b dazuzählst, wie viele sind es zusammen?',
        '-' ||
        '−' =>
          'Wenn du von $a genau $b wegnimmst, wie viele bleiben übrig?',
        '×' ||
        '·' ||
        '*' =>
          'Stell dir $a Gruppen mit je $b vor. Wie viele sind es zusammen?',
        ':' ||
        '÷' =>
          'Verteile $a gleichmäßig auf $b Gruppen. Wie viele kommen in jede Gruppe?',
        _ => text,
      };
    }
    final key = unit.toLowerCase();
    final guide = switch (key) {
      _ when key.contains('silben') => attempt.isOdd
          ? 'Sprich das Wort langsam und klatsche bei jeder Silbe.'
          : 'Wo hörst du den nächsten Wortteil?',
      _
          when key.contains('textaufgabe') ||
              key.contains('sachaufgabe') ||
              key.contains('rechengeschichte') =>
        attempt.isOdd
            ? 'Welche Angaben brauchst du für die Rechnung?'
            : 'Was sollst du am Ende herausfinden?',
      _ => attempt.isOdd
          ? 'Worauf kommt es hier an? Schau noch einmal auf die Frage.'
          : 'Was sollst du genau herausfinden?',
    };
    return '$guide $text';
  }

  static String praise({required String unit, required bool alone}) {
    if (!alone) return '';
    final key = unit.toLowerCase();
    return switch (key) {
      _ when key.contains('silben') => 'Richtig! Du hast die Silben erkannt.',
      _ when key.contains('reim') => 'Genau, diese Wörter reimen sich.',
      _ when key.contains('einmaleins') =>
        'Genau, das Ergebnis der Malaufgabe stimmt.',
      _ when key.startsWith('plus bis') =>
        'Richtig, du hast die Zahlen zusammengezählt.',
      _ when key.startsWith('minus bis') =>
        'Richtig, du hast den Unterschied gefunden.',
      _ => '',
    };
  }
}
