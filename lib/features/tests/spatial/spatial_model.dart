/// Lumo Holo-Denktest: räumliches Denken mit Würfelbauten, Ansichten,
/// Drehungen, Würfelnetzen, Spiegelbildern und einem Bau-Gedächtnis.
///
/// Reines Dart ohne Flutter, damit Regeln und Lösungen prüfbar bleiben.
library;

/// Die sechs Bereiche des Holo-Denktests.
enum SpatialArea { count, views, rotate, nets, mirror, memory }

extension SpatialAreaText on SpatialArea {
  /// Kurzer Titel für Kind und Eltern.
  String get title => switch (this) {
        SpatialArea.count => 'Würfel zählen',
        SpatialArea.views => 'Ansichten',
        SpatialArea.rotate => 'Drehen',
        SpatialArea.nets => 'Würfelnetze',
        SpatialArea.mirror => 'Spiegeln',
        SpatialArea.memory => 'Bau-Gedächtnis',
      };

  /// Was der Bereich übt – für die Eltern.
  String get skill => switch (this) {
        SpatialArea.count =>
          'Würfelbauten erfassen und verdeckte Würfel mitdenken',
        SpatialArea.views => 'einen Bau von oben, vorne und der Seite sehen',
        SpatialArea.rotate => 'gedrehte Körper im Kopf wiedererkennen',
        SpatialArea.nets => 'Flächen in Gedanken zu einem Würfel falten',
        SpatialArea.mirror => 'Muster an einer Spiegelachse spiegeln',
        SpatialArea.memory => 'einen Bau einprägen und wiedererkennen',
      };

  /// Stärke in Worten – für das Kind.
  String get strength => switch (this) {
        SpatialArea.count => 'Du findest auch versteckte Würfel.',
        SpatialArea.views => 'Du kannst dir einen Bau von allen Seiten vorstellen.',
        SpatialArea.rotate => 'Du drehst Körper im Kopf.',
        SpatialArea.nets => 'Du faltest Netze in Gedanken zu einem Würfel.',
        SpatialArea.mirror => 'Du erkennst Spiegelbilder genau.',
        SpatialArea.memory => 'Du merkst dir Bauwerke sehr gut.',
      };

  /// Übungstipp ohne Bildschirm – für Kind und Eltern.
  String get tip => switch (this) {
        SpatialArea.count =>
          'Baue den Bau mit echten Würfeln nach und zähle Schicht für Schicht.',
        SpatialArea.views =>
          'Stell einen Bau auf den Tisch und schau von oben, vorne und der Seite.',
        SpatialArea.rotate =>
          'Dreh einen Bau aus Steckwürfeln langsam und beschreibe, was du siehst.',
        SpatialArea.nets =>
          'Schneide ein Würfelnetz aus Papier aus und falte es.',
        SpatialArea.mirror =>
          'Lege ein Muster und halte einen kleinen Spiegel daneben.',
        SpatialArea.memory =>
          'Schau einen Bau kurz an, deck ihn zu und baue ihn aus dem Kopf nach.',
      };
}

/// Blickrichtung einer Ansicht.
enum SpatialView { top, front, side }

extension SpatialViewText on SpatialView {
  String get label => switch (this) {
        SpatialView.top => 'von oben',
        SpatialView.front => 'von vorne',
        SpatialView.side => 'von rechts',
      };
}

/// Würfelbau als Höhenkarte: `heights[y][x]` Würfel stehen übereinander.
/// Kein Würfel schwebt. `y` wächst nach vorne, `x` nach rechts.
///
/// Dargestellt wird der Bau schräg von vorne rechts oben. Man sieht also
/// Deckflächen, die vordere Seite (+y) und die rechte Seite (+x).
class VoxelBuild {
  VoxelBuild(List<List<int>> heights)
      : heights = List.unmodifiable(
            [for (final row in heights) List<int>.unmodifiable(row)]) {
    if (heights.isEmpty || heights.first.isEmpty) {
      throw ArgumentError('Ein Bau braucht mindestens ein Feld.');
    }
    if (heights.any((r) => r.length != heights.first.length)) {
      throw ArgumentError('Alle Reihen müssen gleich lang sein.');
    }
    if (heights.any((r) => r.any((h) => h < 0))) {
      throw ArgumentError('Höhen dürfen nicht negativ sein.');
    }
  }

  final List<List<int>> heights;

  int get width => heights.first.length;
  int get depth => heights.length;
  int get maxHeight =>
      heights.fold(0, (m, r) => r.fold(m, (n, h) => h > n ? h : n));
  int get count => heights.fold(0, (s, r) => r.fold(s, (t, h) => t + h));

  int at(int x, int y) =>
      x < 0 || y < 0 || x >= width || y >= depth ? 0 : heights[y][x];

  bool filled(int x, int y, int z) => z >= 0 && z < at(x, y);

  /// Um Vierteldrehungen im Uhrzeigersinn gedreht (von oben gesehen).
  VoxelBuild rotated([int quarters = 1]) {
    var grid = heights;
    for (var i = 0; i < quarters % 4; i++) {
      final d = grid.length, w = grid.first.length;
      grid = [
        for (var y = 0; y < w; y++) [for (var x = 0; x < d; x++) grid[d - 1 - x][y]],
      ];
    }
    return VoxelBuild(grid);
  }

  /// Links und rechts vertauscht.
  VoxelBuild mirrored() =>
      VoxelBuild([for (final row in heights) row.reversed.toList()]);

  /// Ohne leere Ränder.
  VoxelBuild trimmed() {
    var x0 = width, x1 = -1, y0 = depth, y1 = -1;
    for (var y = 0; y < depth; y++) {
      for (var x = 0; x < width; x++) {
        if (heights[y][x] > 0) {
          if (x < x0) x0 = x;
          if (x > x1) x1 = x;
          if (y < y0) y0 = y;
          if (y > y1) y1 = y;
        }
      }
    }
    if (x1 < 0) {
      return VoxelBuild(const [
        [0]
      ]);
    }
    return VoxelBuild([
      for (var y = y0; y <= y1; y++) heights[y].sublist(x0, x1 + 1),
    ]);
  }

  VoxelBuild withHeight(int x, int y, int h) => VoxelBuild([
        for (var yy = 0; yy < depth; yy++)
          [
            for (var xx = 0; xx < width; xx++)
              xx == x && yy == y ? h : heights[yy][xx],
          ],
      ]);

  /// Schlüssel in genau dieser Lage (ohne leere Ränder).
  String get key => trimmed().heights.map((r) => r.join(',')).join('/');

  /// Schlüssel unabhängig von der Drehung um die Hochachse.
  String get freeKey {
    var best = key;
    for (var q = 1; q < 4; q++) {
      final k = rotated(q).key;
      if (k.compareTo(best) < 0) best = k;
    }
    return best;
  }

  /// Spiegelbild ist durch Drehen nicht erreichbar.
  bool get chiral => mirrored().freeKey != freeKey;

  /// Alle Felder hängen über Kanten zusammen.
  bool get connected {
    final cells = <(int, int)>[
      for (var y = 0; y < depth; y++)
        for (var x = 0; x < width; x++)
          if (heights[y][x] > 0) (x, y),
    ];
    if (cells.isEmpty) return false;
    final seen = {cells.first};
    final open = [cells.first];
    while (open.isNotEmpty) {
      final (x, y) = open.removeLast();
      for (final n in [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]) {
        if (at(n.$1, n.$2) > 0 && seen.add(n)) open.add(n);
      }
    }
    return seen.length == cells.length;
  }

  // Schrägbild (Parallelprojektion): So liegen die drei Achsen auf dem Bild.
  // Bewusst keine gleichseitige Isometrie – dort sähe ein Würfel schräg
  // dahinter genauso aus wie ein Würfel obendrauf.
  static const axisX = (0.92, 0.26);
  static const axisY = (-0.55, 0.55);
  static const axisZ = (0.0, -1.0);

  /// Richtung zum Betrachter: Punkte auf dieser Geraden fallen im Bild
  /// zusammen (vx·axisX + 1·axisY + vz·axisZ = 0).
  static const _toViewer = (0.55 / 0.92, 1.0, 0.55 / 0.92 * 0.26 + 0.55);

  /// Ist der Punkt im Schrägbild zu sehen (kein Würfel davor)?
  bool _free(double px, double py, double pz) {
    final limit = (width + depth + maxHeight + 1) * 1.5;
    for (var t = .02; t < limit; t += .05) {
      final x = px + t * _toViewer.$1;
      final y = py + t * _toViewer.$2;
      final z = pz + t * _toViewer.$3;
      if (x >= width || y >= depth || z >= maxHeight) break;
      if (filled(x.floor(), y.floor(), z.floor())) return false;
    }
    return true;
  }

  static const _samples = [1 / 6, 1 / 2, 5 / 6];

  /// Sichtbare Messpunkte (von 9) auf der Deckfläche eines Würfels.
  int _topSeen(int x, int y, int z) {
    var seen = 0;
    for (final a in _samples) {
      for (final b in _samples) {
        if (_free(x + a, y + b, z + 1.0)) seen++;
      }
    }
    return seen;
  }

  bool _cubeVisible(int x, int y, int z) {
    if (_topSeen(x, y, z) > 0) return true;
    for (final a in _samples) {
      for (final b in _samples) {
        if (_free(x + 1.0, y + a, z + b)) return true;
        if (_free(x + a, y + 1.0, z + b)) return true;
      }
    }
    return false;
  }

  /// Würfel, von denen im Schrägbild keine Fläche zu sehen ist.
  int get hiddenCount {
    var hidden = 0;
    for (var y = 0; y < depth; y++) {
      for (var x = 0; x < width; x++) {
        for (var z = 0; z < heights[y][x]; z++) {
          if (!_cubeVisible(x, y, z)) hidden++;
        }
      }
    }
    return hidden;
  }

  /// Gut lesbar: Von jedem Turm sind mindestens zwei Drittel der Deckfläche
  /// zu sehen. Verdeckt sind dann nur Würfel, die sichtbare Würfel tragen
  /// oder hinter ihnen in der Reihe stehen.
  bool get readable {
    for (var y = 0; y < depth; y++) {
      for (var x = 0; x < width; x++) {
        final h = heights[y][x];
        if (h > 0 && _topSeen(x, y, h - 1) < 6) return false;
      }
    }
    return true;
  }

  /// Ansicht als Raster (Zeilen von oben nach unten, 1 = Würfel zu sehen).
  SpatialGrid view(SpatialView view) {
    switch (view) {
      case SpatialView.top:
        // Vorne (großes y) liegt unten.
        return SpatialGrid([
          for (var y = 0; y < depth; y++)
            [for (var x = 0; x < width; x++) heights[y][x] > 0 ? 1 : 0],
        ]);
      case SpatialView.front:
        final tops = [
          for (var x = 0; x < width; x++)
            [for (var y = 0; y < depth; y++) heights[y][x]]
                .reduce((a, b) => a > b ? a : b),
        ];
        return SpatialGrid.columns(tops, maxHeight);
      case SpatialView.side:
        // Von rechts gesehen liegt vorne (großes y) links.
        final tops = [
          for (var y = depth - 1; y >= 0; y--)
            heights[y].reduce((a, b) => a > b ? a : b),
        ];
        return SpatialGrid.columns(tops, maxHeight);
    }
  }
}

/// Flaches Raster aus Feldern: 0 = leer, 1 und 2 = Farben.
class SpatialGrid {
  SpatialGrid(List<List<int>> cells)
      : cells = List.unmodifiable(
            [for (final row in cells) List<int>.unmodifiable(row)]);

  /// Raster aus Säulenhöhen (für Vorder- und Seitenansicht).
  factory SpatialGrid.columns(List<int> tops, int height) => SpatialGrid([
        for (var row = height - 1; row >= 0; row--)
          [for (final top in tops) top > row ? 1 : 0],
      ]);

  final List<List<int>> cells;

  int get rows => cells.length;
  int get cols => cells.isEmpty ? 0 : cells.first.length;
  int get filled => cells.fold(0, (s, r) => r.fold(s, (t, c) => t + (c > 0 ? 1 : 0)));

  /// Links und rechts vertauscht (Spiegelachse senkrecht).
  SpatialGrid mirroredH() =>
      SpatialGrid([for (final row in cells) row.reversed.toList()]);

  /// Oben und unten vertauscht (Spiegelachse waagrecht).
  SpatialGrid mirroredV() => SpatialGrid(cells.reversed.toList());

  /// Um eine halbe Drehung gedreht.
  SpatialGrid turned() => mirroredH().mirroredV();

  SpatialGrid withCell(int row, int col, int value) => SpatialGrid([
        for (var r = 0; r < rows; r++)
          [for (var c = 0; c < cols; c++) r == row && c == col ? value : cells[r][c]],
      ]);

  /// Ohne leere Randzeilen und Randspalten.
  SpatialGrid trimmed() {
    var r0 = rows, r1 = -1, c0 = cols, c1 = -1;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (cells[r][c] > 0) {
          if (r < r0) r0 = r;
          if (r > r1) r1 = r;
          if (c < c0) c0 = c;
          if (c > c1) c1 = c;
        }
      }
    }
    if (r1 < 0) return this;
    return SpatialGrid([
      for (var r = r0; r <= r1; r++) cells[r].sublist(c0, c1 + 1),
    ]);
  }

  String get key => '$rows×$cols:${cells.map((r) => r.join()).join('/')}';
}

/// Fläche aus Quadraten (Würfelnetz oder Nicht-Netz).
class SpatialNet {
  SpatialNet(Iterable<(int, int)> raw) : cells = _normalize(raw);

  final List<(int, int)> cells;

  int get width => cells.fold(0, (m, c) => c.$1 + 1 > m ? c.$1 + 1 : m);
  int get height => cells.fold(0, (m, c) => c.$2 + 1 > m ? c.$2 + 1 : m);
  String get key => cells.map((c) => '${c.$1}:${c.$2}').join(',');

  SpatialNet rotated() => SpatialNet([for (final c in cells) (-c.$2, c.$1)]);
  SpatialNet mirrored() => SpatialNet([for (final c in cells) (-c.$1, c.$2)]);

  /// Alle acht Lagen (Drehungen und Spiegelungen).
  List<SpatialNet> get poses {
    final out = <SpatialNet>[];
    var current = this;
    for (var i = 0; i < 4; i++) {
      out
        ..add(current)
        ..add(current.mirrored());
      current = current.rotated();
    }
    return out;
  }

  /// Schlüssel unabhängig von Drehung und Spiegelung.
  String get freeKey =>
      poses.map((p) => p.key).reduce((a, b) => a.compareTo(b) < 0 ? a : b);

  /// Enthält ein 2×2-Quadrat (lässt sich sicher nicht falten).
  bool get hasBlock {
    final set = cells.toSet();
    return cells.any((c) =>
        set.contains((c.$1 + 1, c.$2)) &&
        set.contains((c.$1, c.$2 + 1)) &&
        set.contains((c.$1 + 1, c.$2 + 1)));
  }

  /// Längste gerade Reihe.
  int get longestLine {
    var best = 0;
    for (var y = 0; y < height; y++) {
      final n = cells.where((c) => c.$2 == y).length;
      if (n > best) best = n;
    }
    for (var x = 0; x < width; x++) {
      final n = cells.where((c) => c.$1 == x).length;
      if (n > best) best = n;
    }
    return best;
  }

  /// Lässt sich die Fläche zu einem geschlossenen Würfel falten?
  ///
  /// Ein Würfel rollt in Gedanken über die Fläche. Jedes Quadrat bekommt die
  /// Würfelseite, die dabei unten liegt. Ein Netz ist es genau dann, wenn
  /// sechs Quadrate sechs verschiedene Seiten bekommen.
  bool get foldsToCube {
    if (cells.length != 6) return false;
    final set = cells.toSet();
    // Lage des Würfels: [unten, oben, nord, süd, ost, west].
    final poseAt = <(int, int), List<int>>{
      cells.first: const [0, 1, 2, 3, 4, 5],
    };
    final open = [cells.first];
    while (open.isNotEmpty) {
      final cell = open.removeLast();
      final p = poseAt[cell]!;
      final moves = <(int, int), List<int>>{
        // nach Osten rollen: Ostseite kommt nach unten
        (cell.$1 + 1, cell.$2): [p[4], p[5], p[2], p[3], p[1], p[0]],
        (cell.$1 - 1, cell.$2): [p[5], p[4], p[2], p[3], p[0], p[1]],
        // nach Süden (y wächst) rollen: Südseite kommt nach unten
        (cell.$1, cell.$2 + 1): [p[3], p[2], p[0], p[1], p[4], p[5]],
        (cell.$1, cell.$2 - 1): [p[2], p[3], p[1], p[0], p[4], p[5]],
      };
      for (final entry in moves.entries) {
        if (set.contains(entry.key) && !poseAt.containsKey(entry.key)) {
          poseAt[entry.key] = entry.value;
          open.add(entry.key);
        }
      }
    }
    if (poseAt.length != 6) return false;
    return poseAt.values.map((p) => p[0]).toSet().length == 6;
  }

  static List<(int, int)> _normalize(Iterable<(int, int)> raw) {
    final list = raw.toSet().toList();
    final minX = list.fold(1 << 30, (m, c) => c.$1 < m ? c.$1 : m);
    final minY = list.fold(1 << 30, (m, c) => c.$2 < m ? c.$2 : m);
    final moved = [for (final c in list) (c.$1 - minX, c.$2 - minY)]
      ..sort((a, b) => a.$2 != b.$2 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1));
    return List.unmodifiable(moved);
  }

  /// Alle freien Flächen aus [size] Quadraten (ohne Drehungen/Spiegelungen).
  static List<SpatialNet> free(int size) {
    var current = <String, SpatialNet>{
      '0:0': SpatialNet(const [(0, 0)]),
    };
    for (var n = 1; n < size; n++) {
      final next = <String, SpatialNet>{};
      for (final shape in current.values) {
        final set = shape.cells.toSet();
        for (final c in shape.cells) {
          for (final d in const [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
            final cell = (c.$1 + d.$1, c.$2 + d.$2);
            if (set.contains(cell)) continue;
            final grown = SpatialNet([...shape.cells, cell]);
            next.putIfAbsent(grown.freeKey, () => grown);
          }
        }
      }
      current = next;
    }
    final keys = current.keys.toList()..sort();
    return [for (final k in keys) current[k]!];
  }
}

/// Eine Antwortmöglichkeit: Zahl, Raster, Bau oder Netz.
class SpatialOption {
  const SpatialOption.number(int this.number)
      : grid = null,
        build = null,
        net = null;
  const SpatialOption.grid(SpatialGrid this.grid)
      : number = null,
        build = null,
        net = null;
  const SpatialOption.build(VoxelBuild this.build)
      : number = null,
        grid = null,
        net = null;
  const SpatialOption.net(SpatialNet this.net)
      : number = null,
        grid = null,
        build = null;

  final int? number;
  final SpatialGrid? grid;
  final VoxelBuild? build;
  final SpatialNet? net;

  String get key =>
      number?.toString() ?? grid?.key ?? build?.key ?? net!.key;
}

/// Ein Rätsel des Holo-Denktests mit genau einer richtigen Antwort.
class SpatialPuzzle {
  const SpatialPuzzle({
    required this.id,
    required this.area,
    required this.level,
    required this.prompt,
    required this.options,
    required this.answer,
    this.build,
    this.pattern,
    this.view,
    this.mirrorBelow = false,
    this.memorize = false,
  });

  final String id;
  final SpatialArea area;
  final int level;

  /// Frage in einfachen Worten.
  final String prompt;
  final List<SpatialOption> options;
  final int answer;

  /// Gezeigter Bau (Zählen, Ansichten, Drehen, Gedächtnis).
  final VoxelBuild? build;

  /// Gezeigtes Muster (Spiegeln).
  final SpatialGrid? pattern;

  /// Gefragte Blickrichtung (Ansichten).
  final SpatialView? view;

  /// Spiegelachse liegt waagrecht unter dem Muster (sonst senkrecht rechts).
  final bool mirrorBelow;

  /// Der Bau wird zuerst gezeigt und dann verdeckt.
  final bool memorize;

  bool isCorrect(int choice) => choice == answer;

  String describe(int choice) => 'Bild ${String.fromCharCode(65 + choice)}'
      '${options[choice].number == null ? '' : ' (${options[choice].number})'}';
}

/// Ein beantwortetes Rätsel.
class SpatialItemRecord {
  const SpatialItemRecord({
    required this.puzzleId,
    required this.area,
    required this.level,
    required this.correct,
    required this.durationMs,
    required this.given,
    required this.expected,
  });

  final String puzzleId;
  final SpatialArea area;
  final int level;
  final bool correct;
  final int durationMs;
  final String given;
  final String expected;

  Map<String, Object> toJson() => {
        'puzzleId': puzzleId,
        'area': area.name,
        'level': level,
        'correct': correct,
        'durationMs': durationMs,
        'given': given,
        'expected': expected,
      };

  static SpatialItemRecord? fromJson(Object? raw) {
    if (raw is! Map) return null;
    SpatialArea? area;
    for (final a in SpatialArea.values) {
      if (a.name == raw['area']) area = a;
    }
    final puzzleId = raw['puzzleId'];
    final level = raw['level'];
    final correct = raw['correct'];
    final durationMs = raw['durationMs'];
    if (area == null ||
        puzzleId is! String ||
        level is! int ||
        correct is! bool ||
        durationMs is! int) {
      return null;
    }
    return SpatialItemRecord(
      puzzleId: puzzleId,
      area: area,
      level: level.clamp(1, SpatialTestResult.maxLevel),
      correct: correct,
      durationMs: durationMs.clamp(0, 3600000),
      given: '${raw['given'] ?? ''}',
      expected: '${raw['expected'] ?? ''}',
    );
  }
}

/// Auswertung eines Bereichs.
class SpatialAreaScore {
  const SpatialAreaScore({
    required this.area,
    required this.solved,
    required this.total,
    required this.bestLevel,
  });

  final SpatialArea area;
  final int solved;
  final int total;

  /// Höchste richtig gelöste Stufe (0 = keine).
  final int bestLevel;

  double get ratio => total <= 0 ? 0 : solved / total;

  /// Sicher: mindestens zwei Drittel gelöst.
  bool get strong => total > 0 && solved * 3 >= total * 2;

  /// Noch offen: höchstens ein Drittel gelöst.
  bool get weak => total > 0 && solved * 3 <= total;
}

/// Ergebnis eines Holo-Denktests. Es gibt bewusst keinen IQ-Wert: Die
/// „Denkpunkte“ sind ein eigener Lumo-Wert und nicht normiert.
class SpatialTestResult {
  const SpatialTestResult({
    required this.id,
    required this.studentId,
    required this.grade,
    required this.version,
    required this.seed,
    required this.finishedAt,
    required this.durationMs,
    required this.items,
  });

  static const maxLevel = 6;

  final String id;
  final String studentId;
  final int grade;
  final String version;
  final int seed;
  final DateTime finishedAt;
  final int durationMs;
  final List<SpatialItemRecord> items;

  int get solved => items.where((i) => i.correct).length;
  int get total => items.length;

  /// Jedes gelöste Rätsel zählt so viele Denkpunkte wie seine Stufe.
  int get thinkingPoints =>
      items.where((i) => i.correct).fold(0, (sum, i) => sum + i.level);

  List<SpatialAreaScore> get areaScores => [
        for (final area in SpatialArea.values)
          if (items.any((i) => i.area == area))
            () {
              final subset = items.where((i) => i.area == area).toList();
              final levels = subset.where((i) => i.correct).map((i) => i.level);
              return SpatialAreaScore(
                area: area,
                solved: subset.where((i) => i.correct).length,
                total: subset.length,
                bestLevel:
                    levels.isEmpty ? 0 : levels.reduce((a, b) => a > b ? a : b),
              );
            }(),
      ];

  Map<String, Object> toJson() => {
        'id': id,
        'studentId': studentId,
        'grade': grade,
        'version': version,
        'seed': seed,
        'finishedAt': finishedAt.toIso8601String(),
        'durationMs': durationMs,
        'items': [for (final item in items) item.toJson()],
      };

  static SpatialTestResult? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final studentId = raw['studentId'];
    final grade = raw['grade'];
    final version = raw['version'];
    final seed = raw['seed'];
    final finishedAt = DateTime.tryParse('${raw['finishedAt']}');
    final durationMs = raw['durationMs'];
    final items = raw['items'];
    if (id is! String ||
        studentId is! String ||
        grade is! int ||
        version is! String ||
        seed is! int ||
        finishedAt == null ||
        durationMs is! int ||
        items is! List) {
      return null;
    }
    final records = items
        .map(SpatialItemRecord.fromJson)
        .whereType<SpatialItemRecord>()
        .toList(growable: false);
    if (records.isEmpty || records.length != items.length) return null;
    return SpatialTestResult(
      id: id,
      studentId: studentId,
      grade: grade.clamp(1, 4),
      version: version,
      seed: seed,
      finishedAt: finishedAt,
      durationMs: durationMs.clamp(0, 86400000),
      items: records,
    );
  }
}
