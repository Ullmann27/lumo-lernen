/// Beispiel-Erklärungen im Schrittmodell ([Erklaerung]) – nur Daten.
///
/// Der visuelle Player verwendet passende Beispiele für vollständig gezeigte
/// Zwillingsaufgaben; andere Pläne bleiben beim bestehenden Adapter. Alle
/// Zwischenrechnungen und Antworten sind getestet. Punktefelder folgen der
/// Nachhilfe-Konvention:
/// „a · b“ heißt a Reihen mit je b Punkten.
///
/// Stufe ist überall [NachhilfeStufe.vorzeigen]: Die Beispiele rechnen bis
/// zum Ergebnis vor. Als Hilfe zu einer offenen Aufgabe gehören sie deshalb –
/// wie in der Nachhilfe – an eine Zwillingsaufgabe, nie an die Aufgabe, die
/// das Kind gerade selbst lösen soll.
library;

import 'erklaer_schritte.dart';
import 'lumo_nachhilfe.dart';

const _plus = ErklaerRechenart.plus;
const _minus = ErklaerRechenart.minus;
const _mal = ErklaerRechenart.mal;
const _geteilt = ErklaerRechenart.geteilt;

abstract final class ErklaerBeispiele {
  /// 8 + 7 über den Zehner: 8 + 2 = 10, 10 + 5 = 15.
  static final Erklaerung achtPlusSieben = Erklaerung(
    id: 'plus_8_7_zehner',
    aufgabe: NachhilfeAufgabe.addition(8, 7)!,
    weg: NachhilfeWeg.zerlegen,
    stufe: NachhilfeStufe.vorzeigen,
    einleitung: 'Wir rechnen 8 + 7 über den Zehner.',
    schritte: const [
      ErklaerSchritt(
        id: 'start',
        reihenfolge: 1,
        bild: PlaettchenLegen(liegen: 0, dazu: 8),
        sprechtext: 'Im Zehnerfeld liegen 8 Plättchen.',
      ),
      ErklaerSchritt(
        id: 'luecke',
        reihenfolge: 2,
        bild: Hervorheben(ziel: 'luecke', wert: 2),
        sprechtext: 'Schau, ein paar Felder sind noch leer.',
        rechnung: Zwischenrechnung(10, _minus, 8, 2),
        mitmachFrage: MitmachFrage(
          frage: 'Wie viele fehlen noch bis 10?',
          erwartet: 2,
          rechnung: Zwischenrechnung(10, _minus, 8, 2),
          fehlerHilfe: 'Zähl die leeren Felder.',
        ),
      ),
      ErklaerSchritt(
        id: 'zerlegen',
        reihenfolge: 3,
        bild: Zerlegen(ganz: 7, teil1: 2, teil2: 5),
        sprechtext: 'Wir teilen die 7 in 2 und 5.',
        mitmachFrage: MitmachFrage(
          frage: 'Die 7 sind 2 und wie viele noch?',
          erwartet: 5,
          rechnung: Zwischenrechnung(7, _minus, 2, 5),
          fehlerHilfe: 'Zähl von 2 weiter bis 7.',
        ),
      ),
      ErklaerSchritt(
        id: 'zehner',
        reihenfolge: 4,
        bild: PlaettchenLegen(liegen: 8, dazu: 2),
        sprechtext: '8 und 2 sind 10. Der Zehner ist voll!',
        rechnung: Zwischenrechnung(8, _plus, 2, 10),
        mitmachFrage: MitmachFrage(
          frage: 'Wie viel ist 8 + 2?',
          erwartet: 10,
          rechnung: Zwischenrechnung(8, _plus, 2, 10),
        ),
      ),
      ErklaerSchritt(
        id: 'rest',
        reihenfolge: 5,
        bild: PlaettchenLegen(liegen: 10, dazu: 5),
        sprechtext: 'Jetzt kommen noch die 5 dazu.',
        rechnung: Zwischenrechnung(10, _plus, 5, 15),
        mitmachFrage: MitmachFrage(
          frage: 'Wie viel ist 10 + 5?',
          erwartet: 15,
          rechnung: Zwischenrechnung(10, _plus, 5, 15),
          fehlerHilfe: 'Ein voller Zehner und 5 Einer.',
        ),
      ),
      ErklaerSchritt(
        id: 'ergebnis',
        reihenfolge: 6,
        bild: Hervorheben(ziel: 'ergebnis', wert: 15),
        sprechtext: 'Also ist 8 + 7 = 15.',
        rechnung: Zwischenrechnung(8, _plus, 7, 15),
      ),
    ],
  );

  /// 15 − 7 über den Zehner: 15 − 5 = 10, 10 − 2 = 8.
  static final Erklaerung fuenfzehnMinusSieben = Erklaerung(
    id: 'minus_15_7_zehner',
    aufgabe: NachhilfeAufgabe.subtraktion(15, 7)!,
    weg: NachhilfeWeg.zerlegen,
    stufe: NachhilfeStufe.vorzeigen,
    einleitung: 'Wir rechnen 15 − 7 über den Zehner.',
    schritte: const [
      ErklaerSchritt(
        id: 'start',
        reihenfolge: 1,
        bild: PlaettchenLegen(liegen: 0, dazu: 15),
        sprechtext: 'Es liegen 15 Plättchen: ein voller Zehner und 5.',
      ),
      ErklaerSchritt(
        id: 'zerlegen',
        reihenfolge: 2,
        bild: Zerlegen(ganz: 7, teil1: 5, teil2: 2),
        sprechtext: 'Wir teilen die 7 in 5 und 2.',
        mitmachFrage: MitmachFrage(
          frage: 'Die 7 sind 5 und wie viele noch?',
          erwartet: 2,
          rechnung: Zwischenrechnung(7, _minus, 5, 2),
          fehlerHilfe: 'Zähl von 5 weiter bis 7.',
        ),
      ),
      ErklaerSchritt(
        id: 'bisZehner',
        reihenfolge: 3,
        bild: Abziehen(von: 15, weg: 5),
        sprechtext: 'Zuerst nehmen wir 5 weg. Dann bleibt genau der Zehner.',
        rechnung: Zwischenrechnung(15, _minus, 5, 10),
        mitmachFrage: MitmachFrage(
          frage: 'Wie viel ist 15 − 5?',
          erwartet: 10,
          rechnung: Zwischenrechnung(15, _minus, 5, 10),
        ),
      ),
      ErklaerSchritt(
        id: 'rest',
        reihenfolge: 4,
        bild: Abziehen(von: 10, weg: 2),
        sprechtext: 'Jetzt nehmen wir noch die 2 weg.',
        rechnung: Zwischenrechnung(10, _minus, 2, 8),
        mitmachFrage: MitmachFrage(
          frage: 'Wie viel ist 10 − 2?',
          erwartet: 8,
          rechnung: Zwischenrechnung(10, _minus, 2, 8),
          fehlerHilfe: 'Geh von 10 aus 2 Schritte zurück.',
        ),
      ),
      ErklaerSchritt(
        id: 'ergebnis',
        reihenfolge: 5,
        bild: Hervorheben(ziel: 'ergebnis', wert: 8),
        sprechtext: 'Also ist 15 − 7 = 8.',
        rechnung: Zwischenrechnung(15, _minus, 7, 8),
      ),
    ],
  );

  /// 4 · 6 über das Verdoppeln von 2 · 6: 2 · 6 = 12, 12 + 12 = 24.
  static final Erklaerung vierMalSechs = Erklaerung(
    id: 'mal_4_6_verdoppeln',
    aufgabe: NachhilfeAufgabe.mal(4, 6)!,
    weg: NachhilfeWeg.malVerdoppeln,
    stufe: NachhilfeStufe.vorzeigen,
    einleitung: 'Wir rechnen 4 · 6 mit der Kernaufgabe 2 · 6.',
    schritte: const [
      ErklaerSchritt(
        id: 'start',
        reihenfolge: 1,
        bild: FeldZeigen(zeilen: 4, spalten: 6),
        sprechtext: '4 · 6 heißt: 4 Reihen mit je 6 Punkten.',
      ),
      ErklaerSchritt(
        id: 'kern',
        reihenfolge: 2,
        bild: FeldZeigen(zeilen: 4, spalten: 6, markiert: 2),
        sprechtext: 'Die ersten 2 Reihen kennst du schon: 2 · 6.',
        rechnung: Zwischenrechnung(2, _mal, 6, 12),
        mitmachFrage: MitmachFrage(
          frage: 'Wie viel ist 2 · 6?',
          erwartet: 12,
          rechnung: Zwischenrechnung(2, _mal, 6, 12),
          fehlerHilfe: '2 · 6 ist das Doppelte von 6: 6 + 6.',
        ),
      ),
      ErklaerSchritt(
        id: 'verdoppeln',
        reihenfolge: 3,
        bild: Verdoppeln(zeilen: 2, spalten: 6),
        sprechtext:
            'Unten kommen noch einmal 2 Reihen dazu. 4 Reihen sind das Doppelte von 2 Reihen.',
        rechnung: Zwischenrechnung(12, _plus, 12, 24),
        mitmachFrage: MitmachFrage(
          frage: 'Was ist das Doppelte von 12?',
          erwartet: 24,
          rechnung: Zwischenrechnung(12, _plus, 12, 24),
          fehlerHilfe: 'Rechne 12 + 12: zuerst 10 + 10, dann 2 + 2.',
        ),
      ),
      ErklaerSchritt(
        id: 'ergebnis',
        reihenfolge: 4,
        bild: Hervorheben(ziel: 'ergebnis', wert: 24),
        sprechtext: 'Also ist 4 · 6 = 24.',
        rechnung: Zwischenrechnung(4, _mal, 6, 24),
      ),
    ],
  );

  /// 5 · 7 als Hälfte von 10 · 7: 10 · 7 = 70, 70 : 2 = 35.
  static final Erklaerung fuenfMalSieben = Erklaerung(
    id: 'mal_5_7_halbieren',
    aufgabe: NachhilfeAufgabe.mal(5, 7)!,
    weg: NachhilfeWeg.kernaufgabe,
    stufe: NachhilfeStufe.vorzeigen,
    einleitung: 'Wir rechnen 5 · 7 mit der Kernaufgabe 10 · 7.',
    schritte: const [
      ErklaerSchritt(
        id: 'start',
        reihenfolge: 1,
        bild: FeldZeigen(zeilen: 5, spalten: 7),
        sprechtext: '5 · 7 heißt: 5 Reihen mit je 7 Punkten.',
      ),
      ErklaerSchritt(
        id: 'zehn',
        reihenfolge: 2,
        bild: FeldZeigen(zeilen: 5, spalten: 7, geister: 5),
        sprechtext: 'Stell dir 10 Reihen vor. 10 · 7 sind 7 Zehner.',
        rechnung: Zwischenrechnung(10, _mal, 7, 70),
        mitmachFrage: MitmachFrage(
          frage: 'Wie viel ist 10 · 7?',
          erwartet: 70,
          rechnung: Zwischenrechnung(10, _mal, 7, 70),
          fehlerHilfe: 'Hänge an die 7 eine 0 an.',
        ),
      ),
      ErklaerSchritt(
        id: 'haelfte',
        reihenfolge: 3,
        bild: Halbieren(zeilen: 10, spalten: 7),
        sprechtext: '5 Reihen sind die Hälfte von 10 Reihen.',
        rechnung: Zwischenrechnung(70, _geteilt, 2, 35),
        mitmachFrage: MitmachFrage(
          frage: 'Was ist die Hälfte von 70?',
          erwartet: 35,
          rechnung: Zwischenrechnung(70, _geteilt, 2, 35),
          fehlerHilfe:
              'Die Hälfte von 60 ist 30, die Hälfte von 10 ist 5. Zusammen sind das 35.',
        ),
      ),
      ErklaerSchritt(
        id: 'ergebnis',
        reihenfolge: 4,
        bild: Hervorheben(ziel: 'ergebnis', wert: 35),
        sprechtext: 'Also ist 5 · 7 = 35.',
        rechnung: Zwischenrechnung(5, _mal, 7, 35),
      ),
    ],
  );

  /// 8 · 9 als 8 · 10 − 8: 8 · 10 = 80, 80 − 8 = 72.
  static final Erklaerung achtMalNeun = Erklaerung(
    id: 'mal_8_9_zehnMinus',
    aufgabe: NachhilfeAufgabe.mal(8, 9)!,
    weg: NachhilfeWeg.malZehnerMinus,
    stufe: NachhilfeStufe.vorzeigen,
    einleitung: 'Wir rechnen 8 · 9 mit der Kernaufgabe 8 · 10.',
    schritte: const [
      ErklaerSchritt(
        id: 'start',
        reihenfolge: 1,
        bild: FeldZeigen(zeilen: 8, spalten: 9),
        sprechtext: '8 · 9 heißt: 8 Reihen mit je 9 Punkten.',
      ),
      ErklaerSchritt(
        id: 'zehn',
        reihenfolge: 2,
        bild: FeldZeigen(zeilen: 8, spalten: 10),
        sprechtext: 'Stell dir vor, jede Reihe hat 10 Punkte. Das ist 8 · 10.',
        rechnung: Zwischenrechnung(8, _mal, 10, 80),
        mitmachFrage: MitmachFrage(
          frage: 'Wie viel ist 8 · 10?',
          erwartet: 80,
          rechnung: Zwischenrechnung(8, _mal, 10, 80),
          fehlerHilfe: '8 · 10 sind 8 Zehner.',
        ),
      ),
      ErklaerSchritt(
        id: 'zuviel',
        reihenfolge: 3,
        bild: Hervorheben(ziel: 'spalte', wert: 8),
        sprechtext:
            'Jede Reihe hat aber nur 9 Punkte, also einen zu viel. Wir schauen alle 8 Reihen an.',
        rechnung: Zwischenrechnung(8, _mal, 1, 8),
        mitmachFrage: MitmachFrage(
          frage: 'Wie viele Punkte sind zu viel?',
          erwartet: 8,
          rechnung: Zwischenrechnung(8, _mal, 1, 8),
          fehlerHilfe: 'In jeder Reihe einer: zähl die Reihen.',
        ),
      ),
      ErklaerSchritt(
        id: 'weg',
        reihenfolge: 4,
        bild: Abziehen(von: 80, weg: 8),
        sprechtext: 'Wir nehmen die 8 Punkte weg.',
        rechnung: Zwischenrechnung(80, _minus, 8, 72),
        mitmachFrage: MitmachFrage(
          frage: 'Wie viel ist 80 − 8?',
          erwartet: 72,
          rechnung: Zwischenrechnung(80, _minus, 8, 72),
          fehlerHilfe: 'Geh von 80 aus 8 Schritte zurück.',
        ),
      ),
      ErklaerSchritt(
        id: 'ergebnis',
        reihenfolge: 5,
        bild: Hervorheben(ziel: 'ergebnis', wert: 72),
        sprechtext: 'Also ist 8 · 9 = 72.',
        rechnung: Zwischenrechnung(8, _mal, 9, 72),
      ),
    ],
  );

  static List<Erklaerung> get alle => [
        achtPlusSieben,
        fuenfzehnMinusSieben,
        vierMalSechs,
        fuenfMalSieben,
        achtMalNeun,
      ];
}
