import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../widgets/baby_tutor/lumo_board_pointing.dart';
import '../../theme/lumo_visual_tokens.dart';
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
      ).firstMatch(raw) ??
      RegExp(
        r'\b(?:schreibt|schreibe|zeichne)\s+(?:man\s+|ich\s+)?(?:ein\s+)?([A-ZÄÖÜ])\s*[.!?]*$',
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

typedef LumoTraceCoaching = ({String hint, String voice});

/// Feedback describes the child's stroke. These short spoken reactions are
/// existing Original-Fox recordings; the exact hint stays alongside the ink.
LumoTraceCoaching lumoCallTraceCoaching(
    List<Offset> guide, List<Offset> attempt,
    {required int retries}) {
  final steady = retries >= 1;
  if (guide.isEmpty || attempt.isEmpty) {
    return (
      hint: 'Probier den Strich mit mir.',
      voice:
          'Du schaffst das! Wir probieren es gemeinsam. Zuerst schauen wir genau hin.'
    );
  }
  if ((attempt.first - guide.first).distance > 13) {
    return (
      hint: 'Starte am orangefarbenen Punkt.',
      voice: steady
          ? 'Das war schwierig. Versuchen wir es einfacher.'
          : 'Schau mal so:'
    );
  }
  if (_length(attempt) < _length(guide) * .70) {
    return (
      hint: 'Zeichne noch ein Stück bis zum Ende.',
      voice: steady
          ? 'Knapp daneben, versuchen wir es nochmal!'
          : 'Fast! Schau nochmal.'
    );
  }
  return (
    hint: 'Bleib näher an der Spur. Ich zeig es noch mal.',
    voice: steady
        ? 'Das war schwierig. Versuchen wir es einfacher.'
        : 'Schau noch einmal genau hin.'
  );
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
    this.buildLumo,
    this.onCoaching,
  });

  final List<String> symbols;
  final bool quiet;
  final ValueChanged<LumoTraceFeedback> onFeedback;
  final VoidCallback onClose;
  final ValueChanged<bool>? onTracePointerActive;
  final void Function(LumoTraceCoaching cue, bool correct, bool finished)?
      onCoaching;
  final Widget Function(
      double size, double contact, LumoBoardAim aim, bool walking)? buildLumo;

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
  static const _approachEnd = .25;
  static const _drawEnd = .81;
  var _retry = false;
  var _tries = 0;
  LumoTraceCoaching? _cue;
  int? _pointer;
  List<Offset> _ink = [];
  final _finished = <List<Offset>>[];
  final _frame = ChangeNotifier();

  LetterTemplate get _template => _traceTemplate(widget.symbols[_symbol])!;
  List<List<Offset>> get _paths => _template.demoStrokes;
  bool get _complete => _step == _paths.length;

  bool get _entering => _showing && _lead.value < _approachEnd;
  double get _drawFraction =>
      ((_lead.value - _approachEnd) / (_drawEnd - _approachEnd)).clamp(0, 1);

  void _demonstrate() {
    _lead.stop();
    _showing = !widget.quiet;
    _lead.duration = const Duration(milliseconds: 1220);
    if (_showing) {
      _lead.forward(from: 0);
    } else {
      // Reduced motion still reveals only the current stroke.
      _lead.value = 1;
    }
  }

  void _reset() {
    _pointer = null;
    _step = 0;
    _finished.clear();
    _ink = [];
    _retry = false;
    _tries = 0;
    _cue = null;
    _demonstrate();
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
    _demonstrate();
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
    final finalStroke = _step + 1 == _paths.length;
    final coaching = matches
        ? (
            hint: finalStroke
                ? 'Geschafft! Das ist dein ${_template.letter}.'
                : 'Der Strich sitzt. Schau, wie es weitergeht.',
            voice: finalStroke
                ? (_step.isEven
                    ? 'Super! Das hast du toll gemacht!'
                    : 'Voll richtig!')
                : (_step.isEven ? 'Genau richtig!' : 'Spitze, weiter so!')
          )
        : lumoCallTraceCoaching(_paths[_step], _ink, retries: _tries);
    _lead.stop();
    setState(() {
      _retry = !matches;
      _cue = coaching;
      _tries = matches ? 0 : _tries + 1;
      if (matches) {
        _finished.add(_ink);
        _step++;
      }
      _ink = [];
      if (!_complete) _demonstrate();
    });
    widget.onCoaching?.call(coaching, matches, _complete);
    if (!matches) widget.onFeedback(LumoTraceFeedback.retry);
    if (_complete) widget.onFeedback(LumoTraceFeedback.complete);
  }

  Widget _foregroundLumo(Size size) {
    final build = widget.buildLumo;
    if (build == null) return const SizedBox.shrink();
    return Positioned.fill(
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: Listenable.merge([_lead, _frame]),
          builder: (_, __) {
            final character = (size.shortestSide * .53).clamp(96.0, 230.0);
            final path = _paths[math.min(_step, _paths.length - 1)];
            final inkTip =
                _boardPoint(size, _point(path, _length(path) * _drawFraction));
            final resting =
                Offset(character * .06, size.height - character * 1.06);
            // The feet stay on the stage instead of climbing with the ink.
            // A long writing stylus extends from the anchored paw to the board.
            final drawing = Offset(
                (inkTip.dx - character * .70 - 42)
                    .clamp(0, size.width - character),
                resting.dy);
            final entering = Curves.easeInOut
                .transform((_lead.value / _approachEnd).clamp(0, 1));
            final retreating = Curves.easeInOut.transform(
                ((_lead.value - _drawEnd) / (1 - _drawEnd)).clamp(0, 1));
            final holdingChalk =
                _showing && !_entering && _lead.value < _drawEnd;
            final spot = _showing
                ? Offset.lerp(resting, drawing, entering * (1 - retreating))!
                : resting;
            final palm = spot + Offset(character * .70, character * .50);
            final contact = _showing ? entering * (1 - retreating) : 0.0;
            final gaze = !_showing && _ink.isNotEmpty
                ? _boardPoint(size, _ink.last)
                : inkTip;
            return Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned(
                  left: spot.dx,
                  top: spot.dy,
                  child: KeyedSubtree(
                    key: const ValueKey('lumo-call-chalk-foreground-actor'),
                    child: build(character, contact, LumoBoardAim(palm, gaze),
                        _showing && (_entering || retreating > 0)),
                  ),
                ),
                if (holdingChalk)
                  Positioned.fill(
                    child: CustomPaint(
                      key: const ValueKey('lumo-call-chalk-tip'),
                      painter: _TraceStylusPainter(palm, inkTip),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final target = _template.letter;
    return DecoratedBox(
      key: const ValueKey('lumo-call-trace-coach'),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [LumoVisualTokens.lessonPanel, LumoVisualTokens.glassDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: const Color(0x8853DDFD)),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: EdgeInsets.fromLTRB(9, 3, 8, 8),
                child: Text('SCHREIBTAFEL',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      letterSpacing: 1.4,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: LumoVisualTokens.cyanBright,
                    )),
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                  maxWidth:
                      math.min(700, MediaQuery.sizeOf(context).height * .94)),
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
                      _ink.clear();
                      _frame.notifyListeners();
                    },
                    child: CustomPaint(
                      painter: _TracePainter(_paths, _finished, _ink, _step,
                          _showing, _approachEnd, _drawEnd, _lead, _frame),
                      size: size,
                    ),
                  );
                  return Semantics(
                    label: 'Schreibtafel für $target',
                    child: RepaintBoundary(
                      key: const ValueKey('lumo-call-shared-chalkboard'),
                      child: Stack(children: [paper, _foregroundLumo(size)]),
                    ),
                  );
                }),
              ),
            ),
            if (_cue case final cue?)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 7, 10, 0),
                child: Semantics(
                  liveRegion: true,
                  child: Text(cue.hint,
                      key: const ValueKey('lumo-call-chalk-coaching'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontFamily: 'Nunito',
                          color: LumoVisualTokens.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15)),
                ),
              ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _complete || _pointer != null
                      ? null
                      : () => setState(() {
                            _retry = false;
                            _demonstrate();
                          }),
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
                  AnimatedBuilder(
                    animation: _lead,
                    builder: (_, __) => Semantics(
                      liveRegion: true,
                      child: Chip(
                        avatar: Icon(
                            _showing ? Icons.edit_outlined : Icons.touch_app,
                            color: const Color(0xFF145CBE)),
                        label: Text(_entering
                            ? 'Lumo geht zur Tafel'
                            : _showing
                                ? 'Lumo zeichnet Strich ${_step + 1}'
                                : _retry
                                    ? 'Noch mal: Strich ${_step + 1}'
                                    : 'Du zeichnest Strich ${_step + 1}'),
                      ),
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

Offset _boardPoint(Size size, Offset point) =>
    size.center(Offset.zero) +
    (point - const Offset(50, 50)) * (size.shortestSide * .008);

class _TraceStylusPainter extends CustomPainter {
  const _TraceStylusPainter(this.palm, this.tip);
  final Offset palm, tip;
  @override
  void paint(Canvas canvas, Size size) {
    final cap = Offset.lerp(palm, tip, .91)!;
    final grip = Offset.lerp(palm, tip, .18)!;
    canvas.drawLine(
        grip,
        cap,
        Paint()
          ..color = const Color(0xFF174362)
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round);
    canvas.drawLine(
        cap,
        tip,
        Paint()
          ..color = const Color(0xFFE87314)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_TraceStylusPainter old) =>
      old.palm != palm || old.tip != tip;
}

class _TracePainter extends CustomPainter {
  _TracePainter(this.paths, this.finished, this.ink, this.step, this.showing,
      this.approachEnd, this.drawEnd, this.lead, Listenable frame)
      : super(repaint: Listenable.merge([lead, frame]));
  final List<List<Offset>> paths;
  final List<List<Offset>> finished;
  final List<Offset> ink;
  final int step;
  final bool showing;
  final double approachEnd, drawEnd;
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
    if (step < paths.length && lead.value >= approachEnd) {
      final current = paths[step];
      final t = showing
          ? ((lead.value - approachEnd) / (drawEnd - approachEnd))
              .clamp(0.0, 1.0)
          : 1.0;
      final arc = _length(current) * t;
      if (t > 0) {
        final samples = [
          for (var j = 0; j <= 24; j++) _point(current, arc * j / 24)
        ];
        stroke(samples, showing ? _orange : const Color(0xFFE9B583),
            showing ? 5 : 4);
      }
    }
    for (final p in finished) {
      stroke(p, _blue, 5);
    }
    stroke(ink, _blue, 5);
    if (ink.isNotEmpty) {
      canvas.drawCircle(pos(ink.last), 6, Paint()..color = _blue);
    }
  }

  @override
  bool shouldRepaint(_TracePainter old) => true;
}
