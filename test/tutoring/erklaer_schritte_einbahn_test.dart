import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/erklaer_beispiele.dart';
import 'package:lumo_lernen/domain/tutoring/erklaer_schritte.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_nachhilfe.dart';

/// Hält fest: Die Erklärung ist die Quelle, toNachhilfePlan ist eine
/// vereinfachende Einbahn. Verlustfrei ist nur Plan → Erklärung → Plan.
void main() {
  Map<String, Object> aktion(ErklaerBild b) => b.toNachhilfeAktion().toJson();

  group('Erklärung → Plan → Erklärung verliert Felder', () {
    final e = ErklaerBeispiele.achtPlusSieben;
    final zurueck = Erklaerung.ausPlan(e.toNachhilfePlan());

    test('Ergebnis ist eine andere Erklärung', () {
      expect(zurueck, isNot(e));
    });

    test('id geht verloren (wird aus Aufgabe, Weg, Stufe gebildet)', () {
      expect(e.id, 'plus_8_7_zehner');
      expect(zurueck.id, 'addition_20_8_7_zerlegen_vorzeigen');
    });

    test('Aufgabe, Weg, Stufe, Schritt-ids, Texte, Akteur bleiben', () {
      expect(zurueck.aufgabe, e.aufgabe);
      expect(zurueck.weg, e.weg);
      expect(zurueck.stufe, e.stufe);
      expect(zurueck.einleitung, e.einleitung);
      expect([for (final s in zurueck.geordnet) s.id],
          [for (final s in e.geordnet) s.id]);
      expect([for (final s in zurueck.geordnet) s.sprechtext],
          [for (final s in e.geordnet) s.sprechtext]);
      expect([for (final s in zurueck.geordnet) s.akteur],
          [for (final s in e.geordnet) s.akteur]);
      expect([for (final s in zurueck.geordnet) s.reihenfolge],
          [for (final s in e.geordnet) s.reihenfolge]);
    });

    test('typisiertes Bild wird BestehendeAktion', () {
      for (final s in zurueck.schritte) {
        expect(s.bild, isA<BestehendeAktion>());
      }
      expect(e.geordnet[2].bild, isA<Zerlegen>());
    });

    test('Zwischenrechnungen gehen verloren', () {
      expect(e.schritte.where((s) => s.rechnung != null), isNotEmpty);
      expect(zurueck.schritte.where((s) => s.rechnung != null), isEmpty);
    });

    test('Mitmach-Frage: Text, Rechnung und fehlerHilfe gehen verloren', () {
      final vorher = e.geordnet[1]; // 'luecke'
      final nachher = zurueck.geordnet[1];
      expect(vorher.mitmachFrage!.frage, 'Wie viele fehlen noch bis 10?');
      expect(nachher.mitmachFrage!.erwartet, vorher.mitmachFrage!.erwartet);
      // Fragetext wird durch den Sprechtext ersetzt.
      expect(nachher.mitmachFrage!.frage, vorher.sprechtext);
      expect(nachher.mitmachFrage!.rechnung, isNull);
      // fehlerHilfe landet als allgemeine Schritt-Hilfe.
      expect(nachher.mitmachFrage!.fehlerHilfe, isNull);
      expect(nachher.hilfe, vorher.mitmachFrage!.fehlerHilfe);
    });

    test('Schritt mit hilfe und fehlerHilfe: nur fehlerHilfe bleibt', () {
      const s = ErklaerSchritt(
        id: 's',
        reihenfolge: 1,
        bild: Hervorheben(ziel: 'x'),
        sprechtext: 't',
        hilfe: 'allgemein',
        mitmachFrage:
            MitmachFrage(frage: 'f', erwartet: 1, fehlerHilfe: 'speziell'),
      );
      expect(s.toNachhilfeSchritt().hilfe, 'speziell');
    });

    test('nicht gesetztes lob wird Standard-Lob; einleitung/abschluss ""',
        () {
      final ohne = Erklaerung(
        id: 'x',
        aufgabe: e.aufgabe,
        weg: e.weg,
        stufe: e.stufe,
        schritte: e.schritte,
      );
      final plan = ohne.toNachhilfePlan();
      expect(ohne.lob, isNull);
      expect(plan.lob, const LumoNachhilfe().lobFuer(e.weg));
      expect(plan.einleitung, '');
      expect(plan.abschluss, '');
      final zurueckOhne = Erklaerung.ausPlan(plan);
      expect(zurueckOhne.lob, isNotNull);
      expect(zurueckOhne.einleitung, '');
      expect(zurueckOhne.abschluss, '');
    });

    test('alle Beispiele: Einbahn ist nicht umkehrbar', () {
      for (final b in ErklaerBeispiele.alle) {
        expect(Erklaerung.ausPlan(b.toNachhilfePlan()), isNot(b),
            reason: b.id);
      }
    });
  });

  group('Bilder fallen auf dieselbe NachhilfeAktion zusammen', () {
    test('Huepfen und Abziehen → huepfen', () {
      expect(aktion(const Huepfen(von: 15, nach: 10)),
          aktion(const Abziehen(von: 15, weg: 5)));
      expect(const Huepfen(von: 15, nach: 10),
          isNot(const Abziehen(von: 15, weg: 5)));
    });

    test('Hervorheben, Tauschen (Plus/Minus) und PlaettchenLegen > 20 → zeigen',
        () {
      final zeigen = NachhilfeAktion.zeigen().toJson();
      expect(aktion(const Hervorheben(ziel: 'ergebnis', wert: 15)), zeigen);
      expect(aktion(const Hervorheben(ziel: 'luecke', wert: 2)), zeigen);
      expect(
          aktion(const Tauschen(
              links: 3, rechts: 8, rechenart: ErklaerRechenart.plus)),
          zeigen);
      expect(
          aktion(const Tauschen(
              links: 9, rechts: 4, rechenart: ErklaerRechenart.minus)),
          zeigen);
      expect(aktion(const PlaettchenLegen(liegen: 15, dazu: 7)), zeigen);
      expect(aktion(const PlaettchenLegen(liegen: 0, dazu: 21)), zeigen);
      // Bis 20 bleibt es ein Rechenrahmen.
      expect(aktion(const PlaettchenLegen(liegen: 10, dazu: 10))['art'],
          'perlen');
    });

    test('Feld-Bilder → punkte, teils identisch', () {
      expect(aktion(const ReiheHinzufuegen(zeilenVorher: 1, spalten: 6)),
          aktion(const FeldZeigen(zeilen: 2, spalten: 6, markiert: 1)));
      expect(aktion(const Verdoppeln(zeilen: 2, spalten: 6)),
          aktion(const FeldZeigen(zeilen: 4, spalten: 6, markiert: 2)));
      expect(aktion(const Halbieren(zeilen: 10, spalten: 7)),
          aktion(const FeldZeigen(zeilen: 5, spalten: 7, markiert: 5)));
      expect(
          aktion(const Tauschen(
              links: 3, rechts: 8, rechenart: ErklaerRechenart.mal)),
          aktion(const FeldZeigen(zeilen: 3, spalten: 8, gedreht: true)));
      // Im Modell bleiben sie verschieden.
      expect(const Verdoppeln(zeilen: 2, spalten: 6),
          isNot(const FeldZeigen(zeilen: 4, spalten: 6, markiert: 2)));
    });

    test('PlaettchenLegen: verschiedene Wege zum gleichen Zielzustand', () {
      expect(aktion(const PlaettchenLegen(liegen: 8, dazu: 2)),
          aktion(const PlaettchenLegen(liegen: 0, dazu: 10)));
    });
  });

  test('Gegenrichtung Plan → Erklärung → Plan bleibt verlustfrei', () {
    const t = LumoNachhilfe();
    final x = NachhilfeAufgabe.mal(8, 9)!;
    for (final w in t.wegeFuer(x)) {
      for (final s in NachhilfeStufe.values) {
        final p = t.plan(x, w, s);
        expect(Erklaerung.ausPlan(p).toNachhilfePlan().toJson(), p.toJson());
      }
    }
  });
}
