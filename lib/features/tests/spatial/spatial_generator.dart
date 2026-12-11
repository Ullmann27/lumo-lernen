import 'dart:math';

import 'spatial_model.dart';

/// Erzeugt die Rätsel des Holo-Denktests. Jedes Rätsel hat genau eine
/// richtige Antwort; die Stufen 1 bis 6 werden schrittweise schwerer.
class SpatialPuzzleGenerator {
  SpatialPuzzleGenerator(this._random);

  final Random _random;

  static const maxLevel = SpatialTestResult.maxLevel;
  static const optionCount = 4;

  static final List<SpatialNet> _hexominoes = SpatialNet.free(6);

  /// Die elf Würfelnetze.
  static final List<SpatialNet> cubeNets =
      List.unmodifiable(_hexominoes.where((n) => n.foldsToCube));

  /// Flächen aus sechs Quadraten, die kein Würfel werden.
  static final List<SpatialNet> nonNets =
      List.unmodifiable(_hexominoes.where((n) => !n.foldsToCube));

  static final List<SpatialNet> _otherSizes = List.unmodifiable(
      [...SpatialNet.free(4), ...SpatialNet.free(5), ...SpatialNet.free(7)]);

  SpatialPuzzle generate(SpatialArea area, int level, String id) {
    final l = level.clamp(1, maxLevel);
    return switch (area) {
      SpatialArea.count => _count(l, id),
      SpatialArea.views => _views(l, id),
      SpatialArea.rotate => _rotate(l, id),
      SpatialArea.nets => _nets(l, id),
      SpatialArea.mirror => _mirror(l, id),
      SpatialArea.memory => _memory(l, id),
    };
  }

  // ------------------------------------------------------------ Bauten

  /// Zufälliger, zusammenhängender und eindeutig lesbarer Bau.
  VoxelBuild _build({
    required int width,
    required int depth,
    required int maxHeight,
    required int minCount,
    required int maxCount,
    int minHidden = 0,
    int maxHidden = 99,
    bool Function(VoxelBuild)? where,
  }) {
    for (var attempt = 0; attempt < 4000; attempt++) {
      final target = minCount + _random.nextInt(maxCount - minCount + 1);
      final grid = [
        for (var y = 0; y < depth; y++) List<int>.filled(width, 0),
      ];
      // Hinten beginnen, damit der Bau zum Betrachter hin abfällt.
      var x = _random.nextInt(width), y = _random.nextInt((depth + 1) ~/ 2);
      grid[y][x] = 1;
      var placed = 1;
      var guard = 0;
      while (placed < target && guard++ < 400) {
        final cells = [
          for (var yy = 0; yy < depth; yy++)
            for (var xx = 0; xx < width; xx++)
              if (grid[yy][xx] > 0) (xx, yy),
        ];
        final (cx, cy) = cells[_random.nextInt(cells.length)];
        if (_random.nextInt(5) < 2 && grid[cy][cx] < maxHeight) {
          grid[cy][cx]++;
          placed++;
          continue;
        }
        final d = const [(1, 0), (-1, 0), (0, 1), (0, -1)][_random.nextInt(4)];
        x = cx + d.$1;
        y = cy + d.$2;
        if (x < 0 || y < 0 || x >= width || y >= depth) continue;
        if (grid[y][x] >= maxHeight) continue;
        grid[y][x]++;
        placed++;
      }
      final build = VoxelBuild(grid).trimmed();
      if (build.count < minCount || build.count > maxCount) continue;
      if (!build.connected || !build.readable) continue;
      final hidden = build.hiddenCount;
      if (hidden < minHidden || hidden > maxHidden) continue;
      if (where != null && !where(build)) continue;
      return build;
    }
    throw StateError('Kein passender Bau gefunden.');
  }

  /// Ein Würfel versetzt, dazu oder weg – bleibt lesbar und zusammenhängend.
  List<VoxelBuild> _variants(VoxelBuild base, {required int maxHeight}) {
    // Rand dazu, damit ein Würfel auch außen angesetzt werden kann.
    final padded = VoxelBuild([
      List<int>.filled(base.width + 2, 0),
      for (final row in base.heights) [0, ...row, 0],
      List<int>.filled(base.width + 2, 0),
    ]);
    final out = <String, VoxelBuild>{};
    void offer(VoxelBuild candidate) {
      final trimmed = candidate.trimmed();
      if (trimmed.count < 2 || !trimmed.connected || !trimmed.readable) return;
      if (trimmed.width > 4 || trimmed.depth > 4) return;
      if (trimmed.key == base.key) return;
      out.putIfAbsent(trimmed.key, () => trimmed);
    }

    final cells = [
      for (var y = 0; y < padded.depth; y++)
        for (var x = 0; x < padded.width; x++) (x, y),
    ];
    for (final (x, y) in cells) {
      final h = padded.at(x, y);
      if (h > 0) {
        final removed = padded.withHeight(x, y, h - 1);
        offer(removed);
        for (final (tx, ty) in cells) {
          if (tx == x && ty == y) continue;
          final th = removed.at(tx, ty);
          if (th >= maxHeight) continue;
          offer(removed.withHeight(tx, ty, th + 1));
        }
      }
      if (h < maxHeight) offer(padded.withHeight(x, y, h + 1));
    }
    return out.values.toList();
  }

  ({int w, int d, int h, int min, int max}) _size(int level) => switch (level) {
        1 => (w: 3, d: 2, h: 1, min: 3, max: 4),
        2 => (w: 3, d: 2, h: 2, min: 4, max: 6),
        3 => (w: 3, d: 3, h: 2, min: 5, max: 8),
        4 => (w: 3, d: 3, h: 3, min: 7, max: 10),
        5 => (w: 3, d: 3, h: 3, min: 9, max: 13),
        _ => (w: 4, d: 3, h: 3, min: 11, max: 16),
      };

  // ------------------------------------------------------- Würfel zählen

  SpatialPuzzle _count(int level, String id) {
    final s = _size(level);
    final build = _build(
      width: s.w,
      depth: s.d,
      maxHeight: s.h,
      minCount: s.min,
      maxCount: s.max,
      minHidden: const [0, 0, 1, 1, 2, 3][level - 1],
      maxHidden: const [0, 1, 2, 3, 5, 8][level - 1],
    );
    final correct = build.count;
    final numbers = <int>{correct};
    final visible = correct - build.hiddenCount;
    if (visible != correct) numbers.add(visible);
    final steps = [1, -1, 2, -2, 3, -3]..shuffle(_random);
    for (final step in steps) {
      if (numbers.length >= optionCount) break;
      if (correct + step >= 1) numbers.add(correct + step);
    }
    final sorted = numbers.toList()..sort();
    return SpatialPuzzle(
      id: id,
      area: SpatialArea.count,
      level: level,
      prompt: level <= 2
          ? 'Wie viele Würfel sind es?'
          : 'Wie viele Würfel sind es? Denk auch an die versteckten.',
      build: build,
      options: [for (final n in sorted) SpatialOption.number(n)],
      answer: sorted.indexOf(correct),
    );
  }

  // ----------------------------------------------------------- Ansichten

  SpatialPuzzle _views(int level, String id) {
    final view = switch (level) {
      1 || 2 => SpatialView.top,
      3 || 4 => SpatialView.front,
      5 => SpatialView.side,
      _ => SpatialView.values[_random.nextInt(3)],
    };
    final s = _size(level < 3 ? level + 1 : level);
    for (var attempt = 0; attempt < 400; attempt++) {
      final build = _build(
        width: s.w,
        depth: s.d,
        maxHeight: view == SpatialView.top ? 2 : s.h,
        minCount: s.min,
        maxCount: s.max,
        where: (b) =>
            b.width >= 2 && b.depth >= 2 && (view == SpatialView.top || b.maxHeight >= 2),
      );
      final correct = build.view(view).trimmed();
      // Die Lösung darf nicht spiegelgleich sein, sonst wäre „seitenverkehrt“
      // keine echte Falle.
      final mirror = correct.mirroredH();
      if (mirror.key == correct.key) continue;
      final pool = <String, SpatialGrid>{};
      void offer(SpatialGrid raw) {
        final g = raw.trimmed();
        if (g.key != correct.key && g.filled > 0) pool.putIfAbsent(g.key, () => g);
      }

      final first = <SpatialGrid>[
        if (level >= 3) mirror,
        for (final other in SpatialView.values)
          if (other != view) build.view(other),
      ]..shuffle(_random);
      first.forEach(offer);
      final changed = <SpatialGrid>[];
      if (view == SpatialView.top) {
        for (var r = 0; r < correct.rows; r++) {
          for (var c = 0; c < correct.cols; c++) {
            changed.add(correct.withCell(r, c, correct.cells[r][c] > 0 ? 0 : 1));
          }
        }
      } else {
        final tops = [
          for (var c = 0; c < correct.cols; c++)
            [for (var r = 0; r < correct.rows; r++) correct.cells[r][c]]
                .fold(0, (a, b) => a + b),
        ];
        for (var c = 0; c < tops.length; c++) {
          for (final delta in const [1, -1]) {
            final next = [...tops]..[c] = tops[c] + delta;
            if (next[c] < 0 || next[c] > correct.rows) continue;
            changed.add(SpatialGrid.columns(next, correct.rows));
          }
        }
      }
      changed.shuffle(_random);
      final picked = <SpatialGrid>[];
      for (final g in [...pool.values]) {
        if (picked.length < 2) picked.add(g);
      }
      for (final raw in changed) {
        if (picked.length >= optionCount - 1) break;
        final g = raw.trimmed();
        if (g.key == correct.key || g.filled < 2) continue;
        if (picked.any((p) => p.key == g.key)) continue;
        picked.add(g);
      }
      if (picked.length < optionCount - 1) continue;
      final options = [correct, ...picked]..shuffle(_random);
      return SpatialPuzzle(
        id: id,
        area: SpatialArea.views,
        level: level,
        prompt: 'Wie sieht der Bau ${view.label} aus?',
        build: build,
        view: view,
        options: [for (final g in options) SpatialOption.grid(g)],
        answer: options.indexOf(correct),
      );
    }
    throw StateError('Keine Ansichts-Aufgabe gefunden.');
  }

  // -------------------------------------------------------------- Drehen

  SpatialPuzzle _rotate(int level, String id) {
    final s = _size(level);
    for (var attempt = 0; attempt < 400; attempt++) {
      final build = _build(
        width: s.w,
        depth: s.d,
        maxHeight: s.h,
        minCount: min(s.min, 8),
        maxCount: min(s.max, 10),
        where: (b) =>
            (level < 3 || b.chiral) &&
            b.rotated(1).key != b.key &&
            b.rotated(2).key != b.key,
      );
      final mirrorKey = build.mirrored().freeKey;
      final turns = [1, 2, 3]..shuffle(_random);
      VoxelBuild? correct;
      for (final q in turns) {
        final turned = build.rotated(q).trimmed();
        if (turned.readable && turned.key != build.key) {
          correct = turned;
          break;
        }
      }
      if (correct == null) continue;
      final wrong = <String, VoxelBuild>{};
      void offer(VoxelBuild candidate) {
        if (candidate.freeKey == build.freeKey) return;
        if (wrong.containsKey(candidate.freeKey)) return;
        final poses = [0, 1, 2, 3]..shuffle(_random);
        for (final q in poses) {
          final turned = candidate.rotated(q).trimmed();
          if (turned.readable) {
            wrong[candidate.freeKey] = turned;
            return;
          }
        }
      }

      // Ab Stufe 3 ist das Spiegelbild die wichtigste Falle.
      if (level >= 3) offer(build.mirrored());
      final variants = _variants(build, maxHeight: s.h)
          .where((v) => v.count == build.count)
          .toList()
        ..shuffle(_random);
      for (final v in variants) {
        if (wrong.length >= optionCount - 1) break;
        // Für die Jüngsten kein Spiegelbild als Falle.
        if (level < 3 && v.freeKey == mirrorKey) continue;
        offer(v);
      }
      if (wrong.length < optionCount - 1) continue;
      final options = [correct, ...wrong.values.take(optionCount - 1)]
        ..shuffle(_random);
      return SpatialPuzzle(
        id: id,
        area: SpatialArea.rotate,
        level: level,
        prompt: 'Welcher Bau ist derselbe, nur gedreht?',
        build: build,
        options: [for (final b in options) SpatialOption.build(b)],
        answer: options.indexOf(correct),
      );
    }
    throw StateError('Keine Dreh-Aufgabe gefunden.');
  }

  // --------------------------------------------------------- Würfelnetze

  SpatialNet _pose(SpatialNet net) {
    final poses = net.poses;
    return poses[_random.nextInt(poses.length)];
  }

  SpatialPuzzle _nets(int level, String id) {
    final nets = [...cubeNets]..shuffle(_random);
    final List<SpatialNet> options;
    final SpatialNet correct;
    final String prompt;
    if (level >= 5) {
      // Drei echte Netze, eines lässt sich nicht falten.
      final tricky = nonNets
          .where((n) => !n.hasBlock && n.longestLine <= (level >= 6 ? 4 : 5))
          .toList();
      correct = _pose(tricky[_random.nextInt(tricky.length)]);
      options = [correct, for (final n in nets.take(3)) _pose(n)];
      prompt = 'Drei Netze werden ein Würfel. Welches Netz wird KEIN Würfel?';
    } else {
      correct = _pose(nets.first);
      final List<SpatialNet> wrongPool = switch (level) {
        // Falsche Anzahl: Ein Würfel hat sechs Flächen.
        1 || 2 => _otherSizes
            .where((n) => level == 1 ? n.cells.length != 5 : n.cells.length != 4)
            .toList(),
        3 => nonNets.where((n) => n.hasBlock || n.longestLine >= 5).toList(),
        _ => nonNets.where((n) => !n.hasBlock).toList(),
      }
        ..shuffle(_random);
      options = [correct, for (final n in wrongPool.take(3)) _pose(n)];
      prompt = 'Welches Netz kannst du zu einem Würfel falten?';
    }
    options.shuffle(_random);
    return SpatialPuzzle(
      id: id,
      area: SpatialArea.nets,
      level: level,
      prompt: prompt,
      options: [for (final n in options) SpatialOption.net(n)],
      answer: options.indexOf(correct),
    );
  }

  // ------------------------------------------------------------ Spiegeln

  SpatialPuzzle _mirror(int level, String id) {
    final size = const [3, 3, 4, 4, 4, 5][level - 1];
    final filled = const [3, 4, 5, 6, 7, 9][level - 1];
    final colours = level >= 4 ? 2 : 1;
    final below = level >= 5 && (level == 5 || _random.nextBool());
    for (var attempt = 0; attempt < 2000; attempt++) {
      final cells = [for (var r = 0; r < size; r++) List<int>.filled(size, 0)];
      var placed = 0;
      while (placed < filled) {
        final r = _random.nextInt(size), c = _random.nextInt(size);
        if (cells[r][c] != 0) continue;
        cells[r][c] = 1 + _random.nextInt(colours);
        placed++;
      }
      final pattern = SpatialGrid(cells);
      final correct = below ? pattern.mirroredV() : pattern.mirroredH();
      final other = below ? pattern.mirroredH() : pattern.mirroredV();
      final keys = {correct.key, pattern.key, other.key, pattern.turned().key};
      if (keys.length < 4) continue;
      final wrong = <SpatialGrid>[pattern];
      final extra = [other, pattern.turned()]..shuffle(_random);
      wrong.add(extra.first);
      // Fast richtig: Spiegelbild mit einem verschobenen Feld.
      SpatialGrid? near;
      for (var tries = 0; tries < 200 && near == null; tries++) {
        final r = _random.nextInt(size), c = _random.nextInt(size);
        final r2 = _random.nextInt(size), c2 = _random.nextInt(size);
        if (correct.cells[r][c] == 0 || correct.cells[r2][c2] != 0) continue;
        final moved = correct
            .withCell(r2, c2, correct.cells[r][c])
            .withCell(r, c, 0);
        if (!keys.contains(moved.key)) near = moved;
      }
      if (near == null) continue;
      wrong.add(near);
      final options = [correct, ...wrong]..shuffle(_random);
      return SpatialPuzzle(
        id: id,
        area: SpatialArea.mirror,
        level: level,
        prompt: 'Welches Bild ist das Spiegelbild?',
        pattern: pattern,
        mirrorBelow: below,
        options: [for (final g in options) SpatialOption.grid(g)],
        answer: options.indexOf(correct),
      );
    }
    throw StateError('Keine Spiegel-Aufgabe gefunden.');
  }

  // ------------------------------------------------------ Bau-Gedächtnis

  SpatialPuzzle _memory(int level, String id) {
    final s = _size(level);
    for (var attempt = 0; attempt < 400; attempt++) {
      final build = _build(
        width: s.w,
        depth: s.d,
        maxHeight: s.h,
        minCount: min(s.min, 9),
        maxCount: min(s.max, 11),
      );
      final variants = _variants(build, maxHeight: s.h)..shuffle(_random);
      // Gleich viele Würfel zuerst: Zählen allein soll nicht reichen.
      final same = variants.where((v) => v.count == build.count).toList();
      final others = variants.where((v) => v.count != build.count).toList();
      final wrong = [...same.take(level >= 3 ? 3 : 1), ...others]
          .take(optionCount - 1)
          .toList();
      if (wrong.length < optionCount - 1) continue;
      final options = [build, ...wrong]..shuffle(_random);
      return SpatialPuzzle(
        id: id,
        area: SpatialArea.memory,
        level: level,
        prompt: 'Welchen Bau hast du dir gemerkt?',
        build: build,
        memorize: true,
        options: [for (final b in options) SpatialOption.build(b)],
        answer: options.indexOf(build),
      );
    }
    throw StateError('Keine Gedächtnis-Aufgabe gefunden.');
  }
}

/// Ablauf des Holo-Denktests: sechs Bereiche nacheinander, je [itemsPerArea]
/// Rätsel. Gelöst → eine Stufe schwerer, nicht gelöst → eine Stufe leichter.
class SpatialTestSession {
  SpatialTestSession({required int grade, int? seed, this.itemsPerArea = 3})
      : grade = grade.clamp(1, 4),
        seed = seed ?? DateTime.now().microsecondsSinceEpoch & 0x7fffffff {
    _generator = SpatialPuzzleGenerator(Random(this.seed));
    for (final area in SpatialArea.values) {
      _levels[area] = startLevelFor(this.grade);
    }
    _current = _generate();
  }

  static const version = 'lumo-holo-denktest-v1-2026-12-10';

  final int grade;
  final int seed;
  final int itemsPerArea;
  late final SpatialPuzzleGenerator _generator;
  final Map<SpatialArea, int> _levels = {};
  final List<SpatialItemRecord> _records = [];
  int _index = 0;
  late SpatialPuzzle _current;

  /// Startstufe nach Schulstufe: 1. Klasse → 1, 4. Klasse → 4.
  static int startLevelFor(int grade) => grade.clamp(1, 4);

  int get totalItems => SpatialArea.values.length * itemsPerArea;
  int get index => _index;
  bool get finished => _index >= totalItems;
  SpatialPuzzle get current => _current;
  SpatialArea get area => SpatialArea.values[
      (_index ~/ itemsPerArea).clamp(0, SpatialArea.values.length - 1)];
  List<SpatialItemRecord> get records => List.unmodifiable(_records);

  bool answer(int choice, {required int durationMs, int? expectedIndex}) {
    if (finished) throw StateError('Der Test ist schon fertig.');
    if (expectedIndex != null && expectedIndex != _index) {
      throw StateError('Diese Antwort gehört zu einem früheren Rätsel.');
    }
    final puzzle = _current;
    if (choice < 0 || choice >= puzzle.options.length) {
      throw ArgumentError.value(choice, 'choice', 'Ungültige Antwort');
    }
    final correct = puzzle.isCorrect(choice);
    _records.add(SpatialItemRecord(
      puzzleId: puzzle.id,
      area: puzzle.area,
      level: puzzle.level,
      correct: correct,
      durationMs: durationMs.clamp(0, 3600000),
      given: puzzle.describe(choice),
      expected: puzzle.describe(puzzle.answer),
    ));
    final level = _levels[puzzle.area]!;
    _levels[puzzle.area] =
        (correct ? level + 1 : level - 1).clamp(1, SpatialPuzzleGenerator.maxLevel);
    _index++;
    if (!finished) _current = _generate();
    return correct;
  }

  SpatialTestResult result({
    required String id,
    required String studentId,
    required DateTime finishedAt,
    required int durationMs,
  }) =>
      SpatialTestResult(
        id: id,
        studentId: studentId,
        grade: grade,
        version: version,
        seed: seed,
        finishedAt: finishedAt,
        durationMs: durationMs.clamp(0, 86400000),
        items: List.unmodifiable(_records),
      );

  SpatialPuzzle _generate() {
    final area = this.area;
    return _generator.generate(
      area,
      _levels[area]!,
      'holo_${area.name}_${_index % itemsPerArea + 1}',
    );
  }
}
