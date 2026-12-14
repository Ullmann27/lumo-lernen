import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/widgets/design/lumo_lesson_success.dart';
import 'package:lumo_lernen/widgets/design/lumo_motion.dart';

Widget _host(Widget child, {bool quiet = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: quiet),
        child: Center(child: SizedBox(width: 300, height: 300, child: child)),
      ),
    );

Widget _stars(int count, {bool quiet = false, VoidCallback? onTap}) => _host(
      LumoSuccessStars(
        count: count,
        child: ElevatedButton(
          onPressed: onTap ?? () {},
          child: const Text('Antwort'),
        ),
      ),
      quiet: quiet,
    );

Widget _pop(int value, {bool quiet = false}) => _host(
      Center(child: LumoCountPop(value: value, child: Text('$value richtig'))),
      quiet: quiet,
    );

double _popScale(WidgetTester tester) => tester
    .widget<Transform>(find.descendant(
        of: find.byType(LumoCountPop), matching: find.byType(Transform)))
    .transform
    .getMaxScaleOnAxis();

Animation<double> _starProgress(WidgetTester tester) => (tester
        .widget<CustomPaint>(find
            .descendant(
                of: find.byType(LumoSuccessStars),
                matching: find.byType(CustomPaint))
            .first)
        .foregroundPainter as dynamic)
    .progress as Animation<double>;

void main() {
  setUp(() => LumoMotion.appReduced = false);
  tearDown(() => LumoMotion.appReduced = false);

  testWidgets('stars rise once for a higher count and never block the answer',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(_stars(3, onTap: () => taps++));
    // A restored count is not a new success.
    expect(_starProgress(tester).value, 1);
    expect(tester.binding.transientCallbackCount, 0);

    await tester.pumpWidget(_stars(4, onTap: () => taps++));
    await tester.pump(const Duration(milliseconds: 400));
    expect(_starProgress(tester).value, inExclusiveRange(0, 1));
    await tester.tap(find.text('Antwort'));
    expect(taps, 1);
    expect(tester.getSize(find.byType(LumoSuccessStars)), const Size(300, 300));

    await tester.pumpAndSettle();
    expect(_starProgress(tester).value, 1);
    expect(tester.binding.transientCallbackCount, 0);

    // A lower count (new round, other profile) shows nothing.
    await tester.pumpWidget(_stars(0, onTap: () => taps++));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_starProgress(tester).value, 1);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('stars stay still with reduced motion', (tester) async {
    await tester.pumpWidget(_stars(1, quiet: true));
    await tester.pumpWidget(_stars(2, quiet: true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_starProgress(tester).value, 1);
    expect(tester.binding.transientCallbackCount, 0);

    // Switching to reduced motion ends a running star moment at once.
    await tester.pumpWidget(_stars(2));
    await tester.pumpWidget(_stars(3));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_starProgress(tester).value, lessThan(1));
    await tester.pumpWidget(_stars(3, quiet: true));
    await tester.pump();
    expect(_starProgress(tester).value, 1);
    expect(tester.binding.transientCallbackCount, 0);

    LumoMotion.appReduced = true;
    await tester.pumpWidget(_stars(4));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_starProgress(tester).value, 1);
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('counter hops for a higher value and rests at its real size',
      (tester) async {
    await tester.pumpWidget(_pop(2));
    expect(_popScale(tester), 1);
    await tester.pumpWidget(_pop(3));
    expect(find.text('3 richtig'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 260));
    expect(_popScale(tester), greaterThan(1.15));
    await tester.pumpAndSettle();
    expect(_popScale(tester), moreOrLessEquals(1));
    expect(tester.binding.transientCallbackCount, 0);

    await tester.pumpWidget(_pop(1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_popScale(tester), moreOrLessEquals(1));

    await tester.pumpWidget(_pop(1, quiet: true));
    await tester.pumpWidget(_pop(2, quiet: true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_popScale(tester), moreOrLessEquals(1));
    expect(tester.binding.transientCallbackCount, 0);
  });
}
