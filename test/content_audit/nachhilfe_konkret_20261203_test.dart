// HOST-E2 (03.12.2026): Die Fälle aus der Schlusskontrolle, bei denen die
// Hilfe nur allgemein blieb. Jetzt: drei verschiedene Stufen mit den Zahlen
// und Wörtern der Aufgabe, nie mit der Lösung.
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/german_task_templates.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';
import 'package:lumo_lernen/core/task_hint_service.dart';

LumoTask _task(String subject, String unit, String prompt, String answer,
        {int grade = 2}) =>
    LumoTask(
        id: 't',
        grade: grade,
        subject: subject,
        unit: unit,
        prompt: prompt,
        choices: const <String>[],
        answer: answer,
        explanation: '');

const _hints = TaskHintService();

List<String> _stufen(LumoTask task) =>
    [for (var l = 1; l <= 3; l++) _hints.explain(task, level: l)];

/// Drei verschiedene Tipps; keiner hängt nur einen Satz an den vorigen an,
/// keiner enthält den alten Ausweichsatz, keiner nennt die Lösung als Zahl
/// oder Wort.
void _pruefeSteigerung(LumoTask task, {String? loesung}) {
  final s = _stufen(task);
  expect(s.toSet(), hasLength(3), reason: task.prompt);
  expect(s[1].startsWith(s[0]), isFalse, reason: s[1]);
  expect(s[2].startsWith(s[0]), isFalse, reason: s[2]);
  for (final tipp in s) {
    expect(tipp, isNot(contains('Probiere jede Antwort einzeln')));
    expect(tipp, isNot(contains('Schließe zuerst eine unpassende Antwort aus')));
    final wort = loesung ?? task.answer;
    expect(RegExp('(?<![\\wäöüÄÖÜß])${RegExp.escape(wort)}(?![\\wäöüÄÖÜß])').hasMatch(tipp),
        isFalse,
        reason: 'Lösung „$wort“ steht im Tipp: $tipp');
  }
}

void main() {
  group('M10 schriftliches Rechnen', () {
    final plus = _task('Mathematik', 'Schriftliche Addition',
        'Schriftlich: 628 + 84 = ?', '712', grade: 3);
    final minus = _task('Mathematik', 'Schriftliche Subtraktion',
        'Schriftlich: 506 − 171 = ?', '335', grade: 3);

    test('Tipps führen durch das Verfahren: Einer zuerst, dann merken', () {
      _pruefeSteigerung(plus);
      final s = _stufen(plus);
      expect(s[0], contains('untereinander'));
      expect(s[0], contains('Einern'));
      expect(s[1], contains('8 + 4'));
      expect(s[1], contains('merk dir 1'));
      expect(s[2], contains('2 + 8 und die gemerkte 1'));
      _pruefeSteigerung(minus);
      final m = _stufen(minus);
      expect(m[1], contains('von 1 bis 6'));
      expect(m[2], contains('Ergänze bis 10'));
    });

    test('ohne Übertrag wird kein Merken behauptet', () {
      final s = _stufen(_task('Mathematik', 'Schriftliche Addition',
          'Schriftlich: 406 + 141 = ?', '547', grade: 3));
      expect(s[1], contains('nichts merken'));
      expect(s[2], isNot(contains('gemerkte')));
    });

    test('vergessener Übertrag wird erkannt und benannt', () {
      expect(_hints.mistakeTurn(plus, '702'), contains('merkst dir 1'));
      expect(_hints.mistakeTurn(plus, '612'), contains('merkst dir 1'));
      expect(_hints.mistakeTurn(minus, '435'), contains('merkst du dir 1'));
      expect(_hints.mistakeTurn(plus, '712'), isNull);
      expect(_hints.mistakeTurn(plus, '999'), isNull);
    });
  });

  group('M14 Rückmeldesatz im Übungsablauf', () {
    test('Plus, Minus und Einmaleins: Satz zur erkannten Verwechslung', () {
      final plus = _task('Mathematik', 'Plus bis 20', '6 + 8 = ?', '14');
      expect(_hints.mistakeTurn(plus, '10'), contains('noch 4'));
      expect(_hints.mistakeTurn(plus, '2'), contains('Plus heißt'));
      expect(
          _hints.mistakeTurn(
              _task('Mathematik', 'Minus bis 20', '15 − 7 = ?', '8'), '22'),
          contains('Minus heißt'));
      expect(
          _hints.mistakeTurn(
              _task('Mathematik', 'Einmaleins', '6 × 7 = ?', '42'), '13'),
          contains('Mal heißt'));
    });

    test('kein Satz bei richtiger, unbekannter oder fachfremder Antwort', () {
      final plus = _task('Mathematik', 'Plus bis 20', '6 + 8 = ?', '14');
      expect(_hints.mistakeTurn(plus, '14'), isNull);
      expect(_hints.mistakeTurn(plus, 'Hund'), isNull);
      expect(
          _hints.mistakeTurn(
              _task('Deutsch', 'Reime', 'Was reimt sich auf Herd?', 'Pferd'),
              'Hand'),
          isNull);
    });

    test('der Satz nennt das Ergebnis nicht', () {
      for (var a = 2; a <= 9; a++) {
        for (var b = 2; b <= 9; b++) {
          for (final zeichen in ['+', '×']) {
            final r = zeichen == '+' ? a + b : a * b;
            final task = _task('Mathematik', 'x', '$a $zeichen $b = ?', '$r');
            for (final falsch in [r - 1, r + 1, r - 10, r + 10, a + b, (a - b).abs(), a * b]) {
              if (falsch == r || falsch < 0) continue;
              final satz = _hints.mistakeTurn(task, '$falsch');
              if (satz == null) continue;
              expect(RegExp('(?<!\\d)$r(?!\\d)').hasMatch(satz), isFalse,
                  reason: '$a $zeichen $b, Kind $falsch: $satz');
            }
          }
        }
      }
    });
  });

  test('M11 Bruchteil von einer Zahl: in gleiche Teile teilen', () {
    final viertel = _task('Mathematik', 'Brüche Vorbereitung',
        'Was ist ein Viertel von 32?', '8', grade: 3);
    // Die Viererreihe darf an der 8 vorbeizählen, aber kein Tipp sagt, dass
    // 8 herauskommt. Mit 36 (Lösung 9) prüft die strenge Regel jede Stufe.
    _pruefeSteigerung(_task('Mathematik', 'Brüche Vorbereitung',
        'Was ist ein Viertel von 36?', '9', grade: 3));
    final s = _stufen(viertel);
    expect(s.toSet(), hasLength(3));
    for (final tipp in s) {
      expect(tipp, isNot(contains('= 8')));
      expect(tipp, isNot(contains('sind 8')));
    }
    expect(s[0], contains('Teile 32 in 4 gleich große Teile'));
    expect(s[1], contains('32 : 4'));
    expect(s[2], contains('4er-Schritten bis 32'));
    final haelfte = _task('Mathematik', 'Halbieren',
        'Was ist die Hälfte von 36?', '18');
    _pruefeSteigerung(haelfte);
    expect(_stufen(haelfte)[2], contains('30 und 6'));
  });

  group('M9 echte Steigerung', () {
    test('Uhrzeit: erst Stundenzeiger, dann Minutenzeiger in Fünferschritten',
        () {
      final uhr = _task('Mathematik', 'Uhrzeit', 'Wie spät ist es?', '11:15 Uhr');
      _pruefeSteigerung(uhr);
      final s = _stufen(uhr);
      expect(s[1], contains('kurze'));
      expect(s[1], contains('schon vorbei'));
      expect(s[2], contains('Er steht auf der 3'));
      expect(s[2], contains('Fünferschritten'));
      expect(s.join(' '), isNot(contains('11')));
      expect(_hints.mistakeTurn(uhr, '11:03 Uhr'), contains('5 Minuten'));
      expect(_hints.mistakeTurn(uhr, '12:15 Uhr'), contains('kurzen'));
      expect(_hints.mistakeTurn(uhr, '3:55 Uhr'), contains('vertauscht'));
      expect(_hints.mistakeTurn(uhr, '11:30 Uhr'), isNull);
    });

    test('Geld wechseln: in Schritten zählen, Schritte statt Euro zählen', () {
      final geld = _task('Mathematik', 'Geld wechseln',
          'Wie viele 2-€-Münzen ergeben 14 €?', '7 Münzen');
      _pruefeSteigerung(geld, loesung: '7');
      final s = _stufen(geld);
      expect(s[1], contains('2er-Schritten bis 14'));
      expect(s[2], contains('Wie oft passt 2 in 14'));
      _pruefeSteigerung(
          _task('Mathematik', 'Geld wechseln',
              'Wie viele 1-€-Münzen ergeben 9 €?', '9 Münzen'),
          loesung: '9 Münzen');
    });

    test('Umfang: vier Seiten, Zwischenschritt ist der halbe Weg', () {
      final umfang = _task('Mathematik', 'Umfang',
          'Ein Rechteck ist 17 cm lang und 4 cm breit. Wie groß ist der Umfang?',
          '42 cm', grade: 3);
      _pruefeSteigerung(umfang, loesung: '42');
      final s = _stufen(umfang);
      expect(s[1], contains('zwei mit 17 cm und zwei mit 4 cm'));
      expect(s[2], contains('17 + 4 = 21'));
      expect(s[2], contains('halbe Weg'));
      expect(_hints.mistakeTurn(umfang, '21 cm'), contains('vier Seiten'));
      expect(_hints.mistakeTurn(umfang, '68 cm'), contains('Fläche'));
      expect(_hints.mistakeTurn(umfang, '38 cm'), isNull);
    });

    test('Fläche: mal statt plus, Verwechslung mit dem Umfang wird benannt',
        () {
      final flaeche = _task('Mathematik', 'Flächeninhalt',
          'Ein Rechteck ist 9 cm lang und 8 cm breit. Wie groß ist der Flächeninhalt?',
          '72 cm²', grade: 4);
      _pruefeSteigerung(flaeche, loesung: '72');
      final s = _stufen(flaeche);
      expect(s[1], contains('8 Reihen'));
      expect(s[1], contains('zusammenzählst'));
      expect(s[2], contains('9 · 8'));
      expect(_hints.mistakeTurn(flaeche, '17 cm²'), contains('Länge mal Breite'));
      expect(_hints.mistakeTurn(flaeche, '34 cm²'), contains('Umfang'));
    });

    test('Artikel, Mehrzahl, Zeitformen, Reime: mit dem Wort der Aufgabe', () {
      final artikel =
          _task('Deutsch', 'Artikel', 'Welcher Artikel passt zu Stift?', 'der');
      final a = _stufen(artikel);
      expect(a.toSet(), hasLength(3));
      expect(a[1], contains('„der Stift“, „die Stift“, „das Stift“'));
      expect(a[2], contains('„ein Stift“ oder „eine Stift“'));
      expect(a[2], isNot(contains('heißt es „der“')));

      final mehrzahl = _task('Deutsch', 'Einzahl und Mehrzahl',
          'Wie heißt die Mehrzahl von „die Hand“?', 'die Hände');
      _pruefeSteigerung(mehrzahl, loesung: 'Hände');
      expect(_stufen(mehrzahl)[1], contains('„Hand“'));
      expect(_stufen(mehrzahl)[2], contains('ä, ö, ü'));

      final zeit = _task('Deutsch', 'Zeitformen',
          'Wie heißt „spielen“ in der Mitvergangenheit (Präteritum)? Er …',
          'spielte', grade: 3);
      _pruefeSteigerung(zeit);
      final z = _stufen(zeit);
      expect(z[0], contains('„spielen“'));
      expect(z[1], contains('ge-'));
      expect(z[2], contains('-te'));

      final reim =
          _task('Deutsch', 'Reime', 'Was reimt sich auf Herd?', 'Pferd', grade: 1);
      _pruefeSteigerung(reim);
      expect(_stufen(reim)[1], contains('„Herd – …“'));
      expect(_stufen(reim)[2], contains('„-erd“'));
      expect(
          _stufen(_task('Deutsch', 'Reime', 'Was reimt sich auf Kanne?', 'Tanne'))[2],
          contains('„-anne“'));
    });
  });

  test('Zehner und Einer: Tipp 3 nennt weder Zehner- noch Einerzahl', () {
    final zehner =
        _task('Mathematik', 'Zehner und Einer', 'Wie viele Zehner hat 57?', '5');
    final einer =
        _task('Mathematik', 'Zehner und Einer', 'Wie viele Einer hat 57?', '7');
    for (final task in [zehner, einer]) {
      final tipp = _hints.explain(task, level: 3);
      expect(tipp, contains('Zehnerschritten'));
      expect(tipp, isNot(contains('5 Zehner')));
      expect(tipp, isNot(contains('7 einzelne')));
      expect(tipp, isNot(contains('einzelnen 7')));
      expect(RegExp(r'(?<!\d)[57](?!\d)').hasMatch(tipp), isFalse, reason: tipp);
      expect(_stufen(task).toSet(), hasLength(3));
    }
  });

  group('M15 Erklärtexte Deutsch', () {
    test('die Erklärung nennt das Wort der Aufgabe', () {
      String e(String prompt, String answer, String allgemein) =>
          konkreteDeutschErklaerung(
              prompt: prompt, answer: answer, explanation: allgemein);
      expect(e('Was reimt sich auf Kanne?', 'Tanne', 'Reimwörter klingen am Ende gleich.'),
          contains('Kanne – Tanne'));
      expect(
          e('Wie heißt die Mehrzahl von „der Ball“?', 'die Bälle',
              'Die Mehrzahl sagt: mehr als eines.'),
          'Ein Ball, viele Bälle: In der Mehrzahl heißt es „die Bälle“.');
      expect(
          e('Wie heißt „finden“ in der Mitvergangenheit (Präteritum)? Er …', 'fand',
              'Die Mitvergangenheit (Präteritum) erzählt von früher: Er ging, er lief, er sah.'),
          contains('Aus „finden“ wird „er fand“'));
      expect(e('Unbekannte Form', 'x', 'Reimwörter klingen am Ende gleich.'),
          'Reimwörter klingen am Ende gleich.');
      expect(e('Was reimt sich auf Kanne?', 'Tanne', 'Eigene Erklärung.'),
          'Eigene Erklärung.');
    });

    test('erzeugte Aufgaben tragen ihr Wort in der Erklärung', () {
      const einheiten = {
        'Reime': 1,
        'Einzahl und Mehrzahl': 2,
        'Gegenteile': 2,
        'Synonyme': 3,
        'Zeitformen': 3,
        'Verbformen': 3,
      };
      einheiten.forEach((unit, grade) {
        final factory = ExerciseFactory(seed: 77);
        for (var i = 0; i < 60; i++) {
          final task =
              factory.next(grade: grade, subject: 'Deutsch', unit: unit);
          if (task.unit != unit) continue;
          final kern = task.answer.replaceFirst(RegExp(r'^(der|die|das) '), '');
          expect(task.explanation, contains(kern),
              reason: '$unit: ${task.prompt} → ${task.explanation}');
        }
      });
    });
  });
}
