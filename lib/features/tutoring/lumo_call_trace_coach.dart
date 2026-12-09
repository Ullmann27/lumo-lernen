import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../widgets/baby_tutor/lumo_board_pointing.dart';
import '../writing/writing_engine.dart';

enum LumoTraceFeedback { retry, complete }

/// Deliberately narrow: route a request to *form* a letter or number, not a
/// mention of a symbol, an arithmetic question or free-text writing.
List<String> lumoCallTraceSymbols(String input) {
  final raw = input.trim();
  if (raw.isEmpty || raw.length > 180) return const [];
  final cue = RegExp(
    r'\b(schreib\w*|nachfahr\w*|zeichn\w*|mal\w*|zeig\w*)\b',
    caseSensitive: false,
  );
  final abc = RegExp(r'\b(abc|alphabet)\b', caseSensitive: false);
  final learning = RegExp(r'\b(merk\w*|lern\w*|üb\w*)\b', caseSensitive: false);
  if (abc.hasMatch(raw) && (cue.hasMatch(raw) || learning.hasMatch(raw))) {
    return LetterTemplates.uppercaseLetters.toList()..sort();
  }
  if (!cue.hasMatch(raw)) return const [];
  final letter = RegExp(
    r'(?:buchstab(?:e|en)|[gG]ro(?:ß|ss)es|[kK]leines)\s+([A-Za-zÄÖÜäöüß])(?=\s|[,.!?]|$)',
    caseSensitive: false,
  ).firstMatch(raw);
  if (letter != null) {
    var symbol = letter.group(1)!;
    final descriptor = letter.group(0)!.toLowerCase();
    if (descriptor.startsWith('kleines')) {
      symbol = symbol.toLowerCase();
    } else if (descriptor.startsWith('gro')) {
      symbol = symbol.toUpperCase();
    }
    return _traceTemplate(symbol) != null ? [symbol] : const [];
  }
  final direct = RegExp(
        r'\b(?:zahl|ziffer)\s+(\d{1,3}|null|eins|zwei|drei|vier|fünf|fuenf|sechs|sieben|acht|neun)\s*[.!?]*$',
        caseSensitive: false,
      ).firstMatch(raw) ??
      RegExp(
        r'\bschreib\w*\s+(?:man\s+|ich\s+|bitte\s+)?(\d{1,3})\s*[.!?]*$',
        caseSensitive: false,
      ).firstMatch(raw);
  if (direct == null) return const [];
  const digits = {
    'null': '0',
    'eins': '1',
    'zwei': '2',
    'drei': '3',
    'vier': '4',
    'fünf': '5',
    'fuenf': '5',
    'sechs': '6',
    'sieben': '7',
    'acht': '8',
    'neun': '9',
  };
  final token = direct.group(1)!.toLowerCase();
  return (digits[token] ?? token).split('');
}

LetterTemplate? _traceTemplate(String symbol) {
  final template = LetterTemplates.all[symbol];
  if (template != null) return template;
  final baseKey = const {'ä': 'a', 'ö': 'o', 'ü': 'u'}[symbol];
  if (baseKey == null) return null;
  final base = LetterTemplates.all[baseKey]!;
  // Keep the familiar lower-case body and reserve space for two dot taps.
  final strokes = [
    for (final stroke in base.demoStrokes)
      [for (final p in stroke) Offset(p.dx, 18 + p.dy * .88)],
    [const Offset(40, 35)],
    [const Offset(61, 35)],
  ];
  return LetterTemplate(
      letter: symbol,
      expectedStrokes: base.expectedStrokes,
      minStrokes: strokes.length,
      maxStrokes: strokes.length,
      demoStrokes: strokes,
      description: '$symbol: Zwei Punkte gehören dazu.');
}

/// Measure a completed stroke in the taught 100×100 coordinate space.
/// Landmark order and local direction matter, not just bounding box.
bool lumoCallTraceMatches(List<Offset> guideline, List<Offset> attempt) {
  if (guideline.isEmpty ||
      attempt.isEmpty ||
      !attempt.every((p) => p.dx.isFinite && p.dy.isFinite)) return false;
  const endpointTolerance = 13.0;
  if ((attempt.first - guideline.first).distance > endpointTolerance ||
      (attempt.last - guideline.last).distance > endpointTolerance)
    return false;
  final model = _length(guideline);
  if (model < 3) {
    return attempt
        .every((p) => (p - guideline.first).distance < endpointTolerance);
  }
  final actual = _length(attempt);
  if (actual < model * .70 || actual > model * 1.45) return false;
  for (var i = 0; i <= 24; i++) {
    final t = i / 24;
    if ((_point(guideline, model * t) - _point(attempt, actual * t)).distance >
        14) {
      return false;
    }
  }
  return true;
}

double _length(List<Offset> stroke) {
  var distance = 0.0;
  for (var i = 1; i < stroke.length; i++) {
    distance += (stroke[i] - stroke[i - 1]).distance;
  }
  return distance;
}

Offset _point(List<Offset> stroke, double distance) {
  for (var i = 1; i < stroke.length; i++) {
    final part = (stroke[i] - stroke[i - 1]).distance;
    if (part > 0 && distance <= part) {
      return Offset.lerp(stroke[i - 1], stroke[i], distance / part)!;
    }
    distance -= part;
  }
  return stroke.last;
}

class LumoCallTraceCoach extends StatefulWidget {
  const LumoCallTraceCoach({
    super.key,
    required this.symbols,
    required this.quiet,
    required this.onFeedback,
    required this.onClose,
    this.onTracePointerActive,
  });

  final List<String> symbols;
  final bool quiet;
  final ValueChanged<LumoTraceFeedback> onFeedback;
  final VoidCallback onClose;
  final ValueChanged<bool>? onTracePointerActive;

  @override
  State<LumoCallTraceCoach> createState() => _LumoCallTraceCoachState();
}

class _LumoCallTraceCoachState extends State<LumoCallTraceCoach>
    with SingleTickerProviderStateMixin {
  late final AnimationController _lead = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (mounted && _showing && status == AnimationStatus.completed) {
        setState(() => _showing = false);
      }
    });
  var _symbol = 0;
  var _step = 0;
  var _showing = false;
  var _retry = false;
  int? _pointer;
  List<Offset> _ink = [];
  final _finished = <List<Offset>>[];
  final _frame = ChangeNotifier();

  LetterTemplate get _template => _traceTemplate(widget.symbols[_symbol])!;
  List<List<Offset>> get _paths => _template.demoStrokes;
  bool get _complete => _step == _paths.length;

  void _startGuide({required bool full}) {
    _lead.stop();
    _lead.duration = full
        ? Duration(milliseconds: 700 + _paths.length * 620)
        : const Duration(milliseconds: 1150);
    if (!widget.quiet) {
      _lead.forward(from: 0);
    } else {
      _lead.value = 0;
    }
  }

  void _reset() {
    _pointer = null;
    _step = 0;
    _finished.clear();
    _ink = [];
    _retry = false;
    _lead.reset();
  }

  void _advance() {
    if (_symbol + 1 == widget.symbols.length) {
      widget.onClose();
      return;
    }
    setState(() {
      _symbol++;
      _reset();
    });
  }

  @override
  void initState() {
    super.initState();
    if (!widget.quiet) {
      _showing = true;
      _startGuide(full: true);
    }
  }

  @override
  void dispose() {
    _lead.dispose();
    _frame.dispose();
    super.dispose();
  }

  Offset _normalize(Offset p, Size size) {
    final edge = size.shortestSide * .80;
    return (p - size.center(Offset.zero)) * (100 / edge) + const Offset(50, 50);
  }

  void _begin(PointerDownEvent event, Size size) {
    if (_pointer != null || _showing || _complete) return;
    _pointer = event.pointer;
    widget.onTracePointerActive?.call(true);
    _ink = [_normalize(event.localPosition, size)];
    _startGuide(full: false);
    _frame.notifyListeners();
  }

  void _move(PointerMoveEvent event, Size size) {
    if (_pointer != event.pointer || _ink.length >= 1800) return;
    final p = _normalize(event.localPosition, size);
    if ((p - _ink.last).distance > .4) _ink.add(p);
    _frame.notifyListeners();
  }

  void _finish(PointerUpEvent event, Size size) {
    if (_pointer != event.pointer) return;
    _pointer = null;
    widget.onTracePointerActive?.call(false);
    final end = _normalize(event.localPosition, size);
    if ((end - _ink.last).distance > .4) _ink.add(end);
    final matches = lumoCallTraceMatches(_paths[_step], _ink);
    _lead.stop();
    setState(() {
      _retry = !matches;
      if (matches) {
        _finished.add(_ink);
        _step++;
      }
      _ink = [];
    });
    if (!matches) {
      _startGuide(full: false);
      widget.onFeedback(LumoTraceFeedback.retry);
    }
    if (_complete) widget.onFeedback(LumoTraceFeedback.complete);
  }

  @override
  Widget build(BuildContext context) {
    final target = _template.letter;
    return DecoratedBox(
      key: const ValueKey('lumo-call-trace-coach'),
      decoration: BoxDecoration(
        color: const Color(0xFF102947),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Text(target,
                style: const TextStyle(
                    fontSize: 35,
                    color: Colors.white,
                    fontWeight: FontWeight.w700)),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AspectRatio(
                aspectRatio: 1.34,
                child: LayoutBuilder(builder: (context, c) {
                  final size = Size(c.maxWidth, c.maxHeight);
                  final paper = Listener(
                    key: const ValueKey('lumo-call-trace-canvas'),
                    behavior: HitTestBehavior.opaque,
                    onPointerDown: (e) => _begin(e, size),
                    onPointerMove: (e) => _move(e, size),
                    onPointerUp: (e) => _finish(e, size),
                    onPointerCancel: (e) {
                      if (_pointer != e.pointer) return;
                      _pointer = null;
                      widget.onTracePointerActive?.call(false);
                      _lead.stop();
                      _ink.clear();
                      _frame.notifyListeners();
                    },
                    child: CustomPaint(
                      painter: _TracePainter(_paths, _finished, _ink, _step,
                          _showing, _retry, _lead, _frame),
                      size: size,
                    ),
                  );
                  return Semantics(
                    label: 'Schreibtafel für $target',
                    child: _complete
                        ? paper
                        : LumoBoardPointerTarget(child: paper),
                  );
                }),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _complete
                      ? null
                      : () {
                          setState(() {
                            _pointer = null;
                            _ink = [];
                            _showing = !widget.quiet;
                            _retry = false;
                          });
                          _startGuide(full: true);
                        },
                  icon: const Icon(Icons.play_arrow_rounded,
                      color: Color(0xFFFFAA45)),
                  label: const Text('Vormachen'),
                ),
                if (_complete)
                  FilledButton.icon(
                    onPressed: _advance,
                    icon: const Icon(Icons.check_rounded),
                    label: Text(_symbol + 1 == widget.symbols.length
                        ? 'Fertig'
                        : 'Weiter'),
                  )
                else
                  Semantics(
                    liveRegion: true,
                    child: Chip(
                      avatar: Icon(
                          _retry ? Icons.replay_rounded : Icons.touch_app,
                          color: const Color(0xFF145CBE)),
                      label: Text(_retry ? 'Noch mal' : 'Du bist dran'),
                    ),
                  ),
                IconButton(
                    tooltip: 'Zurück zum Gespräch',
                    onPressed: widget.onClose,
                    icon: const Icon(Icons.close, color: Colors.white)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TracePainter extends CustomPainter {
  _TracePainter(this.paths, this.finished, this.ink, this.step, this.showing,
      this.retry, this.lead, Listenable frame)
      : super(repaint: Listenable.merge([lead, frame]));
  final List<List<Offset>> paths;
  final List<List<Offset>> finished;
  final List<Offset> ink;
  final int step;
  final bool showing;
  final bool retry;
  final Animation<double> lead;

  static const _orange = Color(0xFFE87314);
  static const _blue = Color(0xFF145CBE);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)));
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFFF7FBFF));
    final edge = size.shortestSide * .80;
    final factor = edge / 100;
    final origin = size.center(Offset.zero) - Offset(edge / 2, edge / 2);
    Offset pos(Offset p) => origin + p * factor;
    Paint pen(Color color, double width) => Paint()
      ..color = color
      ..strokeWidth = width
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void stroke(List<Offset> points, Color color, double width) {
      if (points.isEmpty) return;
      if (points.length == 1) {
        canvas.drawCircle(pos(points.first), width / 2, Paint()..color = color);
      } else {
        final first = pos(points.first);
        final path = Path()..moveTo(first.dx, first.dy);
        for (final p in points.skip(1).map(pos)) {
          path.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(path, pen(color, width));
      }
    }

    for (final y in [10.0, 50.0, 90.0]) {
      canvas.drawLine(
          Offset(12, origin.dy + y * factor),
          Offset(size.width - 12, origin.dy + y * factor),
          pen(const Color(0xFFD8E6FA), 1.5));
    }
    for (final p in paths) {
      stroke(p, const Color(0xFFBCD2ED), 6);
    }
    for (final p in finished) {
      stroke(p, _blue, 5);
    }
    stroke(ink, _blue, 5);
    if (ink.isNotEmpty) {
      canvas.drawCircle(pos(ink.last), 6, Paint()..color = _blue);
    }
    if (!showing && step >= paths.length) return;
    if (showing) {
      final progress = lead.value * paths.length;
      final i = math.min(progress.floor(), paths.length - 1);
      for (var j = 0; j < i; j++) {
        stroke(paths[j], _orange, 5);
      }
      final current = paths[i];
      final arc = _length(current) * (progress - i).clamp(0, 1);
      final samples = [
        for (var j = 0; j <= 24; j++) _point(current, arc * j / 24)
      ];
      stroke(samples, _orange, 5);
      canvas.drawCircle(pos(samples.last), 7, Paint()..color = _orange);
    } else {
      final path = paths[step];
      final t = ink.isEmpty && !retry ? 0.0 : lead.value;
      canvas.drawCircle(
          pos(_point(path, _length(path) * t)), 7, Paint()..color = _orange);
    }
  }

  @override
  bool shouldRepaint(_TracePainter old) => true;
}
