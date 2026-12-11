// Schultests: Ablauf am echten Bildschirm, getrennte Speicherung, Rückmeldung
// ohne Note für das Kind und Notenanzeige im Elternbereich.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/features/tests/lumo_tests_screen.dart';
import 'package:lumo_lernen/features/tests/school/parent_school_tests_card.dart';
import 'package:lumo_lernen/features/tests/school/school_grade.dart';
import 'package:lumo_lernen/features/tests/school/school_test_builder.dart';
import 'package:lumo_lernen/features/tests/school/school_test_catalog.dart';
import 'package:lumo_lernen/features/tests/school/school_test_feedback.dart';
import 'package:lumo_lernen/features/tests/school/school_test_result.dart';
import 'package:lumo_lernen/features/tests/school/school_test_screen.dart';
import 'package:lumo_lernen/features/tests/school/school_test_views.dart';
import 'package:lumo_lernen/features/tests/school/school_tests_hub_screen.dart';
import 'package:lumo_lernen/widgets/design/lumo_motion.dart';

import '../../iq/iq_test_support.dart';

const _repository = SchoolTestRepository();
const _phone = Size(412, 915);

SchoolTestDefinition _mathCheck(int grade) => SchoolTestCatalog.forGrade(grade)
    .firstWhere((test) => test.id == 'mathe-lernzielkontrolle');

/// Ein gespeichertes Ergebnis mit [correct] richtigen Antworten (die ersten).
SchoolTestResult _result({
  required int correct,
  int grade = 2,
  int day = 1,
  String id = 'schultest-1',
  String studentId = iqTestStudentId,
  SchoolTestDefinition? test,
}) {
  final definition = test ?? _mathCheck(grade);
  final paper = const SchoolTestBuilder().build(definition, seed: 3);
  return SchoolTestResult.evaluate(
    id: id,
    studentId: studentId,
    test: definition,
    finishedAt: DateTime(2026, 12, day, 15, 30),
    durationMs: 12 * 60000,
    items: [
      for (var i = 0; i < paper.items.length; i++)
        SchoolItemResult(
          areaId: paper.items[i].area.id,
          areaTitle: paper.items[i].area.title,
          subject: paper.items[i].task.subject,
          unit: paper.items[i].task.unit,
          prompt: paper.items[i].task.prompt,
          given: i < correct
              ? paper.items[i].task.answer
              : paper.items[i].task.choices
                  .firstWhere((c) => c != paper.items[i].task.answer),
          expected: paper.items[i].task.answer,
          correct: i < correct,
        ),
    ],
  );
}

/// Notenwörter und „Note“ dürfen dem Kind nie begegnen.
void _expectNoMarkForChild() {
  for (final word in [
    'Note',
    'Sehr gut',
    'Gut',
    'Befriedigend',
    'Genügend',
    'Nicht genügend',
    'schlecht',
    'Fehler',
  ]) {
    expect(find.textContaining(word), findsNothing, reason: word);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadIqFonts);
  setUp(() async {
    LumoMotion.appReduced = false;
    await resetIqEnvironment();
  });

  Future<void> useSize(WidgetTester tester, Size size) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
  }

  Widget host(Widget child) => MaterialApp(
        theme: LumoAppTheme.light(),
        debugShowCheckedModeBanner: false,
        home: child,
      );

  group('Auswertung', () {
    test('Ein Punkt je Aufgabe, Note nach dem Schlüssel, Bereiche stimmen', () {
      final result = _result(correct: 12);
      expect(result.maxPoints, 15);
      expect(result.points, 12);
      expect(result.percent, 80);
      expect(result.mark, SchoolMark.gut);
      expect(result.gradeKeyId, SchoolGradeKey.id);
      expect(result.areas.fold<int>(0, (sum, a) => sum + a.total), 15);
      expect(result.areas.fold<int>(0, (sum, a) => sum + a.correct), 12);
      // Die letzten drei Aufgaben waren falsch: Der letzte Bereich braucht
      // Übung und nennt ein Thema dafür.
      final last = result.areas.last;
      expect(last.strong, isFalse);
      expect(last.practiceUnit, isNotNull);
      expect(last.practiceSubject, 'Mathematik');
      expect(result.areas.first.strong, isTrue);
      expect(result.areas.first.practiceUnit, isNull);
    });

    test('Speichern und Laden: je Kind getrennt, neueste 40 bleiben', () async {
      expect(await _repository.loadAll(iqTestStudentId), isEmpty);
      await _repository.save(_result(correct: 15, day: 2, id: 'a'));
      await _repository.save(_result(correct: 7, day: 1, id: 'b'));
      await _repository.save(
          _result(correct: 3, id: 'c', studentId: 'local_ben_2'));
      final mia = await _repository.loadAll(iqTestStudentId);
      expect([for (final r in mia) r.id], ['b', 'a'],
          reason: 'ältestes zuerst');
      expect(mia.first.mark, SchoolMark.nichtGenuegend);
      expect(mia.last.mark, SchoolMark.sehrGut);
      expect(mia.last.items.length, 15);
      expect(mia.last.finishedAt, DateTime(2026, 12, 2, 15, 30));
      expect((await _repository.loadAll('local_ben_2')).single.id, 'c');

      for (var i = 0; i < SchoolTestRepository.keep + 5; i++) {
        await _repository.save(_result(
            correct: 10, id: 'x$i', studentId: 'local_lea_2', day: 1 + i % 28));
      }
      expect((await _repository.loadAll('local_lea_2')).length,
          SchoolTestRepository.keep);
    });

    test('Kaputte gespeicherte Daten ergeben keine erfundene Note', () {
      final json = _result(correct: 9).toJson();
      expect(SchoolTestResult.fromJson(json)!.mark, SchoolMark.genuegend);
      expect(SchoolTestResult.fromJson({...json, 'mark': 0}), isNull);
      expect(SchoolTestResult.fromJson({...json, 'mark': '2'}), isNull);
      expect(SchoolTestResult.fromJson({...json, 'items': <Object>[]}), isNull);
      expect(SchoolTestResult.fromJson({...json, 'subject': 'turnen'}), isNull);
      expect(SchoolTestResult.fromJson('nichts'), isNull);
    });

    test('Rückmeldung fürs Kind: konkret, freundlich, ohne Note', () {
      for (var correct = 0; correct <= 15; correct++) {
        final feedback = SchoolChildFeedback.from(_result(correct: correct));
        final text = feedback.spoken;
        for (final mark in SchoolMark.values) {
          expect(text, isNot(contains(mark.label)), reason: '$correct');
        }
        expect(text, isNot(contains('Note')));
        expect(text, isNot(contains('schlecht')));
        expect(text, contains('$correct von 15 Aufgaben'));
        expect(feedback.strengths, isNotEmpty,
            reason: 'jedes Kind hört zuerst etwas Gutes');
        expect(feedback.strengths.length,
            lessThanOrEqualTo(SchoolChildFeedback.maxLines));
        expect(feedback.practice.length,
            lessThanOrEqualTo(SchoolChildFeedback.maxLines));
      }
      final perfect = SchoolChildFeedback.from(_result(correct: 15));
      expect(perfect.practice, isEmpty);
      expect(perfect.nextStep, 'Du bist bereit für den nächsten Test.');
      final mixed = SchoolChildFeedback.from(_result(correct: 9));
      expect(mixed.practice, isNotEmpty);
      final hint = mixed.practice.firstWhere((hint) => hint.unit != null);
      expect(mixed.nextStep, contains('„${hint.unitLabel}“'));
    });
  });

  group('Testablauf', () {
    testWidgets('Start, alle Aufgaben, Rückmeldung ohne Note, gespeichert',
        (tester) async {
      await useSize(tester, _phone);
      final app = iqTestApp();
      addTearDown(app.dispose);
      final stars = app.state.stars;
      final xp = app.state.xp;
      final test = _mathCheck(2);
      final paper = const SchoolTestBuilder().build(test, seed: 3);
      await tester.pumpWidget(host(SchoolTestScreen(
        appState: app,
        test: test,
        paper: paper,
        now: () => DateTime(2026, 12, 9, 16),
      )));
      await settleIq(tester);

      expect(find.text('Mathematik'), findsOneWidget);
      expect(find.text('Lernzielkontrolle'), findsOneWidget);
      expect(find.text('15 Aufgaben, etwa 15 Minuten.'), findsOneWidget);
      for (final area in test.areas) {
        expect(find.text(area.title), findsOneWidget);
      }
      await tester.tap(find.byKey(const ValueKey('school-test-start')));
      await settleIq(tester);

      for (var i = 0; i < paper.items.length; i++) {
        final item = paper.items[i];
        expect(find.text('Aufgabe ${i + 1} von 15'), findsOneWidget);
        expect(find.text(item.question), findsOneWidget);
        expect(find.text('Wähle eine Antwort'), findsOneWidget);
        // Ohne Auswahl geht es nicht weiter.
        await tester.tap(find.byKey(const ValueKey('school-test-next')));
        await tester.pump();
        expect(find.text('Aufgabe ${i + 1} von 15'), findsOneWidget);
        // Die ersten zwölf richtig, die letzten drei falsch.
        final wanted = i < 12
            ? item.task.answer
            : item.task.choices.firstWhere((c) => c != item.task.answer);
        final choice = find
            .byKey(ValueKey('school-test-choice-${item.task.choices.indexOf(wanted)}'));
        await tester.ensureVisible(choice);
        await tester.tap(choice);
        await tester.pump();
        // Zwischendurch nie ein Urteil und nie eine Hilfe.
        for (final word in ['Richtig', 'Falsch', 'Leider', 'Tipp', 'Hilfe']) {
          expect(find.textContaining(word), findsNothing, reason: word);
        }
        expect(find.text(i == 14 ? 'Test abgeben' : 'Weiter'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('school-test-next')));
        await settleIq(tester);
      }

      expect(find.byKey(const ValueKey('school-result-headline')), findsOneWidget);
      expect(find.text('Stark gearbeitet!'), findsOneWidget);
      expect(find.text('Du hast 12 von 15 Aufgaben richtig gelöst.'),
          findsOneWidget);
      expect(find.text('Das konntest du gut'), findsOneWidget);
      expect(find.text('Das üben wir noch'), findsOneWidget);
      expect(find.text('So geht es weiter'), findsOneWidget);
      _expectNoMarkForChild();

      final saved = await tester
          .runAsync(() => _repository.loadAll(iqTestStudentId));
      expect(saved!.single.points, 12);
      expect(saved.single.mark, SchoolMark.gut);
      expect(saved.single.testKey, 'k2-mathe-lernzielkontrolle');
      expect(saved.single.finishedAt, DateTime(2026, 12, 9, 16));
      // Noten sind eine getrennte Auswertung: keine Sterne, keine XP.
      expect(app.state.stars, stars);
      expect(app.state.xp, xp);

      // Rückblick zeigt die richtigen Antworten erst nach dem Test.
      await tester.ensureVisible(find.byKey(const ValueKey('school-result-review')));
      await tester.tap(find.byKey(const ValueKey('school-result-review')));
      await settleIq(tester);
      expect(find.text('Noch einmal ansehen'), findsOneWidget);
      expect(find.textContaining('Richtig ist:'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('school-review-back')));
      await settleIq(tester);
      expect(find.byKey(const ValueKey('school-result-done')), findsOneWidget);
    });

    testWidgets('„Üben“ führt direkt zum passenden Thema', (tester) async {
      await useSize(tester, _phone);
      final app = iqTestApp();
      addTearDown(app.dispose);
      final test = _mathCheck(2);
      final paper = const SchoolTestBuilder().build(test, seed: 3);
      await tester.pumpWidget(MaterialApp(
        theme: LumoAppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              key: const ValueKey('open'),
              onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                      builder: (_) => SchoolTestScreen(
                          appState: app, test: test, paper: paper))),
              child: const Text('Öffnen'),
            ),
          ),
        ),
      ));
      await tester.tap(find.byKey(const ValueKey('open')));
      await settleIq(tester);
      await tester.tap(find.byKey(const ValueKey('school-test-start')));
      await settleIq(tester);
      for (final item in paper.items) {
        final wrong = item.task.choices.firstWhere((c) => c != item.task.answer);
        final choice = find
            .byKey(ValueKey('school-test-choice-${item.task.choices.indexOf(wrong)}'));
        await tester.ensureVisible(choice);
        await tester.tap(choice);
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('school-test-next')));
        await settleIq(tester);
      }
      expect(find.text('Danke fürs Durchhalten!'), findsOneWidget);
      _expectNoMarkForChild();
      final feedback = SchoolChildFeedback.from(
          (await tester.runAsync(() => _repository.loadAll(iqTestStudentId)))!
              .single);
      final hint = feedback.practice.firstWhere((hint) => hint.unit != null);
      final button =
          find.byKey(ValueKey('school-result-practice-${hint.unit}'));
      await tester.ensureVisible(button);
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      await tester.tap(button);
      await settleIq(tester);
      expect(app.state.section, LumoSection.exercises);
      expect(app.state.subject, hint.subject);
      expect(app.state.unit, hint.unit);
      expect(app.state.sessionKind, LumoSessionKind.quickPractice);
      expect(find.byKey(const ValueKey('open')), findsOneWidget,
          reason: 'der Test ist geschlossen, die App zeigt das Üben');
    });

    testWidgets('Abbrechen fragt nach und speichert nichts', (tester) async {
      await useSize(tester, _phone);
      final app = iqTestApp();
      addTearDown(app.dispose);
      final test = _mathCheck(2);
      await tester.pumpWidget(host(SchoolTestScreen(
          appState: app,
          test: test,
          paper: const SchoolTestBuilder().build(test, seed: 3))));
      await settleIq(tester);
      await tester.tap(find.byKey(const ValueKey('school-test-start')));
      await settleIq(tester);
      await tester.tap(find.byKey(const ValueKey('school-test-back')));
      await settleIq(tester);
      expect(find.text('Test wirklich beenden?'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('school-exit-stay')));
      await settleIq(tester);
      expect(find.text('Aufgabe 1 von 15'), findsOneWidget);
      expect(
          await tester.runAsync(() => _repository.loadAll(iqTestStudentId)),
          isEmpty);
    });

    testWidgets('Antwortkarten und Knöpfe sind mindestens 48 dp groß',
        (tester) async {
      await useSize(tester, const Size(360, 640));
      final app = iqTestApp();
      addTearDown(app.dispose);
      for (final test in SchoolTestCatalog.forGrade(4)) {
        final paper = const SchoolTestBuilder().build(test, seed: 11);
        await tester.pumpWidget(host(Scaffold(
          key: ValueKey(test.key),
          body: SchoolQuestionProbe(paper: paper),
        )));
        await tester.pump();
        for (var i = 0; i < paper.items.length; i++) {
          await tester.pumpWidget(host(Scaffold(
            key: ValueKey('${test.key}-$i'),
            body: SchoolQuestionProbe(paper: paper, index: i),
          )));
          await tester.pump();
          expect(tester.takeException(), isNull, reason: '${test.key} #$i');
          for (var c = 0; c < paper.items[i].task.choices.length; c++) {
            final size =
                tester.getSize(find.byKey(ValueKey('school-test-choice-$c')));
            expect(size.height, greaterThanOrEqualTo(48));
            expect(size.width, greaterThanOrEqualTo(48));
          }
        }
      }
    });
  });

  group('Tests-Seite', () {
    testWidgets('Schultests sind von der Tests-Seite aus erreichbar',
        (tester) async {
      await useSize(tester, const Size(412, 1900));
      final app = iqTestApp(grade: 3);
      addTearDown(app.dispose);
      await tester.pumpWidget(host(Scaffold(
        body: LumoTestsScreen(appState: app, onSection: (_) {}),
      )));
      await settleIq(tester);
      // Alles Bisherige bleibt erreichbar.
      expect(find.byKey(const ValueKey('tests-start')), findsOneWidget);
      expect(find.byKey(const ValueKey('iq-test-start')), findsOneWidget);
      expect(find.byKey(const ValueKey('emotion-test-start')), findsOneWidget);
      expect(find.byKey(const ValueKey('cognitive-profile-start')), findsOneWidget);
      expect(find.byKey(const ValueKey('tests-shortcut-puzzles')), findsOneWidget);
      expect(find.byKey(const ValueKey('tests-shortcut-emotions')), findsOneWidget);
      expect(find.byKey(const ValueKey('tests-shortcut-school')), findsOneWidget);
      expect(find.text('Noch nicht gemacht'), findsWidgets);

      await tester.tap(find.byKey(const ValueKey('school-tests-open')));
      await settleIq(tester);
      expect(find.byType(SchoolTestsHubScreen), findsOneWidget);
      expect(find.text('3. Klasse · wie in der Schule, ohne Hilfe'),
          findsOneWidget);
      for (final test in SchoolTestCatalog.forGrade(3)) {
        expect(find.byKey(ValueKey('school-test-${test.id}'),
            skipOffstage: false), findsOneWidget);
      }
      await tester.tap(find.byKey(const ValueKey('school-test-mathe-rechnen')));
      await settleIq(tester);
      expect(find.byType(SchoolTestScreen), findsOneWidget);
      expect(find.text('Rechentest'), findsOneWidget);
    });

    testWidgets('Die Übersicht zeigt dem Kind Punkte, aber keine Note',
        (tester) async {
      await useSize(tester, const Size(412, 1400));
      await tester.runAsync(
          () => _repository.save(_result(correct: 6, day: 3)));
      final app = iqTestApp();
      addTearDown(app.dispose);
      await tester.pumpWidget(host(SchoolTestsHubScreen(appState: app)));
      await settleIq(tester);
      expect(find.text('Zuletzt 6 von 15 richtig · 3.12.'),
          findsOneWidget);
      _expectNoMarkForChild();
    });
  });

  group('Elternbereich', () {
    Future<void> pumpCard(WidgetTester tester, LumoAppState app) async {
      await tester.pumpWidget(host(Scaffold(
        backgroundColor: const Color(0xFF03193F),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: ParentSchoolTestsCard(appState: app),
        ),
      )));
      await settleIq(tester);
    }

    testWidgets('Leerer Zustand ohne Beispielzahlen', (tester) async {
      await useSize(tester, _phone);
      final app = iqTestApp();
      addTearDown(app.dispose);
      await pumpCard(tester, app);
      expect(find.byKey(const ValueKey('parent-school-tests-empty')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('parent-school-tests-mark')),
          findsNothing);
      expect(find.text(SchoolGradeKey.parentNotice), findsOneWidget);
    });

    testWidgets('Note, Punkte, Datum, Klasse, Fach, Themen und Verlauf',
        (tester) async {
      await useSize(tester, const Size(412, 2200));
      await tester.runAsync(() async {
        await _repository.save(_result(correct: 7, day: 1, id: 'alt'));
        await _repository.save(_result(correct: 12, day: 8, id: 'neu'));
        await _repository
            .save(_result(correct: 15, id: 'ben', studentId: 'local_ben_2'));
      });
      final app = iqTestApp();
      addTearDown(app.dispose);
      await pumpCard(tester, app);

      expect(find.text(SchoolGradeKey.parentNotice), findsOneWidget);
      expect(find.text('Letzter Test'), findsOneWidget);
      expect(
          tester
              .widget<Text>(find.byKey(const ValueKey('parent-school-tests-mark')))
              .data,
          '2');
      expect(find.text('Orientierungsnote: Gut'), findsOneWidget);
      expect(find.text('12 von 15 Punkten (80 %)'), findsOneWidget);
      expect(find.text('Mathematik · 2. Klasse · 8. Dezember 2026'),
          findsOneWidget);
      expect(find.text('Mathematik · Lernzielkontrolle'), findsOneWidget);
      expect(find.text('Verlauf · 2 Tests'), findsOneWidget,
          reason: 'Bens Test gehört nicht zu Mia');
      for (final area in _result(correct: 12).areas) {
        expect(find.text(area.title), findsOneWidget);
      }
      expect(find.text('sicher'), findsWidgets);
      expect(find.textContaining('Fehler vor allem bei:'), findsWidgets);

      // Älteren Test im Verlauf wählen.
      await tester.tap(find.byKey(const ValueKey('parent-school-tests-row-alt')));
      await tester.pump();
      expect(find.text('Ausgewählter Test'), findsOneWidget);
      expect(find.text('Orientierungsnote: Nicht genügend'), findsOneWidget);
      expect(find.text('7 von 15 Punkten (46 %)'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('parent-school-tests-mistakes')));
      await tester.pump();
      expect(find.textContaining('Antwort des Kindes:'), findsNWidgets(8));

      await tester.tap(find.byKey(const ValueKey('parent-school-tests-key')));
      await tester.pump();
      expect(find.text('ab 90 % · ab 14 von 15 Punkten'), findsOneWidget);
      expect(find.text('ab 80 % · ab 12 von 15 Punkten'), findsOneWidget);
      expect(find.text('ab 65 % · ab 10 von 15 Punkten'), findsOneWidget);
      expect(find.text('ab 50 % · ab 8 von 15 Punkten'), findsOneWidget);
      expect(find.text('unter 50 % · weniger als 8 Punkte'), findsOneWidget);
    });

    testWidgets('Profilwechsel zeigt nie die Noten eines anderen Kindes',
        (tester) async {
      await useSize(tester, const Size(412, 1600));
      await tester.runAsync(
          () => _repository.save(_result(correct: 12, id: 'mia')));
      final app = iqTestApp();
      addTearDown(app.dispose);
      await pumpCard(tester, app);
      expect(find.text('Orientierungsnote: Gut'), findsOneWidget);
      app.update(app.state.copyWith(childName: 'Ben'));
      await tester.pump();
      expect(find.text('Orientierungsnote: Gut'), findsNothing);
      await settleIq(tester);
      expect(find.byKey(const ValueKey('parent-school-tests-empty')),
          findsOneWidget);
    });
  });
}

/// Zeigt genau eine Aufgabe eines Tests (für die Größenprüfung).
class SchoolQuestionProbe extends StatelessWidget {
  const SchoolQuestionProbe({super.key, required this.paper, this.index = 0});

  final SchoolTestPaper paper;
  final int index;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SchoolQuestionView(
          paper: paper,
          index: index,
          haptics: false,
          onSubmit: (_, __) {},
          onBack: () {},
        ),
      );
}
