// Bildprüfung der Schultests: schreibt die echten Ansichten als PNG.
//
// Zielordner: Umgebungsvariable LUMO_CAPTURE_DIR, sonst build/lumo_captures.
// Die Bilder sind unbearbeitete Aufnahmen des Widget-Baums und dienen der
// Sichtprüfung; sie ersetzen keine Prüfung auf einem Gerät.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/features/tests/school/parent_school_tests_card.dart';
import 'package:lumo_lernen/features/tests/school/school_test_builder.dart';
import 'package:lumo_lernen/features/tests/school/school_test_catalog.dart';
import 'package:lumo_lernen/features/tests/school/school_test_result.dart';
import 'package:lumo_lernen/features/tests/school/school_test_screen.dart';
import 'package:lumo_lernen/features/tests/school/school_test_views.dart';
import 'package:lumo_lernen/features/tests/school/school_tests_hub_screen.dart';
import 'package:lumo_lernen/widgets/design/lumo_design_system.dart';
import 'package:lumo_lernen/widgets/design/lumo_motion.dart';

import '../../helpers/lumo_capture.dart';
import '../../iq/iq_test_support.dart';

const _sizes = <String, Size>{
  '412x915': Size(412, 915),
  '720x1280': Size(720, 1280),
};

final _dir = Platform.environment['LUMO_CAPTURE_DIR'] ??
    'build/lumo_captures/school_tests';

SchoolTestDefinition _test(int grade, String id) =>
    SchoolTestCatalog.forGrade(grade).firstWhere((test) => test.id == id);

SchoolTestResult _result(SchoolTestDefinition test,
    {required Set<int> wrong, int day = 9, String id = 'r'}) {
  final paper = const SchoolTestBuilder().build(test, seed: 3);
  return SchoolTestResult.evaluate(
    id: id,
    studentId: iqTestStudentId,
    test: test,
    finishedAt: DateTime(2026, 12, day, 15, 30),
    durationMs: 13 * 60000,
    items: [
      for (var i = 0; i < paper.items.length; i++)
        SchoolItemResult(
          areaId: paper.items[i].area.id,
          areaTitle: paper.items[i].area.title,
          subject: paper.items[i].task.subject,
          unit: paper.items[i].task.unit,
          prompt: paper.items[i].task.prompt,
          given: wrong.contains(i)
              ? paper.items[i].task.choices
                  .firstWhere((c) => c != paper.items[i].task.answer)
              : paper.items[i].task.answer,
          expected: paper.items[i].task.answer,
          correct: !wrong.contains(i),
        ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const boundary = ValueKey('capture');

  setUpAll(() async {
    await loadLumoCaptureFonts();
    try {
      await loadLumoCaptureEmojiFont();
    } catch (_) {
      // Ohne Emoji-Schrift bleiben Bildzeichen in der Aufnahme leer.
    }
  });
  setUp(() async {
    LumoMotion.appReduced = false;
    await resetIqEnvironment();
  });

  Widget frame(Widget child) => MaterialApp(
        theme: LumoAppTheme.light(),
        debugShowCheckedModeBanner: false,
        home: RepaintBoundary(key: boundary, child: child),
      );

  Widget page(Widget child) => Scaffold(
        backgroundColor: const Color(0xFF03193F),
        body: LumoSceneBackground(
          scene: LumoScene.tests,
          dimmed: true,
          child: SafeArea(child: child),
        ),
      );

  for (final entry in _sizes.entries) {
    final name = entry.key;
    Future<void> shoot(WidgetTester tester, String file) =>
        captureLumoBoundary(tester, boundary, '$_dir/${file}_$name.png');

    testWidgets('Aufnahmen Schultests $name', (tester) async {
      await tester.binding.setSurfaceSize(entry.value);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final app = iqTestApp();
      addTearDown(app.dispose);
      final math = _test(2, 'mathe-lernzielkontrolle');
      final reading = _test(2, 'deutsch-lesen');

      await tester.runAsync(() async {
        const repo = SchoolTestRepository();
        await repo.save(_result(_test(2, 'deutsch-rechtschreiben'),
            wrong: {0, 1, 2, 3, 4, 5, 6}, day: 2, id: 'a'));
        await repo.save(_result(reading, wrong: {8}, day: 5, id: 'b'));
        await repo.save(
            _result(math, wrong: {9, 11, 13, 14}, day: 9, id: 'c'));
      });

      // 1 Übersicht
      await tester.pumpWidget(frame(SchoolTestsHubScreen(appState: app)));
      await settleIq(tester);
      await shoot(tester, '01_uebersicht');

      // 2 Startseite
      await tester.pumpWidget(frame(SchoolTestScreen(
          key: const ValueKey('intro'),
          appState: app,
          test: math,
          paper: const SchoolTestBuilder().build(math, seed: 3))));
      await settleIq(tester);
      await shoot(tester, '02_start');

      // 3 Rechenaufgabe mit gewählter Antwort (im echten Testrahmen)
      await tester.tap(find.byKey(const ValueKey('school-test-start')));
      await settleIq(tester);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const ValueKey('school-test-choice-0')));
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('school-test-next')));
        await settleIq(tester);
      }
      await tester.tap(find.byKey(const ValueKey('school-test-choice-1')));
      await settleIq(tester);
      await shoot(tester, '03_aufgabe_rechnen');

      // 4 Leseaufgabe mit Lesetext
      final readingPaper = const SchoolTestBuilder().build(reading, seed: 3);
      final withPassage = readingPaper.items
          .indexWhere((item) => item.passage.length > 40);
      await tester.pumpWidget(frame(page(SchoolQuestionView(
        key: const ValueKey('reading'),
        paper: readingPaper,
        index: withPassage < 0 ? 0 : withPassage,
        haptics: false,
        onSubmit: (_, __) {},
        onBack: () {},
      ))));
      await settleIq(tester);
      await shoot(tester, '04_aufgabe_lesen');

      // 5 Rückmeldung für das Kind
      await tester.pumpWidget(frame(page(SchoolChildResultView(
        key: const ValueKey('result'),
        result: _result(math, wrong: {9, 11, 13, 14}),
        reduceMotion: true,
        onDone: () {},
        onPractice: (_, __) {},
        onReview: () {},
        onReadAloud: (_) {},
      ))));
      await settleIq(tester);
      await shoot(tester, '05_rueckmeldung_kind');

      // 6 Rückmeldung bei einem schwachen Ergebnis
      await tester.pumpWidget(frame(page(SchoolChildResultView(
        key: const ValueKey('result-weak'),
        result: _result(math, wrong: {1, 3, 4, 5, 6, 8, 9, 10, 11, 12, 13, 14}),
        reduceMotion: true,
        onDone: () {},
        onPractice: (_, __) {},
        onReview: () {},
        onReadAloud: (_) {},
      ))));
      await settleIq(tester);
      await shoot(tester, '06_rueckmeldung_kind_schwach');

      // 7 Elternbereich
      await tester.pumpWidget(frame(Scaffold(
        backgroundColor: const Color(0xFF03193F),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: ParentSchoolTestsCard(appState: app),
        ),
      )));
      await settleIq(tester);
      await shoot(tester, '07_eltern_noten');

      // 8 Elternbereich, leer
      await resetIqEnvironment();
      await tester.pumpWidget(frame(Scaffold(
        key: const ValueKey('empty'),
        backgroundColor: const Color(0xFF03193F),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: ParentSchoolTestsCard(
              key: const ValueKey('empty-card'), appState: app),
        ),
      )));
      await settleIq(tester);
      await shoot(tester, '08_eltern_leer');
      expect(tester.takeException(), isNull);
    });
  }
}
