import 'dart:math';
import 'package:flutter/material.dart';

/// Each wave has an attainable star and a different meteor lane.
class StarFlightWave {
  const StarFlightWave(this.starLane, this.meteorLane);
  final int starLane;
  final int meteorLane;

  static List<StarFlightWave> plan(int seed, int turn) {
    final random = Random(seed ^ ((turn + 1) * 104729));
    return List.unmodifiable(List.generate(6, (_) {
      final star = random.nextInt(3);
      return StarFlightWave(star, (star + 1 + random.nextInt(2)) % 3);
    }));
  }
}

/// Optional local dexterity challenge. Scores are cosmetic and cannot change
/// the card route, persistent wallet or the existing once-per-visit reward.
class StarTrailFlight extends StatefulWidget {
  const StarTrailFlight({super.key, required this.seed, required this.turn});
  final int seed;
  final int turn;

  @override
  State<StarTrailFlight> createState() => _StarTrailFlightState();
}

class _StarTrailFlightState extends State<StarTrailFlight>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock;
  late final List<StarFlightWave> _waves;
  int _lane = 1;
  int _passed = 0;
  int _stars = 0;
  int _dodged = 0;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _waves = StarFlightWave.plan(widget.seed, widget.turn);
    _clock = AnimationController(vsync: this, duration: const Duration(seconds: 12))
      ..addListener(_advance);
  }

  void _advance() {
    final arrived = (_clock.value * _waves.length).floor();
    if (arrived <= _passed) return;
    setState(() {
      while (_passed < arrived && _passed < _waves.length) {
        final wave = _waves[_passed++];
        if (_lane == wave.starLane) _stars++;
        if (_lane != wave.meteorLane) _dodged++;
      }
    });
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _select(int lane) {
    if (_passed == _waves.length) return;
    setState(() => _lane = lane);
  }

  Widget _stage() => SizedBox(
    height: 230,
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF111336), Color(0xFF163D69), Color(0xFF35265B)],
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: LayoutBuilder(builder: (context, box) {
          final laneWidth = box.maxWidth / 3;
          final landingY = box.maxHeight - 44;
          return AnimatedBuilder(
            animation: _clock,
            builder: (context, _) {
              final progress = _clock.value * _waves.length;
              final objects = <Widget>[];
              for (var i = _passed; i < _waves.length; i++) {
                final distance = i + 1 - progress;
                if (distance > 2.2) break;
                final y = landingY - distance * landingY / 2.2;
                final wave = _waves[i];
                objects.addAll([
                  Positioned(left: (wave.starLane + .5) * laneWidth - 16,
                    top: y, child: const Icon(Icons.star_rounded,
                        color: Color(0xFFFFDB7B), size: 32)),
                  Positioned(left: (wave.meteorLane + .5) * laneWidth - 16,
                    top: y, child: const Icon(Icons.brightness_7_rounded,
                        color: Color(0xFFFF8B78), size: 32)),
                ]);
              }
              return Stack(children: [
                for (var i = 0; i < 3; i++)
                  Positioned(left: i * laneWidth, top: 0, bottom: 0,
                    width: laneWidth,
                    child: DecoratedBox(decoration: BoxDecoration(
                      color: i == _lane ? const Color(0x184EE8FF) : Colors.transparent,
                      border: Border.all(color: const Color(0x3371DBFF)),
                    ))),
                ...objects,
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 120),
                  curve: Curves.easeOut,
                  left: (_lane + .5) * laneWidth - 19,
                  top: landingY,
                  child: const Icon(Icons.rocket_launch_rounded,
                      color: Color(0xFF80F8FF), size: 38),
                ),
              ]);
            },
          );
        }),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final done = _passed == _waves.length;
    return Dialog(
      backgroundColor: const Color(0xFF142448),
      insetPadding: const EdgeInsets.all(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Sternenflug', style: TextStyle(
                color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text(done ? 'Geschafft! Dein Weg geht weiter.' :
                'Wähle die Spur mit dem Stern. Weiche den Meteoriten aus.',
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 12),
            _stage(),
            const SizedBox(height: 12),
            Text('Flugsterne: $_stars/6 · Ausgewichen: $_dodged/6',
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 8),
            Row(children: [
              for (var i = 0; i < 3; i++)
                Expanded(child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: EdgeInsets.zero,
                      foregroundColor: Colors.white,
                      backgroundColor: _lane == i ? const Color(0xFF326789) : null,
                    ),
                    onPressed: done ? null : () => _select(i),
                    child: Text(const ['Links', 'Mitte', 'Rechts'][i]),
                  ),
                )),
            ]),
            const SizedBox(height: 8),
            if (!_started)
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(180, 48)),
                onPressed: () {
                  setState(() => _started = true);
                  _clock.forward();
                },
                child: const Text('Flug starten'),
              ),
            if (done)
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(180, 48)),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Weiter zur Insel'),
              ),
            if (!done)
              TextButton(
                style: TextButton.styleFrom(
                    minimumSize: const Size(180, 48), foregroundColor: Colors.white70),
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Ohne Flug weiter'),
              ),
            TextButton(
              style: TextButton.styleFrom(
                  minimumSize: const Size(180, 48), foregroundColor: Colors.white70),
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Zurück zur Kartenwahl'),
            ),
          ]),
        ),
      ),
    );
  }
}
