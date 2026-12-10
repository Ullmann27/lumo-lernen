import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/features/learning/lumo_abc_tafel_screen.dart';
import 'package:lumo_lernen/features/tutoring/lumo_trace_lesson_page.dart';

void main() {
  testWidgets('ABC practice opens the offline trace board and returns to A',
      (tester) async {
    final voice = LumoVoice.instance;
    final wasEnabled = voice.isEnabled;
    voice.isEnabled = false;
    addTearDown(() => voice.isEnabled = wasEnabled);
    await tester.binding.setSurfaceSize(const Size(430, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: LumoAppTheme.light(),
      home: const LumoAbcTafelScreen(),
    ));
    await tester.pump(const Duration(milliseconds: 350));

    final entry = find.byKey(const ValueKey('abc-trace-with-lumo'));
    expect(entry, findsNothing);
    final a = find.byKey(const ValueKey('abc-letter-A'));
    await tester.ensureVisible(a);
    await tester.tap(a);
    await tester.pump();
    expect(find.text('A wie Affe'), findsOneWidget);
    expect(entry, findsOneWidget);
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final page = find.byKey(const ValueKey('lumo-trace-lesson-page'));
    expect(page, findsOneWidget);
    expect(find.text('Lumo schreibt vor: A · a'), findsOneWidget);
    expect(find.byKey(const ValueKey('lumo-call-trace-canvas')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(page, findsNothing);
    expect(find.text('A wie Affe'), findsOneWidget);
    expect(entry, findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Picker exposes the German symbols supported by the coach',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    String? picked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: LumoTraceSymbolPicker(onPick: (symbol) => picked = symbol),
      ),
    ));
    for (final symbol in ['Ä', 'Ö', 'Ü', 'ä', 'ö', 'ü', 'ß']) {
      expect(find.byKey(ValueKey('lumo-trace-pick-$symbol')), findsOneWidget);
    }
    await tester.tap(find.byKey(const ValueKey('lumo-trace-pick-ß')));
    expect(picked, 'ß');
  });
}
