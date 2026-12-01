// Lernaufgaben erscheinen nicht mehr abrupt: Rechnung setzt sich Baustein
// für Baustein zusammen, Material und Antworten gleiten gestaffelt herein,
// das „?“ verwandelt sich nach der richtigen Antwort in die Lösung.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/reward_wallet_repository.dart';
import 'package:lumo_lernen/features/learning_modules/minus_bis_10/minus_bis_10_screen.dart';
import 'package:lumo_lernen/widgets/design/lumo_answer_crystal.dart';
import 'package:lumo_lernen/widgets/design/lumo_motion.dart';
import 'package:lumo_lernen/widgets/design/lumo_task_motion.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/native_storage_fixture.dart';

const _style = TextStyle(fontSize: 42, color: Colors.white);

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Scaffold(body: Center(child: child)),
      ),
    );

Finder _flight() => find.descendant(
    of: find.byType(LumoEquationReveal), matching: find.byType(CustomPaint));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => LumoMotion.appReduced = false);

  group('LumoEquationToken.split', () {
    test('zerlegt Rechnung in Zahlen, Zeichen und Platzhalter', () {
      final tokens = LumoEquationToken.split('7 − 3 = ?');
      expect(tokens.map((t) => t.text), ['7', '−', '3', '=', '?']);
      expect(tokens.map((t) => t.part), [
        LumoEquationPart.value,
        LumoEquationPart.operator,
        LumoEquationPart.value,
        LumoEquationPart.operator,
        LumoEquationPart.unknown,
      ]);
      expect(tokens[2].start, 4);
      expect(tokens[2].end, 5);
    });

    test('ersetzt nur den Platzhalter durch die Lösung', () {
      expect(LumoEquationReveal.shownText('7 − 3 = ?', '4'), '7 − 3 = 4');
      expect(LumoEquationReveal.shownText('? + 3 = 7', '4'), '4 + 3 = 7');
      expect(LumoEquationReveal.shownText('7 − 3 = ?', null), '7 − 3 = ?');
    });
  });

  group('LumoEquationReveal', () {
    testWidgets('baut die Rechnung auf und endet im unveränderten Text',
        (tester) async {
      await tester.pumpWidget(
          _host(const LumoEquationReveal(text: '7 − 3 = ?', style: _style)));
      final settledSize = tester.getSize(find.byType(LumoEquationReveal));

      await tester.pump(const Duration(milliseconds: 120));
      // Während des Aufbaus fliegen die Bausteine (eigene Malschicht) …
      expect(_flight(), findsOneWidget);
      // … der Originaltext bleibt für Semantik und Layout vorhanden …
      expect(find.text('7 − 3 = ?'), findsOneWidget);
      // … und die Größe springt nicht (kein Layout-Ruckeln).
      expect(tester.getSize(find.byType(LumoEquationReveal)), settledSize);

      await tester.pump(const Duration(milliseconds: 400));
      expect(_flight(), findsOneWidget);

      await tester.pumpAndSettle();
      expect(_flight(), findsNothing);
      final text = tester.widget<Text>(find.text('7 − 3 = ?'));
      expect(text.style, _style);
      expect(tester.getSize(find.byType(LumoEquationReveal)), settledSize);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Semantik bleibt während der Bewegung lesbar', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
          _host(const LumoEquationReveal(text: '5 × 4 = ?', style: _style)));
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.bySemanticsLabel('5 × 4 = ?'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('5 × 4 = ?'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('reduzierte Bewegung zeigt sofort den ruhigen Text',
        (tester) async {
      await tester.pumpWidget(_host(const LumoEquationReveal(
          text: '7 − 3 = ?', style: _style, reduced: true)));
      expect(_flight(), findsNothing);
      expect(find.text('7 − 3 = ?'), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('System „Animationen entfernen“ wird respektiert',
        (tester) async {
      await tester.pumpWidget(_host(
          const LumoEquationReveal(text: '7 − 3 = ?', style: _style),
          disableAnimations: true));
      expect(_flight(), findsNothing);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('neue Aufgabe startet den Aufbau neu', (tester) async {
      await tester.pumpWidget(
          _host(const LumoEquationReveal(text: '7 − 3 = ?', style: _style)));
      await tester.pumpAndSettle();
      await tester.pumpWidget(
          _host(const LumoEquationReveal(text: '9 − 5 = ?', style: _style)));
      await tester.pump(const Duration(milliseconds: 50));
      expect(_flight(), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('9 − 5 = ?'), findsOneWidget);
    });

    testWidgets('richtige Antwort verwandelt das „?“ in die Lösung',
        (tester) async {
      await tester.pumpWidget(
          _host(const LumoEquationReveal(text: '7 − 3 = ?', style: _style)));
      await tester.pumpAndSettle();
      await tester.pumpWidget(_host(const LumoEquationReveal(
          text: '7 − 3 = ?', style: _style, solution: '4')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(_flight(), findsOneWidget);
      await tester.pumpAndSettle();
      expect(_flight(), findsNothing);
      expect(find.text('7 − 3 = 4'), findsOneWidget);
    });
  });

  group('LumoTaskReveal', () {
    testWidgets('gleitet gestaffelt herein und blockiert keine Eingabe',
        (tester) async {
      var taps = 0;
      await tester.pumpWidget(_host(LumoTaskReveal(
        revealKey: 1,
        delay: const Duration(milliseconds: 200),
        child: ElevatedButton(
            onPressed: () => taps++, child: const Text('Antwort')),
      )));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
          find.descendant(
              of: find.byType(LumoTaskReveal),
              matching: find.byType(FadeTransition)),
          findsWidgets);
      // Tippen geht auch, während die Antwort noch hereingleitet.
      await tester.tap(find.text('Antwort'), warnIfMissed: false);
      expect(taps, 1);
      await tester.pumpAndSettle();
      expect(find.text('Antwort'), findsOneWidget);
      await tester.tap(find.text('Antwort'));
      expect(taps, 2);
    });

    testWidgets('Zeitwerte liegen im Zielkorridor des Masterauftrags',
        (tester) async {
      // 6.3: Lernobjekte 200–350 ms, Staffelung 30–60 ms.
      expect(LumoTaskMotion.item.inMilliseconds, inInclusiveRange(200, 350));
      expect(LumoTaskMotion.answerStagger.inMilliseconds,
          inInclusiveRange(30, 60));
    });

    testWidgets('Antworten erscheinen nacheinander', (tester) async {
      expect(LumoTaskMotion.answerDelay(0) < LumoTaskMotion.answerDelay(1),
          isTrue);
      expect(
          LumoTaskMotion.materialDelay < LumoTaskMotion.answerDelay(0), isTrue);
      // Die ganze Aufgabe steht nach spätestens 0,8 s (Kind wartet nicht).
      expect(
          LumoTaskMotion.answerDelay(3) + LumoTaskMotion.item <=
              const Duration(milliseconds: 800),
          isTrue);
    });
  });

  testWidgets('Minus bis 10: Aufgabe baut sich auf, Lösung erscheint',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final previousVoice = LumoVoice.instance.isEnabled;
    LumoVoice.instance.isEnabled = false;
    addTearDown(() => LumoVoice.instance.isEnabled = previousVoice);
    await tester.binding.setSurfaceSize(const Size(480, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final app = await nativeStorageFixture(
        tester, () => LumoAppState(walletRepository: RewardWalletRepository()));
    await tester.runAsync(() async {
      await app.hydrateFromWallet();
      await app.loadLearningProfile();
    });
    app.state.settings = app.state.settings
        .copyWith(voiceEnabled: false, autoReadEnabled: false);

    await tester.pumpWidget(MaterialApp(home: MinusBis10Screen(appState: app)));
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.byType(LumoEquationReveal), findsOneWidget);
    expect(_flight(), findsOneWidget);
    expect(
        find.ancestor(
            of: find.byType(LumoAnswerCrystal),
            matching: find.byType(LumoTaskReveal)),
        findsNWidgets(4));

    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    final reveal =
        tester.widget<LumoEquationReveal>(find.byType(LumoEquationReveal));
    final match = RegExp(r'^(\d+) − (\d+) = \?$').firstMatch(reveal.text)!;
    final correct = int.parse(match[1]!) - int.parse(match[2]!);
    expect(find.text(reveal.text), findsOneWidget);

    final target = find.descendant(
        of: find.byType(LumoAnswerCrystal), matching: find.text('$correct'));
    await tester.ensureVisible(target.first);
    await tester.pump();
    await tester.tap(target.first);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    final solved =
        tester.widget<LumoEquationReveal>(find.byType(LumoEquationReveal));
    expect(solved.solution, '$correct');
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    expect(find.text('${match[1]} − ${match[2]} = $correct'), findsOneWidget);

    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
    await tester.pumpWidget(const SizedBox());
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    app.dispose();
    expect(tester.takeException(), isNull);
  });
}
