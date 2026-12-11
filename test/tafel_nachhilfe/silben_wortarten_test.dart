// Silbentrennung, Wortarten, Satzglieder und Einmaleins-Merkhilfen.
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/tafel/lumo_einmaleins_merkhilfe.dart';
import 'package:lumo_lernen/domain/tutoring/tafel/lumo_silbentrennung.dart';
import 'package:lumo_lernen/domain/tutoring/tafel/lumo_wortarten.dart';

void main() {
  group('Silbentrennung (Schulregel + Ausnahmen)', () {
    const sicher = {
      'Tomate': 'To-ma-te', 'Banane': 'Ba-na-ne', 'Schule': 'Schu-le',
      'Zucker': 'Zu-cker', 'Fenster': 'Fens-ter', 'Apfel': 'Ap-fel',
      'Kinder': 'Kin-der', 'Mutter': 'Mut-ter', 'Lehrer': 'Leh-rer',
      'gehen': 'ge-hen', 'Straße': 'Stra-ße', 'Katze': 'Kat-ze',
      'Hexe': 'He-xe', 'Biene': 'Bie-ne', 'Feuer': 'Feu-er', 'Bauer': 'Bau-er',
      'Ufer': 'U-fer', 'Ananas': 'A-na-nas', 'Hund': 'Hund', 'Quelle': 'Quel-le',
      'Wasser': 'Was-ser', 'Kiste': 'Kis-te', 'Tasche': 'Ta-sche',
      'Blume': 'Blu-me', 'Sonne': 'Son-ne', 'Igel': 'I-gel', 'Rakete': 'Ra-ke-te',
      'Elefant': 'E-le-fant', 'Krokodil': 'Kro-ko-dil', 'Giraffe': 'Gi-raf-fe',
      'Schokolade': 'Scho-ko-la-de', 'Kuchen': 'Ku-chen', 'Lampe': 'Lam-pe',
      // Ausnahmen
      'Familie': 'Fa-mi-lie', 'Theater': 'The-a-ter', 'Radio': 'Ra-di-o',
      'Erdbeere': 'Erd-bee-re', 'Eichhörnchen': 'Eich-hörn-chen',
      'Schmetterling': 'Schmet-ter-ling', 'Geburtstag': 'Ge-burts-tag',
      'Palatschinke': 'Pa-lat-schin-ke', 'Marille': 'Ma-ril-le',
    };
    sicher.forEach((w, s) => test(w, () {
          final r = lumoSilbentrennung(w)!;
          expect(r.teile.join('-'), s);
          expect(r.sicher, isTrue, reason: '$r');
        }));
    test('Stolpersteine werden als unsicher gemeldet', () {
      for (final w in ['Spielplatzecke', 'Ozean', 'Cello', 'Hausaufgabenheft']) {
        expect(lumoSilbentrennung(w)!.sicher, isFalse, reason: w);
      }
    });
    test('Großschreibung bleibt erhalten', () {
      expect(lumoSilbentrennung('Erdbeere')!.teile.first, 'Erd');
      expect(lumoSilbentrennung('erdbeere')!.teile.first, 'erd');
    });
    test('ungültige Eingaben', () {
      expect(lumoSilbentrennung(''), isNull);
      expect(lumoSilbentrennung('123'), isNull);
      expect(lumoSilbentrennung('brr'), isNull);
    });
  });

  group('Wortarten', () {
    String arten(String satz) => lumoAnalysiereSatz(satz)
        .arten
        .map((w) => '${w.wort}:${w.art.name}${w.sicher ? '' : '?'}')
        .join(' ');

    test('Grundstufe-Sätze', () {
      expect(arten('Der kleine Hund bellt.'),
          'Der:artikel kleine:adjektiv Hund:nomen bellt:verb');
      expect(arten('Die Sonne ist heiß.'), 'Die:artikel Sonne:nomen ist:verb heiß:adjektiv');
      expect(arten('Die Oma backt einen süßen Kuchen.'),
          'Die:artikel Oma:nomen backt:verb einen:artikel süßen:adjektiv Kuchen:nomen');
      expect(arten('Tom spielt im Garten.'),
          'Tom:nomen spielt:verb im:praeposition Garten:nomen');
      expect(arten('Wir singen ein lustiges Lied.'),
          'Wir:pronomen singen:verb ein:artikel lustiges:adjektiv Lied:nomen');
      expect(arten('Der Hase ist schneller als der Igel.'),
          'Der:artikel Hase:nomen ist:verb schneller:adjektiv als:konjunktion der:artikel Igel:nomen');
      expect(arten('Ich weiß es.'), 'Ich:pronomen weiß:verb es:pronomen');
      expect(arten('Der weiße Hase hüpft.'), 'Der:artikel weiße:adjektiv Hase:nomen hüpft:verb');
      expect(arten('Die Freundlichkeit ist wichtig.').split(' ')[1], 'Freundlichkeit:nomen');
    });
    test('klein geschriebene Spracheingabe', () {
      expect(arten('der große bär schläft'),
          'der:artikel große:adjektiv bär:nomen schläft:verb');
    });
    test('unbekannte Wörter sind unsicher', () {
      final a = lumoAnalysiereSatz('Der Hund quiekst laut.');
      expect(a.arten[2].sicher, isFalse);
    });
    test('Merkhilfen für alle Hauptwortarten', () {
      for (final w in [LumoWortart.nomen, LumoWortart.verb, LumoWortart.adjektiv,
          LumoWortart.artikel, LumoWortart.pronomen]) {
        final m = lumoWortartMerkhilfen[w]!;
        expect(m.beispiele, hasLength(greaterThanOrEqualTo(3)));
        for (final b in m.beispiele) {
          expect(b, contains('*'), reason: b);
          // Jeder Beispielsatz wird von der eigenen Analyse bestätigt.
          final markiert = RegExp(r'\*([^*]+)\*').allMatches(b).map((m) => m[1]!).toList();
          final a = lumoAnalysiereSatz(b.replaceAll('*', ''));
          for (final wort in markiert) {
            final i = a.woerter.indexOf(wort);
            expect(a.arten[i].art, w, reason: '$b → $wort');
          }
        }
      }
    });
  });

  group('Satzglieder', () {
    String glieder(String satz) {
      final a = lumoAnalysiereSatz(satz);
      final s = [for (var i = 0; i < a.woerter.length; i++)
        if (a.glieder[i] == LumoSatzglied.subjekt) a.woerter[i]].join(' ');
      final p = [for (var i = 0; i < a.woerter.length; i++)
        if (a.glieder[i] == LumoSatzglied.praedikat) a.woerter[i]].join(' ');
      return 'S=$s P=$p${a.satzgliederSicher ? '' : ' ?'}';
    }

    test('Subjekt vorne', () {
      expect(glieder('Der Hund bellt laut.'), 'S=Der Hund P=bellt');
      expect(glieder('Meine Schwester liest ein Buch.'), 'S=Meine Schwester P=liest');
      expect(glieder('Die Katze sieht die Maus.'), 'S=Die Katze P=sieht');
      expect(glieder('Wir gehen heute ins Kino.'), 'S=Wir P=gehen');
      expect(glieder('Lisa ist müde.'), 'S=Lisa P=ist');
      expect(glieder('Der kleine Igel schläft im Laub.'), 'S=Der kleine Igel P=schläft');
    });
    test('Subjekt hinter dem Prädikat', () {
      expect(glieder('Heute spielt Tom Fußball.'), 'S=Tom P=spielt');
      expect(glieder('Im Garten spielen die Kinder.'), 'S=die Kinder P=spielen');
      expect(glieder('Den Ball wirft der Bub.'), 'S=der Bub P=wirft');
    });
    test('mehrteiliges Prädikat', () {
      expect(glieder('Tom hat Fußball gespielt.'), 'S=Tom P=hat gespielt');
      expect(glieder('Der Hund läuft weg.'), 'S=Der Hund P=läuft weg');
      expect(glieder('Die Kinder können gut schwimmen.'), 'S=Die Kinder P=können schwimmen');
    });
    test('nicht sicher: Frage, Befehl, Nebensatz, zwei Sätze', () {
      for (final s in ['Spielst du mit mir?', 'Komm sofort her!',
          'Ich bleibe daheim, weil es regnet.', 'Tom lacht und Anna singt.']) {
        final a = lumoAnalysiereSatz(s);
        expect(a.satzgliederSicher, isFalse, reason: s);
        expect(a.unsicherGrund, isNotNull, reason: s);
      }
    });
    test('Merkhilfe-Beispiele stimmen mit der Analyse', () {
      for (final e in lumoSatzgliedMerkhilfen.entries) {
        for (final b in e.value.beispiele) {
          final markiert = RegExp(r'\*([^*]+)\*').firstMatch(b)![1]!;
          final a = lumoAnalysiereSatz(b.replaceAll('*', ''));
          final got = [for (var i = 0; i < a.woerter.length; i++)
            if (a.glieder[i] == e.key) a.woerter[i]].join(' ');
          expect(got, markiert, reason: b);
          expect(a.satzgliederSicher, isTrue, reason: b);
        }
      }
    });
  });

  group('Einmaleins-Merkhilfe', () {
    test('Kernaufgaben als Anker', () {
      final w = lumoEinmaleinsWeg(7, 8);
      expect((w.a, w.b, w.anker, w.rest, w.minus), (7, 8, 5, 2, false));
      expect(w.zerlegung, '5 · 8 + 2 · 8');
      expect(w.ankerWert + w.restWert, 56);
      expect(w.spruch, contains('56'));
      final n = lumoEinmaleinsWeg(9, 7);
      expect((n.a, n.anker, n.rest, n.minus), (9, 10, 1, true));
      expect(n.ankerWert - n.restWert, 63);
      // Tauschaufgabe: 9 · 6 wird als 6 · 9 = 5 · 9 + 1 · 9 gezeigt.
      final t = lumoEinmaleinsWeg(9, 6);
      expect((t.a, t.b, t.anker, t.rest), (6, 9, 5, 1));
    });
    test('alle 100 Aufgaben ergeben das richtige Ergebnis', () {
      for (var a = 1; a <= 10; a++) {
        for (var b = 1; b <= 10; b++) {
          final w = lumoEinmaleinsWeg(a, b);
          final r = w.minus ? w.ankerWert - w.restWert : w.ankerWert + w.restWert;
          expect(r, a * b, reason: '$a·$b über ${w.zerlegung}');
          expect({w.a, w.b}, {a, b});
          expect([1, 2, 5, 10], contains(w.anker));
        }
      }
    });
  });
}
