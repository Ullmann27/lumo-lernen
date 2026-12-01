import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_nachhilfe.dart';
import 'package:lumo_lernen/features/tutoring/lumo_nachhilfe_screen.dart';

/// Gestufte Rechenhilfe für Plus bis 20 mit Zehnerübergang (6 + 8):
/// Stufenhilfe am Rechenrahmen und beim Zerlegen, Rückmeldung auf falsche
/// und richtige Handlungen, weniger Bewegung. Ergänzt
/// lumo_nachhilfe_screen_stufen_test.dart (Port-Prüfung zu #530).
Future<void> _zeige(WidgetTester tester,
    {required NachhilfeWeg weg,
    NachhilfeStufe stufe = NachhilfeStufe.teilschritt,
    bool reduceMotion = true}) async {
  await tester.binding.setSurfaceSize(const Size(412, 892));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(MaterialApp(
      home: LumoNachhilfeScreen(
    aufgabe: NachhilfeAufgabe.addition(6, 8)!,
    startStufe: stufe,
    startWeg: weg,
    reduceMotion: reduceMotion,
  )));
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _tippe(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 50));
}

String? _rueckmeldung(WidgetTester tester) {
  final f = find.byKey(const ValueKey('nachhilfe-rueckmeldung'));
  return f.evaluate().isEmpty ? null : tester.widget<Text>(f).data;
}

String _sichtbarerText(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((t) => t.data ?? t.textSpan?.toPlainText() ?? '')
    .join('\n');

/// Zählt Frames, bis keine Animation mehr läuft (höchstens [max]).
Future<int> _framesBisRuhe(WidgetTester tester, {int max = 120}) async {
  var n = 0;
  while (tester.hasRunningAnimations && n < max) {
    await tester.pump(const Duration(milliseconds: 16));
    n++;
  }
  return n;
}

void main() {
  test('Fachlich: 6 + 8 = 14 mit Zehnerübergang, Zerlegung 4 + 4', () {
    final a = NachhilfeAufgabe.addition(6, 8)!;
    expect(a.ergebnis, 14);
    expect(a.zehnerUebergang, isTrue);
    // 6 + 4 = 10, dann + 4 = 14.
    expect(10 - a.a, 4);
    expect(a.b - (10 - a.a), 4);
    // Zwillinge (Vorzeigen/Üben) verraten nie das Original-Ergebnis.
    const tutor = LumoNachhilfe();
    expect(tutor.zwilling(a).ergebnis, isNot(14));
    expect(tutor.zwilling(a, variante: 1).ergebnis, isNot(14));
  });

  testWidgets(
      'Stufe Gemeinsam, Rechenrahmen: Lumo beginnt, Kind macht die Reihe voll; '
      'zu viele Perlen werden freundlich gemeldet', (tester) async {
    await _zeige(tester, weg: NachhilfeWeg.rechenrahmen);
    expect(find.text('Stufe 4 von 5: Gemeinsam'), findsOneWidget);
    expect(find.textContaining('Wir fangen 6 + 8 gemeinsam an'),
        findsOneWidget);
    await _tippe(tester, 'nachhilfe-weiter');
    expect(find.text('Du bist dran'), findsOneWidget);
    expect(find.text('Mach die erste Reihe voll. Wie viele fehlen bis 10?'),
        findsOneWidget);
    expect(find.byKey(const ValueKey('nachhilfe-weiter')), findsNothing,
        reason: 'Lumo wartet auf die Handlung des Kindes.');

    // Falsch: eine Perle in der zweiten Reihe, bevor die erste voll ist.
    await _tippe(tester, 'nachhilfe-perle-2-0');
    expect(_rueckmeldung(tester),
        'Das sind zu viele. Schieb eine Perle zurück.');
    expect(find.byKey(const ValueKey('nachhilfe-weiter')), findsNothing);

    // Korrigieren und richtig: zweite Reihe leer, erste Reihe auf 10.
    await _tippe(tester, 'nachhilfe-perle-2-0');
    await _tippe(tester, 'nachhilfe-perle-1-9');
    expect(find.text('Geschafft!'), findsOneWidget);
    expect(
        find.textContaining('Du hast zuerst die Zehnerreihe voll gemacht'),
        findsOneWidget,
        reason: 'Lob für die Strategie, nicht nur fürs Ergebnis.');
    expect(find.byKey(const ValueKey('nachhilfe-zur-aufgabe')), findsOneWidget,
        reason: 'Den Rest (6 + 8) rechnet das Kind in der Aufgabe fertig.');
    expect(_sichtbarerText(tester), isNot(contains('= 14')),
        reason: 'Das Ergebnis der Originalaufgabe rechnet das Kind selbst.');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Stufe Gemeinsam, Zerlegen: falsche Zerlegung wird erklärt, 4 + 4 passt',
      (tester) async {
    await _zeige(tester, weg: NachhilfeWeg.zerlegen);
    await _tippe(tester, 'nachhilfe-weiter');
    expect(find.text('Du bist dran'), findsOneWidget);
    expect(find.byKey(const ValueKey('nachhilfe-zerlegung-4-4')),
        findsOneWidget);
    final falsch = find.byWidgetPredicate((w) =>
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith('nachhilfe-zerlegung-') &&
        (w.key! as ValueKey<String>).value != 'nachhilfe-zerlegung-4-4');
    expect(falsch, findsWidgets, reason: 'Es gibt auch falsche Angebote.');
    final key = (tester.widget(falsch.first).key! as ValueKey<String>).value;
    final teil1 = int.parse(key.split('-')[2]);
    await _tippe(tester, key);
    expect(_rueckmeldung(tester),
        'Mit $teil1 wird die Reihe nicht genau 10. Probier es noch einmal.');
    expect(6 + teil1, isNot(10), reason: 'Die Rückmeldung ist fachlich wahr.');
    await _tippe(tester, 'nachhilfe-zerlegung-4-4');
    expect(find.text('Schieb den ersten Teil dazu, bis die Reihe voll ist.'),
        findsOneWidget);
    await _tippe(tester, 'nachhilfe-perle-1-9');
    expect(find.text('Geschafft!'), findsOneWidget);
    expect(find.byKey(const ValueKey('nachhilfe-zur-aufgabe')), findsOneWidget);
    expect(_sichtbarerText(tester), isNot(contains('= 14')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Stufe Kleiner Tipp: nur ein Anstoß, dann zurück zur Aufgabe',
      (tester) async {
    await _zeige(tester,
        weg: NachhilfeWeg.rechenrahmen, stufe: NachhilfeStufe.hinweis);
    expect(find.text('Stufe 1 von 5: Kleiner Tipp'), findsOneWidget);
    await _tippe(tester, 'nachhilfe-weiter');
    await _tippe(tester, 'nachhilfe-weiter');
    expect(find.byKey(const ValueKey('nachhilfe-zur-aufgabe')), findsOneWidget);
    expect(find.byKey(const ValueKey('nachhilfe-mehr-hilfe')), findsOneWidget,
        reason: 'Mehr Hilfe bleibt jederzeit möglich.');
    expect(_sichtbarerText(tester), isNot(contains('= 14')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Weniger Bewegung: nach einem Schritt kommt das Bild rasch zur '
      'Ruhe, gleicher Inhalt', (tester) async {
    await _zeige(tester, weg: NachhilfeWeg.rechenrahmen, reduceMotion: true);
    await _tippe(tester, 'nachhilfe-weiter');
    final frames = await _framesBisRuhe(tester);
    expect(frames, lessThan(40),
        reason: 'Mit „weniger Bewegung“ laufen keine Animationen weiter.');
    expect(find.text('Du bist dran'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mit Bewegung: derselbe Schritt ist sanft animiert',
      (tester) async {
    await _zeige(tester, weg: NachhilfeWeg.rechenrahmen, reduceMotion: false);
    await _tippe(tester, 'nachhilfe-weiter');
    expect(tester.hasRunningAnimations, isTrue);
    expect(find.text('Du bist dran'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });
}
