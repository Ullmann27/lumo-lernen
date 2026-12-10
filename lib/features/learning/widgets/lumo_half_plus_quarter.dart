import 'package:flutter/material.dart';

import '../../../core/half_plus_quarter.dart';

/// A whole with one blue half. Splitting only adds lines; the original fill
/// never changes size. The child chooses a free fourth for the extra piece.
class LumoHalfPlusQuarter extends StatefulWidget {
  const LumoHalfPlusQuarter({
    super.key,
    required this.afterDenominatorMistake,
    required this.onReturn,
  });

  final bool afterDenominatorMistake;
  final VoidCallback onReturn;

  @override
  State<LumoHalfPlusQuarter> createState() => _LumoHalfPlusQuarterState();
}

class _LumoHalfPlusQuarterState extends State<LumoHalfPlusQuarter> {
  static const _panel = Color(0xff112747);
  static const _ink = Color(0xffe9f7ff);
  static const _blue = Color(0xff23a8f2);
  static const _yellow = Color(0xffffcf63);
  bool _split = false;
  int? _addedAt;

  String get _instruction {
    if (!_split) {
      return 'Die blaue Hälfte ist schon da. Unterteile sie, ohne etwas '
          'von der blauen Fläche wegzunehmen.';
    }
    if (_addedAt == null) {
      return 'Die blaue Fläche ist gleich geblieben. Tippe auf ein freies '
          'Viertel und lege das gelbe Stück dazu.';
    }
    return 'Zähle die gefärbten Stücke. Geh dann zurück und wähle '
        'deine Antwort selbst.';
  }

  Widget _strip() => SizedBox(
        width: double.infinity,
        height: 68,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final count = _split ? 4 : 2;
            return ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Stack(
                key: const ValueKey('fraction-whole'),
                children: [
                  const Positioned.fill(
                    child: ColoredBox(color: Color(0xff213d5d)),
                  ),
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: width / 2,
                    child: const ColoredBox(
                      key: ValueKey('fraction-half-fill'),
                      color: _blue,
                    ),
                  ),
                  if (_addedAt case final index?)
                    Positioned(
                      left: index * width / 4,
                      top: 0,
                      bottom: 0,
                      width: width / 4,
                      child: const ColoredBox(
                        key: ValueKey('fraction-added-fill'),
                        color: _yellow,
                      ),
                    ),
                  Positioned.fill(
                    child: Row(
                      children: [
                        for (var index = 0; index < count; index++)
                          Expanded(
                            child: _piece(
                              index: index,
                              last: index == count - 1,
                              available:
                                  _split && index >= 2 && _addedAt == null,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );

  Widget _piece({
    required int index,
    required bool last,
    required bool available,
  }) {
    final String label;
    if (!_split) {
      label = index == 0 ? 'Blaue Hälfte' : 'Freie Hälfte';
    } else if (index < 2) {
      label = 'Blaues Viertel';
    } else if (index == _addedAt) {
      label = 'Gelbes Viertel';
    } else {
      label = 'Freies Viertel';
    }

    return DecoratedBox(
      key: ValueKey('fraction-part-$index'),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(right: BorderSide(color: _panel, width: 2)),
      ),
      child: available
          ? Semantics(
              button: true,
              label: index == 2
                  ? 'Viertel links ablegen'
                  : 'Viertel rechts ablegen',
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  key: ValueKey('fraction-empty-$index'),
                  onTap: () => setState(() => _addedAt = index),
                  child: const Center(
                    child: Icon(Icons.add_rounded, size: 28, color: _yellow),
                  ),
                ),
              ),
            )
          : Semantics(label: label, child: const SizedBox.expand()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      key: const ValueKey('fraction-workshop'),
      backgroundColor: _panel,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: SizedBox(
        width: 448,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Bruchstreifen ausprobieren',
                style: TextStyle(
                    color: _ink, fontSize: 23, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 5),
              const Text(
                HalfPlusQuarter.prompt,
                style: TextStyle(color: _ink, fontSize: 20),
              ),
              if (widget.afterDenominatorMistake) ...[
                const SizedBox(height: 12),
                const Text(
                  HalfPlusQuarter.denominatorFeedback,
                  key: ValueKey('fraction-denominator-feedback'),
                  style: TextStyle(color: _yellow, height: 1.3),
                ),
              ],
              const SizedBox(height: 16),
              _strip(),
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(_instruction,
                    style: const TextStyle(color: _ink, height: 1.3)),
              ),
              if (!_split) ...[
                const SizedBox(height: 12),
                FilledButton(
                  key: const ValueKey('fraction-split'),
                  style:
                      FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () => setState(() => _split = true),
                  child: const Text('Hälfte unterteilen'),
                ),
              ],
              const SizedBox(height: 8),
              OutlinedButton(
                key: const ValueKey('fraction-workshop-return'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: _ink,
                ),
                onPressed: widget.onReturn,
                child: const Text('Zur Aufgabe'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
