import 'package:flutter/material.dart';

import '../../domain/tutoring/lumo_call/lumo_call_lesson.dart';
import '../../widgets/baby_tutor/lumo_teaching_board_surface.dart';
import '../../widgets/baby_tutor/lumo_board_pointing.dart';

/// Tafel für „LUMO anrufen“. Reine Darstellung des [LumoCallBoard]; der
/// Fokus ([LumoCallFocus]) wird als Ring um das Objekt gezeigt, auf das LUMO
/// gerade zeigt.
class LumoCallBoardView extends StatelessWidget {
  const LumoCallBoardView(
      {super.key, required this.board, required this.quiet});

  final LumoCallBoard board;
  final bool quiet;

  static const _blue = Color(0xFF4FC3F7);
  static const _orange = Color(0xFFFFB74D);
  static const _green = Color(0xFF81C784);
  static const _ring = Color(0xFFFFEB3B);
  static const _palette = [
    Color(0xFF4FC3F7),
    Color(0xFFFFB74D),
    Color(0xFF81C784),
    Color(0xFFBA68C8),
  ];

  Duration get _d => quiet ? Duration.zero : const Duration(milliseconds: 350);

  Widget _tile(Color c,
          {bool ring = false, bool empty = false, double s = 30}) =>
      AnimatedContainer(
        duration: _d,
        width: s,
        height: s,
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: empty ? Colors.white12 : c,
          shape: BoxShape.circle,
          border: Border.all(
              color: ring ? _ring : Colors.white24, width: ring ? 4 : 1.5),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final child = switch (board.kind) {
      LumoCallBoardKind.subtract => _subtract(),
      LumoCallBoardKind.none => const SizedBox(height: 40),
      LumoCallBoardKind.bridgeTen => _bridge(),
      LumoCallBoardKind.groups || LumoCallBoardKind.array => _array(),
      LumoCallBoardKind.syllables => _syllables(),
      LumoCallBoardKind.waterCycle => _waterCycle(),
    };
    return Semantics(
      container: true,
      label: _label(),
      child: LumoTeachingBoardSurface(
        key: const ValueKey('lumo-call-board'),
        padding: const EdgeInsets.all(12),
        child: Center(child: ExcludeSemantics(child: child)),
      ),
    );
  }

  String _label() => switch (board.kind) {
        LumoCallBoardKind.subtract => '13 minus 5. ${board.moved} weggenommen.',
        LumoCallBoardKind.none => 'Tafel leer',
        LumoCallBoardKind.bridgeTen =>
          'Tafel: ${board.a} Plättchen im Zehnerfeld und ${board.b} daneben, '
              '${board.moved} davon ins Zehnerfeld geschoben',
        LumoCallBoardKind.groups ||
        LumoCallBoardKind.array =>
          'Tafel: ${board.rows} Reihen mit je ${board.cols} Plättchen',
        LumoCallBoardKind.syllables =>
          'Tafel: Wort in Silben ${board.parts.join(', ')}',
        LumoCallBoardKind.waterCycle =>
          'Wasserkreislauf. Schritt ${board.activePart + 1} von 4: '
              '${LumoWaterStage.values[board.activePart].label}',
      };

  Widget _waterCycle() {
    Widget stage(LumoWaterStage item, IconData icon) {
      final active = board.activePart == item.index;
      final color = active ? _ring : _blue;
      final symbol = Icon(icon, size: 29, color: color);
      return AnimatedContainer(
        duration: _d,
        width: 106,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: BoxDecoration(
          color: active ? Colors.white12 : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? _ring : Colors.white24),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          active ? LumoBoardPointerTarget(child: symbol) : symbol,
          const SizedBox(height: 4),
          Text(item.label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white)),
        ]),
      );
    }

    return Column(mainAxisSize: MainAxisSize.min, children: [
      const Text('Der Wasserkreislauf',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 8,
          children: [
            stage(LumoWaterStage.lake, Icons.water),
            stage(LumoWaterStage.vapor, Icons.air),
            stage(LumoWaterStage.cloud, Icons.cloud_outlined),
            stage(LumoWaterStage.rain, Icons.water_drop_outlined),
          ]),
    ]);
  }

  Widget _subtract() => FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(children: [
        LumoBoardPointerTarget(
            characters: switch (board.moved) {
              0 => (0, 2),
              3 => (5, 6),
              _ => (5, 6)
            },
            child: Text(
                ['13 − 5', '13 − 3 = 10', '10 − 2'][board.moved == 0
                    ? 0
                    : board.moved == 3
                        ? 1
                        : 2],
                style: const TextStyle(color: Colors.white, fontSize: 24))),
        for (int start = 0; start < 13; start += 5)
          Row(mainAxisSize: MainAxisSize.min, children: [
            for (int i = start; i < start + 5 && i < 13; i++)
              i >= 13 - board.moved
                  ? const SizedBox.square(
                      dimension: 36, child: Icon(Icons.close, color: _orange))
                  : _tile(i >= 10 ? _orange : _blue)
          ])
      ]));

  Widget _bridge() {
    final focus = board.focus;
    final inFrame = board.a + board.moved;
    final tiles = <Widget>[];
    var marked = false;
    Widget target(Widget tile, bool focused) {
      if (!focused || marked) return tile;
      marked = true;
      return LumoBoardPointerTarget(child: tile);
    }

    for (var i = 0; i < 10; i++) {
      if (i < board.a) {
        tiles.add(target(_tile(_blue, ring: focus == LumoCallFocus.a),
            focus == LumoCallFocus.a));
      } else if (i < inFrame) {
        tiles.add(target(
            _tile(focus == LumoCallFocus.total ? _green : _orange,
                ring: focus == LumoCallFocus.moved),
            focus == LumoCallFocus.moved || focus == LumoCallFocus.total));
      } else {
        tiles.add(target(
            _tile(_blue,
                empty: true,
                ring: focus == LumoCallFocus.moved && board.moved == 0),
            focus == LumoCallFocus.moved && board.moved == 0));
      }
    }
    final rest = board.b - board.moved;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 5 * 36.0,
        child:
            Wrap(key: const ValueKey('lumo-call-ten-frame'), children: tiles),
      ),
      const SizedBox(height: 10),
      Wrap(
        alignment: WrapAlignment.center,
        key: const ValueKey('lumo-call-rest'),
        children: [
          for (var i = 0; i < rest; i++)
            target(
                _tile(_orange,
                    ring: focus == LumoCallFocus.rest ||
                        focus == LumoCallFocus.b),
                focus == LumoCallFocus.rest || focus == LumoCallFocus.b),
        ],
      ),
    ]);
  }

  Widget _array() {
    if (board.rows <= 0 || board.cols <= 0) return const SizedBox(height: 40);
    final isGuided = board.arrayMode != LumoCallArrayMode.usual;
    final addOne = board.arrayMode == LumoCallArrayMode.buildFromKnown;
    final skips = board.arrayMode == LumoCallArrayMode.skipCount;
    final total = board.focus == LumoCallFocus.total;
    final pointerRow = addOne || total || skips ? board.rows - 1 : 0;
    Color colorFor(int row) => addOne
        ? (row == board.rows - 1 ? _orange : _blue)
        : total
            ? _green
            : _palette[row % _palette.length];
    final title = switch (board.arrayMode) {
      LumoCallArrayMode.usual => null,
      LumoCallArrayMode.separateRows => 'Gleich große Reihen',
      LumoCallArrayMode.skipCount => 'In ${board.cols}er-Schritten zählen',
      LumoCallArrayMode.buildFromKnown => 'Bekannte Reihen + eine neue Reihe',
    };
    return LayoutBuilder(builder: (context, constraints) {
      final track =
          (constraints.maxWidth - (isGuided ? 65 : 10)).clamp(0.0, 620.0);
      final size = (track / board.cols - 6).clamp(4.0, 24.0);
      Widget dot(int row, int column) {
        final highlighted = row == pointerRow &&
            column == (total ? board.cols - 1 : 0) &&
            board.focus != LumoCallFocus.none;
        final tile = _tile(colorFor(row), ring: highlighted, s: size);
        return highlighted ? LumoBoardPointerTarget(child: tile) : tile;
      }

      return Column(
        key: ValueKey('lumo-call-array-${board.arrayMode.name}'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (title != null) ...[
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontWeight: FontWeight.w900, color: _ring, fontSize: 16)),
            const SizedBox(height: 6),
          ],
          if (isGuided)
            Text('${board.rows} × ${board.cols}',
                key: const ValueKey('lumo-call-array-expression'),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800)),
          for (var row = 0; row < board.rows; row++)
            FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedContainer(
                  duration: _d,
                  decoration: BoxDecoration(
                    color: isGuided
                        ? colorFor(row).withValues(alpha: .13)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  margin: EdgeInsets.only(top: isGuided ? 4 : 0),
                  padding: EdgeInsets.symmetric(horizontal: isGuided ? 4 : 0),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    for (var column = 0; column < board.cols; column++)
                      dot(row, column),
                    if (skips || addOne)
                      SizedBox(
                          width: 46,
                          child: Text(
                              row == board.rows - 1
                                  ? (addOne ? '+${board.cols}' : '?')
                                  : (skips || row == board.rows - 2
                                      ? '${(row + 1) * board.cols}'
                                      : ''),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 17))),
                  ]),
                )),
        ],
      );
    });
  }

  Widget _syllables() => Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < board.parts.length; i++)
            AnimatedContainer(
              duration: _d,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: _palette[i % _palette.length]
                    .withValues(alpha: i == board.activePart ? 1 : .55),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: i == board.activePart ? _ring : Colors.white24,
                    width: i == board.activePart ? 4 : 1.5),
              ),
              child: _syllableText(i),
            ),
        ],
      );

  Widget _syllableText(int index) {
    final text = Text(board.parts[index],
        style: const TextStyle(
            fontSize: 28, fontWeight: FontWeight.w900, color: Colors.black87));
    return index == board.activePart
        ? LumoBoardPointerTarget(child: text)
        : text;
  }
}
