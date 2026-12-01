import 'package:flutter/material.dart';

import 'learning_workshop_model_definitions.dart';

class WorkshopStepSum extends StatefulWidget {
  const WorkshopStepSum(
      {super.key, required this.model, required this.reduceMotion});
  final WorkshopStepSumModel model;
  final bool reduceMotion;

  @override
  State<WorkshopStepSum> createState() => _WorkshopStepSumState();
}

class _WorkshopStepSumState extends State<WorkshopStepSum> {
  int _step = 0;
  String? _hint;
  static const _gold = Color(0xffffce75);
  static const _teal = Color(0xff8ae8dd);
  static const _ink = Color(0xff10283e);
  String _move(int n) => '${n > 0 ? '+' : '−'} ${n.abs()}';

  void _use(int move) {
    final m = widget.model;
    if (_step >= m.moves.length) return;
    setState(() {
      if (move == m.moves[_step]) {
        _step++;
        _hint = null;
      } else if (_step + 1 == m.moves.length) {
        _hint =
            'Vergleiche deine Zwischenzahl mit dem Ziel. Musst du jetzt etwas zurückgeben oder wegnehmen?';
      } else if (m.moves.any((v) => v.sign != m.change.sign)) {
        _hint =
            'Starte mit der runden Nachbarzahl. Der kleine Ausgleich kommt danach.';
      } else {
        _hint =
            'Diese Karte gehört dazu. Setze zuerst den größeren Stellenwert ein.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.model;
    final sums =
        m.moves.fold<List<int>>([m.start], (a, move) => a..add(a.last + move));
    final done = _step == m.moves.length;
    final calm = widget.reduceMotion || MediaQuery.disableAnimationsOf(context);
    // A selected card is an action, not a multiple-choice answer; used cards stay in the visible calculation.
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${m.start} ${_move(m.change)}',
          style: const TextStyle(
              fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white)),
      const SizedBox(height: 8),
      DecoratedBox(
          decoration: BoxDecoration(
              color: _ink,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: done ? _teal : _gold)),
          child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(done ? 'Ziel erreicht' : 'Deine Zwischenzahl',
                        style: TextStyle(color: done ? _teal : _gold)),
                    Semantics(
                        liveRegion: true,
                        label: 'Zwischenzahl ${sums[_step]}',
                        child: ExcludeSemantics(
                            child: AnimatedSwitcher(
                                duration: calm
                                    ? Duration.zero
                                    : const Duration(milliseconds: 220),
                                child: Text('${sums[_step]}',
                                    key: ValueKey('sum-value-${sums[_step]}'),
                                    style: const TextStyle(
                                        fontSize: 36,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w900))))),
                    Wrap(
                        spacing: 8,
                        runSpacing: 5,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (var i = 0; i < _step; i++)
                            Text(
                                '${sums[i]} ${_move(m.moves[i])} = ${sums[i + 1]}',
                                style: TextStyle(
                                    color: i == _step - 1 ? _gold : _teal,
                                    fontWeight: FontWeight.bold)),
                          if (_step == 0)
                            const Text('Lege deine erste Karte.',
                                style: TextStyle(color: Colors.white)),
                        ])
                  ]))),
      const SizedBox(height: 12),
      if (!done) ...[
        const Text('Welche Rechenkarte passt als Nächstes?',
            style: TextStyle(color: Colors.white)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final i in List.generate(m.moves.length, (i) => i).reversed)
            FilledButton.tonal(
                key: ValueKey('step-sum-card-$i'),
                style: FilledButton.styleFrom(
                    minimumSize: const Size(56, 48),
                    backgroundColor: _teal,
                    foregroundColor: _ink),
                onPressed: i < _step ? null : () => _use(m.moves[i]),
                child: Text(_move(m.moves[i]),
                    style: const TextStyle(fontWeight: FontWeight.bold))),
        ]),
      ] else
        Text('Probe: ${sums.last} ${_move(-m.change)} = ${m.start}',
            style: const TextStyle(
                color: _teal, fontSize: 17, fontWeight: FontWeight.bold)),
      if (_hint != null)
        Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Semantics(
                liveRegion: true,
                child: Text(_hint!, style: const TextStyle(color: _gold)))),
      if (_step > 0)
        Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
                key: const ValueKey('step-sum-back'),
                style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: Colors.white),
                icon: const Icon(Icons.undo),
                label: const Text('Eine Karte zurück'),
                onPressed: () => setState(() {
                      _step--;
                      _hint = null;
                    }))),
    ]);
  }
}
