import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/math_task_templates.dart';
import 'package:lumo_lernen/features/learning/learning_content.dart';
import 'package:lumo_lernen/features/learning/widgets/lumo_arithmetic_workshop.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Heinz, 10.12.2026: Plus und Minus bis 100 sollen mit Lumo selbst mit
/// Zehnerstangen und Einerwürfeln gelegt werden: dazulegen und bündeln,
/// wegnehmen und aufbrechen, dann zählen.
void main() {
  group('Aufgaben erkennen', () {
    test('Plus und Minus aus den echten Aufgabenformaten', () {
      expect(ArithmeticWorkshopProblem.parse('34 + 25 = ?'),
          const ArithmeticWorkshopProblem(34, 25, plus: true));
      expect(ArithmeticWorkshopProblem.parse('72 − 38 = ?'),
          const ArithmeticWorkshopProblem(72, 38, plus: false));
      expect(ArithmeticWorkshopProblem.parse('72 - 38 = ?'),
          const ArithmeticWorkshopProblem(72, 38, plus: false));
      expect(ArithmeticWorkshopProblem.parse('8 + 7 = ?', correctAnswer: 15),
          const ArithmeticWorkshopProblem(8, 7, plus: true));
      expect(ArithmeticWorkshopProblem.parse('100 - 45 = ?'),
          const ArithmeticWorkshopProblem(100, 45, plus: false));
    });

    test('alles andere öffnet keine Rechenwerkstatt', () {
      for (final prompt in [
        '3 × 4 = ?',
        '6 · 7 = ?',
        '24 : 6 = ?',
        '12 + 5 + 3 = ?',
        '70 + 45 = ?', // Ergebnis über 100
        '12 - 30 = ?', // negativ
        '3 + 4 = ?', // alles unter 10: dafür gibt es die Bildhilfe
        '34 + 25 = 59', // keine offene Aufgabe
        '345 + 12 = ?',
        'Wie viele Zehner hat 47?',
        '2,5 + 3 = ?',
      ]) {
        expect(ArithmeticWorkshopProblem.parse(prompt), isNull, reason: prompt);
      }
      // Passt die Lösung der Aufgabe nicht zur Rechnung, bleibt es zu.
      expect(ArithmeticWorkshopProblem.parse('34 + 25 = ?', correctAnswer: 60),
          isNull);
    });

    test('jede erzeugte Aufgabe „Plus/Minus bis 100“ der 2. Klasse passt', () {
      var opened = 0;
      for (final unit in ['Plus bis 100', 'Minus bis 100']) {
        for (var seed = 0; seed < 120; seed++) {
          final task =
              MathTaskTemplates.generate(grade: 2, unit: unit, seed: seed);
          if (task.unit != unit) continue; // Wiederholung aus Vorjahren
          final problem = ArithmeticWorkshopProblem.parse(task.prompt,
              correctAnswer: task.answer);
          expect(problem, isNotNull, reason: task.prompt);
          expect('${problem!.result}', task.answer.trim(), reason: task.prompt);
          opened++;
        }
      }
      expect(opened, greaterThan(100));
    });
  });

  group('Legen, bündeln, aufbrechen, zählen', () {
    void lay(ArithmeticWorkshopModel m, int tens, int ones) {
      for (var i = 0; i < tens; i++) {
        m.addRod();
      }
      for (var i = 0; i < ones; i++) {
        m.addCube();
      }
    }

    int countAll(ArithmeticWorkshopModel m) {
      for (var i = 0; i < m.rods.length; i++) {
        m.countRod(i);
      }
      for (var i = 0; i < m.cubes.length; i++) {
        m.countCube(i);
      }
      return m.rods.length * 10 + m.cubes.length;
    }

    test('38 + 25: zehn Einer werden zu einer Stange gebündelt', () {
      final m = ArithmeticWorkshopModel(
          const ArithmeticWorkshopProblem(38, 25, plus: true));
      expect(m.step, ArithmeticWorkshopStep.buildFirst);
      lay(m, 3, 7);
      expect(m.canAdvance, isFalse, reason: 'erst 37 gelegt');
      m.addCube();
      expect(m.firstReady, isTrue);
      m.advance();
      expect(m.step, ArithmeticWorkshopStep.change);
      lay(m, 2, 5);
      expect(m.changeReady, isTrue);
      m.advance();
      expect(m.step, ArithmeticWorkshopStep.regroup);
      expect(m.cubes.length, 13);
      expect(m.canBundle, isTrue);
      m.bundle();
      expect(m.bundles, 1);
      expect(m.step, ArithmeticWorkshopStep.count);
      expect(countAll(m), 63);
      expect(m.step, ArithmeticWorkshopStep.done);
    });

    test('52 − 27: eine Stange wird in zehn Einer aufgebrochen', () {
      final m = ArithmeticWorkshopModel(
          const ArithmeticWorkshopProblem(52, 27, plus: false));
      lay(m, 5, 2);
      m.advance();
      expect(m.step, ArithmeticWorkshopStep.change);
      m.takeRod();
      m.takeRod();
      expect(m.needsOpening, isTrue);
      expect(m.canOpen, isTrue);
      m.open();
      expect(m.openings, 1);
      expect(m.cubes.length, 12);
      for (var i = 0; i < 7; i++) {
        m.takeCube();
      }
      expect(m.changeReady, isTrue);
      m.advance();
      expect(m.step, ArithmeticWorkshopStep.count);
      expect(countAll(m), 25);
      expect(m.step, ArithmeticWorkshopStep.done);
    });

    test('beim Zählen zuerst die Stangen, dann die Einer', () {
      final m = ArithmeticWorkshopModel(
          const ArithmeticWorkshopProblem(21, 3, plus: true));
      lay(m, 2, 1);
      m.advance();
      lay(m, 0, 3);
      m.advance();
      expect(m.step, ArithmeticWorkshopStep.count);
      m.countCube(0);
      expect(m.tappedOnesTooEarly, isTrue);
      expect(m.countedCubes, isEmpty);
      m.countRod(0);
      m.countRod(1);
      expect(m.badgeForRod(1), 20);
      m.countCube(0);
      expect(m.badgeForCube(0), 21);
      m.recount();
      expect(m.countedRods, isEmpty);
      expect(m.step, ArithmeticWorkshopStep.count);
    });

    test('45 − 45: nichts bleibt liegen, das Zählen ist sofort fertig', () {
      final m = ArithmeticWorkshopModel(
          const ArithmeticWorkshopProblem(45, 45, plus: false));
      lay(m, 4, 5);
      m.advance();
      for (var i = 0; i < 4; i++) {
        m.takeRod();
      }
      for (var i = 0; i < 5; i++) {
        m.takeCube();
      }
      m.advance();
      expect(m.step, ArithmeticWorkshopStep.done);
    });

    test('Lumo verrät das Ergebnis in keinem Schritt', () {
      final m = ArithmeticWorkshopModel(
          const ArithmeticWorkshopProblem(38, 25, plus: true));
      final said = <String>[m.instruction];
      m.addListener(() => said.add(m.instruction));
      lay(m, 3, 8);
      m.advance();
      lay(m, 2, 5);
      m.advance();
      m.bundle();
      for (var i = 0; i < m.rods.length; i++) {
        m.countRod(i);
      }
      for (var i = 0; i < m.cubes.length - 1; i++) {
        m.countCube(i);
      }
      for (final text in said) {
        expect(text.contains('63'), isFalse, reason: text);
      }
    });

    test('Lumo nennt keine null Stangen oder null Würfel', () {
      // Echter Fund in der App: „Lege 0 Zehnerstangen und 8 Einerwürfel“.
      final plus = ArithmeticWorkshopModel(
          const ArithmeticWorkshopProblem(49, 8, plus: true));
      expect(
          plus.instruction,
          'Lege zuerst 49: 4 Zehnerstangen und '
          '9 Einerwürfel.');
      lay(plus, 4, 9);
      plus.advance();
      expect(plus.instruction,
          'Jetzt kommen 8 dazu. Lege 8 Einerwürfel in Gold dazu.');

      final minus = ArithmeticWorkshopModel(
          const ArithmeticWorkshopProblem(70, 30, plus: false));
      expect(minus.instruction, 'Lege zuerst 70: 7 Zehnerstangen.');
      lay(minus, 7, 0);
      minus.advance();
      expect(minus.instruction, 'Nimm 30 weg: 3 Zehnerstangen.');

      for (final m in [plus, minus]) {
        for (final text in m.allInstructions) {
          expect(text, isNot(contains(' 0 ')), reason: text);
          expect(text, isNot(contains('oben')), reason: text);
        }
      }
    });
  });

  group('Werkstatt mit Knöpfen bedienen', () {
    Future<void> tap(WidgetTester tester, String key, {int times = 1}) async {
      for (var i = 0; i < times; i++) {
        final target = find.byKey(ValueKey(key));
        await tester.ensureVisible(target);
        await tester.pump();
        await tester.tap(target);
        await tester.pump(const Duration(milliseconds: 400));
      }
    }

    for (final narrow in [false, true]) {
      testWidgets(
          '38 + 25 von Anfang bis Ende${narrow ? ' (schmal, große Schrift)' : ''}',
          (tester) async {
        final size = narrow ? const Size(320, 900) : const Size(412, 915);
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final spoken = <String>[];
        var closed = false;
        await tester.pumpWidget(MediaQuery(
          data: MediaQueryData(
              size: size, textScaler: TextScaler.linear(narrow ? 1.6 : 1.0)),
          child: MaterialApp(
            theme: LumoAppTheme.light(),
            home: Scaffold(
              backgroundColor: const Color(0xFF061B40),
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: LumoArithmeticWorkshop(
                  problem: const ArithmeticWorkshopProblem(38, 25, plus: true),
                  onSpeak: spoken.add,
                  onClose: () => closed = true,
                ),
              ),
            ),
          ),
        ));
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byKey(const ValueKey('arith-task-label')), findsOneWidget);
        expect(spoken, isNotEmpty, reason: 'Lumo begrüßt mit dem ersten Satz');

        await tap(tester, 'arith-add-rod', times: 3);
        await tap(tester, 'arith-add-cube', times: 8);
        await tap(tester, 'arith-next');
        await tap(tester, 'arith-add-rod', times: 2);
        await tap(tester, 'arith-add-cube', times: 5);
        await tap(tester, 'arith-next');
        await tap(tester, 'arith-bundle');
        for (var i = 0; i < 6; i++) {
          await tap(tester, 'arith-rod-$i');
        }
        // Gezählte Würfel bleiben an ihrem Platz: Die übrigen dürfen nicht
        // unter dem Finger wegrutschen (im echten App-Lauf gesehen).
        final last = find.byKey(const ValueKey('arith-cube-2'));
        await tester.ensureVisible(last);
        await tester.pump();
        final before = tester.getCenter(last);
        for (var i = 0; i < 3; i++) {
          if (i < 2) {
            expect(tester.getCenter(last), before, reason: 'nach Würfel $i');
          }
          await tap(tester, 'arith-cube-$i');
        }
        expect(find.byKey(const ValueKey('arith-done')), findsOneWidget);
        expect(spoken.last, contains('Antworte jetzt mit deinem Ergebnis'));
        expect(spoken.any((t) => t.contains('63')), isFalse);
        await tap(tester, 'arith-close');
        expect(closed, isTrue);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      });
    }

    // Im echten App-Lauf (65 + 20) wuchs das Zehnerfeld mit jeder neuen
    // Stangenreihe; die Knöpfe rutschten unter dem Finger weg.
    for (final (a, b, plus, knob) in [
      (65, 20, true, 'arith-add-rod'),
      (38, 25, true, 'arith-add-cube'),
      (52, 27, false, 'arith-take-cube'),
    ]) {
      testWidgets(
          '$a ${plus ? '+' : '−'} $b: Knöpfe bleiben beim Legen an ihrem Platz',
          (tester) async {
        const size = Size(412, 915);
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(MaterialApp(
          theme: LumoAppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: LumoArithmeticWorkshop(
                  problem: ArithmeticWorkshopProblem(a, b, plus: plus)),
            ),
          ),
        ));
        await tester.pump(const Duration(milliseconds: 600));
        final box = find.byKey(const ValueKey('lumo-arithmetic-workshop'));
        Offset where(String key) =>
            tester.getCenter(find.byKey(ValueKey(key))) -
            tester.getTopLeft(box);
        // Innerhalb eines Schritts tippt das Kind mehrmals hintereinander;
        // dabei darf der Knopf nicht wandern. Ein neuer Schritt darf die
        // Leiste neu ordnen.
        var positions = <Offset>[];
        void record() {
          if (find.byKey(ValueKey(knob)).evaluate().isNotEmpty) {
            positions.add(where(knob));
          }
        }

        Future<void> lay(String key, int times) async {
          for (var i = 0; i < times; i++) {
            await tap(tester, key);
            record();
          }
        }

        void stepDone(String step) {
          // Unter einem Pixel ist Rundung, kein Wandern.
          for (final at in positions) {
            expect((at - positions.first).distance, lessThan(1),
                reason: '„$knob“ wanderte beim $step: $positions');
          }
          positions = <Offset>[];
        }

        record();
        await lay('arith-add-rod', a ~/ 10);
        await lay('arith-add-cube', a % 10);
        stepDone('Legen der ersten Zahl');
        await tap(tester, 'arith-next');
        record();
        if (plus) {
          await lay('arith-add-rod', b ~/ 10);
          await lay('arith-add-cube', b % 10);
        } else {
          await lay('arith-take-rod', b ~/ 10);
          await tap(tester, 'arith-open');
          record();
          await lay('arith-take-cube', b % 10);
        }
        stepDone(plus ? 'Dazulegen' : 'Wegnehmen');
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 1));
      });
    }

    testWidgets('52 − 27: erst entbündeln, dann richtig zählen und schließen',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var closed = false;
      await tester.pumpWidget(MaterialApp(
        theme: LumoAppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: LumoArithmeticWorkshop(
              problem: const ArithmeticWorkshopProblem(52, 27, plus: false),
              onClose: () => closed = true,
            ),
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 450));
      await tap(tester, 'arith-add-rod', times: 5);
      await tap(tester, 'arith-add-cube', times: 2);
      await tap(tester, 'arith-next');
      await tap(tester, 'arith-take-rod', times: 2);
      await tap(tester, 'arith-take-cube', times: 2);
      expect(find.text('Zehner aufbrechen'), findsOneWidget);
      await tap(tester, 'arith-open');
      expect(find.byKey(const ValueKey('arith-cube-9')), findsOneWidget);
      await tap(tester, 'arith-take-cube', times: 5);
      await tap(tester, 'arith-next');
      for (var i = 0; i < 2; i++) {
        await tap(tester, 'arith-rod-$i');
      }
      for (var i = 0; i < 5; i++) {
        await tap(tester, 'arith-cube-$i');
      }
      expect(find.byKey(const ValueKey('arith-done')), findsOneWidget);
      await tap(tester, 'arith-done');
      expect(closed, isTrue);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
  });

  group('in der Lernseite', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    Future<LumoAppState> open(WidgetTester tester, String unit) async {
      SharedPreferences.setMockInitialValues({});
      LumoVoice.instance.isEnabled = false;
      addTearDown(() => LumoVoice.instance.isEnabled = true);
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final app = LumoAppState();
      addTearDown(app.dispose);
      await tester.runAsync(() async {
        await app.school.setActiveStudent('arithmetic-workshop');
        await app.loadLearningProfile();
      });
      app.updateSettings(const AppSettings(
          voiceEnabled: false,
          autoReadEnabled: false,
          soundEnabled: false,
          reduceAnimations: true));
      app.update(
          app.state.copyWith(grade: 2, subject: 'Mathematik', unit: unit));
      await tester.pumpWidget(MaterialApp(
          theme: LumoAppTheme.light(),
          home: Scaffold(body: LearningContent(appState: app))));
      await tester.pump();
      return app;
    }

    Future<void> settle(WidgetTester tester) async {
      for (var frame = 0; frame < 30; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      }
    }

    const entry = ValueKey('arithmetic-workshop-open');

    testWidgets('Plus bis 100: Karte sichtbar, ein Tipp öffnet die Werkstatt',
        (tester) async {
      final app = await open(tester, 'Plus bis 100');
      await settle(tester);
      final stars = app.state.stars;
      final xp = app.state.xp;
      expect(find.byKey(entry), findsOneWidget);
      expect(find.text('Mit Stangen und Würfeln rechnen'), findsOneWidget);
      final size = tester.getSize(find.byKey(entry));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(find.byType(LumoArithmeticWorkshop), findsNothing);

      await tester.ensureVisible(find.byKey(entry));
      await tester.pump();
      await tester.tap(find.byKey(entry));
      await settle(tester);
      final workshop = find.byType(LumoArithmeticWorkshop);
      expect(workshop, findsOneWidget);
      expect(find.byKey(entry), findsNothing);
      final original = tester.widget<LumoArithmeticWorkshop>(workshop);
      expect(original.problem.plus, isTrue);

      final addRod = find.byKey(const ValueKey('arith-add-rod'));
      await tester.ensureVisible(addRod);
      await tester.pump();
      await tester.tap(addRod);
      await tester.pump();
      expect(find.byKey(const ValueKey('arith-rod-0')), findsOneWidget);

      final close = find.byKey(const ValueKey('arith-close'));
      await tester.ensureVisible(close);
      await tester.pump();
      await tester.tap(close);
      await settle(tester);
      expect(workshop, findsNothing);
      await tester.ensureVisible(find.byKey(entry));
      await tester.pump();
      await tester.tap(find.byKey(entry));
      await settle(tester);
      final reopened = tester.widget<LumoArithmeticWorkshop>(workshop);
      expect(reopened.key, original.key);
      expect(reopened.problem.label, original.problem.label);

      // Die Werkstatt selbst vergibt keine Sterne und keine XP.
      expect(app.state.stars, stars);
      expect(app.state.xp, xp);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('Minus bis 100 bietet die Werkstatt ebenfalls an',
        (tester) async {
      await open(tester, 'Minus bis 100');
      await settle(tester);
      expect(find.byKey(entry), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets('Zehner und Einer behält die eigene Zehner-Werkstatt',
        (tester) async {
      await open(tester, 'Zehner und Einer');
      await settle(tester);
      expect(find.byKey(entry), findsNothing);
      expect(find.byKey(const ValueKey('place-value-workshop-open')),
          findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
