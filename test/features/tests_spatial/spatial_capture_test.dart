// Bildprüfung des Holo-Denktests: schreibt die echten Ansichten als PNG.
//
// Zielordner: Umgebungsvariable LUMO_CAPTURE_DIR, sonst build/lumo_captures.
// Die Bilder sind unbearbeitete Aufnahmen des Widget-Baums und dienen der
// Sichtprüfung; sie ersetzen keine Prüfung auf einem Gerät.
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/features/tests/spatial/spatial_cards.dart';
import 'package:lumo_lernen/features/tests/spatial/spatial_generator.dart';
import 'package:lumo_lernen/features/tests/spatial/spatial_model.dart';
import 'package:lumo_lernen/features/tests/spatial/spatial_repository.dart';
import 'package:lumo_lernen/features/tests/spatial/spatial_test_screen.dart';
import 'package:lumo_lernen/widgets/design/lumo_motion.dart';
import 'package:lumo_lernen/widgets/holo/lumo_holo.dart';

import '../../helpers/lumo_capture.dart';
import '../../iq/iq_test_support.dart';

const _sizes = <String, Size>{
  '412x915': Size(412, 915),
  '720x1280': Size(720, 1280),
};

final _dir = Platform.environment['LUMO_CAPTURE_DIR'] ??
    'build/lumo_captures/holo_denktest';

SpatialTestResult _result(int solvedAreas, int day, String id) {
  final session = SpatialTestSession(grade: 2, seed: 5);
  var i = 0;
  while (!session.finished) {
    final p = session.current;
    final right = i ~/ 3 < solvedAreas || i % 3 == 0;
    session.answer(right ? p.answer : (p.answer + 1) % 4, durationMs: 900);
    i++;
  }
  return session.result(
    id: id,
    studentId: iqTestStudentId,
    finishedAt: DateTime(2026, 12, day, 15),
    durationMs: 11 * 60000,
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
        body: LumoHoloBackdrop(
          reduceMotion: true,
          child: SafeArea(child: child),
        ),
      );

  for (final entry in _sizes.entries) {
    final name = entry.key;
    Future<void> shoot(WidgetTester tester, String file) =>
        captureLumoBoundary(tester, boundary, '$_dir/${file}_$name.png');

    testWidgets('Aufnahmen Holo-Denktest $name', (tester) async {
      await tester.binding.setSurfaceSize(entry.value);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final app = iqTestApp();
      addTearDown(app.dispose);

      // 1 Startseite
      await tester.pumpWidget(frame(SpatialTestScreen(appState: app, seed: 4)));
      await settleIq(tester);
      await shoot(tester, '01_start');

      // 2–9 Aufgabenarten
      const shots = <(String, SpatialArea, int, int)>[
        ('02_zaehlen_leicht', SpatialArea.count, 1, 3),
        ('03_zaehlen_versteckt', SpatialArea.count, 4, 8),
        ('04_ansicht_oben', SpatialArea.views, 2, 5),
        ('05_ansicht_vorne', SpatialArea.views, 4, 6),
        ('06_ansicht_rechts', SpatialArea.views, 5, 2),
        ('07_drehen', SpatialArea.rotate, 3, 9),
        ('08_netze', SpatialArea.nets, 3, 4),
        ('09_netze_kein_wuerfel', SpatialArea.nets, 5, 4),
        ('10_spiegeln', SpatialArea.mirror, 3, 7),
        ('11_spiegeln_unten', SpatialArea.mirror, 5, 7),
        ('12_gedaechtnis_merken', SpatialArea.memory, 3, 1),
      ];
      for (final (file, area, level, seed) in shots) {
        final puzzle =
            SpatialPuzzleGenerator(Random(seed)).generate(area, level, file);
        await tester.pumpWidget(frame(page(SpatialQuestionView(
          key: ValueKey(file),
          puzzle: puzzle,
          index: area.index * 3 + 1,
          total: 18,
          perArea: 3,
          reduceMotion: true,
          haptics: false,
          onSubmit: (_, __) {},
          onBack: () {},
        ))));
        await settleIq(tester);
        if (!puzzle.memorize) {
          // Die richtige Antwort ist markiert – so lässt sich das Bild prüfen.
          final right = find.byKey(ValueKey('holo-option-${puzzle.answer}'));
          await tester.ensureVisible(right);
          await tester.tap(right);
          await settleIq(tester);
        }
        await shoot(tester, file);
        if (puzzle.memorize) {
          await tester.tap(find.byKey(const ValueKey('holo-memory-ready')));
          await settleIq(tester);
          await shoot(tester, '13_gedaechtnis_waehlen');
        }
      }

      // 14 Rückmeldung für das Kind
      await tester.pumpWidget(frame(page(SpatialChildResultView(
        result: _result(3, 9, 'c'),
        reduceMotion: true,
        onReadAloud: (_) {},
        onDone: () {},
      ))));
      await settleIq(tester);
      await shoot(tester, '14_rueckmeldung_kind');

      // 15 Elternbereich
      await tester.runAsync(() async {
        const repo = SpatialTestRepository();
        await repo.save(_result(1, 2, 'a'));
        await repo.save(_result(3, 9, 'c'));
      });
      await tester.pumpWidget(frame(Scaffold(
        backgroundColor: const Color(0xFF03193F),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: ParentThinkingProfileCard(appState: app),
        ),
      )));
      await settleIq(tester);
      await shoot(tester, '15_eltern_profil');
    });
  }
}
