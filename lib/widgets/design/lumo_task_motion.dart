import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'lumo_motion.dart';

// ════════════════════════════════════════════════════════════════════════
// LUMO TASK MOTION – Lernaufgaben erscheinen nicht mehr abrupt
// ════════════════════════════════════════════════════════════════════════
// Eine Aufgabe baut sich in einer didaktisch sinnvollen Reihenfolge auf:
//   1. Die Rechnung bzw. das Wort setzt sich Teil für Teil zusammen
//      (erste Zahl → Rechenzeichen → zweite Zahl → „=“ → „?“).
//   2. Danach gleitet das Anschauungsmaterial herein.
//   3. Zuletzt erscheinen die Antwortkristalle nacheinander.
// Nach einer richtigen Antwort verwandelt sich das „?“ in die Lösung.
//
// Regeln:
//   * Farben, Schrift, Größen und Layout bleiben exakt wie im Original:
//     Die Bewegung läuft nur als Transformation über dem fertigen Text.
//   * Eingaben werden nie blockiert oder verzögert (keine IgnorePointer).
//   * Keine Endlosanimation; jede Bewegung endet (pumpAndSettle-tauglich).
//   * „Animationen reduzieren“, Ruhemodus und die System-Einstellung
//     „Animationen entfernen“ zeigen alles sofort und unbewegt an.
//   * Die Semantik bleibt während der Bewegung vollständig erhalten.
// ════════════════════════════════════════════════════════════════════════

/// Zeitwerte der Aufgabenbewegung (gemeinsam für alle Module).
///
/// Zielwerte laut LUMO-Masterauftrag 6.3: Lernobjekte 200–350 ms,
/// Staffelung 30–60 ms pro Element. Jeder Baustein der Rechnung bewegt sich
/// ca. 310 ms (560 ms × 0,55), Bausteine folgen im Abstand von ~60 ms.
abstract final class LumoTaskMotion {
  /// Aufbau der Rechnung bzw. des Wortes.
  static const Duration equation = Duration(milliseconds: 560);

  /// Verwandlung „?“ → Lösung nach einer richtigen Antwort.
  static const Duration solve = Duration(milliseconds: 420);

  /// Einzelne Fläche (Material, Antwort) gleitet herein.
  static const Duration item = Duration(milliseconds: 300);

  /// Das Anschauungsmaterial folgt, sobald die Rechnung steht.
  static const Duration materialDelay = Duration(milliseconds: 180);

  /// Erste Antwort erscheint nach dem Material.
  static const Duration answersDelay = Duration(milliseconds: 280);

  /// Abstand zwischen zwei Antworten.
  static const Duration answerStagger = Duration(milliseconds: 50);

  /// Verzögerung für die Antwort an Position [index].
  static Duration answerDelay(int index) =>
      answersDelay + answerStagger * math.max(0, index);
}

/// Lässt eine Fläche (Anschauungsmaterial, Antwortkristall) weich
/// hereingleiten, sobald sich [revealKey] ändert (z. B. neue Aufgabe).
class LumoTaskReveal extends StatefulWidget {
  const LumoTaskReveal({
    super.key,
    required this.revealKey,
    required this.child,
    this.reduced = false,
    this.delay = Duration.zero,
    this.duration = LumoTaskMotion.item,
    this.from = const Offset(0, .14),
    this.fromScale = .94,
    this.onRevealed,
  });

  /// Jede Änderung startet die Bewegung neu.
  final Object revealKey;
  final Widget child;

  /// true: sofort und unbewegt anzeigen.
  final bool reduced;
  final Duration delay;
  final Duration duration;

  /// Startversatz relativ zur eigenen Größe.
  final Offset from;
  final double fromScale;

  /// Optional: „Aufgabe fertig eingeblendet“. Wird je Einblendung (je
  /// [revealKey]) genau einmal aufgerufen, sobald die Bewegung abgeschlossen
  /// ist; bei reduzierter Bewegung sofort nach dem ersten Frame. Nach
  /// dispose oder einem neuen [revealKey] verfällt ein ausstehender Aufruf.
  /// Ohne Callback ändert sich nichts am Verhalten.
  final VoidCallback? onRevealed;

  @override
  State<LumoTaskReveal> createState() => _LumoTaskRevealState();
}

class _LumoTaskRevealState extends State<LumoTaskReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: _total);
  late Animation<double> _curve;

  /// Zählt Einblendungen; alte Abschlussmeldungen verfallen.
  int _run = 0;

  Duration get _total => widget.delay + widget.duration;

  void _reveal(bool reduced) {
    final run = ++_run;
    if (reduced) {
      _ctrl.value = 1;
      if (widget.onRevealed != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _notify(run));
      }
    } else {
      _ctrl.forward(from: 0).then((_) => _notify(run));
    }
  }

  void _notify(int run) {
    if (!mounted || run != _run) return;
    widget.onRevealed?.call();
  }

  bool _reduced(BuildContext context) =>
      widget.reduced || LumoMotion.reduced(context);

  void _buildCurve() {
    final total = _total.inMicroseconds;
    final begin = total == 0 ? 0.0 : widget.delay.inMicroseconds / total;
    _curve = CurvedAnimation(
      parent: _ctrl,
      curve: Interval(begin.clamp(0.0, 1.0), 1, curve: LumoMotion.enter),
    );
  }

  @override
  void initState() {
    super.initState();
    _buildCurve();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ctrl.isAnimating || _ctrl.isCompleted) return;
    _reveal(_reduced(context));
  }

  @override
  void didUpdateWidget(covariant LumoTaskReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.delay != widget.delay ||
        oldWidget.duration != widget.duration) {
      _ctrl.duration = _total;
      _buildCurve();
    }
    if (oldWidget.revealKey != widget.revealKey) {
      _reveal(_reduced(context));
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduced(context)) return widget.child;
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) {
        final t = _curve.value;
        if (t >= 1) return child!;
        final scale = widget.fromScale + (1 - widget.fromScale) * t;
        return FadeTransition(
          opacity: AlwaysStoppedAnimation(t.clamp(0.0, 1.0)),
          alwaysIncludeSemantics: true,
          child: FractionalTranslation(
            translation: widget.from * (1 - t),
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
    );
  }
}

/// Art eines Bausteins in einer Rechnung oder einem Wort.
enum LumoEquationPart { value, operator, unknown }

/// Ein Baustein (durch Leerzeichen getrennt) im Aufgabentext.
@immutable
class LumoEquationToken {
  const LumoEquationToken(this.text, this.start, this.end, this.part);
  final String text;
  final int start;
  final int end;
  final LumoEquationPart part;

  static final RegExp _value = RegExp(r'[0-9A-Za-zÄÖÜäöüß]');

  /// Zerlegt z. B. „7 − 3 = ?“ in 7 | − | 3 | = | ?.
  static List<LumoEquationToken> split(String text) => [
        for (final m in RegExp(r'\S+').allMatches(text))
          LumoEquationToken(
            m.group(0)!,
            m.start,
            m.end,
            m.group(0)!.contains('?')
                ? LumoEquationPart.unknown
                : _value.hasMatch(m.group(0)!)
                    ? LumoEquationPart.value
                    : LumoEquationPart.operator,
          ),
      ];
}

/// Setzt eine Rechnung wie „7 − 3 = ?“ Baustein für Baustein zusammen:
/// Zahlen fliegen von links/rechts unten herein, Rechenzeichen klappen auf,
/// das „?“ fällt zuletzt hinein. Ist [solution] gesetzt (richtige Antwort),
/// verwandelt sich das „?“ in die Lösung.
///
/// Am Ende steht exakt derselbe [Text] wie vorher (gleiche Schrift, Farbe,
/// Position) – das Original-Design bleibt unverändert.
class LumoEquationReveal extends StatefulWidget {
  const LumoEquationReveal({
    super.key,
    required this.text,
    required this.style,
    this.solution,
    this.reduced = false,
    this.textAlign = TextAlign.start,
    this.duration = LumoTaskMotion.equation,
    this.onRevealed,
  });

  /// Aufgabentext mit „?“ als Platzhalter, z. B. „7 − 3 = ?“.
  final String text;
  final TextStyle style;

  /// Lösung nach richtiger Antwort; ersetzt das „?“.
  final String? solution;
  final bool reduced;
  final TextAlign textAlign;
  final Duration duration;

  /// Optional: „Rechnung fertig aufgebaut“. Wird je Aufbau (je [text])
  /// genau einmal aufgerufen, sobald alle Bausteine stehen; bei reduzierter
  /// Bewegung sofort nach dem ersten Frame. Die Verwandlung „?“ → Lösung
  /// meldet nichts. Ohne Callback ändert sich nichts am Verhalten.
  final VoidCallback? onRevealed;

  /// Text, der nach Abschluss sichtbar ist.
  static String shownText(String text, String? solution) =>
      solution == null ? text : text.replaceFirst(RegExp(r'\?'), solution);

  @override
  State<LumoEquationReveal> createState() => _LumoEquationRevealState();
}

class _LumoEquationRevealState extends State<LumoEquationReveal>
    with TickerProviderStateMixin {
  late final AnimationController _build =
      AnimationController(vsync: this, duration: widget.duration);
  late final AnimationController _solve =
      AnimationController(vsync: this, duration: LumoTaskMotion.solve);

  bool _reduced(BuildContext context) =>
      widget.reduced || LumoMotion.reduced(context);

  /// Zählt Aufbauten; alte Abschlussmeldungen verfallen.
  int _run = 0;
  int _notifiedRun = 0;

  void _assemble(bool reduced) {
    final run = ++_run;
    if (reduced) {
      _build.value = 1;
      if (widget.onRevealed != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _notify(run));
      }
    } else {
      _build.forward(from: 0).then((_) => _notify(run));
    }
  }

  void _notify(int run) {
    if (!mounted || run != _run || run == _notifiedRun) return;
    _notifiedRun = run;
    widget.onRevealed?.call();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_build.isAnimating || _build.isCompleted) return;
    _assemble(_reduced(context));
    _solve.value = 1;
  }

  @override
  void didUpdateWidget(covariant LumoEquationReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    _build.duration = widget.duration;
    final reduced = _reduced(context);
    if (oldWidget.text != widget.text) {
      _solve.value = 1;
      _assemble(reduced);
    } else if (oldWidget.solution == null && widget.solution != null) {
      if (reduced) {
        _solve.value = 1;
      } else {
        // Eine Antwort während des Aufbaus beendet ihn sofort; das zählt als
        // abgeschlossene Einblendung (höchstens einmal je Aufbau).
        final interrupted = !_build.isCompleted;
        _build.value = 1;
        if (interrupted) _notify(_run);
        _solve.forward(from: 0);
      }
    } else if (widget.solution == null) {
      _solve.value = 1;
    }
  }

  @override
  void dispose() {
    _build.dispose();
    _solve.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = LumoEquationReveal.shownText(widget.text, widget.solution);
    final finalText =
        Text(shown, style: widget.style, textAlign: widget.textAlign);
    if (_reduced(context)) return finalText;
    final effective = DefaultTextStyle.of(context).style.merge(widget.style);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.maybeOf(context) ?? TextDirection.ltr;
    return AnimatedBuilder(
      animation: Listenable.merge([_build, _solve]),
      builder: (context, _) {
        final building = !_build.isCompleted;
        final solving = !building && !_solve.isCompleted;
        if (!building && !solving) return finalText;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            // Unsichtbarer Originaltext: legt Größe und Position fest und
            // hält die Semantik (Vorlesen) während der Bewegung bereit.
            Opacity(
              opacity: 0,
              alwaysIncludeSemantics: true,
              child: finalText,
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _EquationFlightPainter(
                    text: shown,
                    style: effective,
                    textScaler: scaler,
                    textAlign: widget.textAlign,
                    textDirection: direction,
                    build: building ? _build.value : 1,
                    solve: solving ? _solve.value : null,
                    morphFrom: solving ? '?' : null,
                    morphStart: widget.text.indexOf('?'),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _EquationFlightPainter extends CustomPainter {
  _EquationFlightPainter({
    required this.text,
    required this.style,
    required this.textScaler,
    required this.textAlign,
    required this.textDirection,
    required this.build,
    required this.solve,
    required this.morphFrom,
    required this.morphStart,
  });

  final String text;
  final TextStyle style;
  final TextScaler textScaler;
  final TextAlign textAlign;
  final TextDirection textDirection;

  /// 0..1 Aufbau der Rechnung.
  final double build;

  /// 0..1 Verwandlung des Platzhalters, sonst null.
  final double? solve;
  final String? morphFrom;

  /// Zeichenposition des Platzhalters „?“ (-1: letzter Baustein).
  final int morphStart;

  static const double _span = .55;

  TextPainter _painter(String value, double opacity) => TextPainter(
        text: TextSpan(
          text: value,
          style: style.copyWith(
            color: (style.color ?? const Color(0xFFFFFFFF))
                .withValues(alpha: (style.color?.a ?? 1) * opacity),
          ),
        ),
        textDirection: textDirection,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final full = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: textAlign,
      textDirection: textDirection,
      textScaler: textScaler,
    )..layout(minWidth: size.width, maxWidth: size.width);
    final tokens = LumoEquationToken.split(text);
    final fontSize = textScaler.scale(style.fontSize ?? 14);
    final n = tokens.length;
    for (var i = 0; i < n; i++) {
      final token = tokens[i];
      final boxes = full.getBoxesForSelection(
          TextSelection(baseOffset: token.start, extentOffset: token.end));
      if (boxes.isEmpty) continue;
      final box = boxes.first.toRect();
      final center = box.center;

      if (solve != null) {
        final morph = morphStart >= 0 ? token.start == morphStart : i == n - 1;
        if (morph) {
          _paintMorph(canvas, center, token.text, fontSize);
        } else {
          _paintAt(canvas, _painter(token.text, 1), center, Offset.zero, 1, 0);
        }
        continue;
      }

      final start = n <= 1 ? 0.0 : i * (1 - _span) / (n - 1);
      final local = ((build - start) / _span).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final move = Curves.easeOutBack.transform(local);
      final fade = Curves.easeOut.transform((local / .45).clamp(0.0, 1.0));
      Offset from;
      double scale;
      double turn = 0;
      switch (token.part) {
        case LumoEquationPart.value:
          // Zahlen/Wörter kommen abwechselnd von links und rechts unten.
          final side = i.isEven ? -1.0 : 1.0;
          from = Offset(side * fontSize * 1.1, fontSize * .85);
          scale = .55 + .45 * move;
        case LumoEquationPart.operator:
          // Rechenzeichen klappen an ihrem Platz auf.
          from = Offset.zero;
          scale = move;
          turn = (1 - move) * -.7;
        case LumoEquationPart.unknown:
          // Das „?“ fällt zuletzt von oben hinein.
          from = Offset(0, -fontSize * 1.15);
          scale = 1.35 - .35 * move;
      }
      _paintAt(canvas, _painter(token.text, fade), center, from * (1 - move),
          math.max(0, scale), turn);
    }
  }

  void _paintMorph(Canvas canvas, Offset center, String value, double font) {
    final t = solve!;
    // Das „?“ steigt auf und verblasst …
    final out = Curves.easeIn.transform((t / .45).clamp(0.0, 1.0));
    if (out < 1 && morphFrom != null) {
      _paintAt(canvas, _painter(morphFrom!, 1 - out), center,
          Offset(0, -font * .6 * out), 1 + .4 * out, 0);
    }
    // … und die Lösung springt an seinen Platz.
    final inT = ((t - .25) / .75).clamp(0.0, 1.0);
    if (inT > 0) {
      final pop = Curves.easeOutBack.transform(inT);
      _paintAt(canvas, _painter(value, Curves.easeOut.transform(inT)), center,
          Offset(0, font * .4 * (1 - pop)), .6 + .4 * pop, 0);
    }
  }

  void _paintAt(Canvas canvas, TextPainter p, Offset center, Offset offset,
      double scale, double turn) {
    canvas.save();
    canvas.translate(center.dx + offset.dx, center.dy + offset.dy);
    if (turn != 0) canvas.rotate(turn);
    if (scale != 1) canvas.scale(scale);
    p.paint(canvas, Offset(-p.width / 2, -p.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EquationFlightPainter old) =>
      old.build != build ||
      old.solve != solve ||
      old.text != text ||
      old.style != style ||
      old.textScaler != textScaler;
}
