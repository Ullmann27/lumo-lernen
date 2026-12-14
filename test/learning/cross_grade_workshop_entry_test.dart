import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/learning/cross_grade_practice_screen.dart';
import 'package:lumo_lernen/features/learning/widgets/lumo_arithmetic_workshop.dart';
import 'package:lumo_lernen/features/learning/widgets/lumo_place_value_workshop.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Heinz, 10.12.2026: Mit einem Profil der 1. Klasse und „2. Klasse“ oben
/// öffnet LUMO „Frei üben“. Dort fehlten Rechen- und Zehner-Werkstatt –
/// im Test der Lernseite waren sie da, in der App nicht zu sehen.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> open(WidgetTester tester, String unit) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
        home: CrossGradePracticeScreen(
      profileName: 'Werkstatt',
      enrolledGrade: 1,
      lessonGrade: 2,
      subject: 'Mathematik',
      unit: unit,
      taskSeed: 7,
    )));
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final target = find.byKey(ValueKey(key));
    await tester.scrollUntilVisible(target, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await tester.tap(target);
    await tester.pump(const Duration(milliseconds: 400));
  }

  for (final unit in ['Plus bis 100', 'Minus bis 100']) {
    testWidgets('$unit: Rechenwerkstatt auch beim freien Üben', (tester) async {
      await open(tester, unit);
      final prompt = tester
          .widget<Text>(find.byKey(const ValueKey('cross-grade-question')))
          .data!;
      expect(ArithmeticWorkshopProblem.parse(prompt), isNotNull,
          reason: prompt);
      expect(find.byType(LumoArithmeticWorkshop), findsNothing);
      await tapKey(tester, 'cross-grade-arithmetic-open');
      expect(find.byType(LumoArithmeticWorkshop), findsOneWidget);
      expect(find.byKey(const ValueKey('cross-grade-arithmetic-open')),
          findsNothing);
      await tapKey(tester, 'arith-add-rod');
      expect(find.byKey(const ValueKey('arith-rod-0')), findsOneWidget);
      // Schließen bringt die Karte zurück.
      await tapKey(tester, 'arith-close');
      expect(find.byType(LumoArithmeticWorkshop), findsNothing);
      expect(find.byKey(const ValueKey('cross-grade-arithmetic-open')),
          findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('cross-grade-question')))
            .data,
        prompt,
      );
      // Öffnen allein speichert keinen Versuch.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys().where((k) => k.endsWith(':answered')), isEmpty);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('Zehner und Einer: Zehner-Werkstatt auch beim freien Üben',
      (tester) async {
    await open(tester, 'Zehner und Einer');
    final prompt = tester
        .widget<Text>(find.byKey(const ValueKey('cross-grade-question')))
        .data!;
    if (LumoPlaceValueWorkshop.numberForPrompt(prompt) == null) {
      // Die Einheit enthält auch andere Fragen; dann keine Karte.
      expect(find.byKey(const ValueKey('cross-grade-place-value-open')),
          findsNothing);
      return;
    }
    await tapKey(tester, 'cross-grade-place-value-open');
    expect(find.byType(LumoPlaceValueWorkshop), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Einmaleins zeigt keine Werkstatt-Karte', (tester) async {
    await open(tester, 'Einmaleins');
    expect(find.byKey(const ValueKey('cross-grade-arithmetic-open')),
        findsNothing);
    expect(find.byKey(const ValueKey('cross-grade-place-value-open')),
        findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
