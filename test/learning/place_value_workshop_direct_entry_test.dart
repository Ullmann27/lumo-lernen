import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/features/learning/learning_content.dart';
import 'package:lumo_lernen/features/learning/widgets/lumo_place_value_workshop.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Heinz, 10.12.2026: Die Zehner-Werkstatt (Stangen antippen und zählen) war
/// in der 2. Klasse nicht mehr zu finden. Sie lag hinter drei Hinweisen und
/// dem Tafelfenster. Sie muss direkt bei der Aufgabe erreichbar sein.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<LumoAppState> open(WidgetTester tester,
      {String unit = 'Zehner und Einer',
      Size size = const Size(412, 915)}) async {
    SharedPreferences.setMockInitialValues({});
    LumoVoice.instance.isEnabled = false;
    addTearDown(() => LumoVoice.instance.isEnabled = true);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final app = LumoAppState();
    addTearDown(app.dispose);
    await tester.runAsync(() async {
      await app.school.setActiveStudent('place-value-entry');
      await app.loadLearningProfile();
    });
    app.updateSettings(const AppSettings(
        voiceEnabled: false,
        autoReadEnabled: false,
        soundEnabled: false,
        reduceAnimations: true));
    app.update(app.state.copyWith(grade: 2, subject: 'Mathematik', unit: unit));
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

  const entry = ValueKey('place-value-workshop-open');

  testWidgets('Zehner-und-Einer-Aufgabe bietet die Werkstatt sofort an',
      (tester) async {
    await open(tester);
    await settle(tester);
    expect(find.byKey(entry), findsOneWidget);
    expect(find.text('Lumos Zehner-Werkstatt'), findsOneWidget);
    // Ohne Hilfe ist die Werkstatt selbst noch geschlossen.
    expect(find.byType(LumoPlaceValueWorkshop), findsNothing);
    final size = tester.getSize(find.byKey(entry));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('ein Tipp öffnet die Werkstatt, Stangen lassen sich zählen',
      (tester) async {
    await open(tester);
    await settle(tester);
    await tester.ensureVisible(find.byKey(entry));
    await tester.pump();
    await tester.tap(find.byKey(entry));
    await settle(tester);

    final workshop = find.byType(LumoPlaceValueWorkshop);
    expect(workshop, findsOneWidget);
    // Der Einstieg weicht der geöffneten Werkstatt.
    expect(find.byKey(entry), findsNothing);
    final number = tester.widget<LumoPlaceValueWorkshop>(workshop).number;
    expect(number, inInclusiveRange(10, 99));

    final firstRod = find.descendant(
        of: workshop,
        matching: find.byKey(const ValueKey('lumo-tens-block-0')));
    await tester.ensureVisible(firstRod);
    await tester.pump();
    await tester.tap(firstRod);
    await tester.pump();
    // Die Aufgabe ist zufällig: Bei 10 bis 19 ist nach der ersten Stange
    // schon alles gezählt, sonst geht das Zählen weiter.
    final feedback = number ~/ 10 == 1
        ? 'Geschafft! Du hast 1 vollen Zehner und ${number % 10} Einer gezählt.'
        : 'Du hast 1 vollen Zehner gezählt. Zähle weiter – in jeder Stange stecken zehn.';
    expect(
        find.descendant(of: workshop, matching: find.text(feedback)),
        findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('Aufgaben ohne Zehner und Einer zeigen den Einstieg nicht',
      (tester) async {
    await open(tester, unit: 'Plus bis 20');
    await settle(tester);
    expect(find.byKey(entry), findsNothing);
    expect(find.byType(LumoPlaceValueWorkshop), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('schmales Handy mit großer Schrift: Einstieg ohne Überlauf',
      (tester) async {
    await open(tester, size: const Size(320, 640));
    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(
          size: Size(320, 640), textScaler: TextScaler.linear(1.6)),
      child: MaterialApp(
          theme: LumoAppTheme.light(),
          home: Scaffold(
              body: LearningContent(
                  appState: tester
                      .widget<LearningContent>(find.byType(LearningContent))
                      .appState))),
    ));
    await settle(tester);
    expect(find.byKey(entry), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
