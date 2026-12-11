import '../../../widgets/design/lumo_answer_crystal.dart';
// ════════════════════════════════════════════════════════════════════════
// PLUS BIS 10 — Erstes echtes interaktives Lern-Modul (Klasse 1 Mathematik)
// ════════════════════════════════════════════════════════════════════════
// Heinz Feedback: 'Alle Optionen sind nur Chats - keine aktiven Lern-Module'.
//
// Loesung: Echtes Tap-basiertes Uebungs-Modul mit:
//   - 10 Aufgaben pro Session
//   - Visualisierung mit Aepfeln (Zaehlbar)
//   - 4 Multiple-Choice Antwort-Buttons
//   - Bei richtig: Lumo lobt, Sterne, naechste Aufgabe
//   - Bei falsch: Sanftes Feedback, Erklaerung mit Bildern, nochmal
//   - Am Ende: Auswertung mit Sternen
// ════════════════════════════════════════════════════════════════════════

import '../../../widgets/fox/lumo_character.dart';
import 'dart:async';

import '../../learning/lumo_task_entrance.dart';
import '../../learning/widgets/reveal_idle_learning_target.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:clock/clock.dart';
import 'package:flutter/services.dart';

import '../../../app/app_state.dart';
import '../../../app/lumo_companion_host.dart';
import '../../../core/lumo_companion_guide.dart';
import '../../../core/lumo_voice.dart';
import '../../../core/learning_attempt_id.dart';
import '../../../core/lumo_learning_session_contract.dart';
import '../../../domain/tutoring/native_learning_activity.dart';
import '../../learning/nextgen/learning_coach_binding.dart';
import '../../learning/nextgen/module_task_scope.dart'
    show LearningAnswerCandidateCard;
import '../../lumo3d/lumo3d_launcher.dart';
import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/design/lumo_design_system.dart';
import '../../../widgets/design/lumo_quantity_art.dart';
import '../../../widgets/design/lumo_lesson_progress.dart';
import '../../../widgets/design/lumo_lesson_success.dart';
import '../../../widgets/design/lumo_learning_module_frame.dart';
import '../../../widgets/fox/lumo_companion_requests.dart';
import '../lumo_phrases.dart';
import '../learning_module_rounds.dart';
import '../../../domain/learning/practice_session_plan.dart';

class PlusBis10Screen extends StatefulWidget {
  const PlusBis10Screen({
    super.key,
    required this.appState,
    this.taskRandom,
  });

  final LumoAppState appState;

  /// Feste Zufallsquelle für Prüfungen; im Betrieb bleibt sie leer.
  final math.Random? taskRandom;

  @override
  State<PlusBis10Screen> createState() => _PlusBis10ScreenState();
}

class _PlusBis10ScreenState extends State<PlusBis10Screen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final _companionGuide = LumoCompanionGuide(now: clock.now());
  static const int _totalTasks = 30;
  static const List<Color> _gradient = [
    Color(0xFFFB923C),
    Color(0xFFEA580C),
  ];

  late final AnimationController _bounceCtrl;
  late final AnimationController _shakeCtrl;
  late final AnimationController _entryCtrl;
  late final math.Random _rng = widget.taskRandom ?? math.Random();
  late final List<(int, int)> _round;

  /// Lumo freut sich bei richtigen Antworten und tröstet bei falschen.
  final _lumo = LumoCharacterController();
  static int _nextLessonSerial = 0;
  final _lessonId = 'plus10-${++_nextLessonSerial}';
  late final int _profileGeneration;
  LumoCompanionTaskContext? _publishedContext;
  late final LearningCoachBinding _coach;
  final _candidateController = TextEditingController();
  final _candidateAnchor = GlobalKey();
  LumoLearningIdentity? _candidateIdentity;
  String? _candidateNotice;
  String? _nativeNotice;
  bool _routeVisible = true;
  bool _nativeLearningOpen = false;
  bool _nativeReturnPending = false;
  bool _focused = false;
  bool _coachSpeaking = false;
  int _coachSpeechEpoch = 0;
  int _taskSerial = 0;
  late String _missionTaskId;
  int _submittedAttempts = 0;
  int _helpLevel = 0;
  bool? _lastCorrect;
  bool _scopeExpired = false;
  bool _lessonEventRecorded = false;

  int _taskIdx = 0;
  int _correctCount = 0;
  int _wrongAttempts = 0;
  bool _showHint = false;
  bool _answered = false;
  int? _selectedAnswer;
  int? _pendingAnswer;
  LearningProfileAction? _pendingLease;
  bool _cosmosRecorded = false;
  bool _pendingHintUsed = false;
  bool _saving = false;
  bool _rewardBooked = false;
  bool _profileRecorded = false;
  String? _saveError;
  Timer? _feedbackTimer;
  VoidCallback? _afterFeedback;
  bool _foreground = true;
  bool _finishSavePending = false;
  bool _finishRewardBooked = false;

  // Aktuelle Aufgabe
  late int _a;
  late int _b;
  late List<int> _answers;

  int get _correct => _a + _b;

  @override
  void initState() {
    super.initState();
    _profileGeneration = widget.appState.profileGeneration;
    _foreground = WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _coach = LearningCoachBinding(
      isActive: () =>
          mounted &&
          !_scopeExpired &&
          !widget.appState.resetting &&
          widget.appState.profileGeneration == _profileGeneration &&
          _routeVisible &&
          (_foreground || _nativeLearningOpen),
      onHint: _requestTaskHelp,
      onExplain: _requestTaskHelp,
      onRepeat: _repeatCoach,
      onSlower: () => _repeatCoach(slower: true),
      onStop: () {
        _cancelCoach();
        unawaited(LumoVoice.instance.stop());
      },
      onCancel: _cancelCoach,
      onTryMyself: _tryMyself,
      onProposeAnswer: _proposeAnswer,
      onFocus: (id, action) {
        if (id != 'plus10-task') return;
        setState(() => _focused = true);
        _coach.present(objectId: id, point: action == LumoLearningAction.point);
      },
    );
    widget.appState.addListener(_profileChanged);
    LumoCompanionRequests.instance.helpRequested.addListener(_requestTaskHelp);
    WidgetsBinding.instance.addObserver(this);
    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _entryCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    // Alle Plusaufgaben bis 10 mit zwei Mengen. Früher war der erste
    // Summand höchstens 5: 7 + 2, 8 + 1 oder 9 + 1 kamen nie vor.
    _round = [
      for (var a = 1; a <= 9; a++)
        for (var b = 1; b <= 10 - a; b++) (a, b),
    ]..shuffle(_rng);
    _generateTask();
    _restoreRound();
    _entryCtrl.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _speakTask();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _routeVisible = ModalRoute.isCurrentOf(context) ?? true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_routeVisible) {
        _publishTaskContext();
      } else {
        _cancelCoach();
        _coach.clear();
      }
    });
  }

  @override
  void dispose() {
    _cancelCoach(rebuild: false);
    _coach.dispose();
    _candidateController.dispose();
    widget.appState.removeListener(_profileChanged);
    LumoCompanionRequests.instance.helpRequested
        .removeListener(_requestTaskHelp);
    final owned = _publishedContext;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      LumoCompanionRequests.instance.clearTask(owned);
    });
    if (!_saving) _pendingLease?.close();
    WidgetsBinding.instance.removeObserver(this);
    _feedbackTimer?.cancel();
    _bounceCtrl.dispose();
    _shakeCtrl.dispose();
    _entryCtrl.dispose();
    _lumo.dispose();
    super.dispose();
  }

  void _generateTask() {
    _cancelCoach(rebuild: false);
    _nativeNotice = null;
    _missionTaskId = newLearningAttemptId();
    _taskSerial++;
    _submittedAttempts = 0;
    _helpLevel = 0;
    _lastCorrect = null;
    // a + b mit a+b <= 10, a >= 1, b >= 1
    final problem = _round[_taskIdx];
    _a = problem.$1;
    _b = problem.$2;

    // 4 Antworten: richtige + 3 plausibel falsche.
    // Heinz-Scan 2026-05-21: bisherige Loop hatte Edge-Case wo
    // wrong == _correct (innerhalb 0..10) weder if- noch else-if-
    // Branch traf -> potenzielle Endlos-Iteration. Neu: klare
    // 2-Stufen-Strategie: zuerst nahe Plausibel-Werte, dann beliebige
    // 0..10 als Fallback.
    final answers = <int>{_correct};
    // Stufe 1: Plausibel-nahe Werte (correct +/- 1..2)
    final nearby = <int>[
      for (final d in const [-2, -1, 1, 2])
        if (_correct + d >= 0 && _correct + d <= 10) _correct + d,
    ]..shuffle(_rng);
    for (final n in nearby) {
      if (answers.length >= 4) break;
      answers.add(n);
    }
    // Stufe 2: Fallback aus 0..10 (falls correct am Rand liegt, zb
    // 0 oder 10, gibt's weniger nearby).
    int safety = 30;
    while (answers.length < 4 && safety-- > 0) {
      final cand = _rng.nextInt(11);
      if (cand != _correct) answers.add(cand);
    }
    _answers = answers.toList()..shuffle(_rng);
    _showHint = false;
    _answered = false;
    _selectedAnswer = null;
    _wrongAttempts = 0;
    _pendingAnswer = null;
    _pendingLease = null;
    _cosmosRecorded = false;
    _rewardBooked = false;
    _profileRecorded = false;
    _saveError = null;
    _publishTaskContext();
  }

  void _profileChanged() {
    if (_scopeExpired ||
        (widget.appState.profileGeneration == _profileGeneration &&
            !widget.appState.resetting)) {
      return;
    }
    _feedbackTimer?.cancel();
    _afterFeedback = null;
    _cancelCoach();
    _coach.clear();
    if (mounted) setState(() => _scopeExpired = true);
  }

  String get _localHelp => switch (_helpLevel) {
        0 || 1 => 'Schau auf die erste Gruppe mit $_a Äpfeln. '
            'Zähle die $_b Äpfel der zweiten Gruppe dazu. '
            'Zähle jeden Apfel nur einmal.',
        2 => 'Beginne bei $_a. Zähle dann $_b Schritte weiter. '
            'Tippe bei jedem Schritt auf einen Apfel der zweiten Gruppe.',
        _ => 'Wir machen es anders: Lege beide Apfelgruppen nebeneinander. '
            'Zeige zuerst auf die $_a Äpfel und dann auf die $_b Äpfel. '
            'Zähle alle Äpfel langsam von eins an.',
      };

  void _publishTaskContext({bool immediately = false}) {
    if (_scopeExpired ||
        widget.appState.profileGeneration != _profileGeneration) {
      return;
    }
    final task = LumoCompanionTaskContext(
      subject: 'Mathematik',
      unit: 'Plus bis 10',
      prompt: '$_a + $_b = ?',
      taskId: '$_lessonId-$_taskSerial',
      ownerSection: 'learn',
      activity: 'learning_module',
      profileGeneration: _profileGeneration,
      answering: !_answered && _pendingAnswer == null && !_finishSavePending,
      attempts: _submittedAttempts,
      helpLevel: _helpLevel,
      lastAnswer: _selectedAnswer?.toString(),
      lastCorrect: _lastCorrect,
      previousHelp: _showHint ? _localHelp : null,
      localHelp: _localHelp,
      stepId: _showHint ? 'help_$_helpLevel' : 'answer',
      objectIds: const ['plus10-task'],
      explanation: _showHint ? _localHelp : null,
      answerChoices: _answers.map((answer) => '$answer').toList(),
      allowedActions: {
        ...lumoDefaultLearningActions,
        LumoLearningAction.look,
        LumoLearningAction.point,
        LumoLearningAction.highlight,
        if (!_answered &&
            !_saving &&
            _pendingAnswer == null &&
            _afterFeedback == null &&
            !_finishSavePending)
          LumoLearningAction.proposeAnswer,
      },
      isExplanation: _showHint,
    );
    _publishedContext = task;
    void publish() {
      if (mounted && !_scopeExpired && identical(_publishedContext, task)) {
        _coach.publish(task);
      }
    }

    if (immediately) {
      publish();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => publish());
    }
  }

  void _event(LumoLearningEventKind kind) {
    final evidence = LumoCompanionRequests.instance
        .recordLearningEvent(kind, context: _publishedContext);
    if (evidence != null) {
      unawaited(widget.appState.recordTutorEvidence(
          subject: 'Mathematik', unit: 'Plus bis 10', evidence: evidence));
    }
  }

  void _requestTaskHelp() {
    if (!mounted ||
        _scopeExpired ||
        (!_foreground && !_nativeLearningOpen) ||
        _answered ||
        _saving ||
        _pendingAnswer != null) {
      return;
    }
    // A covered/previous lesson must not consume another lesson's request.
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    if (widget.appState.profileGeneration != _profileGeneration) return;
    _event(LumoLearningEventKind.hintRequested);
    setState(() {
      _showHint = true;
      _helpLevel = (_helpLevel + 1).clamp(1, 3);
    });
    _publishTaskContext();
    _event(LumoLearningEventKind.hintAccepted);
    _lumo.think();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _coach.ownsCurrentTask) unawaited(_speakCoach(_localHelp));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      _feedbackTimer?.cancel();
      _feedbackTimer = null;
      _cancelCoach(discardCandidate: !_nativeLearningOpen);
      if (!_nativeLearningOpen) _coach.clear();
    } else {
      if (_nativeReturnPending) {
        _nativeLearningOpen = false;
        _nativeReturnPending = false;
      }
      _publishTaskContext();
      if (_afterFeedback != null) {
        _scheduleFeedback(const Duration(milliseconds: 1300), _afterFeedback!);
      }
    }
  }

  void _scheduleFeedback(Duration duration, VoidCallback action) {
    _feedbackTimer?.cancel();
    _afterFeedback = action;
    if (!_foreground) return;
    _feedbackTimer = Timer(duration, () {
      _feedbackTimer = null;
      _afterFeedback = null;
      if (mounted) action();
    });
  }

  void _speakTask() {
    if (_scopeExpired ||
        widget.appState.profileGeneration != _profileGeneration) {
      return;
    }
    final serial = _taskSerial;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && serial == _taskSerial) {
        unawaited(_speakCoach('$_a plus $_b - wie viel ist das?'));
      }
    });
  }

  void _cancelCoach({bool rebuild = true, bool discardCandidate = true}) {
    ++_coachSpeechEpoch;
    if (_coachSpeaking) {
      _coachSpeaking = false;
      unawaited(LumoVoice.instance.stop());
      unawaited(LumoVoice.instance
          .configure(rate: widget.appState.state.settings.voiceRate));
    }
    void clear() {
      _focused = false;
      if (discardCandidate) {
        _candidateIdentity = null;
        _candidateController.clear();
        _candidateNotice = null;
      }
    }

    if (rebuild && mounted) {
      setState(clear);
    } else {
      clear();
    }
  }

  Future<void> _speakCoach(String text, {bool slower = false}) async {
    if (!_coach.ownsCurrentTask ||
        !_foreground ||
        _nativeLearningOpen ||
        !widget.appState.state.settings.voiceEnabled) {
      return;
    }
    final identity = _coach.identity!;
    final epoch = ++_coachSpeechEpoch;
    _coachSpeaking = true;
    final rate = widget.appState.state.settings.voiceRate;
    try {
      await LumoVoice.instance.configure(rate: slower ? rate * .7 : rate);
      if (epoch != _coachSpeechEpoch || !_coach.matches(identity)) return;
      await LumoVoice.instance.speakAndWait(text, style: VoiceStyle.explain);
    } finally {
      if (epoch == _coachSpeechEpoch) {
        _coachSpeaking = false;
        await LumoVoice.instance
            .configure(rate: widget.appState.state.settings.voiceRate);
      }
    }
  }

  void _repeatCoach({bool slower = false}) {
    if (!_coach.ownsCurrentTask) return;
    _event(LumoLearningEventKind.taskRepeated);
    unawaited(_speakCoach(
        _showHint ? _localHelp : '$_a plus $_b - wie viel ist das?',
        slower: slower));
  }

  void _tryMyself() {
    if (!_coach.ownsCurrentTask) return;
    _coach.interrupt('self_try');
    setState(() => _showHint = false);
    _publishTaskContext();
  }

  void _proposeAnswer(String value) {
    if (!_coach.ownsCurrentTask ||
        _answered ||
        _saving ||
        _pendingAnswer != null ||
        _afterFeedback != null ||
        _finishSavePending) {
      return;
    }
    setState(() {
      _candidateIdentity = _coach.identity;
      _candidateController.text = value;
      _candidateNotice = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final anchor = _candidateAnchor.currentContext;
      if (mounted &&
          _foreground &&
          !_nativeLearningOpen &&
          _candidateIdentity != null &&
          anchor != null) {
        unawaited(revealIdleLearningTarget(anchor, duration: Duration.zero));
      }
    });
  }

  VoidCallback? _boundCandidateConfirmation() {
    final captured = _candidateIdentity;
    if (captured == null) return null;
    return () {
      if (_candidateIdentity?.matches(captured) != true) return;
      _confirmCandidate();
    };
  }

  void _confirmCandidate() {
    final identity = _candidateIdentity;
    if (identity == null ||
        !_coach.matches(identity) ||
        !_foreground ||
        _nativeLearningOpen ||
        _saving ||
        _pendingAnswer != null) {
      return;
    }
    final answer = int.tryParse(_candidateController.text.trim());
    if (answer == null || !_answers.contains(answer)) {
      setState(() => _candidateNotice =
          'Das passt noch nicht zu einer Antwort. Ändere die Zahl oder tippe auf eine Antwortkarte.');
      return;
    }
    _cancelCoach();
    _handleAnswer(answer);
  }

  Future<void> _openNativeLearning() async {
    if (!_coach.ownsCurrentTask ||
        _nativeLearningOpen ||
        _answered ||
        _saving ||
        _pendingAnswer != null ||
        _afterFeedback != null) {
      return;
    }
    final serial = _taskSerial;
    // A free-form module context cannot authorize an unrelated 3D task card.
    // Give the existing, interactive apple explanation instead.
    if (_publishedContext == null ||
        NativeLearningActivity.fromCompanionContext(_publishedContext!) ==
            null) {
      _requestTaskHelp();
      return;
    }
    _cancelCoach();
    setState(() {
      _nativeLearningOpen = true;
      _nativeReturnPending = false;
      _nativeNotice = null;
      _showHint = true;
      _helpLevel = math.max(1, _helpLevel);
    });
    _publishTaskContext(immediately: true);
    final task = _publishedContext;
    final activity =
        task == null ? null : NativeLearningActivity.fromCompanionContext(task);
    try {
      if (activity == null) return;
      await launchLumo3D(context,
          scene: 'learning',
          appState: widget.appState,
          subject: 'Mathematik',
          learning: activity);
    } catch (_) {
      if (mounted && serial == _taskSerial) {
        setState(
            () => _nativeNotice = 'Die 3D-Ansicht ist gerade nicht verfügbar. '
                'Du kannst mit den Äpfeln hier weiterarbeiten.');
      }
    } finally {
      if (mounted && serial == _taskSerial) {
        setState(() {
          _nativeReturnPending = !_foreground;
          _nativeLearningOpen = !_foreground;
        });
        _publishTaskContext(immediately: true);
      }
    }
  }

  Widget _buildCoachPanel() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_candidateIdentity != null) ...[
            const SizedBox(height: 12),
            LearningAnswerCandidateCard(
                key: _candidateAnchor,
                keyPrefix: 'plus10',
                controller: _candidateController,
                notice: _candidateNotice,
                onConfirm: _boundCandidateConfirmation(),
                onDiscard: _cancelCoach),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
              key: const ValueKey('plus10-open-3d'),
              onPressed: _nativeLearningOpen ||
                      _answered ||
                      _saving ||
                      _pendingAnswer != null
                  ? null
                  : () => unawaited(_openNativeLearning()),
              style: FilledButton.styleFrom(minimumSize: const Size(48, 52)),
              icon: const Icon(Icons.view_in_ar_rounded),
              label: const Text('Lumo erklärt mit Äpfeln')),
          if (_nativeNotice != null)
            Text(_nativeNotice!,
                style: const TextStyle(color: LumoVisualTokens.white)),
          Wrap(alignment: WrapAlignment.center, spacing: 4, children: [
            for (final entry in const [
              ('Noch einmal', LumoLearningAction.repeat),
              ('Langsamer', LumoLearningAction.slower),
              ('Stopp', LumoLearningAction.stop),
            ])
              TextButton(
                  key: ValueKey('plus10-${entry.$2.name}'),
                  style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: LumoVisualTokens.white),
                  onPressed: () => _coach.request(entry.$2),
                  child: Text(entry.$1)),
            if (_showHint)
              TextButton(
                  key: const ValueKey('plus10-self-try'),
                  style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: LumoVisualTokens.white),
                  onPressed: _tryMyself,
                  child: const Text('Selbst versuchen')),
          ]),
        ],
      );

  void _handleAnswer(int answer) {
    if (_scopeExpired ||
        _answered ||
        _pendingAnswer != null ||
        _afterFeedback != null) {
      return;
    }
    if (widget.appState.profileGeneration != _profileGeneration) return;
    if (widget.appState.resetting) return;
    _pendingLease = widget.appState.beginLearningAction();
    _cosmosRecorded = false;
    HapticFeedback.lightImpact();
    setState(() {
      _selectedAnswer = answer;
      _pendingAnswer = answer;
      _submittedAttempts++;
      // Solved alone means: first try and no help. A right answer after a
      // wrong one is recorded as solved together.
      _pendingHintUsed = _showHint || _helpLevel > 0 || _wrongAttempts > 0;
      _saving = true;
      _answered = answer == _correct;
      if (!_answered) _wrongAttempts++;
    });
    _publishTaskContext();
    if (_submittedAttempts > 1) _event(LumoLearningEventKind.taskRepeated);
    _event(LumoLearningEventKind.answerSubmitted);
    unawaited(_saveAnswer());
  }

  Future<void> _saveAnswer() async {
    final answer = _pendingAnswer;
    if (answer == null) return;
    final correct = answer == _correct;
    final hintUsed = _pendingHintUsed;
    try {
      final owner = await _pendingLease!.resolve();
      if (!widget.appState.canUseLearningLease(owner)) {
        _cancelPendingAnswer();
        return;
      }
      if (correct) {
        if (!_rewardBooked) {
          _rewardBooked = true;
          widget.appState.addRewards(stars: 1, xp: 5);
        }
        await widget.appState.flushRewards();
      }
      if (!widget.appState.canUseLearningLease(owner)) {
        _cancelPendingAnswer();
        return;
      }
      await widget.appState.prepareLearningLease(owner);
      if (!widget.appState.canUseLearningLease(owner)) {
        _cancelPendingAnswer();
        return;
      }
      if (!_profileRecorded) {
        // recordAnswer mutates its in-memory counters before saving. A retry
        // must flush that same state, rather than recording a second answer.
        _profileRecorded = true;
        await widget.appState.recordLearningAnswer(
          subject: 'Mathematik',
          unit: 'Plus bis 10',
          correct: correct,
          hintUsed: hintUsed,
          requireSaved: true,
          taskId: _missionTaskId,
          lease: owner,
          prompt: '$_a + $_b = ?',
          given: '$answer',
          expected: '$_correct',
        );
      } else {
        await widget.appState.flushLearningProgress(lease: owner);
      }
      if (correct) {
        await owner.cosmos.load();
        if (!widget.appState.canUseLearningLease(owner)) {
          _cancelPendingAnswer();
          return;
        }
        if (!_cosmosRecorded) {
          _cosmosRecorded = true;
          await widget.appState.grantCosmosReward(
            subjectId: 'm1_plus10',
            isMath: true,
            isPerfect: false,
            lease: owner,
            requireSaved: true,
          );
        } else {
          await widget.appState.flushCosmos(lease: owner);
        }
      }
      if (!widget.appState.isCurrentLearningLease(owner)) {
        _cancelPendingAnswer();
        return;
      }
      _pendingLease?.close();
      if (!mounted) return;
      setState(() {
        _pendingAnswer = null;
        _saving = false;
        _saveError = null;
      });
      if (correct) {
        _handleCorrect();
      } else {
        _handleWrong(answer);
      }
      _lastCorrect = correct;
      _publishTaskContext();
      _event(correct
          ? LumoLearningEventKind.answerCorrect
          : LumoLearningEventKind.answerIncorrect);
    } catch (_) {
      if (_pendingLease?.invalidated ?? true) {
        _cancelPendingAnswer();
        return;
      }
      if (!mounted) {
        _pendingLease?.close();
        return;
      }
      setState(() {
        _saving = false;
        _saveError = 'Deine Antwort wartet noch aufs Speichern. '
            'Wir versuchen es gemeinsam erneut.';
      });
    }
  }

  void _cancelPendingAnswer() {
    _pendingLease?.close();
    if (!mounted) return;
    setState(() {
      _pendingAnswer = null;
      _pendingLease = null;
      _saving = false;
      _saveError = null;
      _answered = true;
    });
  }

  void _retrySave() {
    if (_saving || (_pendingAnswer == null && !_finishSavePending)) return;
    setState(() => _saving = true);
    unawaited(_finishSavePending ? _saveFinish() : _saveAnswer());
  }

  void _continueAfterCorrect() {
    if (!_answered || _pendingAnswer != null || _saving) return;
    _feedbackTimer?.cancel();
    _feedbackTimer = null;
    _afterFeedback = null;
    _nextTask();
  }

  void _handleCorrect() {
    setState(() {
      _answered = true;
      // Nur beim ersten Versuch richtig geloeste Aufgaben zaehlen. Vorher
      // stand am Ende immer "30 von 30", weil jede Aufgabe erst mit der
      // richtigen Antwort endet.
      if (_wrongAttempts == 0) _correctCount++;
    });
    _bounceCtrl.forward(from: 0);
    _lumo.cheer();
    HapticFeedback.mediumImpact();
    try {
      LumoVoice.instance.speak(LumoPhrases.correct());
    } catch (_) {}

    _scheduleFeedback(const Duration(milliseconds: 1300), _nextTask);
  }

  void _handleWrong(int answer) {
    _shakeCtrl.forward(from: 0);
    _lumo.comfort();
    HapticFeedback.heavyImpact();
    try {
      LumoVoice.instance.speak(LumoPhrases.wrongGentle());
    } catch (_) {}

    // The existing frame offers help after repeated errors. The child accepts
    // it or taps Tipp; do not reveal an explanation before that choice.
    _scheduleFeedback(
        const Duration(milliseconds: 600),
        () => setState(() {
              _selectedAnswer = null;
              _profileRecorded = false;
            }));
  }

  late final LearningModuleRounds _rounds = LearningModuleRounds.forUnit(
      appState: widget.appState,
      subject: 'Mathematik',
      unit: 'Plus bis 10',
      totalTasks: _totalTasks);

  /// Continues at the round where the child stopped last time.
  Future<void> _restoreRound() async {
    final position = await _rounds.restore();
    if (position == null ||
        !mounted ||
        _taskIdx != 0 ||
        _answered ||
        _submittedAttempts > 0) {
      return;
    }
    setState(() {
      _taskIdx = position.completedTasks;
      _correctCount = position.correct;
      _generateTask();
    });
    _speakTask();
  }

  Future<void> _nextTask() async {
    if (_taskIdx + 1 >= _totalTasks) {
      _rounds.finished();
      _showFinish();
      return;
    }
    // After every tenth task: a real place to stop, with the place saved.
    if (!await _rounds.continueAfter(context,
        completedTasks: _taskIdx + 1, correct: _correctCount)) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    if (!mounted) return;
    setState(() {
      _taskIdx++;
      _generateTask();
    });
    _entryCtrl.reset();
    _entryCtrl.forward();
    _speakTask();
  }

  void _showFinish() {
    setState(() {
      _finishSavePending = true;
      _saving = true;
    });
    unawaited(_saveFinish());
  }

  Future<void> _saveFinish() async {
    final percent = _correctCount / _totalTasks;
    final stars = (percent * 5).round().clamp(1, 5);
    // FIX: vorher stars*2 - das war Star-Inflation: 30 richtige Antworten
    // gaben 30 Sterne wahrend des Spiels + 10 Bonus = 40 Sterne. Die
    // anderen Module geben am Ende nur `stars` (1-5). Jetzt konsistent.
    try {
      if (!_finishRewardBooked) {
        _finishRewardBooked = true;
        widget.appState.addRewards(stars: stars, xp: _correctCount * 10);
      }
      await widget.appState.flushRewards();
      if (!mounted) return;
      setState(() {
        _finishSavePending = false;
        _saving = false;
        _saveError = null;
      });
      _publishTaskContext();
      if (!_lessonEventRecorded) {
        _lessonEventRecorded = true;
        _event(LumoLearningEventKind.lessonCompleted);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError = 'Deine Belohnung wartet noch aufs Speichern.';
        });
      }
      return;
    }

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFFFEF3C7),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          percent >= 0.8 ? '🎉 ${LumoPhrases.celebrate()}' : '👍 Geschafft!',
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontFamily: 'Nunito', fontWeight: FontWeight.w900),
        ),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Du hast $_correctCount von $_totalTasks Aufgaben richtig!',
              style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 16,
                  fontWeight: FontWeight.w700),
              textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              5,
              (i) => Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(Icons.star_rounded,
                    size: 42,
                    color: i < stars
                        ? const Color(0xFFFCD34D)
                        : const Color(0xFFD1D5DB)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
              percent >= 0.8
                  ? 'Du bist ein Plus-Profi! 🦊'
                  : 'Gut! Probier nochmal für mehr Sterne!',
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 14,
                  color: _gradient[0],
                  fontWeight: FontWeight.w700),
              textAlign: TextAlign.center),
        ]),
        actions: [
          Row(children: [
            Expanded(
              child: TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop();
                },
                child: const Text('Fertig',
                    style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF6B7280))),
              ),
            ),
            Expanded(
              child: TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  setState(() {
                    _taskIdx = 0;
                    _round.shuffle(_rng);
                    _correctCount = 0;
                    _finishRewardBooked = false;
                    _lessonEventRecorded = false;
                    _generateTask();
                  });
                  _entryCtrl.reset();
                  _entryCtrl.forward();
                  _speakTask();
                },
                child: Text('Nochmal',
                    style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w900,
                        color: _gradient[0])),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  bool get _canLeave => _pendingAnswer == null && !_finishSavePending;

  bool get _reduceMotion {
    final settings = widget.appState.state.settings;
    return settings.reduceAnimations ||
        settings.calmMode ||
        MediaQuery.disableAnimationsOf(context);
  }

  /// Untere Leiste wie in Bild 02: Sie führt aus der Übung in einen anderen
  /// Bereich, aber nie mitten aus einer Antwort, die noch gespeichert wird.
  void _leaveTo(LumoSection section) {
    if (!_canLeave) return;
    Navigator.of(context).pop();
    if (section != LumoSection.learn) widget.appState.setSection(section);
  }

  @override
  Widget build(BuildContext context) {
    if (_scopeExpired) {
      return Scaffold(
        backgroundColor: LumoVisualTokens.night,
        body: SafeArea(
            child: Center(
                child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Das Kinderprofil wurde gewechselt.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 22)),
            const SizedBox(height: 16),
            const Text('Öffne die Aufgabe für das neue Profil erneut.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 17)),
            const SizedBox(height: 20),
            FilledButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('Zurück zum Lernen')),
          ]),
        ))),
      );
    }
    return Listener(
      onPointerDown: (_) => LumoCompanionRequests.instance.noteActivity(),
      onPointerMove: (_) => LumoCompanionRequests.instance.noteActivity(),
      onPointerSignal: (_) => LumoCompanionRequests.instance.noteActivity(),
      child: PopScope<void>(
          canPop: _canLeave,
          child: LayoutBuilder(builder: (context, layout) {
            if (layout.maxWidth >= 760 ||
                LumoLessonStyle.shortLandscape(context)) {
              return LumoLearningModuleFrame(
                appState: widget.appState,
                title: 'Mathe-Abenteuer',
                moduleTitle: 'Plus bis 10',
                companionGuide: _companionGuide,
                guidance: 'Zähle beide Gruppen zusammen.',
                mistakeGuidance: 'Zähle jeden Apfel einmal.',
                icon: Icons.calculate_rounded,
                taskIndex: _taskIdx,
                totalTasks: _totalTasks,
                correctAnswers: _correctCount,
                correctCaption: 'beim ersten Versuch',
                hasMistake: _answered && _selectedAnswer != _correct,
                characterController: _lumo,
                canLeave: () => _canLeave,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LumoLessonTaskLayout(
                        spacing: 8,
                        task: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildTaskCard(),
                            const SizedBox(height: 8),
                            _buildLearningHelp(),
                            if (_saving || _saveError != null)
                              _buildSaveStatus(),
                          ],
                        ),
                        answers: _buildAnswerButtons(wide: true),
                      ),
                      _buildCoachPanel()
                    ]),
              );
            }
            return Scaffold(
              backgroundColor: LumoVisualTokens.night,
              body: LumoSceneBackground(
                scene: LumoScene.library,
                showPlaceholderLabel: false,
                dimmed: true,
                child: SafeArea(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                        child: LumoTopBar(appState: widget.appState),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            children: [
                              _buildHero(),
                              AnimatedBuilder(
                                animation:
                                    Listenable.merge([_entryCtrl, _shakeCtrl]),
                                builder: (_, child) {
                                  final shake = !_reduceMotion &&
                                          _shakeCtrl.value < 1.0
                                      ? math.sin(
                                              _shakeCtrl.value * math.pi * 4) *
                                          8
                                      : 0.0;
                                  return Transform.translate(
                                    offset: Offset(shake, 0),
                                    child: Opacity(
                                        opacity: _reduceMotion
                                            ? 1
                                            : _entryCtrl.value,
                                        child: child),
                                  );
                                },
                                child: _buildAdventureCard(),
                              ),
                            ],
                          ),
                        ),
                      ),
                      LumoBottomNavigation(
                        active: LumoSection.learn,
                        onSelect: _leaveTo,
                      ),
                    ],
                  ),
                ),
              ),
            );
          })),
    );
  }

  /// Lumo zeigt auf das Buch, links seine Sprechblase, rechts der Spruch.
  Widget _buildHero() {
    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final height = (width * .3).clamp(108.0, 180.0);
      final foxSize = height * 1.3;
      final Widget fox = LumoCharacter(
        pose: LumoDesignFoxPose.bookPoint,
        size: foxSize,
        reduceMotion: _reduceMotion,
        controller: _lumo,
        // Antippen: Lumo wackelt kitzlig.
        onTap: () {},
      );
      if (MediaQuery.textScalerOf(context).scale(1) > 1.25 || width < 330) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
          child: Row(children: [
            SizedBox(width: 100, height: 116, child: fox),
            const SizedBox(width: 10),
            const Expanded(
                child: LumoGlassCard(
              padding: EdgeInsets.all(12),
              child: Text('Gemeinsam rechnen wir das!',
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: LumoVisualTokens.white)),
            )),
          ]),
        );
      }
      return SizedBox(
        height: height,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned(
            left: (width - foxSize) / 2,
            bottom: -foxSize * .1,
            child: RepaintBoundary(child: fox),
          ),
          Positioned(
            left: 12,
            top: height * .04,
            width: width * .3,
            child: Transform.rotate(
              angle: -.05,
              child: const LumoHeroBubble(
                text: 'Super! Gemeinsam rechnen wir das!',
                handwritten: true,
              ),
            ),
          ),
          Positioned(
            right: -4,
            top: height * .18,
            width: width * .25,
            child: Transform.rotate(
              angle: -.08,
              child: const LumoHeroBubble(
                text: 'Kleine Schritte\nGroße Zukunft!',
                handwritten: true,
              ),
            ),
          ),
        ]),
      );
    });
  }

  Widget _buildAdventureCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: LumoGlassCard(
        surfaceOpacity: LumoLessonStyle.glassOpacity,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        radius: 26,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildCardHeader(),
            const SizedBox(height: 8),
            _buildProgressRow(),
            const SizedBox(height: 8),
            LumoCompanionHost(
              guide: _companionGuide,
              appState: widget.appState,
              section: 'learn',
              taskUnit: 'Plus bis 10',
              offerOnly: true,
              onSection: (section) => widget.appState.setSection(section),
            ),
            _buildTaskCard(),
            const SizedBox(height: 8),
            _buildLearningHelp(),
            if (_saving || _saveError != null) _buildSaveStatus(),
            const SizedBox(height: 8),
            _buildAnswerButtons(),
            _buildCoachPanel(),
          ],
        ),
      ),
    );
  }

  Widget _buildCardHeader() {
    return Row(children: [
      Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            colors: [Color(0xFF3FA9F5), Color(0xFF1E5FD0)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: Colors.white.withOpacity(.5)),
          boxShadow: [
            BoxShadow(
                color: LumoVisualTokens.cyan.withOpacity(.4), blurRadius: 10),
          ],
        ),
        child:
            const Icon(Icons.calculate_rounded, color: Colors.white, size: 28),
      ),
      const SizedBox(width: 10),
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Mathe-Abenteuer',
              style: TextStyle(
                fontFamily: 'Nunito',
                color: LumoVisualTokens.white,
                fontSize: 20,
                height: 1.1,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              'Entdecke Zahlen, löse Aufgaben, werde ein Mathe-Profi!',
              style: TextStyle(
                fontFamily: 'Nunito',
                color: LumoVisualTokens.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ]);
  }

  /// „Aufgabe N / M“ mit zehn Leuchtsegmenten und der echten XP pro Aufgabe.
  Widget _buildProgressRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xD9051836),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LumoVisualTokens.cyan.withValues(alpha: .35)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text(
                  'Runde ${SessionRounds.roundOf(_taskIdx + 1, _totalTasks)} '
                  'von ${SessionRounds.count(_totalTasks)}',
                  key: const ValueKey('plus10-round-label'),
                  style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w900,
                      color: LumoVisualTokens.gold,
                      fontSize: 13)),
              Text('Aufgabe ${_taskIdx + 1} / $_totalTasks',
                  style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w800,
                      color: LumoVisualTokens.white,
                      fontSize: 13)),
              // Hops once for an answer in this task, not for a restored round.
              LumoCountPop(
                key: ValueKey(('plus10-count-pop', _taskIdx)),
                value: _correctCount,
                child: Text('$_correctCount beim ersten Versuch',
                    style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w800,
                        color: LumoVisualTokens.gold,
                        fontSize: 12)),
              ),
              // A correct answer actually awards five XP in _saveAnswer().
              // Keep this earned-reward indicator visible alongside the
              // premium progress bar, including in narrow/Fold layouts.
              const Tooltip(
                message: 'Fünf Erfahrungspunkte pro richtiger Antwort',
                child: Text('+5 XP',
                    style: TextStyle(
                        fontFamily: 'Nunito',
                        fontWeight: FontWeight.w900,
                        color: LumoVisualTokens.gold,
                        fontSize: 12)),
              ),
            ]),
        const SizedBox(height: 9),
        LumoLessonProgress(
            value: _taskIdx / _totalTasks,
            totalTasks: _totalTasks,
            reduceMotion: _reduceMotion),
      ]),
    );
  }

  Widget _buildTaskCard() => LumoTaskEntrance(
        instanceId: 'plus10-$_taskIdx',
        reduceMotion: _reduceMotion,
        child: _buildEquationCard(),
      );

  Widget _buildEquationCard() {
    const decoStar = Icon(Icons.star_border_rounded,
        color: LumoVisualTokens.cyanBright, size: 18);
    return Semantics(
        key: const ValueKey('plus10-task'),
        identifier: 'plus10-task',
        container: true,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
          decoration: BoxDecoration(
            color: const Color(0xFF0A3A78).withOpacity(.55),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: _focused
                    ? LumoVisualTokens.gold
                    : LumoVisualTokens.cyan.withOpacity(.6)),
            boxShadow: [
              BoxShadow(
                  color: LumoVisualTokens.cyan.withOpacity(.18),
                  blurRadius: 14),
            ],
          ),
          child: Stack(children: [
            const Positioned(left: 0, top: 4, child: decoStar),
            const Positioned(right: 0, top: 4, child: decoStar),
            Column(crossAxisAlignment: CrossAxisAlignment.center, children: [
              const SizedBox(width: double.infinity),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$_a + $_b = ?',
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 42,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                    color: LumoVisualTokens.white,
                    letterSpacing: 2,
                    shadows: [
                      Shadow(color: LumoVisualTokens.cyan, blurRadius: 14),
                    ],
                  ),
                ),
              ),
              const Text(
                'Wähle die richtige Antwort aus.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  color: LumoVisualTokens.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ]),
          ]),
        ));
  }

  Widget _buildLearningHelp() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHelpCard(),
          if (_showHint && _helpLevel > 0) ...[
            const SizedBox(height: 8),
            LumoLessonSurface(
              child: Text(_localHelp,
                  key: const ValueKey('plus10-actual-companion-hint'),
                  style: const TextStyle(
                      color: LumoVisualTokens.white,
                      fontFamily: 'Nunito',
                      fontSize: 16,
                      height: 1.4,
                      fontWeight: FontWeight.w700)),
            ),
          ],
        ],
      );

  /// Hilfe-Karte aus Bild 02: zwei Apfel-Mengen, „= ?“ und Lumo mit
  /// Zeigestab. Erst nach angenommener Hilfe oder „Tipp“ erklärt Lumo.
  Widget _buildHelpCard() {
    if (MediaQuery.sizeOf(context).width < 600 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.35) {
      // The original phone reference remains the visual basis, but a second
      // tiny fox/bubble must not compete with the actual readable explanation.
      // Intrinsic height preserves every object even with larger type.
      return LumoLessonSurface(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(children: [
              Icon(Icons.lightbulb_rounded,
                  color: LumoVisualTokens.gold, size: 24),
              SizedBox(width: 8),
              Expanded(
                child: Text('Zähle mit Lumo',
                    style: TextStyle(
                        fontFamily: 'Nunito',
                        color: LumoVisualTokens.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900)),
              ),
            ]),
            const SizedBox(height: 8),
            const Text('Zwei Gruppen. Wie viele Äpfel sind es zusammen?',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    color: LumoVisualTokens.white,
                    fontSize: 16,
                    height: 1.35,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _fittedAppleBox(_a, size: 26, maxRows: 2)),
              _operator('+'),
              Expanded(child: _fittedAppleBox(_b, size: 26, maxRows: 2)),
              _operator('='),
              _questionBox(),
            ]),
          ],
        ),
      );
    }
    if (LumoLessonStyle.shortLandscape(context) &&
        MediaQuery.textScalerOf(context).scale(1) <= 1.35) {
      return LumoLessonSurface(
        padding: const EdgeInsets.all(8),
        child: Column(children: [
          const Text('Zähle beide Gruppen zusammen.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'Nunito',
                  color: LumoVisualTokens.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _appleBox(_a)),
            _operator('+'),
            Expanded(child: _appleBox(_b)),
          ]),
          if (_showHint)
            Text('$_a und noch $_b. Zähle weiter.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: LumoVisualTokens.white)),
        ]),
      );
    }
    final bubble = _showHint
        ? 'Zähle alle Äpfel zusammen: $_a und $_b.'
        : 'Erst $_a … und noch $_b … Wie viele sind es insgesamt?';
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6);
    return LayoutBuilder(builder: (context, available) {
      // Exact quantities are never truncated. Reserve the real space needed
      // when a larger amount wraps inside either of the two apple groups.
      final groupWidth =
          math.max(18.0, (available.maxWidth * .64 - 40 - 56 * scale) / 2 - 8);
      // Höchstens drei Reihen je Gruppe: Bei 8 oder 9 Äpfeln werden die Äpfel
      // etwas kleiner, statt das Feld höher zu machen – sonst rutschen auf
      // schmalen Handys die Antworten unter die Navigation.
      final largest = math.max(_a, _b);
      final wantedColumns = (largest + 2) ~/ 3;
      final appleSize = ((groupWidth + 1) / wantedColumns - 1)
          .floorToDouble()
          .clamp(12.0, 18.0);
      final columns = math.max(1, ((groupWidth + 1) / (appleSize + 1)).floor());
      final rows = (largest + columns - 1) ~/ columns;
      final quantityHeight = math.max(46.0, rows * (appleSize + 1) - 1 + 8);
      final helpHeight = math.max(116, quantityHeight + 62) * scale;
      return Container(
        height: helpHeight,
        decoration: BoxDecoration(
          color: LumoVisualTokens.glassRow.withOpacity(.55),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: LumoVisualTokens.cyan.withOpacity(.4)),
        ),
        child: LayoutBuilder(builder: (context, c) {
          final side = c.maxWidth * .36;
          return Stack(clipBehavior: Clip.hardEdge, children: [
            Positioned(
              left: 10,
              top: 8,
              bottom: 10,
              right: side,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    const Icon(Icons.lightbulb_rounded,
                        color: LumoVisualTokens.gold,
                        size: 22,
                        shadows: [
                          Shadow(color: Color(0xAAFFC94A), blurRadius: 10)
                        ]),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _showHint ? LumoPhrases.hint() : 'Hilfe',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              color: LumoVisualTokens.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const Text(
                            'Zähle die Äpfel mit Lumo!',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              color: LumoVisualTokens.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ]),
                  const Spacer(),
                  Row(children: [
                    Expanded(child: _appleBox(_a, size: appleSize)),
                    _operator('+'),
                    Expanded(child: _appleBox(_b, size: appleSize)),
                    _operator('='),
                    _questionBox(),
                  ]),
                ],
              ),
            ),
            Positioned(
              right: 6,
              top: 6,
              width: side - 8,
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF0B3C78).withOpacity(.88),
                  borderRadius: BorderRadius.circular(12),
                  border:
                      Border.all(color: LumoVisualTokens.cyan.withOpacity(.7)),
                ),
                child: Text(
                  bubble,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    color: LumoVisualTokens.white,
                    fontSize: 10,
                    height: 1.2,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 0,
              bottom: -6,
              child: LumoFoxPose(
                pose: LumoDesignFoxPose.teacherStick,
                size: (c.maxHeight * .62).clamp(60.0, 110.0),
              ),
            ),
          ]);
        }),
      );
    });
  }

  /// Äpfel in höchstens [maxRows] Reihen: Reicht die Breite bei 8 oder 9
  /// Äpfeln nicht, werden sie etwas kleiner. Das Feld wird nie höher, damit
  /// auf schmalen Handys keine Antwort unter die Navigation rutscht.
  Widget _fittedAppleBox(int count,
      {required double size, required int maxRows}) {
    return LayoutBuilder(builder: (context, box) {
      final columns = (count + maxRows - 1) ~/ maxRows;
      // 4 dp Innenabstand und 1 dp Rahmen je Seite, 1 dp Abstand je Apfel.
      final fit = ((box.maxWidth - 10 + 1) / columns - 1).floorToDouble();
      return _appleBox(count, size: math.min(size, math.max(12.0, fit)));
    });
  }

  Widget _appleBox(int count, {double size = 18}) {
    return Container(
      constraints: const BoxConstraints(minHeight: 46),
      padding: const EdgeInsets.all(4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFF0A3A78).withOpacity(.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: LumoVisualTokens.cyan.withOpacity(.55)),
      ),
      child: Semantics(
        label: '$count Äpfel',
        excludeSemantics: true,
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 1,
          runSpacing: 1,
          children: [
            for (var i = 0; i < count; i++) LumoQuantityArt.apple(size: size),
          ],
        ),
      ),
    );
  }

  Widget _operator(String symbol) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Text(
          symbol,
          style: const TextStyle(
            fontFamily: 'Nunito',
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: LumoVisualTokens.white,
          ),
        ),
      );

  Widget _questionBox() => Container(
        width: 30,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: LumoVisualTokens.white.withOpacity(.85), width: 1.4),
        ),
        child: const Text(
          '?',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: LumoVisualTokens.white,
          ),
        ),
      );

  Widget _buildSaveStatus() {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(children: [
        Text(
          _saveError ?? 'Wir speichern deine Antwort…',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Nunito',
            color: LumoVisualTokens.white,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (_saveError != null)
          FilledButton(
            onPressed: _saving ? null : _retrySave,
            child: const Text('Erneut versuchen'),
          ),
      ]),
    );
  }

  Widget _buildAnswerButtons({bool wide = false}) {
    final canContinue = _answered && _pendingAnswer == null && !_saving;
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.35;
    final landscape = LumoLessonStyle.shortLandscape(context);
    return LayoutBuilder(builder: (context, constraints) {
      final stackActions = largeText ||
          landscape ||
          constraints.maxWidth < 400 ||
          (_showHint && constraints.maxWidth < 560);
      return Column(children: [
        LumoLessonAnswerGrid(
          crossAxisCount: largeText || landscape ? 2 : 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: wide ? 2.2 : 1.5,
          minimumHeight: wide && !landscape ? 72 : 56,
          children: _answers.map((ans) {
            final isSelected = _selectedAnswer == ans;
            final isCorrect = _answered && ans == _correct;
            final isWrong = isSelected && ans != _correct;

            return AnimatedScale(
              scale:
                  isCorrect && !_reduceMotion ? 1 + _bounceCtrl.value * .1 : 1,
              duration: _reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              child: LumoAnswerCrystal(
                label: '$ans',
                semanticLabel: 'Antwort $ans',
                onPressed:
                    _saving || _answered ? null : () => _handleAnswer(ans),
                state: isCorrect
                    ? LumoCrystalState.correct
                    : isWrong
                        ? LumoCrystalState.retry
                        : LumoCrystalState.neutral,
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Flex(
          direction: stackActions ? Axis.vertical : Axis.horizontal,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: stackActions
              ? CrossAxisAlignment.stretch
              : CrossAxisAlignment.center,
          children: [
            _pillButton(
              label: _showHint ? 'Anderer Tipp' : 'Tipp',
              onPressed: _answered || _saving ? null : _requestTaskHelp,
              leading: const Icon(Icons.lightbulb_rounded,
                  color: LumoVisualTokens.gold, size: 24),
              colors: const [Color(0xFF123F7C), Color(0xFF0B2A5A)],
              border: LumoVisualTokens.cyan.withOpacity(.6),
            ),
            if (stackActions) const SizedBox(height: 8) else const Spacer(),
            _pillButton(
              label: 'Weiter',
              onPressed: canContinue ? _continueAfterCorrect : null,
              colors: const [Color(0xFF4FE3C1), Color(0xFF16A889)],
              border: const Color(0xFFB4FFEE),
              wide: true,
            ),
          ],
        ),
      ]);
    });
  }

  /// Glas-Pillen „Tipp“ und „Weiter“ wie in Bild 02; gesperrt wirken sie
  /// gedämpft.
  Widget _pillButton({
    required String label,
    required VoidCallback? onPressed,
    required List<Color> colors,
    required Color border,
    Widget? leading,
    bool wide = false,
  }) {
    final enabled = onPressed != null;
    return Opacity(
      opacity: enabled ? 1 : .55,
      child: Semantics(
        button: true,
        enabled: enabled,
        child: Material(
          // An opaque base prevents the night scenery from washing out the
          // white hint-button label under the existing glass composition.
          color: colors.last,
          borderRadius: BorderRadius.circular(99),
          child: InkWell(
            borderRadius: BorderRadius.circular(99),
            onTap: onPressed,
            child: Ink(
              height: 48 *
                  MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.6),
              padding: EdgeInsets.symmetric(horizontal: wide ? 28 : 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: colors,
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: border, width: 1.4),
                boxShadow: enabled
                    ? [
                        BoxShadow(
                            color: border.withOpacity(.45), blurRadius: 14)
                      ]
                    : null,
              ),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (leading != null) ...[leading, const SizedBox(width: 8)],
                    Text(
                      label,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: wide ? 20 : 17,
                        fontWeight: FontWeight.w900,
                        color: wide ? const Color(0xFF053B33) : Colors.white,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(Icons.chevron_right_rounded,
                        color: wide ? const Color(0xFF053B33) : Colors.white),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}
