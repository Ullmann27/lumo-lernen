// A06 – Zehnerübergang 8 + 7 in der Lernwerkstatt: Mathe-Logik,
// Ablaufsteuerung (Masterauftrag 6.2), Reduced Motion, richtige und falsche
// Antworten sowie Anschluss an die bestehende Führung aus #575.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/learning/lab/learning_lab_catalog.dart';
import 'package:lumo_lernen/features/learning/lab/learning_manipulatives.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_catalog.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_model_definitions.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_ten_bridge.dart';
import 'package:lumo_lernen/widgets/design/lumo_motion.dart';
import 'package:lumo_lernen/widgets/design/lumo_task_motion.dart';

import '../helpers/learning_workshop_model_harness.dart';

WorkshopGuide get _plus20 => WorkshopCatalog.guides
    .singleWhere((guide) => guide.id == WorkshopTenBridgeTasks.guideId);

List<TenBridgeTask> get _tasks => WorkshopTenBridgeTasks.forGuide(_plus20)!;

WorkshopBridgeModel _model(int a, int b) => WorkshopBridgeModel(
    id: 'test-$a-$b', title: 't', instruction: 'i', start: a, addend: b);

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

WorkshopTenBridgeFlowState _state(WidgetTester tester) => tester
    .state<WorkshopTenBridgeFlowState>(find.byType(WorkshopTenBridgeFlow));

Future<void> _tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

void main() {
  setUp(() => LumoMotion.appReduced = false);

  group('Mathe-Logik', () {
    test('8 + 7: Zehnerbündel 8 + 2, Rest 5, Ergebnis 15', () {
      final task = _tasks.first;
      expect(task.model.id, 'ten-bridge-8-7');
      expect(task.model.isValid, isTrue);
      expect((task.start, task.addend), (8, 7));
      expect(task.gap, 2);
      expect(task.start + task.gap, 10);
      expect(task.rest, 5);
      expect(task.gap + task.rest, task.addend);
      expect(task.total, 15);
      expect(10 + task.rest, task.total);
      expect(task.equation, '8 + 7 = ?');
      // Antworten der bestehenden Führung (#575) gelten weiter.
      expect(_plus20.challenge, 'Wie viel ist 8 + 7?');
      expect(task.accepts('15'), isTrue);
      expect(task.accepts(' 15 '), isTrue);
      expect(task.accepts('fünfzehn'), isTrue);
      expect(task.accepts('14'), isFalse);
      expect(task.accepts('15.0'), isFalse);
      expect(task.choices, [10, 14, 15, 17]);
    });

    test('Transfer 9 + 5 stammt aus der Zehnerbrücke des Lernlabors', () {
      final transfer = _tasks.last;
      expect(transfer.transfer, isTrue);
      expect(transfer.model.isValid, isTrue);
      expect((transfer.gap, transfer.rest, transfer.total), (1, 4, 14));
      final lab = LabCatalog.topics.singleWhere((t) => t.id == 'bridge');
      expect(lab.problems.map((p) => p.id), contains('bridge-9-5'));
      expect(transfer.choices, [10, 13, 14, 15]);
    });

    test('alle gültigen Zehnerübergänge: Zerlegung, Antworten, Rückmeldung',
        () {
      var checked = 0;
      for (var a = 1; a <= 9; a++) {
        for (var b = 1; b <= 10; b++) {
          final model = _model(a, b);
          if (!model.isValid) continue;
          final task = TenBridgeTask(model: model);
          checked++;
          expect(task.start + task.gap, 10, reason: '$a + $b');
          expect(task.gap + task.rest, b, reason: '$a + $b');
          expect(task.rest, greaterThan(0), reason: 'echter Zehnerübergang');
          expect(10 + task.rest, a + b, reason: '$a + $b');
          expect(task.choices.length, 4, reason: '$a + $b');
          expect(task.choices.toSet().length, 4, reason: '$a + $b');
          expect(task.choices, contains(a + b));
          expect(task.choices.where((c) => task.accepts('$c')).length, 1,
              reason: 'genau eine richtige Antwort bei $a + $b');
          expect(task.choices.every((c) => c > 0 && c <= 20), isTrue);
          final correct = task.evaluate(a + b);
          expect(correct.correct, isTrue);
          expect(correct.message, contains('$a + $b = ${a + b}'));
          expect(correct.message, contains('10 + ${task.rest} = ${a + b}'));
          for (final wrong in task.choices.where((c) => c != a + b)) {
            final result = task.evaluate(wrong);
            expect(result.correct, isFalse, reason: '$a + $b: $wrong');
            expect(result.message.trim(), isNotEmpty);
          }
          final hints = task.hints(WorkshopModels.bridge);
          expect(hints.length, 3);
          expect(hints[0], contains('$a'));
          expect(hints[1], contains('$b in ${task.gap} und ${task.rest}'));
          expect(hints[2], contains('8 + 2 = 10'));
          expect(hints[2], contains('10 + 3 = 13'));
        }
      }
      // 45 Kombinationen mit Zehnerübergang (a < 10, b ≤ 10, a + b > 10).
      expect(checked, 45);
    });

    test('Fehlvorstellungen bei 8 + 7 werden konkret erklärt', () {
      final task = _tasks.first;
      final fourteen = task.evaluate(14);
      expect(fourteen.kind, TenBridgeFeedbackKind.offByOne);
      // Geprüfte Fehlerhilfe der Führung aus #575 hat Vorrang.
      expect(fourteen.message, _plus20.responseHints.single.message);
      expect(fourteen.message, contains('7 + 7 ist 14'));

      final ten = task.evaluate(10);
      expect(ten.kind, TenBridgeFeedbackKind.remainderMissing);
      expect(ten.message, contains('noch 5 übrig'));
      expect(ten.message, contains('10 + 5'));

      final seventeen = task.evaluate(17);
      expect(seventeen.kind, TenBridgeFeedbackKind.addendAfterTen);
      expect(seventeen.message, contains('alle 7'));
      expect(seventeen.message, contains('2 davon stecken'));
      expect(seventeen.message, contains('nur 5'));

      expect(task.evaluate(8).kind, TenBridgeFeedbackKind.startOnly);
      expect(task.evaluate(7).kind, TenBridgeFeedbackKind.addendOnly);
      expect(task.evaluate(16).kind, TenBridgeFeedbackKind.offByOne);
      expect(task.evaluate(16).message, contains('Es sind 5'));
      expect(task.evaluate(3).message, _plus20.mistake);

      final transfer = _tasks.last.evaluate(15);
      expect(transfer.kind, TenBridgeFeedbackKind.addendAfterTen);
      expect(transfer.message, contains('1 davon steckt'));
      expect(_tasks.last.hints(WorkshopModels.bridge)[1],
          contains('passt genau 1 hinein'));
    });
  });

  group('Ablaufsteuerung 6.2', () {
    test('Zustände, Doppeltap, idempotenter Abschluss, alte Rückrufe', () {
      final done = <String>[];
      final c = TenBridgeFlowController(_tasks,
          onTaskCompleted: (task) => done.add(task.model.id));
      expect(c.phase, TenBridgePhase.prepare);
      expect(c.canAnswer, isFalse);
      expect(c.answer(15), isNull, reason: 'keine Bewertung vor Sichtbarkeit');

      c.introduce();
      expect(c.phase, TenBridgePhase.introduce);
      expect(c.answer(15), isNull, reason: 'nicht während der Einführung');
      final generation = c.generation;
      c.introduced(generation);
      expect(c.phase, TenBridgePhase.interactive);

      c.move(2);
      expect(c.tenFull, isTrue);
      expect(c.allMoved, isFalse);
      c.move(99);
      expect(c.moved, 7, reason: 'nie mehr als der Vorrat');

      final phases = <TenBridgePhase>[];
      c.addListener(() => phases.add(c.phase));
      final wrong = c.answer(14)!;
      expect(wrong.correct, isFalse);
      expect(phases, [TenBridgePhase.checking, TenBridgePhase.feedback]);
      expect(c.answer(14), isNull, reason: 'gleiche falsche Antwort ignoriert');
      expect(c.canAnswer, isTrue);

      c.answer(17);
      expect(c.hintLevel, 2, reason: 'nach zwei Fehlversuchen Hilfe 2');

      final right = c.answer(15)!;
      expect(right.correct, isTrue);
      expect(c.canAnswer, isFalse, reason: 'kein Doppeltap nach Lösung');
      expect(c.answer(15), isNull);

      c.complete(generation - 1);
      expect(c.phase, TenBridgePhase.feedback, reason: 'alter Rückruf');
      c.complete(generation);
      c.complete(generation);
      expect(c.phase, TenBridgePhase.complete);
      expect(done, ['ten-bridge-8-7'], reason: 'genau einmal');

      phases.clear();
      c.next();
      expect(phases, [TenBridgePhase.next, TenBridgePhase.prepare]);
      expect(c.task.model.id, 'ten-bridge-9-5');
      expect((c.moved, c.hintLevel, c.attempts, c.feedback), (0, 0, 0, null));
      c.introduced(generation);
      expect(c.phase, TenBridgePhase.prepare, reason: 'alte Generation');
      c.dispose();
    });

    test('Hilfen enden bei Stufe 3', () {
      final c = TenBridgeFlowController(_tasks);
      for (var i = 0; i < 5; i++) {
        c.requestHint();
      }
      expect(c.hintLevel, 3);
      c.dispose();
    });
  });

  group('Darstellung', () {
    testWidgets('Reduced Motion: sofort interaktiv, alles statisch',
        (tester) async {
      await tester.pumpWidget(
          _host(WorkshopTenBridgeFlow(tasks: _tasks), disableAnimations: true));
      await tester.pump();
      expect(_state(tester).controller.phase, TenBridgePhase.interactive);
      expect(find.text('8 + 7 = ?'), findsOneWidget);
      expect(find.byType(CustomPaint).evaluate().isNotEmpty, isTrue);
      // Keine Einflug-Bewegung: kein Versatz, keine Staffelung, sofort
      // bedienbar. (Kurze Material-Tastenreaktionen sind davon unberührt.)
      final frames = await tester.pumpAndSettle();
      expect(frames, lessThanOrEqualTo(4));
      expect(
          find.descendant(
              of: find.byType(LumoTaskReveal),
              matching: find.byType(FractionalTranslation)),
          findsNothing);
      final board =
          tester.widget<QuantityBridgeBoard>(find.byType(QuantityBridgeBoard));
      expect((board.start, board.addend, board.motion), (8, 7, false));
    });

    testWidgets('Einführung: Bewegung, dann interaktiv; endet sicher',
        (tester) async {
      await tester.pumpWidget(_host(WorkshopTenBridgeFlow(tasks: _tasks)));
      await tester.pump();
      expect(_state(tester).controller.phase, TenBridgePhase.introduce);
      await tester.pump(const Duration(milliseconds: 120));
      expect(
          find.descendant(
              of: find.byType(LumoTaskReveal),
              matching: find.byType(FractionalTranslation)),
          findsWidgets,
          reason: 'Plättchen und Antworten gleiten herein');
      // Antwort während der Einführung bewertet nichts.
      await tester.tap(find.byKey(const ValueKey('ten-bridge-answer-15')),
          warnIfMissed: false);
      expect(_state(tester).controller.feedback, isNull);
      await tester.pump(WorkshopTenBridgeFlowState.introDuration);
      expect(_state(tester).controller.phase, TenBridgePhase.interactive);
      await tester.pumpAndSettle();
      expect(find.text('8 + 7 = ?'), findsOneWidget);
    });

    testWidgets('Schieben bis zur Zehn zeigt Zehnerbündel und Zerlegung',
        (tester) async {
      await tester.pumpWidget(
          _host(WorkshopTenBridgeFlow(tasks: _tasks), disableAnimations: true));
      await tester.pump();
      await _tapKey(tester, 'quantity-add');
      expect(find.byKey(const ValueKey('ten-bridge-bundle')), findsNothing);
      await _tapKey(tester, 'quantity-add');
      expect(find.byKey(const ValueKey('ten-bridge-bundle')), findsOneWidget);
      expect(find.text('8 + 2 = 10'), findsOneWidget);
      expect(find.text('7 = 2 + 5'), findsOneWidget);
      expect(find.text('Das Zehnerfeld ist voll: 10.'), findsOneWidget);
      for (var i = 0; i < 5; i++) {
        await _tapKey(tester, 'quantity-add');
      }
      expect(find.text('10 + 5 = ?'), findsOneWidget);
      expect(find.text('15'), findsWidgets, reason: 'Antwortkristall 15');
    });

    testWidgets('falsche Antwort: ermutigende, konkrete Hilfe; Hilfen 1–3',
        (tester) async {
      await tester.pumpWidget(
          _host(WorkshopTenBridgeFlow(tasks: _tasks), disableAnimations: true));
      await tester.pump();
      await _tapKey(tester, 'ten-bridge-answer-10');
      final feedback = find.byKey(const ValueKey('ten-bridge-feedback'));
      expect(feedback, findsOneWidget);
      expect(
          find.descendant(
              of: feedback, matching: find.textContaining('noch 5 übrig')),
          findsOneWidget);
      expect(find.text('8 + 7 = ?'), findsOneWidget, reason: 'noch offen');
      for (var level = 1; level <= 3; level++) {
        await _tapKey(tester, 'ten-bridge-hint');
        expect(find.byKey(ValueKey('ten-bridge-hint-$level')), findsOneWidget);
      }
      expect(find.textContaining('Hilfe 1: Wie viele Plättchen fehlen der 8'),
          findsOneWidget);
      expect(find.textContaining('Hilfe 3: Ein Beispiel mit anderen Zahlen'),
          findsOneWidget);
      final hint = tester.widget<OutlinedButton>(
          find.byKey(const ValueKey('ten-bridge-hint')));
      expect(hint.onPressed, isNull);
    });

    testWidgets('richtige Antwort: Lösung, Stellenwert, Transfer, Abschluss',
        (tester) async {
      final done = <String>[];
      await tester.pumpWidget(_host(
          WorkshopTenBridgeFlow(
              tasks: _tasks, onTaskCompleted: (t) => done.add(t.model.id)),
          disableAnimations: true));
      await tester.pump();
      await _tapKey(tester, 'ten-bridge-answer-15');
      await tester.pump();
      expect(_state(tester).controller.phase, TenBridgePhase.complete);
      expect(find.text('8 + 7 = 15'), findsOneWidget);
      expect(find.text('15 = 1 Zehner + 5 Einer'), findsOneWidget);
      expect(find.textContaining('Richtig: 8 + 7 = 15'), findsOneWidget);
      expect(done, ['ten-bridge-8-7']);

      await _tapKey(tester, 'ten-bridge-next');
      await tester.pump();
      expect(find.text('9 + 5 = ?'), findsOneWidget);
      expect(_state(tester).controller.phase, TenBridgePhase.interactive);
      await _tapKey(tester, 'ten-bridge-answer-14');
      await tester.pump();
      expect(find.text('9 + 5 = 14'), findsOneWidget);
      expect(find.byKey(const ValueKey('ten-bridge-finished')), findsOneWidget);
      expect(done, ['ten-bridge-8-7', 'ten-bridge-9-5']);
    });

    testWidgets('mit Bewegung: Lösung verwandelt sich, dann Abschluss',
        (tester) async {
      await tester.pumpWidget(_host(WorkshopTenBridgeFlow(tasks: _tasks)));
      await tester.pump();
      await tester.pump(WorkshopTenBridgeFlowState.introDuration);
      await tester.pumpAndSettle();
      await _tapKey(tester, 'ten-bridge-answer-15');
      expect(_state(tester).controller.phase, TenBridgePhase.feedback);
      await tester.pump(LumoTaskMotion.solve);
      await tester.pumpAndSettle();
      expect(_state(tester).controller.phase, TenBridgePhase.complete);
      expect(find.text('8 + 7 = 15'), findsOneWidget);
    });

    // QA C (5367f909): „Hilfe“ in der Einführung darf den 900-ms-Timer
    // nicht neu starten; der Timer läuft höchstens einmal pro Phase.
    testWidgets('Hilfe in der Einführung verlängert die Antwort-Sperre nicht',
        (tester) async {
      await tester.pumpWidget(_host(WorkshopTenBridgeFlow(tasks: _tasks)));
      await tester.pump();
      final c = _state(tester).controller;
      expect(c.phase, TenBridgePhase.introduce);
      await tester.pump(const Duration(milliseconds: 400));
      await _tapKey(tester, 'ten-bridge-hint');
      expect(c.hintLevel, 1, reason: 'Hilfe bleibt in der Einführung nutzbar');
      await tester.pump(const Duration(milliseconds: 200));
      await _tapKey(tester, 'ten-bridge-hint');
      expect(c.hintLevel, 2);
      // 400 + 2 Pumps + 200 + 2 Pumps < 900 ms: noch Einführung.
      expect(c.phase, TenBridgePhase.introduce);
      // Rest bis 900 ms ab Beginn der Einführung (plus Puffer).
      await tester.pump(const Duration(milliseconds: 350));
      expect(c.phase, TenBridgePhase.interactive,
          reason: 'nach 900 ms ab Einführungsbeginn interaktiv');
      expect(c.canAnswer, isTrue);
      await tester.pumpAndSettle();
    });

    testWidgets('Eltern-Rebuild in der Einführung startet keinen neuen Timer',
        (tester) async {
      await tester.pumpWidget(_host(WorkshopTenBridgeFlow(tasks: _tasks)));
      await tester.pump();
      final c = _state(tester).controller;
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpWidget(_host(WorkshopTenBridgeFlow(tasks: _tasks)));
      expect(c.phase, TenBridgePhase.introduce);
      await tester.pump(const Duration(milliseconds: 450));
      expect(c.phase, TenBridgePhase.interactive);
      await tester.pumpAndSettle();
    });

    testWidgets('Abbau während der Einführung hinterlässt keinen Timer',
        (tester) async {
      await tester.pumpWidget(_host(WorkshopTenBridgeFlow(tasks: _tasks)));
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('inaktiv (Profil/Route): keine Eingabe möglich',
        (tester) async {
      await tester.pumpWidget(_host(
          WorkshopTenBridgeFlow(tasks: _tasks, enabled: false),
          disableAnimations: true));
      await tester.pump();
      final board =
          tester.widget<QuantityBridgeBoard>(find.byType(QuantityBridgeBoard));
      expect(board.enabled, isFalse);
      expect(_state(tester).controller.phase, TenBridgePhase.prepare);
    });
  });

  group('QuantityBridgeBoard-Einflug (opt-in)', () {
    Finder moving() => find.descendant(
        of: find.byType(LumoTaskReveal),
        matching: find.byType(FractionalTranslation));

    Future<void> board(WidgetTester tester, {required bool motion}) async {
      var moved = 0;
      await tester.pumpWidget(_host(StatefulBuilder(
          builder: (context, setState) => QuantityBridgeBoard(
                start: 8,
                addend: 7,
                moved: moved,
                motion: motion,
                onChanged: (v) => setState(() => moved = v),
              ))));
    }

    testWidgets('ohne motion unverändert (Lernlabor, Bestand)', (tester) async {
      await board(tester, motion: false);
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(LumoTaskReveal), findsNothing);
    });

    testWidgets('mit motion: Plättchen gleiten ein, verschobener Stein auch',
        (tester) async {
      await board(tester, motion: true);
      await tester.pump(const Duration(milliseconds: 250));
      expect(moving(), findsWidgets);
      await tester.pumpAndSettle();
      expect(moving(), findsNothing);
      await _tapKey(tester, 'quantity-add');
      await tester.pump(const Duration(milliseconds: 100));
      expect(moving(), findsOneWidget, reason: 'der neue Stein gleitet ein');
      await tester.pumpAndSettle();
      expect(moving(), findsNothing);
      expect(find.byKey(const ValueKey('quantity-placed-0')), findsOneWidget);
    });

    testWidgets('System „Animationen entfernen“ schaltet den Einflug ab',
        (tester) async {
      await tester.pumpWidget(_host(
          QuantityBridgeBoard(
              start: 8, addend: 7, moved: 1, motion: true, onChanged: (_) {}),
          disableAnimations: true));
      expect(find.byType(LumoTaskReveal), findsNothing);
    });
  });

  group('Anschluss an die Lernwerkstatt (#575)', () {
    testWidgets('Führung „Plus bis 20“ zeigt den Ablauf über der Übung',
        (tester) async {
      await mountWorkshopGuide(tester, WorkshopTenBridgeTasks.guideId);
      await workshopShow(tester, 'ten-bridge-flow');
      expect(find.byType(WorkshopTenBridgeFlow), findsOneWidget);
      expect(find.text('8 + 7 = ?'), findsOneWidget);
      await workshopShow(tester, 'workshop-check-answer');
      expect(
          find.byKey(const ValueKey('workshop-check-answer')), findsOneWidget);
    });

    testWidgets('andere Führungen bleiben unverändert', (tester) async {
      await mountWorkshopGuide(tester, 'guide-g1-ten');
      expect(find.byType(WorkshopTenBridgeFlow), findsNothing);
      expect(
          WorkshopTenBridgeTasks.forGuide(WorkshopCatalog.guides
              .singleWhere((g) => g.id == 'guide-g1-ten')),
          isNull);
    });
  });
}
