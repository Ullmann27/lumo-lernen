// Tests der Animations- und Stimm-Ebene „Rechnen visuell erklärt“ (Lumo B).
//
// Abgespielt werden A's Beispiel-Erklärungen (`ErklaerBeispiele.alle`,
// PR #599) und unverändert übernommene Nachhilfe-Pläne
// (`Erklaerung.ausPlan(LumoNachhilfe().plan(...))`). [_platzhalter] ist ein
// klar markiertes Test-BEISPIEL ohne didaktischen Anspruch.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/domain/tutoring/erklaer_beispiele.dart';
import 'package:lumo_lernen/domain/tutoring/erklaer_schritte.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_nachhilfe.dart';
import 'package:lumo_lernen/features/story/baby_lumo_reactions.dart';
import 'package:lumo_lernen/features/tutoring/lumo_nachhilfe_screen.dart';
import 'package:lumo_lernen/features/tutoring/rechnen_visuell/lumo_erklaer_audio.dart';
import 'package:lumo_lernen/features/tutoring/rechnen_visuell/lumo_erklaer_aufnahmen.dart';
import 'package:lumo_lernen/features/tutoring/rechnen_visuell/lumo_erklaer_bild_animation.dart';
import 'package:lumo_lernen/features/tutoring/rechnen_visuell/lumo_rechenweg_player.dart';
import 'package:lumo_lernen/features/tutoring/rechnen_visuell/lumo_rechenweg_visuell_seite.dart';
import '../../helpers/lumo_capture.dart';

/// Gefälschte Stimme: protokolliert Schlüssel und Text, „spielt“ sofort.
class _FakeStimme implements LumoErklaerStimme {
  final schluessel = <String>[];
  final texte = <String>[];
  int stopps = 0;
  @override
  Future<bool> sprich(String s, String text) async {
    schluessel.add(s);
    texte.add(text);
    return true;
  }

  @override
  Future<void> stopp() async => stopps++;
}

/// PLATZHALTER – klar markiertes Test-Beispiel, KEIN Rechenweg.
final _platzhalter = Erklaerung(
  id: 'test_platzhalter',
  aufgabe: NachhilfeAufgabe.mal(2, 3)!,
  weg: NachhilfeWeg.punktefeld,
  stufe: NachhilfeStufe.vorzeigen,
  schritte: const [
    ErklaerSchritt(
      id: 'p1',
      reihenfolge: 1,
      bild: PlaettchenLegen(liegen: 0, dazu: 3),
      sprechtext: 'BEISPIEL: Lumo legt Plättchen.',
    ),
    ErklaerSchritt(
      id: 'p2',
      reihenfolge: 2,
      akteur: NachhilfeAkteur.kind,
      bild: FeldZeigen(zeilen: 2, spalten: 3),
      sprechtext: 'BEISPIEL: Jetzt du.',
      mitmachFrage: MitmachFrage(
          frage: 'BEISPIEL: Wie viele Reihen?',
          erwartet: 2,
          fehlerHilfe: 'BEISPIEL-Hilfe: Zähl von oben.'),
    ),
  ],
);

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

LumoRechenwegPlayerState _state(WidgetTester tester) =>
    tester.state<LumoRechenwegPlayerState>(find.byType(LumoRechenwegPlayer));

/// Spielt bis „Fertig“; beantwortet Fragen mit [antwort].
Future<void> _spieleDurch(WidgetTester tester,
    {required int Function(ErklaerSchritt s) antwort,
    Duration takt = Duration.zero}) async {
  var sicherheit = 0;
  while (!_state(tester).fertig) {
    expect(sicherheit++, lessThan(60), reason: 'Ablauf hängt');
    final st = _state(tester);
    if (st.wartetAufAntwort) {
      final s = st.widget.erklaerung.geordnet[st.index];
      final opt = lumoSchrittOptionen(s);
      if (opt.isNotEmpty) {
        await _tippe(tester, ValueKey('rechenweg-option-${antwort(s)}'));
      } else {
        await _eintippen(tester, antwort(s));
      }
    } else if (st.wartetAufWeiter) {
      await _tippe(tester, const ValueKey('rechenweg-weiter'));
    }
    await tester.pump(takt);
    await tester.pump();
  }
}

int _richtig(ErklaerSchritt s) {
  final f = s.mitmachFrage;
  if (f != null) return f.erwartet;
  final b = s.bild as BestehendeAktion;
  return b.aktion.wert('richtig');
}

void main() {
  testWidgets(
      'Platzhalter: Stimme pro Schritt, Antwort geht nach außen, '
      'Komponente bewertet nicht, Baby-LUMO folgt', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 892));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final stimme = _FakeStimme();
    final baby = BabyLumoReactionController();
    addTearDown(baby.dispose);
    final antworten = <LumoMitmachAntwort>[];
    var rueck = LumoMitmachRueckmeldung.nochmal;
    var fertig = 0;
    await tester.pumpWidget(_app(LumoRechenwegPlayer(
      erklaerung: _platzhalter,
      platzhalter: true,
      reduceMotion: true,
      babyLumo: baby,
      stimme: stimme,
      onFertig: () => fertig++,
      onAntwort: (a) {
        antworten.add(a);
        return rueck;
      },
    )));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('rechenweg-platzhalter')), findsOneWidget);
    expect(stimme.schluessel, ['test_platzhalter/p1']);
    expect(find.text('Schritt 1 von 2'), findsOneWidget);
    expect(find.byKey(const ValueKey('erklaer-plaettchen')), findsOneWidget);
    expect(baby.value, BabyLumoReaction.explain);

    await _tippe(tester, const ValueKey('rechenweg-weiter'));
    await tester.pump();
    expect(find.text('Schritt 2 von 2'), findsOneWidget);
    expect(stimme.texte.sublist(1),
        ['BEISPIEL: Jetzt du.', 'BEISPIEL: Wie viele Reihen?']);
    expect(find.byKey(const ValueKey('rechenweg-frage')), findsOneWidget);
    expect(baby.value, BabyLumoReaction.listen);
    // Kind-Schritt: Bild erst nach der Rückmeldung des Aufrufers.
    expect(find.byKey(const ValueKey('erklaer-punkte')), findsNothing);

    await _eintippen(tester, 5);
    await tester.pump();
    expect(antworten.single.wert, 5);
    expect(antworten.single.schritt.id, 'p2');
    expect(antworten.single.versuch, 1);
    expect(baby.value, BabyLumoReaction.encourage);
    expect(find.byKey(const ValueKey('rechenweg-hilfe')), findsOneWidget);
    expect(stimme.schluessel.last, 'test_platzhalter/p2/hilfe');
    expect(find.text('Schritt 2 von 2'), findsOneWidget);

    rueck = LumoMitmachRueckmeldung.richtig;
    await _eintippen(tester, 2);
    await tester.pump();
    expect(antworten.last.versuch, 2);
    expect(find.byKey(const ValueKey('erklaer-punkte')), findsOneWidget);
    expect(find.text('Fertig'), findsOneWidget);
    expect(fertig, 1);
    expect(baby.value, BabyLumoReaction.greet);

    final vorher = stimme.stopps;
    await tester.pumpWidget(const SizedBox());
    expect(stimme.stopps, greaterThan(vorher), reason: 'dispose stoppt');
  });

  testWidgets('Aufgabenwechsel stoppt die Stimme und beginnt von vorn',
      (tester) async {
    final stimme = _FakeStimme();
    Widget player(Erklaerung e) => _app(LumoRechenwegPlayer(
          erklaerung: e,
          reduceMotion: true,
          zeigeBabyLumo: false,
          stimme: stimme,
          onAntwort: (_) => LumoMitmachRueckmeldung.weiter,
        ));
    await tester.pumpWidget(player(_platzhalter));
    await tester.pump();
    await tester.pump();
    await _tippe(tester, const ValueKey('rechenweg-weiter'));
    await tester.pump();
    expect(find.text('Schritt 2 von 2'), findsOneWidget);
    final stopps = stimme.stopps;
    await tester.pumpWidget(player(ErklaerBeispiele.achtPlusSieben));
    await tester.pump();
    await tester.pump();
    expect(stimme.stopps, greaterThan(stopps));
    expect(find.textContaining('Schritt 1 von'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Ohne Reduced Motion: „Weiter“ erst nach der Bildbewegung',
      (tester) async {
    await tester.pumpWidget(_app(LumoRechenwegPlayer(
      erklaerung: _platzhalter,
      zeigeBabyLumo: false,
      stimme: _FakeStimme(),
      onAntwort: (_) => LumoMitmachRueckmeldung.weiter,
    )));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    FilledButton knopf() => tester
        .widget<FilledButton>(find.byKey(const ValueKey('rechenweg-weiter')));
    expect(knopf().onPressed, isNull, reason: 'Bewegung läuft noch');
    await tester.pump(LumoRechenwegPlayerState.bewegung);
    await tester.pump();
    expect(knopf().onPressed, isNotNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Text-only: ohne Audiodatei läuft die Erklärung trotzdem',
      (tester) async {
    await tester.pumpWidget(_app(LumoRechenwegPlayer(
      erklaerung: ErklaerBeispiele.achtPlusSieben,
      reduceMotion: true,
      zeigeBabyLumo: false,
      onAntwort: (a) => lumoErklaerAntwortPruefen(a.schritt, a.wert),
    )));
    await tester.pump();
    await tester.pump();
    await _spieleDurch(tester, antwort: _richtig);
    expect(find.text('Fertig'), findsOneWidget);
    expect(
        await LumoErklaerStimmeAssets(const {}).sprich('x/y', 'Text'), isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  group('A\'s Beispiele (ErklaerBeispiele.alle)', () {
    test('es sind die fünf vereinbarten Aufgaben', () {
      expect([for (final e in ErklaerBeispiele.alle) e.aufgabe.text],
          containsAll(['8 + 7', '15 − 7', '4 · 6', '5 · 7', '8 · 9']));
    });
    for (final e in ErklaerBeispiele.alle) {
      for (final reduce in [true, false]) {
        testWidgets(
            '${e.id} (${reduce ? 'Reduced Motion' : 'mit Bewegung'}): '
            'jeder Schritt gesprochen, Fehler → Ermutigung, Ende erreicht',
            (tester) async {
          await tester.binding.setSurfaceSize(const Size(412, 892));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final stimme = _FakeStimme();
          final baby = BabyLumoReactionController();
          addTearDown(baby.dispose);
          final reaktionen = <BabyLumoReaction>[];
          baby.addListener(() => reaktionen.add(baby.value));
          var falschGegeben = <String>{};
          await tester.pumpWidget(MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: LumoRechenwegPlayer(
                  erklaerung: e,
                  reduceMotion: reduce,
                  babyLumo: baby,
                  stimme: stimme,
                  onAntwort: (a) =>
                      lumoErklaerAntwortPruefen(a.schritt, a.wert),
                ),
              ),
            ),
          ));
          await tester.pump();
          await tester.pump();
          // Erst eine falsche, dann die richtige Antwort je Frage.
          await _spieleDurch(tester,
              takt: reduce
                  ? Duration.zero
                  : LumoRechenwegPlayerState.bewegung +
                      const Duration(milliseconds: 50), antwort: (s) {
            if (falschGegeben.add(s.id)) return _richtig(s) + 1;
            return _richtig(s);
          });
          for (final s in e.geordnet) {
            expect(stimme.texte, contains(s.sprechtext));
            expect(stimme.schluessel, contains('${e.id}/${s.id}'));
          }
          final fragen = e.geordnet.where(lumoSchrittFragt).length;
          expect(fragen, greaterThan(0));
          expect(
              reaktionen.where((r) => r == BabyLumoReaction.encourage).length,
              greaterThanOrEqualTo(fragen),
              reason: 'jede falsche Antwort ermutigt');
          expect(reaktionen, contains(BabyLumoReaction.cheer));
          await tester.pump(const Duration(seconds: 2));
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  });

  group('Bestehende Nachhilfe-Pläne über Erklaerung.ausPlan', () {
    const tutor = LumoNachhilfe();
    final aufgaben = [
      NachhilfeAufgabe.addition(8, 7)!,
      NachhilfeAufgabe.subtraktion(15, 7)!,
      NachhilfeAufgabe.mal(4, 6)!,
      NachhilfeAufgabe.mal(5, 7)!,
      NachhilfeAufgabe.mal(8, 9)!,
    ];
    for (final aufgabe in aufgaben) {
      testWidgets('${aufgabe.text}: alle Wege, Stufen vorzeigen/teilschritt',
          (tester) async {
        await tester.binding.setSurfaceSize(const Size(412, 892));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        for (final weg in tutor.wegeFuer(aufgabe)) {
          for (final stufe in [
            NachhilfeStufe.vorzeigen,
            NachhilfeStufe.teilschritt
          ]) {
            final plan = tutor.plan(aufgabe, weg, stufe);
            final e = Erklaerung.ausPlan(plan);
            final stimme = _FakeStimme();
            await tester.pumpWidget(MaterialApp(
              home: LumoRechenwegVisuellSeite(
                key: ValueKey('${aufgabe.text}-${weg.name}-${stufe.name}'),
                erklaerung: e,
                reduceMotion: true,
                stimme: stimme,
              ),
            ));
            await tester.pump();
            await tester.pump();
            await _spieleDurch(tester, antwort: _richtig);
            for (final s in plan.schritte) {
              expect(stimme.texte, contains(s.text));
            }
            await tester.pumpWidget(const SizedBox());
          }
        }
      });
    }
  });

  test('Szene: Bilder aus A\'s Modell landen im passenden Material', () {
    var s = LumoErklaerSzene.start
        .weiter(const PlaettchenLegen(liegen: 0, dazu: 8));
    expect(s.material, LumoErklaerMaterial.plaettchen);
    s = s.weiter(const Hervorheben(ziel: 'luecke', wert: 2));
    expect(s.material, LumoErklaerMaterial.plaettchen);
    expect(s.hervor?.ziel, 'luecke');
    s = s.weiter(const Zerlegen(ganz: 7, teil1: 2, teil2: 5));
    expect(s.zerlegen?.teil2, 5);
    s = s.weiter(const Huepfen(von: 8, nach: 10));
    s = s.weiter(const Huepfen(von: 10, nach: 15));
    expect(s.material, LumoErklaerMaterial.strahl);
    expect(s.spruenge, [(8, 10), (10, 15)]);
    s = s.weiter(const FeldZeigen(zeilen: 2, spalten: 6));
    s = s.weiter(const Verdoppeln(zeilen: 2, spalten: 6));
    expect(s.material, LumoErklaerMaterial.punkte);
    expect(s.vorher?.wert('zeilen'), 2);
    expect(s.aktion?.wert('zeilen'), 4);
  });

  test('Aufnahmen: jede Datei existiert, jeder Beispiel-Schritt hat eine', () {
    for (final pfad in lumoErklaerBeispielAufnahmen.values) {
      expect(File('assets/$pfad').existsSync(), isTrue, reason: pfad);
    }
    final aufnahmePfade = lumoErklaerBeispielAufnahmen.values.toSet();
    final dateien = Directory('assets/audio/voice/erklaer')
        .listSync()
        .whereType<File>()
        .where((datei) => datei.path.endsWith('.m4a'))
        .map((datei) => datei.path.replaceFirst('assets/', ''))
        .toSet();
    expect(lumoErklaerBeispielAufnahmen.length, 55);
    expect(aufnahmePfade.length, 55);
    expect(dateien, aufnahmePfade);
    for (final e in ErklaerBeispiele.alle) {
      for (final s in e.geordnet) {
        expect(lumoErklaerBeispielAufnahmen, contains('${e.id}/${s.id}'));
      }
    }
    final herkunft =
        File('docs/handover/LUMO-B-RECHNEN-VISUELL-AUDIO-HERKUNFT-20261201.md')
            .readAsStringSync();
    for (final pfad in lumoErklaerBeispielAufnahmen.values) {
      expect(herkunft, contains(pfad.split('/').last));
    }
    expect(LumoErklaerStimmeAssets.beispiele().hatAufnahme('x/y'), isFalse);
    expect(lumoErklaerAufnahmeTexte.keys.toSet(),
        lumoErklaerBeispielAufnahmen.keys.toSet());
  });

  test('Unpassender Aufnahmetext darf niemals abgespielt werden', () async {
    final voice = LumoErklaerStimmeAssets.beispiele();
    final key = lumoErklaerBeispielAufnahmen.keys.first;
    expect(await voice.sprich(key, 'Nicht der aufgenommene Satz'), isFalse);
    await voice.dispose();
    expect(await voice.sprich(key, lumoErklaerAufnahmeTexte[key]!), isFalse);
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

    testWidgets('Zugeschaltet: Knopf öffnet denselben Plan, Rückkehr möglich',
        (tester) async {
      await zeige(tester, visuell: true);
      await _tippe(tester, const ValueKey('nachhilfe-rechenweg-visuell'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(LumoRechenwegPlayer), findsOneWidget);
      final nav =
          Navigator.of(tester.element(find.byType(LumoRechenwegPlayer)));
      nav.pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LumoRechenwegPlayer), findsNothing);
      expect(find.byKey(const ValueKey('nachhilfe-text')), findsOneWidget);
    });

    testWidgets('8 + 7: Zwillingsaufgabe, gezielte Hilfe und Rückkehr',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 892));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const captureBoundary = ValueKey('baby-lumo-tutor-capture');
      final captureDir = Platform.environment['LUMO_TUTOR_CAPTURE_DIR'];
      if (captureDir != null) await loadLumoCaptureFonts();
      await tester.pumpWidget(RepaintBoundary(
        key: captureBoundary,
        child: MaterialApp(
          theme: LumoAppTheme.light(),
          home: LumoNachhilfeScreen(
            aufgabe: NachhilfeAufgabe.addition(9, 8)!,
            startWeg: NachhilfeWeg.zerlegen,
            startStufe: NachhilfeStufe.vorzeigen,
            reduceMotion: true,
            rechenwegVisuell: true,
            onSpeak: (_) async {},
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 50));

      await _tippe(tester, const ValueKey('nachhilfe-rechenweg-visuell'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(LumoRechenwegPlayer), findsOneWidget);
      expect(
        tester.widget<LumoRechenwegVisuellSeite>(
          find.byType(LumoRechenwegVisuellSeite),
        ).stimme,
        isA<LumoErklaerStimmeOriginal>(),
        reason: 'Keine alten Sprecheraufnahmen statt der Originalstimme.',
      );
      expect(
        tester
            .widget<LumoRechenwegVisuellSeite>(
                find.byType(LumoRechenwegVisuellSeite))
            .erklaerung
            .aufgabe
            .text,
        '8 + 7',
      );
      expect(find.text('8 + 7 – Schritt für Schritt'), findsOneWidget);
      expect(find.text('Im Zehnerfeld liegen 8 Plättchen.'), findsOneWidget);
      expect(find.text('Lumo zeigt auf den Schritt'), findsOneWidget);
      expect(find.byKey(const ValueKey('rechenweg-baby-lumo')), findsOneWidget);

      await _tippe(tester, const ValueKey('rechenweg-weiter'));
      expect(find.text('Wie viele fehlen noch bis 10?'), findsOneWidget);
      expect(find.text('Lumo hört dir zu'), findsOneWidget);
      await _eintippen(tester, 3);
      await tester.pump();
      expect(find.text('Zähl die leeren Felder.'), findsOneWidget);
      expect(find.text('Wir probieren es gemeinsam'), findsOneWidget);
      expect(find.byKey(const ValueKey('nachhilfe-ziffer-2')), findsOneWidget);

      if (captureDir != null) {
        final screenshot = File('$captureDir/baby-lumo-tutor-feedback.png');
        await captureLumoBoundary(
          tester,
          captureBoundary,
          screenshot.path,
          pixelRatio: 1.5,
        );
        expect(screenshot.existsSync(), isTrue);
        expect(await screenshot.length(), greaterThan(0));
      }

      await tester.pump(const Duration(milliseconds: 1900));
      expect(find.text('Lumo hört dir zu'), findsOneWidget);

      await _eintippen(tester, 2);
      await tester.pump();
      expect(find.text('Die 7 sind 2 und wie viele noch?'), findsOneWidget);
      expect(find.text('Richtig – der Schritt stimmt!'), findsOneWidget);
      await _eintippen(tester, 5);
      await tester.pump();
      expect(
          find.text('8 und 2 sind 10. Der Zehner ist voll!'), findsOneWidget);

      final nav =
          Navigator.of(tester.element(find.byType(LumoRechenwegPlayer)));
      nav.pop();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LumoRechenwegPlayer), findsNothing);
      expect(find.byKey(const ValueKey('nachhilfe-text')), findsOneWidget);
    });
  });
}
