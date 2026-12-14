import 'package:flutter/material.dart';

import '../../domain/tutoring/lumo_call/board/lumo_board_media_catalog.dart';
import '../../domain/tutoring/lumo_call/board/lumo_board_scene.dart';
import '../../domain/tutoring/lumo_call/lumo_call_lesson.dart';
import '../../widgets/baby_tutor/lumo_teaching_board_surface.dart';
import '../../widgets/baby_tutor/lumo_board_pointing.dart';
import 'lumo_board_scene_view.dart';

/// Tafel für „LUMO anrufen“. Reine Darstellung des [LumoCallBoard]; der
/// Fokus ([LumoCallFocus]) wird als Ring um das Objekt gezeigt, auf das LUMO
/// gerade zeigt.
class LumoCallBoardView extends StatelessWidget {
  const LumoCallBoardView(
      {super.key,
      required this.board,
      required this.quiet,
      this.onAction,
      this.onSceneAnswer,
      this.media});

  final LumoCallBoard board;
  final bool quiet;
  final ValueChanged<LumoCallBoardAction>? onAction;

  /// Antwort des Kindes auf eine `ask`-Aktion der universellen Tafel.
  final ValueChanged<LumoBoardAnswer>? onSceneAnswer;
  final LumoBoardMediaLibrary? media;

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
      LumoCallBoardKind.placeValueSum ||
      LumoCallBoardKind.placeValueDifference =>
        _placeValue(),
      LumoCallBoardKind.division => _divide(),
      LumoCallBoardKind.groups || LumoCallBoardKind.array => _array(),
      LumoCallBoardKind.syllables => _syllables(),
      LumoCallBoardKind.waterCycle => _waterCycle(),
      LumoCallBoardKind.scene => LumoBoardSceneView(
          scene: board.boardScene ?? LumoBoardScene.empty,
          quiet: quiet,
          media: media,
          onAnswer: onSceneAnswer,
        ),
    };
    return Semantics(
      container: true,
      label: _label(),
      child: LumoTeachingBoardSurface(
        key: const ValueKey('lumo-call-board'),
        padding: const EdgeInsets.all(12),
        child: Center(
          child: board.kind == LumoCallBoardKind.scene ||
                  onAction != null &&
                      (board.kind == LumoCallBoardKind.syllables ||
                          board.kind == LumoCallBoardKind.waterCycle)
              ? child
              : ExcludeSemantics(child: child),
        ),
      ),
    );
  }

  String _label() => switch (board.kind) {
        LumoCallBoardKind.subtract => '13 minus 5. ${board.moved} weggenommen.',
        LumoCallBoardKind.none => 'Tafel leer',
        LumoCallBoardKind.bridgeTen =>
          '${board.a} plus ${board.b}. Tafel: ${board.a} Plättchen im Zehnerfeld und ${board.b} daneben, '
              '${board.moved} davon ins Zehnerfeld geschoben',
        LumoCallBoardKind.placeValueSum =>
          '${board.a} plus ${board.b}. ${board.moved} dazugelegt.',
        LumoCallBoardKind.placeValueDifference =>
          '${board.a} minus ${board.b}. ${board.moved} weggenommen.',
        LumoCallBoardKind.division =>
          '${board.a} geteilt durch ${board.rows}. ${board.moved} verteilt.',
        LumoCallBoardKind.groups ||
        LumoCallBoardKind.array =>
          'Tafel: ${board.rows} Reihen mit je ${board.cols} Plättchen',
        LumoCallBoardKind.syllables =>
          'Tafel: Wort in Silben ${board.parts.join(', ')}',
        LumoCallBoardKind.waterCycle =>
          'Wasserkreislauf. Schritt ${board.activePart + 1} von 4: '
              '${LumoWaterStage.values[board.activePart].label}',
        LumoCallBoardKind.scene => _sceneLabel(),
      };

  String _sceneLabel() {
    final scene = board.boardScene;
    final step = scene?.step;
    final ask = scene?.ask;
    return [
      'Tafel',
      if (step != null) 'Schritt ${step.index} von ${step.total}',
      if (step?.title != null) step!.title!,
      if (ask != null) 'Frage: ${ask.question}',
    ].join('. ');
  }

  Widget _pick(
      Widget child, String key, String label, LumoCallBoardAction action) {
    final select = onAction;
    if (select == null) return child;
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        key: ValueKey(key),
        onTap: () => select(action),
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: ExcludeSemantics(child: child)),
        ),
      ),
    );
  }

  Widget _waterCycle() {
    Widget stage(LumoWaterStage item, IconData icon) {
      final active = board.activePart == item.index;
      final color = active ? _ring : _blue;
      final symbol = Icon(icon, size: 29, color: color);
      final tile = AnimatedContainer(
        duration: _d,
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
      return _pick(tile, 'lumo-call-water-${item.name}', item.label,
          LumoCallBoardAction.water(item));
    }

    Widget arrow(String transition, IconData direction) => Padding(
          padding: const EdgeInsets.all(4),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(direction, color: _ring, size: 19),
            Text(transition,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _ring, fontSize: 11)),
          ]),
        );

    return Column(mainAxisSize: MainAxisSize.min, children: [
      const Text('Der Wasserkreislauf',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: stage(LumoWaterStage.lake, Icons.water)),
        Expanded(child: arrow('Verdunsten', Icons.arrow_forward)),
        Expanded(child: stage(LumoWaterStage.vapor, Icons.air)),
      ]),
      Row(children: [
        const Spacer(flex: 2),
        Expanded(
            child: arrow('Abkühlen und Kondensieren', Icons.arrow_downward)),
      ]),
      Row(children: [
        Expanded(child: stage(LumoWaterStage.rain, Icons.water_drop_outlined)),
        Expanded(child: arrow('Niederschlag', Icons.arrow_back)),
        Expanded(child: stage(LumoWaterStage.cloud, Icons.cloud_outlined)),
      ]),
      arrow('Wasser fließt zurück zum See', Icons.restart_alt),
    ]);
  }

  Widget _equation(String value) => Text(
        value,
        key: const ValueKey('lumo-call-equation'),
        textAlign: TextAlign.center,
        style: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.w800, fontSize: 22),
      );

  Widget _rod(Color color, {Key? key}) => Container(
        key: key,
        margin: const EdgeInsets.all(3),
        width: 82,
        height: 13,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.white54),
        ),
        child: Row(children: [
          for (var n = 0; n < 10; n++)
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  border: Border(right: BorderSide(color: Colors.black26)),
                ),
              ),
            ),
        ]),
      );

  Widget _pile(String name, int count, Color color) {
    final marks = <Widget>[
      for (var i = 0; i < count ~/ 10; i++) _rod(color),
      for (var i = 0; i < count % 10; i++) _tile(color, s: 16),
    ];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(name, style: const TextStyle(color: Colors.white)),
      const SizedBox(height: 5),
      Wrap(alignment: WrapAlignment.center, children: marks),
    ]);
  }

  Widget _pileMotion(String id, int count, Widget child) => AnimatedSwitcher(
        duration: _d,
        // Keep exactly one semantic/pointing target during the transition.
        layoutBuilder: (current, previous) => current ?? const SizedBox(),
        transitionBuilder: (child, animation) => SlideTransition(
          position: Tween(begin: const Offset(0, .16), end: Offset.zero)
              .animate(animation),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: KeyedSubtree(key: ValueKey('$id-$count'), child: child),
      );

  Widget _placeValue() {
    final minus = board.kind == LumoCallBoardKind.placeValueDifference;
    final left = minus ? board.a - board.moved : board.a + board.moved;
    final right = minus ? board.moved : board.b - board.moved;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      _equation('${board.a} ${minus ? '−' : '+'} ${board.b}'),
      LumoBoardPointerTarget(
        child: _pileMotion('work', left,
            _pile(minus ? 'Auf der Tafel' : 'Zusammengelegt', left, _blue)),
      ),
      const SizedBox(height: 8),
      _pileMotion('other', right,
          _pile(minus ? 'Weggenommen' : 'Noch daneben', right, _orange)),
    ]);
  }

  Widget _divide() => Column(mainAxisSize: MainAxisSize.min, children: [
        _equation('${board.a} ÷ ${board.rows}'),
        if (board.moved < board.a)
          _pileMotion('reserve', board.a - board.moved,
              _pile('Noch zu verteilen', board.a - board.moved, _orange)),
        const SizedBox(height: 8),
        Wrap(
          key: const ValueKey('lumo-call-division-groups'),
          alignment: WrapAlignment.center,
          spacing: 5,
          runSpacing: 5,
          children: [
            for (var group = 0; group < board.rows; group++)
              _divisionBowl(group),
          ],
        ),
      ]);

  Widget _divisionBowl(int group) {
    final count =
        board.moved ~/ board.rows + (group < board.moved % board.rows ? 1 : 0);
    final bowl = Container(
      key: ValueKey('lumo-call-bowl-$group'),
      width: 76,
      constraints: const BoxConstraints(minHeight: 42),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _palette[group % _palette.length]),
      ),
      child: _pileMotion(
          'bowl-$group',
          count,
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < count; i++)
                _tile(_palette[group % _palette.length], s: 10),
            ],
          )),
    );
    return group == 0 ? LumoBoardPointerTarget(child: bowl) : bowl;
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
      _equation('${board.a} + ${board.b}'),
      if (inFrame == 10)
        _pileMotion('ten', inFrame,
            _rod(_green, key: const ValueKey('lumo-call-ten-rod')))
      else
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
          _equation('${board.rows} × ${board.cols}'),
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
              child: _pick(_syllableText(i), 'lumo-call-syllable-$i',
                  board.parts[i], LumoCallBoardAction.syllable(i)),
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
