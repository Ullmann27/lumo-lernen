import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/features/learning/lumo_abc_tafel_screen.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_trace_coach.dart';
import 'package:lumo_lernen/features/tutoring/lumo_trace_lesson_page.dart';
import 'package:lumo_lernen/features/writing/writing_engine.dart';

/// Heinz, 10.12.2026: „Lumo geht zur Tafel und zeichnet die Buchstaben“ war
/// nur über einen gesprochenen Satz im Anruf erreichbar. Jetzt gibt es einen
/// sichtbaren Knopf im Anruf und in der ABC-Tafel.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late bool voiceWas;
  setUp(() {
    voiceWas = LumoVoice.instance.isEnabled;
    LumoVoice.instance.isEnabled = false;
  });
  tearDown(() => LumoVoice.instance.isEnabled = voiceWas);

  Future<void> frames(WidgetTester tester, [int count = 20]) async {
    for (var i = 0; i < count; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('Schreibstunde: Lumo steht an der Tafel, die Tafel ist leer',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: LumoAppTheme.light(),
      home: const LumoTraceLessonPage(symbols: ['A', 'a'], voiceEnabled: false),
    ));
    await frames(tester);
    expect(find.byKey(const ValueKey('lumo-trace-lesson-page')), findsOneWidget);
    expect(find.byType(LumoCallTraceCoach), findsOneWidget);
    expect(find.byKey(const ValueKey('lumo-call-trace-canvas')), findsOneWidget);
    expect(find.text('Lumo geht zur Tafel'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Auswahl: alle Buchstaben und Ziffern mit großen Tasten',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    String? picked;
    await tester.pumpWidget(MaterialApp(
      theme: LumoAppTheme.light(),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              key: const ValueKey('open-picker'),
              onPressed: () async =>
                  picked = await LumoTraceSymbolPicker.show(context),
              child: const Text('Auswahl'),
            ),
          ),
        ),
      ),
    ));
    await tester.tap(find.byKey(const ValueKey('open-picker')));
    await frames(tester);
    expect(find.byKey(const ValueKey('lumo-trace-symbol-picker')), findsOneWidget);
    for (final symbol in [
      LetterTemplates.uppercaseLetters.first,
      LetterTemplates.lowercaseLetters.first,
      LetterTemplates.numbers.first,
    ]) {
      expect(find.byKey(ValueKey('lumo-trace-pick-$symbol'), skipOffstage: false),
          findsOneWidget);
    }
    final m = find.byKey(const ValueKey('lumo-trace-pick-M'));
    await tester.ensureVisible(m);
    await tester.pump();
    final size = tester.getSize(m);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    await tester.tap(m);
    await frames(tester);
    expect(picked, 'M');
    expect(tester.takeException(), isNull);
  });

  testWidgets('ABC-Tafel: nach dem Antippen schreibt Lumo den Buchstaben vor',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: LumoAppTheme.light(),
      home: const LumoAbcTafelScreen(),
    ));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const ValueKey('abc-trace-with-lumo')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('abc-letter-B')));
    await tester.pump(const Duration(milliseconds: 350));
    final trace = find.byKey(const ValueKey('abc-trace-with-lumo'));
    expect(trace, findsOneWidget);
    expect(find.text('Lumo schreibt B an der Tafel vor'), findsOneWidget);
    expect(tester.getSize(trace).height, greaterThanOrEqualTo(48));
    await tester.ensureVisible(trace);
    await tester.pump();
    await tester.tap(trace);
    await frames(tester);
    expect(find.byKey(const ValueKey('lumo-trace-lesson-page')), findsOneWidget);
    final coach =
        tester.widget<LumoCallTraceCoach>(find.byType(LumoCallTraceCoach));
    expect(coach.symbols, ['B', 'b']);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
