import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_nachhilfe.dart';

/// Weitere Einmaleins-Wege (Auftrag 2026-12-01): Verdoppeln (4 · 6 über
/// 2 · 6) und Zehnerreihe minus (8 · 9 = 8 · 10 − 8). Die bisherigen Wege
/// bleiben Standard und kommen zuerst.
void main() {
  const tutor = LumoNachhilfe();
  NachhilfeAufgabe mal(int a, int b) => NachhilfeAufgabe.mal(a, b)!;

  List<int> fragen(NachhilfePlan p) => [
        for (final s in p.schritte)
          if (s.frage != null) s.frage!,
      ];

  group('Wege: beide da, der bisherige zuerst', () {
    test('4 · 6: Kernaufgabe zuerst, Verdoppeln danach', () {
      final wege = tutor.wegeFuer(mal(4, 6));
      expect(wege.first, NachhilfeWeg.kernaufgabe);
      expect(wege, contains(NachhilfeWeg.malVerdoppeln));
      expect(wege.indexOf(NachhilfeWeg.kernaufgabe),
          lessThan(wege.indexOf(NachhilfeWeg.malVerdoppeln)));
      // Bisherige Wege unverändert vorne.
      expect(wege.take(3).toList(), [
        NachhilfeWeg.kernaufgabe,
        NachhilfeWeg.punktefeld,
        NachhilfeWeg.tauschen,
      ]);
    });

    test('8 · 9: Kernaufgabe zuerst, Zehnerreihe-minus danach', () {
      final wege = tutor.wegeFuer(mal(8, 9));
      expect(wege.first, NachhilfeWeg.kernaufgabe);
      expect(wege, contains(NachhilfeWeg.malZehnerMinus));
      expect(wege.indexOf(NachhilfeWeg.kernaufgabe),
          lessThan(wege.indexOf(NachhilfeWeg.malZehnerMinus)));
    });

    test('für alle a · b: neue Wege stehen hinter allen bisherigen', () {
      const neu = {NachhilfeWeg.malVerdoppeln, NachhilfeWeg.malZehnerMinus};
      for (var a = 1; a <= 10; a++) {
        for (var b = 1; b <= 10; b++) {
          final wege = tutor.wegeFuer(mal(a, b));
          final alt = wege.where((w) => !neu.contains(w)).toList();
          expect(wege.sublist(0, alt.length), alt, reason: '$a · $b');
          expect(wege.contains(NachhilfeWeg.malVerdoppeln),
              (a == 4 || a == 8) && b >= 2,
              reason: '$a · $b');
          expect(wege.contains(NachhilfeWeg.malZehnerMinus),
              b == 9 && a >= 2 && a <= 9,
              reason: '$a · $b');
        }
      }
    });

    test('ohne Fehlermuster startet die Nachhilfe beim bisherigen Weg', () {
      expect(tutor.wegFuer(mal(4, 6)), NachhilfeWeg.kernaufgabe);
      expect(tutor.wegFuer(mal(8, 9)), NachhilfeWeg.kernaufgabe);
      expect(
          tutor.wegFuer(mal(4, 6), fehler: NachhilfeFehlermuster.plusStattMal),
          NachhilfeWeg.punktefeld);
    });

    test('Methodenwechsel: neuer Weg kommt dran, wenn der alte nicht half', () {
      final x = mal(8, 9);
      expect(
          tutor.wegFuer(x, schonVersucht: {
            NachhilfeWeg.kernaufgabe,
            NachhilfeWeg.tauschen,
          }),
          NachhilfeWeg.malVerdoppeln);
      expect(
          tutor.wegFuer(x, schonVersucht: {
            NachhilfeWeg.kernaufgabe,
            NachhilfeWeg.tauschen,
            NachhilfeWeg.malVerdoppeln,
          }),
          NachhilfeWeg.malZehnerMinus);
      // „Anders zeigen“ läuft vom bisherigen Weg weiter zum neuen.
      final y = mal(4, 6);
      expect(tutor.naechsterWeg(y, NachhilfeWeg.tauschen),
          NachhilfeWeg.malVerdoppeln);
    });
  });

  group('Bisherige Wege bleiben unverändert', () {
    test('4 · b weiter über 5 · b − b', () {
      final p =
          tutor.plan(mal(4, 6), NachhilfeWeg.kernaufgabe, NachhilfeStufe.ueben);
      final c = p.aufgabe.b;
      expect(p.weg, NachhilfeWeg.kernaufgabe);
      expect(fragen(p), [5 * c, 4 * c]);
    });

    test('5 · b weiter als Hälfte von 10 · b', () {
      final p =
          tutor.plan(mal(5, 7), NachhilfeWeg.kernaufgabe, NachhilfeStufe.ueben);
      final c = p.aufgabe.b;
      expect(p.aufgabe.a, 5);
      expect(fragen(p), [10 * c, 5 * c]);
      expect(p.schritte.map((s) => s.text).join(' '), contains('Hälfte'));
    });

    test('8 · b weiter über 10 · b − 2 · b', () {
      final p =
          tutor.plan(mal(8, 9), NachhilfeWeg.kernaufgabe, NachhilfeStufe.ueben);
      final c = p.aufgabe.b;
      expect(fragen(p), [10 * c, 2 * c, 8 * c]);
    });
  });

  group('Neue Wege rechnen exakt', () {
    test('Verdoppeln, alle 4er- und 8er-Aufgaben, Stufe Üben', () {
      for (final a in [4, 8]) {
        for (var b = 2; b <= 10; b++) {
          final p = tutor.plan(
              mal(a, b), NachhilfeWeg.malVerdoppeln, NachhilfeStufe.ueben);
          final x = p.aufgabe;
          expect(p.weg, NachhilfeWeg.malVerdoppeln, reason: '$a · $b');
          expect(x.a, a, reason: 'Zwilling bleibt in der Reihe');
          final c = x.b;
          expect(fragen(p), a == 4 ? [2 * c, 4 * c] : [2 * c, 4 * c, 8 * c],
              reason: x.text);
          expect(fragen(p).last, x.ergebnis);
        }
      }
    });

    test('4 · 6 vorgezeigt: 2 · 6 = 12, 12 + 12 = 24 (an der Aufgabe selbst)',
        () {
      // Vorzeigen arbeitet am Zwilling; die Rechnung selbst prüfen wir über
      // Üben an allen 4er-Aufgaben (oben) und hier am Text des Zwillings.
      final p = tutor.plan(
          mal(4, 6), NachhilfeWeg.malVerdoppeln, NachhilfeStufe.vorzeigen);
      expect(p.weg, NachhilfeWeg.malVerdoppeln);
      expect(p.aufgabe.a, 4);
      expect(p.aufgabe, isNot(mal(4, 6)));
      final c = p.aufgabe.b;
      final texte = p.schritte.map((s) => s.text).join(' ');
      expect(texte, contains('2 · $c = ${2 * c}'));
      expect(texte, contains('${2 * c} + ${2 * c} = ${4 * c}'));
    });

    test('Zehnerreihe minus, alle a · 9, Stufe Üben', () {
      for (var a = 2; a <= 9; a++) {
        final p = tutor.plan(
            mal(a, 9), NachhilfeWeg.malZehnerMinus, NachhilfeStufe.ueben);
        final x = p.aufgabe;
        expect(x.b, 9, reason: 'Zwilling bleibt bei · 9');
        expect(x, isNot(mal(a, 9)));
        expect(p.weg, NachhilfeWeg.malZehnerMinus, reason: x.text);
        expect(fragen(p), [10 * x.a, x.a, 10 * x.a - x.a], reason: x.text);
        expect(10 * x.a - x.a, x.ergebnis);
      }
    });

    test(
        '8 · 9 gemeinsam: 8 · 10 = 80, dann 80 − 8 (Ergebnis bleibt beim Kind)',
        () {
      final p = tutor.plan(
          mal(8, 9), NachhilfeWeg.malZehnerMinus, NachhilfeStufe.teilschritt);
      expect(p.aufgabe, mal(8, 9));
      expect(p.weg, NachhilfeWeg.malZehnerMinus);
      expect(fragen(p), [80, 8]);
      expect(fragen(p), isNot(contains(72)));
      expect(p.abschluss, contains('80 − 8'));
      for (final s in p.schritte) {
        expect(s.text, isNot(contains('72')));
      }
    });

    test('4 · 6 gemeinsam: 2 · 6 = 12, dann 12 + 12 (ohne 24)', () {
      final p = tutor.plan(
          mal(4, 6), NachhilfeWeg.malVerdoppeln, NachhilfeStufe.teilschritt);
      expect(p.weg, NachhilfeWeg.malVerdoppeln);
      expect(fragen(p), [12]);
      expect(p.abschluss, contains('12 + 12'));
      for (final s in p.schritte) {
        expect(s.text, isNot(contains('24')));
      }
    });

    test('Hinweis nennt nie das Ergebnis', () {
      for (final (a, b, w) in [
        (4, 6, NachhilfeWeg.malVerdoppeln),
        (8, 7, NachhilfeWeg.malVerdoppeln),
        (8, 9, NachhilfeWeg.malZehnerMinus),
        (7, 9, NachhilfeWeg.malZehnerMinus),
      ]) {
        final p = tutor.plan(mal(a, b), w, NachhilfeStufe.hinweis);
        expect(p.weg, w);
        final e = RegExp('(^|\\D)${a * b}(\\D|\$)');
        for (final s in p.schritte) {
          expect(e.hasMatch(s.text), isFalse, reason: s.text);
        }
      }
    });

    test('Titel und Lob sind eigenständig', () {
      expect(NachhilfeWeg.malVerdoppeln.titel, 'Verdoppeln');
      expect(NachhilfeWeg.malZehnerMinus.titel, 'Von 10 zurück');
      expect(tutor.lobFuer(NachhilfeWeg.malVerdoppeln),
          isNot(tutor.lobFuer(NachhilfeWeg.kernaufgabe)));
      expect(tutor.lobFuer(NachhilfeWeg.malZehnerMinus),
          isNot(tutor.lobFuer(NachhilfeWeg.kernaufgabe)));
    });
  });
}
