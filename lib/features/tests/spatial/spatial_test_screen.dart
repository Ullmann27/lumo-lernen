import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_state.dart';
import '../../../core/iq/exam_session_owner.dart';
import '../../../core/learning_attempt_id.dart';
import '../../../core/lumo_voice.dart';
import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/design/lumo_design_system.dart';
import '../../../widgets/design/lumo_motion.dart';
import '../../../widgets/fox/lumo_character.dart';
import '../../../widgets/holo/lumo_holo.dart';
import '../iq/exam_companion_scope.dart';
import '../iq/iq_style.dart';
import '../iq/iq_widgets.dart';
import 'spatial_generator.dart';
import 'spatial_model.dart';
import 'spatial_repository.dart';
import 'spatial_views.dart';

enum _Phase { intro, question, saving, result }

/// Lumo Holo-Denktest: räumliches Denken mit Hologrammen.
///
/// 18 Rätsel in sechs Bereichen, ohne Hilfe und ohne „richtig/falsch“
/// zwischendurch. Am Ende stehen Denkpunkte (ein eigener Lumo-Wert, kein
/// IQ-Wert) und Stärken in Worten. Der Test vergibt keine Sterne und keine
/// XP und ändert den Lernfortschritt nicht.
class SpatialTestScreen extends StatefulWidget {
  const SpatialTestScreen({
    super.key,
    required this.appState,
    this.repository = const SpatialTestRepository(),
    this.seed,
    this.now = DateTime.now,
  });

  final LumoAppState appState;
  final SpatialTestRepository repository;

  /// Fester Startwert – nur für Tests.
  final int? seed;

  /// Uhr – nur für Tests austauschbar.
  final DateTime Function() now;

  @override
  State<SpatialTestScreen> createState() => _SpatialTestScreenState();
}

class _SpatialTestScreenState extends State<SpatialTestScreen> {
  late final ExamSessionOwner _owner;
  late final SpatialTestSession _session;
  final String _sessionId = newLearningAttemptId();
  _Phase _phase = _Phase.intro;
  DateTime? _startedAt;
  SpatialTestResult? _result;
  bool _saveFailed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _owner = ExamSessionOwner(widget.appState)..addListener(_profileChanged);
    _session = SpatialTestSession(grade: _owner.grade, seed: widget.seed);
  }

  void _profileChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _owner.removeListener(_profileChanged);
    _owner.dispose();
    super.dispose();
  }

  void _start() {
    if (_owner.retired || _phase != _Phase.intro) return;
    _startedAt = widget.now();
    setState(() => _phase = _Phase.question);
  }

  void _onAnswer(int index, int choice, int durationMs) {
    if (_owner.retired || _phase != _Phase.question) return;
    if (index != _session.index || _session.finished) return;
    _session.answer(choice, durationMs: durationMs, expectedIndex: index);
    if (_session.finished) {
      unawaited(_finish());
    } else {
      setState(() {});
    }
  }

  Future<void> _finish() async {
    if (_saving || _owner.retired) return;
    _saving = true;
    setState(() => _phase = _Phase.saving);
    try {
      final studentId = _result?.studentId ?? await _owner.studentId();
      if (!mounted || _owner.retired) return;
      final finishedAt = _result?.finishedAt ?? widget.now();
      final result = _result ??= _session.result(
        id: 'holo-${finishedAt.microsecondsSinceEpoch}',
        studentId: studentId,
        finishedAt: finishedAt,
        durationMs:
            finishedAt.difference(_startedAt ?? finishedAt).inMilliseconds,
      );
      await widget.repository.save(result);
      _saveFailed = false;
    } catch (_) {
      _saveFailed = true;
    } finally {
      _saving = false;
      if (mounted && !_owner.retired) {
        setState(
            () => _phase = _result == null ? _Phase.saving : _Phase.result);
      }
    }
  }

  void _readAloud(String text) {
    final voice = LumoVoice.instance;
    unawaited(() async {
      try {
        await voice.stop();
        await voice.speak(text, style: VoiceStyle.warm);
      } catch (_) {
        // Ohne Ton bleibt die Rückmeldung lesbar auf dem Bildschirm.
      }
    }());
  }

  bool get _canPopDirectly =>
      _owner.retired || _phase == _Phase.intro || _phase == _Phase.result;

  Future<void> _handleBack() async {
    switch (_phase) {
      case _Phase.intro:
      case _Phase.result:
        unawaited(LumoVoice.instance.stop());
        Navigator.of(context).pop();
      case _Phase.saving:
        if (_result == null && !_saving) Navigator.of(context).pop();
      case _Phase.question:
        final leave = await showDialog<bool>(
          context: context,
          builder: (context) => const _ExitDialog(),
        );
        if (leave == true && mounted) Navigator.of(context).pop();
    }
  }

  Widget _page(bool reduce) {
    switch (_phase) {
      case _Phase.intro:
        return SpatialIntroView(
          grade: _owner.grade,
          total: _session.totalItems,
          onStart: _start,
          onBack: _handleBack,
          reduceMotion: reduce,
        );
      case _Phase.question:
        final index = _session.index;
        return SpatialQuestionView(
          key: ValueKey('holo-question-$index'),
          puzzle: _session.current,
          index: index,
          total: _session.totalItems,
          perArea: _session.itemsPerArea,
          reduceMotion: reduce,
          onSubmit: (choice, ms) => _onAnswer(index, choice, ms),
          onBack: _handleBack,
        );
      case _Phase.saving:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _saving
                ? Column(mainAxisSize: MainAxisSize.min, children: [
                    const SizedBox(
                      width: 44,
                      height: 44,
                      child: CircularProgressIndicator(
                          strokeWidth: 4, color: LumoVisualTokens.cyanBright),
                    ),
                    const SizedBox(height: 16),
                    Text('Lumo zählt deine Denkpunkte …',
                        style: iqText(17, weight: FontWeight.w900)),
                  ])
                : Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                        'Deine Antworten bleiben erhalten. Das Kinderprofil '
                        'konnte noch nicht geladen werden.',
                        style: iqText(18)),
                    const SizedBox(height: 16),
                    IqPrimaryButton(
                        key: const ValueKey('holo-test-retry'),
                        label: 'Erneut versuchen',
                        onPressed: () => unawaited(_finish())),
                  ]),
          ),
        );
      case _Phase.result:
        final voice = widget.appState.state.settings.voiceEnabled;
        return SpatialChildResultView(
          result: _result!,
          reduceMotion: reduce,
          saveFailed: _saveFailed,
          onRetrySave: _saveFailed ? () => unawaited(_finish()) : null,
          onReadAloud: voice ? _readAloud : null,
          onDone: _handleBack,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.appState.state.settings;
    final calm = settings.reduceAnimations || settings.calmMode;
    final reduce = calm || LumoMotion.reduced(context);
    Widget content = AnimatedSwitcher(
      duration: reduce ? Duration.zero : LumoMotion.page,
      switchInCurve: LumoMotion.enter,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [...previous, if (current != null) current],
      ),
      child: KeyedSubtree(
        key: ValueKey(
            '${_phase.name}-${_phase == _Phase.question ? _session.index : 0}'),
        child: _page(reduce),
      ),
    );
    if (_owner.retired) {
      content = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(
                'Das Kinderprofil wurde gewechselt. Öffne den Test für das '
                'ausgewählte Kind neu.',
                style: iqText(18)),
            const SizedBox(height: 16),
            IqPrimaryButton(
                label: 'Zurück',
                onPressed: () => Navigator.of(context).maybePop()),
          ]),
        ),
      );
    } else if (_phase == _Phase.question && !_session.finished) {
      final puzzle = _session.current;
      content = ExamCompanionScope(
        appState: widget.appState,
        generation: _owner.generation,
        taskId: '$_sessionId-${_session.index}',
        subject: 'Holo-Denktest',
        unit: puzzle.area.title,
        prompt: puzzle.prompt,
        instruction: 'Schau dir das Hologramm an. Wähle ein Bild und tippe '
            'auf Weiter. Im Test gibt Lumo keine Hinweise zur Lösung.',
        child: content,
      );
    }
    if (calm && !MediaQuery.disableAnimationsOf(context)) {
      content = MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: content,
      );
    }
    return PopScope(
      canPop: _canPopDirectly,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: LumoVisualTokens.night,
        body: LumoHoloBackdrop(
          accent: LumoHolo.cyan,
          reduceMotion: reduce,
          child: SafeArea(child: content),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ Start

/// Startseite: was drankommt und wie der Test abläuft.
class SpatialIntroView extends StatelessWidget {
  const SpatialIntroView({
    super.key,
    required this.grade,
    required this.total,
    required this.onStart,
    required this.onBack,
    this.reduceMotion = false,
  });

  final int grade;
  final int total;
  final VoidCallback onStart;
  final VoidCallback onBack;
  final bool reduceMotion;

  static final _sample = VoxelBuild(const [
    [3, 2, 1],
    [2, 1, 0],
    [1, 0, 0],
  ]);

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
            child: Row(children: [
              IqRoundButton(
                key: const ValueKey('holo-test-back'),
                icon: Icons.arrow_back_rounded,
                label: 'Zurück',
                onPressed: onBack,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text('Denktest · $grade. Klasse',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: iqText(15,
                        color: const Color(0xFFDCE8F8), shadows: iqScrim)),
              ),
            ]),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Lumo Holo-Denktest',
                          style: iqText(30,
                              weight: FontWeight.w900,
                              height: 1.1,
                              shadows: iqScrim)),
                      const SizedBox(height: 4),
                      Text('Denken im Raum – mit Hologrammen.',
                          style: iqText(17,
                              weight: FontWeight.w700, shadows: iqScrim)),
                      const SizedBox(height: 12),
                      LumoHoloStage(
                        accent: LumoHolo.cyan,
                        flyInId: 'holo-intro',
                        reduceMotion: reduceMotion,
                        child: Container(
                          height: 170,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xE6082A62), Color(0xF0041A44)],
                            ),
                          ),
                          child: ExcludeSemantics(
                            child: CustomPaint(
                              size: Size.infinite,
                              painter: VoxelHoloPainter(
                                  build: _sample, accent: LumoHolo.cyan),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      IqPanel(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('$total Rätsel, etwa 12 Minuten.',
                                style: iqText(17, height: 1.3)),
                            const SizedBox(height: 6),
                            Text('Du arbeitest allein. Nimm dir Zeit.',
                                style: iqText(17, height: 1.3)),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final area in SpatialArea.values)
                                  IqChip(
                                    label: area.title,
                                    icon: spatialAreaStyle(area).icon,
                                    color: spatialAreaStyle(area).color,
                                    dense: true,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IqBottomBar(
            child: IqPrimaryButton(
              key: const ValueKey('holo-test-start'),
              label: 'Test beginnen',
              icon: Icons.play_arrow_rounded,
              onPressed: onStart,
            ),
          ),
        ],
      );
}

// ---------------------------------------------------------------- Aufgabe

/// Eine Aufgabe: Hologramm oben, vier Antwortbilder darunter.
class SpatialQuestionView extends StatefulWidget {
  const SpatialQuestionView({
    super.key,
    required this.puzzle,
    required this.index,
    required this.total,
    required this.perArea,
    required this.onSubmit,
    required this.onBack,
    this.reduceMotion = false,
    this.haptics = true,
  });

  final SpatialPuzzle puzzle;
  final int index;
  final int total;
  final int perArea;
  final void Function(int choice, int durationMs) onSubmit;
  final VoidCallback onBack;
  final bool reduceMotion;
  final bool haptics;

  @override
  State<SpatialQuestionView> createState() => _SpatialQuestionViewState();
}

class _SpatialQuestionViewState extends State<SpatialQuestionView> {
  final Stopwatch _watch = Stopwatch()..start();
  int? _selected;
  late bool _looking = widget.puzzle.memorize;
  bool _sent = false;

  void _select(int index) {
    if (_sent || _selected == index) return;
    if (widget.haptics) unawaited(HapticFeedback.selectionClick());
    setState(() => _selected = index);
  }

  void _submit() {
    final choice = _selected;
    if (_sent || choice == null) return;
    _sent = true;
    if (widget.haptics) unawaited(HapticFeedback.lightImpact());
    widget.onSubmit(choice, _watch.elapsedMilliseconds);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, page) => _layout(page.maxHeight));
  }

  Widget _layout(double pageHeight) {
    final puzzle = widget.puzzle;
    final style = spatialAreaStyle(puzzle.area);
    final last = widget.index + 1 >= widget.total;
    final prompt = _looking ? 'Schau dir den Bau gut an.' : puzzle.prompt;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
          child: Row(children: [
            IqRoundButton(
              key: const ValueKey('holo-test-back'),
              icon: Icons.arrow_back_rounded,
              label: 'Zurück',
              onPressed: widget.onBack,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      'Rätsel ${widget.index + 1} von ${widget.total}',
                      key: const ValueKey('holo-test-progress'),
                      maxLines: 1,
                      style: iqText(17,
                          weight: FontWeight.w900, shadows: iqScrim),
                    ),
                  ),
                  const SizedBox(height: 7),
                  ExcludeSemantics(
                    child: IqSegmentedProgress(
                        done: widget.index, perArea: widget.perArea),
                  ),
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ]),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: LayoutBuilder(builder: (context, box) {
                  final cardWidth = (box.maxWidth - 12) / 2;
                  final numbers = puzzle.options.first.number != null;
                  final cardHeight =
                      numbers ? 78.0 : (cardWidth * .74).clamp(104.0, 170.0);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IqChip(
                            label: puzzle.area.title,
                            icon: style.icon,
                            color: style.color),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        prompt,
                        key: const ValueKey('holo-test-prompt'),
                        style: iqText(22,
                            weight: FontWeight.w900,
                            height: 1.2,
                            shadows: iqScrim),
                      ),
                      const SizedBox(height: 10),
                      SpatialHoloStem(
                        puzzle: puzzle,
                        reduceMotion: widget.reduceMotion,
                        covered: puzzle.memorize && !_looking,
                        height: puzzle.memorize && !_looking
                            ? 96
                            : puzzle.area == SpatialArea.nets
                                ? 132
                                : (pageHeight * .3).clamp(170.0, 300.0),
                      ),
                      const SizedBox(height: 12),
                      if (!_looking)
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            for (var i = 0; i < puzzle.options.length; i++)
                              SizedBox(
                                width: cardWidth,
                                height: cardHeight,
                                child: SpatialOptionCard(
                                  key: ValueKey('holo-option-$i'),
                                  index: i,
                                  option: puzzle.options[i],
                                  accent: style.color,
                                  selected: _selected == i,
                                  frame: puzzle.area == SpatialArea.mirror,
                                  onTap: () => _select(i),
                                ),
                              ),
                          ],
                        ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ),
        IqBottomBar(
          child: _looking
              ? IqPrimaryButton(
                  key: const ValueKey('holo-memory-ready'),
                  label: 'Ich habe ihn mir gemerkt',
                  icon: Icons.visibility_off_rounded,
                  onPressed: () => setState(() {
                    _looking = false;
                    _watch
                      ..reset()
                      ..start();
                  }),
                )
              : IqPrimaryButton(
                  key: const ValueKey('holo-test-next'),
                  label: _selected == null
                      ? 'Wähle eine Antwort'
                      : last
                          ? 'Test abgeben'
                          : 'Weiter',
                  onPressed: _selected == null ? null : _submit,
                ),
        ),
      ],
    );
  }
}

// --------------------------------------------------------------- Ergebnis

/// Rückmeldung für das Kind: Denkpunkte und Stärken in Worten.
class SpatialChildFeedback {
  SpatialChildFeedback(SpatialTestResult result)
      : headline = result.solved * 3 >= result.total * 2
            ? 'Stark geknobelt!'
            : result.solved * 3 >= result.total
                ? 'Gut gedacht!'
                : 'Danke fürs Knobeln!',
        summary = 'Du hast ${result.solved} von ${result.total} Rätseln '
            'gelöst. Das sind ${result.thinkingPoints} Denkpunkte.',
        strengths = [
          for (final s in result.areaScores)
            if (s.strong) (s.area, s.area.strength),
        ],
        practice = [
          for (final s in result.areaScores)
            if (s.weak) (s.area, s.area.tip),
        ];

  final String headline;
  final String summary;
  final List<(SpatialArea, String)> strengths;
  final List<(SpatialArea, String)> practice;

  String get spoken => [
        headline,
        summary,
        if (strengths.isNotEmpty) 'Das kannst du gut.',
        for (final s in strengths.take(3)) s.$2,
        if (practice.isNotEmpty) 'Das üben wir noch.',
        for (final p in practice.take(2)) '${p.$1.title}. ${p.$2}',
      ].join(' ');
}

class SpatialChildResultView extends StatelessWidget {
  const SpatialChildResultView({
    super.key,
    required this.result,
    required this.onDone,
    this.onReadAloud,
    this.onRetrySave,
    this.saveFailed = false,
    this.reduceMotion = false,
  });

  final SpatialTestResult result;
  final VoidCallback onDone;
  final ValueChanged<String>? onReadAloud;
  final VoidCallback? onRetrySave;
  final bool saveFailed;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final feedback = SpatialChildFeedback(result);
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        ExcludeSemantics(
                          child: LumoCharacter(
                            pose: LumoDesignFoxPose.thumbWink,
                            size: 92,
                            reduceMotion: reduceMotion,
                            idleHops: false,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(feedback.headline,
                                  key: const ValueKey('holo-result-headline'),
                                  style: iqText(27,
                                      weight: FontWeight.w900,
                                      height: 1.15,
                                      shadows: iqScrim)),
                              const SizedBox(height: 4),
                              Text(
                                'Du hast ${result.solved} von ${result.total} '
                                'Rätseln gelöst.',
                                key: const ValueKey('holo-result-summary'),
                                style: iqText(17,
                                    weight: FontWeight.w700,
                                    height: 1.3,
                                    shadows: iqScrim),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LumoHoloStage(
                      accent: LumoHolo.gold,
                      flyInId: 'holo-result-${result.id}',
                      reduceMotion: reduceMotion,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: const LinearGradient(
                            colors: [Color(0xE6082A62), Color(0xF0041A44)],
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.auto_awesome_rounded,
                                color: LumoHolo.gold, size: 34),
                            const SizedBox(width: 12),
                            Text('${result.thinkingPoints}',
                                key: const ValueKey('holo-result-points'),
                                style: iqText(40,
                                    weight: FontWeight.w900,
                                    color: LumoHolo.gold,
                                    height: 1)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text('Denkpunkte',
                                  style: iqText(20, weight: FontWeight.w900)),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (onReadAloud != null) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          key: const ValueKey('holo-result-read'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            minimumSize: const Size(48, 48),
                            backgroundColor:
                                LumoVisualTokens.navigation.withValues(alpha: .7),
                          ),
                          onPressed: () => onReadAloud!(feedback.spoken),
                          icon: const Icon(Icons.volume_up_rounded),
                          label: Text('Vorlesen', style: iqText(15)),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    _ResultPanel(
                      title: 'Das kannst du gut',
                      icon: Icons.star_rounded,
                      color: LumoHolo.mint,
                      lines: feedback.strengths.isEmpty
                          ? const [
                              (
                                null,
                                'Du hast alle Rätsel bis zum Ende probiert. '
                                    'Das ist stark.'
                              )
                            ]
                          : feedback.strengths,
                    ),
                    if (feedback.practice.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _ResultPanel(
                        title: 'Das üben wir noch',
                        icon: Icons.fitness_center_rounded,
                        color: LumoHolo.gold,
                        lines: [
                          for (final p in feedback.practice.take(2))
                            (p.$1, '${p.$1.title}: ${p.$2}'),
                        ],
                      ),
                    ],
                    if (saveFailed) ...[
                      const SizedBox(height: 10),
                      IqPanel(
                        accent: LumoHolo.rose,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text('Das Ergebnis ist noch nicht gespeichert.',
                                style: iqText(16)),
                            const SizedBox(height: 8),
                            IqPrimaryButton(
                              key: const ValueKey('holo-result-retry'),
                              label: 'Noch einmal speichern',
                              icon: Icons.refresh_rounded,
                              outlined: true,
                              onPressed: onRetrySave,
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      'Deine Eltern sehen das Ergebnis im Elternbereich.',
                      textAlign: TextAlign.center,
                      style: iqText(13.5,
                          weight: FontWeight.w700,
                          color: const Color(0xFFDCE8F8)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        IqBottomBar(
          child: IqPrimaryButton(
            key: const ValueKey('holo-result-done'),
            label: 'Fertig',
            icon: Icons.check_rounded,
            onPressed: onDone,
          ),
        ),
      ],
    );
  }
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({
    required this.title,
    required this.icon,
    required this.color,
    required this.lines,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<(SpatialArea?, String)> lines;

  @override
  Widget build(BuildContext context) => IqPanel(
        accent: color,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    style: iqText(19, weight: FontWeight.w900, color: color)),
              ),
            ]),
            for (final (area, text) in lines)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (area != null) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(spatialAreaStyle(area).icon,
                            size: 20, color: spatialAreaStyle(area).color),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(text, style: iqText(16.5, height: 1.3)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
}

/// „Test wirklich beenden?“ – ohne Speichern.
class _ExitDialog extends StatelessWidget {
  const _ExitDialog();

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              child: IqPanel(
                strong: true,
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Test wirklich beenden?',
                        textAlign: TextAlign.center,
                        style:
                            iqText(23, weight: FontWeight.w900, height: 1.2)),
                    const SizedBox(height: 8),
                    Text(
                      'Deine Antworten gehen dabei verloren. '
                      'Es wird nichts gespeichert.',
                      textAlign: TextAlign.center,
                      style: iqText(15,
                          weight: FontWeight.w700,
                          color: LumoVisualTokens.muted,
                          height: 1.4),
                    ),
                    const SizedBox(height: 18),
                    IqPrimaryButton(
                      key: const ValueKey('holo-exit-stay'),
                      label: 'Weitermachen',
                      icon: Icons.play_arrow_rounded,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                    const SizedBox(height: 10),
                    IqPrimaryButton(
                      key: const ValueKey('holo-exit-confirm'),
                      label: 'Beenden',
                      icon: Icons.close_rounded,
                      outlined: true,
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
