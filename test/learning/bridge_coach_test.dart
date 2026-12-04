import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/bridge_rehearsal.dart';
import 'package:lumo_lernen/features/learning/widgets/bridge_coach.dart';

void main() {
  test(
    'All supported crossings preserve quantity and use a different example',
    () {
      var count = 0;
      for (final minus in [true, false]) {
        for (int a = 1; a <= 100; a++) {
          for (int b = 1; b <= 9; b++) {
            final value = minus ? a - b : a + b;
            final t = BridgeRehearsal.read(
              '$a ${minus ? "-" : "+"} $b',
              '$value',
            );
            final crosses = a % 10 != 0 &&
                value >= 0 &&
                value <= 100 &&
                (minus ? a % 10 < b : a % 10 + b > 10);
            expect(t != null, crosses, reason: '$a $b $minus');
            if (t == null) continue;
            count++;
            expect(t.first + t.rest, b);
            expect(t.ten % 10, 0);
            expect(t.example.result, isNot(value));
            expect(t.example.ten, t.ten);
            expect(t.example.minus, minus);
            expect(
              BridgeRehearsal.read(t.example.expression, '${t.example.result}'),
              isNotNull,
            );
          }
        }
      }
      expect(count, 648);
      expect(BridgeRehearsal.read('8 + 5', '14'), isNull);
      expect(BridgeRehearsal.read('8 × 5', '40'), isNull);
      expect(BridgeRehearsal.read('8 + ? = 13', '5'), isNull);
    },
  );
  for (final minus in [false, true]) {
    testWidgets(
      'Show, diagnose, retry and return without grading, minus=$minus',
      (tester) async {
        final task = BridgeRehearsal.read(
          minus ? '13 − 5' : '8 + 5',
          minus ? '8' : '13',
        )!;
        final spoken = <String>[];
        bool closed = false;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 320,
                height: 460,
                child: BridgeCoach(
                  task: task,
                  normal: const Text('Tafel'),
                  actor: (_, text, success) => const SizedBox.shrink(),
                  say: (text, slow) async => spoken.add(text),
                  stop: () {},
                  close: () {
                    closed = true;
                  },
                  quiet: minus,
                ),
              ),
            ),
          ),
        );
        Future<void> tap(String label) async {
          final target = find.widgetWithText(FilledButton, label);
          await tester.ensureVisible(target);
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        await tap('LUMO, zeig es mir vor');
        expect(spoken.last, contains('ähnliche'));
        await tap('Weiter zeigen');
        await tap('Weiter zeigen');
        expect(spoken.last, contains('ist ${task.example.result}'));
        await tap('Jetzt bin ich dran');
        await tap('5');
        expect(spoken.last, contains('Zwischenstopp'));
        await tap('5');
        expect(spoken.last, contains('Zähl mit mir'));
        await tap('${task.first}');
        await tap('5');
        expect(spoken.last, contains('ganze Menge'));
        await tap('${task.rest}');
        expect(closed, isFalse);
        expect(spoken.last, contains('Trag dein Ergebnis'));
        await tap('Ergebnis selbst eintragen');
        expect(closed, isTrue);
      },
    );
  }

  testWidgets(
      'Automatic example waits for speech, stops before practice and cancels on pause',
      (tester) async {
    final said = <String>[];
    final gate = Completer<void>();
    final second = Completer<void>();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: BridgeCoach(
      task: BridgeRehearsal.read('8 + 5', '13')!,
      normal: const SizedBox(),
      actor: (_, text, success) => const SizedBox(),
      quiet: false,
      say: (text, slow) async {
        said.add(text);
        if (said.length == 2) await gate.future;
        if (said.length == 3) await second.future;
      },
      stop: () {},
      close: () {},
    ))));
    Future<void> tap(String s) async {
      await tester.tap(find.text(s));
      await tester.pump();
    }

    await tap('LUMO, zeig es mir vor');
    await tap('Automatisch vorzeigen');
    await tester.pump(const Duration(seconds: 15));
    expect(said.length, 2);
    gate.complete();
    await tester.pump();
    await tester.pump(const Duration(seconds: 15));
    expect(said.last, contains('zuerst'));
    await tap('Anhalten');
    second.complete();
    await tester.pump(const Duration(seconds: 15));
    expect(said.length, 3);
    await tap('Automatisch vorzeigen');
    await tester.pump(const Duration(seconds: 15));
    await tester.pump(const Duration(seconds: 15));
    expect(find.text('Jetzt bin ich dran'), findsOneWidget);
    expect(said.last, contains('ist 12'));
  });
}
