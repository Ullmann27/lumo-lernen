import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/erklaer_beispiele.dart';
import 'package:lumo_lernen/domain/tutoring/erklaer_schritte.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_nachhilfe.dart';

void main() {
  group('Beispiel-Erklärungen sind rechnerisch korrekt', () {
    for (final e in ErklaerBeispiele.alle) {
      test('${e.id}: pruefe() findet nichts', () {
        expect(e.pruefe(), isEmpty);
      });

      test('${e.id}: jede Zwischenrechnung stimmt', () {
        for (final s in e.schritte) {
          final r = s.rechnung;
          if (r != null) {
            expect(r.stimmt, isTrue, reason: '${s.id}: ${r.text}');
          }
          final f = s.mitmachFrage;
          if (f != null) {
            expect(f.rechnung, isNotNull, reason: '${s.id} ohne Rechnung');
            expect(f.rechnung!.stimmt, isTrue, reason: s.id);
            expect(f.rechnung!.ergebnis, f.erwartet, reason: s.id);
            expect(f.pruefe(f.erwartet), isTrue);
            expect(f.pruefe('${f.erwartet}'), isTrue);
            expect(f.pruefe(f.erwartet + 1), isFalse);
            expect(f.pruefe(null), isFalse);
          }
        }
      });

      test('${e.id}: letzter Schritt ist genau die Aufgabe', () {
        final letzter = e.geordnet.last.rechnung!;
        expect(letzter.istAufgabe(e.aufgabe), isTrue);
        expect(letzter.ergebnis, e.ergebnis);
      });

      test('${e.id}: Reihenfolge eindeutig 1 … n, ids eindeutig', () {
        expect(e.reihenfolgeEindeutig, isTrue);
        expect(e.idsEindeutig, isTrue);
        expect([for (final s in e.geordnet) s.reihenfolge],
            List.generate(e.schritte.length, (i) => i + 1));
      });

      test('${e.id}: lässt sich als NachhilfePlan ausgeben', () {
        final plan = e.toNachhilfePlan();
        expect(plan.aufgabe, e.aufgabe);
        expect(plan.weg, e.weg);
        expect(plan.stufe, e.stufe);
        expect(plan.schritte.length, e.schritte.length);
        for (var i = 0; i < plan.schritte.length; i++) {
          final s = e.geordnet[i];
          expect(plan.schritte[i].id, s.id);
          expect(plan.schritte[i].text, s.sprechtext);
          expect(plan.schritte[i].frage, s.mitmachFrage?.erwartet);
        }
        expect(() => plan.toJson(), returnsNormally);
      });
    }
  });

  test('Beispiele: exakt die geforderten Zahlen', () {
    List<String> rechnungen(Erklaerung e) => [
          for (final s in e.geordnet)
            if (s.rechnung != null) s.rechnung!.text,
        ];
    final plus = ErklaerBeispiele.achtPlusSieben;
    expect(plus.rechenart, ErklaerRechenart.plus);
    expect([plus.a, plus.b, plus.ergebnis], [8, 7, 15]);
    expect(rechnungen(plus),
        containsAllInOrder(['8 + 2 = 10', '10 + 5 = 15', '8 + 7 = 15']));

    final minus = ErklaerBeispiele.fuenfzehnMinusSieben;
    expect(minus.rechenart, ErklaerRechenart.minus);
    expect([minus.a, minus.b, minus.ergebnis], [15, 7, 8]);
    expect(rechnungen(minus),
        containsAllInOrder(['15 − 5 = 10', '10 − 2 = 8', '15 − 7 = 8']));

    final vier = ErklaerBeispiele.vierMalSechs;
    expect(vier.rechenart, ErklaerRechenart.mal);
    expect(rechnungen(vier),
        containsAllInOrder(['2 · 6 = 12', '12 + 12 = 24', '4 · 6 = 24']));

    final fuenf = ErklaerBeispiele.fuenfMalSieben;
    expect(rechnungen(fuenf),
        containsAllInOrder(['10 · 7 = 70', '70 : 2 = 35', '5 · 7 = 35']));

    final acht = ErklaerBeispiele.achtMalNeun;
    expect(rechnungen(acht),
        containsAllInOrder(['8 · 10 = 80', '80 − 8 = 72', '8 · 9 = 72']));
  });

  test('Bilder: Parameter passen zu den Rechnungen', () {
    final plus = ErklaerBeispiele.achtPlusSieben.geordnet;
    final zerlegen =
        plus.firstWhere((s) => s.bild is Zerlegen).bild as Zerlegen;
    expect(zerlegen.stimmt, isTrue);
    expect((plus[3].bild as PlaettchenLegen).danach, 10);
    expect((plus[4].bild as PlaettchenLegen).danach, 15);

    final minus = ErklaerBeispiele.fuenfzehnMinusSieben.geordnet;
    expect((minus[2].bild as Abziehen).rest, 10);
    expect((minus[3].bild as Abziehen).rest, 8);

    final v = ErklaerBeispiele.vierMalSechs.geordnet[2].bild as Verdoppeln;
    expect(v.zeilenDanach * v.spalten, 24);
    final h = ErklaerBeispiele.fuenfMalSieben.geordnet[2].bild as Halbieren;
    expect(h.geht, isTrue);
    expect(h.zeilenDanach * h.spalten, 35);
    final w = ErklaerBeispiele.achtMalNeun.geordnet[3].bild as Abziehen;
    expect(w.rest, 72);
  });

  group('Gleichheit und hashCode', () {
    test('gleiche Werte sind gleich, andere ungleich', () {
      const a = Zwischenrechnung(8, ErklaerRechenart.plus, 2, 10);
      const b = Zwischenrechnung(8, ErklaerRechenart.plus, 2, 10);
      const c = Zwischenrechnung(8, ErklaerRechenart.plus, 2, 11);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(c));
      expect(c.stimmt, isFalse);

      expect(const Zerlegen(ganz: 7, teil1: 2, teil2: 5),
          const Zerlegen(ganz: 7, teil1: 2, teil2: 5));
      expect(const Zerlegen(ganz: 7, teil1: 2, teil2: 5).hashCode,
          const Zerlegen(ganz: 7, teil1: 2, teil2: 5).hashCode);
      expect(const Zerlegen(ganz: 7, teil1: 2, teil2: 5),
          isNot(const Zerlegen(ganz: 7, teil1: 5, teil2: 2)));
      // Gleiche Werte, andere Bildart: ungleich.
      expect(const Huepfen(von: 15, nach: 10),
          isNot(const Abziehen(von: 15, weg: 10)));
      expect(const Hervorheben(ziel: 'luecke', wert: 2),
          isNot(const Hervorheben(ziel: 'zehner', wert: 2)));
      expect(const FeldZeigen(zeilen: 4, spalten: 6),
          const FeldZeigen(zeilen: 4, spalten: 6, sichtbar: 4));
    });

    test('Erklärungen: neu gebaut gleich, verändert ungleich', () {
      for (final e in ErklaerBeispiele.alle) {
        final kopie = Erklaerung(
          id: e.id,
          aufgabe: e.aufgabe,
          weg: e.weg,
          stufe: e.stufe,
          schritte: [...e.schritte],
          einleitung: e.einleitung,
        );
        expect(kopie, e);
        expect(kopie.hashCode, e.hashCode);
        final s0 = e.schritte.first;
        final anders = Erklaerung(
          id: e.id,
          aufgabe: e.aufgabe,
          weg: e.weg,
          stufe: e.stufe,
          schritte: [
            ErklaerSchritt(
                id: s0.id,
                reihenfolge: s0.reihenfolge,
                bild: s0.bild,
                sprechtext: '${s0.sprechtext}!'),
            ...e.schritte.skip(1),
          ],
          einleitung: e.einleitung,
        );
        expect(anders, isNot(e));
      }
      final ids = ErklaerBeispiele.alle.map((e) => e.id).toSet();
      expect(ids.length, ErklaerBeispiele.alle.length);
    });
  });

  group('Prüfung erkennt Fehler', () {
    final aufgabe = NachhilfeAufgabe.addition(8, 7)!;
    ErklaerSchritt schritt(String id, int r,
            {Zwischenrechnung? rechnung, MitmachFrage? frage}) =>
        ErklaerSchritt(
            id: id,
            reihenfolge: r,
            bild: const Hervorheben(ziel: 'x'),
            sprechtext: 't',
            rechnung: rechnung,
            mitmachFrage: frage);
    Erklaerung mit(List<ErklaerSchritt> s,
            {NachhilfeStufe stufe = NachhilfeStufe.vorzeigen}) =>
        Erklaerung(
            id: 't',
            aufgabe: aufgabe,
            weg: NachhilfeWeg.zerlegen,
            stufe: stufe,
            schritte: s);

    test('doppelte oder lückenhafte Reihenfolge', () {
      expect(mit([schritt('a', 1), schritt('b', 1)]).reihenfolgeEindeutig,
          isFalse);
      expect(mit([schritt('a', 1), schritt('b', 3)]).reihenfolgeEindeutig,
          isFalse);
      expect(
          mit([schritt('a', 2), schritt('b', 1)]).reihenfolgeEindeutig, isTrue);
      expect(mit([schritt('a', 1), schritt('a', 2)]).pruefe(), isNotEmpty);
    });

    test('falsche Rechnung und unpassende erwartete Antwort', () {
      expect(
          mit([
            schritt('a', 1,
                rechnung:
                    const Zwischenrechnung(8, ErklaerRechenart.plus, 2, 11))
          ]).pruefe(),
          isNotEmpty);
      expect(
          mit([
            schritt('a', 1,
                frage: const MitmachFrage(
                    frage: 'f',
                    erwartet: 11,
                    rechnung:
                        Zwischenrechnung(8, ErklaerRechenart.plus, 2, 10)))
          ]).pruefe(),
          isNotEmpty);
    });

    test('Nachhilfe-Regel: an der Originalaufgabe kein Ergebnis', () {
      final verraet = [
        schritt('a', 1,
            rechnung: const Zwischenrechnung(8, ErklaerRechenart.plus, 7, 15))
      ];
      expect(mit(verraet, stufe: NachhilfeStufe.hinweis).pruefe(), isNotEmpty);
      expect(mit(verraet).pruefe(), isEmpty);
    });

    test('Teilen nur ohne Rest', () {
      expect(ErklaerRechenart.geteilt.rechne(70, 2), 35);
      expect(ErklaerRechenart.geteilt.rechne(7, 2), isNull);
      expect(ErklaerRechenart.geteilt.rechne(7, 0), isNull);
    });
  });

  group('Anschluss an die bestehende Nachhilfe', () {
    const nachhilfe = LumoNachhilfe();
    final aufgaben = [
      NachhilfeAufgabe.addition(8, 7)!,
      NachhilfeAufgabe.addition(6, 8)!,
      NachhilfeAufgabe.subtraktion(15, 7)!,
      NachhilfeAufgabe.additionBis100(37, 25)!,
      NachhilfeAufgabe.subtraktionBis100(62, 25)!,
      NachhilfeAufgabe.mal(4, 6)!,
      NachhilfeAufgabe.mal(8, 9)!,
    ];

    test('ausPlan → toNachhilfePlan ist verlustfrei (alle Wege, alle Stufen)',
        () {
      var anzahl = 0;
      for (final aufgabe in aufgaben) {
        for (final weg in nachhilfe.wegeFuer(aufgabe)) {
          for (final stufe in NachhilfeStufe.values) {
            final plan = nachhilfe.plan(aufgabe, weg, stufe);
            final e = Erklaerung.ausPlan(plan);
            expect(e.toNachhilfePlan().toJson(), plan.toJson(),
                reason: '${aufgabe.text} ${weg.name} ${stufe.name}');
            expect(e.reihenfolgeEindeutig, isTrue);
            expect(Erklaerung.ausPlan(plan), e);
            anzahl++;
          }
        }
      }
      expect(anzahl, greaterThan(0));
    });

    test('Bilder übersetzen in den bestehenden Material-Vertrag', () {
      expect(
          const PlaettchenLegen(liegen: 8, dazu: 7)
              .toNachhilfeAktion()
              .toJson(),
          NachhilfeAktion.perlen(10, 5).toJson());
      expect(
          const Zerlegen(ganz: 7, teil1: 2, teil2: 5)
              .toNachhilfeAktion()
              .toJson(),
          NachhilfeAktion.zerlegen(7, 2, 5, [
            [2, 5]
          ]).toJson());
      expect(const Abziehen(von: 15, weg: 5).toNachhilfeAktion().toJson(),
          NachhilfeAktion.huepfen(15, 10).toJson());
      expect(
          const FeldZeigen(zeilen: 5, spalten: 7, geister: 5)
              .toNachhilfeAktion()
              .toJson(),
          NachhilfeAktion.punkte(zeilen: 5, spalten: 7, sichtbar: 5, geister: 5)
              .toJson());
      expect(
          const ZehnerBuendeln(zehner: 3, einer: 12)
              .toNachhilfeAktion()
              .toJson(),
          NachhilfeAktion.stangen(zehner: 4, einer: 2).toJson());
      expect(
          const Tauschen(links: 3, rechts: 8, rechenart: ErklaerRechenart.mal)
              .toNachhilfeAktion()
              .wert('gedreht'),
          1);
    });
  });
}
