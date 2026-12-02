import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/games/star_trail/star_trail_flight.dart';

void main() {
  test('Every deterministic flight wave has a safe star lane', () {
    for (var turn = 0; turn < 16; turn++) {
      final a = StarFlightWave.plan(42, turn);
      final b = StarFlightWave.plan(42, turn);
      expect(a.length, 6);
      for (var i = 0; i < a.length; i++) {
        expect(a[i].starLane, inInclusiveRange(0, 2));
        expect(a[i].meteorLane, inInclusiveRange(0, 2));
        expect(a[i].starLane, isNot(a[i].meteorLane));
        expect(a[i].starLane, b[i].starLane);
        expect(a[i].meteorLane, b[i].meteorLane);
      }
    }
  });

  testWidgets('Player can steer and collect all six stars', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: StarTrailFlight(seed: 42, turn: 0)),
    ));
    final waves = StarFlightWave.plan(42, 0);
    const lanes = ['Links', 'Mitte', 'Rechts'];
    await tester.tap(find.text(lanes[waves.first.starLane]));
    await tester.tap(find.text('Flug starten'));
    await tester.pump();
    for (final wave in waves) {
      await tester.tap(find.text(lanes[wave.starLane]));
      await tester.pump(const Duration(seconds: 2));
    }
    await tester.pump();
    expect(find.text('Flugsterne: 6/6 · Ausgewichen: 6/6'), findsOneWidget);
    expect(find.text('Weiter zur Insel'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
