// A07 – Silben bauen in der Lernwerkstatt: Silbentrennung, Ablauf (6.2),
// Reduced Motion, richtige und falsche Reihenfolge, Ziehen und Antippen.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/primary_school_word_data.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_catalog.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_syllable_flow.dart';
import 'package:lumo_lernen/widgets/design/lumo_motion.dart';
import 'package:lumo_lernen/widgets/design/lumo_task_motion.dart';

import '../helpers/learning_workshop_model_harness.dart';

WorkshopGuide get _guide => WorkshopCatalog.guides
    .singleWhere((guide) => guide.id == WorkshopSyllableTasks.guideId);

List<SyllableTask> get _tasks => WorkshopSyllableTasks.forGuide(_guide)!;

/// Fachlich geprüfte Trennungen (Sprechsilben = Schreibtrennung bei diesen
/// Wörtern). Unabhängig von den App-Daten hier ausgeschrieben.
const _reviewed = {
  'Mama': ['Ma', 'ma'],
  'Sonne': ['Son', 'ne'],
  'Banane': ['Ba', 'na', 'ne'],
  'Marille': ['Ma', 'ril', 'le'],
  'Hase': ['Ha', 'se'],
};

List<List<int>> _permutations(int n) {
  if (n == 1) {
    return [
      [0]
    ];
  }
  final result = <List<int>>[];
  for (final rest in _permutations(n - 1)) {
    for (var i = 0; i <= rest.length; i++) {
      result.add([...rest.sublist(0, i), n - 1, ...rest.sublist(i)]);
    }
  }
  return result;
}

Widget _host(Widget child, {bool disableAnimations = false}) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
            size: const Size(600, 1600), disableAnimations: disableAnimations),
        child: Scaffold(
          backgroundColor: const Color(0xFF061C3D),
          body: SingleChildScrollView(
            child: Padding(padding: const EdgeInsets.all(12), child: child),
          ),
        ),
      ),
    );

WorkshopSyllableFlowState _state(WidgetTester tester) =>
    tester.state<WorkshopSyllableFlowState>(find.byType(WorkshopSyllableFlow));

Future<void> _tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

String _rowText(WidgetTester tester) => _state(tester)
    .controller
    .placed
    .map((i) => _state(tester).controller.task.syllables[i])
    .join();

void main() {
  setUp(() => LumoMotion.appReduced = false);

  group('Silbentrennung und Wörter', () {
    test('Wörter stammen aus dem bestehenden Wortschatz, Trennung geprüft', () {
      expect(_tasks.map((t) => t.word), ['Mama', 'Sonne', 'Banane', 'Marille']);
      expect(_tasks.last.transfer, isTrue);
      for (final task in [..._tasks, WorkshopSyllableTasks.example]) {
        expect(task.syllables, _reviewed[task.word], reason: task.word);
        expect(task.syllables.join(), task.word);
        final entry = PrimarySchoolWordData.dictionary[task.word]!;
        expect(entry.syllables, task.syllables);
        expect(task.article, entry.article);
        expect(task.syllables.first[0], task.syllables.first[0].toUpperCase(),
            reason: 'Namenwort beginnt groß');
        expect(task.syllables.skip(1).every((s) => s[0] == s[0].toLowerCase()),
            isTrue);
      }
      expect({for (final t in _tasks) t.word: t.article},
          {'Mama': 'die', 'Sonne': 'die', 'Banane': 'die', 'Marille': 'die'});
      // Die bestehende Führung arbeitet mit Banane.
      expect(_guide.steps.first.model, ['Ba', 'na', 'ne']);
      expect(SyllableTask.fromWordData('Tomate'), isNull,
          reason: 'ohne hinterlegte Silben kein Wort');
    });

    test('Vorrat ist nie schon richtig geordnet', () {
      for (final task in _tasks) {
        final order = task.shuffled;
        expect(order.toSet(), {for (var i = 0; i < order.length; i++) i});
        expect(task.accepts(order), isFalse, reason: task.word);
      }
    });

    test('jede Reihenfolge: genau die richtige wird angenommen', () {
      for (final task in _tasks) {
        final all = _permutations(task.syllables.length);
        final accepted = all.where(task.accepts).toList();
        expect(accepted, [List.generate(task.syllables.length, (i) => i)],
            reason: task.word);
        for (final order in all) {
          final result = task.evaluate(order);
          expect(result.correct, task.accepts(order));
          expect(result.message.trim(), isNotEmpty);
          if (!result.correct) {
            expect(result.wrongSlots, isNotEmpty);
            expect(result.message, isNot(contains('falsch')));
          }
        }
      }
    });

    test('Rückmeldungen sind konkret und stimmen', () {
      final mama = _tasks[0];
      final caseOnly = mama.evaluate([1, 0]);
      expect(caseOnly.kind, SyllableFeedbackKind.capitalFirst);
      expect(caseOnly.message, contains('beginnt groß'));
      expect(caseOnly.message, contains('„Ma“'));

      final sonne = _tasks[1].evaluate([1, 0]);
      expect(sonne.kind, SyllableFeedbackKind.wrongStart);
      expect(sonne.message, contains('„ne-Son“'));
      expect(sonne.wrongSlots, {0, 1});

      final banane = _tasks[2];
      final after = banane.evaluate([0, 2, 1]);
      expect(after.kind, SyllableFeedbackKind.orderAfterStart);
      expect(after.message, contains('„Ba-ne-na“'));
      expect(after.wrongSlots, {1, 2});

      final ok = banane.evaluate([0, 1, 2]);
      expect(ok.message,
          'Richtig: Ba – na – ne. Die 3 Sprechstücke ergeben das Wort Banane.');

      final hints = banane.hints(WorkshopSyllableTasks.example);
      expect(hints[0], contains('Banane langsam'));
      expect(hints[1], contains('3 Sprechstücke'));
      expect(hints[1], contains('„Ba“'));
      expect(hints[2],
          contains('Hase sprichst du Ha – se. Zuerst „Ha“, dann „se“.'));
      expect(_tasks[3].hints(WorkshopSyllableTasks.example)[2],
          contains('Mach es mit Marille genauso.'));
    });
  });

  group('Ablaufsteuerung 6.2', () {
    test('Zustände, keine Bewertung vor Vollständigkeit, einmaliger Abschluss',
        () {
      final done = <String>[];
      final c = SyllableFlowController(_tasks,
          onTaskCompleted: (t) => done.add(t.word));
      expect(c.phase, SyllablePhase.prepare);
      c.place(0);
      expect(c.placed, isEmpty, reason: 'vor der Einführung keine Eingabe');
      c.introduce();
      final generation = c.generation;
      c.introduced(generation);
      expect(c.phase, SyllablePhase.interactive);

      c.place(1);
      expect(c.feedback, isNull, reason: 'Wort noch nicht vollständig');
      c.place(1);
      expect(c.placed, [1], reason: 'Doppeltap legt nichts doppelt');
      final phases = <SyllablePhase>[];
      c.addListener(() => phases.add(c.phase));
      c.place(0);
      expect(phases.skip(1), [SyllablePhase.checking, SyllablePhase.feedback]);
      expect(c.feedback!.kind, SyllableFeedbackKind.capitalFirst);

      c.remove(1);
      c.remove(0);
      c.place(0);
      c.place(1);
      expect(c.feedback!.correct, isTrue);
      expect(c.hintLevel, 0);
      c.remove(0);
      expect(c.placed, [0, 1], reason: 'nach der Lösung gesperrt');
      c.complete(generation - 1);
      expect(c.phase, SyllablePhase.feedback);
      c.complete(generation);
      c.complete(generation);
      expect(c.phase, SyllablePhase.complete);
      expect(done, ['Mama']);

      phases.clear();
      c.next();
      expect(phases, [SyllablePhase.next, SyllablePhase.prepare]);
      expect(c.task.word, 'Sonne');
      expect(c.placed, isEmpty);
      expect((c.hintLevel, c.attempts), (0, 0));
      c.dispose();
    });

    test('zweiter Fehlversuch öffnet Hilfe 2; Hilfen enden bei 3', () {
      final c = SyllableFlowController([_tasks[1]]);
      c.introduce();
      c.introduced(c.generation);
      c.place(1);
      c.place(0);
      c.remove(0);
      c.place(0);
      expect(c.attempts, 2);
      expect(c.hintLevel, 2);
      for (var i = 0; i < 4; i++) {
        c.requestHint();
      }
      expect(c.hintLevel, 3);
      c.dispose();
    });
  });

  group('Darstellung', () {
    testWidgets('Reduced Motion: sofort interaktiv, keine Einflüge',
        (tester) async {
      await tester.pumpWidget(
          _host(WorkshopSyllableFlow(tasks: _tasks), disableAnimations: true));
      await tester.pump();
      expect(_state(tester).controller.phase, SyllablePhase.interactive);
      expect(find.text('Baue das Wort: die Mama'), findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(LumoTaskReveal),
              matching: find.byType(FractionalTranslation)),
          findsNothing);
      expect(await tester.pumpAndSettle(), lessThanOrEqualTo(4));
    });

    testWidgets('Transfer zeigt keine Bild- oder Beispielhilfe vor der Wahl',
        (tester) async {
      final transfer = SyllableTask.fromWordData('Banane', transfer: true)!;
      var instructions = 0;
      await tester.pumpWidget(_host(
          WorkshopSyllableFlow(tasks: [transfer],
              onReadInstruction: () => instructions++),
          disableAnimations: true));
      await tester.pump();
      expect(find.text('Baue das Wort: die Banane'), findsOneWidget);
      expect(find.bySemanticsLabel('Bild: Banane'), findsNothing);
      expect(find.byKey(const ValueKey('syllable-magic-show')), findsNothing);
      expect(find.byKey(const ValueKey('syllable-clap-cue')), findsOneWidget);
      expect(find.byKey(const ValueKey('syllable-tap-cue')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('syllable-read-instruction')));
      await tester.pump();
      expect(instructions, 1);
      expect(find.byKey(const ValueKey('syllable-magic-show')), findsNothing);
      await tester.ensureVisible(find.byKey(const ValueKey('syllable-hint')));
      await tester.tap(find.byKey(const ValueKey('syllable-hint')));
      await tester.pump();
      expect(find.byKey(const ValueKey('syllable-magic-show')), findsOneWidget);
    });

    test('Anleitung nutzt eine enthaltene Originalaufnahme ohne Lösungswort',
        () async {
      LumoVoiceClips.useWebsiteVoice();
      LumoVoiceClips.debugSetFreeCatalog(null);
      addTearDown(() => LumoVoiceClips.debugSetFreeCatalog(null));
      await LumoVoiceClips.ensureFreeLoaded();
      const instruction = WorkshopSyllableFlow.instruction;
      for (final task in _tasks) {
        expect(instruction.toLowerCase(), isNot(contains(task.word.toLowerCase())));
      }
      final clips = LumoVoiceClips.freeLessonSequence(instruction);
      expect(clips.single.id, 'web_78bce0aaee42f847');
      expect((await rootBundle.load('assets/${clips.single.assetSource}')).lengthInBytes,
          greaterThan(1024));
    });

    testWidgets('Einführung: Silben fliegen ein, dann interaktiv',
        (tester) async {
      await tester.pumpWidget(_host(WorkshopSyllableFlow(tasks: _tasks)));
      await tester.pump();
      expect(_state(tester).controller.phase, SyllablePhase.introduce);
      await tester.pump(const Duration(milliseconds: 250));
      expect(
          find.descendant(
              of: find.byType(LumoTaskReveal),
              matching: find.byType(FractionalTranslation)),
          findsWidgets);
      await tester.pump(WorkshopSyllableFlowState.introDuration);
      expect(_state(tester).controller.phase, SyllablePhase.interactive);
      await tester.pumpAndSettle();
    });

    testWidgets('Antippen: falsche Reihenfolge, ermutigende Hilfe, Korrektur',
        (tester) async {
      await tester.pumpWidget(
          _host(WorkshopSyllableFlow(tasks: _tasks), disableAnimations: true));
      await tester.pump();
      // Vorrat zeigt „ma“ vor „Ma“.
      await _tapKey(tester, 'syllable-bank-1');
      await _tapKey(tester, 'syllable-bank-0');
      expect(_rowText(tester), 'maMa');
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('syllable-feedback')),
              matching: find.textContaining('beginnt groß')),
          findsOneWidget);
      await _tapKey(tester, 'syllable-placed-0');
      expect(_rowText(tester), 'Ma');
      await _tapKey(tester, 'syllable-bank-1');
      await tester.pump();
      expect(_state(tester).controller.phase, SyllablePhase.complete);
      expect(find.text('Ma – ma = Mama'), findsOneWidget);
      expect(find.byKey(const ValueKey('syllable-arc-0')), findsOneWidget);
      expect(find.byKey(const ValueKey('syllable-arc-1')), findsOneWidget);
    });

    testWidgets('Ziehen in die Wortzeile', (tester) async {
      await tester.pumpWidget(_host(WorkshopSyllableFlow(tasks: [_tasks[1]]),
          disableAnimations: true));
      await tester.pump();
      final row = find.byKey(const ValueKey('syllable-word-row'));
      Future<void> drag(String key) async {
        final from = tester.getCenter(find.byKey(ValueKey(key)));
        final to = tester.getCenter(row);
        final gesture = await tester.startGesture(from);
        await tester.pump(const Duration(milliseconds: 50));
        await gesture.moveTo(Offset.lerp(from, to, .5)!);
        await tester.pump();
        await gesture.moveTo(to);
        await tester.pump();
        await gesture.up();
        await tester.pump();
      }

      await drag('syllable-bank-0');
      expect(_rowText(tester), 'Son');
      await drag('syllable-bank-1');
      await tester.pump();
      expect(_rowText(tester), 'Sonne');
      expect(_state(tester).controller.phase, SyllablePhase.complete);
      expect(find.byKey(const ValueKey('syllable-finished')), findsOneWidget);
    });

    testWidgets('Hilfen 1–3 mit Silbenbögen und erstem Sprechstück',
        (tester) async {
      await tester.pumpWidget(_host(WorkshopSyllableFlow(tasks: [_tasks[2]]),
          disableAnimations: true));
      await tester.pump();
      for (var level = 1; level <= 3; level++) {
        await _tapKey(tester, 'syllable-hint');
        expect(find.byKey(ValueKey('syllable-hint-$level')), findsOneWidget);
      }
      expect(find.bySemanticsLabel(RegExp('hier beginnt das Wort mit Ba')),
          findsOneWidget);
      final hint = tester
          .widget<OutlinedButton>(find.byKey(const ValueKey('syllable-hint')));
      expect(hint.onPressed, isNull);
    });

    testWidgets('mit Bewegung: Wort verwandelt sich, dann Abschluss, Transfer',
        (tester) async {
      final done = <String>[];
      await tester.pumpWidget(_host(WorkshopSyllableFlow(
          tasks: [_tasks[2], _tasks[3]],
          onTaskCompleted: (t) => done.add(t.word))));
      await tester.pump();
      await tester.pump(WorkshopSyllableFlowState.introDuration);
      await tester.pumpAndSettle();
      for (final i in [0, 1, 2]) {
        await _tapKey(tester, 'syllable-bank-$i');
      }
      expect(_state(tester).controller.phase, SyllablePhase.feedback);
      await tester.pump(LumoTaskMotion.equation);
      await tester.pumpAndSettle();
      expect(_state(tester).controller.phase, SyllablePhase.complete);
      expect(find.text('Ba – na – ne = Banane'), findsOneWidget);
      await _tapKey(tester, 'syllable-next');
      await tester.pump(WorkshopSyllableFlowState.introDuration);
      await tester.pumpAndSettle();
      expect(find.text('Baue das Wort: die Marille'), findsOneWidget);
      expect(find.textContaining('Transfer'), findsOneWidget);
      expect(done, ['Banane']);
    });

    testWidgets('Abbau während der Einführung: kein offener Timer',
        (tester) async {
      await tester.pumpWidget(_host(WorkshopSyllableFlow(tasks: _tasks)));
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('inaktiv: keine Eingabe', (tester) async {
      await tester.pumpWidget(_host(
          WorkshopSyllableFlow(tasks: _tasks, enabled: false),
          disableAnimations: true));
      await tester.pump();
      expect(_state(tester).controller.phase, SyllablePhase.prepare);
      await tester.tap(find.byKey(const ValueKey('syllable-bank-0')));
      expect(_state(tester).controller.placed, isEmpty);
    });
  });

  group('Anschluss an die Lernwerkstatt', () {
    testWidgets('Führung „Silben“ zeigt den Ablauf, Bestand bleibt',
        (tester) async {
      await mountWorkshopGuide(tester, WorkshopSyllableTasks.guideId);
      await workshopShow(tester, 'syllable-flow');
      expect(find.byType(WorkshopSyllableFlow), findsOneWidget);
      await workshopShow(tester, 'workshop-check-answer');
      expect(
          find.byKey(const ValueKey('workshop-check-answer')), findsOneWidget);
    });

    testWidgets('andere Führungen unverändert', (tester) async {
      await mountWorkshopGuide(tester, 'guide-g1-ten');
      expect(find.byType(WorkshopSyllableFlow), findsNothing);
    });
  });
}
