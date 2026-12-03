import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/features/home/widgets/lumo_home_hero.dart';
import 'package:lumo_lernen/features/home/widgets/lumo_home_life.dart';
import 'package:lumo_lernen/widgets/design/lumo_design_system.dart';
import 'package:lumo_lernen/widgets/design/lumo_motion.dart';

Widget _hero(
        {String name = 'Mia', bool quiet = false, VoidCallback? onTutor}) =>
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: quiet),
        child: Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: SizedBox(
              width: 380,
              child: LumoHomeHero(
                name: name,
                reduceMotion: quiet,
                onLearn: () {},
                onTutor: onTutor ?? () {},
              ),
            ),
          ),
        ),
      ),
    );

Animation<double> _greeting(WidgetTester tester) => tester
    .widget<LumoGreetingPart>(find.byType(LumoGreetingPart).first)
    .greeting;

void main() {
  setUp(() {
    LumoMotion.appReduced = false;
    LumoStartGreeting.resetForTest();
  });
  tearDown(() => LumoMotion.appReduced = false);

  testWidgets('greeting plays once per app start with the real name',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(_hero(name: 'Jonas', onTutor: () => taps++));
    // The real words are in the tree from the first frame.
    expect(find.text('Hallo, Jonas!'), findsOneWidget);
    expect(find.text('Bereit für ein neues Abenteuer?'), findsOneWidget);
    expect(_greeting(tester).value, 0);
    final size = tester.getSize(find.byType(LumoHomeHero));

    await tester.pump(const Duration(milliseconds: 400));
    expect(_greeting(tester).value, inExclusiveRange(0, 1));
    // Nothing waits for the greeting: the button works in the middle of it.
    await tester.tap(find.byKey(const ValueKey('home-tutor-start')));
    expect(taps, 1);
    expect(tester.getSize(find.byType(LumoHomeHero)), size);

    await tester.pump(const Duration(seconds: 3));
    expect(_greeting(tester).value, 1);
    expect(LumoStartGreeting.played, isTrue);
    expect(tester.getSize(find.byType(LumoHomeHero)), size);

    // Coming back to Start in the same app run does not greet again.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_hero(name: 'Jonas'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(_greeting(tester).value, 1);
    await tester.pumpWidget(const SizedBox());
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion shows the finished greeting and no clock runs',
      (tester) async {
    await tester.pumpWidget(_hero(quiet: true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Hallo, Mia!'), findsOneWidget);
    expect(_greeting(tester).value, 1);
    expect(tester.binding.transientCallbackCount, 0);
    // A quiet start does not use up the greeting.
    expect(LumoStartGreeting.played, isFalse);

    LumoMotion.appReduced = true;
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_hero());
    await tester.pump(const Duration(milliseconds: 100));
    expect(_greeting(tester).value, 1);
    expect(LumoStartGreeting.played, isFalse);
  });

  testWidgets('twinkle field and halo live, never block, and can stand still',
      (tester) async {
    var taps = 0;
    Widget host({required bool quiet}) => MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: quiet),
            child: Center(
              child: SizedBox(
                width: 240,
                height: 120,
                child: Stack(children: [
                  Center(
                    child: LumoPulseHalo(
                      child: GestureDetector(
                        onTap: () => taps++,
                        child: const ColoredBox(
                          color: Colors.amber,
                          child: SizedBox(width: 160, height: 52),
                        ),
                      ),
                    ),
                  ),
                  const Positioned.fill(child: LumoTwinkleField()),
                ]),
              ),
            ),
          ),
        );
    await tester.pumpWidget(host(quiet: false));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    expect(tester.getSize(find.byType(LumoPulseHalo)), const Size(160, 52));
    // The lights lie above the button and still let the tap through.
    await tester.tap(find.byType(LumoPulseHalo));
    expect(taps, 1);

    await tester.pumpWidget(host(quiet: true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.getSize(find.byType(LumoPulseHalo)), const Size(160, 52));
    expect(tester.takeException(), isNull);
  });

  testWidgets('XP bar draws a small fill for few points; numbers stay exact',
      (tester) async {
    Future<double> shown(int xp) async {
      final app = LumoAppState();
      addTearDown(app.dispose);
      app.update(app.state.copyWith(xp: xp));
      await tester.pumpWidget(MaterialApp(
        key: ValueKey(xp),
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Scaffold(
            body: SizedBox(width: 420, child: LumoTopBar(appState: app)),
          ),
        ),
      ));
      await tester.pump();
      expect(find.text('${xp % 400} / 400 XP'), findsOneWidget);
      return tester
          .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
          .value!;
    }

    expect(await shown(0), 0);
    expect(await shown(5), LumoTopBar.minXpFill);
    expect(
        tester
            .widget<LinearProgressIndicator>(
                find.byType(LinearProgressIndicator))
            .semanticsValue,
        '1%');
    expect(await shown(200), .5);
    expect(await shown(400), 0);
  });

  testWidgets('XP bar runs once from empty to the real value when shown',
      (tester) async {
    final app = LumoAppState();
    addTearDown(app.dispose);
    app.update(app.state.copyWith(xp: 200));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(width: 420, child: LumoTopBar(appState: app)),
      ),
    ));
    double bar() => tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
        .value!;
    expect(bar(), 0);
    await tester.pump(const Duration(milliseconds: 300));
    expect(bar(), inExclusiveRange(0, .5));
    await tester.pump(const Duration(seconds: 1));
    expect(bar(), .5);
  });
}
