import 'package:flutter/material.dart';

import '../../domain/tutoring/lumo_call/lumo_call_lesson.dart';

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

  Widget _tile(Color c, {bool ring = false, bool empty = false, double s = 30}) =>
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
    };
    return Semantics(
      container: true,
      label: _label(),
      child: Container(
        key: const ValueKey('lumo-call-board'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF1F3B2D),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF8D6E63), width: 6),
        ),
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
        LumoCallBoardKind.syllables => 'Tafel: Wort in Silben ${board.parts.join(', ')}',
      };

  Widget _subtract() => FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(children: [
        Text(
            ['13 − 5', '13 − 3 = 10', '10 − 2'][board.moved == 0
                ? 0
                : board.moved == 3
                    ? 1
                    : 2],
            style: const TextStyle(color: Colors.white, fontSize: 24)),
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
    for (var i = 0; i < 10; i++) {
      if (i < board.a) {
        tiles.add(_tile(_blue, ring: focus == LumoCallFocus.a));
      } else if (i < inFrame) {
        tiles.add(_tile(focus == LumoCallFocus.total ? _green : _orange,
            ring: focus == LumoCallFocus.moved));
      } else {
        tiles.add(_tile(_blue,
            empty: true, ring: focus == LumoCallFocus.moved && board.moved == 0));
      }
    }
    final rest = board.b - board.moved;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: 5 * 36.0,
        child: Wrap(
            key: const ValueKey('lumo-call-ten-frame'), children: tiles),
      ),
      const SizedBox(height: 10),
      Wrap(
        alignment: WrapAlignment.center,
        key: const ValueKey('lumo-call-rest'),
        children: [
          for (var i = 0; i < rest; i++)
            _tile(_orange,
                ring: focus == LumoCallFocus.rest || focus == LumoCallFocus.b),
        ],
      ),
    ]);
  }

  Widget _array() {
    final total = board.focus == LumoCallFocus.total;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      for (var r = 0; r < board.rows; r++)
        Row(mainAxisSize: MainAxisSize.min, children: [
          for (var c = 0; c < board.cols; c++)
            _tile(total ? _green : _palette[r % _palette.length],
                ring: board.focus == LumoCallFocus.group && c == 0 && r == 0,
                s: 26),
        ]),
    ]);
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
              child: Text(board.parts[i],
                  style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: Colors.black87)),
            ),
        ],
      );
}
