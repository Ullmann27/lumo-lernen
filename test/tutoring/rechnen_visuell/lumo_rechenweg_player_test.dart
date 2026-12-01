// Tests der Animations- und Stimm-Ebene „Rechnen visuell erklärt“ (Lumo B).
//
// ACHTUNG: Die Schritte in [_beispielSchritte] sind PLATZHALTER nur für Tests
// (platzhalter: true). Sie sind KEINE Rechenwege; die Didaktik liefert Bot A.
// Echte Abläufe werden in den Tests unten unverändert aus dem eingecheckten
// Nachhilfe-Modell (`LumoNachhilfe.plan`) übernommen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_nachhilfe.dart';
import 'package:lumo_lernen/features/story/baby_lumo_reactions.dart';
import 'package:lumo_lernen/features/tutoring/lumo_nachhilfe_screen.dart';
import 'package:lumo_lernen/features/tutoring/rechnen_visuell/lumo_rechenweg_player.dart';
import 'package:lumo_lernen/features/tutoring/rechnen_visuell/lumo_rechenweg_visuell_seite.dart';

/// Gefälschte, sofort fertige Stimme: protokolliert, was gesprochen wird.
class _FakeStimme {
  final gesprochen = <String>[];
  int stopps = 0;
  Future<bool> sprich(String text) async {
    gesprochen.add(text);
    return true;
  }

  Future<void> stopp() async => stopps++;
}

/// PLATZHALTER – klar markiertes Beispiel, kein Rechenweg.
List<LumoErklaerSchritt> _beispielSchritte() => [
      LumoErklaerSchritt(
        id: 'beispiel-1',
        sprechtext: 'BEISPIEL: Lumo legt Perlen.',
        aktion: NachhilfeAktion.perlen(3, 0),
        platzhalter: true,
      ),
      LumoErklaerSchritt(
        id: 'beispiel-2',
        sprechtext: 'BEISPIEL: Wie viele Reihen siehst du?',
        aktion: NachhilfeAktion.punkte(zeilen: 2, spalten: 3, sichtbar: 2),
        mitmachFrage: const LumoMitmachFrage(
            frage: 'BEISPIEL: Wie viele Reihen siehst du?',
            hilfe: 'BEISPIEL-Hilfe: Zähl die Reihen von oben.'),
        vomKind: true,
        platzhalter: true,
      ),
    ];

Future<void> _tippe(WidgetTester tester, Key key) async {
  final f = find.byKey(key);
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await tester.pump(const Duration(milliseconds: 20));
}

Future<void> _eintippen(WidgetTester tester, int zahl) async {
  for (final z in '$zahl'.split('')) {
    await _tippe(tester, ValueKey('nachhilfe-ziffer-$z'));
  }
  await _tippe(tester, const ValueKey('nachhilfe-ziffer-ok'));
}

Widget _app(Widget kind) => MaterialApp(
      home: Scaffold(
        backgroundColor: const Color(0xFF03193F),
        body: SingleChildScrollView(child: kind),
      ),
    );

void main() {
  testWidgets(
      'Platzhalter: spricht Schritt für Schritt, meldet Antwort nach außen, '
      'bewertet nicht selbst, Baby-LUMO folgt', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 892));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final stimme = _FakeStimme();
    final baby = BabyLumoReactionController();
    addTearDown(baby.dispose);
    final antworten = <LumoMitmachAntwort>[];
    var rueckmeldung = LumoMitmachRueckmeldung.nochmal;
    var fertig = 0;
    await tester.pumpWidget(_app(LumoRechenwegPlayer(
      schritte: _beispielSchritte(),
      reduceMotion: true,
      babyLumo: baby,
      sprecher: stimme.sprich,
      sprechStopp: stimme.stopp,
      onFertig: () => fertig++,
      onAntwort: (a) {
        antworten.add(a);
        return rueckmeldung;
      },
    )));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('rechenweg-platzhalter')), findsOneWidget);
    expect(stimme.gesprochen, ['BEISPIEL: Lumo legt Perlen.']);
    expect(find.text('Schritt 1 von 2'), findsOneWidget);
    expect(find.byKey(const ValueKey('zehnerfeld-summe')), findsOneWidget);
    expect(find.text('3'), findsWidgets);
    expect(baby.value, BabyLumoReaction.explain);

    await _tippe(tester, const ValueKey('rechenweg-weiter'));
    await tester.pump();
    expect(find.text('Schritt 2 von 2'), findsOneWidget);
    expect(stimme.gesprochen.last, 'BEISPIEL: Wie viele Reihen siehst du?');
    // Mitmach-Frage: Baby-LUMO hört zu, Ziffernblock statt „Weiter“.
    expect(baby.value, BabyLumoReaction.listen);
    expect(find.byKey(const ValueKey('rechenweg-weiter')), findsNothing);
    // Material des Kind-Schritts bewegt sich erst nach der Rückmeldung.
    expect(find.byKey(const ValueKey('nachhilfe-punkte-stand')), findsNothing);

    await _eintippen(tester, 5);
    await tester.pump();
    expect(antworten.single.wert, 5);
    expect(antworten.single.schrittId, 'beispiel-2');
    expect(antworten.single.versuch, 1);
    // Aufrufer sagt „nochmal“: ermutigen, Hilfe vorlesen, gleicher Schritt.
    expect(baby.value, BabyLumoReaction.encourage);
    expect(stimme.gesprochen.last, 'BEISPIEL-Hilfe: Zähl die Reihen von oben.');
    expect(find.text('Schritt 2 von 2'), findsOneWidget);

    rueckmeldung = LumoMitmachRueckmeldung.richtig;
    await _eintippen(tester, 2);
    await tester.pump();
    expect(antworten.last.versuch, 2);
    expect(find.byKey(const ValueKey('nachhilfe-punkte-stand')), findsOneWidget);
    expect(find.text('Fertig'), findsOneWidget);
    expect(fertig, 1);
    // Nach Jubel über die richtige Antwort: Abschluss = begrüßen/verabschieden.
    expect(baby.value, BabyLumoReaction.greet);

    final stoppsVorher = stimme.stopps;
    await tester.pumpWidget(const SizedBox());
    expect(stimme.stopps, greaterThan(stoppsVorher),
        reason: 'dispose stoppt die Stimme');
  });

  testWidgets('Aufgabenwechsel stoppt die Stimme und beginnt von vorn',
      (tester) async {
    final stimme = _FakeStimme();
    final a = _beispielSchritte();
    Widget player(List<LumoErklaerSchritt> s) => _app(LumoRechenwegPlayer(
          schritte: s,
          reduceMotion: true,
          zeigeBabyLumo: false,
          sprecher: stimme.sprich,
          sprechStopp: stimme.stopp,
          onAntwort: (_) => LumoMitmachRueckmeldung.weiter,
        ));
    await tester.pumpWidget(player(a));
    await tester.pump();
    await tester.pump();
    await _tippe(tester, const ValueKey('rechenweg-weiter'));
    await tester.pump();
    expect(find.text('Schritt 2 von 2'), findsOneWidget);
    final stopps = stimme.stopps;
    await tester.pumpWidget(player(_beispielSchritte()));
    await tester.pump();
    await tester.pump();
    expect(stimme.stopps, greaterThan(stopps));
    expect(find.text('Schritt 1 von 2'), findsOneWidget);
  });

  testWidgets('Ohne Reduced Motion erscheinen Reihen nacheinander im Takt',
      (tester) async {
    final stimme = _FakeStimme();
    await tester.pumpWidget(_app(LumoRechenwegPlayer(
      schritte: [
        LumoErklaerSchritt(
          id: 'beispiel-reihen',
          sprechtext: 'BEISPIEL: Reihen',
          aktion: NachhilfeAktion.punkte(zeilen: 3, spalten: 4, sichtbar: 3),
          platzhalter: true,
        ),
      ],
      zeigeBabyLumo: false,
      sprecher: stimme.sprich,
      sprechStopp: stimme.stopp,
      onAntwort: (_) => LumoMitmachRueckmeldung.weiter,
    )));
    await tester.pump();
    await tester.pump();
    final state = tester
        .state<LumoRechenwegPlayerState>(find.byType(LumoRechenwegPlayer));
    // Noch nicht fertig: die Bewegung läuft Reihe für Reihe.
    expect(find.byKey(const ValueKey('rechenweg-weiter')), findsOneWidget);
    expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('rechenweg-weiter')))
            .onPressed,
        isNull);
    for (var i = 0; i < 3; i++) {
      await tester.pump(LumoRechenwegPlayerState.takt);
    }
    await tester.pump(const Duration(milliseconds: 600));
    expect(state.index, 0);
    expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('rechenweg-weiter')))
            .onPressed,
        isNotNull);
    await tester.pumpWidget(const SizedBox());
  });

  group('Echte Nachhilfe-Pläne (unverändert aus LumoNachhilfe.plan)', () {
    const tutor = LumoNachhilfe();
    for (final (a, b) in [(4, 6), (5, 7), (8, 9)]) {
      for (final stufe in [
        NachhilfeStufe.vorzeigen,
        NachhilfeStufe.teilschritt
      ]) {
        testWidgets('$a · $b, ${stufe.name}: alle Schritte abspielbar',
            (tester) async {
          await tester.binding.setSurfaceSize(const Size(412, 892));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final aufgabe = NachhilfeAufgabe.mal(a, b)!;
          for (final weg in tutor.wegeFuer(aufgabe)) {
            final plan = tutor.plan(aufgabe, weg, stufe);
            expect(plan.schritte, isNotEmpty);
            final stimme = _FakeStimme();
            await tester.pumpWidget(MaterialApp(
              home: LumoRechenwegVisuellSeite(
                key: ValueKey('$a-$b-${weg.name}-${stufe.name}'),
                plan: plan,
                reduceMotion: true,
                sprecher: stimme.sprich,
                sprechStopp: stimme.stopp,
              ),
            ));
            await tester.pump();
            await tester.pump();
            var sicherheit = 0;
            while (find.text('Fertig').evaluate().isEmpty) {
              expect(sicherheit++, lessThan(40), reason: '${weg.name} hängt');
              final state = tester.state<LumoRechenwegPlayerState>(
                  find.byType(LumoRechenwegPlayer));
              final s = plan.schritte[state.index];
              if (state.wartetAufAntwort) {
                final erwartet = s.frage ?? s.aktion.wert('richtig');
                if (s.aktion.art == 'ergebnis' && s.frage == null) {
                  await _tippe(tester, ValueKey('rechenweg-option-$erwartet'));
                } else {
                  await _eintippen(tester, erwartet);
                }
              } else {
                await _tippe(tester, const ValueKey('rechenweg-weiter'));
              }
              await tester.pump();
            }
            // Jeder Plantext wurde gesprochen (Stimme Schritt für Schritt).
            for (final s in plan.schritte) {
              expect(stimme.gesprochen, contains(s.text));
            }
            await tester.pumpWidget(const SizedBox());
          }
        });
      }
    }
  });

  test('Antwortprüfung vergleicht nur mit dem Plan (keine eigene Didaktik)',
      () {
    const tutor = LumoNachhilfe();
    final aufgabe = NachhilfeAufgabe.mal(8, 9)!;
    final plan = tutor.plan(
        aufgabe, tutor.wegeFuer(aufgabe).first, NachhilfeStufe.teilschritt);
    final mitFrage = plan.schritte.where((s) => s.frage != null).toList();
    expect(mitFrage, isNotEmpty);
    for (final s in mitFrage) {
      expect(lumoNachhilfeAntwortPruefen(s, s.frage!),
          LumoMitmachRueckmeldung.richtig);
      expect(lumoNachhilfeAntwortPruefen(s, s.frage! + 1),
          LumoMitmachRueckmeldung.nochmal);
    }
  });

  group('Erweiterung der vorhandenen Nachhilfe', () {
    Future<void> zeige(WidgetTester tester, {required bool visuell}) async {
      await tester.binding.setSurfaceSize(const Size(412, 892));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        home: LumoNachhilfeScreen(
          aufgabe: NachhilfeAufgabe.mal(4, 6)!,
          startStufe: NachhilfeStufe.vorzeigen,
          reduceMotion: true,
          rechenwegVisuell: visuell,
          onSpeak: (_) async {},
          onStopSpeech: () {},
        ),
      ));
      await tester.pump(const Duration(milliseconds: 50));
    }

    testWidgets('Standard aus: Nachhilfe bleibt unverändert', (tester) async {
      await zeige(tester, visuell: false);
      expect(find.byKey(const ValueKey('nachhilfe-rechenweg-visuell')),
          findsNothing);
      expect(find.byKey(const ValueKey('nachhilfe-text')), findsOneWidget);
    });

    testWidgets('Zugeschaltet: Knopf öffnet denselben Plan Schritt für Schritt',
        (tester) async {
      await zeige(tester, visuell: true);
      await _tippe(tester, const ValueKey('nachhilfe-rechenweg-visuell'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(LumoRechenwegPlayer), findsOneWidget);
      expect(find.byKey(const ValueKey('rechenweg-fortschritt')),
          findsOneWidget);
      final nav =
          Navigator.of(tester.element(find.byType(LumoRechenwegPlayer)));
      expect(nav.canPop(), isTrue);
      nav.pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LumoRechenwegPlayer), findsNothing);
      expect(find.byKey(const ValueKey('nachhilfe-text')), findsOneWidget);
    });
  });
}
