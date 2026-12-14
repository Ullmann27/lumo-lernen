import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/design/lumo_learning_module_frame.dart';
import '../../widgets/design/lumo_quantity_art.dart';

/// What the child's last wrong answer to rows × columns points to in the field.
enum ProductArrayMistake {
  plusInsteadOfTimes,
  rowMiscount,
  columnMiscount,
  nearMiss
}

class GuidedProductArray extends StatefulWidget {
  const GuidedProductArray({
    super.key,
    required this.rows,
    required this.columns,
    this.example = false,
    this.practice = false,
    this.lastWrongAnswer,
    required this.reduceMotion,
  });

  final int rows;
  final int columns;
  final bool example;
  final bool practice;

  /// The child's last wrong answer to this task, if any. The practice field
  /// then marks the part of the field that the mistake points to.
  final int? lastWrongAnswer;
  final bool reduceMotion;

  /// Classifies a wrong answer; null for a correct, missing or unrelated one.
  static ProductArrayMistake? mistakeFor(int rows, int columns, int? answer) {
    final product = rows * columns;
    if (answer == null || answer == product) return null;
    final miss = (answer - product).abs();
    if (answer == rows + columns) return ProductArrayMistake.plusInsteadOfTimes;
    if (miss == columns) return ProductArrayMistake.rowMiscount;
    if (miss == rows) return ProductArrayMistake.columnMiscount;
    if (miss <= 2) return ProductArrayMistake.nearMiss;
    return null;
  }

  /// "1 Reihe" / "4 Reihen".
  static String rowsText(int n) => n == 1 ? '1 Reihe' : '$n Reihen';

  /// Dativ nach „mit je“: "1 Apfel" / "6 Äpfeln".
  static String applesWith(int n) => n == 1 ? '1 Apfel' : '$n Äpfeln';

  /// Akkusativ: "1 Apfel" / "6 Äpfel".
  static String apples(int n) => n == 1 ? '1 Apfel' : '$n Äpfel';

  /// Where the child took a wrong turn, without giving the product away.
  /// Shared by the field and the feedback card of the learning path.
  static String? explainMistake(int rows, int columns, int? answer,
      {bool marked = true}) {
    final mistake = mistakeFor(rows, columns, answer);
    final over = (answer ?? 0) > rows * columns;
    final rowsSeen =
        marked ? 'Die markierten Äpfel zeigen' : 'Im Punktefeld siehst du';
    final rowSeen =
        marked ? 'Die markierte Reihe zeigt' : 'Im Punktefeld siehst du';
    return switch (mistake) {
      ProductArrayMistake.plusInsteadOfTimes =>
        'Nicht zusammenzählen: $rows + $columns = ${rows + columns}. '
            'Mal heißt ${rowsText(rows)} mit je ${applesWith(columns)}.',
      ProductArrayMistake.rowMiscount => over
          ? 'Eine Reihe zu viel gezählt. $rowsSeen: Es sind ${rowsText(rows)}.'
          : 'Eine Reihe fehlt. $rowsSeen: Es sind ${rowsText(rows)}.',
      ProductArrayMistake.columnMiscount => over
          ? 'In jeder Reihe einen Apfel zu viel gezählt. '
              '$rowSeen: je ${apples(columns)}.'
          : 'In jeder Reihe fehlt ein Apfel. $rowSeen: je ${apples(columns)}.',
      ProductArrayMistake.nearMiss =>
        'Ganz knapp! Zähle noch einmal in Schritten von $columns.',
      null => null,
    };
  }

  @override
  State<GuidedProductArray> createState() => _GuidedProductArrayState();
}

class _GuidedProductArrayState extends State<GuidedProductArray> {
  bool _turned = false;
  bool _fiveRows = false;
  double _drag = 0;

  void _turn() => setState(() => _turned = !_turned);

  @override
  Widget build(BuildContext context) {
    final example = widget.example;
    final canTurn = example || widget.practice;
    final a = _fiveRows ? 6 : widget.rows;
    final b = _fiveRows ? 7 : widget.columns;
    final anchor = a == 10
        ? 10
        : a >= 5
            ? 5
            : a >= 2
                ? 2
                : 1;
    final rows = _turned ? b : a;
    final columns = _turned ? a : b;
    final mistake = widget.practice && !_fiveRows
        ? GuidedProductArray.mistakeFor(a, b, widget.lastWrongAnswer)
        : null;
    final mistakeHint = mistake == null
        ? null
        : GuidedProductArray.explainMistake(a, b, widget.lastWrongAnswer);
    final duration =
        widget.reduceMotion ? Duration.zero : const Duration(milliseconds: 560);
    const text = TextStyle(
        color: LumoVisualTokens.white,
        fontSize: 17,
        fontWeight: FontWeight.w700);
    return LumoLessonSurface(
      child: Column(children: [
        Text(
            '${GuidedProductArray.rowsText(rows)} mit je '
            '${GuidedProductArray.applesWith(columns)}',
            style: text,
            textAlign: TextAlign.center),
        if (mistakeHint != null) ...[
          const SizedBox(height: 6),
          Semantics(
            key: const ValueKey('guided-array-mistake-hint'),
            liveRegion: true,
            container: true,
            child: Text(mistakeHint,
                style: text.copyWith(color: const Color(0xFFFFCE3B)),
                textAlign: TextAlign.center),
          ),
        ],
        const SizedBox(height: 8),
        LayoutBuilder(builder: (context, constraints) {
          final extent = math.max(a, b);
          final cell = math.min(38.0, constraints.maxWidth / extent);
          return Semantics(
            image: true,
            label: '${GuidedProductArray.rowsText(rows)} mit je '
                '${GuidedProductArray.applesWith(columns)}',
            child: GestureDetector(
              onHorizontalDragStart: canTurn ? (_) => _drag = 0 : null,
              onHorizontalDragUpdate:
                  canTurn ? (event) => _drag += event.primaryDelta ?? 0 : null,
              onHorizontalDragEnd: canTurn
                  ? (_) {
                      if (_drag.abs() >= 28) _turn();
                    }
                  : null,
              // The field takes the room of its current orientation and
              // grows or shrinks with the apples when it is turned, instead
              // of reserving an empty square (2 × 10 left eight empty rows).
              child: AnimatedContainer(
                key: const ValueKey('guided-array-field'),
                duration: duration,
                curve: Curves.easeInOut,
                width: columns * cell,
                height: rows * cell,
                child: Stack(clipBehavior: Clip.none, children: [
                  for (var row = 0; row < a; row++)
                    for (var col = 0; col < b; col++)
                      AnimatedPositioned(
                        key: ValueKey('guided-group-apple-$row-$col'),
                        duration: duration,
                        curve: Curves.easeInOut,
                        left: (_turned ? a - 1 - row : col) * cell,
                        top: (_turned ? col : row) * cell,
                        width: cell,
                        height: cell,
                        child: DecoratedBox(
                          key: (mistake == ProductArrayMistake.rowMiscount &&
                                      col == 0) ||
                                  (mistake ==
                                          ProductArrayMistake.columnMiscount &&
                                      row == 0)
                              ? ValueKey('guided-marked-apple-$row-$col')
                              : null,
                          decoration: BoxDecoration(
                            color:
                                (_fiveRows || widget.practice) && row >= anchor
                                    ? const Color(0xFF815120)
                                    : const Color(0xFF164E70),
                            border:
                                (mistake == ProductArrayMistake.rowMiscount &&
                                            col == 0) ||
                                        (mistake ==
                                                ProductArrayMistake
                                                    .columnMiscount &&
                                            row == 0)
                                    ? Border.all(
                                        color: const Color(0xFFFFCE3B),
                                        width: 3)
                                    : null,
                            borderRadius: BorderRadius.circular(cell / 4),
                          ),
                          child: ExcludeSemantics(
                              child: LumoQuantityArt.apple(size: cell - 4)),
                        ),
                      ),
                ]),
              ),
            ),
          );
        }),
        if (widget.practice) ...[
          Text(
              a == anchor
                  // Gedreht zeigt das Feld $b Reihen mit je $a Äpfeln.
                  ? 'Das ist eine Kernaufgabe. Zähle in Schritten von ${_turned ? a : b}.'
                  : _turned
                      ? 'Die blauen Spalten zeigen $b Reihen mit je $anchor Äpfeln. Wie viele Äpfel kommen mit den goldenen Spalten dazu?'
                      : 'Die blauen Reihen ergeben $anchor × $b. Wie viele Äpfel kommen mit den goldenen Reihen dazu?',
              style: text,
              textAlign: TextAlign.center),
          TextButton.icon(
              onPressed: _turn,
              icon: const Icon(Icons.rotate_right),
              label: const Text('Feld drehen')),
        ],
        if (example) ...[
          const SizedBox(height: 8),
          Text(
              _fiveRows
                  ? '5 × 7 + 7 = 35 + 7 = 42'
                  : '${List.filled(rows, "$columns").join(" + ")} = ${a * b}',
              style: text,
              textAlign: TextAlign.center),
          Text('$rows × $columns = ${a * b}', style: text),
          Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
            TextButton.icon(
                onPressed: _turn,
                icon: const Icon(Icons.rotate_right),
                label: const Text('Feld drehen')),
            TextButton(
              onPressed: () => setState(() {
                _fiveRows = !_fiveRows;
                _turned = false;
              }),
              child: Text(_fiveRows
                  ? 'Zur ersten Aufgabe'
                  : '6 × 7 mit der Fünferreihe'),
            ),
          ]),
        ],
      ]),
    );
  }
}
