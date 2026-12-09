import '../../../widgets/fox/stage/lumo_stage_targets.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/data_chart_exercise.dart';
import '../../../core/lumo_voice.dart';
import '../../../domain/learning/lumo_learning_domain.dart';
import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/design/lumo_answer_crystal.dart';
import '../../../widgets/design/lumo_motion.dart';
import '../../../widgets/design/lumo_task_motion.dart';
import '../../../widgets/holo/lumo_holo.dart';
import '../lumo_task_entrance.dart';
import '../widgets/data_chart_workbench.dart';
import '../widgets/interactive_task_workspace.dart';
import '../widgets/learning_way_transfer.dart';
import '../../shared/widgets/lumo_premium_effects.dart';
import '../../schoolbook/widgets/schoolbook_task_widgets.dart';
import 'lumo_premium_visuals.dart';
import 'shape_trace_task_renderer.dart';
import 'writing_task_renderer.dart';
import 'reading_passage_card.dart';
import 'pictogram_task_prompt.dart';
import 'grade_one_science_picture_options.dart';
import '../../../widgets/design/lumo_task_object_art.dart';

class AdaptiveTaskAnswer {
  const AdaptiveTaskAnswer({
    required this.task,
    required this.answer,
    required this.correct,
    this.hintUsed = false, this.workshopFeedback = false,
  });

  final TaskInstance task;
  final Object answer;
  final bool correct;
  final bool hintUsed;
  final bool workshopFeedback;
}

class AdaptiveTaskRenderer extends StatefulWidget {
  const AdaptiveTaskRenderer({
    super.key,
    required this.task,
    this.onAnswered, this.workshopVoice, this.onWorkshopContinue,
    this.onWritingSubmitted,
    this.onShapeTraced,
    this.onWritingPraise,
    this.allowRetry = true,
    this.offerLearningWayTransfer = false,
    this.animatePrompt = false,
    this.onInteraction,
    this.requestedHelpLevel = 0,
    this.reduceMotion = false,
    this.activeObjectId,
    this.slow = false,
    this.replaySerial = 0,
    this.guided = false,
    this.feedback,
    this.nextHelp,
  });

  final TaskInstance task;
  final ValueChanged<AdaptiveTaskAnswer>? onAnswered;
  final ValueChanged<WritingTaskResult>? onWritingSubmitted;
  final ValueChanged<ShapeTraceTaskResult>? onShapeTraced;

  /// Speaks Lumo's praise after a real writing attempt (voice permitting).
  final ValueChanged<String>? onWritingPraise;
  final VoidCallback? onWorkshopContinue;
  final LumoVoice? workshopVoice;
  final bool allowRetry;
  final bool offerLearningWayTransfer;
  final bool animatePrompt;
  final ValueChanged<TaskWorkspaceInteraction>? onInteraction;
  final int requestedHelpLevel;
  final bool reduceMotion;
  final String? activeObjectId;
  final bool slow;
  final int replaySerial;

  /// The solution has been worked through together. Every answer can be
  /// tapped again, so the child picks the explained answer among all of them
  /// instead of tapping the last one left.
  final bool guided;

  /// Help that belongs to the child's last answer; shown directly above the
  /// answers, where the child is looking.
  final Widget? feedback;

  /// Methodenwechsel: Sind die eigenen Tippstufen der Aufgabe gezeigt, liefert
  /// die Übung hier die nächste andere Erklärweise (Titel, Text), statt
  /// denselben Hinweis zu wiederholen. Null in Tests und Schularbeiten.
  final (String, String) Function()? nextHelp;

  @override
  State<AdaptiveTaskRenderer> createState() => _AdaptiveTaskRendererState();
}

class _AdaptiveTaskRendererState extends State<AdaptiveTaskRenderer> {
  final _entranceKey = GlobalKey(debugLabel: 'learning-task-switcher');
  // Turning the phone or folding the Fold switches between row and column.
  // These keys move both halves instead of rebuilding them, so counters the
  // child already moved stay where they are.
  final _questionKey = GlobalKey(debugLabel: 'task-question');
  final _answerKey = GlobalKey(debugLabel: 'task-answers');
  Object? _picked;
  final Set<String> _wrongAnswers = <String>{};
  bool _showGentleHint = false;
  int _localHelpLevel = 0;
  int _helpPresses = 0;
  (String, String)? _otherHelp;
  bool _workspaceHelpUsed = false;
  bool _marbleOpen = false;
  // Zählt richtige Antworten dieser Fläche; löst nur den Lichtimpuls aus.
  int _holoBurst = 0;
  String? _workspaceExplanation;
  String? _workspaceKind;
  Map<String, Object?> _workspaceState = const {};

  int get _helpLevel => math.max(
        widget.requestedHelpLevel,
        math.max(_localHelpLevel, widget.guided ? 3 : 0),
      );

  @override
  void didUpdateWidget(covariant AdaptiveTaskRenderer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.task.taskInstanceId != widget.task.taskInstanceId ||
        oldWidget.task.prompt != widget.task.prompt) {
      _picked = null;
      _wrongAnswers.clear();
      _showGentleHint = false;
      _localHelpLevel = 0;
      _helpPresses = 0;
      _otherHelp = null;
      _workspaceHelpUsed = false;
      _marbleOpen = false;
      _workspaceExplanation = null;
      _workspaceKind = null;
      _workspaceState = const {};
    } else if (widget.guided && !oldWidget.guided) {
      // The worked solution starts with all answers available again.
      _wrongAnswers.clear();
    }
  }

  void _workspaceChanged(TaskWorkspaceInteraction interaction) {
    if (!mounted || interaction.taskId != widget.task.taskInstanceId) return;
    _workspaceState = interaction.visibleState;
    final changed = _workspaceExplanation != interaction.explanation ||
        (interaction.isHelp && !_workspaceHelpUsed);
    if (changed) {
      setState(() {
        _workspaceExplanation = interaction.explanation;
        _workspaceKind = interaction.visibleState['kind'] as String?;
        _workspaceHelpUsed |= interaction.isHelp;
      });
    }
    widget.onInteraction?.call(interaction);
  }

  bool get _solved =>
      _picked != null && '$_picked' == '${widget.task.correctAnswer}';

  // The actual prompt enters once. Keep the material, answers, and the
  // stage target at their permanent coordinates even on the first frame.
  Widget _enterPrompt(Widget prompt) => widget.animatePrompt
      ? LumoTaskEntrance(
          key: _entranceKey,
          instanceId: widget.task.taskInstanceId,
          reduceMotion: widget.reduceMotion,
          child: prompt,
        )
      : prompt;

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final dataChart = task.visualPayload.data['dataChart'] as DataChartExercise?;

    if (task.taskType == TaskType.writingCanvas) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _goal(task),
          const SizedBox(height: 12),
          if (widget.feedback != null) ...[
            widget.feedback!,
            const SizedBox(height: 12),
          ],
          LumoHoloFlyIn(
            flyInId: task.taskInstanceId,
            reduceMotion: widget.reduceMotion,
            child: WritingTaskRenderer(
              task: task,
              presentPrompt: _enterPrompt,
              showLanguageExample: widget.allowRetry,
              reduceMotion: widget.reduceMotion,
              onSubmitted: widget.onWritingSubmitted,
              speak: widget.onWritingPraise,
            ),
          ),
        ],
      );
    }

    // 2026-06-05 Iter 20: Form-Nachzeichnen-Aufgaben (Quadrat, Kreis, ...).
    // Eigener Renderer mit Demo-Phase (Strich fuer Strich vorgezeichnet)
    // und Trace-Phase (Kind zeichnet auf leerem Canvas nach).
    if (task.taskType == TaskType.shapeTrace) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _goal(task),
          const SizedBox(height: 12),
          if (widget.feedback != null) ...[
            widget.feedback!,
            const SizedBox(height: 12),
          ],
          LumoHoloFlyIn(
            flyInId: task.taskInstanceId,
            reduceMotion: widget.reduceMotion,
            child: ShapeTraceTaskRenderer(
              task: task,
              presentPrompt: _enterPrompt,
              onSubmitted: widget.onShapeTraced,
              allowRetry: widget.allowRetry,
            ),
          ),
        ],
      );
    }

    // 2026-06-06 Iter 26: Frage-Card mit Schulbuch-Akzent.
    // Heinz: 'sieht nicht eindrucksvoll aus'. Vorher schlichte cream Card.
    // Jetzt: linker Buch-Spine in Subject-Farbe (vertikaler 8px Streifen),
    // Subject-Label als Chip-Pill statt nur Text, papier-Schatten unten.
    final subjectAccent = switch (task.subject) {
      LearningSubject.mathematik => LumoVisualTokens.cyanBright,
      LearningSubject.deutsch => const Color(0xFFA78BFA),
      LearningSubject.sachkunde => const Color(0xFF5EE6B8),
      LearningSubject.englisch => const Color(0xFFFFB84D),
      LearningSubject.logik => const Color(0xFFC6A8FF),
    };
    // Fold innen: zwei richtige Arbeitsflächen, Handy: vertikal.
    final questionCard = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 2026-06-06 FIX: Border mit unterschiedlichen Farben + borderRadius
        // crasht Flutter silent (Widget unsichtbar). Loesung: Outer Container
        // mit border-Side links als separate child, dann inner Card mit
        // borderRadius + uniform border.
        LumoStageTarget(
          id: 'learning-task',
          child: _enterPrompt(LumoHoloStage(
            key: const ValueKey('task-holo-stage'),
            accent: subjectAccent,
            flyInId: task.taskInstanceId,
            burstSerial: _holoBurst,
            reduceMotion: widget.reduceMotion,
            // Nur im Lernbildschirm: Die Seite gleitet zur neuen Aufgabe.
            focus: widget.animatePrompt,
            child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: LumoVisualTokens.cyan.withOpacity(.50),
                width: 1.3,
              ),
              boxShadow: [
                BoxShadow(
                  color: LumoVisualTokens.cyan.withOpacity(0.30),
                  blurRadius: 26,
                  offset: const Offset(0, 10),
                ),
                const BoxShadow(
                  color: Color(0x66000000),
                  blurRadius: 22,
                  offset: Offset(0, 12),
                ),
                BoxShadow(
                  color: Colors.white.withOpacity(0.16),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Leuchtende Fachkante statt Papier-Buchrücken.
                    Container(
                      width: 5,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            subjectAccent,
                            subjectAccent.withOpacity(.18)
                          ],
                        ),
                      ),
                    ),
                    // Hauptbereich
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(17, 18, 18, 18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xF00F3F7A),
                              Color(0xF4092150),
                              Color(0xED0C356A),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          border: Border.all(
                            color: LumoVisualTokens.cyan.withOpacity(.28),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: subjectAccent.withOpacity(0.16),
                                borderRadius: BorderRadius.circular(
                                  LumoRadius.pill,
                                ),
                                border: Border.all(
                                  color: subjectAccent.withOpacity(0.70),
                                ),
                              ),
                              child: Text(
                                _subjectLabel(task.subject),
                                style: TextStyle(
                                  fontFamily: 'Nunito',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.6,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _goal(task),
                            const SizedBox(height: 12),
                            if (task.subject == LearningSubject.deutsch &&
                                const [
                                  'Sätze lesen',
                                  'Lesesinn',
                                  'Reihenfolge',
                                ].contains(task.parameters['unit']) &&
                                task.prompt.contains('\n'))
                              ReadingPassageCard(prompt: task.prompt)
                            else if (PictogramTaskPrompt.supports(task.prompt))
                              PictogramTaskPrompt(prompt: task.prompt)
                            else
                              _prompt(task),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ))),
        ),
        const SizedBox(height: 12),
        LumoStageTarget(
          id: 'task-workspace',
          kind: LumoStageRegionKind.obstacle,
          child: LumoHoloFlyIn(
            flyInId: task.taskInstanceId,
            index: 1,
            reduceMotion: widget.reduceMotion,
            child: dataChart != null
              ? DataChartObservations(exercise: dataChart)
              : widget.allowRetry
              ? InteractiveTaskWorkspace(
                  key: ValueKey('task-workspace-${task.taskInstanceId}'),
                  task: task,
                  fallback: _AdaptiveVisual(
                    task: task,
                    picked: _picked,
                    solved: _solved,
                  ),
                  enabled: !_solved,
                  workshopVoice: widget.workshopVoice,
                  marbleOpen: _marbleOpen,
                  onMarbleContinue: widget.onWorkshopContinue,
                  onMarbleVisibility: (open) => setState(() => _marbleOpen = open),
                  onMarbleAnswer: (answer) => _pick(task.options.firstWhere(
                    (option) => '${option.payload ?? option.label}' == '$answer'), workshopFeedback: true),
                  helpLevel: _helpLevel,
                  reduceMotion: widget.reduceMotion,
                  showSolution: _solved,
                  activeObjectId: widget.activeObjectId,
                  slow: widget.slow,
                  replaySerial: widget.replaySerial,
                  onInteraction: _workspaceChanged,
                )
              : _AdaptiveVisual(task: task, picked: _picked, solved: _solved),
          ),
        ),
      ],
    );
    final answerPanel = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.feedback != null) ...[
          LumoStageTarget(id: 'task-feedback', child: widget.feedback!),
          const SizedBox(height: 14),
        ],
        // The worked solution directly above already says what to do.
        if (dataChart == null && !(widget.guided && !_solved)) ...[
          Text(
            'Wähle die richtige Antwort:',
            style: LumoTextStyles.label.copyWith(
              color: Colors.white,
              fontSize: 14,
              shadows: const [Shadow(color: Color(0xAA000000), blurRadius: 6)],
            ),
          ),
          const SizedBox(height: 12),
        ],
        LumoStageTarget(
          key: const ValueKey('adaptive-answer-stage'),
          id: 'answers',
          kind: LumoStageRegionKind.answers,
          child: dataChart != null
              ? DataChartAnswer(
                  key: ValueKey(task.taskInstanceId),
                  exercise: dataChart,
                  enabled: !(_solved || (!widget.allowRetry && _wrongAnswers.isNotEmpty)),
                  rejectedValues: _wrongAnswers,
                  onSubmit: (value) => _pick(task.options.firstWhere((option) => option.payload == value)),
                )
              : _OptionGrid(
            task: task,
            picked: _picked,
            wrongAnswers: _wrongAnswers,
            solved: _solved,
            enabled:
                !(_solved || (!widget.allowRetry && _wrongAnswers.isNotEmpty)),
            reduceMotion: widget.reduceMotion,
            onPick: _pick,
          ),
        ),
        if (widget.allowRetry && !_solved && !widget.guided)
          LumoStageTarget(
              id: 'lesson-hint',
              kind: LumoStageRegionKind.control,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: OutlinedButton.icon(
                    key: const ValueKey('lesson-hint-button'),
                    icon: const Icon(Icons.lightbulb_rounded),
                    label: Text(
                      _showGentleHint ? 'Anders erklären' : 'Tipp von Lumo',
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFFFD36A),
                      minimumSize: const Size(48, 48),
                      side: const BorderSide(color: Color(0xB3FFDA7B)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 13,
                      ),
                    ),
                    onPressed: () {
                      // Eigene Tippstufen der Aufgabe zuerst; danach eine
                      // andere Erklärweise statt derselben Stufe noch einmal.
                      final eigene = task.helpPayload.guidedSteps
                          .where((step) => step.trim().isNotEmpty)
                          .length
                          .clamp(1, 3);
                      final presses = _helpPresses + 1;
                      final anders = presses > eigene ? widget.nextHelp?.call() : null;
                      setState(() {
                        _showGentleHint = true;
                        _helpPresses = presses;
                        _localHelpLevel = (_localHelpLevel + 1).clamp(1, 3);
                        if (anders != null) _otherHelp = anders;
                      });
                      widget.onInteraction?.call(
                        TaskWorkspaceInteraction(
                          taskId: task.taskInstanceId,
                          objectId: 'task-workspace',
                          action: 'requestHelp',
                          visibleState: {
                            ..._workspaceState,
                            'helpLevel': _helpLevel,
                          },
                          explanation: _workspaceExplanation ??
                              InteractiveTaskWorkspace.goalFor(task),
                          isHelp: true,
                        ),
                      );
                    },
                  ),
                ),
              )),
        if (widget.allowRetry && _helpLevel > 0 && !_solved && !widget.guided)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: _LocalHelpBanner(
              task: task,
              wrongCount: _wrongAnswers.length,
              explanation: _otherHelp?.$2 ??
                  (_workspaceKind == 'evidence' ? null : _workspaceExplanation),
              methode: _otherHelp?.$1,
              helpLevel: _helpLevel,
            ),
          ),
        if (_solved && widget.allowRetry && widget.offerLearningWayTransfer)
          if (LearningWayChallenge.forTask(task) case final challenge?)
            LearningWayTransfer(
              key: ValueKey('learning-way-transfer-${task.taskInstanceId}'),
              challenge: challenge,
            ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        // Wide comparison visuals (for example measurements and fractions)
        // need the complete Fold width. Splitting those into two ~300dp
        // columns causes clipping even though simple visuals are safe there.
        final simpleVisual = switch (task.visualPayload.type) {
          VisualType.none ||
          VisualType.dots ||
          VisualType.tenOnes ||
          VisualType.numberLine ||
          VisualType.syllables ||
          VisualType.shape ||
          VisualType.quantityCompare =>
            true,
          _ => false,
        };
        final shortViewport = constraints.hasBoundedHeight &&
            constraints.maxHeight < 850;
        final wideThreshold =
            simpleVisual && shortViewport ? 620.0 : (simpleVisual ? 760.0 : 1260.0);
        final wide = constraints.maxWidth >= wideThreshold &&
            MediaQuery.textScalerOf(context).scale(1) <= 1.25;
        final data = task.visualPayload.data;
        final marbleLayout = widget.allowRetry && task.parameters['grade'] == 1 &&
            data['operation'] == 'addition' && data['left'] is int && data['right'] is int &&
            (data['left'] as int) + (data['right'] as int) <= 10;
        if (wide && !marbleLayout) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: KeyedSubtree(key: _questionKey, child: questionCard)),
              if (!_marbleOpen) ...[
                const SizedBox(width: 16),
                Expanded(child: KeyedSubtree(key: _answerKey, child: answerPanel)),
              ],
            ],
          );
        }
        final verticalGap = constraints.hasBoundedHeight &&
                constraints.maxHeight < 900
            ? 6.0
            : 17.0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KeyedSubtree(key: _questionKey, child: questionCard),
            if (!_marbleOpen) ...[
              SizedBox(height: verticalGap),
              KeyedSubtree(key: _answerKey, child: answerPanel),
            ],
          ],
        );
      },
    );
  }

  static final _equation = RegExp(
    r'^\s*\d+(?:[,.]\d+)?\s*[+−×·*:÷-]\s*\d+(?:[,.]\d+)?\s*=\s*\?\s*$',
  );

  Widget _prompt(TaskInstance task) {
    final shortMath = task.subject == LearningSubject.mathematik &&
        task.prompt.length < 24;
    final style = TextStyle(
      fontFamily: 'Nunito',
      fontSize: shortMath ? math.min(41, _promptSize(task.prompt) * 1.2) : _promptSize(task.prompt),
      fontWeight: FontWeight.w900,
      color: LumoVisualTokens.white,
      shadows: const [Shadow(color: Color(0xAA37D2FD), blurRadius: 12)],
      height: 1.12,
    );
    final align = shortMath ? TextAlign.center : TextAlign.start;
    if (widget.allowRetry && shortMath && _equation.hasMatch(task.prompt)) {
      return LumoEquationReveal(
        key: const ValueKey('learning-equation-reveal'),
        text: task.prompt,
        style: style,
        textAlign: align,
        reduced: widget.reduceMotion,
        solution: _solved ? '${task.correctAnswer}' : null,
      );
    }
    return Text(
      LumoTaskObjectArt.matchWordImage(prompt: task.prompt, answer: task.correctAnswer)?.displayPrompt ?? task.prompt,
      textAlign: align,
      style: style,
    );
  }

  String _goalText(TaskInstance task) => widget.allowRetry
      ? InteractiveTaskWorkspace.goalFor(task)
      : 'Lies die Aufgabe aufmerksam und antworte selbstständig.';

  Widget _goal(TaskInstance task) => Semantics(
        label: 'Dein Lernziel: ${_goalText(task)}',
        excludeSemantics: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.flag_outlined, color: Color(0xFFB9DCEB), size: 19),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                _goalText(task),
                key: const ValueKey('task-learning-goal'),
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 13,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFC5DCEA),
                ),
              ),
            ),
          ],
        ),
      );

  void _pick(AnswerOption option, {bool workshopFeedback = false}) {
    if (_solved || (!widget.allowRetry && _wrongAnswers.isNotEmpty)) return;
    final answer = option.payload ?? option.label;
    final answerKey = '$answer';
    if (_wrongAnswers.contains(answerKey)) return;
    final correct = answerKey == '${widget.task.correctAnswer}';

    setState(() {
      if (correct) {
        _picked = answer;
        _holoBurst++;
      } else if (!widget.guided) {
        _wrongAnswers.add(answerKey);
      }
    });

    widget.onAnswered?.call(
      AdaptiveTaskAnswer(
        task: widget.task,
        answer: answer,
        correct: correct,
        workshopFeedback: workshopFeedback,
        hintUsed: _showGentleHint || _workspaceHelpUsed || _helpLevel > 0,
      ),
    );
  }

  String _subjectLabel(LearningSubject subject) {
    return switch (subject) {
      LearningSubject.deutsch => 'Deutsch',
      LearningSubject.mathematik => 'Mathematik',
      LearningSubject.sachkunde => 'Sachunterricht',
      LearningSubject.englisch => 'Englisch',
      LearningSubject.logik => 'Logik',
    };
  }
}

class _LocalHelpBanner extends StatelessWidget {
  const _LocalHelpBanner({
    required this.task,
    required this.wrongCount,
    this.explanation,
    this.helpLevel = 1,
    this.methode,
  });

  final TaskInstance task;
  final int wrongCount;
  final String? explanation;
  final int helpLevel;

  /// Titel der anderen Erklärweise (Methodenwechsel), sonst null.
  final String? methode;

  @override
  Widget build(BuildContext context) {
    final hint = explanation ?? _buildHint(task);
    // 2026-06-06 Iter 27: Premium-Look fuer Lumo-Hilfe-Banner.
    // Vorher: flacher gelber Container. Jetzt: Gradient + Glow + groesserer
    // Mascot-Avatar im farbigen Kreis. Header in Pill-Form abgesetzt.
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xE60C2D5D), Color(0xE9081C40)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(LumoRadius.lg),
        border: Border.all(
          color: LumoVisualTokens.cyan.withOpacity(.58),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: LumoVisualTokens.cyan.withOpacity(0.22),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF0A315F),
              shape: BoxShape.circle,
              border: Border.all(
                color: LumoVisualTokens.cyanBright,
                width: 1.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: LumoVisualTokens.cyan.withOpacity(0.35),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            // 2026-06-06 Iter 28: Echte Lumo-Pose statt nur Emoji.
            // Heinz' Wunsch: 'mehr Professionalitaet'. Wir nutzen den
            // vorhandenen Companion-PNG (lumo_think) - faellt bei
            // Asset-Fehler auf Emoji zurueck.
            child: ClipOval(
              child: Image.asset(
                'assets/companion/lumo_think.png',
                width: 44,
                height: 44,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                    const Text('🦊', style: TextStyle(fontSize: 26)),
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF174C8C),
                    borderRadius: BorderRadius.circular(LumoRadius.pill),
                    boxShadow: [
                      BoxShadow(
                        color: LumoVisualTokens.cyan.withOpacity(0.35),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Text(
                    methode != null
                        ? '💡 $methode'
                        : wrongCount == 0
                            ? '💡 Ein Tipp von Lumo'
                            : '💡 Noch ein Tipp von Lumo',
                    key: const ValueKey('lesson-hint-title'),
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  hint,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: LumoVisualTokens.white,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _buildHint(TaskInstance task) {
    // The checked adapter owns the didactic sequence. Do not infer an
    // operation from arbitrary digits or insert an unrelated example word.
    final steps = task.helpPayload.guidedSteps
        .where((step) => step.trim().isNotEmpty)
        .toList(growable: false);
    if (steps.isNotEmpty) {
      return steps[(helpLevel - 1).clamp(0, steps.length - 1)];
    }
    final hint = task.helpPayload.shortHint;
    if (hint != null && hint.trim().isNotEmpty) return hint;
    return InteractiveTaskWorkspace.goalFor(task);
  }
}

class _OptionGrid extends StatelessWidget {
  const _OptionGrid({
    required this.task,
    required this.picked,
    required this.wrongAnswers,
    required this.solved,
    required this.onPick,
    this.enabled = true,
    this.reduceMotion = false,
  });

  final TaskInstance task;
  final Object? picked;
  final Set<String> wrongAnswers;
  final bool solved;
  final ValueChanged<AnswerOption> onPick;
  final bool enabled;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final choicePictures = GradeOneSciencePictureOptions.forTask(task);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 460;
        // Kurze Antworten (Zahlen, Wörter) stehen am Handy zu zweit nebeneinander,
        // damit Aufgabe und alle Antworten gemeinsam ins Bild passen.
        final shortAnswers = task.options.every((o) => o.label.length <= 14) &&
            MediaQuery.textScalerOf(context).scale(1) <= 1.3;
        // Vier kurze Antwortkacheln bleiben auch auf Tablets ein
        // ausgewogenes 2×2-Raster statt einer unruhigen 3+1-Anordnung.
        // Längere Antworttexte und andere Auswahlanzahlen behalten ihre
        // bisherigen responsiven Regeln.
        final balancedFour = shortAnswers && task.options.length == 4;
        final itemWidth = balancedFour
            ? (constraints.maxWidth - 12) / 2
            : compact
                ? (shortAnswers
                    ? (constraints.maxWidth - 12) / 2
                    : constraints.maxWidth)
                : (constraints.maxWidth - 24) / 3;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: task.options.map((option) {
            final payload = option.payload ?? option.label;
            final isPicked = picked != null && '$picked' == '$payload';
            final isWrongPicked = wrongAnswers.contains('$payload');
            final isCorrect = '$payload' == '${task.correctAnswer}';
            // The primary Maths practice uses the real crystal controls as
            // part of the task flow, not merely in an isolated demo module.
            // Keep long written answers in the readable original cards.
            final crystalAnswer = task.subject == LearningSubject.mathematik &&
                option.label.length <= 14;
            return SizedBox(
              width: itemWidth,
              child: LumoHoloFlyIn(
                flyInId: task.taskInstanceId,
                index: 2 + task.options.indexOf(option),
                reduceMotion: reduceMotion,
                child: crystalAnswer
                  ? LumoAnswerCrystal(
                      buttonKey: ValueKey('math-crystal-${option.label}'),
                      label: option.label,
                      fontSize: option.label.length >= 9 ? 20 : 29,
                      state: solved && isCorrect
                          ? LumoCrystalState.correct
                          : isWrongPicked
                              ? LumoCrystalState.retry
                              : LumoCrystalState.neutral,
                      onPressed: !enabled || solved || isWrongPicked
                          ? null
                          : () => onPick(option),
                    )
                  : _AnswerButton(
                      key: ValueKey('answer-option-${option.id}'),
                      label: option.label,
                      picture: choicePictures[option.id],
                      isPicked: isPicked,
                      isWrongPicked: isWrongPicked,
                      isCorrect: isCorrect,
                      solved: solved,
                      enabled: enabled,
                      reduceMotion: reduceMotion,
                      onTap: () => onPick(option),
                    ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

/// 2026-06-05 Iter 19/B5: Stateful Antwort-Button mit Feedback-Animation.
/// - Richtig (solved+isCorrect): kurz pulsen (Scale 1.0 -> 1.08 -> 1.0)
/// - Falsch (isWrongPicked): 3x wackeln (links/rechts) wie Kopfschuetteln
/// Animation startet einmalig wenn Status sich aendert; alte Tilt+Color
/// bleiben unveraendert.
class _AnswerButton extends StatefulWidget {
  const _AnswerButton({
    super.key,
    required this.label,
    required this.isPicked,
    required this.isWrongPicked,
    required this.isCorrect,
    required this.solved,
    required this.onTap,
    this.picture,
    this.enabled = true,
    this.reduceMotion = false,
  });

  final String label;
  final Widget? picture;
  final bool isPicked;
  final bool isWrongPicked;
  final bool isCorrect;
  final bool solved;
  final VoidCallback onTap;
  final bool enabled;
  final bool reduceMotion;

  @override
  State<_AnswerButton> createState() => _AnswerButtonState();
}

class _AnswerButtonState extends State<_AnswerButton>
    with TickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
  );
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void didUpdateWidget(covariant _AnswerButton old) {
    super.didUpdateWidget(old);
    if (widget.reduceMotion || LumoMotion.reduced(context)) {
      _pulse.reset();
      _shake.reset();
      return;
    }
    final justSolved =
        widget.solved && widget.isCorrect && !(old.solved && old.isCorrect);
    final justWrong = widget.isWrongPicked && !old.isWrongPicked;
    if (justSolved) {
      _pulse.forward(from: 0);
    } else if (justWrong) {
      _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color border;
    final Color textColor;

    if (widget.solved && widget.isCorrect) {
      bg = const Color(0xFF176C5B);
      border = const Color(0xFF5FF0BF);
      textColor = Colors.white;
    } else if (widget.isWrongPicked) {
      bg = const Color(0xFF6D2448);
      border = const Color(0xFFFF7AA5);
      textColor = Colors.white;
    } else if (widget.solved) {
      bg = const Color(0xFF10294D);
      border = const Color(0xFF315D86);
      textColor = const Color(0xFF7895B5);
    } else {
      bg = const Color(0xFF1552A3);
      border = LumoVisualTokens.cyan.withOpacity(.75);
      textColor = Colors.white;
    }

    // 2026-06-05 Iter 17/A5: LumoTiltCard 3D-Neigung um die Antwort-Cards.
    // Auf Desktop/Tablet folgt die Karte dem Finger-/Mouse-Hover (4.6 Grad),
    // auf Touch-only spring-back. Tap funktioniert weiterhin normal.
    // Disabled-State (solved/isWrongPicked) ohne Tilt damit nur aktive Cards
    // reagieren.
    final quiet = widget.reduceMotion || LumoMotion.reduced(context);
    final enabled = widget.enabled && !(widget.solved || widget.isWrongPicked);
    // 2026-06-06 Iter 26: Premium-Look fuer Answer-Cards.
    // Heinz: 'Aufgaben sehen nicht eindrucksvoll aus'. Vorher flache Pills mit
    // 2px Border. Jetzt: weicher 3D-Schatten + Top-Shine (Glas-Effekt) +
    // subtiler Hintergrund-Verlauf, abgerundete Card statt komplette Pill.
    final shadowColor = widget.solved && widget.isCorrect
        ? const Color(0xFF22C55E)
        : widget.isWrongPicked
            ? const Color(0xFFF43F5E)
            : Colors.black;
    final label = Text(
      widget.label,
      textAlign: TextAlign.center,
      softWrap: true,
      style: TextStyle(
        fontFamily: 'Nunito',
        fontSize: 22,
        fontWeight: FontWeight.w900,
        color: textColor,
      ),
    );
    final card = AnimatedContainer(
      duration: quiet ? Duration.zero : const Duration(milliseconds: 180),
      constraints: const BoxConstraints(minHeight: 80),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(Colors.white.withOpacity(0.10), bg),
            Color.alphaBlend(Colors.black.withOpacity(0.16), bg),
          ],
        ),
        borderRadius: BorderRadius.circular(LumoRadius.lg),
        border: Border.all(color: border, width: 2),
        boxShadow: [
          BoxShadow(
            color: shadowColor.withOpacity(
              widget.solved || widget.isWrongPicked ? 0.22 : 0.12,
            ),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
          // Subtiler Inner-Glow oben (Glas-Shine) ueber zweite Box-Shadow
          BoxShadow(
            color: LumoVisualTokens.cyan.withOpacity(0.20),
            blurRadius: 8,
            offset: const Offset(0, 1),
            spreadRadius: -2,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.solved && widget.isCorrect)
            const Padding(
              padding: EdgeInsets.only(right: 7),
              child: Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF22C55E),
                size: 20,
              ),
            ),
          if (widget.isWrongPicked)
            const Padding(
              padding: EdgeInsets.only(right: 7),
              child: Icon(
                Icons.cancel_rounded,
                color: Color(0xFFF43F5E),
                size: 20,
              ),
            ),
          Flexible(
            child: widget.picture == null ? label : Column(
              mainAxisSize: MainAxisSize.min,
              children: [widget.picture!, const SizedBox(height: 8), label],
            ),
          ),
        ],
      ),
    );
    // 2026-06-05 Iter 19/B5: Feedback-Animation um die Card legen.
    // Pulse fuer Richtig, Shake fuer Falsch. AnimatedBuilder nur wenn aktiv.
    Widget animated = card;
    animated = AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_pulse, _shake]),
      child: card,
      builder: (context, child) {
        // Pulse: 1.0 -> 1.08 -> 1.0 (sin-Kurve)
        final p = quiet ? 0.0 : _pulse.value;
        final scale =
            p == 0 ? 1.0 : 1.0 + 0.08 * (1 - (2 * p - 1) * (2 * p - 1));
        // Shake: 3x links/rechts +/- 8px ueber 420ms
        final s = quiet ? 0.0 : _shake.value;
        final dx = s == 0 ? 0.0 : 8.0 * (1 - s) * _shakeWave(s);
        return Transform.translate(
          offset: Offset(dx, 0),
          child: Transform.scale(scale: scale, child: child),
        );
      },
    );
    // Wenn aktive Card: in LumoTiltCard fuer 3D-Effekt + Tap-Forward.
    // Sonst nur GestureDetector (kein Tilt fuer disabled Cards).
    return Semantics(
      button: true,
      enabled: enabled,
      value: widget.solved && widget.isCorrect
          ? 'Richtig'
          : widget.isWrongPicked
              ? 'Noch nicht richtig'
              : null,
      child: enabled && !quiet
          ? LumoTiltCard(onTap: widget.onTap, child: animated)
          : Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(LumoRadius.lg),
                onTap: enabled ? widget.onTap : null,
                child: animated,
              )),
    );
  }

  /// Sinus-Shake-Welle: drei volle Schwingungen ueber 0..1.
  double _shakeWave(double t) => math.sin(t * 3 * 2 * math.pi);
}

class _AdaptiveVisual extends StatelessWidget {
  const _AdaptiveVisual({
    required this.task,
    required this.picked,
    required this.solved,
  });

  final TaskInstance task;
  final Object? picked;
  final bool solved;

  @override
  Widget build(BuildContext context) {
    return switch (task.visualPayload.type) {
      VisualType.dots => _DotsVisual(task: task),
      VisualType.tenOnes => _TenOnesVisual(task: task),
      VisualType.numberLine => _NumberLineVisual(
          task: task,
          picked: picked,
          solved: solved,
        ),
      VisualType.shape => _ShapeVisual(
          task: task,
          picked: picked,
          solved: solved,
        ),
      VisualType.syllables => _SyllableVisual(task: task),
      // Heinz' neue Visuals (Mai 2026):
      VisualType.quantityCompare => QuantityCompareVisual(task: task),
      VisualType.clock => ClockFaceVisual(task: task),
      VisualType.money => MoneyCoinsVisual(task: task),
      VisualType.fractionPizza => FractionPizzaVisual(task: task),
      VisualType.barChart => BarChartMiniVisual(task: task),
      VisualType.rhymeBubble => RhymeBubbleVisual(task: task),
      VisualType.syllableClap => SyllableClapVisual(task: task),
      VisualType.wordFamilyTree => WordFamilyTreeVisual(task: task),
      VisualType.sentenceBlocks => SentenceBlocksVisual(task: task),
      VisualType.wordTypeColor => WordTypeColorVisual(task: task),
      VisualType.articleCards => ArticleCardsVisual(task: task),
      // Geometrie + Groessen 2026-06-03 (Heinz: "Rechteck mit Maßen"):
      VisualType.rectangleMeasure => RectangleMeasureVisual(task: task),
      VisualType.rulerCompare => RulerCompareVisual(task: task),
      VisualType.scaleMeasure => ScaleMeasureVisual(task: task),
      // 2026-06-05 Iter 18/B1:
      VisualType.writtenArithmetic => WrittenArithmeticVisual(task: task),
      VisualType.divisionGroups => DivisionGroupsVisual(task: task),
      VisualType.numberCompare => NumberCompareVisual(
          task: task, evaluatedSymbol: solved ? '${task.correctAnswer}' : null),
      VisualType.simpleBarChart => SimpleBarChartVisual(task: task),
      // 2026-06-05 Iter 19/B3:
      VisualType.storyStage => StoryStageVisual(task: task),
      _ => _wordPictureVisual(task) ?? _SchoolbookFallbackVisual(task: task),
    };
  }
}

class _DotsVisual extends StatelessWidget {
  const _DotsVisual({required this.task});

  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final numbers = _allInts(task.prompt);
    final operation = _operationFromTask(task);
    final left = _readInt(data['left']) ??
        _readInt(data['start']) ??
        (numbers.isNotEmpty ? numbers[0] : 0);
    final right = _readInt(data['right']) ??
        _readInt(data['takeAway']) ??
        (numbers.length > 1 ? numbers[1] : 0);
    final answer = _readInt(task.correctAnswer);
    final expected = operation == 'subtraction' ? left - right : left + right;
    if (left < 0 ||
        right < 0 ||
        left > 20 ||
        right > 20 ||
        expected < 0 ||
        answer != expected) {
      return const SizedBox.shrink();
    }
    final emoji = _emojiForPrompt(task.prompt);

    if (operation == 'subtraction' && left > 10 && right > 0) {
      return SchoolbookTaskCard(
        title: 'Wegnehmen-Bild',
        subtitle: 'Erst anschauen, dann wegnehmen und zählen.',
        ribbonLabel: '−',
        helperText: 'Start: $left. Nimm $right weg und zähle, was noch da ist.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TwentyFrameVisual(start: left, takeAway: right),
            const SizedBox(height: 16),
            NumberLineJumpVisual(start: left, takeAway: right),
          ],
        ),
      );
    }

    return _MathQuantityAdventureCard(
      title: operation == 'subtraction' ? 'Wegnehmen-Bild' : 'Mengenbild',
      subtitle: operation == 'subtraction'
          ? 'Streiche weg und zähle, was bleibt.'
          : 'Lege beide Mengen zusammen.',
      symbol: operation == 'subtraction' ? '−' : '+',
      child: emoji != null
          ? _ObjectMathVisual(
              left: left,
              right: right,
              operation: operation,
              emoji: emoji,
            )
          : QuantityDotsVisual(
              left: left,
              operator: operation == 'subtraction' ? '-' : '+',
              right: right,
            ),
    );
  }
}

class _MathQuantityAdventureCard extends StatelessWidget {
  const _MathQuantityAdventureCard({
    required this.title,
    required this.subtitle,
    required this.symbol,
    required this.child,
  });

  final String title;
  final String subtitle;
  final String symbol;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xDD0D386F), Color(0xE80A244C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: LumoVisualTokens.cyan.withOpacity(.55),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: LumoVisualTokens.cyan.withOpacity(.18),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: LumoVisualTokens.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF39DFFF), Color(0xFF2B72FF)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: LumoVisualTokens.cyan.withOpacity(.42),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: Text(
                  symbol,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          child,
        ],
      ),
    );
  }
}

class _ObjectMathVisual extends StatelessWidget {
  const _ObjectMathVisual({
    required this.left,
    required this.right,
    required this.operation,
    required this.emoji,
  });

  final int left;
  final int right;
  final String operation;
  final String emoji;

  @override
  Widget build(BuildContext context) {
    if (operation == 'subtraction') {
      return _ObjectGroup(count: left, crossed: right, emoji: emoji);
    }
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        _ObjectGroup(count: left, crossed: 0, emoji: emoji),
        Text(
          '+',
          style: LumoTextStyles.heading1.copyWith(
            color: LumoVisualTokens.cyanBright,
            fontWeight: FontWeight.w900,
            shadows: const [Shadow(color: Color(0xAA37D2FD), blurRadius: 10)],
          ),
        ),
        _ObjectGroup(count: right, crossed: 0, emoji: emoji),
      ],
    );
  }
}

class _ObjectGroup extends StatelessWidget {
  const _ObjectGroup({
    required this.count,
    required this.crossed,
    required this.emoji,
  });

  final int count;
  final int crossed;
  final String emoji;

  @override
  Widget build(BuildContext context) {
    final safeCount = count.clamp(0, 20).toInt();
    final safeCrossed = crossed.clamp(0, safeCount).toInt();
    if (safeCount == 0) {
      return Text(
        '0',
        style: LumoTextStyles.heading2.copyWith(color: LumoColors.ink500),
      );
    }
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: List.generate(safeCount, (index) {
        final isCrossed = index < safeCrossed;
        return Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: isCrossed ? .25 : 1,
              child: Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF19538F), Color(0xFF0B315F)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: LumoVisualTokens.cyan.withOpacity(.55),
                  ),
                ),
                child: LumoTaskObjectArt(emoji: emoji, size: 26),
              ),
            ),
            if (isCrossed)
              Transform.rotate(
                angle: -.68,
                child: Container(
                  width: 38,
                  height: 3,
                  color: LumoColors.ink700.withOpacity(.72),
                ),
              ),
          ],
        );
      }),
    );
  }
}

class _TenOnesVisual extends StatelessWidget {
  const _TenOnesVisual({required this.task});

  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final tens = _readInt(data['tens']);
    final ones = _readInt(data['ones']);
    if (tens == null || ones == null || tens < 0 || ones < 0 || ones > 9) {
      return const SizedBox.shrink();
    }
    final target = tens * 10 + ones;
    if (tens > 20) {
      return SchoolbookTaskCard(
        title: 'Zehner und Einer',
        subtitle: 'Ein Zehner besteht aus zehn Einern.',
        ribbonLabel: '$target',
        child: Text('$tens Zehner und $ones Einer',
            style: LumoTextStyles.heading2),
      );
    }
    return SchoolbookTaskCard(
      title: 'Zehner und Einer',
      subtitle: 'Stangen sind Zehner, Punkte sind Einer.',
      ribbonLabel: '$target',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(
              tens,
              (_) => Container(
                width: 18,
                height: 72,
                decoration: BoxDecoration(
                  color: LumoColors.orange.withOpacity(.78),
                  borderRadius: BorderRadius.circular(LumoRadius.sm),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: List.generate(
              ones,
              (_) => Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: LumoColors.gold.withOpacity(.85),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NumberLineVisual extends StatelessWidget {
  const _NumberLineVisual({
    required this.task,
    required this.picked,
    required this.solved,
  });

  final TaskInstance task;
  final Object? picked;
  final bool solved;

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final start = _readInt(data['start']);
    final takeAway = _readInt(data['takeAway']);
    if (start != null && takeAway != null && start > 0 && takeAway > 0) {
      return SchoolbookTaskCard(
        title: 'Zahlenstrahl-Sprung',
        subtitle: 'Springe Schritt für Schritt zurück.',
        ribbonLabel: '0–20',
        child: NumberLineJumpVisual(start: start, takeAway: takeAway),
      );
    }
    final numbers = task.options
        .map((option) => _readInt(option.payload ?? option.label))
        .whereType<int>()
        .toSet()
        .toList()
      ..sort();
    if (numbers.length < 2) return const SizedBox.shrink();
    final answer = _readInt(task.correctAnswer);
    final pickedNumber = picked == null ? null : _readInt(picked);
    return SchoolbookTaskCard(
      title: 'Zahlenstrahl',
      subtitle: 'Suche die Zahl auf der Linie.',
      ribbonLabel: 'Linie',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: numbers.map((number) {
          final selected = pickedNumber == number;
          final correct = solved && number == answer;
          return Container(
            width: correct || selected ? 42 : 34,
            height: correct || selected ? 42 : 34,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: correct
                    ? const [Color(0xFF24C997), Color(0xFF116F60)]
                    : selected
                        ? const [Color(0xFFFFB52E), Color(0xFFC96B00)]
                        : const [Color(0xFF19538F), Color(0xFF0C315F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              border: Border.all(
                color: correct
                    ? const Color(0xFF5FF0BF)
                    : selected
                        ? LumoVisualTokens.gold
                        : LumoVisualTokens.cyan.withOpacity(.55),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: (correct
                          ? const Color(0xFF5FF0BF)
                          : selected
                              ? LumoVisualTokens.gold
                              : LumoVisualTokens.cyan)
                      .withOpacity(.22),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Center(
              child: Text(
                '$number',
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ShapeVisual extends StatelessWidget {
  const _ShapeVisual({
    required this.task,
    required this.picked,
    required this.solved,
  });

  final TaskInstance task;
  final Object? picked;
  final bool solved;

  @override
  Widget build(BuildContext context) {
    // Premium-Formen mit echtem CustomPainter statt nur Material-Icon.
    // Jede Form bekommt eigene Farbe + Schatten + Verlauf.
    const shapes = <String, _ShapeKind>{
      'Dreieck': _ShapeKind.triangle,
      'Kreis': _ShapeKind.circle,
      'Quadrat': _ShapeKind.square,
      'Rechteck': _ShapeKind.rectangle,
      'Oval': _ShapeKind.oval,
    };
    const colors = <String, Color>{
      'Dreieck': Color(0xFFFFB800),
      'Kreis': Color(0xFF60A5FA),
      'Quadrat': Color(0xFFF472B6),
      'Rechteck': Color(0xFF34D399),
      'Oval': Color(0xFFA78BFA),
    };
    return SchoolbookTaskCard(
      title: 'Formenhilfe',
      subtitle: 'Schau genau: Welche Form passt?',
      ribbonLabel: 'Form',
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        alignment: WrapAlignment.center,
        children: shapes.entries
            .where(
          (entry) => task.options.any((option) => option.label == entry.key),
        )
            .map((entry) {
          final selected = '$picked' == entry.key;
          final correct = solved && '${task.correctAnswer}' == entry.key;
          final shapeColor = colors[entry.key] ?? LumoColors.orange;
          return Container(
            key: ValueKey('shape-help-${entry.key}'),
            width: 110,
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: correct
                    ? const [Color(0xCC176C5B), Color(0xDD0B3A35)]
                    : selected
                        ? const [Color(0xCCD98212), Color(0xDD75420A)]
                        : const [Color(0xCC174E8B), Color(0xDD0D356A)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(LumoRadius.lg),
              border: Border.all(
                color: correct
                    ? const Color(0xFF5FF0BF)
                    : selected
                        ? LumoVisualTokens.gold
                        : shapeColor.withOpacity(0.62),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: shapeColor.withOpacity(0.20),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                  spreadRadius: -2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 60,
                  height: 60,
                  child: CustomPaint(
                    painter: _ShapePainter(
                      kind: entry.value,
                      color: correct ? const Color(0xFF22C55E) : shapeColor,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  entry.key,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: LumoVisualTokens.white,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

enum _ShapeKind { triangle, circle, square, rectangle, oval }

class _ShapePainter extends CustomPainter {
  _ShapePainter({required this.kind, required this.color});
  final _ShapeKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [color, color.withOpacity(0.65)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..color = color.withOpacity(0.85)
      ..strokeJoin = StrokeJoin.round;

    switch (kind) {
      case _ShapeKind.triangle:
        final path = Path()
          ..moveTo(w / 2, h * 0.10)
          ..lineTo(w * 0.90, h * 0.88)
          ..lineTo(w * 0.10, h * 0.88)
          ..close();
        canvas.drawPath(path, paint);
        canvas.drawPath(path, stroke);
        break;
      case _ShapeKind.circle:
        canvas.drawCircle(Offset(w / 2, h / 2), w * 0.40, paint);
        canvas.drawCircle(Offset(w / 2, h / 2), w * 0.40, stroke);
        break;
      case _ShapeKind.oval:
        final rect = Rect.fromLTWH(w * 0.08, h * 0.25, w * 0.84, h * 0.50);
        canvas.drawOval(rect, paint);
        canvas.drawOval(rect, stroke);
        break;
      case _ShapeKind.square:
        final rect = Rect.fromLTWH(w * 0.14, h * 0.14, w * 0.72, h * 0.72);
        canvas.drawRect(rect, paint);
        canvas.drawRect(rect, stroke);
        break;
      case _ShapeKind.rectangle:
        final rect = Rect.fromLTWH(w * 0.08, h * 0.25, w * 0.84, h * 0.50);
        canvas.drawRect(rect, paint);
        canvas.drawRect(rect, stroke);
        break;
    }
  }

  @override
  bool shouldRepaint(_ShapePainter old) =>
      old.kind != kind || old.color != color;
}

class _SyllableVisual extends StatelessWidget {
  const _SyllableVisual({required this.task});

  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final word = task.visualPayload.data['word']?.toString() ??
        task.parameters['word']?.toString() ??
        '';
    final rawSyllables = task.visualPayload.data['syllables'];
    final syllables = rawSyllables is List
        ? rawSyllables.map((e) => e.toString()).toList(growable: false)
        : null;
    return SchoolbookTaskCard(
      title: 'Silben klatschen',
      subtitle: 'Sprich das Wort langsam und klatsche bei jeder Silbe.',
      ribbonLabel: 'Silben',
      accentColor: LumoColors.purple,
      child: SyllableChipRow(
        word: word.isEmpty ? 'Wort' : word,
        syllables: syllables,
        accentColor: LumoColors.purple,
      ),
    );
  }
}

class _SchoolbookFallbackVisual extends StatelessWidget {
  const _SchoolbookFallbackVisual({required this.task});

  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final visual = task.parameters['visual']?.toString() ?? '';
    final data = task.visualPayload.data;

    if (visual == 'number_house') {
      final given = RegExp(r'Rechenhaus\s+(\d+):\s*(\d+)\s*\+\s*\?')
          .firstMatch(task.prompt);
      final target = int.tryParse(given?[1] ?? '');
      final left = int.tryParse(given?[2] ?? '');
      if (target == null || left == null || target < left) {
        return const SizedBox.shrink();
      }
      final right = target - left;
      return SchoolbookTaskCard(
        title: 'Rechenhaus',
        subtitle:
            'Die Dachzahl ist das Ganze. Die Zimmer ergeben zusammen das Dach.',
        ribbonLabel: '$target',
        helperText:
            'Schau zuerst auf das Dach. Dann suchst du die Partnerzahl zu $left.',
        child: NumberHouseVisual(
          target: target,
          rows: <List<int>>[
            <int>[left, right],
            <int>[0, target],
          ],
          missingIndex: 1,
        ),
      );
    }

    if (visual == 'sound_choice') {
      final word = data['word']?.toString() ??
          task.prompt.replaceFirst('St oder Sp?', '').trim();
      return SchoolbookTaskCard(
        title: 'St oder Sp?',
        subtitle: 'Sprich den Anfang langsam und höre genau hin.',
        ribbonLabel: 'Laut',
        accentColor: LumoColors.purple,
        child: SoundChoiceCard(word: word, choices: const <String>['St', 'Sp']),
      );
    }

    if (visual == 'writing_line') {
      final word = _givenWord(task);
      if (word == null) return const SizedBox.shrink();
      return SchoolbookTaskCard(
        title: 'Das gegebene Wort untersuchen',
        subtitle:
            'Lies das Wort. Welche Veränderung ist in der Aufgabe gefragt?',
        ribbonLabel: 'Wort',
        accentColor: LumoColors.purple,
        child: WordCardRow(words: [word], accentColor: LumoColors.purple),
      );
    }

    // Das Mengenbild passt nur, wenn die Aufgabe wirklich „a + b“ oder
    // „a − b“ im Zahlenraum bis 20 ist. Vorher erschien es bei jeder
    // Mathe-Aufgabe mit zwei Zahlen (Zahlenmauer, Uhr, Marktstand, 694 …)
    // und zeigte dann eine falsche Rechnung.
    final numbers = _allInts(task.prompt);
    if (task.subject == LearningSubject.mathematik &&
        _simpleTwoNumberSum(task, numbers) != null) {
      return _DotsVisual(task: task);
    }

    final unitFromParams = task.parameters['unit']?.toString() ?? '';
    if (task.subject == LearningSubject.deutsch &&
        unitFromParams == 'Satz bauen') {
      // An unanswered task may only model the information the child has been
      // given. The answer key must never assemble a preview of the solution.
      return SchoolbookTaskCard(
        title: 'Sätze genau prüfen',
        subtitle:
            'Lies die Vorschläge. Achte darauf, ob die Wörter zusammenpassen.',
        ribbonLabel: 'Satz',
        accentColor: LumoColors.blue,
        child: Text(task.prompt),
      );
    }

    if (task.subject == LearningSubject.deutsch &&
        (unitFromParams.startsWith('Anfangslaut') ||
            unitFromParams.startsWith('Endlaut'))) {
      final word = _givenWord(task);
      if (word == null) return const SizedBox.shrink();
      final highlight = unitFromParams.startsWith('End') ? 'end' : 'start';
      return SchoolbookTaskCard(
        title: highlight == 'end' ? 'Endlaut hören' : 'Anfangslaut hören',
        subtitle: highlight == 'end'
            ? 'Sprich das Wort und höre genau auf den letzten Laut.'
            : 'Sprich das Wort und höre genau auf den ersten Laut.',
        ribbonLabel: 'Laut',
        accentColor: LumoColors.purple,
        child: SoundHighlightWord(
          word: word,
          highlight: highlight,
          color: LumoColors.purple,
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

/// 'addition' oder 'subtraction', wenn die Antwort genau a + b bzw. a − b der
/// beiden Zahlen im Text ist und alles im Zahlenraum bis 20 liegt.
double _promptSize(String prompt) => prompt.length > 110
    ? 19
    : prompt.length > 60
        ? 21
        : prompt.length > 28
            ? 24
            : 30;

String? _simpleTwoNumberSum(TaskInstance task, List<int> numbers) {
  if (numbers.length != 2) return null;
  final answer = _readInt(task.correctAnswer);
  if (answer == null) return null;
  final a = numbers[0], b = numbers[1];
  if (a < 0 || b < 0 || a > 20 || b > 20) return null;
  final expression = RegExp(
          r'^\s*(?:Rechne\s+)?(\d+)\s*([+−-])\s*(\d+)\s*(?:=\s*\?|[.!?])?\s*$')
      .firstMatch(task.prompt);
  String? operation;
  if (expression != null) {
    operation = expression[2] == '+' ? 'addition' : 'subtraction';
  } else if (RegExp(
          r'^\S+ hat \d+ [^.?!]+ und findet \d+ dazu\. Wie viele sind es\?$')
      .hasMatch(task.prompt.trim())) {
    operation = 'addition';
  } else {
    final data = task.visualPayload.data;
    if (_readInt(data['left']) == a && _readInt(data['right']) == b) {
      final declared = data['operation'];
      if (declared == 'addition' || declared == 'subtraction') {
        operation = declared as String;
      }
    }
  }
  if (operation == 'addition' && answer == a + b && answer <= 20) {
    return operation;
  }
  if (operation == 'subtraction' && answer == a - b && answer >= 0) {
    return operation;
  }
  return null;
}

String? _givenWord(TaskInstance task) {
  final candidate = task.visualPayload.data['word']?.toString() ??
      task.parameters['word']?.toString();
  if (candidate != null && candidate.trim().isNotEmpty) {
    final word = candidate.trim();
    final occurrence = RegExp(
      '(^|[^A-Za-zÄÖÜäöüß])${RegExp.escape(word)}(\$|[^A-Za-zÄÖÜäöüß])',
      caseSensitive: false,
    );
    if (occurrence.hasMatch(task.prompt)) return word;
  }
  final spoken = RegExp(r'Mit welchem Laut (?:beginnt|endet)\s+(.+?)\?')
      .firstMatch(task.prompt);
  if (spoken != null) return spoken[1]!.trim();
  final plural = RegExp(r'Aus 1 mach 2:\s*(.+?)\s*->').firstMatch(task.prompt);
  return plural?[1]?.trim();
}

String _operationFromTask(TaskInstance task) {
  final dataOperation = task.visualPayload.data['operation']?.toString();
  if (dataOperation == 'subtraction' || dataOperation == 'addition') {
    return dataOperation!;
  }
  final byAnswer = _simpleTwoNumberSum(task, _allInts(task.prompt));
  if (byAnswer != null) return byAnswer;
  final p = task.prompt.toLowerCase();
  if (p.contains('-') ||
      p.contains('isst') ||
      p.contains('iszt') ||
      p.contains('weg') ||
      p.contains('bleiben') ||
      p.contains('übrig') ||
      p.contains('gibt') ||
      p.contains('verliert')) {
    return 'subtraction';
  }
  return 'addition';
}

Widget? _wordPictureVisual(TaskInstance task) {
  final cue = LumoTaskObjectArt.matchWordImage(
    prompt: task.prompt,
    answer: task.correctAnswer,
  );
  if (cue == null) return null;
  return Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Center(
      child: LumoTaskHeroCard(
        child: LumoTaskObjectArt(name: cue.name, emoji: cue.emoji, size: 168),
      ),
    ),
  );
}

String? _emojiForPrompt(String prompt) {
  final p = prompt.toLowerCase();
  if (p.contains('schokolade')) return '🍫';
  if (p.contains('apfel') || p.contains('äpfel')) return '🍎';
  if (p.contains('banane')) return '🍌';
  if (p.contains('birne')) return '🍐';
  if (p.contains('keks')) return '🍪';
  if (p.contains('ball')) return '⚽';
  if (p.contains('stern')) return '⭐';
  if (p.contains('blume')) return '🌸';
  return null;
}

List<int> _allInts(String value) {
  return RegExp(r'-?\d+')
      .allMatches(value)
      .map((match) => int.parse(match.group(0)!))
      .toList(growable: false);
}

int? _readInt(Object? value) {
  if (value is int) return value;
  if (value is! String || !RegExp(r'^-?\d+$').hasMatch(value.trim())) {
    return null;
  }
  return int.tryParse(value.trim());
}
