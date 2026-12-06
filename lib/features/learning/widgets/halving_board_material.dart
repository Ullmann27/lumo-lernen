import 'package:flutter/material.dart';

/// Moves counters into two equal groups. Neither this model nor the board
/// reads the answer or writes to the exercise. The learner counts a group.
class HalvingBoardMaterial extends StatefulWidget {
  const HalvingBoardMaterial(
      {super.key, required this.total, required this.quiet});

  final int total;
  final bool quiet;

  @override
  State<HalvingBoardMaterial> createState() => _HalvingBoardMaterialState();
}

class _HalvingBoardMaterialState extends State<HalvingBoardMaterial> {
  int _moved = 0;
  static const _gold = Color(0xFFFFDA85);
  static const _mint = Color(0xFF91F6D0);

  Widget _tray(String label, int count, {required bool active}) =>
      AnimatedContainer(
        duration:
            widget.quiet ? Duration.zero : const Duration(milliseconds: 220),
        constraints: const BoxConstraints(minHeight: 65),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF132E33),
          border:
              Border.all(color: active ? _gold : Colors.white24, width: 1.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Semantics(
          label: '$label, $count ${count == 1 ? 'Stein' : 'Steine'}',
          child: ExcludeSemantics(
              child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              Wrap(spacing: 4, runSpacing: 4, children: [
                for (var i = 0; i < count; i++)
                  TweenAnimationBuilder<double>(
                    key: ValueKey((label, i)),
                    tween: Tween(begin: widget.quiet ? 1 : .25, end: 1),
                    duration: widget.quiet
                        ? Duration.zero
                        : const Duration(milliseconds: 230),
                    curve: Curves.easeOutCubic,
                    builder: (_, scale, child) =>
                        Transform.scale(scale: scale, child: child),
                    child: Icon(Icons.stars_rounded,
                        color: active ? _gold : _mint, size: 19),
                  ),
              ]),
            ],
          )),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final done = _moved == widget.total;
    final left = (_moved + 1) ~/ 2;
    final right = _moved ~/ 2;
    return Column(
      key: const ValueKey('tutor-halving-material'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _tray('Vorrat', widget.total - _moved, active: _moved == 0),
        const SizedBox(height: 6),
        LayoutBuilder(builder: (_, sizing) {
          final groups = [
            _tray('Links', left, active: !done && _moved.isEven),
            _tray('Rechts', right, active: !done && _moved.isOdd),
          ];
          return sizing.maxWidth < 210
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [groups[0], const SizedBox(height: 6), groups[1]])
              : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(child: groups[0]),
                  const SizedBox(width: 6),
                  Expanded(child: groups[1])
                ]);
        }),
        const SizedBox(height: 4),
        if (done)
          Semantics(
              liveRegion: true,
              child: const Text(
                  'Beide Gruppen sind gleich groß. Zähle die Steine in einer Gruppe und gib deine Antwort bei der Aufgabe ein.',
                  style: TextStyle(color: Colors.white)))
        else
          OutlinedButton.icon(
            key: const ValueKey('tutor-halving-move'),
            onPressed: () => setState(() => _moved++),
            icon: const Icon(Icons.arrow_downward_rounded),
            style: OutlinedButton.styleFrom(
                foregroundColor: _gold, minimumSize: const Size(48, 48)),
            label: Text(_moved.isEven
                ? 'Einen Stein links ablegen'
                : 'Einen Stein rechts ablegen'),
          ),
      ],
    );
  }
}
