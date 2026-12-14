// Aufgabenerkennung der LUMO-Tafel: viele Beispiele je Gebiet und Schulstufe.
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/tafel/lumo_aufgaben_erkennung.dart';
import 'package:lumo_lernen/domain/tutoring/tafel/lumo_wortarten.dart';
import 'package:lumo_lernen/domain/tutoring/tafel/lumo_zahlwoerter.dart';

LumoRechenAufgabe rechnen(String s) {
  final r = lumoErkenneAufgabe(s);
  expect(r, isA<LumoRechenAufgabe>(), reason: s);
  return r! as LumoRechenAufgabe;
}

void main() {
  group('Zahlwörter', () {
    const faelle = {
      'null': 0, 'eins': 1, 'sieben': 7, 'elf': 11, 'zwölf': 12,
      'siebzehn': 17, 'zwanzig': 20, 'einundzwanzig': 21,
      'siebenundvierzig': 47, 'neunundneunzig': 99, 'hundert': 100,
      'hunderteins': 101, 'dreihundertsiebenundvierzig': 347,
      'tausend': 1000, 'zweitausendeins': 2001,
      'zwölftausenddreihundertfünfundvierzig': 12345,
      'neunhundertneunundneunzigtausend': 999000, '347': 347, '12.345': 12345,
    };
    faelle.forEach((w, n) => test(w, () => expect(lumoZahlAusWort(w), n)));
    test('keine Zahl', () {
      for (final w in ['hund', 'einsam', 'zwanzigund', 'undzwanzig', 'hunderthundert']) {
        expect(lumoZahlAusWort(w), isNull, reason: w);
      }
    });
    test('im Satz', () {
      expect(lumoZahlwoerterZuZiffern('was ist sieben mal acht?'), 'was ist 7 mal 8?');
      expect(lumoZahlwoerterZuZiffern('siebenmal acht'), '7 mal 8');
      expect(lumoZahlwoerterZuZiffern('drei hundert plus zwei'), '300 plus 2');
      expect(lumoZahlwoerterZuZiffern('noch einmal bitte'), 'noch einmal bitte');
    });
  });

  group('Rechnen – Schulstufe 1 (bis 20, Zehnerübergang)', () {
    test('Ziffern und Wörter', () {
      for (final (s, a, art, b) in [
        ('8 + 7', 8, LumoRechenart.plus, 7),
        ('Was ist acht plus sieben?', 8, LumoRechenart.plus, 7),
        ('wie viel ist 9 und 5', 9, LumoRechenart.plus, 5),
        ('15 - 8', 15, LumoRechenart.minus, 8),
        ('fünfzehn minus acht', 15, LumoRechenart.minus, 8),
        ('13−6=?', 13, LumoRechenart.minus, 6),
        ('Rechne 6+6', 6, LumoRechenart.plus, 6),
      ]) {
        final r = rechnen(s);
        expect((r.a, r.art, r.b), (a, art, b), reason: s);
        expect(r.schulstufe, 1, reason: s);
      }
      expect(rechnen('8 + 7').weg, LumoRechenweg.zehnerUebergang);
      expect(rechnen('3 + 4').weg, LumoRechenweg.kopfrechnen);
    });
  });

  group('Rechnen – Schulstufe 2 (bis 100, Einmaleins)', () {
    test('Kopfrechnen bis 100', () {
      final r = rechnen('34 plus 27');
      expect((r.a, r.b, r.weg, r.schulstufe), (34, 27, LumoRechenweg.kopfrechnen, 2));
      expect(rechnen('sechsundfünfzig minus neunzehn').weg, LumoRechenweg.kopfrechnen);
    });
    test('Einmaleins in allen Schreibweisen', () {
      for (final s in ['7 mal 8', '7 x 8', '7×8', '7*8', '7 · 8', 'sieben mal acht',
          'siebenmal acht', 'Was ist 7 multipliziert mit 8']) {
        final r = rechnen(s);
        expect((r.a, r.art, r.b, r.weg), (7, LumoRechenart.mal, 8, LumoRechenweg.einmaleins),
            reason: s);
      }
    });
    test('Geteilt im Einmaleins', () {
      for (final s in ['56 : 8', '56 geteilt durch 8', '56 durch 8', '56 / 8', '56 ÷ 8',
          'sechsundfünfzig dividiert durch acht']) {
        final r = rechnen(s);
        expect((r.a, r.art, r.b, r.weg), (56, LumoRechenart.geteilt, 8, LumoRechenweg.verteilen),
            reason: s);
      }
    });
    test('Merkhilfe erkannt', () {
      expect(rechnen('Wie merke ich mir 7 mal 8?').merkhilfe, isTrue);
      expect(rechnen('Gibt es einen Trick für 9 mal 6').merkhilfe, isTrue);
      expect(rechnen('9 mal 6').merkhilfe, isFalse);
    });
    test('Einmaleins-Reihen', () {
      for (final (s, n) in [
        ('Die 7er Reihe', 7), ('Wie lerne ich die Siebenerreihe?', 7),
        ('Einmaleins mit 8', 8), ('die achter reihe bitte', 8),
        ('Wie merk ich mir die 9er-Reihe', 9), ('1x1 Reihe von 6', 6),
      ]) {
        final r = lumoErkenneAufgabe(s);
        expect(r, isA<LumoEinmaleinsReihe>(), reason: s);
        expect((r! as LumoEinmaleinsReihe).reihe, n, reason: s);
      }
    });
  });

  group('Rechnen – Schulstufe 3/4 (schriftlich)', () {
    test('schriftliche Verfahren', () {
      for (final (s, a, art, b, stufe) in [
        ('347 + 285', 347, LumoRechenart.plus, 285, 3),
        ('dreihundertsiebenundvierzig plus zweihundertfünfundachtzig', 347, LumoRechenart.plus, 285, 3),
        ('702 - 358', 702, LumoRechenart.minus, 358, 3),
        ('4528 + 3976', 4528, LumoRechenart.plus, 3976, 4),
        ('347 mal 6', 347, LumoRechenart.mal, 6, 3),
        ('852 : 4', 852, LumoRechenart.geteilt, 4, 3),
        ('12.345 + 678', 12345, LumoRechenart.plus, 678, 4),
      ]) {
        final r = rechnen(s);
        expect((r.a, r.art, r.b, r.weg, r.schulstufe),
            (a, art, b, LumoRechenweg.schriftlich, stufe), reason: s);
      }
    });
    test('außerhalb der Volksschule ehrlich', () {
      expect(rechnen('3 - 7').weg, LumoRechenweg.ausserhalb);
      expect(rechnen('345 × 12').weg, LumoRechenweg.ausserhalb);
      expect(rechnen('8 : 0').weg, LumoRechenweg.ausserhalb);
    });
  });

  group('Nicht sicher → LUMO fragt nach', () {
    test('Sachaufgabe ohne Rechenzeichen', () {
      final r = lumoErkenneAufgabe('Lisa hat 5 Äpfel und bekommt 3 dazu. Wie viele hat sie?');
      expect(r, isA<LumoUnsicher>());
      final u = r! as LumoUnsicher;
      expect(u.grund, LumoUnsicherGrund.rechenartFehlt);
      expect(u.zahlen, [5, 3]);
      expect(u.auswahl, hasLength(4));
      final r2 = lumoErkenneAufgabe('Im Bus sitzen zwölf Kinder, vier steigen aus');
      expect((r2! as LumoUnsicher).zahlen, [12, 4]);
    });
    test('mehrere Rechnungen', () {
      final r = lumoErkenneAufgabe('3 + 4 + 5');
      expect((r! as LumoUnsicher).grund, LumoUnsicherGrund.mehrereRechnungen);
    });
    test('Silben ohne Wort', () {
      final r = lumoErkenneAufgabe('Wie trennt man?');
      expect((r! as LumoUnsicher).grund, LumoUnsicherGrund.wortFehlt);
    });
    test('kein Lernthema bleibt beim Gespräch', () {
      for (final s in ['Hallo Lumo', 'Mir ist langweilig', 'Ich habe einen Hund', 'noch einmal bitte']) {
        expect(lumoErkenneAufgabe(s), isNull, reason: s);
      }
    });
  });

  group('Deutsch', () {
    test('Silben', () {
      for (final (s, w) in [
        ('Wie trennt man Tomate?', 'Tomate'),
        ('Silben von Schmetterling', 'Schmetterling'),
        ('klatsch mal Banane', 'Banane'),
        ('Wie viele Silben hat Erdbeere', 'Erdbeere'),
      ]) {
        final r = lumoErkenneAufgabe(s);
        expect((r! as LumoSilbenAufgabe).wort, w, reason: s);
      }
    });
    test('Wortarten mit Satz und Begriff', () {
      for (final (s, ziel, satz) in [
        ('Finde das Adjektiv: Der kleine Hund bellt.', LumoWortart.adjektiv, 'Der kleine Hund bellt.'),
        ('Wo ist das Wiewort in „Die Sonne ist heiß.“', LumoWortart.adjektiv, 'Die Sonne ist heiß.'),
        ('Welche Nomen sind im Satz Die Oma backt einen Kuchen', LumoWortart.nomen, 'Die Oma backt einen Kuchen'),
        ('Unterstreiche die Verben: Die Kinder singen und tanzen.', LumoWortart.verb, 'Die Kinder singen und tanzen.'),
        ('Was ist ein Adjektiv?', LumoWortart.adjektiv, null),
        ('Was ist ein Namenwort', LumoWortart.nomen, null),
        ('Was sind Tunwörter?', LumoWortart.verb, null),
        ('Was ist ein Fürwort', LumoWortart.pronomen, null),
      ]) {
        final r = lumoErkenneAufgabe(s);
        expect(r, isA<LumoWortartAufgabe>(), reason: s);
        final w = r! as LumoWortartAufgabe;
        expect((w.ziel, w.satz), (ziel, satz), reason: s);
      }
    });
    test('Satzglieder', () {
      for (final (s, ziel, satz) in [
        ('Finde das Subjekt: Der Hund bellt laut.', LumoSatzglied.subjekt, 'Der Hund bellt laut.'),
        ('Was ist das Prädikat in „Tom spielt Fußball.“', LumoSatzglied.praedikat, 'Tom spielt Fußball.'),
        ('Was ist ein Subjekt?', LumoSatzglied.subjekt, null),
        ('Was ist die Satzaussage', LumoSatzglied.praedikat, null),
      ]) {
        final r = lumoErkenneAufgabe(s);
        expect(r, isA<LumoSatzgliedAufgabe>(), reason: s);
        final w = r! as LumoSatzgliedAufgabe;
        expect((w.ziel, w.satz), (ziel, satz), reason: s);
      }
    });
  });
}
