import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/tutoring/lumo_call/board/lumo_board_media_catalog.dart';
import '../../domain/tutoring/lumo_call/board/lumo_board_scene.dart';
import '../../domain/tutoring/lumo_call/board/lumo_board_schema.dart';
import '../../widgets/baby_tutor/lumo_board_pointing.dart';
import 'lumo_board_bausteine.dart';
import 'lumo_board_graphics.dart';
import 'lumo_board_tafel_inhalte.dart';

/// Renderer der universellen Anruf-Tafel (Schema `lumo.board.v1`).
///
/// Wird innerhalb von `LumoCallBoardView` auf der bestehenden
/// `LumoTeachingBoardSurface` gezeigt (gleiche Farben wie die übrigen
/// Anruf-Tafeln). Zeigt nur geprüfte Daten; Text wird nie interpretiert.
class LumoBoardSceneView extends StatefulWidget {
  const LumoBoardSceneView({
    super.key,
    required this.scene,
    required this.quiet,
    this.media,
    this.onAnswer,
  });

  final LumoBoardScene scene;
  final bool quiet;
  final LumoBoardMediaLibrary? media;
  final ValueChanged<LumoBoardAnswer>? onAnswer;

  static const ring = Color(0xFFFFEB3B);
  static const colors = {
    LumoBoardColor.yellow: Color(0xFFFFEB3B),
    LumoBoardColor.green: Color(0xFF81C784),
    LumoBoardColor.red: Color(0xFFE57373),
    LumoBoardColor.blue: Color(0xFF4FC3F7),
    LumoBoardColor.orange: Color(0xFFFFB74D),
    LumoBoardColor.purple: Color(0xFFBA68C8),
  };
  static const palette = [
    Color(0xFF4FC3F7),
    Color(0xFFFFB74D),
    Color(0xFF81C784),
    Color(0xFFBA68C8),
  ];

  @override
  State<LumoBoardSceneView> createState() => _LumoBoardSceneViewState();
}

class _LumoBoardSceneViewState extends State<LumoBoardSceneView> {
  final _stack = GlobalKey();
  final _keys = <String, GlobalKey>{};
  Map<String, Rect> _rects = const {};
  final _input = TextEditingController();
  late final LumoBoardMediaLibrary _media =
      widget.media ?? LumoBoardMediaLibrary();

  LumoBoardScene get s => widget.scene;
  Duration get _d =>
      widget.quiet ? Duration.zero : const Duration(milliseconds: 350);

  GlobalKey _k(String id, [int? part]) =>
      _keys.putIfAbsent(part == null ? id : '$id#$part', GlobalKey.new);

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _measure() {
    if (s.arrows.isEmpty) {
      if (_rects.isNotEmpty) setState(() => _rects = const {});
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final root = _stack.currentContext?.findRenderObject();
      if (root is! RenderBox || !root.hasSize) return;
      final next = <String, Rect>{};
      for (final e in _keys.entries) {
        final box = e.value.currentContext?.findRenderObject();
        if (box is RenderBox && box.hasSize && box.attached) {
          final o = box.localToGlobal(Offset.zero, ancestor: root);
          next[e.key] = o & box.size;
        }
      }
      if (!_sameRects(next, _rects)) setState(() => _rects = next);
    });
  }

  static bool _sameRects(Map<String, Rect> a, Map<String, Rect> b) {
    if (a.length != b.length) return false;
    for (final e in a.entries) {
      if (b[e.key] != e.value) return false;
    }
    return true;
  }

  Color? _mark(String id, [int? part]) {
    final m = s.markFor(id, part);
    return m == null ? null : LumoBoardSceneView.colors[m.color];
  }

  bool _pointed(String id, [int? part]) {
    final p = s.pointer;
    return p != null && p.target == id && (p.part == null || p.part == part);
  }

  Widget _target(String id, int? part, Widget child) {
    final pointed =
        _pointed(id, part) && (part != null || s.pointer?.part == null);
    final keyed = KeyedSubtree(key: _k(id, part), child: child);
    return pointed ? LumoBoardPointerTarget(child: keyed) : keyed;
  }

  @override
  Widget build(BuildContext context) {
    _measure();
    final step = s.step;
    final ask = s.ask;
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (step != null) _stepHeader(step),
        for (final slot in LumoBoardSlot.values) _slot(slot),
        if (ask != null) _ask(ask),
      ],
    );
    return Stack(key: _stack, clipBehavior: Clip.none, children: [
      body,
      if (s.arrows.isNotEmpty)
        Positioned.fill(
          child: IgnorePointer(
            child: TweenAnimationBuilder<double>(
              key: ValueKey('arrows-${s.arrows.length}'),
              tween: Tween(begin: widget.quiet ? 1 : 0, end: 1),
              duration: _d,
              builder: (context, t, _) => CustomPaint(
                key: const ValueKey('lumo-board-arrows'),
                painter: _ArrowPainter(
                    s.arrows, _rects, t, DefaultTextStyle.of(context).style),
              ),
            ),
          ),
        ),
    ]);
  }

  Widget _stepHeader(LumoBoardStep step) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(children: [
          Container(
            key: const ValueKey('lumo-board-step'),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white12,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('Schritt ${step.index} von ${step.total}',
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ),
          const SizedBox(width: 8),
          if (step.title != null)
            Expanded(
              child: Text(step.title!,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16)),
            ),
        ]),
      );

  Widget _slot(LumoBoardSlot slot) {
    final items = s.inSlot(slot);
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [for (final e in items) _element(e)],
      ),
    );
  }

  Widget _element(LumoBoardElement e) {
    final Widget inner = switch (e) {
      LumoBoardContentElement(:final content) => _content(e.id, content),
      LumoBoardGroupElement(:final group) => _group(e.id, group),
      LumoBoardGraphicElement(:final graphic) => _graphic(e.id, graphic),
    };
    final whole = _mark(e.id);
    final framed = AnimatedContainer(
      duration: _d,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: whole ?? Colors.transparent, width: whole == null ? 0 : 3),
        boxShadow: whole == null
            ? null
            : [BoxShadow(color: whole.withValues(alpha: .35), blurRadius: 10)],
      ),
      child: inner,
    );
    // Ändert sich der Inhalt (z. B. „= ?“ → „= 632“), darf der alte Inhalt
    // nicht mitgebaut werden: seine Zeige-Schlüssel (GlobalKeys der Teile)
    // gäbe es sonst doppelt. Wie bei _pileMotion: genau ein Ziel; der neue
    // Inhalt blendet ein.
    return _target(
      e.id,
      null,
      AnimatedSwitcher(
        duration: _d,
        layoutBuilder: (current, previous) => current ?? const SizedBox(),
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: ScaleTransition(
              scale: Tween(begin: .92, end: 1.0).animate(a), child: child),
        ),
        child: KeyedSubtree(
          key: ValueKey('lumo-board-el-${e.id}-${_signature(e)}'),
          child: framed,
        ),
      ),
    );
  }

  static String _signature(LumoBoardElement e) => switch (e) {
        LumoBoardContentElement(:final content) => switch (content) {
            LumoBoardText(:final text) => 't$text',
            LumoBoardMath(:final text) => 'm$text',
            LumoBoardTens(:final tens, :final ones) => 'n$tens.$ones',
            LumoBoardDots(:final count) => 'd$count',
            LumoBoardSyllables(:final parts) => 's${parts.join('-')}',
            LumoBoardWordCard(:final text) => 'w$text',
            LumoBoardProcess(:final steps) => 'p${steps.join('>')}',
            LumoBoardColumn(:final rows, :final op) => 'c$op${rows.join('|')}',
            LumoBoardTimesRow(:final factor) => 'r$factor',
            LumoBoardArray(:final rows, :final cols, :final split) =>
              'a$rows.$cols.$split',
            LumoBoardWords(:final parts) => 'x${parts.join(' ')}',
            // Zähler, weggenommene Stücke und Sprünge gehören nicht zur
            // Signatur: sie ändern sich im selben Bild und werden dort
            // bewegt statt ausgetauscht.
            LumoBoardFraction(:final den, :final shape, :final pick) =>
              'f$den.${shape.name}.$pick',
            LumoBoardNumberLine(:final from, :final to, :final start) =>
              'l$from.$to.$start',
            LumoBoardMoney(:final cents) => 'e${cents.join('.')}',
            LumoBoardBars(:final labels, :final values, :final style) =>
              'b${style.name}${labels.join('|')}${values.join('.')}',
          },
        LumoBoardGroupElement() => 'g',
        LumoBoardGraphicElement(:final graphic) => 'i${graphic.mediaId}',
      };

  // ------------------------------------------------------------ Inhalte

  Widget _content(String id, LumoBoardContent c) => switch (c) {
        LumoBoardText(:final text) => Text(text,
            key: ValueKey('lumo-board-text-$id'),
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 18)),
        LumoBoardMath() => _math(id, c),
        LumoBoardTens(:final tens, :final ones, :final color) =>
          _tens(id, tens, ones, LumoBoardSceneView.colors[color]!),
        LumoBoardDots(:final count, :final color) =>
          _dots(id, count, LumoBoardSceneView.colors[color]!),
        LumoBoardSyllables(:final parts) => _syllablesWithBows(id, parts),
        LumoBoardWordCard(:final text, :final note) => _card(id, text, note),
        LumoBoardProcess(:final steps) => _process(id, steps),
        LumoBoardColumn() => _tafel(id).column(c),
        LumoBoardTimesRow() => _tafel(id).timesRow(c),
        LumoBoardArray(:final rows, :final split) when id == 'bruchband' =>
          _fractionBand(id, rows, split ?? 0),
        LumoBoardArray(:final color) =>
          _tafel(id).array(c, LumoBoardSceneView.colors[color]!),
        LumoBoardWords() => _tafel(id).words(c),
        LumoBoardFraction(:final color) => LumoBoardBruchBild(
            bruch: c,
            zugriff: _baustein(id),
            farbe: LumoBoardSceneView.colors[color]!,
            onGewaehlt: _pickAnswer()),
        LumoBoardNumberLine(:final color) => LumoBoardZahlenstrahlBild(
            line: c,
            zugriff: _baustein(id),
            farbe: LumoBoardSceneView.colors[color]!),
        LumoBoardMoney() => LumoBoardGeldBild(money: c, zugriff: _baustein(id)),
        LumoBoardBars() => LumoBoardBalkenBild(bars: c, zugriff: _baustein(id)),
      };

  LumoBoardTeilZugriff _baustein(String id) => LumoBoardTeilZugriff(
        id: id,
        duration: _d,
        partMark: (p) => _partMark(id, p),
        pointed: (p) => _pointed(id, p),
        target: (p, child) => _target(id, p, child),
      );

  /// Angetippte Bruchstücke beantworten die offene Zahlenfrage.
  ValueChanged<int>? _pickAnswer() {
    final ask = s.ask;
    final answer = widget.onAnswer;
    if (ask == null ||
        answer == null ||
        ask.answerKind != LumoBoardAnswerKind.number) {
      return null;
    }
    return (n) => answer(LumoBoardAnswer(
        questionId: ask.id, kind: ask.answerKind, value: '$n'));
  }

  Widget _fractionBand(String id, int total, int chosen) => Semantics(
    label: '$chosen von $total gleich großen Teilen markiert',
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('$chosen', style: const TextStyle(
            color: Color(0xFF75D6FF), fontSize: 24, fontWeight: FontWeight.w900)),
        Container(width: 31, height: 2, color: Colors.white70),
        Text('$total', style: const TextStyle(
            color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 0; i < total; i++)
          _target(id, i, Container(
              key: ValueKey('lumo-bruchband-$i'),
              height: 45, width: 35,
              decoration: BoxDecoration(
                color: _partMark(id, i) ??
                    (i < chosen ? const Color(0xFF237BE5) : const Color(0xFFE3F1FC)),
                border: Border.all(color: _pointed(id, i)
                    ? const Color(0xFFFFCC54) : const Color(0xFF1F548C), width: 1.4),
              ),
          )),
        ]),
      ]),
    ),
  );

  LumoBoardTafelTeile _tafel(String id) => LumoBoardTafelTeile(
        id: id,
        duration: _d,
        partMark: (p) => _partMark(id, p),
        pointed: (p) => _pointed(id, p),
        target: (p, child) => _target(id, p, child),
      );

  Widget _math(String id, LumoBoardMath m) {
    final tokens = m.tokens;
    return Wrap(
      key: ValueKey('lumo-board-math-$id'),
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        for (var i = 0; i < tokens.length; i++)
          _target(
            id,
            i,
            AnimatedContainer(
              duration: _d,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: _mark(id, i) != null && s.markFor(id, i)?.part != null
                    ? _mark(id, i)!.withValues(alpha: .3)
                    : Colors.transparent,
              ),
              child: Text(tokens[i],
                  style: TextStyle(
                      color: RegExp(r'^\d+$').hasMatch(tokens[i])
                          ? Colors.white
                          : LumoBoardSceneView.ring,
                      fontWeight: FontWeight.w800,
                      fontSize: 26)),
            ),
          ),
      ],
    );
  }

  Widget _rod(Color color) => Container(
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

  Widget _dot(Color c, {bool empty = false, double size = 18, Color? ring}) =>
      AnimatedContainer(
        duration: _d,
        width: size,
        height: size,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: empty ? Colors.white12 : c,
          shape: BoxShape.circle,
          border: Border.all(
              color: ring ?? Colors.white24, width: ring == null ? 1.2 : 3),
        ),
      );

  Widget _tens(String id, int tens, int ones, Color color) => Column(
        key: ValueKey('lumo-board-tens-$id'),
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${tens * 10 + ones}',
              style: const TextStyle(color: Colors.white70, fontSize: 13)),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (var i = 0; i < tens; i++) _target(id, i, _rod(color)),
              for (var i = 0; i < ones; i++)
                _target(id, tens + i,
                    _dot(color, size: 14, ring: _mark(id, tens + i))),
            ],
          ),
        ],
      );

  /// Plättchen im Zehnerfeld (2 × 5); leere Plätze bis zur nächsten 10 sind
  /// sichtbar und adressierbar (`part` = count … nächste 10 − 1).
  Widget _dots(String id, int count, Color color) {
    final frames = math.max(1, (count / 10).ceil());
    return Column(
      key: ValueKey('lumo-board-dots-$id'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$count',
            style: const TextStyle(color: Colors.white70, fontSize: 13)),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (var f = 0; f < frames; f++)
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white30),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                for (var r = 0; r < 2; r++)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    for (var c = 0; c < 5; c++)
                      () {
                        final i = f * 10 + r * 5 + c;
                        return _target(
                            id,
                            i,
                            _dot(color,
                                empty: i >= count,
                                ring: _pointed(id, i)
                                    ? LumoBoardSceneView.ring
                                    : _mark(id, i) != null &&
                                            s.markFor(id, i)?.part != null
                                        ? _mark(id, i)
                                        : null));
                      }(),
                  ]),
              ]),
            ),
        ]),
      ],
    );
  }

  Widget _syllables(String id, List<String> parts) => Wrap(
        key: ValueKey('lumo-board-syllables-$id'),
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < parts.length; i++)
            _target(
              id,
              i,
              AnimatedContainer(
                key: ValueKey('lumo-board-syllable-$id-$i'),
                duration: _d,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: LumoBoardSceneView.palette[i % 4]
                      .withValues(alpha: _partMark(id, i) != null ? 1 : .6),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: _partMark(id, i) ?? Colors.white24,
                      width: _partMark(id, i) != null ? 4 : 1.5),
                ),
                child: Text(parts[i],
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Colors.black87)),
              ),
            ),
        ],
      );

  /// Silben mit Silbenbögen darunter (Tafel-Nachhilfe). Die Karten selbst
  /// bleiben unverändert; der Bogen wird nur ergänzt.
  Widget _syllablesWithBows(String id, List<String> parts) {
    final chips = _syllables(id, parts) as Wrap;
    return Wrap(
      key: ValueKey('lumo-board-syllables-$id'),
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < chips.children.length; i++)
          IntrinsicWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                chips.children[i],
                SizedBox(
                  key: ValueKey('lumo-board-bow-$id-$i'),
                  height: 12,
                  child: CustomPaint(
                    painter: LumoSilbenbogenPainter(
                        _partMark(id, i) ?? LumoBoardSceneView.ring),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Color? _partMark(String id, int part) {
    final m = s.markFor(id, part);
    if (m == null || m.part == null) return null;
    return LumoBoardSceneView.colors[m.color];
  }

  Widget _card(String id, String text, String? note) => Container(
        key: ValueKey('lumo-board-card-$id'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8E1),
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
                color: Colors.black38, blurRadius: 4, offset: Offset(0, 2))
          ],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(text,
              style: const TextStyle(
                  color: Color(0xFF3E2723),
                  fontSize: 20,
                  fontWeight: FontWeight.w800)),
          if (note != null)
            Text(note,
                style: const TextStyle(color: Color(0xFF6D4C41), fontSize: 12)),
        ]),
      );

  Widget _process(String id, List<String> steps) => Wrap(
        key: ValueKey('lumo-board-process-$id'),
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 6,
        children: [
          for (var i = 0; i < steps.length; i++) ...[
            _target(
              id,
              i,
              AnimatedContainer(
                duration: _d,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _partMark(id, i)?.withValues(alpha: .28) ??
                      Colors.white10,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: _pointed(id, i)
                          ? LumoBoardSceneView.ring
                          : _partMark(id, i) ?? Colors.white30,
                      width:
                          _pointed(id, i) || _partMark(id, i) != null ? 3 : 1),
                ),
                child: Text(steps[i],
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700)),
              ),
            ),
            if (i < steps.length - 1)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 3),
                child: Icon(Icons.arrow_forward,
                    color: LumoBoardSceneView.ring, size: 18),
              ),
          ],
        ],
      );

  Widget _group(String id, LumoBoardGroup g) => Column(
        key: ValueKey('lumo-board-group-$id'),
        mainAxisSize: MainAxisSize.min,
        children: [
          if (g.label != null)
            Text(g.label!,
                style: const TextStyle(color: Colors.white, fontSize: 15)),
          if (g.pool > 0) ...[
            const SizedBox(height: 4),
            Text('Noch zu verteilen: ${g.pool}',
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
            Wrap(alignment: WrapAlignment.center, children: [
              for (var i = 0; i < g.pool; i++)
                _dot(const Color(0xFFFFB74D), size: 10),
            ]),
          ],
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < g.groups; i++)
                _target(
                  id,
                  i,
                  AnimatedContainer(
                    key: ValueKey('lumo-board-bowl-$id-$i'),
                    duration: _d,
                    width: 64,
                    constraints: const BoxConstraints(minHeight: 40),
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: _pointed(id, i)
                              ? LumoBoardSceneView.ring
                              : _partMark(id, i) ??
                                  LumoBoardSceneView.palette[i % 4],
                          width: _pointed(id, i) || _partMark(id, i) != null
                              ? 3
                              : 1.5),
                    ),
                    child: Wrap(alignment: WrapAlignment.center, children: [
                      for (var j = 0; j < g.perGroup; j++)
                        _dot(LumoBoardSceneView.palette[i % 4], size: 10),
                    ]),
                  ),
                ),
            ],
          ),
        ],
      );

  Widget _graphic(String id, LumoBoardShowGraphic g) {
    final res = _media.resolveNow(g.mediaId);
    final alt = res.entry?.altText ?? 'Bild';
    final Widget picture = switch (res) {
      LumoMediaVector() => TweenAnimationBuilder<double>(
          tween: Tween(begin: widget.quiet ? 1 : 0, end: 1),
          duration:
              widget.quiet ? Duration.zero : const Duration(milliseconds: 900),
          builder: (context, t, _) => CustomPaint(
            painter: LumoBoardGraphics.painterFor(g.mediaId, t),
            size: const Size(220, 140),
          ),
        ),
      LumoMediaBytes(:final bytes) =>
        Image.memory(bytes, width: 220, height: 140, fit: BoxFit.contain),
      LumoMediaFallback() => const SizedBox(
          width: 220,
          height: 140,
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.image_outlined, color: Colors.white54, size: 40),
            Text('Bild kommt später',
                style: TextStyle(color: Colors.white54, fontSize: 12)),
          ]),
        ),
    };
    return Semantics(
      image: true,
      label: alt,
      child: Container(
        key: ValueKey('lumo-board-graphic-$id'),
        width: 228,
        height: 148,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFF0F2B2A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white24),
        ),
        child: Stack(children: [
          Positioned.fill(
              child: ClipRRect(
                  borderRadius: BorderRadius.circular(10), child: picture)),
          for (var i = 0; i < g.labels.length; i++)
            Align(
              alignment:
                  Alignment(g.labels[i].x * 2 - 1, g.labels[i].y * 2 - 1),
              child: _target(
                id,
                i,
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color:
                        _partMark(id, i) ?? Colors.black.withValues(alpha: .65),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(g.labels[i].text,
                      style: TextStyle(
                          color: _partMark(id, i) == null
                              ? Colors.white
                              : Colors.black87,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  // ------------------------------------------------------------ Frage

  Widget _ask(LumoBoardAsk ask) {
    final answer = widget.onAnswer;
    void send(Object value) => answer?.call(LumoBoardAnswer(
        questionId: ask.id, kind: ask.answerKind, value: value));
    Widget chip(String label, Object value, String key) => Padding(
          padding: const EdgeInsets.all(4),
          child: FilledButton.tonal(
            key: ValueKey(key),
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: answer == null ? null : () => send(value),
            child: Text(label, style: const TextStyle(fontSize: 16)),
          ),
        );
    final controls = switch (ask.answerKind) {
      LumoBoardAnswerKind.choice => Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < ask.choices.length; i++)
              chip(ask.choices[i], ask.choices[i], 'lumo-board-choice-$i'),
          ],
        ),
      LumoBoardAnswerKind.yesNo => Wrap(
          alignment: WrapAlignment.center,
          children: [
            chip('Ja', true, 'lumo-board-yes'),
            chip('Nein', false, 'lumo-board-no'),
          ],
        ),
      _ => answer == null
          ? const SizedBox.shrink()
          : Row(children: [
              Expanded(
                child: TextField(
                  key: const ValueKey('lumo-board-input'),
                  controller: _input,
                  maxLength:
                      ask.answerKind == LumoBoardAnswerKind.number ? 4 : 48,
                  keyboardType: ask.answerKind == LumoBoardAnswerKind.number
                      ? TextInputType.number
                      : TextInputType.text,
                  style: const TextStyle(color: Colors.white, fontSize: 20),
                  decoration: InputDecoration(
                    counterText: '',
                    isDense: true,
                    hintText: ask.answerKind == LumoBoardAnswerKind.syllables
                        ? 'z. B. Ba-na-ne'
                        : null,
                    hintStyle: const TextStyle(color: Colors.white38),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(4),
                child: FilledButton(
                  key: const ValueKey('lumo-board-submit'),
                  style:
                      FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () {
                    final v = _input.text.trim();
                    if (v.isEmpty) return;
                    _input.clear();
                    send(v);
                  },
                  child: const Text('OK'),
                ),
              ),
            ]),
    };
    return AnimatedContainer(
      key: ValueKey('lumo-board-ask-${ask.id}'),
      duration: _d,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(14),
        border:
            Border.all(color: LumoBoardSceneView.ring.withValues(alpha: .7)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          const Icon(Icons.help_outline, color: LumoBoardSceneView.ring),
          const SizedBox(width: 6),
          Expanded(
            child: Text(ask.question,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
          ),
        ]),
        controls,
      ]),
    );
  }
}

class _ArrowPainter extends CustomPainter {
  _ArrowPainter(this.arrows, this.rects, this.t, this.base);
  final List<LumoBoardArrow> arrows;
  final TextStyle base;
  final Map<String, Rect> rects;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = LumoBoardSceneView.ring
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final a in arrows) {
      final from =
          rects[a.fromPart == null ? a.from : '${a.from}#${a.fromPart}'] ??
              rects[a.from];
      final to =
          rects[a.toPart == null ? a.to : '${a.to}#${a.toPart}'] ?? rects[a.to];
      if (from == null || to == null) continue;
      final self = a.from == a.to;
      final start = self ? from.bottomCenter : _edge(from, to.center);
      final end = self ? to.bottomCenter : _edge(to, from.center);
      final mid = self
          ? Offset((start.dx + end.dx) / 2, math.max(start.dy, end.dy) + 26)
          : Offset((start.dx + end.dx) / 2, (start.dy + end.dy) / 2 - 14);
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy);
      final metric = path.computeMetrics().firstOrNull;
      if (metric == null) continue;
      final shown = metric.extractPath(0, metric.length * t);
      canvas.drawPath(shown, paint);
      if (t >= 1) {
        final tan = metric.getTangentForOffset(metric.length);
        if (tan != null) {
          final dir = tan.vector / tan.vector.distance;
          final normal = Offset(-dir.dy, dir.dx);
          final tip = tan.position;
          canvas.drawPath(
              Path()
                ..moveTo(tip.dx, tip.dy)
                ..lineTo((tip - dir * 10 + normal * 5).dx,
                    (tip - dir * 10 + normal * 5).dy)
                ..lineTo((tip - dir * 10 - normal * 5).dx,
                    (tip - dir * 10 - normal * 5).dy)
                ..close(),
              Paint()..color = LumoBoardSceneView.ring);
        }
        final label = a.label;
        if (label != null) {
          final tp = TextPainter(
            text: TextSpan(
                text: label,
                style: base.copyWith(
                    color: LumoBoardSceneView.ring,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: 140);
          final box = Rect.fromCenter(
              center: mid, width: tp.width + 10, height: tp.height + 4);
          canvas.drawRRect(
              RRect.fromRectAndRadius(box, const Radius.circular(6)),
              Paint()..color = const Color(0xE6183C3B));
          tp.paint(canvas, mid - Offset(tp.width / 2, tp.height / 2));
        }
      }
    }
  }

  static Offset _edge(Rect r, Offset toward) {
    final c = r.center;
    final d = toward - c;
    if (d.distance == 0) return c;
    final sx = d.dx == 0 ? double.infinity : (r.width / 2) / d.dx.abs();
    final sy = d.dy == 0 ? double.infinity : (r.height / 2) / d.dy.abs();
    return c + d * math.min(sx, sy);
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter old) =>
      old.arrows != arrows || old.rects != rects || old.t != t;
}
