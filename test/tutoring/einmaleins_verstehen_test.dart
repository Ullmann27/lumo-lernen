import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/einmaleins_verstehen.dart';
import 'package:lumo_lernen/domain/tutoring/erklaer_schritte.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_nachhilfe.dart';

void main() {
  const ev = EinmaleinsVerstehen();
  const tutor = LumoNachhilfe();
  final produkte = [
    for (var a = 1; a <= 10; a++)
      for (var b = 1; b <= 10; b++) (a, b),
  ];

  void pruefeErklaerung(Erklaerung e, int a, int b) {
    final label = e.id;
    expect(e.pruefe(), isEmpty, reason: label);
    expect(e.rechenart, ErklaerRechenart.mal, reason: label);
    expect([e.a, e.b, e.ergebnis], [a, b, a * b], reason: label);
    expect(e.reihenfolgeEindeutig, isTrue, reason: label);
    expect(e.idsEindeutig, isTrue, reason: label);
    final letzte = e.geordnet.last.rechnung!;
    expect(letzte.istAufgabe(e.aufgabe), isTrue, reason: label);
    expect(letzte.ergebnis, a * b, reason: label);
    for (final s in e.schritte) {
      if (s.rechnung != null) {
        expect(s.rechnung!.stimmt, isTrue, reason: '$label ${s.id}');
      }
      final f = s.mitmachFrage;
      if (f != null) {
        expect(f.stimmig, isTrue, reason: '$label ${s.id}');
        expect(f.erwartet, s.rechnung!.ergebnis, reason: '$label ${s.id}');
        expect(f.pruefe('${f.erwartet}'), isTrue);
        expect(f.pruefe(f.erwartet + 1), isFalse);
        expect(s.akteur, NachhilfeAkteur.kind);
      }
      final ak = s.bild.toNachhilfeAktion();
      if (ak.art == 'punkte') {
        expect(ak.wert('spalten'), b, reason: '$label ${s.id}');
      }
    }
    expect(e.schritte.where((s) => s.mitmachFrage != null), isNotEmpty,
        reason: '$label ohne Mitmachfrage');
  }

  group('alle 100 Produkte', () {
    test('jede Erklärung jedes Wegs ist rechnerisch korrekt', () {
      var anzahl = 0;
      for (final (a, b) in produkte) {
        final liste = ev.erklaerungen(a, b);
        expect(liste, isNotEmpty, reason: '$a · $b');
        for (final e in liste) {
          pruefeErklaerung(e, a, b);
          anzahl++;
        }
      }
      expect(anzahl, greaterThanOrEqualTo(100));
    });

    test('Wege und Reihenfolge genau wie in der Nachhilfe', () {
      for (final (a, b) in produkte) {
        expect([
          for (final e in ev.erklaerungen(a, b)) e.weg
        ], tutor.wegeFuer(NachhilfeAufgabe.mal(a, b)!), reason: '$a · $b');
      }
    });

    test('Mitmach-Antworten und Felder decken sich mit den Nachhilfe-Plänen',
        () {
      // Üben/Vorzeigen der Nachhilfe arbeiten an einem Zwilling; dieselbe
      // Erklärung für diesen Zwilling muss dieselben Zwischenergebnisse und
      // Punktefelder haben.
      var verglichen = 0;
      for (final (a, b) in produkte) {
        final x = NachhilfeAufgabe.mal(a, b)!;
        for (final w in tutor.wegeFuer(x)) {
          for (final stufe in [
            NachhilfeStufe.vorzeigen,
            NachhilfeStufe.ueben
          ]) {
            final plan = tutor.plan(x, w, stufe);
            final z = plan.aufgabe;
            final e = ev.erklaerung(z.a, z.b, plan.weg);
            final label = '${x.text} ${w.name} ${stufe.name} → ${z.text}';
            // Zwischenergebnisse in derselben Reihenfolge.
            final nachhilfeWerte = [
              for (final s in plan.schritte)
                if (s.aktion.art != 'ergebnis') s.id,
            ];
            final modellIds = [
              for (final s in e.geordnet)
                if (s.id != 'ergebnis') s.id,
            ];
            expect(modellIds, nachhilfeWerte, reason: label);
            if (stufe == NachhilfeStufe.ueben) {
              expect([
                for (final s in e.geordnet)
                  if (s.mitmachFrage != null) s.mitmachFrage!.erwartet,
              ], [
                for (final s in plan.schritte)
                  if (s.frage != null) s.frage!,
              ], reason: label);
            }
            // Punktefelder gleich, auch der Drehschritt.
            for (final s in plan.schritte) {
              if (s.aktion.art == 'ergebnis') continue;
              final m = e.geordnet.firstWhere((k) => k.id == s.id);
              expect(m.bild.toNachhilfeAktion().toJson(), s.aktion.toJson(),
                  reason: '$label ${s.id}');
            }
            verglichen++;
          }
        }
      }
      expect(verglichen, greaterThanOrEqualTo(200));
    });

    test('wiederholtes Plus: a-mal b, jede Teilsumme stimmt', () {
      for (final (a, b) in produkte) {
        final e = ev.wiederholtesPlus(a, b);
        pruefeErklaerung(e, a, b);
        final fragen = [
          for (final s in e.geordnet)
            if (s.mitmachFrage != null) s.mitmachFrage!.erwartet,
        ];
        expect(fragen, [for (var i = 1; i <= a; i++) i * b], reason: '$a · $b');
        for (final s in e.geordnet.skip(1)) {
          if (s.id == 'ergebnis') continue;
          expect(s.bild, isA<ReiheHinzufuegen>());
          expect(s.rechnung!.art, ErklaerRechenart.plus);
          expect(s.rechnung!.rechts, b);
        }
      }
    });

    test('Tauschaufgaben: Feld drehen, gleich viele Punkte', () {
      var anzahl = 0;
      for (final (a, b) in produkte) {
        final t = ev.tauschaufgabe(a, b);
        if (t == null) {
          expect(
              tutor
                  .wegeFuer(NachhilfeAufgabe.mal(a, b)!)
                  .contains(NachhilfeWeg.tauschen),
              isFalse);
          continue;
        }
        anzahl++;
        expect(a, isNot(b));
        final drehen = t.geordnet.firstWhere((s) => s.id == 'drehen');
        expect(drehen.bild,
            FeldZeigen(zeilen: a, spalten: b, sichtbar: b, gedreht: true));
        expect(drehen.sprechtext, contains('$a · $b ist dasselbe wie $b · $a'));
        // Nach dem Drehen wird mit b Reihen zu je a gerechnet.
        final nachher = t.geordnet
            .where((s) => s.rechnung != null && s.id != 'ergebnis')
            .map((s) => s.rechnung!)
            .toList();
        expect(nachher.last.ergebnis, a * b);
      }
      expect(anzahl, greaterThan(0));
    });

    test('Tauschbild 1:1 wie in der Nachhilfe (alle 100 Produkte)', () {
      var verglichen = 0;
      for (final (a, b) in produkte) {
        final x = NachhilfeAufgabe.mal(a, b)!;
        if (!tutor.wegeFuer(x).contains(NachhilfeWeg.tauschen)) {
          expect(ev.tauschaufgabe(a, b), isNull, reason: x.text);
          continue;
        }
        // Direkt gegen den Nachhilfe-Vertrag (gedreht(b, 0, 0)) und gegen
        // die Nachhilfe-Pläne Vorzeigen/Üben am jeweiligen Zwilling.
        final eigenes = ev
            .tauschaufgabe(a, b)!
            .geordnet
            .firstWhere((s) => s.id == 'drehen')
            .bild
            .toNachhilfeAktion()
            .toJson();
        expect(
            eigenes,
            NachhilfeAktion.punkte(
                    zeilen: a, spalten: b, sichtbar: b, gedreht: true)
                .toJson(),
            reason: x.text);
        for (final stufe in [NachhilfeStufe.vorzeigen, NachhilfeStufe.ueben]) {
          final plan = tutor.plan(x, NachhilfeWeg.tauschen, stufe);
          if (plan.weg != NachhilfeWeg.tauschen) continue;
          final z = plan.aufgabe;
          final nh = plan.schritte.firstWhere((s) => s.id == 'drehen');
          final m = ev
              .erklaerung(z.a, z.b, NachhilfeWeg.tauschen)
              .geordnet
              .firstWhere((s) => s.id == 'drehen');
          expect(m.bild.toNachhilfeAktion().toJson(), nh.aktion.toJson(),
              reason: '${x.text} ${stufe.name} → ${z.text}');
          verglichen++;
        }
      }
      expect(verglichen, greaterThan(0));
    });
  });

  group('Kernaufgaben und abgeleitete Aufgaben', () {
    test('Kernaufgaben ·1, ·2, ·5, ·10 brauchen keine andere Malaufgabe', () {
      for (var b = 1; b <= 10; b++) {
        final r = ev.reihe(b);
        expect([for (final e in r.kernaufgaben) e.a], [1, 2, 5, 10]);
        for (final e in r.kernaufgaben) {
          final mal = e.schritte
              .map((s) => s.rechnung)
              .whereType<Zwischenrechnung>()
              .where((z) => z.art == ErklaerRechenart.mal)
              .map((z) => z.links)
              .toSet();
          expect(einmaleinsKernzahlen.containsAll(mal), isTrue, reason: e.id);
        }
      }
    });

    test('jede abgeleitete Aufgabe stützt sich auf eine Kernaufgabe', () {
      for (var b = 1; b <= 10; b++) {
        for (final liste in ev.reihe(b).abgeleitet.values) {
          for (final e in liste) {
            if (e.weg == NachhilfeWeg.punktefeld) continue;
            final kern = e.schritte
                .where((s) => s.mitmachFrage != null)
                .map((s) => s.rechnung!)
                .where((z) => z.art == ErklaerRechenart.mal)
                .where((z) =>
                    einmaleinsKernzahlen.contains(z.links) ||
                    einmaleinsKernzahlen.contains(z.rechts));
            expect(kern, isNotEmpty, reason: e.id);
          }
        }
      }
    });

    List<String> rechnungen(Erklaerung e) => [
          for (final s in e.geordnet)
            if (s.rechnung != null) s.rechnung!.text,
        ];

    test('4 · 6: Standard 5 · 6 − 6, dazu Verdoppeln 2 · 6', () {
      final wege = ev.erklaerungen(4, 6);
      expect(wege.first.weg, NachhilfeWeg.kernaufgabe);
      expect(rechnungen(wege.first),
          containsAllInOrder(['5 · 6 = 30', '30 − 6 = 24', '4 · 6 = 24']));
      final v = wege.firstWhere((e) => e.weg == NachhilfeWeg.malVerdoppeln);
      expect(rechnungen(v),
          containsAllInOrder(['2 · 6 = 12', '12 + 12 = 24', '4 · 6 = 24']));
    });

    test('5 · 7 als Hälfte von 10 · 7', () {
      final e = ev.erklaerungen(5, 7).first;
      expect(e.weg, NachhilfeWeg.kernaufgabe);
      expect(rechnungen(e),
          containsAllInOrder(['10 · 7 = 70', '70 : 2 = 35', '5 · 7 = 35']));
    });

    test('8 · 9: Standard 10 · 9 − 2 · 9, dazu 8 · 10 − 8', () {
      final wege = ev.erklaerungen(8, 9);
      expect(wege.first.weg, NachhilfeWeg.kernaufgabe);
      expect(rechnungen(wege.first),
          containsAllInOrder(['10 · 9 = 90', '2 · 9 = 18', '90 − 18 = 72']));
      final z = wege.firstWhere((e) => e.weg == NachhilfeWeg.malZehnerMinus);
      expect(rechnungen(z),
          containsAllInOrder(['8 · 10 = 80', '8 · 1 = 8', '80 − 8 = 72']));
      final v = wege.firstWhere((e) => e.weg == NachhilfeWeg.malVerdoppeln);
      expect(rechnungen(v),
          containsAllInOrder(['2 · 9 = 18', '18 + 18 = 36', '36 + 36 = 72']));
    });

    test('unpassender Weg wird abgelehnt', () {
      expect(() => ev.erklaerung(3, 6, NachhilfeWeg.malVerdoppeln),
          throwsArgumentError);
      expect(() => ev.erklaerung(3, 3, NachhilfeWeg.tauschen),
          throwsArgumentError);
      expect(() => ev.erklaerung(3, 6, NachhilfeWeg.zerlegen),
          throwsArgumentError);
      expect(() => ev.reihe(11), throwsArgumentError);
    });
  });

  group('Erklärfolgen pro Reihe', () {
    test('1er- bis 10er-Reihe vollständig', () {
      final reihen = ev.alleReihen;
      expect(reihen.map((r) => r.zahl), List.generate(10, (i) => i + 1));
      for (final r in reihen) {
        final b = r.zahl;
        pruefeErklaerung(r.aufbau, 10, b);
        expect(r.aufbau.schritte.where((s) => s.mitmachFrage != null),
            hasLength(10));
        expect(r.abgeleitet.keys.toSet(), {3, 4, 6, 7, 8, 9});
        final faktoren = <int>{
          for (final e in r.kernaufgaben) e.a,
          for (final k in r.abgeleitet.keys) k,
        };
        expect(faktoren, {1, 2, 3, 4, 5, 6, 7, 8, 9, 10});
        for (final e in r.alle) {
          expect(e.b, b, reason: e.id);
        }
        final ids = r.alle.map((e) => e.id).toList();
        expect(ids.toSet().length, ids.length, reason: 'Reihe $b');
        for (final k in r.abgeleitet.keys) {
          expect(
              r.abgeleitet[k]!.first.weg,
              isNot(anyOf(
                  NachhilfeWeg.malVerdoppeln, NachhilfeWeg.malZehnerMinus)),
              reason: 'Reihe $b, $k: bisheriger Weg zuerst');
        }
      }
    });

    test('deterministisch und vergleichbar', () {
      expect(ev.reihe(7), ev.reihe(7));
      expect(ev.reihe(7).hashCode, ev.reihe(7).hashCode);
      expect(ev.reihe(7), isNot(ev.reihe(8)));
      expect(ev.erklaerung(6, 7, NachhilfeWeg.kernaufgabe),
          ev.erklaerung(6, 7, NachhilfeWeg.kernaufgabe));
    });
  });
}
