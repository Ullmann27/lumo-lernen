// onRevealed: optionaler Rückruf „Aufgabe fertig eingeblendet“ für
// LumoTaskReveal und LumoEquationReveal (Schnittstelle für Baby-LUMO, #583).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/widgets/design/lumo_motion.dart';
import 'package:lumo_lernen/widgets/design/lumo_task_motion.dart';

const _style = TextStyle(fontSize: 42, color: Colors.white);

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Scaffold(body: Center(child: child)),
      ),
    );

Widget _task(Object key, {VoidCallback? onRevealed, bool reduced = false}) =>
    LumoTaskReveal(
      revealKey: key,
      reduced: reduced,
      delay: LumoTaskMotion.materialDelay,
      onRevealed: onRevealed,
      child: const SizedBox(width: 80, height: 40, child: Text('Material')),
    );

Widget _equation(String text,
        {String? solution, VoidCallback? onRevealed, bool reduced = false}) =>
    LumoEquationReveal(
      text: text,
      style: _style,
      solution: solution,
      reduced: reduced,
      onRevealed: onRevealed,
    );

void main() {
  setUp(() => LumoMotion.appReduced = false);

  group('LumoTaskReveal.onRevealed', () {
    testWidgets('genau einmal, erst nach Ende der Bewegung', (tester) async {
      var calls = 0;
      await tester.pumpWidget(_host(_task(1, onRevealed: () => calls++)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(calls, 0, reason: 'noch in Bewegung');
      await tester.pumpAndSettle();
      expect(calls, 1);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpWidget(_host(_task(1, onRevealed: () => calls++)));
      await tester.pumpAndSettle();
      expect(calls, 1, reason: 'Neuaufbau ohne neue Aufgabe meldet nichts');
    });

    testWidgets('neue Aufgabe (revealKey) meldet erneut genau einmal',
        (tester) async {
      var calls = 0;
      await tester.pumpWidget(_host(_task(1, onRevealed: () => calls++)));
      await tester.pumpAndSettle();
      await tester.pumpWidget(_host(_task(2, onRevealed: () => calls++)));
      await tester.pumpAndSettle();
      expect(calls, 2);
    });

    testWidgets('abgebrochene Einblendung meldet nur die neue', (tester) async {
      final seen = <int>[];
      await tester.pumpWidget(_host(_task(1, onRevealed: () => seen.add(1))));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(_host(_task(2, onRevealed: () => seen.add(2))));
      await tester.pumpAndSettle();
      expect(seen, [2]);
    });

    testWidgets('Reduced Motion (System): sofort nach dem ersten Frame',
        (tester) async {
      var calls = 0;
      await tester.pumpWidget(
          _host(_task(1, onRevealed: () => calls++), disableAnimations: true));
      expect(calls, 1, reason: 'Post-Frame-Rückruf des ersten Frames');
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(calls, 1);
    });

    testWidgets('Reduced Motion (Parameter und App-Einstellung)',
        (tester) async {
      var calls = 0;
      await tester.pumpWidget(
          _host(_task(1, reduced: true, onRevealed: () => calls++)));
      expect(calls, 1);
      LumoMotion.appReduced = true;
      await tester.pumpWidget(_host(_task(2, onRevealed: () => calls++)));
      await tester.pump();
      expect(calls, 2);
    });

    testWidgets('Abbau vor Ende: kein Aufruf', (tester) async {
      var calls = 0;
      await tester.pumpWidget(_host(_task(1, onRevealed: () => calls++)));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(_host(const SizedBox()));
      await tester.pump(const Duration(seconds: 1));
      expect(calls, 0);
    });

    testWidgets('ohne Callback: gleiche Bewegung wie bisher', (tester) async {
      Future<List<double>> trace(VoidCallback? cb) async {
        await tester.pumpWidget(_host(_task(UniqueKey(), onRevealed: cb)));
        final values = <double>[];
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 60));
          final fade = find.descendant(
              of: find.byType(LumoTaskReveal),
              matching: find.byType(FadeTransition));
          values.add(fade.evaluate().isEmpty
              ? 1
              : tester.widget<FadeTransition>(fade.first).opacity.value);
        }
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox());
        return values;
      }

      final without = await trace(null);
      final withCallback = await trace(() {});
      expect(withCallback, without);
      expect(without.first, lessThan(1));
      expect(without.last, 1);
    });
  });

  group('LumoEquationReveal.onRevealed', () {
    testWidgets('genau einmal nach dem Aufbau, nicht bei der Lösung',
        (tester) async {
      var calls = 0;
      await tester
          .pumpWidget(_host(_equation('8 + 7 = ?', onRevealed: () => calls++)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(calls, 0);
      await tester.pumpAndSettle();
      expect(calls, 1);
      await tester.pumpWidget(_host(
          _equation('8 + 7 = ?', solution: '15', onRevealed: () => calls++)));
      await tester.pumpAndSettle();
      expect(calls, 1, reason: '„?“ → Lösung ist keine neue Einblendung');
      expect(find.text('8 + 7 = 15'), findsOneWidget);
    });

    testWidgets('neue Rechnung meldet erneut', (tester) async {
      var calls = 0;
      await tester
          .pumpWidget(_host(_equation('8 + 7 = ?', onRevealed: () => calls++)));
      await tester.pumpAndSettle();
      await tester
          .pumpWidget(_host(_equation('9 + 5 = ?', onRevealed: () => calls++)));
      await tester.pumpAndSettle();
      expect(calls, 2);
    });

    testWidgets('Antwort während des Aufbaus: genau einmal', (tester) async {
      var calls = 0;
      await tester
          .pumpWidget(_host(_equation('8 + 7 = ?', onRevealed: () => calls++)));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(_host(
          _equation('8 + 7 = ?', solution: '15', onRevealed: () => calls++)));
      await tester.pumpAndSettle();
      expect(calls, 1);
    });

    testWidgets('Reduced Motion: sofort nach dem ersten Frame', (tester) async {
      var calls = 0;
      await tester.pumpWidget(_host(
          _equation('7 − 3 = ?', onRevealed: () => calls++),
          disableAnimations: true));
      expect(calls, 1);
      await tester.pump(const Duration(seconds: 1));
      expect(calls, 1);
      expect(find.text('7 − 3 = ?'), findsOneWidget);
    });

    testWidgets('ohne Callback: Endzustand unverändert', (tester) async {
      await tester.pumpWidget(_host(_equation('7 − 3 = ?')));
      await tester.pumpAndSettle();
      expect(find.text('7 − 3 = ?'), findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(LumoEquationReveal),
              matching: find.byType(CustomPaint)),
          findsNothing);
    });
  });
}
