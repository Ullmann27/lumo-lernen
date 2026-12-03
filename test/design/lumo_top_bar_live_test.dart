import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/widgets/design/lumo_bar_glint.dart';
import 'package:lumo_lernen/widgets/design/lumo_design_system.dart';
import 'package:lumo_lernen/widgets/design/lumo_lesson_success.dart';
import 'package:lumo_lernen/widgets/design/lumo_motion.dart';

Animation<double> _sweep(WidgetTester tester) => (tester
        .widget<CustomPaint>(find
            .descendant(
                of: find.byType(LumoBarGlint),
                matching: find.byType(CustomPaint))
            .first)
        .foregroundPainter as dynamic)
    .sweep as Animation<double>;

double _starScale(WidgetTester tester) => tester
    .widget<Transform>(find
        .descendant(
            of: find.byKey(const ValueKey('top-bar-star-pop')),
            matching: find.byType(Transform))
        .first)
    .transform
    .getMaxScaleOnAxis();

Widget _bar(LumoAppState app, {bool quiet = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: quiet),
        child: Scaffold(
          backgroundColor: Colors.black,
          body: SizedBox(width: 420, child: LumoTopBar(appState: app)),
        ),
      ),
    );

void main() {
  setUp(() => LumoMotion.appReduced = false);
  tearDown(() => LumoMotion.appReduced = false);

  testWidgets('XP bar glints and the star hops when real values rise',
      (tester) async {
    final app = LumoAppState();
    addTearDown(app.dispose);
    app.update(app.state.copyWith(stars: 3, xp: 40));
    await tester.pumpWidget(_bar(app));
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('40 / 400 XP'), findsOneWidget);
    // Showing a stored value is not an event.
    expect(_sweep(tester).value, 1);
    expect(_starScale(tester), moreOrLessEquals(1));

    app.update(app.state.copyWith(stars: 4, xp: 45));
    await tester.pump();
    // The real numbers are there at once; only the light moves.
    expect(find.text('45 / 400 XP'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 260));
    expect(_sweep(tester).value, inExclusiveRange(0, 1));
    expect(_starScale(tester), greaterThan(1.15));
    expect(
        tester.widget<LumoBarGlint>(find.byType(LumoBarGlint)).value, 45 / 400);

    await tester.pump(const Duration(seconds: 2));
    expect(_sweep(tester).value, 1);
    expect(_starScale(tester), moreOrLessEquals(1));

    // Spending stars or a new level (bar starts again) stays quiet.
    app.update(app.state.copyWith(stars: 1, xp: 400));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('0 / 400 XP'), findsOneWidget);
    expect(_sweep(tester).value, 1);
    expect(_starScale(tester), moreOrLessEquals(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('top bar stays still with reduced motion', (tester) async {
    final app = LumoAppState();
    addTearDown(app.dispose);
    app.update(app.state.copyWith(stars: 3, xp: 40));
    await tester.pumpWidget(_bar(app, quiet: true));
    await tester.pump();
    app.update(app.state.copyWith(stars: 4, xp: 45));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('45 / 400 XP'), findsOneWidget);
    expect(_sweep(tester).value, 1);
    expect(_starScale(tester), moreOrLessEquals(1));
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('a bar glint never changes layout or blocks its child',
      (tester) async {
    var taps = 0;
    Widget host(double value) => MaterialApp(
          home: Center(
            child: LumoBarGlint(
              value: value,
              child: GestureDetector(
                onTap: () => taps++,
                child: const ColoredBox(
                  color: Colors.blue,
                  child: SizedBox(width: 200, height: 48),
                ),
              ),
            ),
          ),
        );
    await tester.pumpWidget(host(.2));
    await tester.pumpWidget(host(.5));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_sweep(tester).value, inExclusiveRange(0, 1));
    expect(tester.getSize(find.byType(LumoBarGlint)), const Size(200, 48));
    await tester.tap(find.byType(LumoBarGlint));
    expect(taps, 1);
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
  });
}
