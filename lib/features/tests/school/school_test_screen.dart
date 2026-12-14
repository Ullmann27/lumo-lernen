import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_state.dart';
import '../../../core/iq/exam_session_owner.dart';
import '../../../core/learning_attempt_id.dart';
import '../../../core/lumo_voice.dart';
import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/design/lumo_design_system.dart';
import '../../../widgets/design/lumo_motion.dart';
import '../../report/learning_route_launcher.dart';
import '../iq/exam_companion_scope.dart';
import '../iq/iq_style.dart';
import '../iq/iq_widgets.dart';
import 'school_test_builder.dart';
import 'school_test_catalog.dart';
import 'school_test_result.dart';
import 'school_test_views.dart';

enum _Phase { intro, question, saving, result, review }

/// Ein Schultest wie in der Volksschule: feste Aufgabenzahl, gemischte
/// Themen, ohne Hilfe und ohne „richtig/falsch“ zwischendurch.
///
/// Das Kind bekommt am Ende eine schriftliche Rückmeldung ohne Note. Die
/// Orientierungsnote steht nur im Elternbereich. Der Test vergibt keine
/// Sterne und keine XP und ändert den Lernfortschritt nicht: Die Auswertung
/// wird getrennt gespeichert ([SchoolTestRepository]).
class SchoolTestScreen extends StatefulWidget {
  const SchoolTestScreen({
    super.key,
    required this.appState,
    required this.test,
    this.repository = const SchoolTestRepository(),
    this.paper,
    this.now = DateTime.now,
  });

  final LumoAppState appState;
  final SchoolTestDefinition test;
  final SchoolTestRepository repository;

  /// Fertig zusammengestellter Test (Standard: neu aus dem Aufgabenbestand).
  final SchoolTestPaper? paper;

  /// Uhr – nur für Tests austauschbar.
  final DateTime Function() now;

  @override
  State<SchoolTestScreen> createState() => _SchoolTestScreenState();
}

class _SchoolTestScreenState extends State<SchoolTestScreen> {
  late final ExamSessionOwner _owner;
  final String _sessionId = newLearningAttemptId();
  late final SchoolTestPaper _paper =
      widget.paper ?? const SchoolTestBuilder().build(widget.test);
  final List<SchoolItemResult> _answers = [];
  _Phase _phase = _Phase.intro;
  DateTime? _startedAt;
  SchoolTestResult? _result;
  bool _saveFailed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _owner = ExamSessionOwner(widget.appState)..addListener(_profileChanged);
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

  int get _index => _answers.length;

  void _start() {
    if (_owner.retired || _phase != _Phase.intro) return;
    _startedAt = widget.now();
    setState(() => _phase = _Phase.question);
  }

  void _onAnswer(int index, String answer, int durationMs) {
    if (_owner.retired || _phase != _Phase.question || index != _index) return;
    final item = _paper.items[index];
    if (!item.task.choices.contains(answer)) return;
    _answers.add(SchoolItemResult(
      areaId: item.area.id,
      areaTitle: item.area.title,
      subject: item.task.subject,
      unit: item.task.unit,
      prompt: item.task.prompt,
      given: answer,
      expected: item.task.answer,
      correct: answer == item.task.answer,
    ));
    if (_answers.length >= _paper.items.length) {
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
      final result = _result ??= SchoolTestResult.evaluate(
        id: 'schultest-${finishedAt.microsecondsSinceEpoch}',
        studentId: studentId,
        test: _paper.definition,
        finishedAt: finishedAt,
        durationMs:
            finishedAt.difference(_startedAt ?? finishedAt).inMilliseconds,
        items: List.unmodifiable(_answers),
      );
      await widget.repository.save(result);
      _saveFailed = false;
    } catch (_) {
      _saveFailed = true;
    } finally {
      _saving = false;
      if (mounted && !_owner.retired) {
        setState(() =>
            _phase = _result == null ? _Phase.saving : _Phase.result);
      }
    }
  }

  void _practice(String subject, String unit) {
    unawaited(LumoVoice.instance.stop());
    if (!LearningRouteLauncher.start(context, widget.appState,
        subject: subject, unit: unit)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Dieses Thema findest du im Bereich Lernen.')));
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

  // ----------------------------------------------------------- Zurück

  bool get _canPopDirectly =>
      _owner.retired || _phase == _Phase.intro || _phase == _Phase.result;

  Future<void> _handleBack() async {
    switch (_phase) {
      case _Phase.intro:
      case _Phase.result:
        unawaited(LumoVoice.instance.stop());
        Navigator.of(context).pop();
      case _Phase.review:
        setState(() => _phase = _Phase.result);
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

  // ------------------------------------------------------------ Seiten

  Widget _page(bool reduce) {
    switch (_phase) {
      case _Phase.intro:
        return SchoolTestIntroView(
          test: _paper.definition,
          onStart: _start,
          onBack: _handleBack,
          reduceMotion: reduce,
        );
      case _Phase.question:
        final index = _index;
        return SchoolQuestionView(
          key: ValueKey('school-question-$index'),
          paper: _paper,
          index: index,
          onSubmit: (answer, durationMs) => _onAnswer(index, answer, durationMs),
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
                    Text('Lumo schaut sich deinen Test an …',
                        style: iqText(17, weight: FontWeight.w900)),
                  ])
                : Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                        'Deine Antworten bleiben erhalten. Das Kinderprofil '
                        'konnte noch nicht geladen werden.',
                        style: iqText(18)),
                    const SizedBox(height: 16),
                    IqPrimaryButton(
                        key: const ValueKey('school-test-retry'),
                        label: 'Erneut versuchen',
                        onPressed: () => unawaited(_finish())),
                  ]),
          ),
        );
      case _Phase.result:
        final result = _result!;
        final voice = widget.appState.state.settings.voiceEnabled;
        return SchoolChildResultView(
          result: result,
          reduceMotion: reduce,
          saveFailed: _saveFailed,
          onRetrySave: _saveFailed ? () => unawaited(_finish()) : null,
          onPractice: _practice,
          onReadAloud: voice ? _readAloud : null,
          onReview: () {
            unawaited(LumoVoice.instance.stop());
            setState(() => _phase = _Phase.review);
          },
          onDone: _handleBack,
        );
      case _Phase.review:
        return SchoolReviewView(
          result: _result!,
          onBack: () => setState(() => _phase = _Phase.result),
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
        key: ValueKey('${_phase.name}-${_phase == _Phase.question ? _index : 0}'),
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
    } else if (_phase == _Phase.question) {
      final item = _paper.items[_index];
      // Beim Lesetest liest Lumo den Text nicht vor: Lesen ist die Aufgabe.
      final reading = item.area.subject == 'Lesen';
      content = ExamCompanionScope(
        appState: widget.appState,
        generation: _owner.generation,
        taskId: '$_sessionId-$_index',
        subject: _paper.definition.subject.label,
        unit: item.area.title,
        prompt: reading
            ? 'Lies den Text leise und genau.'
            : item.task.prompt.replaceAll('\n', ' '),
        instruction: 'Wähle eine Antwort und tippe auf Weiter. Vorher kannst '
            'du die Auswahl ändern. Im Test gibt Lumo keine Hinweise zur Lösung.',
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
        body: LumoSceneBackground(
          scene: LumoScene.tests,
          dimmed: true,
          child: SafeArea(child: content),
        ),
      ),
    );
  }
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
                    Text(
                      'Test wirklich beenden?',
                      textAlign: TextAlign.center,
                      style: iqText(23, weight: FontWeight.w900, height: 1.2),
                    ),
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
                      key: const ValueKey('school-exit-stay'),
                      label: 'Weitermachen',
                      icon: Icons.play_arrow_rounded,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                    const SizedBox(height: 10),
                    IqPrimaryButton(
                      key: const ValueKey('school-exit-confirm'),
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
