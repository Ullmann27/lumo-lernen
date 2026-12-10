import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/features/tests/lumo_tests_screen.dart';
import 'package:lumo_lernen/features/tests/spatial/spatial_cards.dart';
import 'package:lumo_lernen/features/tests/spatial/spatial_generator.dart';
import 'package:lumo_lernen/features/tests/spatial/spatial_model.dart';
import 'package:lumo_lernen/features/tests/spatial/spatial_repository.dart';
import 'package:lumo_lernen/features/tests/spatial/spatial_test_screen.dart';
import 'package:lumo_lernen/widgets/design/lumo_motion.dart';

import '../../iq/iq_test_support.dart';

const _repository = SpatialTestRepository();

/// Ergebnis: Die ersten [solvedAreas] Bereiche ganz gelöst, der Rest nicht.
SpatialTestResult _result({int solvedAreas = 2, int day = 9, String id = 'h'}) {
  final session = SpatialTestSession(grade: 2, seed: 5);
  var i = 0;
  while (!session.finished) {
    final p = session.current;
    final right = i ~/ 3 < solvedAreas;
    session.answer(right ? p.answer : (p.answer + 1) % 4, durationMs: 900);
    i++;
  }
  return session.result(
    id: id,
    studentId: iqTestStudentId,
    finishedAt: DateTime(2026, 12, day, 15),
    durationMs: 11 * 60000,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadIqFonts);
  setUp(() async {
    LumoMotion.appReduced = false;
    await resetIqEnvironment();
  });

  Future<void> useSize(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  Widget host(Widget child) => MaterialApp(
        theme: LumoAppTheme.light(),
        debugShowCheckedModeBanner: false,
        home: child,
      );

  testWidgets('Ganzer Durchlauf: 18 Rätsel, Denkpunkte, keine IQ-Zahl, '
      'keine Sterne', (tester) async {
    await useSize(tester, const Size(412, 915));
    final app = iqTestApp();
    addTearDown(app.dispose);
    final stars = app.state.stars;
    final xp = app.state.xp;
    // Dieselbe Folge wie im Bildschirm, um die Lösungen zu kennen.
    final shadow = SpatialTestSession(grade: 2, seed: 21);
    await tester.pumpWidget(host(SpatialTestScreen(
      appState: app,
      seed: 21,
      now: () => DateTime(2026, 12, 10, 16),
    )));
    await settleIq(tester);
    expect(find.text('Lumo Holo-Denktest'), findsOneWidget);
    expect(find.text('18 Rätsel, etwa 12 Minuten.'), findsOneWidget);
    for (final area in SpatialArea.values) {
      expect(find.text(area.title), findsOneWidget);
    }
    await tester.tap(find.byKey(const ValueKey('holo-test-start')));
    await settleIq(tester);

    var expectedPoints = 0;
    for (var i = 0; i < 18; i++) {
      final puzzle = shadow.current;
      expect(find.text('Rätsel ${i + 1} von 18'), findsOneWidget);
      if (puzzle.memorize) {
        // Erst einprägen: Die Antworten sind noch nicht zu sehen.
        expect(find.text('Schau dir den Bau gut an.'), findsOneWidget);
        expect(find.byKey(const ValueKey('holo-option-0')), findsNothing);
        await tester.tap(find.byKey(const ValueKey('holo-memory-ready')));
        await settleIq(tester);
        expect(find.text('Der Bau ist verdeckt.'), findsOneWidget);
      }
      expect(find.text(puzzle.prompt), findsOneWidget);
      expect(find.text('Wähle eine Antwort'), findsOneWidget);
      // Ohne Auswahl geht es nicht weiter.
      await tester.tap(find.byKey(const ValueKey('holo-test-next')));
      await tester.pump();
      expect(find.text('Rätsel ${i + 1} von 18'), findsOneWidget);
      // Zwei von drei je Bereich richtig.
      final right = i % 3 != 2;
      final choice = right ? puzzle.answer : (puzzle.answer + 1) % 4;
      final card = find.byKey(ValueKey('holo-option-$choice'));
      await tester.ensureVisible(card);
      await tester.pump();
      for (var o = 0; o < 4; o++) {
        final size = tester.getSize(find.byKey(ValueKey('holo-option-$o')));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      await tester.tap(card);
      await tester.pump();
      for (final word in ['Richtig', 'Falsch', 'Leider', 'Tipp']) {
        expect(find.textContaining(word), findsNothing, reason: word);
      }
      expect(find.text(i == 17 ? 'Test abgeben' : 'Weiter'), findsOneWidget);
      if (right) expectedPoints += puzzle.level;
      shadow.answer(choice, durationMs: 1);
      await tester.tap(find.byKey(const ValueKey('holo-test-next')));
      await settleIq(tester);
      expect(tester.takeException(), isNull);
    }

    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settleIq(tester);
    expect(find.text('Du hast 12 von 18 Rätseln gelöst.'), findsOneWidget);
    expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('holo-result-points')))
            .data,
        '$expectedPoints');
    expect(find.text('Denkpunkte'), findsOneWidget);
    expect(find.text('Das kannst du gut'), findsOneWidget);
    expect(find.textContaining('IQ'), findsNothing);

    final saved =
        await tester.runAsync(() => _repository.loadAll(iqTestStudentId));
    expect(saved!.single.thinkingPoints, expectedPoints);
    expect(saved.single.solved, 12);
    expect(saved.single.finishedAt, DateTime(2026, 12, 10, 16));
    // Getrennte Auswertung: keine Sterne, keine XP.
    expect(app.state.stars, stars);
    expect(app.state.xp, xp);
  });

  testWidgets('Abbrechen speichert nichts', (tester) async {
    await useSize(tester, const Size(412, 915));
    final app = iqTestApp();
    addTearDown(app.dispose);
    await tester.pumpWidget(MaterialApp(
      theme: LumoAppTheme.light(),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                    builder: (_) =>
                        SpatialTestScreen(appState: app, seed: 3))),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await settleIq(tester);
    await tester.tap(find.byKey(const ValueKey('holo-test-start')));
    await settleIq(tester);
    await tester.tap(find.byKey(const ValueKey('holo-test-back')));
    await settleIq(tester);
    expect(find.text('Test wirklich beenden?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('holo-exit-confirm')));
    await settleIq(tester);
    expect(find.text('open'), findsOneWidget);
    final saved =
        await tester.runAsync(() => _repository.loadAll(iqTestStudentId));
    expect(saved, isEmpty);
  });

  testWidgets('Jede Aufgabenart passt auf ein kleines Handy (360×640)',
      (tester) async {
    await useSize(tester, const Size(360, 640));
    for (final area in SpatialArea.values) {
      for (final level in [1, 4, 6]) {
        final puzzle = SpatialPuzzleGenerator(Random(area.index * 10 + level))
            .generate(area, level, 'p-${area.name}-$level');
        await tester.pumpWidget(host(Scaffold(
          backgroundColor: const Color(0xFF03193F),
          body: SafeArea(
            child: SpatialQuestionView(
              key: ValueKey('${area.name}-$level'),
              puzzle: puzzle,
              index: 0,
              total: 18,
              perArea: 3,
              reduceMotion: true,
              haptics: false,
              onSubmit: (_, __) {},
              onBack: () {},
            ),
          ),
        )));
        await settleIq(tester);
        expect(tester.takeException(), isNull,
            reason: '${area.name} Stufe $level');
        if (puzzle.memorize) {
          await tester.tap(find.byKey(const ValueKey('holo-memory-ready')));
          await settleIq(tester);
        }
        expect(find.byKey(const ValueKey('holo-option-3'), skipOffstage: false),
            findsOneWidget);
        expect(tester.takeException(), isNull,
            reason: '${area.name} Stufe $level');
      }
    }
  });

  group('Tests-Seite und Elternbereich', () {
    testWidgets('Tests-Seite: Holo-Denktest ist erreichbar, alte Tests bleiben',
        (tester) async {
      await useSize(tester, const Size(412, 2400));
      final app = iqTestApp();
      addTearDown(app.dispose);
      await tester.pumpWidget(host(Scaffold(
        body: LumoTestsScreen(appState: app, onSection: (_) {}),
      )));
      await settleIq(tester);
      expect(find.text('Lumo Holo-Denktest'), findsOneWidget);
      expect(find.text('Noch kein Holo-Denktest gemacht'), findsOneWidget);
      // Bestehende Tests sind weiter da.
      expect(find.byKey(const ValueKey('iq-test-start')), findsOneWidget);
      expect(find.byKey(const ValueKey('school-tests-open')), findsOneWidget);
      expect(find.byKey(const ValueKey('cognitive-profile-start')),
          findsOneWidget);
      expect(find.text('Lumo Denkprofil · 50'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('holo-test-open')));
      await settleIq(tester);
      expect(find.byKey(const ValueKey('holo-test-start')), findsOneWidget);
    });

    testWidgets('Karte zeigt die letzten echten Denkpunkte', (tester) async {
      await useSize(tester, const Size(412, 2400));
      final result = _result(solvedAreas: 3, day: 7);
      await tester.runAsync(() => _repository.save(result));
      final app = iqTestApp();
      addTearDown(app.dispose);
      await tester.pumpWidget(host(Scaffold(
        body: LumoTestsScreen(appState: app, onSection: (_) {}),
      )));
      await settleIq(tester);
      expect(
          find.text('Zuletzt: ${result.thinkingPoints} Denkpunkte · '
              '7. Dezember 2026'),
          findsOneWidget);
    });

    testWidgets('Eltern: leerer Zustand und Hinweis „kein normierter IQ-Wert“',
        (tester) async {
      await useSize(tester, const Size(412, 1600));
      final app = iqTestApp();
      addTearDown(app.dispose);
      await tester.pumpWidget(host(Scaffold(
        backgroundColor: const Color(0xFF03193F),
        body: SingleChildScrollView(
            child: ParentThinkingProfileCard(appState: app)),
      )));
      await settleIq(tester);
      expect(find.textContaining('Kein normierter IQ-Wert'), findsOneWidget);
      expect(find.text('Noch kein Holo-Denktest gemacht.'), findsOneWidget);
      expect(find.text('Noch kein Knobel-Test gemacht.'), findsOneWidget);
      // Keine Beispielzahlen ohne Test.
      expect(find.byKey(const ValueKey('parent-thinking-holo-points')),
          findsNothing);
    });

    testWidgets('Eltern: Profil je Bereich aus echten Ergebnissen',
        (tester) async {
      await useSize(tester, const Size(412, 2200));
      final older = _result(solvedAreas: 1, day: 3, id: 'a');
      final latest = _result(solvedAreas: 2, day: 9, id: 'b');
      await tester.runAsync(() async {
        await _repository.save(older);
        await _repository.save(latest);
      });
      final app = iqTestApp();
      addTearDown(app.dispose);
      await tester.pumpWidget(host(Scaffold(
        backgroundColor: const Color(0xFF03193F),
        body: SingleChildScrollView(
            child: ParentThinkingProfileCard(appState: app)),
      )));
      await settleIq(tester);
      expect(
          tester
              .widget<Text>(
                  find.byKey(const ValueKey('parent-thinking-holo-points')))
              .data,
          '${latest.thinkingPoints}');
      expect(find.text('Denkpunkte · 9. Dezember 2026'), findsOneWidget);
      expect(find.text('6 von 18 Rätseln gelöst'), findsOneWidget);
      for (final area in SpatialArea.values) {
        expect(find.text(area.title), findsOneWidget);
      }
      expect(find.text('stark'), findsNWidgets(2));
      expect(find.text('üben'), findsNWidgets(4));
      expect(find.text('Frühere Tests: 3.12.26: ${older.thinkingPoints}'),
          findsOneWidget);
      expect(find.text('Noch kein Knobel-Test gemacht.'), findsOneWidget);

      // Anderes Kind: nichts vom ersten Kind bleibt stehen.
      app.update(app.state.copyWith(childName: 'Ben'));
      await settleIq(tester);
      expect(find.byKey(const ValueKey('parent-thinking-holo-points')),
          findsNothing);
      expect(find.text('Noch kein Holo-Denktest gemacht.'), findsOneWidget);
    });
  });
}

