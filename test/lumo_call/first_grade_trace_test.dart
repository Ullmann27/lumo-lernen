import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_trace_coach.dart';
import 'package:lumo_lernen/features/writing/writing_engine.dart';

void main() {
  test('ABC and single figures are clearly separated from reading and math',
      () {
    expect(lumoCallTraceSymbols('Wie schreibt man den Buchstaben A?'), ['A']);
    expect(lumoCallTraceSymbols('Zeig mir ein kleines b.'), ['b']);
    expect(lumoCallTraceSymbols('Wie schreibt man ein A?'), ['A']);
    for (final letter in ['Ä', 'Ö', 'Ü', 'ä', 'ö', 'ü', 'ß']) {
      expect(lumoCallTraceSymbols('Wie schreibt man den Buchstaben $letter?'),
          [letter]);
    }

    expect(lumoCallTraceSymbols('Wie schreibe ich die Zahl sieben?'), ['7']);
    expect(lumoCallTraceSymbols('Wie schreibt man 42?'), ['4', '2']);
    expect(lumoCallTraceSymbols('Wie merkt man sich am einfachsten das ABC?'),
        containsAll(['A', 'B', 'C', 'Z']));
    for (final sentence in [
      'Wie lese ich Apfel?',
      'Wie groß sind 4 + 2?',
      'Was bedeutet der Buchstabe A?',
      'Schreibe mir ein Gedicht',
      'Wie schreibt man 200001?',
    ]) {
      expect(lumoCallTraceSymbols(sentence), isEmpty, reason: sentence);
    }
    for (final symbol in [
      ...LetterTemplates.uppercaseLetters,
      ...LetterTemplates.lowercaseLetters,
      ...LetterTemplates.numbers,
    ]) {
      expect(
        lumoCallTraceSymbols(
            'Wie schreibe ich ${int.tryParse(symbol) == null ? 'den Buchstaben' : 'die Zahl'} $symbol?'),
        [symbol],
      );
      for (final stroke in LetterTemplates.all[symbol]!.demoStrokes) {
        expect(lumoCallTraceMatches(stroke, stroke), isTrue, reason: symbol);
      }
    }
  });

  test('reversed, half-length and wandering A strokes cannot pass', () {
    final stroke = LetterTemplates.all['A']!.demoStrokes.first;
    expect(lumoCallTraceMatches(stroke, stroke.reversed.toList()), isFalse);
    expect(
        lumoCallTraceMatches(stroke,
            [stroke.first, Offset.lerp(stroke.first, stroke.last, .45)!]),
        isFalse);
    expect(
        lumoCallTraceMatches(
            stroke, [stroke.first, const Offset(95, 70), stroke.last]),
        isFalse);
  });

  test('the coaching response reflects the observed error, not a random phrase',
      () {
    final s = LetterTemplates.all['A']!.demoStrokes.first;
    expect(lumoCallTraceCoaching(s, s.reversed.toList(), retries: 0).hint,
        startsWith('Starte'));
    expect(
        lumoCallTraceCoaching(s, [s.first, Offset.lerp(s.first, s.last, .45)!],
                retries: 0)
            .hint,
        contains('ein Stück'));
    expect(lumoCallTraceCoaching(s, s.reversed.toList(), retries: 1).voice,
        isNot(lumoCallTraceCoaching(s, s.reversed.toList(), retries: 0).voice));
  });

  testWidgets('blank board, then Lumo demonstrates one stroke at a time',
      (t) async {
    final feedback = <LumoTraceFeedback>[];
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
          body: LumoCallTraceCoach(
        symbols: const ['A'],
        quiet: false,
        onFeedback: feedback.add,
        onClose: () {},
      )),
    ));
    final surface = find.byKey(const ValueKey('lumo-call-trace-canvas'));
    final coach = find.byKey(const ValueKey('lumo-call-trace-coach'));
    expect(find.descendant(of: coach, matching: find.text('A')), findsNothing);
    expect(find.text('Lumo geht zur Tafel'), findsOneWidget);
    final r = t.getRect(surface);
    final first = LetterTemplates.all['A']!.demoStrokes.first;
    Offset screen(Offset p) =>
        r.center + (p - const Offset(50, 50)) * (r.shortestSide * .008);
    Future<void> drawFirst() async {
      final g = await t.startGesture(screen(first.first));
      for (final p in first.skip(1)) {
        await g.moveTo(screen(p));
      }
      await g.up();
      await t.pump();
    }

    await drawFirst();
    expect(feedback, isEmpty, reason: 'Eingabe beim Vormachen ist gesperrt.');
    await t.pump(const Duration(milliseconds: 310));
    expect(find.text('Lumo zeichnet Strich 1'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Du zeichnest Strich 1'), findsOneWidget);
    await drawFirst();
    await t.pump(const Duration(milliseconds: 310));
    expect(find.text('Lumo zeichnet Strich 2'), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Du zeichnest Strich 2'), findsOneWidget);
    expect(feedback, isEmpty, reason: 'Kein Abschluss vor dem Querstrich.');
  });

  testWidgets(
      'child can start as soon as the chalk lifts, before Lumo turns back',
      (t) async {
    final feedback = <LumoTraceFeedback>[];
    final pointer = <bool>[];
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
          body: LumoCallTraceCoach(
        symbols: const ['A'],
        quiet: false,
        onFeedback: feedback.add,
        onClose: () {},
        onTracePointerActive: pointer.add,
        buildLumo: (size, contact, aim, walking, yaw, pin) =>
            SizedBox.square(dimension: size),
      )),
    ));
    final r = t.getRect(find.byKey(const ValueKey('lumo-call-trace-canvas')));
    final line = LetterTemplates.all['A']!.demoStrokes.first;
    Offset place(Offset p) =>
        r.center +
        Offset(-r.width * .03, r.height * .24) +
        (p - const Offset(50, 50)) * (r.shortestSide * .0034);
    await t.pump(const Duration(milliseconds: 2220));
    await t.tapAt(place(line.first));
    expect(pointer, isEmpty, reason: 'Chalk is still drawing.');
    await t.pump(const Duration(milliseconds: 280));
    expect(find.text('Du zeichnest Strich 1'), findsOneWidget);
    final g = await t.startGesture(place(line.first));
    for (final p in line.skip(1)) {
      await g.moveTo(place(p));
    }
    await g.up();
    expect(pointer, [true, false], reason: 'No pause while he turns.');
    await t.pump(const Duration(milliseconds: 830));
    await t.pump();
    await t.pump(const Duration(milliseconds: 2050));
    expect(find.text('Du zeichnest Strich 2'), findsOneWidget);
    expect(feedback, isEmpty);
  });

  testWidgets('A waits for three strokes, rejects a bad stroke, then approves',
      (t) async {
    final feedback = <LumoTraceFeedback>[];
    for (final size in [const Size(320, 640), const Size(1024, 750)]) {
      await t.binding.setSurfaceSize(size);
      addTearDown(() => t.binding.setSurfaceSize(null));
      feedback.clear();
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
        body: LumoCallTraceCoach(
          key: ValueKey(size),
          symbols: const ['A'],
          quiet: true,
          onFeedback: feedback.add,
          onClose: () {},
        ),
      )));
      final canvas = find.byKey(const ValueKey('lumo-call-trace-canvas'));
      final a = LetterTemplates.all['A']!.demoStrokes;
      final r = t.getRect(canvas);
      final edge = r.shortestSide * .80;
      Offset screen(Offset p) =>
          r.center + (p - const Offset(50, 50)) * (edge / 100);
      Future<void> draw(List<Offset> s) async {
        final g = await t.startGesture(screen(s.first));
        for (final p in s.skip(1)) {
          await g.moveTo(screen(p));
        }
        await t.pump();
        await g.up();
        await t.pump();
      }

      await draw(a.first.reversed.toList());
      expect(feedback, [LumoTraceFeedback.retry]);
      await draw(a.first);
      await draw(a[1]);
      expect(feedback, [LumoTraceFeedback.retry],
          reason: 'Ohne Querstrich noch kein richtiges A.');
      await draw(a.last);
      expect(feedback, [LumoTraceFeedback.retry, LumoTraceFeedback.complete]);
      expect(t.takeException(), isNull);
    }
  });
}
