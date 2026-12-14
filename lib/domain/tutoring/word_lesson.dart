import 'principle_lesson.dart';

class WordLesson implements PrincipleLesson {
  const WordLesson._(this.parts);
  final List<String> parts;
  static WordLesson? read(
      String prompt, String answer, Map<String, Object?> data) {
    final word = data['word'], raw = data['syllables'];
    if (word is! String ||
        raw is! List ||
        raw.length < 2 ||
        raw.length > 6 ||
        raw.any((s) => s is! String || s.trim().isEmpty) ||
        raw.join() != word ||
        !prompt.toLowerCase().contains('silben') ||
        !prompt.contains(word) ||
        int.tryParse(answer) != raw.length) {
      return null;
    }
    return WordLesson._(List<String>.unmodifiable(raw));
  }

  @override
  String get expression => parts.join();
  @override
  String get topic => 'Silben hören und klatschen';
  @override
  WordLesson get example => parts.length == 2
      ? const WordLesson._(['Ba', 'na', 'ne'])
      : const WordLesson._(['Ha', 'se']);
  @override
  String line(int step) => [
        'Sprich das Wort mit mir. $expression.',
        'Jetzt ganz langsam. ${parts.join(". ")}. Klatsche einmal zu jedem Teil.',
        'Ich habe ${parts.length} Mal geklatscht. $expression hat ${parts.length} Silben.',
      ][step];
  @override
  String ask(int step) => step == 0
      ? 'Jetzt du! Sag $expression langsam. Welchen Teil hörst du zuerst?'
      : 'Und welchen Teil hörst du ganz am Ende?';
  List<String> options(int step) => <String>{
        ...parts,
        if (parts.toSet().length == 1) 'lo',
        'mu',
        'sa'
      }.take(parts.toSet().length + 1).toList()
        ..sort();
  @override
  int target(int step) =>
      options(step).indexOf(step == 0 ? parts.first : parts.last);
  @override
  List<int> choices(int step) => List.generate(options(step).length, (i) => i);
  @override
  String label(int step, int choice) => options(step)[choice];
  @override
  String repair(int step, int choice, int attempts) => attempts == 1
      ? 'Hör noch einmal hin. ${parts.join(". ")}. Achte auf den ${step == 0 ? "ersten" : "letzten"} Teil.'
      : 'Klatsche mit. Der goldene Teil ist ${step == 0 ? parts.first : parts.last}.';
  @override
  String get handoff =>
      'Prima! Sprich $expression noch einmal. Klatsche bei jeder Silbe und trag die Anzahl bei deiner Aufgabe ein.';
}
