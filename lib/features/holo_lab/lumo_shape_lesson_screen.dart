import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/design/lumo_motion.dart';
import '../../widgets/holo/lumo_holo.dart';
import 'lumo_holo_area_lab_screen.dart';
import 'lumo_shape_lesson.dart';

/// Lumos Holo-Stunde: Umfang oder Flächeninhalt Schritt für Schritt.
///
/// Ein Hologramm, ein kurzer Text und eine Rechenzeile je Schritt. Das Kind
/// bestimmt das Tempo. Keine Sterne, kein Lernfortschritt, keine Wertung.
class LumoShapeLessonScreen extends StatefulWidget {
  const LumoShapeLessonScreen({
    super.key,
    required this.lesson,
    this.reduceMotion = false,
    this.offerLab = true,
    this.doneLabel = 'Fertig',
    this.onSpeak,
    this.onStopSpeech,
  });

  final ShapeLesson lesson;
  final bool reduceMotion;

  /// Am Ende den Weg ins Flächen-Labor anbieten. Aus, wenn die Stunde aus
  /// dem Labor geöffnet wurde.
  final bool offerLab;

  /// Beschriftung des letzten Knopfs, zum Beispiel „Zurück zur Aufgabe“.
  final String doneLabel;

  /// Lumos eigene Stimme liest den Schritt vor. Ohne Angabe bleibt die
  /// Stunde still; es gibt keine Ersatzstimme.
  final Future<void> Function(String text)? onSpeak;
  final VoidCallback? onStopSpeech;

  @override
  State<LumoShapeLessonScreen> createState() => _LumoShapeLessonScreenState();
}

class _LumoShapeLessonScreenState extends State<LumoShapeLessonScreen>
    with SingleTickerProviderStateMixin {
  int _index = 0;
  int? _picked;

  /// Baut das Bild des aktuellen Schritts auf: 0 bis 1.
  late final AnimationController _play = AnimationController(vsync: this);

  ShapeLesson get _lesson => widget.lesson;
  ShapeLessonStep get _step => _lesson.steps[_index];
  bool get _quiet => widget.reduceMotion || LumoMotion.reduced(context);
  bool get _last => _index == _lesson.steps.length - 1;
  Color get _accent => _lesson.topic == ShapeLessonTopic.perimeter
      ? LumoHolo.mint
      : LumoHolo.cyan;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_play.value == 0 && !_play.isAnimating) _show();
  }

  @override
  void didUpdateWidget(LumoShapeLessonScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lesson != widget.lesson) {
      _index = 0;
      _picked = null;
      _show();
    }
  }

  @override
  void dispose() {
    widget.onStopSpeech?.call();
    _play.dispose();
    super.dispose();
  }

  void _say(String text) {
    final speak = widget.onSpeak;
    if (speak == null) return;
    widget.onStopSpeech?.call();
    unawaited(speak(text));
  }

  Duration get _duration {
    final cells = _lesson.width * _lesson.height;
    final ms = switch (_step.scene) {
      ShapeLessonScene.meaning => 2600,
      ShapeLessonScene.everyday => 1800,
      ShapeLessonScene.walk => 420 *
          (_step.progress.isOdd ? _lesson.width : _lesson.height),
      ShapeLessonScene.count => 300 *
          (_step.progress == 1 ? _lesson.width : cells - _lesson.width),
      ShapeLessonScene.rows => 520 * _lesson.height,
      _ => 900,
    };
    return Duration(milliseconds: ms);
  }

  void _show() {
    _say(_step.text);
    if (_quiet) {
      _play.value = 1;
      return;
    }
    _play.duration = _duration;
    _play.forward(from: 0);
  }

  void _go(int index) {
    if (index < 0 || index >= _lesson.steps.length) return;
    setState(() {
      _index = index;
      _picked = null;
    });
    _show();
  }

  @override
  Widget build(BuildContext context) {
    final lesson = _lesson, step = _step, accent = _accent;
    final quiz = step.scene == ShapeLessonScene.quiz;
    final picked = _picked == null ? null : lesson.choices[_picked!];
    const body = TextStyle(
      fontFamily: 'Nunito',
      color: LumoVisualTokens.white,
      fontSize: 17,
      height: 1.32,
      fontWeight: FontWeight.w800,
    );

    final stage = LumoHoloStage(
      key: const ValueKey('shape-lesson-stage'),
      accent: accent,
      flyInId: _index,
      reduceMotion: _quiet,
      tilt: false,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xF00B2F66), Color(0xF4061B44)],
          ),
          border: Border.all(color: accent.withOpacity(.5), width: 1.3),
        ),
        padding: const EdgeInsets.all(10),
        child: AspectRatio(
          aspectRatio: 1.34,
          child: Semantics(
            image: true,
            label: _stageLabel,
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ShapeLessonPainter(
                    lesson: lesson,
                    step: step,
                    play: _play,
                    accent: accent,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final term = step.term.isEmpty && step.rule.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              children: [
                if (step.term.isNotEmpty)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      step.term,
                      key: const ValueKey('shape-lesson-term'),
                      textAlign: TextAlign.center,
                      style: body.copyWith(
                        color: LumoHolo.gold,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        shadows: const [
                          Shadow(color: Color(0x99000000), blurRadius: 8),
                        ],
                      ),
                    ),
                  ),
                if (step.rule.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    key: const ValueKey('shape-lesson-rule'),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: LumoHolo.violet.withOpacity(.18),
                      borderRadius: BorderRadius.circular(14),
                      border:
                          Border.all(color: LumoHolo.violet.withOpacity(.8)),
                    ),
                    child: Text(
                      step.rule,
                      textAlign: TextAlign.center,
                      style: body.copyWith(fontSize: 16),
                    ),
                  ),
                ],
              ],
            ),
          );

    final caption = LumoHoloCaption(
      accent: accent,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(
            'assets/lumo_design/fox/fox_teacher_stick.png',
            width: 62,
            height: 62,
            excludeFromSemantics: true,
            errorBuilder: (_, __, ___) => const SizedBox(width: 62, height: 62),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.title,
                    key: const ValueKey('shape-lesson-title'),
                    style: body.copyWith(
                        color: accent, fontSize: 15, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 3),
                  Text(step.text,
                      key: const ValueKey('shape-lesson-text'), style: body),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    final everyday = step.scene != ShapeLessonScene.everyday
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (icon, label)
                    in lesson.topic == ShapeLessonTopic.perimeter
                        ? const [
                            (Icons.fence_rounded, 'Zaun'),
                            (Icons.filter_frames_rounded, 'Bilderrahmen'),
                            (Icons.directions_run_rounded, 'Laufrunde'),
                          ]
                        : const [
                            (Icons.texture_rounded, 'Teppich'),
                            (Icons.grid_view_rounded, 'Fliesen'),
                            (Icons.grass_rounded, 'Rasen'),
                          ])
                  _EverydayChip(icon: icon, label: label, accent: accent),
              ],
            ),
          );

    final answers = !quiz
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final (i, choice) in lesson.choices.indexed)
                      _AnswerButton(
                        key: ValueKey('shape-lesson-answer-$i'),
                        label: choice.label,
                        state: _picked != i
                            ? null
                            : choice.correct,
                        onTap: () {
                          setState(() => _picked = i);
                          _say(choice.feedback);
                        },
                      ),
                  ],
                ),
                if (picked != null) ...[
                  const SizedBox(height: 10),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      picked.feedback,
                      key: const ValueKey('shape-lesson-feedback'),
                      textAlign: TextAlign.center,
                      style: body.copyWith(
                        color:
                            picked.correct ? LumoHolo.mint : LumoHolo.gold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );

    // Bei großer Schrift oder schmalem Gerät trägt „Zurück“ nur den Pfeil.
    final compact = MediaQuery.textScalerOf(context).scale(10) / 10 > 1.3 ||
        MediaQuery.sizeOf(context).width < 340;
    final backStyle = OutlinedButton.styleFrom(
      foregroundColor: Colors.white,
      disabledForegroundColor: Colors.white38,
      minimumSize: const Size(56, 56),
      side: BorderSide(color: accent.withOpacity(.6)),
      padding: const EdgeInsets.symmetric(horizontal: 14),
    );
    final back = _index == 0 ? null : () => _go(_index - 1);
    final navigation = Row(
      children: [
        if (compact)
          Tooltip(
            message: 'Zurück',
            child: OutlinedButton(
              key: const ValueKey('shape-lesson-back'),
              onPressed: back,
              style: backStyle,
              child: const Icon(Icons.arrow_back_rounded),
            ),
          )
        else
          OutlinedButton.icon(
            key: const ValueKey('shape-lesson-back'),
            onPressed: back,
            style: backStyle,
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Zurück'),
          ),
        const SizedBox(width: 8),
        IconButton(
          key: const ValueKey('shape-lesson-replay'),
          tooltip: 'Noch einmal zeigen',
          onPressed: _show,
          constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
          style: IconButton.styleFrom(
            foregroundColor: LumoVisualTokens.goldLight,
            side: const BorderSide(color: Color(0xB3FFDA7B)),
          ),
          icon: const Icon(Icons.replay_rounded),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: FilledButton.icon(
            key: const ValueKey('shape-lesson-next'),
            onPressed:
                _last ? () => Navigator.of(context).maybePop() : () => _go(_index + 1),
            style: FilledButton.styleFrom(
              backgroundColor: LumoHolo.gold,
              foregroundColor: const Color(0xFF10243A),
              minimumSize: const Size(48, 56),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18)),
              textStyle: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 18,
                  fontWeight: FontWeight.w900),
            ),
            icon: Icon(_last ? Icons.check_rounded : Icons.arrow_forward_rounded),
            label: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(_last ? widget.doneLabel : 'Weiter', maxLines: 1),
            ),
          ),
        ),
      ],
    );

    final lab = !(_last && widget.offerLab)
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 10),
            child: OutlinedButton.icon(
              key: const ValueKey('shape-lesson-lab'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LumoHoloAreaLabScreen(
                    reduceMotion: widget.reduceMotion,
                    initialShape:
                        HoloAreaShape.rectangle(lesson.width, lesson.height),
                    initialView: lesson.topic == ShapeLessonTopic.perimeter
                        ? HoloAreaView.perimeter
                        : HoloAreaView.area,
                    offerLesson: false,
                  ),
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                minimumSize: const Size(48, 52),
                side: BorderSide(color: accent.withOpacity(.7)),
              ),
              icon: const Icon(Icons.grid_on_rounded),
              label: const Text('Im Flächen-Labor selbst bauen'),
            ),
          );

    final progressLabel = Text(
      'Schritt ${_index + 1} von ${lesson.steps.length}',
      key: const ValueKey('shape-lesson-progress'),
      style: body.copyWith(fontSize: 13.5, color: LumoVisualTokens.muted),
    );
    final progressBar = ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: LinearProgressIndicator(
        value: (_index + 1) / lesson.steps.length,
        minHeight: 8,
        color: accent,
        backgroundColor: Colors.white12,
      ),
    );
    final progress = compact
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [progressLabel, const SizedBox(height: 4), progressBar],
          )
        : Row(children: [
            progressLabel,
            const SizedBox(width: 12),
            Expanded(child: progressBar),
          ]);

    const footer = Padding(
      padding: EdgeInsets.only(top: 6),
      child: Text(
        'Lumo erklärt – ohne Sterne und ohne Wertung.',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Nunito',
          color: LumoVisualTokens.muted,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return Scaffold(
      backgroundColor: LumoVisualTokens.night,
      appBar: AppBar(
        backgroundColor: LumoVisualTokens.navigation,
        foregroundColor: LumoVisualTokens.white,
        title: Text(lesson.title),
      ),
      body: LumoHoloBackdrop(
        accent: accent,
        reduceMotion: _quiet,
        horizon: .5,
        child: SafeArea(
          child: LayoutBuilder(builder: (context, box) {
            final wide = box.maxWidth >= 720;
            final picture = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [stage, term, everyday],
            );
            final words = Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                caption,
                answers,
                lab,
              ],
            );
            final content = SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: wide ? 980 : 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      progress,
                      const SizedBox(height: 12),
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 54, child: picture),
                            const SizedBox(width: 16),
                            Expanded(flex: 46, child: words),
                          ],
                        )
                      else ...[
                        picture,
                        const SizedBox(height: 12),
                        words,
                      ],
                    ],
                  ),
                ),
              ),
            );
            // „Weiter“ steht bei jedem Schritt an derselben Stelle.
            return Column(children: [
              Expanded(child: content),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: LumoVisualTokens.navigation.withOpacity(.92),
                  border: Border(
                      top: BorderSide(color: accent.withOpacity(.35))),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: wide ? 980 : 560),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [navigation, footer],
                      ),
                    ),
                  ),
                ),
              ),
            ]);
          }),
        ),
      ),
    );
  }

  String get _stageLabel {
    final l = _lesson, u = l.unit;
    return switch (_step.scene) {
      ShapeLessonScene.square =>
        'Hologramm: Quadrat mit ${l.side} $u Seitenlänge.',
      ShapeLessonScene.quiz =>
        'Hologramm: Rechteck, ${l.quizWidth} $u lang und ${l.quizHeight} $u breit.',
      ShapeLessonScene.compare =>
        'Hologramm: links leuchtet nur der Rand, rechts das Innere.',
      _ => 'Hologramm: Rechteck, ${l.width} $u lang und ${l.height} $u breit, '
          'aus Kästchen.',
    };
  }
}

class _EverydayChip extends StatelessWidget {
  const _EverydayChip(
      {required this.icon, required this.label, required this.accent});
  final IconData icon;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: accent.withOpacity(.14),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withOpacity(.6)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: accent, size: 22),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Nunito',
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ]),
      );
}

class _AnswerButton extends StatelessWidget {
  const _AnswerButton(
      {super.key, required this.label, required this.state, required this.onTap});
  final String label;

  /// null = nicht gewählt, true = richtig, false = noch nicht richtig.
  final bool? state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (state) {
      true => LumoHolo.mint,
      false => LumoHolo.gold,
      null => LumoHolo.cyan,
    };
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: color.withOpacity(state == null ? .10 : .26),
        minimumSize: const Size(96, 58),
        side: BorderSide(color: color, width: state == null ? 1.4 : 2.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(
            fontFamily: 'Nunito', fontSize: 20, fontWeight: FontWeight.w900),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (state != null) ...[
          Icon(state! ? Icons.check_circle_rounded : Icons.refresh_rounded,
              color: color, size: 22),
          const SizedBox(width: 6),
        ],
        Text(label),
      ]),
    );
  }
}

/// Zeichnet das Hologramm eines Schritts. Reine Darstellung.
class _ShapeLessonPainter extends CustomPainter {
  _ShapeLessonPainter({
    required this.lesson,
    required this.step,
    required this.play,
    required this.accent,
  }) : super(repaint: play);

  final ShapeLesson lesson;
  final ShapeLessonStep step;
  final Animation<double> play;
  final Color accent;

  static const _sideColors = [
    LumoHolo.gold,
    LumoHolo.violet,
    LumoHolo.mint,
    LumoHolo.rose,
  ];

  bool get _perimeter => lesson.topic == ShapeLessonTopic.perimeter;

  @override
  void paint(Canvas canvas, Size size) {
    final t = Curves.easeInOut.transform(play.value.clamp(0, 1).toDouble());
    switch (step.scene) {
      case ShapeLessonScene.compare:
        _compare(canvas, size, t);
      case ShapeLessonScene.square:
        _square(canvas, size, t);
      case ShapeLessonScene.quiz:
        final g = _Grid.fit(size, lesson.quizWidth, lesson.quizHeight);
        _cells(canvas, g, fill: _perimeter ? 0 : .10);
        _outline(canvas, g, _perimeter ? LumoHolo.gold : accent,
            width: _perimeter ? 4 : 2.4);
        _dimensions(canvas, g, lesson.quizWidth, lesson.quizHeight);
      default:
        _example(canvas, size, t);
    }
  }

  void _example(Canvas canvas, Size size, double t) {
    final w = lesson.width, h = lesson.height;
    final g = _Grid.fit(size, w, h);
    switch (step.scene) {
      case ShapeLessonScene.meaning:
        if (_perimeter) {
          _cells(canvas, g, fill: 0);
          _outline(canvas, g, accent.withOpacity(.35), width: 2);
          _walkPath(canvas, g, t * 2 * (w + h), LumoHolo.gold);
        } else {
          _cells(canvas, g, fill: 0);
          _wash(canvas, g, t);
          _outline(canvas, g, accent, width: 2.4);
        }
      case ShapeLessonScene.everyday:
        if (_perimeter) {
          _cells(canvas, g, fill: .12, color: LumoHolo.mint, lines: false);
          _outline(canvas, g, LumoHolo.mint.withOpacity(.6), width: 2);
          _fence(canvas, g, t);
        } else {
          _tiles(canvas, g, t);
          _outline(canvas, g, accent, width: 2.4);
        }
      case ShapeLessonScene.unit:
        _cells(canvas, g, fill: .04);
        _outline(canvas, g, accent.withOpacity(.7), width: 2);
        _unitCell(canvas, g, t);
      case ShapeLessonScene.walk:
        _cells(canvas, g, fill: 0);
        _outline(canvas, g, accent.withOpacity(.3), width: 2);
        _walkSides(canvas, g, step.progress, t);
      case ShapeLessonScene.total:
        _cells(canvas, g, fill: 0);
        _walkSides(canvas, g, 5, 1);
      case ShapeLessonScene.pairs:
        _cells(canvas, g, fill: 0);
        _pairs(canvas, g, t);
      case ShapeLessonScene.count:
        _cells(canvas, g, fill: 0);
        _outline(canvas, g, accent, width: 2.4);
        _countCells(canvas, g, step.progress, t);
      case ShapeLessonScene.rows:
        _cells(canvas, g, fill: 0);
        _rows(canvas, g, t);
        _outline(canvas, g, accent, width: 2.4);
      case ShapeLessonScene.formula:
        _cells(canvas, g, fill: .16);
        _outline(canvas, g, accent, width: 2.6);
        _dimensions(canvas, g, w, h, named: true);
      case ShapeLessonScene.recap:
        _cells(canvas, g, fill: _perimeter ? 0 : .2);
        _outline(canvas, g, _perimeter ? LumoHolo.gold : accent,
            width: _perimeter ? 4.5 : 2.6);
        _dimensions(canvas, g, w, h);
      default:
        break;
    }
  }

  // ── Bausteine ────────────────────────────────────────────────────────────

  void _cells(Canvas canvas, _Grid g,
      {required double fill, Color? color, bool lines = true}) {
    final c = color ?? accent;
    if (fill > 0) {
      canvas.drawRect(g.rect, Paint()..color = c.withOpacity(fill));
    }
    if (!lines) return;
    final line = Paint()
      ..color = c.withOpacity(.28)
      ..strokeWidth = 1;
    for (var i = 1; i < g.columns; i++) {
      final x = g.rect.left + i * g.cell;
      canvas.drawLine(Offset(x, g.rect.top), Offset(x, g.rect.bottom), line);
    }
    for (var j = 1; j < g.rows; j++) {
      final y = g.rect.top + j * g.cell;
      canvas.drawLine(Offset(g.rect.left, y), Offset(g.rect.right, y), line);
    }
  }

  void _outline(Canvas canvas, _Grid g, Color color, {double width = 3}) {
    canvas.drawRect(
      g.rect,
      Paint()
        ..color = color.withOpacity(color.opacity * .35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = width + 5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawRect(
      g.rect,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round,
    );
  }

  /// Das Innere füllt sich Kästchen für Kästchen mit Licht.
  void _wash(Canvas canvas, _Grid g, double t) {
    final total = g.columns * g.rows;
    final shown = t * total;
    for (var i = 0; i < total; i++) {
      final alpha = (shown - i).clamp(0, 1).toDouble();
      if (alpha <= 0) break;
      canvas.drawRect(
        g.cellRect(i % g.columns, i ~/ g.columns).deflate(1),
        Paint()..color = accent.withOpacity(.34 * alpha),
      );
    }
  }

  void _tiles(Canvas canvas, _Grid g, double t) {
    final total = g.columns * g.rows;
    final shown = t * total;
    for (var i = 0; i < total; i++) {
      final alpha = (shown - i).clamp(0, 1).toDouble();
      if (alpha <= 0) break;
      final c = i % g.columns, r = i ~/ g.columns;
      final tile = RRect.fromRectAndRadius(
          g.cellRect(c, r).deflate(2.5), const Radius.circular(5));
      canvas.drawRRect(
        tile,
        Paint()
          ..color = ((c + r).isEven ? LumoHolo.cyan : LumoHolo.violet)
              .withOpacity(.42 * alpha),
      );
      canvas.drawRRect(
        tile,
        Paint()
          ..color = Colors.white.withOpacity(.5 * alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  /// Zaunpfosten an jedem Gitterpunkt des Randes, der Reihe nach.
  void _fence(Canvas canvas, _Grid g, double t) {
    final points = g.borderPoints;
    final shown = t * points.length;
    final post = Paint()..color = LumoHolo.gold;
    final rail = Paint()
      ..color = LumoHolo.gold.withOpacity(.85)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < points.length; i++) {
      if (i >= shown) break;
      final p = points[i];
      if (i + 1 < shown || t >= 1) {
        canvas.drawLine(p, points[(i + 1) % points.length], rail);
      }
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: p, width: 7, height: 15),
            const Radius.circular(3)),
        post,
      );
    }
  }

  void _unitCell(Canvas canvas, _Grid g, double t) {
    final cell = g.cellRect(0, 0);
    final grow = Curves.easeOutBack.transform(t.clamp(0, 1).toDouble());
    final shown = Rect.fromCenter(
        center: cell.center,
        width: cell.width * grow,
        height: cell.height * grow);
    canvas.drawRect(shown, Paint()..color = LumoHolo.gold.withOpacity(.5));
    canvas.drawRect(
      shown,
      Paint()
        ..color = LumoHolo.gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    if (t < .6) return;
    final u = lesson.unit;
    _text(canvas, '1 $u', Offset(cell.center.dx, g.rect.top - 15),
        color: LumoHolo.gold, size: 15);
    _text(canvas, '1 $u', Offset(g.rect.left - 26, cell.center.dy),
        color: LumoHolo.gold, size: 15);
    if (cell.width >= 40) {
      _text(canvas, '1 $u²', cell.center, color: Colors.white, size: 13.5);
    }
  }

  /// Zeichnet den Weg vom Start oben links im Uhrzeigersinn, [units]
  /// Kästchenlängen weit, mit Leuchtpunkt am Ende.
  void _walkPath(Canvas canvas, _Grid g, double units, Color color) {
    final path = Path()..moveTo(g.rect.left, g.rect.top);
    Offset head = g.rect.topLeft;
    var left = units;
    for (var s = 0; s < 4 && left > 0; s++) {
      final length = (s.isEven ? g.columns : g.rows).toDouble();
      final part = math.min(left, length);
      head = g.along(s, part);
      path.lineTo(head.dx, head.dy);
      left -= part;
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    _dot(canvas, g.rect.topLeft, Colors.white, 5);
    _dot(canvas, head, color, 8);
  }

  /// Seiten 1 bis [sides] in ihren Farben; die letzte baut sich mit [t] auf.
  /// [sides] größer als 4 zeigt alle vier Seiten fertig.
  void _walkSides(Canvas canvas, _Grid g, int sides, double t) {
    final done = sides > 4;
    final count = done ? 4 : sides;
    Offset head = g.rect.topLeft;
    for (var s = 0; s < count; s++) {
      final length = s.isEven ? g.columns : g.rows;
      final current = !done && s == count - 1;
      final reach = current ? t * length : length.toDouble();
      final color = _sideColors[s];
      final from = g.along(s, 0), to = g.along(s, reach);
      canvas.drawLine(
        from,
        to,
        Paint()
          ..color = color
          ..strokeWidth = 5.5
          ..strokeCap = StrokeCap.round,
      );
      // Zählmarken: jedes abgegangene Kästchen bekommt seine Nummer.
      if (current) {
        for (var k = 1; k <= length; k++) {
          if (k > reach + .001) break;
          final mid = g.along(s, k - .5);
          _text(canvas, '$k', mid - g.outward(s) * 13,
              color: color, size: 12.5);
        }
      }
      if (!current || t >= 1) {
        _sideLabel(canvas, g, s, '$length ${lesson.unit}', color);
      }
      head = to;
    }
    _dot(canvas, g.rect.topLeft, Colors.white, 5);
    _text(canvas, 'Start', g.rect.topLeft + const Offset(-4, -15),
        color: Colors.white70, size: 11.5);
    if (!done) _dot(canvas, head, _sideColors[count - 1], 8);
  }

  void _pairs(Canvas canvas, _Grid g, double t) {
    for (var s = 0; s < 4; s++) {
      final color = s.isEven ? LumoHolo.gold : LumoHolo.mint;
      final length = s.isEven ? g.columns : g.rows;
      // Erst das eine Paar, dann das andere.
      final appear = s.isEven ? (t * 2).clamp(0, 1) : (t * 2 - 1).clamp(0, 1);
      if (appear <= 0) {
        canvas.drawLine(
          g.along(s, 0),
          g.along(s, length.toDouble()),
          Paint()
            ..color = accent.withOpacity(.3)
            ..strokeWidth = 2,
        );
        continue;
      }
      canvas.drawLine(
        g.along(s, 0),
        g.along(s, length.toDouble()),
        Paint()
          ..color = color.withOpacity(appear.toDouble())
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
      _sideLabel(canvas, g, s, '$length ${lesson.unit}', color);
    }
  }

  void _sideLabel(Canvas canvas, _Grid g, int side, String label, Color color) {
    final length = side.isEven ? g.columns : g.rows;
    final mid = g.along(side, length / 2);
    final away = side.isEven ? 30.0 : 34.0;
    _text(canvas, label, mid + g.outward(side) * away, color: color, size: 15);
  }

  /// Zählt die Kästchen der ersten [rows] Reihen. Die erste Reihe steht bei
  /// mehr als einer Reihe schon da; die übrigen kommen mit [t] dazu.
  void _countCells(Canvas canvas, _Grid g, int rows, double t) {
    final first = rows == 1 ? 0 : g.columns;
    final total = rows * g.columns;
    final shown = first + t * (total - first);
    for (var i = 0; i < total; i++) {
      if (i >= shown) break;
      final c = i % g.columns, r = i ~/ g.columns;
      final rect = g.cellRect(c, r).deflate(2);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(5)),
        Paint()
          ..color = (r.isEven ? LumoHolo.cyan : LumoHolo.violet)
              .withOpacity(.4),
      );
      _text(canvas, '${i + 1}', rect.center,
          color: Colors.white, size: math.min(18, g.cell * .42));
    }
  }

  void _rows(Canvas canvas, _Grid g, double t) {
    final shown = t * g.rows;
    for (var r = 0; r < g.rows; r++) {
      final alpha = (shown - r).clamp(0, 1).toDouble();
      if (alpha <= 0) break;
      final color = r.isEven ? LumoHolo.cyan : LumoHolo.violet;
      final band = Rect.fromLTWH(
              g.rect.left, g.rect.top + r * g.cell, g.rect.width, g.cell)
          .deflate(2.5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(band, const Radius.circular(7)),
        Paint()..color = color.withOpacity(.42 * alpha),
      );
      _text(canvas, '${g.columns}', Offset(g.rect.right + 20, band.center.dy),
          color: color.withOpacity(alpha), size: 16);
    }
    if (t >= 1) {
      _text(
          canvas,
          '${g.rows} Reihen',
          Offset(g.rect.center.dx, g.rect.top - 15),
          color: LumoHolo.gold,
          size: 15);
    }
  }

  void _dimensions(Canvas canvas, _Grid g, int w, int h, {bool named = false}) {
    final u = lesson.unit;
    _text(canvas, named ? 'Länge $w $u' : '$w $u',
        Offset(g.rect.center.dx, g.rect.top - 15),
        color: LumoHolo.gold, size: 15);
    final x = g.rect.left - (named ? 34 : 28);
    if (named) {
      _text(canvas, 'Breite', Offset(x, g.rect.center.dy - 10),
          color: LumoHolo.mint, size: 13.5);
      _text(canvas, '$h $u', Offset(x, g.rect.center.dy + 9),
          color: LumoHolo.mint, size: 15);
    } else {
      _text(canvas, '$h $u', Offset(x, g.rect.center.dy),
          color: LumoHolo.mint, size: 15);
    }
  }

  void _square(Canvas canvas, Size size, double t) {
    final s = lesson.side;
    final g = _Grid.fit(size, s, s);
    final u = lesson.unit;
    if (_perimeter) {
      _cells(canvas, g, fill: 0);
      for (var side = 0; side < 4; side++) {
        final appear = (t * 4 - side).clamp(0, 1).toDouble();
        if (appear <= 0) continue;
        canvas.drawLine(
          g.along(side, 0),
          g.along(side, s * appear),
          Paint()
            ..color = LumoHolo.gold
            ..strokeWidth = 6
            ..strokeCap = StrokeCap.round,
        );
        if (appear >= 1) _sideLabel(canvas, g, side, '$s $u', LumoHolo.gold);
      }
    } else {
      _cells(canvas, g, fill: 0);
      _wash(canvas, g, t);
      _outline(canvas, g, accent, width: 2.6);
      _dimensions(canvas, g, s, s);
    }
  }

  /// Links nur der Rand, rechts nur das Innere.
  void _compare(Canvas canvas, Size size, double t) {
    final half = Size(size.width / 2, size.height - 34);
    final w = lesson.width, h = lesson.height;
    final left = _Grid.fit(half, w, h, side: 14, top: 14);
    final right = _Grid.fit(half, w, h,
        side: 14, top: 14, origin: Offset(size.width / 2, 0));
    final edge = (t * 2).clamp(0, 1).toDouble();
    final inner = (t * 2 - 1).clamp(0, 1).toDouble();
    _cells(canvas, left, fill: 0);
    _outline(canvas, left, LumoHolo.gold.withOpacity(.25 + .75 * edge),
        width: 4);
    _cells(canvas, right, fill: 0);
    _wash(canvas, right, inner);
    _outline(canvas, right, accent.withOpacity(.45), width: 1.6);
    final y = size.height - 16;
    _text(canvas, 'Umfang: der Rand', Offset(left.rect.center.dx, y),
        color: LumoHolo.gold, size: 14.5, maxWidth: half.width - 8);
    _text(canvas, 'Fläche: innen', Offset(right.rect.center.dx, y),
        color: LumoHolo.cyan, size: 14.5, maxWidth: half.width - 8);
  }

  void _dot(Canvas canvas, Offset at, Color color, double radius) {
    canvas.drawCircle(
        at,
        radius + 4,
        Paint()
          ..color = color.withOpacity(.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    canvas.drawCircle(at, radius, Paint()..color = color);
    canvas.drawCircle(at, radius * .45, Paint()..color = Colors.white);
  }

  void _text(Canvas canvas, String value, Offset center,
      {required Color color, double size = 14, double? maxWidth}) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'Nunito',
          color: color,
          fontSize: size,
          fontWeight: FontWeight.w900,
          height: 1.1,
          shadows: const [ui.Shadow(color: Color(0xCC000000), blurRadius: 4)],
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: maxWidth ?? double.infinity);
    painter.paint(
        canvas, center - Offset(painter.width / 2, painter.height / 2));
  }

  @override
  bool shouldRepaint(covariant _ShapeLessonPainter old) =>
      old.step != step || old.lesson != lesson || old.accent != accent;
}

/// Lage eines Kästchen-Rechtecks auf der Zeichenfläche.
class _Grid {
  const _Grid(this.rect, this.columns, this.rows, this.cell);

  /// Größtes Raster mit quadratischen Kästchen, das mit Rand für die
  /// Beschriftung in [size] passt.
  factory _Grid.fit(Size size, int columns, int rows,
      {double side = 54, double top = 34, Offset origin = Offset.zero}) {
    final cell = math.min(
      (size.width - 2 * side) / columns,
      (size.height - 2 * top) / rows,
    ).clamp(10.0, 62.0);
    final w = cell * columns, h = cell * rows;
    final rect = Rect.fromLTWH(
      origin.dx + (size.width - w) / 2,
      origin.dy + (size.height - h) / 2,
      w,
      h,
    );
    return _Grid(rect, columns, rows, cell);
  }

  final Rect rect;
  final int columns, rows;
  final double cell;

  Rect cellRect(int column, int row) => Rect.fromLTWH(
      rect.left + column * cell, rect.top + row * cell, cell, cell);

  /// Punkt auf Seite [side] (0 oben, 1 rechts, 2 unten, 3 links), [units]
  /// Kästchenlängen vom Seitenanfang im Uhrzeigersinn.
  Offset along(int side, double units) => switch (side % 4) {
        0 => Offset(rect.left + units * cell, rect.top),
        1 => Offset(rect.right, rect.top + units * cell),
        2 => Offset(rect.right - units * cell, rect.bottom),
        _ => Offset(rect.left, rect.bottom - units * cell),
      };

  /// Richtung von der Seite nach außen.
  Offset outward(int side) => switch (side % 4) {
        0 => const Offset(0, -1),
        1 => const Offset(1, 0),
        2 => const Offset(0, 1),
        _ => const Offset(-1, 0),
      };

  /// Alle Gitterpunkte auf dem Rand, einmal im Uhrzeigersinn.
  List<Offset> get borderPoints => [
        for (var side = 0; side < 4; side++)
          for (var k = 0; k < (side.isEven ? columns : rows); k++)
            along(side, k.toDouble()),
      ];
}
