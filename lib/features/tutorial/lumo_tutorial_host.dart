import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../app/app_state.dart';
import '../../theme/lumo_visual_tokens.dart';
import 'lumo_tutorial.dart';

/// Liegt über der ganzen App und führt durch die echte Oberfläche: dunkler
/// Schleier, Leuchtrahmen um das echte Bedienelement, LUMOs Sprechblase und
/// „Überspringen“. Nur die markierte Stelle nimmt Berührungen an.
class LumoTutorialHost extends StatefulWidget {
  const LumoTutorialHost({super.key, required this.child, this.tutorial});

  final Widget child;

  /// Für Prüfungen; sonst die eine Tour der App.
  final LumoTutorial? tutorial;

  @override
  State<LumoTutorialHost> createState() => _LumoTutorialHostState();
}

class _LumoTutorialHostState extends State<LumoTutorialHost>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _appKey = GlobalKey(debugLabel: 'LumoTutorialHost.app');
  final _layerKey = GlobalKey(debugLabel: 'LumoTutorialHost.layer');
  final _shield = _ProbeShield();
  late final LumoTutorial _tutorial = widget.tutorial ?? LumoTutorial.instance;
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );
  Timer? _timer;
  Rect? _hole;
  Rect? _look;
  RenderBox? _holeBox;
  String? _stepId;
  int _seekWait = 0;
  bool _seekWrapped = false;
  int _nudgeSeen = 0;
  bool _wrong = false;
  int _sinceScroll = 99;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tutorial.addListener(_changed);
    _changed();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tutorial.removeListener(_changed);
    _timer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Im Hintergrund wird nichts beobachtet und nichts weitergezählt.
    if (state == AppLifecycleState.resumed) {
      _changed();
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _changed() {
    final step = _tutorial.step;
    if (step == null) {
      _timer?.cancel();
      _timer = null;
      _hole = null;
      _look = null;
      _holeBox = null;
      _stepId = null;
      _wrong = false;
    } else {
      if (step.id != _stepId) {
        _stepId = step.id;
        _hole = null;
        _look = null;
        _holeBox = null;
        _wrong = false;
        _nudgeSeen = _tutorial.nudge;
        _sinceScroll = 99;
        _seekWait = 0;
        _seekWrapped = false;
      } else if (_tutorial.nudge != _nudgeSeen) {
        _nudgeSeen = _tutorial.nudge;
        _wrong = true;
      }
      _timer ??= Timer.periodic(LumoTutorial.tick, (_) => _observe());
    }
    if (mounted) setState(() {});
  }

  bool get _quiet => _tutorial.quiet || MediaQuery.disableAnimationsOf(context);

  void _observe() {
    final step = _tutorial.step;
    if (!mounted || step == null) return;
    final scan = _Scan(_tutorial)..run(_scanRoot());
    Rect? hole;
    final arrived = step.done?.call(scan) ?? false;
    if (!step.passive &&
        !arrived &&
        !_tutorial.asking &&
        step.targets.isNotEmpty &&
        step.here(scan)) {
      hole = _visibleRect(scan, step.targets);
      if (hole == null && !step.targets.any(scan.has)) _seek(scan);
    } else {
      _holeBox = null;
    }
    // Erklärschritt: LUMO rahmt ein, worüber er spricht – ohne Durchlass.
    Rect? look;
    final shown = step.look;
    if (shown != null && !_tutorial.asking && step.here(scan)) {
      look = _visibleRect(scan, [shown], touch: false);
    }
    _tutorial.observe(scan, targetVisible: hole != null);
    if (!mounted) return;
    if (hole != _hole || look != _look) {
      setState(() {
        _hole = hole;
        _look = look;
      });
    }
  }

  /// Nur die oberste Seite zählt; darunter liegende Seiten bleiben aufgebaut,
  /// sind aber nicht zu sehen.
  Element? _scanRoot() {
    final route = _tutorial.routes.topRoute;
    final inRoute = route is ModalRoute<dynamic> ? route.subtreeContext : null;
    final context = inRoute ?? _appKey.currentContext;
    return context is Element ? context : null;
  }

  Rect? _visibleRect(_Scan scan, List<String> targets, {bool touch = true}) {
    final layer = _layerKey.currentContext?.findRenderObject();
    if (layer is! RenderBox || !layer.hasSize) return null;
    final screen = Offset.zero & layer.size;
    final viewId = View.of(context).viewId;
    Element? offscreen;
    for (final pattern in targets) {
      for (final element in scan.matching(pattern)) {
        final box = element.renderObject;
        if (box is! RenderBox || !box.attached || !box.hasSize) continue;
        final rect = MatrixUtils.transformRect(
            box.getTransformTo(layer), Offset.zero & box.size);
        // Sichtbar ist nur, was weder aus dem Bild noch aus einem
        // Rollbereich herausragt.
        var seen = rect.intersect(screen);
        var window = screen;
        for (RenderObject? node = box.parent;
            node != null && !identical(node, layer);
            node = node.parent) {
          if (node is RenderBox &&
              node.hasSize &&
              (node is RenderAbstractViewport ||
                  node is RenderClipRect ||
                  node is RenderClipRRect)) {
            final clip = MatrixUtils.transformRect(
                node.getTransformTo(layer), Offset.zero & node.size);
            seen = seen.intersect(clip);
            window = window.intersect(clip);
          }
        }
        // Genug zu sehen: der größte Teil des Ziels – oder, wenn das Ziel
        // größer als sein Rollbereich ist, der größte Teil dieses Bereichs.
        final needWidth = math.min(rect.width, window.width) * .75;
        final needHeight = math.min(rect.height, window.height) * .75;
        if (rect.isEmpty ||
            seen.width <= 0 ||
            seen.height <= 0 ||
            seen.width < needWidth ||
            seen.height < needHeight) {
          offscreen ??= element;
          continue;
        }
        if (!touch) return seen;
        if (!_touchable(box, layer, seen, viewId)) {
          offscreen ??= element;
          continue;
        }
        _holeBox = box;
        return seen;
      }
    }
    if (touch) _holeBox = null;
    // Das Ziel ist aufgebaut, aber aus dem Bild gerollt: sanft hinrollen.
    if (offscreen != null && ++_sinceScroll > 8) {
      _sinceScroll = 0;
      final target = offscreen;
      unawaited(Scrollable.ensureVisible(
        target,
        alignment: .5,
        duration: _quiet ? Duration.zero : const Duration(milliseconds: 240),
      ).catchError((Object _) {}));
    }
    return null;
  }

  /// Das Ziel ist noch nicht aufgebaut, weil es weiter unten auf der Seite
  /// liegt: Lumo rollt die Seite selbst dorthin, einmal ganz hinunter und
  /// wieder an den Anfang.
  void _seek(_Scan scan) {
    if (++_seekWait < 4) return;
    _seekWait = 0;
    ScrollPosition? page;
    for (final scrollable in scan.scrollables) {
      if (!scrollable.mounted) continue;
      final position = scrollable.position;
      if (position.axis != Axis.vertical ||
          !position.hasContentDimensions ||
          position.maxScrollExtent <= 0) {
        continue;
      }
      if (page == null || position.viewportDimension > page.viewportDimension) {
        page = position;
      }
    }
    if (page == null) return;
    double to;
    if (page.pixels >= page.maxScrollExtent - 1) {
      if (_seekWrapped) return;
      _seekWrapped = true;
      to = 0;
    } else {
      to = math.min(
          page.maxScrollExtent, page.pixels + page.viewportDimension * .7);
    }
    if (_quiet) {
      page.jumpTo(to);
    } else {
      unawaited(page.animateTo(to,
          duration: const Duration(milliseconds: 260), curve: Curves.easeOut));
    }
  }

  /// Ein Tipp im Leuchtrahmen geht nur durch, wenn er wirklich das Ziel
  /// trifft und nichts, was daneben oder darüber liegt.
  bool _passes(Offset global) {
    final box = _holeBox;
    if (box == null || !box.attached) return false;
    final wasOpen = _shield.open;
    _shield.open = true;
    try {
      final result = HitTestResult();
      WidgetsBinding.instance
          .hitTestInView(result, global, View.of(context).viewId);
      for (final entry in result.path) {
        RenderObject? node =
            entry.target is RenderObject ? entry.target as RenderObject : null;
        for (var depth = 0; node != null && depth < 60; depth++) {
          if (identical(node, box)) return true;
          node = node.parent;
        }
      }
    } finally {
      _shield.open = wasOpen;
    }
    return false;
  }

  /// Das Ziel ist wirklich antippbar: An einer seiner Stellen trifft ein
  /// Tipp das Ziel selbst und nichts, was darüber liegt.
  bool _touchable(RenderBox box, RenderBox layer, Rect rect, int viewId) {
    _shield.open = true;
    try {
      for (final spot in const [
        Alignment.center,
        Alignment(-.5, 0),
        Alignment(.5, 0),
        Alignment(0, -.5),
        Alignment(0, .5),
      ]) {
        final at = layer.localToGlobal(spot.withinRect(rect));
        final result = HitTestResult();
        WidgetsBinding.instance.hitTestInView(result, at, viewId);
        for (final entry in result.path) {
          RenderObject? node = entry.target is RenderObject
              ? entry.target as RenderObject
              : null;
          for (var depth = 0; node != null && depth < 60; depth++) {
            if (identical(node, box)) return true;
            node = node.parent;
          }
        }
      }
    } finally {
      _shield.open = false;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final step = _tutorial.step;
    final quiet = _quiet;
    if (step != null && !quiet && !step.passive) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else if (_pulse.isAnimating) {
      _pulse.stop();
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        KeyedSubtree(key: _appKey, child: widget.child),
        if (step != null)
          _ProbeShieldBox(
            key: _layerKey,
            shield: _shield,
            child: _layer(context, step, quiet),
          ),
      ],
    );
  }

  Widget _layer(BuildContext context, LumoTutorialStep step, bool quiet) {
    final hole = _hole?.inflate(6);
    final look = _look?.inflate(6);
    final lost = _tutorial.targetLost;
    // Eine fremde Seite obenauf oder ein nicht sichtbares Ziel: nichts
    // sperren, damit das Kind nie festsitzt.
    final free = step.passive || _tutorial.away || (lost && hole == null);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (!free)
          _Barrier(
            key: const ValueKey('tutorial-barrier'),
            hole: _tutorial.settling ? null : hole,
            passes: _passes,
            onBlocked: _tutorial.wrongTap,
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, _) => CustomPaint(
                painter: _SpotlightPainter(
                  hole: _tutorial.settling ? null : hole ?? look,
                  glow: quiet ? .6 : _pulse.value,
                  strong: _wrong,
                  lookOnly: hole == null && look != null,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        if (step.passive)
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: _SkipButton(onPressed: _tutorial.askSkip, chip: true),
              ),
            ),
          )
        else if (!_tutorial.away)
          _bubble(context, step, hole ?? look, lost),
        if (_tutorial.asking) _confirm(context),
      ],
    );
  }

  Widget _bubble(
      BuildContext context, LumoTutorialStep step, Rect? hole, bool lost) {
    final settings = _tutorial.appState?.state.settings;
    final audible = step.say != null &&
        settings != null &&
        settings.voiceEnabled &&
        settings.soundEnabled;
    final waiting = !step.explains;
    // Die Sprechblase liegt nie über dem markierten Ziel: Sie nimmt den
    // größten freien Platz daneben, darüber oder darunter.
    return CustomSingleChildLayout(
      delegate: _BubbleLayout(hole, MediaQuery.paddingOf(context)),
      child: LayoutBuilder(builder: (context, box) {
        final compact = box.maxWidth < 340 || box.maxHeight < 250;
        return Material(
          key: const ValueKey('tutorial-bubble'),
          color: LumoVisualTokens.navigation,
          elevation: 12,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(
                color: LumoVisualTokens.cyanBright, width: 1.6),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(compact ? 10 : 14, compact ? 8 : 12,
                compact ? 8 : 12, compact ? 6 : 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!compact) ...[
                      const _LumoFace(),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _Stations(station: step.station),
                            const SizedBox(height: 6),
                            Text(
                              step.text,
                              key: const ValueKey('tutorial-text'),
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                color: LumoVisualTokens.white,
                                fontSize: compact ? 17 : 19,
                                height: 1.25,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            for (final (icon, line) in step.points)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Row(children: [
                                  Icon(icon,
                                      color: LumoVisualTokens.gold, size: 26),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(line,
                                        style: const TextStyle(
                                          fontFamily: 'Nunito',
                                          color: LumoVisualTokens.white,
                                          fontSize: 17,
                                          height: 1.2,
                                          fontWeight: FontWeight.w700,
                                        )),
                                  ),
                                ]),
                              ),
                            if (_wrong && waiting && !lost)
                              const Padding(
                                padding: EdgeInsets.only(top: 8),
                                child: Text(
                                  'Tippe dort, wo es golden leuchtet.',
                                  key: ValueKey('tutorial-wrong'),
                                  style: TextStyle(
                                    fontFamily: 'Nunito',
                                    color: LumoVisualTokens.gold,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            if (lost && waiting)
                              const Padding(
                                padding: EdgeInsets.only(top: 8),
                                child: Text(
                                  'Ich sehe den Knopf gerade nicht. '
                                  'Schieb die Seite ein Stück.',
                                  key: ValueKey('tutorial-lost'),
                                  style: TextStyle(
                                    fontFamily: 'Nunito',
                                    color: LumoVisualTokens.gold,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      _SkipButton(onPressed: _tutorial.askSkip),
                      if (audible)
                        IconButton(
                          key: const ValueKey('tutorial-repeat'),
                          tooltip: null,
                          constraints:
                              const BoxConstraints(minWidth: 48, minHeight: 48),
                          onPressed: _tutorial.repeat,
                          icon: const Icon(Icons.volume_up_rounded,
                              color: LumoVisualTokens.cyanBright),
                        ),
                    ]),
                    if (step.explains)
                      _GoldButton(
                        key: const ValueKey('tutorial-next'),
                        label: step.button ?? 'Weiter',
                        icon: Icons.arrow_forward_rounded,
                        onPressed: _tutorial.pressButton,
                      )
                    else if (lost && step.lead != null)
                      _GoldButton(
                        key: const ValueKey('tutorial-lead'),
                        label: 'Lumo bringt dich hin',
                        icon: Icons.near_me_rounded,
                        onPressed: _tutorial.leadThere,
                      )
                    else
                      const _Waiting(),
                  ],
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _confirm(BuildContext context) {
    return ColoredBox(
      color: const Color(0xD9020B22),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Material(
                key: const ValueKey('tutorial-skip-question'),
                color: LumoVisualTokens.navigation,
                elevation: 16,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                  side: const BorderSide(
                      color: LumoVisualTokens.cyanBright, width: 1.6),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Row(children: [
                        _LumoFace(),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Tutorial überspringen?',
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              color: LumoVisualTokens.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 18),
                      _GoldButton(
                        key: const ValueKey('tutorial-skip-no'),
                        label: 'Nein, weiterlernen',
                        icon: Icons.school_rounded,
                        onPressed: _tutorial.keepLearning,
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        key: const ValueKey('tutorial-skip-yes'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 56),
                          foregroundColor: LumoVisualTokens.white,
                          side: const BorderSide(
                              color: LumoVisualTokens.cyanBright),
                          textStyle: const TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18)),
                        ),
                        onPressed: () => unawaited(_tutorial.skip()),
                        icon: const Icon(Icons.home_rounded),
                        label: const Text('Ja, zur Startseite'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Blick der Tour auf die oberste Seite der App.
class _Scan implements LumoTutorialView {
  _Scan(this._tutorial);

  final LumoTutorial _tutorial;
  final Map<String, List<Element>> _keys = {};
  final List<String> _texts = [];
  final List<ScrollableState> scrollables = [];

  void run(Element? root) {
    if (root == null) return;
    void visit(Element element) {
      final widget = element.widget;
      final key = widget.key;
      if (key is ValueKey<String>) {
        (_keys[key.value] ??= <Element>[]).add(element);
      }
      if (element is StatefulElement && element.state is ScrollableState) {
        scrollables.add(element.state as ScrollableState);
      }
      if (widget is Text) {
        final data = widget.data ?? widget.textSpan?.toPlainText();
        if (data != null) _texts.add(data);
      }
      element.visitChildren(visit);
    }

    visit(root);
  }

  Iterable<Element> matching(String pattern) sync* {
    if (pattern.endsWith('*')) {
      final start = pattern.substring(0, pattern.length - 1);
      for (final entry in _keys.entries) {
        if (entry.key.startsWith(start)) yield* entry.value;
      }
    } else {
      yield* _keys[pattern] ?? const <Element>[];
    }
  }

  @override
  LumoSection? get section => _tutorial.section;

  @override
  String get route => _tutorial.routes.top;

  @override
  bool has(String pattern) => matching(pattern).isNotEmpty;

  @override
  bool text(String part) => _texts.any((t) => t.contains(part));

  @override
  bool signaled(String name) => _tutorial.hasSignal(name);
}

/// Während die Tour prüft, ob ein Ziel antippbar ist, lässt ihre eigene
/// Fläche die Probe-Berührung durch.
class _ProbeShield {
  bool open = false;
}

class _ProbeShieldBox extends SingleChildRenderObjectWidget {
  const _ProbeShieldBox({super.key, required this.shield, super.child});

  final _ProbeShield shield;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderProbeShield(shield);

  @override
  void updateRenderObject(
          BuildContext context, _RenderProbeShield renderObject) =>
      renderObject.shield = shield;
}

class _RenderProbeShield extends RenderProxyBox {
  _RenderProbeShield(this.shield);

  _ProbeShield shield;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      !shield.open && super.hitTest(result, position: position);
}

/// Sperrt alles außer der markierten Stelle. Dort geht die Berührung an das
/// echte Bedienelement darunter.
/// Legt die Sprechblase in den größten freien Bereich neben dem Ziel.
class _BubbleLayout extends SingleChildLayoutDelegate {
  _BubbleLayout(this.hole, this.safe);

  final Rect? hole;
  final EdgeInsets safe;

  static const double _gap = 10;
  static const double _maxWidth = 560;

  (Rect, Alignment) _place(Size size) {
    final area = Rect.fromLTRB(safe.left + _gap, safe.top + _gap,
        size.width - safe.right - _gap, size.height - safe.bottom - _gap);
    final spot = hole;
    if (spot == null) return (area, Alignment.bottomCenter);
    final choices = <(Rect, Alignment)>[
      (
        Rect.fromLTRB(area.left, spot.bottom + _gap, area.right, area.bottom),
        Alignment.bottomCenter
      ),
      (
        Rect.fromLTRB(area.left, area.top, area.right, spot.top - _gap),
        Alignment.topCenter
      ),
      (
        Rect.fromLTRB(spot.right + _gap, area.top, area.right, area.bottom),
        Alignment.bottomCenter
      ),
      (
        Rect.fromLTRB(area.left, area.top, spot.left - _gap, area.bottom),
        Alignment.bottomCenter
      ),
    ];
    var best = choices.first;
    var bestScore = -1.0;
    for (final choice in choices) {
      final rect = choice.$1;
      if (rect.width < 230 || rect.height < 96) continue;
      final score =
          math.min(rect.width, _maxWidth) * math.min(rect.height, 300);
      if (score > bestScore) {
        bestScore = score;
        best = choice;
      }
    }
    if (bestScore < 0) {
      // Das Ziel füllt fast das ganze Bild: unten ein schmaler Streifen.
      return (
        Rect.fromLTRB(
            area.left, area.bottom - area.height * .4, area.right, area.bottom),
        Alignment.bottomCenter
      );
    }
    return best;
  }

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final rect = _place(constraints.biggest).$1;
    return BoxConstraints(
      maxWidth: math.max(0, math.min(rect.width, _maxWidth)),
      maxHeight: math.max(0, rect.height),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final (rect, alignment) = _place(size);
    return alignment.inscribe(childSize, rect).topLeft;
  }

  @override
  bool shouldRelayout(_BubbleLayout old) =>
      old.hole != hole || old.safe != safe;
}

class _Barrier extends SingleChildRenderObjectWidget {
  const _Barrier(
      {super.key,
      required this.hole,
      required this.passes,
      required this.onBlocked,
      super.child});

  final Rect? hole;
  final bool Function(Offset global) passes;
  final VoidCallback onBlocked;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBarrier(hole, passes, onBlocked);

  @override
  void updateRenderObject(BuildContext context, _RenderBarrier renderObject) {
    renderObject
      ..hole = hole
      ..passes = passes
      ..onBlocked = onBlocked;
  }
}

class _RenderBarrier extends RenderProxyBox {
  _RenderBarrier(this.hole, this.passes, this.onBlocked);

  Rect? hole;
  bool Function(Offset global) passes;
  VoidCallback onBlocked;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if ((hole?.contains(position) ?? false) &&
        passes(localToGlobal(position))) {
      return false;
    }
    result.add(BoxHitTestEntry(this, position));
    return true;
  }

  @override
  void handleEvent(PointerEvent event, covariant BoxHitTestEntry entry) {
    if (event is PointerDownEvent) onBlocked();
  }
}

class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter(
      {required this.hole,
      required this.glow,
      required this.strong,
      this.lookOnly = false});

  final Rect? hole;
  final double glow;
  final bool strong;

  /// Nur zum Hinschauen: heller Rahmen ohne Gold, denn Gold heißt „tippen“.
  final bool lookOnly;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Path()..addRect(Offset.zero & size);
    final spot = hole;
    if (spot == null) {
      canvas.drawPath(all, Paint()..color = const Color(0x8C020B22));
      return;
    }
    final shape = RRect.fromRectAndRadius(spot, const Radius.circular(18));
    canvas.drawPath(
      Path.combine(PathOperation.difference, all, Path()..addRRect(shape)),
      Paint()..color = const Color(0xA6020B22),
    );
    if (lookOnly) {
      canvas.drawRRect(
        shape,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = LumoVisualTokens.cyanBright,
      );
      return;
    }
    // Dezenter goldener Leuchtrahmen; im ruhigen Modus steht er still.
    canvas.drawRRect(
      shape.inflate(2 + 5 * glow),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
        ..color = LumoVisualTokens.gold.withOpacity(.25 + .35 * glow),
    );
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strong ? 5 : 3.5
        ..color = strong ? LumoVisualTokens.goldLight : LumoVisualTokens.gold,
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) =>
      old.hole != hole ||
      old.glow != glow ||
      old.strong != strong ||
      old.lookOnly != lookOnly;
}

class _LumoFace extends StatelessWidget {
  const _LumoFace();

  @override
  Widget build(BuildContext context) => Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: LumoVisualTokens.glassRow,
          border: Border.all(color: LumoVisualTokens.gold, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.asset(
          'assets/baby_tutor/website_v15_portrait.webp',
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          errorBuilder: (_, __, ___) => const Center(
            child: Text('🦊', style: TextStyle(fontSize: 30)),
          ),
        ),
      );
}

class _Stations extends StatelessWidget {
  const _Stations({required this.station});

  final int station;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Station $station von 4',
        excludeSemantics: true,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 1; i <= 4; i++)
            Container(
              width: i == station ? 22 : 10,
              height: 10,
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: i <= station
                    ? LumoVisualTokens.gold
                    : LumoVisualTokens.glassRow,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
        ]),
      );
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.touch_app_rounded, color: LumoVisualTokens.gold, size: 24),
          SizedBox(width: 6),
          Text(
            'Lumo wartet auf dich',
            key: ValueKey('tutorial-waiting'),
            style: TextStyle(
              fontFamily: 'Nunito',
              color: LumoVisualTokens.goldLight,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ]),
      );
}

class _GoldButton extends StatelessWidget {
  const _GoldButton(
      {super.key,
      required this.label,
      required this.icon,
      required this.onPressed});

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 56),
          backgroundColor: LumoVisualTokens.gold,
          foregroundColor: LumoVisualTokens.night,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          textStyle: const TextStyle(
            fontFamily: 'Nunito',
            fontSize: 19,
            fontWeight: FontWeight.w900,
          ),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
      );
}

class _SkipButton extends StatelessWidget {
  const _SkipButton({required this.onPressed, this.chip = false});

  final VoidCallback onPressed;
  final bool chip;

  @override
  Widget build(BuildContext context) => TextButton.icon(
        key: const ValueKey('tutorial-skip'),
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: LumoVisualTokens.white,
          backgroundColor: chip ? const Color(0xE6061839) : null,
          side: chip
              ? const BorderSide(color: LumoVisualTokens.cyanBright)
              : null,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          textStyle: const TextStyle(
            fontFamily: 'Nunito',
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: onPressed,
        icon: const Icon(Icons.skip_next_rounded, size: 22),
        label: const Text('Überspringen'),
      );
}
