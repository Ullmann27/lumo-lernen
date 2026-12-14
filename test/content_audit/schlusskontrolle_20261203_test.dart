// Schlusskontrolle 03.12.2026 (HOST-E1): kleine, belegte Korrekturen.
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';
import 'package:lumo_lernen/core/task_hint_service.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_nachhilfe.dart';

LumoTask _task(String subject, String unit, String prompt, List<String> choices,
        String answer,
        {int grade = 2}) =>
    LumoTask(
        id: 't',
        grade: grade,
        subject: subject,
        unit: unit,
        prompt: prompt,
        choices: choices,
        answer: answer,
        explanation: '');

void main() {
  const hints = TaskHintService();

  test('Englisch: Mama und Mutter, Papa und Vater sind nie zwei richtige Antworten',
      () {
    for (var grade = 1; grade <= 4; grade++) {
      final factory = ExerciseFactory(seed: 300 + grade);
      for (var i = 0; i < 1500; i++) {
        final task =
            factory.next(grade: grade, subject: 'Englisch', unit: 'Familie');
        final choices = task.choices.toSet();
        final reason = '${task.prompt} ${task.choices}';
        // Zwei Ablenker nebeneinander stören nicht; neben der Lösung wären
        // es zwei richtige Antworten.
        for (final pair in const [
          {'Mama', 'Mutter'},
          {'Papa', 'Vater'},
        ]) {
          expect(pair.contains(task.answer) && choices.containsAll(pair),
              isFalse,
              reason: reason);
        }
      }
    }
  });

  test('Silbenrätsel: einsilbige Wörter heißen „das ist 1 Silbe“', () {
    final factory = ExerciseFactory(seed: 9);
    var einsilbig = 0;
    for (var i = 0; i < 400; i++) {
      final task =
          factory.next(grade: 1, subject: 'Deutsch', unit: 'Silbenrätsel');
      expect(task.explanation, isNot(contains('sind 1 Silbe')));
      if (task.answer == '1') {
        einsilbig++;
        expect(task.explanation, contains('das ist 1 Silbe.'));
      }
    }
    expect(einsilbig, greaterThan(0));
  });

  test('Nachhilfe: Bei Minus spricht die Rückmeldung vom Minus', () {
    const tutor = LumoNachhilfe();
    for (final aufgabe in [
      NachhilfeAufgabe.subtraktion(13, 5)!,
      NachhilfeAufgabe.subtraktionBis100(62, 25)!,
    ]) {
      final fehler = tutor.erkenneFehler(aufgabe, aufgabe.a + aufgabe.b);
      expect(fehler, NachhilfeFehlermuster.rechenzeichen);
      final text = tutor.rueckmeldungFuer(aufgabe, fehler, aufgabe.a + aufgabe.b);
      expect(text, 'Schau aufs Zeichen: Minus heißt, es kommt etwas weg.');
    }
    final plus = NachhilfeAufgabe.addition(8, 5)!;
    expect(
        tutor.rueckmeldungFuer(plus, NachhilfeFehlermuster.rechenzeichen, 3),
        NachhilfeFehlermuster.rechenzeichen.rueckmeldung);
  });

  test('Rechtschreibung: Doppelmitlaut bekommt die Regel, nicht den Anlaut', () {
    final task = _task(
        'Rechtschreibung',
        'Doppelmitlaut',
        'Lumo ist freundlich und ___.\nWelche Schreibweise passt in die Lücke?',
        ['net', 'nettt', 'nett'],
        'nett');
    for (var level = 1; level <= 3; level++) {
      final text = hints.explain(task, level: level);
      expect(text, isNot(contains('ersten Laut')), reason: text);
      expect(text, contains('Selbstlaut'), reason: text);
      expect(text.toLowerCase(), isNot(contains('nett')), reason: text);
    }
    final ohneRegel = _task('Rechtschreibung', 'Doppelmitlaut',
        'Welches Wort passt?', ['a', 'b'], 'a');
    expect(hints.explain(ohneRegel), contains('kurzen Selbstlaut'));
  });

  test('dass oder das: Tipp nennt die Ersatzprobe und nicht die Lösung', () {
    final task = _task(
        'Deutsch',
        'dass oder das',
        'Welches Wort passt? „Paul erklärt, ___ er den Ball verloren hat.“',
        ['das', 'daß', 'dass'],
        'dass',
        grade: 4);
    final text = hints.explain(task);
    expect(text, contains('Ersatzprobe'));
    expect(text, contains('„dieses“ oder „welches“'));
    expect(RegExp(r'\bdass\b').hasMatch(text), isFalse, reason: text);
  });

  test('Tipp 3 schickt bei großen Zahlen nicht „137 Schritte weiter“', () {
    for (final entry in {
      'Schriftlich: 406 + 141 = ?': '547',
      '37 + 25 = ?': '62',
      'Schriftlich: 506 - 171 = ?': '335',
      '62 - 25 = ?': '37',
    }.entries) {
      final text = hints.explain(
          _task('Mathematik', 'Rechnen', entry.key, const [], entry.value,
              grade: 3),
          level: 3);
      expect(text, isNot(contains('Schritte weiter')), reason: text);
      expect(text, isNot(contains('Gehe auch diese zurück')), reason: text);
    }
    // Der Zehnerübergang mit kleinem Rest bleibt wie bisher.
    expect(
        hints.explain(
            _task('Mathematik', 'Plus bis 20', '8 + 5 = ?', const [], '13',
                grade: 1),
            level: 3),
        contains('Von 8 bis 10 fehlen 2'));
    expect(
        hints.explain(
            _task('Mathematik', 'Minus bis 20', '13 - 5 = ?', const [], '8',
                grade: 1),
            level: 3),
        contains('Gehe von 13 zuerst 3 Schritte bis 10 zurück'));
  });
}
