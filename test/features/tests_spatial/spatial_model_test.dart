import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/tests/spatial/spatial_generator.dart';
import 'package:lumo_lernen/features/tests/spatial/spatial_model.dart';

void main() {
  group('Würfelbau', () {
    test('zählt Würfel und findet verdeckte', () {
      // Hinten ein Turm aus zwei, davor und daneben je ein Würfel.
      final build = VoxelBuild([
        [2, 1],
        [1, 0],
      ]);
      expect(build.count, 4);
      expect(build.readable, isTrue);
      // Der untere Würfel des Turms hat rechts, vorne und oben Nachbarn.
      expect(build.hiddenCount, 1);
      expect(VoxelBuild([[1, 1, 1]]).hiddenCount, 0);
    });

    test('hohe Türme vorne verdecken den Würfel dahinter – nicht lesbar', () {
      final build = VoxelBuild([
        [1, 3],
        [3, 3],
      ]);
      expect(build.readable, isFalse);
      // Fällt der Bau nach vorne ab, sieht man jede Deckfläche.
      expect(
          VoxelBuild([
            [3, 2],
            [2, 1],
          ]).readable,
          isTrue);
    });

    test('im Schrägbild fällt kein Nachbarwürfel genau auf einen anderen', () {
      // Ein Würfel schräg davor darf nicht wie ein Würfel obendrauf aussehen.
      const ax = VoxelBuild.axisX, ay = VoxelBuild.axisY, az = VoxelBuild.axisZ;
      for (var x = -3; x <= 3; x++) {
        for (var y = -3; y <= 3; y++) {
          for (var z = -2; z <= 2; z++) {
            if (x == 0 && y == 0 && z == 0) continue;
            final dx = x * ax.$1 + y * ay.$1 + z * az.$1;
            final dy = x * ax.$2 + y * ay.$2 + z * az.$2;
            expect(dx * dx + dy * dy, greaterThan(.04), reason: '$x $y $z');
          }
        }
      }
    });

    test('Ansichten von oben, vorne und rechts', () {
      final build = VoxelBuild([
        [3, 1, 0],
        [1, 0, 0],
      ]);
      expect(build.view(SpatialView.top).cells, [
        [1, 1, 0],
        [1, 0, 0],
      ]);
      // Von vorne: links der hohe Turm, in der Mitte ein Würfel.
      expect(build.view(SpatialView.front).cells, [
        [1, 0, 0],
        [1, 0, 0],
        [1, 1, 0],
      ]);
      // Von rechts: vorne (links im Bild) ein Würfel, hinten der Turm.
      expect(build.view(SpatialView.side).cells, [
        [0, 1],
        [0, 1],
        [1, 1],
      ]);
    });

    test('vier Vierteldrehungen ergeben wieder den Bau', () {
      final build = VoxelBuild([
        [2, 1, 0],
        [1, 0, 0],
      ]);
      expect(build.rotated(4).key, build.key);
      expect(build.rotated(1).key, isNot(build.key));
      expect(build.rotated(1).count, build.count);
      expect(build.rotated(3).freeKey, build.freeKey);
      expect(
          VoxelBuild([
            [1, 1, 1],
            [1, 0, 0],
          ]).chiral,
          isTrue);
      expect(
          VoxelBuild([
            [1, 1, 1],
            [0, 1, 0],
          ]).chiral,
          isFalse);
    });
  });

  group('Würfelnetze', () {
    test('von 35 Flächen aus sechs Quadraten sind genau 11 Würfelnetze', () {
      expect(SpatialNet.free(6), hasLength(35));
      expect(SpatialPuzzleGenerator.cubeNets, hasLength(11));
      expect(SpatialPuzzleGenerator.nonNets, hasLength(24));
      expect(SpatialPuzzleGenerator.cubeNets.any((n) => n.hasBlock), isFalse);
    });

    test('bekannte Netze und Nicht-Netze', () {
      // Kreuz
      expect(
          SpatialNet(const [(1, 0), (0, 1), (1, 1), (2, 1), (1, 2), (1, 3)])
              .foldsToCube,
          isTrue);
      // Treppe 2-2-2
      expect(
          SpatialNet(const [(0, 0), (1, 0), (1, 1), (2, 1), (2, 2), (3, 2)])
              .foldsToCube,
          isTrue);
      // Sechs in einer Reihe
      expect(SpatialNet([for (var i = 0; i < 6; i++) (i, 0)]).foldsToCube,
          isFalse);
      // Rechteck 2×3
      expect(
          SpatialNet([
            for (var x = 0; x < 3; x++)
              for (var y = 0; y < 2; y++) (x, y)
          ]).foldsToCube,
          isFalse);
      // Vier in einer Reihe, beide Zusatzflächen auf derselben Seite
      expect(
          SpatialNet(const [(0, 1), (1, 1), (2, 1), (3, 1), (0, 0), (1, 0)])
              .foldsToCube,
          isFalse);
    });
  });

  group('Rätsel', () {
    test('jedes Rätsel hat genau eine Lösung und vier verschiedene Antworten',
        () {
      for (var seed = 1; seed <= 40; seed++) {
        final generator = SpatialPuzzleGenerator(Random(seed));
        for (final area in SpatialArea.values) {
          for (var level = 1; level <= SpatialPuzzleGenerator.maxLevel; level++) {
            final p = generator.generate(area, level, 't');
            final reason = '${area.name} Stufe $level Seed $seed';
            expect(p.options, hasLength(4), reason: reason);
            expect(p.options.map((o) => o.key).toSet(), hasLength(4),
                reason: reason);
            expect(p.answer, inInclusiveRange(0, 3), reason: reason);
            expect(p.prompt, isNotEmpty);
            final right = p.options[p.answer];
            switch (area) {
              case SpatialArea.count:
                expect(right.number, p.build!.count, reason: reason);
                expect(p.build!.readable, isTrue, reason: reason);
                if (level <= 1) expect(p.build!.hiddenCount, 0);
                if (level >= 3) {
                  expect(p.build!.hiddenCount, greaterThan(0), reason: reason);
                }
              case SpatialArea.views:
                expect(right.grid!.key, p.build!.view(p.view!).trimmed().key,
                    reason: reason);
                expect(p.build!.readable, isTrue, reason: reason);
              case SpatialArea.rotate:
                for (var i = 0; i < 4; i++) {
                  final b = p.options[i].build!;
                  expect(b.readable, isTrue, reason: reason);
                  expect(b.freeKey == p.build!.freeKey, i == p.answer,
                      reason: reason);
                }
                expect(right.build!.key, isNot(p.build!.key), reason: reason);
              case SpatialArea.nets:
                final folds =
                    p.options.map((o) => o.net!.foldsToCube).toList();
                if (level >= 5) {
                  expect(folds.where((f) => !f), hasLength(1), reason: reason);
                  expect(folds[p.answer], isFalse, reason: reason);
                } else {
                  expect(folds.where((f) => f), hasLength(1), reason: reason);
                  expect(folds[p.answer], isTrue, reason: reason);
                }
              case SpatialArea.mirror:
                final want = p.mirrorBelow
                    ? p.pattern!.mirroredV()
                    : p.pattern!.mirroredH();
                expect(right.grid!.key, want.key, reason: reason);
              case SpatialArea.memory:
                expect(p.memorize, isTrue);
                expect(right.build!.key, p.build!.key, reason: reason);
                for (final o in p.options) {
                  expect(o.build!.readable, isTrue, reason: reason);
                }
            }
          }
        }
      }
    });

    test('gleicher Seed ergibt denselben Test', () {
      final a = SpatialTestSession(grade: 2, seed: 7);
      final b = SpatialTestSession(grade: 2, seed: 7);
      while (!a.finished) {
        expect(a.current.prompt, b.current.prompt);
        expect(a.current.options.map((o) => o.key).toList(),
            b.current.options.map((o) => o.key).toList());
        a.answer(a.current.answer, durationMs: 1);
        b.answer(b.current.answer, durationMs: 1);
      }
      expect(b.finished, isTrue);
    });

    test('18 Rätsel, Stufe steigt und fällt, Denkpunkte = Summe der Stufen',
        () {
      final session = SpatialTestSession(grade: 3, seed: 11);
      expect(session.totalItems, 18);
      expect(SpatialTestSession.startLevelFor(1), 1);
      expect(SpatialTestSession.startLevelFor(4), 4);
      final levels = <int>[];
      var i = 0;
      while (!session.finished) {
        final p = session.current;
        levels.add(p.level);
        // Erster Bereich: alles richtig. Danach: alles falsch.
        final right = i < 3;
        session.answer(right ? p.answer : (p.answer + 1) % 4,
            durationMs: 1000, expectedIndex: i);
        i++;
      }
      expect(levels.sublist(0, 3), [3, 4, 5]);
      expect(levels.sublist(3, 6), [3, 2, 1]);
      final result = session.result(
          id: 'r1',
          studentId: 's',
          finishedAt: DateTime(2026, 12, 10),
          durationMs: 60000);
      expect(result.thinkingPoints, 3 + 4 + 5);
      expect(result.solved, 3);
      expect(result.total, 18);
      final scores = result.areaScores;
      expect(scores, hasLength(6));
      expect(scores.first.strong, isTrue);
      expect(scores.first.bestLevel, 5);
      expect(scores[1].weak, isTrue);
      final copy = SpatialTestResult.fromJson(result.toJson());
      expect(copy, isNotNull);
      expect(copy!.thinkingPoints, result.thinkingPoints);
      expect(copy.items, hasLength(18));
      expect(() => session.answer(0, durationMs: 1), throwsStateError);
    });

    test('beschädigte Daten werden nicht als Ergebnis gelesen', () {
      expect(SpatialTestResult.fromJson('x'), isNull);
      expect(SpatialTestResult.fromJson({'id': 'a'}), isNull);
      expect(
          SpatialTestResult.fromJson({
            'id': 'a',
            'studentId': 's',
            'grade': 2,
            'version': 'v',
            'seed': 1,
            'finishedAt': '2026-12-10T10:00:00.000',
            'durationMs': 1,
            'items': [
              {'area': 'unbekannt'}
            ],
          }),
          isNull);
    });
  });
}
