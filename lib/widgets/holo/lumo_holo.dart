import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../design/lumo_motion.dart';

/// Gemeinsame Holo-Ebene der Lern-App.
///
/// Eine Aufgabe wird nicht mehr als flache Karte gezeigt, sondern als
/// Projektion: Sie baut sich Zeile für Zeile aus Licht auf, steht mit Tiefe im
/// Raum, schimmert wie eine Hologrammfolie und antwortet auf die Hand des
/// Kindes. Alle Effekte sind reine Darstellung. Sie verändern weder Aufgaben
/// noch Antworten, Sterne oder Lernfortschritt und entfallen vollständig,
/// wenn „Animationen reduzieren“ oder der Ruhemodus gilt.
abstract final class LumoHolo {
  /// Nur für Tests: Dauerlicht ein- oder ausschalten.
  @visibleForTesting
  static bool? debugAmbient;

  /// Das Dauerlicht (Schimmer, Schwebeteilchen) läuft in Widget-Tests nicht,
  /// damit `pumpAndSettle` zur Ruhe kommt. Einflüge sind endlich und laufen.
  static bool get ambient =>
      debugAmbient ??
      (kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST'));

  static const Color cyan = Color(0xFF53DDFD);
  static const Color violet = Color(0xFFA78BFA);
  static const Color mint = Color(0xFF5EE6B8);
  static const Color gold = Color(0xFFFFC94A);
  static const Color rose = Color(0xFFFF8FC7);

  /// Farbfolge der Folie: Fachfarbe zuerst, danach die Regenbogenkante.
  static List<Color> foil(Color accent) => [
        accent,
        violet,
        mint,
        gold.withOpacity(.9),
        rose.withOpacity(.85),
        accent,
      ];
}

/// Projektionsfläche: legt Lichtkante, Folienschimmer, Abtastlinien und den
/// Aufbau aus Licht über ein beliebiges Kind, ohne dessen Größe zu ändern.
class LumoHoloStage extends StatefulWidget {
  const LumoHoloStage({
    super.key,
    required this.child,
    this.accent = LumoHolo.cyan,
    this.flyInId,
    this.burstSerial = 0,
    this.reduceMotion = false,
    this.radius = 24,
    this.tilt = true,
    this.beam = true,
    this.frame = true,
    this.texture = true,
    this.focus = false,
  });

  final Widget child;
  final Color accent;

  /// Kamerafahrt: Hat das Kind die Seite schon nach unten bewegt und beginnt
  /// eine neue Projektion außerhalb des oberen Bildbereichs, gleitet die
  /// Seite zu ihr, bevor sie sich aufbaut. Am Seitenanfang bleibt alles
  /// stehen, damit Lektionskopf, Hilfe und Vorlesen sichtbar sind.
  final bool focus;

  /// Wechselt dieser Wert, baut sich die Projektion neu aus Licht auf.
  final Object? flyInId;

  /// Jede Erhöhung löst einmal den Lichtimpuls (richtige Antwort) aus.
  final int burstSerial;
  final bool reduceMotion;
  final double radius;

  /// Die Fläche neigt sich leicht zur berührenden Hand.
  final bool tilt;

  /// Lichtkegel des Projektors an der Unterkante.
  final bool beam;

  /// Leuchtende Folienkante und Eckmarken.
  final bool frame;

  /// Abtastlinien und Schwebeteilchen. Aus für große Flächen mit Bildern,
  /// damit Motive klar bleiben; Aufbau, Glanz und Lichtimpuls bleiben.
  final bool texture;

  @override
  State<LumoHoloStage> createState() => _LumoHoloStageState();
}

class _LumoHoloStageState extends State<LumoHoloStage>
    with TickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  );
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 820),
    value: 1,
  );
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
    value: 1,
  );
  late final AnimationController _settle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  final ValueNotifier<Offset> _tilt = ValueNotifier(Offset.zero);
  Offset _tiltFrom = Offset.zero;
  bool _quiet = false;
  Object? _shown;
  bool _first = true;

  @override
  void initState() {
    super.initState();
    _settle.addListener(() {
      _tilt.value = Offset.lerp(
        _tiltFrom,
        Offset.zero,
        Curves.easeOutCubic.transform(_settle.value),
      )!;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync(entering: _first);
    _first = false;
  }

  @override
  void didUpdateWidget(covariant LumoHoloStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync(entering: oldWidget.flyInId != widget.flyInId);
    // Nur eine Erhöhung ist ein Erfolg; ein zurückgesetzter Zähler bleibt still.
    if (widget.burstSerial > oldWidget.burstSerial && !_quiet) {
      _burst.forward(from: 0);
    }
  }

  void _sync({required bool entering}) {
    _quiet = widget.reduceMotion || LumoMotion.reduced(context);
    // Große Flächen ohne Rahmen, Lichtkegel und Raster haben kein Dauerlicht:
    // Dort wird nur beim Aufbau und beim Lichtimpuls gezeichnet.
    final ambient = widget.frame || widget.beam || widget.texture;
    if (_quiet || !ambient || !LumoHolo.ambient) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
    if (_quiet) {
      _enter.value = 1;
      _burst.value = 1;
      _tilt.value = Offset.zero;
    } else if (entering && widget.flyInId != null && _shown != widget.flyInId) {
      _enter.forward(from: 0);
    }
    if (entering && widget.focus && _shown != widget.flyInId) _focus();
    _shown = widget.flyInId;
  }

  int _focusTicket = 0;

  void _focus() {
    final ticket = ++_focusTicket;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || ticket != _focusTicket) return;
      final box = context.findRenderObject();
      final scrollable = Scrollable.maybeOf(context);
      if (box is! RenderBox || !box.hasSize || scrollable == null) return;
      final viewport = RenderAbstractViewport.maybeOf(box);
      if (viewport == null) return;
      final position = scrollable.position;
      if (!position.hasContentDimensions) return;
      // Am Seitenanfang bleibt alles stehen: Lektionskopf, Lumo, Hilfe und
      // Vorlesen sind dort zu sehen. Die Fahrt hilft erst, wenn das Kind
      // schon nach unten zu den Antworten gegangen ist.
      if (position.pixels <= position.minScrollExtent + 24) return;
      // Wer die Seite gerade selbst bewegt, behält sie in der Hand – das
      // gilt auch für eine äußere Scrollfläche.
      for (ScrollableState? s = scrollable;
          s != null;
          s = Scrollable.maybeOf(s.context)) {
        if (s.position.isScrollingNotifier.value) return;
      }
      final target = (viewport.getOffsetToReveal(box, 0).offset - 10)
          .clamp(position.minScrollExtent, position.maxScrollExtent);
      final offset = target - position.pixels;
      // Steht die Aufgabe schon im oberen Bereich, bleibt die Seite ruhig.
      if (offset > -24 && offset < position.viewportDimension * .3) return;
      if (_quiet) {
        position.jumpTo(target);
        return;
      }
      _enter.value = 0;
      try {
        await position.animateTo(
          target,
          duration: const Duration(milliseconds: 620),
          curve: Curves.easeInOutCubic,
        );
      } finally {
        if (mounted && ticket == _focusTicket) _enter.forward(from: 0);
      }
    });
  }

  void _pointer(PointerEvent event) {
    if (_quiet || !widget.tilt) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final local = box.globalToLocal(event.position);
    _settle.stop();
    _tilt.value = Offset(
      ((local.dx / box.size.width) * 2 - 1).clamp(-1.0, 1.0),
      ((local.dy / box.size.height) * 2 - 1).clamp(-1.0, 1.0),
    );
  }

  void _release([PointerEvent? _]) {
    if (_tilt.value == Offset.zero) return;
    _tiltFrom = _tilt.value;
    _settle.forward(from: 0);
  }

  @override
  void dispose() {
    _clock.dispose();
    _enter.dispose();
    _burst.dispose();
    _settle.dispose();
    _tilt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(widget.radius);
    final light = Listenable.merge([_clock, _enter, _burst, _tilt]);
    return Listener(
      onPointerDown: _pointer,
      onPointerMove: _pointer,
      onPointerUp: _release,
      onPointerCancel: _release,
      child: AnimatedBuilder(
        animation: Listenable.merge([_enter, _tilt]),
        builder: (context, child) {
          // Immer derselbe Aufbau: Das Kind behält seinen Zustand, wenn die
          // Bewegung endet.
          final enter = Curves.easeOutCubic.transform(_enter.value);
          final tilt = _tilt.value;
          final lift = 1 - enter;
          // In Ruhe bleibt die Fläche unverformt: Schrift wird dann wie
          // überall sonst gestochen scharf gezeichnet.
          final matrix = lift == 0 && tilt == Offset.zero
              ? Matrix4.identity()
              : (Matrix4.identity()
                ..setEntry(3, 2, .0011)
                ..translate(0.0, 22.0 * lift)
                ..rotateX(.32 * lift - tilt.dy * .055)
                ..rotateY(tilt.dx * .07)
                ..scale(.9 + .1 * enter));
          return _HoloPaintTransform(
            transform: matrix,
            child: Opacity(
              opacity: Curves.easeOut
                  .transform((_enter.value * 2.2).clamp(0.0, 1.0)),
              child: child,
            ),
          );
        },
        child: Stack(
          // Die Fläche gibt die Größenvorgaben unverändert an das Kind weiter.
          fit: StackFit.passthrough,
          children: [
            _HoloPaintReveal(enter: _enter, child: widget.child),
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      key: const ValueKey('lumo-holo-light'),
                      painter: _HoloLightPainter(
                        repaint: light,
                        clock: _clock,
                        enter: _enter,
                        burst: _burst,
                        tilt: _tilt,
                        accent: widget.accent,
                        radius: radius,
                        frame: widget.frame,
                        beam: widget.beam,
                        texture: widget.texture,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Die Projektion baut sich von oben nach unten auf. Beschnitten wird nur
/// das Bild: Tippziele sind vom ersten Moment an erreichbar.
class _HoloPaintReveal extends SingleChildRenderObjectWidget {
  const _HoloPaintReveal({required this.enter, super.child});

  final Animation<double> enter;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHoloPaintReveal(enter);

  @override
  void updateRenderObject(
      BuildContext context, _RenderHoloPaintReveal renderObject) {
    renderObject.enter = enter;
  }
}

class _RenderHoloPaintReveal extends RenderProxyBox {
  _RenderHoloPaintReveal(this._enter);

  Animation<double> _enter;
  set enter(Animation<double> value) {
    if (identical(_enter, value)) return;
    if (attached) _enter.removeListener(markNeedsPaint);
    _enter = value;
    if (attached) _enter.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _enter.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _enter.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final t = _enter.value;
    if (child == null) return;
    if (t >= 1) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    final reveal = Curves.easeInOutCubic.transform(t);
    // Etwas Überhang, damit Schatten des Kindes sichtbar bleiben.
    layer = context.pushClipRect(
      needsCompositing,
      offset,
      Rect.fromLTRB(-40, -40, size.width + 40, size.height * reveal),
      super.paint,
      oldLayer: layer is ClipRectLayer ? layer as ClipRectLayer? : null,
    );
  }
}

class _HoloLightPainter extends CustomPainter {
  _HoloLightPainter({
    required Listenable repaint,
    required this.clock,
    required this.enter,
    required this.burst,
    required this.tilt,
    required this.accent,
    required this.radius,
    required this.frame,
    required this.beam,
    required this.texture,
  }) : super(repaint: repaint);

  final Animation<double> clock;
  final Animation<double> enter;
  final Animation<double> burst;
  final ValueListenable<Offset> tilt;
  final Color accent;
  final BorderRadius radius;
  final bool frame;
  final bool beam;
  final bool texture;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = radius.toRRect(rect);
    final t = clock.value;
    final e = enter.value;
    final lean = tilt.value;

    canvas.save();
    canvas.clipRRect(rrect);

    if (texture) {
      // Abtastlinien: feines Raster, das langsam nach oben wandert.
      final drift = (t * 24) % 6;
      final lines = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withOpacity(.0),
            accent.withOpacity(.055),
            accent.withOpacity(.0),
          ],
          stops: const [.0, .5, 1],
          tileMode: TileMode.repeated,
        ).createShader(Rect.fromLTWH(0, -drift, size.width, 6));
      canvas.drawRect(rect, lines);
    }

    // Folienglanz: ein schräges Lichtband, das der Hand folgt.
    final sweep = ((t * 1.35) % 1.6) - .3 + lean.dx * .22;
    final band = Paint()
      ..blendMode = BlendMode.plus
      ..shader = LinearGradient(
        begin: Alignment(-1.6 + sweep * 3.2, -1),
        end: Alignment(-.9 + sweep * 3.2, 1),
        colors: [
          Colors.white.withOpacity(0),
          accent.withOpacity(.10),
          Colors.white.withOpacity(.13),
          LumoHolo.violet.withOpacity(.08),
          Colors.white.withOpacity(0),
        ],
        stops: const [0, .35, .5, .65, 1],
      ).createShader(rect);
    if (frame || beam || texture) canvas.drawRect(rect, band);

    // Lichtkegel des Projektors an der Unterkante.
    if (beam) {
      final pulse = .5 + .5 * math.sin(t * math.pi * 2 * 3);
      final strength = (.16 + .05 * pulse) + (1 - e) * .5;
      final cone = Paint()
        ..blendMode = BlendMode.plus
        ..shader = RadialGradient(
          center: Alignment(lean.dx * .15, 1.25),
          radius: .95,
          colors: [
            accent.withOpacity(strength.clamp(0.0, 1.0)),
            accent.withOpacity(0),
          ],
        ).createShader(rect);
      canvas.drawRect(rect, cone);
    }

    // Schwebeteilchen steigen in der Projektion auf.
    final dots = Paint()..blendMode = BlendMode.plus;
    for (var i = 0; texture && i < 12; i++) {
      final seed = i * 0.6180339887;
      final x = ((seed * 7.13) % 1) * size.width;
      final rise = (t * (.55 + (seed * 3.7) % .6) + seed) % 1;
      final y = size.height * (1.02 - rise * 1.04);
      final twinkle = .5 + .5 * math.sin((t * 6 + seed * 9) * math.pi * 2);
      dots.color = (i.isEven ? accent : Colors.white).withOpacity(
          .10 + .22 * twinkle * (1 - (rise - .5).abs() * 2).clamp(0.0, 1.0));
      canvas.drawCircle(
        Offset(x + math.sin((t * 2 + seed) * math.pi * 2) * 6, y),
        1.1 + (i % 3) * .55,
        dots,
      );
    }

    // Aufbau aus Licht: die helle Schreibkante der Projektion.
    if (e < 1) {
      final reveal = Curves.easeInOutCubic.transform(e);
      final y = size.height * reveal;
      final glow = Paint()
        ..blendMode = BlendMode.plus
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withOpacity(0),
            accent.withOpacity(.34),
            Colors.white.withOpacity(.9),
            accent.withOpacity(0),
          ],
          stops: const [0, .78, .93, 1],
        ).createShader(Rect.fromLTWH(0, y - 46, size.width, 52));
      canvas.drawRect(Rect.fromLTWH(0, y - 46, size.width, 52), glow);
      // Unterhalb der Kante steht nur das leere Gitter der Projektion.
      final grid = Paint()
        ..color = accent.withOpacity(.16 * (1 - e))
        ..strokeWidth = 1;
      for (var gx = 0.0; gx < size.width; gx += 22) {
        canvas.drawLine(Offset(gx, y), Offset(gx, size.height), grid);
      }
      for (var gy = y; gy < size.height; gy += 22) {
        canvas.drawLine(Offset(0, gy), Offset(size.width, gy), grid);
      }
    }

    // Lichtimpuls bei der richtigen Antwort.
    final b = burst.value;
    if (b < 1) {
      final centre = rect.center;
      final reach = size.longestSide * .75;
      for (var ring = 0; ring < 3; ring++) {
        final p = (b - ring * .14).clamp(0.0, 1.0);
        if (p <= 0) continue;
        final eased = Curves.easeOutCubic.transform(p);
        canvas.drawCircle(
          centre,
          reach * eased,
          Paint()
            ..blendMode = BlendMode.plus
            ..style = PaintingStyle.stroke
            ..strokeWidth = 10 * (1 - eased) + 1.5
            ..color = (ring == 1 ? LumoHolo.gold : LumoHolo.mint)
                .withOpacity(.55 * (1 - eased)),
        );
      }
      final sparks = Paint()
        ..blendMode = BlendMode.plus
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.4;
      final fly = Curves.easeOutQuart.transform(b);
      for (var i = 0; i < 18; i++) {
        final angle = i / 18 * math.pi * 2 + .2;
        final from = reach * (.12 + .5 * fly);
        final to = from + 16 * (1 - b) + 4;
        sparks.color = (i % 3 == 0 ? Colors.white : LumoHolo.gold)
            .withOpacity((1 - b) * .9);
        canvas.drawLine(
          centre + Offset(math.cos(angle), math.sin(angle) * .62) * from,
          centre + Offset(math.cos(angle), math.sin(angle) * .62) * to,
          sparks,
        );
      }
      canvas.drawRect(
        rect,
        Paint()
          ..blendMode = BlendMode.plus
          ..color = LumoHolo.mint.withOpacity(.16 * (1 - b)),
      );
    }
    canvas.restore();

    if (!frame) return;
    // Folienkante: umlaufender Regenbogen, der sich mit Zeit und Hand dreht.
    final turn = t * math.pi * 2 + lean.dx * .9 + lean.dy * .6;
    final edge = SweepGradient(
      colors: LumoHolo.foil(accent),
      transform: GradientRotation(turn),
    ).createShader(rect);
    final flash = b < 1 ? (1 - b) : 0.0;
    final inner = rrect.deflate(.8);
    canvas.drawRRect(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..shader = edge
        ..color = Colors.white.withOpacity(.10 + .25 * flash),
    );
    canvas.drawRRect(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..shader = edge
        ..color = Colors.white.withOpacity(.28 + .3 * flash),
    );
    canvas.drawRRect(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..shader = edge,
    );

    // Eckmarken wie bei einem Messfeld.
    final mark = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withOpacity(.82);
    const inset = 9.0;
    final arm = math.min(18.0, size.shortestSide * .16);
    for (final corner in [
      (Offset(inset, inset), 1.0, 1.0),
      (Offset(size.width - inset, inset), -1.0, 1.0),
      (Offset(inset, size.height - inset), 1.0, -1.0),
      (Offset(size.width - inset, size.height - inset), -1.0, -1.0),
    ]) {
      final (origin, sx, sy) = corner;
      canvas.drawPath(
        Path()
          ..moveTo(origin.dx + arm * sx, origin.dy)
          ..lineTo(origin.dx + 4 * sx, origin.dy)
          ..quadraticBezierTo(
              origin.dx, origin.dy, origin.dx, origin.dy + 4 * sy)
          ..lineTo(origin.dx, origin.dy + arm * sy),
        mark,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HoloLightPainter oldDelegate) =>
      oldDelegate.accent != accent ||
      oldDelegate.radius != radius ||
      oldDelegate.frame != frame ||
      oldDelegate.beam != beam ||
      oldDelegate.texture != texture;
}

/// Ein Element fliegt aus der Tiefe an seinen Platz.
///
/// Der Platz selbst steht von Anfang an fest: Layout und Trefferfläche ändern
/// sich nicht, nur das Bild kommt aus dem Raum heran.
class LumoHoloFlyIn extends StatefulWidget {
  const LumoHoloFlyIn({
    super.key,
    required this.child,
    this.flyInId,
    this.index = 0,
    this.reduceMotion = false,
    this.from = const Offset(0, 34),
  });

  final Widget child;
  final Object? flyInId;

  /// Reihenfolge innerhalb einer Gruppe; jedes Element startet etwas später.
  final int index;
  final bool reduceMotion;
  final Offset from;

  @override
  State<LumoHoloFlyIn> createState() => _LumoHoloFlyInState();
}

class _LumoHoloFlyInState extends State<LumoHoloFlyIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fly = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 460 + 70 * widget.index.clamp(0, 8)),
    value: 1,
  );
  Object? _shown;
  bool _first = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync(_first);
    _first = false;
  }

  @override
  void didUpdateWidget(covariant LumoHoloFlyIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync(oldWidget.flyInId != widget.flyInId);
  }

  void _sync(bool entering) {
    if (widget.reduceMotion || LumoMotion.reduced(context)) {
      _fly.value = 1;
    } else if (entering && widget.flyInId != null && _shown != widget.flyInId) {
      _fly.forward(from: 0);
    }
    _shown = widget.flyInId;
  }

  @override
  void dispose() {
    _fly.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _fly,
      builder: (context, child) {
        final start =
            (70.0 * widget.index.clamp(0, 8)) / _fly.duration!.inMilliseconds;
        final p = ((_fly.value - start) / (1 - start)).clamp(0.0, 1.0);
        final e = Curves.easeOutBack.transform(p);
        final fade = Curves.easeOut.transform((p * 1.8).clamp(0.0, 1.0));
        return _HoloPaintTransform(
          // Angekommen bleibt die Karte unverformt und die Schrift scharf.
          transform: p >= 1
              ? Matrix4.identity()
              : (Matrix4.identity()
                ..setEntry(3, 2, .0012)
                ..translate(widget.from.dx * (1 - e), widget.from.dy * (1 - e))
                ..rotateX(.55 * (1 - e))
                ..scale(.82 + .18 * e)),
          child: Opacity(opacity: fade, child: child),
        );
      },
      child: widget.child,
    );
  }
}

/// Holo-Raum hinter einem ganzen Bildschirm: Tiefenverlauf, Bodengitter in
/// Fluchtperspektive und ruhig treibendes Licht.
class LumoHoloBackdrop extends StatefulWidget {
  const LumoHoloBackdrop({
    super.key,
    required this.child,
    this.accent = LumoHolo.cyan,
    this.reduceMotion = false,
    this.horizon = .56,
  });

  final Widget child;
  final Color accent;
  final bool reduceMotion;

  /// Höhe der Horizontlinie als Anteil der Fläche.
  final double horizon;

  @override
  State<LumoHoloBackdrop> createState() => _LumoHoloBackdropState();
}

class _LumoHoloBackdropState extends State<LumoHoloBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant LumoHoloBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final quiet = widget.reduceMotion || LumoMotion.reduced(context);
    if (quiet || !LumoHolo.ambient) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
        // Der Raum füllt immer die ganze Fläche, auch wenn der Inhalt kurz ist.
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                // Ruhender Raum und bewegtes Licht liegen getrennt: Pro Bild
                // werden nur Gitterlinien und Lichtpunkte neu gezeichnet.
                child: Stack(fit: StackFit.expand, children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      key: const ValueKey('lumo-holo-room'),
                      painter: _HoloRoomPainter(
                        clock: null,
                        accent: widget.accent,
                        horizon: widget.horizon,
                      ),
                    ),
                  ),
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _HoloRoomPainter(
                        clock: _clock,
                        accent: widget.accent,
                        horizon: widget.horizon,
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ),
          widget.child,
        ],
      );
}

class _HoloRoomPainter extends CustomPainter {
  _HoloRoomPainter({
    required this.clock,
    required this.accent,
    required this.horizon,
  }) : super(repaint: clock);

  /// Ohne Uhr: der ruhende Raum. Mit Uhr: nur das bewegte Licht.
  final Animation<double>? clock;
  final Color accent;
  final double horizon;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final clock = this.clock;
    if (clock == null) {
      _paintRoom(canvas, size);
    } else {
      _paintLight(canvas, size, clock.value);
    }
  }

  void _paintRoom(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF020B26), Color(0xFF06204F), Color(0xFF030E2C)],
          stops: [0, .58, 1],
        ).createShader(rect),
    );
    final hy = size.height * horizon;

    // Lichtschein am Horizont.
    canvas.drawRect(
      rect,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = RadialGradient(
          center: Alignment(0, horizon * 2 - 1),
          radius: .9,
          colors: [
            accent.withOpacity(.26),
            LumoHolo.violet.withOpacity(.10),
            Colors.transparent,
          ],
          stops: const [0, .45, 1],
        ).createShader(rect),
    );

    // Bodengitter in Fluchtperspektive, das auf das Kind zuläuft.
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, hy, size.width, size.height));
    final line = Paint()
      ..blendMode = BlendMode.plus
      ..strokeWidth = 1.1;
    final vanish = Offset(size.width / 2, hy);
    for (var i = -9; i <= 9; i++) {
      final x = size.width / 2 + i * size.width * .16;
      line.color = accent.withOpacity(.20 - (i.abs() * .012));
      canvas.drawLine(
          vanish, Offset(x + (x - vanish.dx) * 2.2, size.height), line);
    }
    canvas.restore();

    // Horizontlinie.
    canvas.drawRect(
      Rect.fromLTWH(0, hy - 1, size.width, 2),
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            accent.withOpacity(.75),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, hy - 1, size.width, 2)),
    );
  }

  void _paintLight(Canvas canvas, Size size, double t) {
    final hy = size.height * horizon;
    final floor = size.height - hy;
    // Querlinien des Bodengitters laufen auf das Kind zu.
    final line = Paint()
      ..blendMode = BlendMode.plus
      ..strokeWidth = 1.1;
    for (var k = 0; k < 9; k++) {
      final depth = ((k + (t * 6) % 1) / 9);
      final y = hy + floor * depth * depth;
      line.color = accent.withOpacity(.05 + .20 * depth);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }

    // Treibendes Licht über dem Horizont.
    final dot = Paint()..blendMode = BlendMode.plus;
    for (var i = 0; i < 26; i++) {
      final seed = i * 0.6180339887;
      final x = ((seed * 5.31 + t * (.04 + (i % 5) * .012)) % 1) * size.width;
      final y = ((seed * 3.17) % 1) * hy;
      final twinkle = .5 + .5 * math.sin((t * 5 + seed * 11) * math.pi * 2);
      dot.color = (i % 4 == 0 ? LumoHolo.gold : Colors.white)
          .withOpacity(.10 + .30 * twinkle);
      canvas.drawCircle(Offset(x, y), .8 + (i % 3) * .5, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _HoloRoomPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.horizon != horizon;
}

/// Projektorscheibe, auf der Lumo steht: leuchtende Ringe am Boden und ein
/// Lichtkegel nach oben. `active` verstärkt den Puls, solange Lumo spricht.
class LumoHoloPedestal extends StatefulWidget {
  const LumoHoloPedestal({
    super.key,
    required this.child,
    this.accent = LumoHolo.cyan,
    this.active = false,
    this.reduceMotion = false,
  });

  final Widget child;
  final Color accent;
  final bool active;
  final bool reduceMotion;

  @override
  State<LumoHoloPedestal> createState() => _LumoHoloPedestalState();
}

class _LumoHoloPedestalState extends State<LumoHoloPedestal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant LumoHoloPedestal oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final quiet = widget.reduceMotion || LumoMotion.reduced(context);
    if (quiet || !LumoHolo.ambient) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        // Der Sockel pulsiert dauerhaft; die Fläche darum bleibt stehen.
        child: CustomPaint(
          key: const ValueKey('lumo-holo-pedestal'),
          painter: _HoloPedestalPainter(
            clock: _clock,
            accent: widget.accent,
            active: widget.active,
          ),
          child: widget.child,
        ),
      );
}

class _HoloPedestalPainter extends CustomPainter {
  _HoloPedestalPainter({
    required this.clock,
    required this.accent,
    required this.active,
  }) : super(repaint: clock);

  final Animation<double> clock;
  final Color accent;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = clock.value;
    final base = Offset(size.width / 2, size.height * .955);
    final rx = size.width * .40;
    final ry = rx * .20;

    // Lichtkegel hinter der Figur.
    final cone = Path()
      ..moveTo(base.dx - rx * .82, base.dy)
      ..lineTo(base.dx - rx * 1.15, size.height * .08)
      ..lineTo(base.dx + rx * 1.15, size.height * .08)
      ..lineTo(base.dx + rx * .82, base.dy)
      ..close();
    canvas.drawPath(
      cone,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            accent.withOpacity(active ? .30 : .20),
            accent.withOpacity(0),
          ],
        ).createShader(Offset.zero & size),
    );

    // Scheibe.
    final disc = Rect.fromCenter(center: base, width: rx * 2, height: ry * 2);
    canvas.drawOval(
      disc,
      Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withOpacity(.55),
            accent.withOpacity(.12),
            Colors.transparent,
          ],
          stops: const [0, .62, 1],
        ).createShader(disc),
    );
    final ring = Paint()
      ..blendMode = BlendMode.plus
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      final grow = .55 + p * (active ? .85 : .6);
      ring
        ..strokeWidth = 2.2 * (1 - p) + .6
        ..color = (i == 1 ? Colors.white : accent)
            .withOpacity((active ? .75 : .5) * (1 - p));
      canvas.drawOval(
        Rect.fromCenter(
            center: base, width: rx * 2 * grow, height: ry * 2 * grow),
        ring,
      );
    }
    canvas.drawOval(
      disc.deflate(rx * .08),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withOpacity(.75),
    );
  }

  @override
  bool shouldRepaint(covariant _HoloPedestalPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.active != active;
}

/// Rundes Holo-Bild wie bei einem eingehenden Anruf: Lumo im Lichtkreis,
/// außen drehen sich die Folienringe und Rufwellen laufen nach außen.
class LumoHoloAvatar extends StatefulWidget {
  const LumoHoloAvatar({
    super.key,
    required this.asset,
    this.size = 168,
    this.accent = LumoHolo.cyan,
    this.reduceMotion = false,
    this.semanticLabel = 'LUMO',
  });

  final String asset;
  final double size;
  final Color accent;
  final bool reduceMotion;
  final String semanticLabel;

  @override
  State<LumoHoloAvatar> createState() => _LumoHoloAvatarState();
}

class _LumoHoloAvatarState extends State<LumoHoloAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant LumoHoloAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final quiet = widget.reduceMotion || LumoMotion.reduced(context);
    if (quiet || !LumoHolo.ambient) {
      _clock.stop();
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return Semantics(
      image: true,
      label: widget.semanticLabel,
      child: SizedBox(
        width: size * 1.5,
        height: size * 1.5,
        child: RepaintBoundary(
            child: CustomPaint(
          key: const ValueKey('lumo-holo-avatar'),
          painter: _HoloAvatarRings(clock: _clock, accent: widget.accent),
          child: Center(
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: widget.accent.withOpacity(.55),
                    blurRadius: 34,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: ClipOval(
                child: ExcludeSemantics(
                  child: Image.asset(
                    widget.asset,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -.55),
                    errorBuilder: (_, __, ___) => ColoredBox(
                      color: const Color(0xFF0A3A78),
                      child: Icon(Icons.pets_rounded,
                          color: Colors.white, size: size * .5),
                    ),
                  ),
                ),
              ),
            ),
          ),
        )),
      ),
    );
  }
}

class _HoloAvatarRings extends CustomPainter {
  _HoloAvatarRings({required this.clock, required this.accent})
      : super(repaint: clock);

  final Animation<double> clock;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final inner = size.shortestSide / 3;
    final t = clock.value;
    // Rufwellen.
    final wave = Paint()
      ..blendMode = BlendMode.plus
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      wave
        ..strokeWidth = 3 * (1 - p) + .8
        ..color = accent.withOpacity(.55 * (1 - p));
      canvas.drawCircle(centre, inner * (1.04 + p * .44), wave);
    }
    // Folienring.
    final rect = Rect.fromCircle(center: centre, radius: inner * 1.05);
    canvas.drawCircle(
      centre,
      inner * 1.05,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..shader = SweepGradient(
          colors: LumoHolo.foil(accent),
          transform: GradientRotation(t * math.pi * 2),
        ).createShader(rect),
    );
    // Messmarken auf dem äußeren Kreis.
    final tick = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withOpacity(.55);
    for (var i = 0; i < 24; i++) {
      final a = i / 24 * math.pi * 2 - t * math.pi * .5;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(centre + dir * inner * 1.16,
          centre + dir * inner * (i % 6 == 0 ? 1.26 : 1.2), tick);
    }
  }

  @override
  bool shouldRepaint(covariant _HoloAvatarRings oldDelegate) =>
      oldDelegate.accent != accent;
}

/// Sprechblase der Projektion: Glasfläche mit Lichtkante für Lumos Worte.
class LumoHoloCaption extends StatelessWidget {
  const LumoHoloCaption({
    super.key,
    required this.child,
    this.accent = LumoHolo.cyan,
    this.padding = const EdgeInsets.fromLTRB(16, 13, 16, 14),
  });

  final Widget child;
  final Color accent;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xE60F3F7A), Color(0xE6092150)],
          ),
          border: Border.all(color: accent.withOpacity(.62), width: 1.3),
          boxShadow: [
            BoxShadow(
              color: accent.withOpacity(.22),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Padding(padding: padding, child: child),
      );
}

/// Verformt nur das Bild, nicht die Anordnung: Tippziele, Vorlesefokus und
/// Scrollziele bleiben am endgültigen Platz, auch während eine Fläche
/// einfliegt oder sich neigt.
class _HoloPaintTransform extends SingleChildRenderObjectWidget {
  const _HoloPaintTransform({required this.transform, super.child});

  final Matrix4 transform;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHoloPaintTransform(transform);

  @override
  void updateRenderObject(
      BuildContext context, _RenderHoloPaintTransform renderObject) {
    renderObject.transform = transform;
  }
}

class _RenderHoloPaintTransform extends RenderProxyBox {
  _RenderHoloPaintTransform(this._transform);

  Matrix4 _transform;
  set transform(Matrix4 value) {
    if (_transform == value) return;
    _transform = value;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    if (_transform.isIdentity()) {
      layer = null;
      context.paintChild(child, offset);
      return;
    }
    final center = size.center(Offset.zero);
    final matrix = Matrix4.translationValues(center.dx, center.dy, 0)
      ..multiply(_transform)
      ..translate(-center.dx, -center.dy);
    layer = context.pushTransform(
      needsCompositing,
      offset,
      matrix,
      super.paint,
      oldLayer: layer is TransformLayer ? layer as TransformLayer? : null,
    );
  }
}
