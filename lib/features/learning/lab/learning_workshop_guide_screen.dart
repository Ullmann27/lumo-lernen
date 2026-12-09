import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_state.dart';
import '../../../core/lumo_learning_narration.dart';
import '../../../core/school_exercise_generator.dart';
import '../../../theme/lumo_visual_tokens.dart';
import '../cross_grade_practice_screen.dart';
import 'learning_workshop_catalog.dart';
import 'learning_workshop_ten_bridge.dart';
import 'learning_workshop_tutor_card.dart';
import 'learning_workshop_syllable_flow.dart';
import 'learning_workshop_visuals.dart';

/// Local worked example and self-check. These observations never enter the
/// assessed answer/reward writers; the next exercise owns its own evidence.
class LearningWorkshopGuideScreen extends StatefulWidget {
  const LearningWorkshopGuideScreen({
    super.key,
    required this.appState,
    required this.guide,
  });
  final LumoAppState appState;
  final WorkshopGuide guide;

  @override
  State<LearningWorkshopGuideScreen> createState() =>
      _LearningWorkshopGuideScreenState();
}

class _LearningWorkshopGuideScreenState
    extends State<LearningWorkshopGuideScreen> with WidgetsBindingObserver {
  final _answer = TextEditingController();
  final _narration = LumoLearningNarration();
  late final int _profileGeneration;
  int _step = 0;
  bool _hintShown = false;
  bool _solutionShown = false;
  bool _profileChanged = false;
  bool _foreground = true;
  bool _routeActive = true;
  bool _openingPractice = false;
  bool? _correct;

  @override
  void initState() {
    super.initState();
    _profileGeneration = widget.appState.profileGeneration;
    WidgetsBinding.instance.addObserver(this);
    _foreground = WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    widget.appState.addListener(_watchProfile);
  }

  void _watchProfile() {
    if (!mounted) return;
    if (widget.appState.profileGeneration != _profileGeneration) {
      _profileChanged = true;
      unawaited(_narration.stop());
    } else if (!widget.appState.state.settings.voiceEnabled) {
      unawaited(_narration.stop());
    }
    setState(() {});
  }

  bool get _active =>
      mounted &&
      !_profileChanged &&
      _foreground &&
      _routeActive &&
      widget.appState.profileGeneration == _profileGeneration;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.isCurrentOf(context) ?? true;
    if (_routeActive && !current) {
      unawaited(_narration.pause());
    }
    _routeActive = current;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) unawaited(_narration.pause());
    if (mounted) setState(() {});
  }

  Future<void> _read({bool slower = false, bool repeat = false}) async {
    if (!_active || !widget.appState.state.settings.voiceEnabled) return;
    try {
      if (repeat) {
        await _narration.repeat();
      } else {
        await _narration.read(
          widget.guide.steps[_step].text,
          speedFactor: slower ? .75 : 1,
        );
      }
    } catch (_) {
      // The exact authored explanation remains readable when audio is absent.
    }
  }

  void _changeStep(int index) {
    if (!_active || index < 0 || index >= widget.guide.steps.length) return;
    unawaited(_narration.stop());
    setState(() => _step = index);
  }

  Future<void> _practice() async {
    if (!_active || _openingPractice) return;
    final guide = widget.guide;
    final available = Curriculum.unitsForGrade(
      guide.subject,
      guide.grade,
      currentGradeOnly: true,
    );
    if (!available.contains(guide.unit)) return;
    setState(() => _openingPractice = true);
    try {
      await _narration.stop();
      if (!mounted || !_active) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => CrossGradePracticeScreen(
            profileName: widget.appState.state.childName,
            enrolledGrade: widget.appState.state.grade,
            lessonGrade: guide.grade,
            subject: guide.subject,
            unit: guide.unit,
            appState: widget.appState,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _openingPractice = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final guide = widget.guide;
    final step = guide.steps[_step];
    const ink = LumoVisualTokens.white;
    const secondary = Color(0xFFCFDFF1);
    return Scaffold(
      backgroundColor: LumoVisualTokens.night,
      appBar: AppBar(
        title: Text(guide.title),
        foregroundColor: ink,
        backgroundColor: LumoVisualTokens.night,
      ),
      body: SafeArea(
        child: _profileChanged
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Das Kinderprofil wurde gewechselt. '
                    'Öffne die Lernwerkstatt für das neue Profil erneut.',
                    style: TextStyle(color: ink, fontSize: 18),
                  ),
                ),
              )
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 900),
                  child: ListView(
                    key: const ValueKey('workshop-guide-content'),
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
                    children: [
                      Text(
                        '${guide.subject} · ${guide.grade}. Klasse',
                        style: const TextStyle(
                          color: LumoVisualTokens.cyanBright,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        guide.goal,
                        style: const TextStyle(
                          color: ink,
                          fontSize: 22,
                          height: 1.3,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (guide.extension) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'Entdeckerwissen · freiwillige Vertiefung',
                          key: ValueKey('workshop-extension-label'),
                          style: TextStyle(
                            color: Color(0xFFFFD182),
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      LearningWorkshopTutorCard(
                        narration: _narration,
                        active: _active,
                        voiceEnabled:
                            widget.appState.state.settings.voiceEnabled,
                        reduceMotion:
                            widget.appState.state.settings.reduceAnimations ||
                                widget.appState.state.settings.calmMode,
                        step: _step + 1,
                        stepCount: guide.steps.length,
                        onRead: () => unawaited(_read()),
                        onSlower: () => unawaited(_read(slower: true)),
                        onRepeat: () => unawaited(_read(repeat: true)),
                        onPause: () => unawaited(_narration.pause()),
                      ),
                      const SizedBox(height: 24),
                      // A07: Silben bauen (Ma-ma, Son-ne, Ba-na-ne, Transfer
                      // Ma-ril-le) mit Einflug, Silbenbögen und Hilfen 1–3.
                      if (WorkshopSyllableTasks.forGuide(guide)
                          case final tasks?) ...[
                        WorkshopSyllableFlow(
                          key: ValueKey('workshop-syllables-${guide.id}'),
                          tasks: tasks,
                          enabled: _active,
                          onReadInstruction:
                              widget.appState.state.settings.voiceEnabled
                                  ? () => unawaited(_narration.read(
                                        WorkshopSyllableFlow.instruction,
                                        originalOnly: true,
                                      ))
                                  : null,
                          onStopInstruction: () => unawaited(_narration.stop()),
                          reduceMotion:
                              widget.appState.state.settings.reduceAnimations ||
                                  widget.appState.state.settings.calmMode,
                        ),
                        const SizedBox(height: 24),
                      ],
                      if (guide.model != null) ...[
                        WorkshopVisualModel(
                          key: ValueKey('workshop-visual-${guide.model!.id}'),
                          definition: guide.model!,
                          reduceMotion: widget.appState.state.settings.reduceAnimations || widget.appState.state.settings.calmMode,
                        ),
                        const SizedBox(height: 24),
                      ],
                      // A06: Zehnerübergang 8 + 7 als geführter Ablauf mit
                      // Einflug, Zehnerbündel, Hilfen 1–3 und Rückmeldung.
                      if (WorkshopTenBridgeTasks.forGuide(guide)
                          case final tasks?) ...[
                        WorkshopTenBridgeFlow(
                          key: ValueKey('workshop-ten-bridge-${guide.id}'),
                          tasks: tasks,
                          enabled: _active,
                          reduceMotion:
                              widget.appState.state.settings.reduceAnimations ||
                                  widget.appState.state.settings.calmMode,
                        ),
                        const SizedBox(height: 24),
                      ],
                      Semantics(
                        label:
                            'Erklärung, Schritt ${_step + 1} von ${guide.steps.length}',
                        child: LinearProgressIndicator(
                          value: (_step + 1) / guide.steps.length,
                          minHeight: 6,
                          color: LumoVisualTokens.cyanBright,
                          backgroundColor: const Color(0xFF1C416A),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF17476E), Color(0xFF102E51)],
                          ),
                          border: Border.all(color: const Color(0xFF5BABC6)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Schritt ${_step + 1} · ${step.title}',
                              key: const ValueKey('workshop-step-title'),
                              style: const TextStyle(
                                color: ink,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              step.text,
                              key: const ValueKey('workshop-step-text'),
                              style: const TextStyle(
                                color: secondary,
                                fontSize: 18,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final part in step.model)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF082744),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: const Color(0xFF6ACBE3),
                                      ),
                                    ),
                                    child: Text(
                                      part,
                                      style: const TextStyle(
                                        color: ink,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Wrap(
                              spacing: 12,
                              runSpacing: 10,
                              children: [
                                OutlinedButton.icon(
                                  key: const ValueKey('workshop-step-back'),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                    foregroundColor: ink,
                                  ),
                                  onPressed: _step == 0
                                      ? null
                                      : () => _changeStep(_step - 1),
                                  icon: const Icon(Icons.arrow_back_rounded),
                                  label: const Text('Zurück'),
                                ),
                                FilledButton.icon(
                                  key: const ValueKey('workshop-step-next'),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                  ),
                                  onPressed: _step + 1 >= guide.steps.length
                                      ? null
                                      : () => _changeStep(_step + 1),
                                  icon: const Icon(Icons.arrow_forward_rounded),
                                  label: const Text('Nächster Schritt'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (guide.alternativeSteps.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        ExpansionTile(
                          key: const ValueKey('workshop-alternative-path'),
                          maintainState: true,
                          minTileHeight: 56,
                          tilePadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            12,
                            0,
                            12,
                            16,
                          ),
                          textColor: ink,
                          collapsedTextColor: ink,
                          iconColor: LumoVisualTokens.cyanBright,
                          collapsedIconColor: LumoVisualTokens.cyanBright,
                          title: const Text(
                            'Ein anderer Lösungsweg',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          children: [
                            for (final alternative in guide.alternativeSteps)
                              Padding(
                                padding: const EdgeInsets.only(top: 14),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      alternative.title,
                                      style: const TextStyle(
                                        color: ink,
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      alternative.text,
                                      style: const TextStyle(
                                        color: secondary,
                                        fontSize: 17,
                                        height: 1.45,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        for (final part in alternative.model)
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 6,
                                            ),
                                            child: Text(
                                              part,
                                              style: const TextStyle(
                                                color:
                                                    LumoVisualTokens.cyanBright,
                                                fontSize: 18,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 24),
                      const Text(
                        'Jetzt probierst du es',
                        style: TextStyle(
                          color: ink,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        guide.challenge,
                        style: const TextStyle(
                          color: secondary,
                          fontSize: 18,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        key: const ValueKey('workshop-check-answer'),
                        controller: _answer,
                        maxLength: 160,
                        style: const TextStyle(color: ink, fontSize: 19),
                        decoration: const InputDecoration(
                          labelText: 'Deine Antwort',
                          labelStyle: TextStyle(color: secondary),
                          filled: true,
                          fillColor: Color(0xFF123653),
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) {
                          if (_correct != null) {
                            setState(() => _correct = null);
                          }
                        },
                        onSubmitted: (_) => _check(),
                      ),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            key: const ValueKey('workshop-check'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: _check,
                            icon: const Icon(Icons.check_rounded),
                            label: const Text('Beispiel prüfen'),
                          ),
                          OutlinedButton.icon(
                            key: const ValueKey('workshop-hint'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              foregroundColor: ink,
                            ),
                            onPressed: () => setState(() => _hintShown = true),
                            icon: const Icon(Icons.lightbulb_outline_rounded),
                            label: const Text('Ein Hinweis'),
                          ),
                          TextButton(
                            key: const ValueKey('workshop-solution'),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              foregroundColor: ink,
                            ),
                            onPressed: () =>
                                setState(() => _solutionShown = true),
                            child: const Text('Lösung ansehen'),
                          ),
                        ],
                      ),
                      if (_hintShown || _correct == false) ...[
                        const SizedBox(height: 12),
                        Text(
                          _correct == false
                              ? guide.explanationForError(_answer.text) ??
                                  guide.mistake
                              : guide.mistake,
                          key: const ValueKey('workshop-error-explanation'),
                          style: const TextStyle(
                            color: Color(0xFFFFD182),
                            fontSize: 17,
                            height: 1.45,
                          ),
                        ),
                      ],
                      if (_correct != null) ...[
                        const SizedBox(height: 12),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            _correct!
                                ? 'Das passt für dieses Beispiel.'
                                : 'Noch nicht erkannt. Vergleiche deine Antwort mit dem Hinweis.',
                            key: const ValueKey('workshop-check-feedback'),
                            style: const TextStyle(
                              color: ink,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                      if (_solutionShown || _correct == true) ...[
                        const SizedBox(height: 12),
                        Text(
                          guide.answerExplanation,
                          key: const ValueKey('workshop-answer-explanation'),
                          style: const TextStyle(
                            color: secondary,
                            fontSize: 17,
                            height: 1.45,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      const Text(
                        'Das ist eine Erklärstation. Anschauen und '
                        'Selbstprüfen verändern deinen Lernstand nicht. '
                        'In der nächsten Übung kannst du neue Aufgaben lösen.',
                        style: TextStyle(
                          color: secondary,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        key: const ValueKey('workshop-open-practice'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 56),
                        ),
                        onPressed: _openingPractice ? null : _practice,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(
                          'Weiter üben: ${Curriculum.prettifyUnit(guide.unit)}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  void _check() {
    if (_profileChanged) return;
    setState(() => _correct = widget.guide.accepts(_answer.text));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.appState.removeListener(_watchProfile);
    _narration.dispose();
    _answer.dispose();
    super.dispose();
  }
}
