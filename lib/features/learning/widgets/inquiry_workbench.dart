import 'package:flutter/material.dart';

import '../../../domain/learning/lumo_learning_domain.dart';
import '../../../widgets/fox/lumo_pointed_object.dart';

/// Small experiments chosen by the actual question. A closed circuit and an
/// interrupted wire have different outcomes; a calendar remains a cycle. None
/// of these controls marks an answer in the lesson.
class InquiryWorkbench extends StatefulWidget {
  const InquiryWorkbench(
      {super.key,
      required this.task,
      required this.enabled,
      this.onWaterStep,
      this.reduceMotion = false});
  final TaskInstance task;
  final bool enabled;
  final ValueChanged<WaterWayStep>? onWaterStep;
  final bool reduceMotion;

  static String? kindFor(TaskInstance task) {
    final unit = task.parameters['unit'];
    final text = task.prompt.toLowerCase();
    if (task.subject == LearningSubject.logik &&
        (unit == 'Reihenfolgen' || unit == 'Schlussfolgern') &&
        (text.contains('nebeneinander') ||
            text.startsWith('von links nach rechts stehen')) &&
        task.options.length >= 3 &&
        task.options.length <= 5) {
      return 'lineup';
    }
    if (task.subject == LearningSubject.logik &&
        unit == 'Regeln kombinieren' &&
        (text.startsWith('welche dieser zahlen erfüllt alle drei regeln:') ||
            text.startsWith('welche zahl erfüllt alle drei regeln:'))) {
      return 'rules';
    }
    if (task.subject != LearningSubject.sachkunde) return null;
    if (unit == 'Stromkreise' &&
        (text.contains('unterbrochen') || text.contains('schalter'))) {
      return 'circuit';
    }
    if (unit == 'Wasserkreislauf') return 'water';
    if ((unit == 'Zeit und Kalender' || unit == 'Monate und Wochentage') &&
        RegExp('montag|dienstag|mittwoch|donnerstag|freitag|samstag|sonntag|wochentag')
            .hasMatch(text)) {
      return 'week';
    }
    return null;
  }

  @override
  State<InquiryWorkbench> createState() => _InquiryWorkbenchState();
}

class _InquiryWorkbenchState extends State<InquiryWorkbench> {
  bool _closed = false;
  bool _wire = true;
  final _order = <String>[];
  final _crossed = <String>{};
  int _day = 0;
  static const _days = [
    'Montag',
    'Dienstag',
    'Mittwoch',
    'Donnerstag',
    'Freitag',
    'Samstag',
    'Sonntag'
  ];

  @override
  Widget build(BuildContext context) {
    final kind = InquiryWorkbench.kindFor(widget.task);
    final content = <Widget>[];
    switch (kind) {
      case 'rules':
        final rules = widget.task.prompt
            .split(':')
            .last
            .replaceAll('?', '')
            .trim()
            .split(RegExp(r',\s*| und '));
        content.addAll([
          const Text(
              'Welche Zahl hält allen Regeln stand? Streiche Gegenbeispiele selbst aus.'),
          for (final rule in rules)
            Row(children: [
              const Icon(Icons.rule, size: 18),
              const SizedBox(width: 6),
              Expanded(child: Text(rule))
            ]),
          Wrap(spacing: 6, children: [
            for (final option in widget.task.options)
              FilterChip(
                  label: Text(option.label,
                      style: TextStyle(
                          decoration: _crossed.contains(option.label)
                              ? TextDecoration.lineThrough
                              : null)),
                  selected: _crossed.contains(option.label),
                  selectedColor: const Color(0xffe5bdb3),
                  checkmarkColor: const Color(0xff713d32),
                  showCheckmark: false,
                  onSelected: widget.enabled
                      ? (selected) => setState(() {
                            if (selected) {
                              _crossed.add(option.label);
                            } else {
                              _crossed.remove(option.label);
                            }
                          })
                      : null),
          ]),
        ]);
      case 'lineup':
        content.addAll([
          const Text(
              'Stelle die Kinder von links nach rechts auf. Prüfe jeden Hinweis.'),
          Wrap(spacing: 6, children: [
            for (final option in widget.task.options)
              ActionChip(
                  label: Text(option.label),
                  onPressed: widget.enabled && !_order.contains(option.label)
                      ? () => setState(() => _order.add(option.label))
                      : null)
          ]),
          Wrap(spacing: 6, runSpacing: 5, children: [
            for (var i = 0; i < widget.task.options.length; i++)
              InputChip(
                  key: ValueKey('lineup-slot-$i'),
                  label: Text(i < _order.length
                      ? '${i + 1} · ${_order[i]}'
                      : '${i + 1} · …'),
                  onDeleted: widget.enabled && i < _order.length
                      ? () => setState(() => _order.removeAt(i))
                      : null),
          ]),
        ]);
      case 'circuit':
        final on = _closed && _wire;
        content.addAll([
          const Text(
              'Wann leuchtet die Lampe? Verändere zuerst nur eine Sache.'),
          SizedBox(
              height: 106,
              width: double.infinity,
              child: CustomPaint(
                painter: _CircuitPainter(_closed, _wire),
                child: Align(
                    alignment: const Alignment(.7, 0),
                    child: Icon(on ? Icons.lightbulb : Icons.lightbulb_outline,
                        size: 42,
                        semanticLabel: on ? 'Lampe leuchtet' : 'Lampe aus',
                        color: on ? Colors.amber : const Color(0xffb4c8dd))),
              )),
          Wrap(spacing: 8, children: [
            FilterChip(
                key: const ValueKey('circuit-switch'),
                label: const Text('Schalter zu'),
                selected: _closed,
                onSelected:
                    widget.enabled ? (v) => setState(() => _closed = v) : null),
            FilterChip(
                key: const ValueKey('circuit-wire'),
                label: const Text('Kabel verbunden'),
                selected: _wire,
                onSelected:
                    widget.enabled ? (v) => setState(() => _wire = v) : null),
          ]),
        ]);
      case 'water':
        content.add(_WaterWayTrail(
            enabled: widget.enabled,
            onStep: widget.onWaterStep,
            reduceMotion: widget.reduceMotion));
      case 'week':
        content.addAll([
          const Text('Fahre auf dem Wochenband einen Tag vor oder zurück.'),
          Wrap(spacing: 4, children: [
            for (var i = 0; i < _days.length; i++)
              ChoiceChip(
                  label: Text(_days[i].substring(0, 2)),
                  tooltip: _days[i],
                  selected: _day == i,
                  onSelected:
                      widget.enabled ? (_) => setState(() => _day = i) : null)
          ]),
          Row(children: [
            IconButton(
                tooltip: 'Einen Tag zurück',
                icon: const Icon(Icons.chevron_left),
                onPressed: widget.enabled
                    ? () => setState(() => _day = (_day + 6) % 7)
                    : null),
            Expanded(child: Text(_days[_day], textAlign: TextAlign.center)),
            IconButton(
                tooltip: 'Einen Tag vor',
                icon: const Icon(Icons.chevron_right),
                onPressed: widget.enabled
                    ? () => setState(() => _day = (_day + 1) % 7)
                    : null),
          ]),
        ]);
      default:
        return const SizedBox.shrink();
    }
    return Container(
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: const Color(0xffe7f5f0)),
      padding: const EdgeInsets.all(14),
      child: DefaultTextStyle(
          style: const TextStyle(
              fontFamily: 'Nunito',
              color: Color(0xff143d40),
              fontSize: 15,
              height: 1.35),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final item in content)
              Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3), child: item)
          ])),
    );
  }
}

/// Presentation-only evidence. Selecting a station does not grade the lesson.
class WaterWayStep {
  const WaterWayStep(
      {required this.current,
      required this.attempt,
      required this.completed,
      required this.message,
      this.isHelp = false});

  final int current;
  final int? attempt;
  final bool completed;
  final String message;
  final bool isHelp;
}

class _WaterWayTrail extends StatefulWidget {
  const _WaterWayTrail(
      {required this.enabled,
      required this.onStep,
      required this.reduceMotion});
  final bool enabled;
  final ValueChanged<WaterWayStep>? onStep;
  final bool reduceMotion;

  @override
  State<_WaterWayTrail> createState() => _WaterWayTrailState();
}

class _WaterWayTrailState extends State<_WaterWayTrail> {
  static const _stations = [
    (
      Icons.water_rounded,
      'Wasser im See',
      'Wärme verändert das flüssige Wasser. Was könnte in die Luft gelangen?'
    ),
    (
      Icons.air_rounded,
      'Wasserdampf in der Luft',
      'Wasserdampf ist unsichtbar. Er kühlt weiter oben ab. Was könnte sich aus vielen kleinen Tröpfchen bilden?'
    ),
    (
      Icons.cloud_rounded,
      'Tröpfchen in der Wolke',
      'Kleine Tröpfchen können sich verbinden. Was passiert, wenn Tropfen groß genug zum Fallen sind?'
    ),
    (
      Icons.water_drop_rounded,
      'Niederschlag',
      'Ein Teil des Regenwassers fließt über Bäche und Flüsse weiter. Wo kann sich davon etwas sammeln?'
    ),
  ];
  static const _explanations = [
    'Stell dir eine Pfütze vor. In der Sonne wird sie kleiner, obwohl niemand Wasser wegschöpft. Vergleiche das mit dem See.',
    'Denk an ein kaltes Glas. An der Außenseite entstehen kleine Tropfen aus Wasser in der Luft. Ähnlich kann Wasser in der abkühlenden Luft zu Tröpfchen werden.',
    'Beobachte einen Regentropfen am Fenster. Treffen zwei kleine Tropfen aufeinander, können sie zu einem größeren zusammenfließen.',
    'Verfolge Wasser im Rinnstein. Es fließt bergab, zum Beispiel über einen Bach weiter. Ein Teil des Regens versickert im Boden.',
  ];

  int _current = 0;
  int? _attempt;
  bool _completed = false;
  bool _showCondensation = false;
  int _previewRevision = 0;
  static const _clip = AssetImage('assets/videos/lumo-kaltes-glas.webp');
  static const _still = AssetImage('assets/videos/lumo-kaltes-glas-still.webp');

  bool get _quiet =>
      widget.reduceMotion || MediaQuery.disableAnimationsOf(context);
  String _message = _stations.first.$3;

  void _emit({bool isHelp = false}) => widget.onStep?.call(WaterWayStep(
      current: _current,
      attempt: _attempt,
      completed: _completed,
      message: _message,
      isHelp: isHelp));

  void _choose(int station) {
    if (!widget.enabled) return;
    setState(() {
      if (station == _current) {
        _attempt = null;
        _message = _stations[_current].$3;
      } else if (station == (_current + 1) % _stations.length) {
        _current = station;
        _showCondensation = false;
        _previewRevision++;
        _attempt = null;
        _completed |= station == 0;
        _message = station == 0
            ? 'Dein Modell ist einmal rund. Wasser kann erneut verdunsten.'
            : _stations[_current].$3;
      } else {
        _attempt = station;
        _message = 'Das Wasser bleibt noch hier. ${_stations[_current].$3}';
      }
    });
    _emit();
  }

  void _explain() {
    if (!widget.enabled) return;
    setState(() => _message = _explanations[_current]);
    _emit(isHelp: true);
  }

  Future<void> _toggleCondensation() async {
    if (_current != 1) return;
    final revision = ++_previewRevision;
    if (_showCondensation) {
      setState(() => _showCondensation = false);
      return;
    }
    if (!widget.enabled) return;
    if (!_quiet) {
      await _clip.evict(configuration: createLocalImageConfiguration(context));
    }
    if (!mounted ||
        revision != _previewRevision ||
        _current != 1 ||
        !widget.enabled) {
      return;
    }
    setState(() {
      _showCondensation = true;
      _message = _explanations[1];
    });
    _emit(isHelp: true);
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Reise eines Wassertropfens',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const Text(
              'Ein möglicher Weg im Wasserkreislauf. Tippe auf die nächste Station.'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (var index = 0; index < _stations.length; index++)
              Semantics(
                selected: _current == index,
                value: _current == index ? 'Wasser ist hier' : null,
                child: OutlinedButton.icon(
                  key: ValueKey('water-step-$index'),
                  onPressed: widget.enabled ? () => _choose(index) : null,
                  icon: _current == index && widget.enabled
                      ? LumoPointedObject(targetId: 'water-step-$index',
                          reduceMotion: _quiet, child: Icon(_stations[index].$1))
                      : Icon(_stations[index].$1),
                  label: Text(_stations[index].$2),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: const Color(0xff143d40),
                    backgroundColor:
                        _current == index ? const Color(0xffb5e3d6) : null,
                    side: BorderSide(
                        color: _attempt == index
                            ? const Color(0xff98621c)
                            : const Color(0xff507d76)),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 10),
          Semantics(
              liveRegion: true,
              child: Text(_message, key: const ValueKey('water-way-note'))),
          const SizedBox(height: 6),
          Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const ValueKey('water-way-explain'),
                style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: const Color(0xff143d40)),
                onPressed: widget.enabled ? _explain : null,
                icon: const Icon(Icons.lightbulb_outline),
                label: const Text('Lumo erklärt es anders'),
              )),
          if (_current == 1) ...[
            Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  key: const ValueKey('water-condensation-toggle'),
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: const Color(0xff143d40)),
                  onPressed: widget.enabled || _showCondensation
                      ? _toggleCondensation
                      : null,
                  icon: Icon(_showCondensation
                      ? Icons.close_rounded
                      : (_quiet
                          ? Icons.image_outlined
                          : Icons.play_arrow_rounded)),
                  label: Text(_showCondensation
                      ? 'Beispiel schließen'
                      : 'Beispiel am kalten Glas ansehen'),
                )),
            if (_showCondensation)
              Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Image(
                          key: const ValueKey('water-condensation-asset'),
                          image: _quiet ? _still : _clip,
                          fit: BoxFit.cover,
                          semanticLabel:
                              'Außen am kalten Glas bilden sich kleine Wassertropfen.',
                          errorBuilder: (_, __, ___) => const Center(
                              child: Text(
                            'An der Außenseite des kalten Glases können sich kleine Tropfen bilden.',
                            textAlign: TextAlign.center,
                          )),
                        )),
                  )),
          ],
        ],
      );
}

class _CircuitPainter extends CustomPainter {
  const _CircuitPainter(this.closed, this.wire);
  final bool closed;
  final bool wire;
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = const Color(0xff237a78)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final x = size.width * .16,
        far = size.width * .85,
        a = size.width * .38,
        b = size.width * .63;
    final top = 15.0, bottom = size.height - 12, mid = size.height * .5;
    void line(double x1, double y1, double x2, double y2) =>
        canvas.drawLine(Offset(x1, y1), Offset(x2, y2), pen);
    line(x, mid - 5, x, top);
    line(x, top, a, top);
    line(a, top, b, closed ? top : top - 12);
    line(b, top, far, top);
    line(far, top, far, mid - 20);
    line(far, mid + 20, far, bottom);
    line(far, bottom, wire ? x : b, bottom);
    if (!wire) line(x, bottom, a, bottom);
    line(x, bottom, x, mid + 5);
    line(x - 12, mid - 5, x + 12, mid - 5);
    line(x - 6, mid + 5, x + 6, mid + 5);
    for (final point in [Offset(a, top), Offset(b, top)]) {
      canvas.drawCircle(point, 4, pen);
    }
  }

  @override
  bool shouldRepaint(_CircuitPainter old) =>
      old.closed != closed || old.wire != wire;
}
