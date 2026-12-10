import 'dart:async';

import 'widgets/reveal_idle_learning_target.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../../app/app_state.dart';
import '../../app/lumo_companion_host.dart';
import '../../app/app_theme.dart';
import '../../app/app_design.dart';
import '../../widgets/fox/lumo_companion_requests.dart';
import '../../widgets/fox/lumo_free_companion.dart';
import '../../core/ai_task_cache.dart';
import '../../core/ai_tutor_service.dart';
import '../../core/test_result_repository.dart';
import '../../core/lumo_ai_proxy_client.dart';
import '../../core/lumo_ai_learning_access.dart';
import '../../core/lumo_ai_learning_policy_bridge.dart';
import '../../core/lumo_tutor_contracts.dart';
import '../../core/lumo_learning_session_contract.dart';
import '../../core/lumo_tutor_engine.dart';
import '../../core/tutor_coordination_engine.dart';
import '../../core/math/lumo_rechentricks.dart';
import '../../core/school_exercise_generator.dart';
import '../../core/task_quality_guard.dart';
import '../../core/writing_target_parser.dart';
import '../../core/task_hint_service.dart';
import '../../core/explain/lumo_explain_model.dart';
import '../../core/recent_task_repository.dart';
import '../../core/session_variety_guard.dart';
import '../../core/session_round_resume.dart';
import '../../domain/learning/practice_session_plan.dart';
import '../../core/lumo_voice.dart';
import 'lumo_task_narration.dart';
import '../../core/lumo_voice_clips.dart';
import '../../core/lumo_feature_permissions.dart';
import '../../core/lumo_learning_dialogue_intent.dart';
import '../../core/lumo_speech_listener.dart';
import '../../domain/learning/adaptive_learning_engine.dart';
import '../../domain/learning/error_detective.dart';
import '../../domain/learning/learning_streak.dart';
import '../../domain/school/competency.dart';
import '../../domain/school/attempt.dart';
import '../../domain/tutoring/fach_nachhilfe.dart';
import '../../domain/tutoring/hilfe_folge.dart';
import '../../domain/tutoring/lumo_nachhilfe.dart';
import '../../domain/tutoring/nachhilfe_lernstand.dart';
import '../../domain/tutoring/verstaendnis.dart';
import '../../domain/tutoring/native_learning_activity.dart';
import '../tutoring/fach_nachhilfe_screen.dart';
import '../tutoring/lumo_nachhilfe_screen.dart';
import '../tutoring/arithmetic_task_aid.dart';
import '../tutoring/guided_product_array.dart';
import '../lumo3d/lumo3d_launcher.dart';
import '../holo_lab/lumo_shape_lesson.dart';
import '../holo_lab/lumo_shape_lesson_screen.dart';
import 'lab/learning_lab_hub.dart';
import 'widgets/learning_help_choices.dart';
import '../../domain/learning/lumo_learning_domain.dart';
import '../../domain/learning/lumo_learning_feedback_engine.dart';
import '../../domain/learning/reward_engine.dart';
import '../shared/widgets/lumo_premium_effects.dart' hide LumoGlassCard;
import 'adapters/legacy_lumo_task_adapter.dart';
import 'renderers/adaptive_task_renderer.dart';
import 'renderers/shape_trace_task_renderer.dart';
import 'renderers/writing_task_renderer.dart';
import 'widgets/rechentricks_mentor_card.dart';
import 'widgets/lumo_learning_ride.dart';
import 'widgets/lumo_round_surprise.dart';
import 'widgets/lumo_learning_tree_card.dart';
import 'widgets/lumo_tutor_hint_card.dart';
import 'widgets/lumo_mistake_help_card.dart';
import 'widgets/lumo_tutor_offer_card.dart';
import 'widgets/lumo_tutoring_hour.dart';
import '../tutoring/guided_lesson_screen.dart';
import '../../domain/tutoring/guided_lesson_catalog.dart';
import 'widgets/lumo_place_value_workshop.dart';
import 'widgets/lumo_arithmetic_workshop.dart';
import 'widgets/lumo_learning_scene_card.dart';
import 'widgets/interactive_task_workspace.dart';
import 'widgets/task_tutor_board.dart';
import 'widgets/halving_board_material.dart';
import 'widgets/principle_material.dart';
import 'nextgen/learning_coach_binding.dart';
import '../../domain/learning_intelligence/lesson_scene_engine.dart';
import '../../domain/learning_intelligence/lumo_intelligence_engine.dart';
import '../../domain/learning_intelligence/learning_scene_contract.dart';
import '../lumo_welt/lumo_welt_screen.dart';
import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/design/lumo_design_system.dart';
import '../../widgets/fox/lumo_baby_lesson_avatar.dart';
import '../../widgets/fox/lumo_character.dart';
import '../../widgets/fox/stage/lumo_actor_stage.dart';

/// The shell companion delegates to the visible Core owner. This only routes a
/// UI action; task identity and permitted actions still belong to the bus.
class LearningConversationEntry {
  Object? _owner;
  Future<void> Function(ValueChanged<LumoSection>)? _open;
  LumoCompanionMenuPresenter? _presentMenu;

  void _bind(
      Object owner,
      Future<void> Function(ValueChanged<LumoSection>) open,
      LumoCompanionMenuPresenter presentMenu) {
    _owner = owner;
    _open = open;
    _presentMenu = presentMenu;
  }

  void _release(Object owner) {
    if (!identical(owner, _owner)) return;
    _owner = null;
    _open = null;
    _presentMenu = null;
  }

  Future<void> open(ValueChanged<LumoSection> onSection) async {
    final open = _open;
    if (open != null) await open(onSection);
  }

  Future<LumoCompanionAction?> presentMenu(WidgetBuilder builder) async {
    final presentMenu = _presentMenu;
    return presentMenu == null ? null : await presentMenu(builder);
  }
}

class LearningContent extends StatefulWidget {
  const LearningContent({
    super.key,
    required this.appState,
    this.aiProxy = const LumoAiProxyClient(),
    this.voice,
    this.conversationEntry,
    this.taskSeed,
    this.speechListener,
  });
  final LumoAppState appState;
  final LumoAiProxyClient aiProxy;
  final LumoVoice? voice;

  /// Nur für Prüfungen: ein Ersatz für die Spracherkennung auf dem Gerät.
  final LumoSpeechListener? speechListener;
  final LearningConversationEntry? conversationEntry;

  /// Fester Startwert der Aufgabenauswahl für Prüfungen; im Betrieb leer.
  final int? taskSeed;

  @override
  State<LearningContent> createState() => _LearningContentState();
}

class _LearningContentState extends State<LearningContent>
    with WidgetsBindingObserver {
  late final _factory = ExerciseFactory(seed: widget.taskSeed);
  final _adapter = const LegacyLumoTaskAdapter();
  final _resultHandler = const SkillStateUpdater();
  final _rewardEngine = const RewardEngine();
  var _feedbackEngine = LumoLearningFeedbackEngine();
  final _taskHints = const TaskHintService();
  LumoCompanionTaskContext? _publishedTaskContext;
  late final LearningCoachBinding _coach;
  final _answerCandidate = TextEditingController();
  final _candidateCardKey = GlobalKey();
  LumoLearningIdentity? _candidateIdentity;
  String? _candidateNotice;
  TaskWorkspaceInteraction? _workspace;
  // A passive help-level refresh updates the snapshot, not the child's action.
  TaskWorkspaceInteraction? _workspaceMethod;
  final GlobalKey _boardPosition = GlobalKey();
  bool _boardOpen = false;
  String? _windowTask;
  TutorQuestion? _boardQuestion;
  ({String taskId, String message})? _boardSpeechNotice;
  bool get _inBoardWindow => _boardOpen && _windowTask == _taskInstance.taskInstanceId;

  bool _startLesson = false;

  /// The stage is unmounted while the board window is open. A request that is
  /// still pending would be replayed on return and pull the page away from the
  /// child's scroll position, so Lumo goes home before and after the window.
  void _openBoardWindow({bool lesson = false}) {
    _startLesson = lesson;
    _stage.goHome();
    _windowTask = _taskInstance.taskInstanceId;
    _boardQuestion = null;
    _coach.request(LumoLearningAction.hint);
  }

  Future<void> _chooseBoardQuestion(TutorQuestion choice) async {
    if (!_inBoardWindow) return;
    final taskId = _taskInstance.taskInstanceId;
    final stopped = _cancelCoachMedia(rebuild: false, discardCandidate: false);
    final revision = _speechSerial;
    setState(() {
      _boardQuestion = choice;
      _boardAlternate = null;
    });
    await stopped;
    if (mounted && _inBoardWindow && _taskInstance.taskInstanceId == taskId &&
        _boardQuestion == choice && revision == _speechSerial &&
        widget.appState.state.settings.voiceEnabled) {
      await _speakTutorHint(_boardFrame.instruction);
    }
  }

  void _bringBoardIntoView() {
    if (_inBoardWindow) return;
    final taskId = _taskInstance.taskInstanceId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final anchor = _boardPosition.currentContext;
      if (!mounted || !_boardOpen || taskId != _taskInstance.taskInstanceId || anchor == null || !_routeVisible) return;
      final quiet = widget.appState.state.settings.reduceAnimations || widget.appState.state.settings.calmMode ||
          MediaQuery.disableAnimationsOf(anchor);
      revealIdleLearningTarget(anchor, alignment: .08,
          duration: quiet ? Duration.zero : const Duration(milliseconds: 220), curve: Curves.easeOutCubic);
    });
  }
  String? _boardAlternate;

  final GlobalKey _placeValuePosition = GlobalKey();

  /// Zahl einer Zehner-und-Einer-Aufgabe, zu der es Lumos Zehner-Werkstatt
  /// gibt: Stangen antippen, zählen und selbst bündeln.
  int? get _placeValueNumber => _task.subject == 'Mathematik'
      ? LumoPlaceValueWorkshop.numberForPrompt(_task.prompt)
      : null;

  bool get _placeValueWorkshopOpen =>
      _allowHelp &&
      !_answered &&
      _requestedHelpLevel >= 3 &&
      _placeValueNumber != null;

  final GlobalKey _arithmeticWorkshopPosition = GlobalKey();
  String? _arithmeticWorkshopTaskId;

  /// Plus- und Minusaufgaben bis 100, die Lumos Rechenwerkstatt legen kann.
  /// Zehner-und-Einer-Aufgaben behalten ihre eigene Zehner-Werkstatt.
  ArithmeticWorkshopProblem? get _arithmeticProblem =>
      _task.subject == 'Mathematik' && _placeValueNumber == null
          ? ArithmeticWorkshopProblem.parse(_task.prompt,
              correctAnswer: _taskInstance.correctAnswer)
          : null;

  bool get _arithmeticWorkshopOpen =>
      _allowHelp &&
      !_answered &&
      _arithmeticWorkshopTaskId == _taskInstance.taskInstanceId &&
      _arithmeticProblem != null;

  /// Öffnet die Rechenwerkstatt bei der Aufgabe. Für die Wertung zählt sie
  /// wie die Zehner-Werkstatt als Hilfe der dritten Stufe; Sterne und
  /// Lernstand werden von der Werkstatt selbst nicht verändert.
  void _openArithmeticWorkshop() {
    if (!mounted ||
        _activeSessionScope != _sessionScope ||
        !_allowHelp ||
        _answered ||
        _sessionFinished ||
        _arithmeticProblem == null) {
      return;
    }
    if (_boardOpen) _closeBoard();
    _autoReadTimer?.cancel();
    final opened = _requestedHelpLevel < 3;
    setState(() {
      _arithmeticWorkshopTaskId = _taskInstance.taskInstanceId;
      _showHelp = true;
      _requestedHelpLevel = 3;
    });
    if (opened) {
      LumoCompanionRequests.instance
          .recordInteraction(LumoInteractionKind.helpRequested);
      _publishTaskContext();
      LumoCompanionRequests.instance.recordLearningEvent(
          LumoLearningEventKind.hintRequested,
          context: _publishedTaskContext);
      LumoCompanionRequests.instance.recordLearningEvent(
          LumoLearningEventKind.hintAccepted,
          context: _publishedTaskContext);
    }
    final taskId = _taskInstance.taskInstanceId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final anchor = _arithmeticWorkshopPosition.currentContext;
      if (!mounted ||
          taskId != _taskInstance.taskInstanceId ||
          anchor == null ||
          !_routeVisible) {
        return;
      }
      final quiet = widget.appState.state.settings.reduceAnimations ||
          widget.appState.state.settings.calmMode ||
          MediaQuery.disableAnimationsOf(anchor);
      revealIdleLearningTarget(anchor,
          alignment: .04,
          duration: quiet ? Duration.zero : const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic);
    });
  }

  /// Öffnet die Zehner-Werkstatt direkt bei der Aufgabe. Früher lag sie
  /// hinter drei Hinweisen und dem Tafelfenster; für die Wertung bleibt es
  /// derselbe Weg: Das Kind hat Hilfe der dritten Stufe genutzt.
  void _openPlaceValueWorkshop() {
    final number = _placeValueNumber;
    if (!mounted ||
        _activeSessionScope != _sessionScope ||
        !_allowHelp ||
        _answered ||
        _sessionFinished ||
        number == null) {
      return;
    }
    if (_boardOpen) _closeBoard();
    _autoReadTimer?.cancel();
    if (_placeValueLesson == null) {
      final target = const LumoIntelligenceEngine()
          .transferNumber(number, widget.appState.learningProfile.sceneMemory);
      if (target != null) {
        _placeValueLesson = PlaceValueLessonSession(
            sourceNumber: number,
            targetNumber: target,
            sourceProblemId: _publishedTaskContext!.tutorScope.problemId,
            sourceTaskId: _taskInstance.taskInstanceId,
            generation: widget.appState.profileGeneration);
      }
    }
    _placeValueLesson?.markTransferHelp();
    final opened = _requestedHelpLevel < 3;
    setState(() {
      _showHelp = true;
      _requestedHelpLevel = 3;
      _sceneRequestSerial++;
    });
    if (opened) {
      LumoCompanionRequests.instance
          .recordInteraction(LumoInteractionKind.helpRequested);
      _publishTaskContext();
      LumoCompanionRequests.instance.recordLearningEvent(
          LumoLearningEventKind.hintRequested,
          context: _publishedTaskContext);
      LumoCompanionRequests.instance.recordLearningEvent(
          LumoLearningEventKind.hintAccepted,
          context: _publishedTaskContext);
    }
    final taskId = _taskInstance.taskInstanceId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final anchor = _placeValuePosition.currentContext;
      if (!mounted ||
          taskId != _taskInstance.taskInstanceId ||
          anchor == null ||
          !_routeVisible) {
        return;
      }
      final quiet = widget.appState.state.settings.reduceAnimations ||
          widget.appState.state.settings.calmMode ||
          MediaQuery.disableAnimationsOf(anchor);
      revealIdleLearningTarget(anchor,
          alignment: .04,
          duration: quiet ? Duration.zero : const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic);
    });
  }
  bool get _boardIsHint => _boardOpen && _allowHelp && !_answered && _showHelp &&
      _tutorHint != null && _tutorHint == _boardFrame.instruction;
  String? _ownedVoiceText;
  TaskTutorFrame get _boardFrame {
    final frame = TaskTutorFrame.forTask(_taskInstance, _workspace, _requestedHelpLevel, _tutorHint ?? '', question: _inBoardWindow ? _boardQuestion : null, explanation: _taskExplanation);
    final alternate = _boardAlternate;
    return alternate == null || frame.halfTotal != null ? frame : TaskTutorFrame(alternate,frame.items,frame.focus,
        objectId:frame.objectId, syllableExample: frame.syllableExample, explanation: frame.explanation);
  }
  bool _ownsBoardVoice(String text) => _foreground && _routeVisible && !_nativeLearningOpen &&
    _voiceRequest != null && _voice.playbackRequestRevision == _voiceRequest &&
    _ownedVoiceText == text;
  /// Closes only the board. The help it started (tip, Rechentrick, picture
  /// help, markings in the task) stays, so the child can work with it;
  /// "Ich probiere es selbst" is the way to put the help away.
  void _closeBoard() {
    _stopLearningExplanation(discardCandidate: false);
    _stage.goHome();
    setState(() {
      _windowTask = null;
      _boardQuestion = null;
      _boardOpen = false;
      _boardSpeechNotice = null;
      _boardAlternate = null;
    });
    _publishTaskContext();
  }
  String? _activeObjectId;
  bool _showHelp = true;
  bool _slow = false;
  bool _foreground = true;
  int _foregroundRevision = 0;
  bool _routeVisible = true;
  Object? _conversationToken;
  ModalRoute<dynamic>? _conversationRoute;
  String? _conversationTaskId;
  String? _conversationScope;
  late final LumoVoice _voice = widget.voice ?? LumoVoice.instance;
  int? _voiceRequest;
  int _speechSerial = 0;
  String? _activeSessionScope;
  final Map<String, SkillState> _skillStates = <String, SkillState>{};
  final List<String> _recentTaskKeys = <String>[];
  final List<String> _recentUnits = <String>[];
  final Set<String> _sessionTaskKeys = <String>{};
  Set<String> _lastTaskMarkers = <String>{};

  // Nachhilfelehrer: KI-generierte Aufgaben aus Cache, basierend auf Schwaechen
  static const AiTutorService _tutor = AiTutorService();
  static const AiTaskCache _aiCache = AiTaskCache();
  static const TaskQualityGuard _taskQualityGuard = TaskQualityGuard();
  static const RecentTaskRepository _recentRepo = RecentTaskRepository();
  static const LumoTutorEngine _localTutorEngine = LumoTutorEngine();
  TutorCoordinationEngine get _tutorCoordinator =>
      LumoCompanionRequests.instance.tutor;
  // Visuelle Hilfe als 4. Eskalations-Stufe (nach 5+ Fehlversuchen).
  // Nutzt nur den lokalen Pfad (kein Cloud-Aufruf, keine Credit-Kosten),
  // weil das fuer Heinz' Toechter im taeglichen Lernen ausreicht.
  // Vermeidet sichtbare Wiederholungen ueber den exakten Aufgaben-Key
  // hinaus: gleiche Antwort, gleiches Prompt-Muster, gleiche Schluesselwoerter.
  // So sehen Heinz' Toechter nicht 5x in Folge "1+2", "2+1", "1+3" usw.
  final SessionVarietyGuard _varietyGuard = SessionVarietyGuard();
  final List<LumoAiTaskDraft> _aiDraftQueue = <LumoAiTaskDraft>[];
  String? _aiQueueScope;

  String get _currentAiScope =>
      '${widget.appState.profileGeneration}|$_childId|${widget.appState.state.grade}|${_aiSubjectName(widget.appState.state.subject)}';

  String get _sessionScope {
    final state = widget.appState.state;
    return '${widget.appState.profileGeneration}|$_childId|$_taskGrade|${state.subject}|${state.unit}|${state.sessionKind.name}';
  }

  bool get _taskRouteActive => _conversationToken == null
      ? _routeVisible && (ModalRoute.of(context)?.isCurrent ?? true)
      : _conversationRoute?.isCurrent == true &&
          _conversationScope == _sessionScope &&
          _conversationTaskId == _taskInstance.taskInstanceId;

  static const int _recentTaskMemory = RecentTaskRepository.maxTaskKeys;
  static const int _recentUnitMemory = 10;

  late LumoTask _task;
  /// Lumos Erklärung zur aktuellen Aufgabe für Tafel und Holo-Bild.
  LumoTaskExplanation? _taskExplanation;
  late TaskInstance _taskInstance;
  DateTime _taskStartedAt = DateTime.now();
  bool _answered = false;
  bool _nativeLearningOpen = false;
  bool _nativeReturnPending = false;
  Timer? _autoAdvanceTimer;
  Timer? _autoReadTimer;
  bool? _lastCorrect;
  RewardDelta? _lastRewardDelta;
  LumoFeedbackTurn? _lastFeedback;
  int _questionNum = 1;

  /// Lumo neben dem Fortschritt jubelt oder tröstet nach jeder Antwort.
  final _lumo = LumoCharacterController();

  /// Lumo moves as if speaking only while speech is actually audible, and
  /// keeps the rhythm going for as long as it lasts.
  Timer? _talkBeat;
  bool get _speakingHere =>
      _foreground &&
      _routeVisible &&
      !_nativeLearningOpen &&
      _voice.mediaAudible;
  void _audibilityChanged() {
    final audible = mounted && _speakingHere;
    if (!audible) {
      _talkBeat?.cancel();
      _talkBeat = null;
      return;
    }
    if (_talkBeat != null) return;
    _lumo.talk();
    _talkBeat = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      if (mounted && _speakingHere) {
        _lumo.talk();
      } else {
        _talkBeat?.cancel();
        _talkBeat = null;
      }
    });
  }

  /// Lumo als ganze Figur über der Aufgabe: läuft hin, zeigt, spricht.
  final _stage = LumoStageController();

  /// „Frag Lumo“: nur mit Mikrofon-Freigabe der Eltern, nur nach Antippen.
  LumoSpeechListener? _speech;
  bool _listening = false;
  String? _listenNotice;

  /// Nachhilfestunde: Aufwärmen → Erklären → Gemeinsam → Allein → Rückblick.
  bool _tutoringExplained = false;
  bool get _tutoringHour =>
      widget.appState.state.sessionKind == LumoSessionKind.tutoring &&
      _allowHelp;
  LumoTutoringPhase get _tutoringPhase =>
      LumoTutoringHourPlan.phaseFor(_questionNum,
          explained: _tutoringExplained, finished: _sessionFinished);
  bool _sessionFinished = false;
  // Test: Fragen, die beim ersten Versuch richtig waren (Tests-Bildschirm).
  int _testFirstTryCorrect = 0;
  bool _questionHadWrong = false;
  int _attemptCount = 0;
  int _totalTaskAttempts = 0;
  String? _lastGivenAnswer;
  String? _tutorHint;
  PlaceValueLessonSession? _placeValueLesson;
  int _sceneRequestSerial = 0;
  ExplanationMethod _sceneMethod = ExplanationMethod.verbal;
  SceneCompletion? _pendingSceneCompletion;
  ExplanationMethod _pendingSceneMethod = ExplanationMethod.verbal;
  String? _sceneCompletionError;

  Future<void> _saveSceneCompletion() async {
    final proof = _pendingSceneCompletion;
    if (proof == null) return;
    final generation = widget.appState.profileGeneration;
    final subject = _task.subject, unit = _task.unit;
    try {
      final saved = await widget.appState.saveLearningSceneCompletion(
          subject: subject,
          unit: unit,
          proof: proof,
          method: _pendingSceneMethod);
      if (!mounted || generation != widget.appState.profileGeneration) return;
      if (saved && identical(_pendingSceneCompletion, proof)) {
        setState(() {
          _pendingSceneCompletion = null;
          _sceneCompletionError = null;
        });
      }
    } catch (_) {
      if (mounted && generation == widget.appState.profileGeneration) {
        setState(() => _sceneCompletionError =
            'Dein Lernschritt wartet noch aufs Speichern.');
      }
    }
  }

  int _requestedHelpLevel = 0;
  // 2026-06-05 Iter 21: Rechentricks-Mentor-Erklärung.
  // Wird bei attempt 2 fuer Math-Aufgaben angezeigt - Mildenberger-Stil.
  RechentricksExplanation? _rechentricks;

  // Konfetti-Trigger: jedes Hochzaehlen loest einen neuen Burst aus.
  // Wird bei richtigen Antworten erhoeht.
  int _confettiTrigger = 0;

  // Turbo-Serie: Aufgaben hintereinander gleich beim ersten Versuch richtig.
  // Nur Freude: keine Sterne, keine Änderung am Lernstand.
  final _streak = LearningStreak();
  int? _streakBurst;
  Timer? _streakBurstTimer;
  // Welche Überraschung die Rundenpause zeigt: jede Stunde beginnt woanders.
  final int _surpriseOffset =
      math.Random().nextInt(LumoRoundSurprise.all.length);

  // Phase 2 - Lumo Fehlerdetektiv: zaehlt Fehlerarten in dieser Session.
  // Wird in den ErrorBreakdownRepository persistiert und vom DNA-Engine
  // in Phase 1 gelesen.
  final Map<String, int> _errorBreakdown = <String, int>{};

  // KI-Hilfe vom Cloud-Tutor (optional, nur wenn aiProxyEnabled).
  // Heinz' Wunsch: pro Bereich zugeschnittener KI-Helfer mit echtem Kontext.
  String? _aiHelpReply;
  bool _aiHelpLoading = false;

  // ── Ehrlich üben ────────────────────────────────────────────────────
  // Wrong answers on the current task. "Allein gelöst" means: right on the
  // first try and without any help.
  int _wrongCount = 0;

  /// Feedback after the first wrong answer: the recognised cause, or a
  /// neutral sentence that points back to the task.
  String? _mistakeMessage;
  bool _mistakeRecognised = false;
  bool _mistakeHintShown = false;

  /// The solution path shown after the second wrong answer. While it is
  /// visible the task is solved together.
  List<String> _workedSteps = const <String>[];
  bool _guidedNudge = false;
  bool get _guided => _workedSteps.isNotEmpty;

  /// Mistakes of this session that come back as a similar task.
  final TwinTaskQueue<LumoTask> _twins = TwinTaskQueue<LumoTask>();
  bool _isTwin = false;

  /// Lumo erkennt Verständnis: Die Ausgangsaufgabe, nach deren Hilfe diese
  /// ähnliche Aufgabe kommt. Nur die erste Antwort darauf wird als
  /// Vergleichsaufgabe nach Hilfe gespeichert.
  LumoTask? _twinSource;

  /// Erklärweisen dieser Aufgabe für „Hilf mir“ / „Anders erklären“.
  List<HilfeVariante>? _hilfeFolge;
  final List<String> _gezeigteMethoden = <String>[];
  String? _letzteMethode;
  String? _hilfeTitel;

  /// Antworten seit der zuletzt gezeigten Erklärweise.
  int _antwortenSeitMethode = 0;

  /// Erklärweisen je Kompetenz, nach denen eine Antwort trotz Hilfe falsch
  /// war: Bei der nächsten ähnlichen Aufgabe beginnt Lumo mit einer anderen.
  final Map<String, Set<String>> _methodenOhneErfolg = <String, Set<String>>{};
  bool _twinScheduled = false;
  int _sessionExtension = 0;
  int _sessionAlone = 0;
  int _sessionTogether = 0;
  int _sessionTwinWins = 0;
  int _sessionDone = 0;
  bool? _lastSolvedAlone;

  /// Between two rounds of a long session: a real place to stop.
  bool _roundBreak = false;
  int _resumedAtRound = 0;
  final _feedbackKey = GlobalKey();

  /// Tasks planned for this kind of session, before returning mistakes.
  int get _plannedQuestions {
    final st = widget.appState.state;
    switch (st.sessionKind) {
      case LumoSessionKind.quickPractice:
        return quickPracticeLength(st.grade);
      case LumoSessionKind.exerciseSet:
        return 20;
      case LumoSessionKind.test:
        return kLumoTestQuestions;
      case LumoSessionKind.schoolwork:
        return 30;
      case LumoSessionKind.tutoring:
        return 8;
    }
  }

  /// Planned tasks plus at most two for mistakes that still come back.
  int get _totalQuestions => _plannedQuestions + _sessionExtension;

  /// One saved round position per child, session kind, grade and topic.
  String get _roundScope {
    final st = widget.appState.state;
    return 'lesson|${st.sessionKind.name}|${st.grade}|${st.subject}|${st.unit}';
  }

  bool get _allowHelp =>
      widget.appState.state.sessionKind != LumoSessionKind.schoolwork &&
      widget.appState.state.sessionKind != LumoSessionKind.test;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground = WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _coach = LearningCoachBinding(
      isActive: () =>
          mounted &&
          (_foreground || _nativeLearningOpen) &&
          _taskRouteActive &&
          _activeSessionScope == _sessionScope &&
          !widget.appState.resetting,
      onHint: _requestTaskHelp,
      onExplain: _requestTaskHelp,
      onRepeat: _repeatCurrentStep,
      onSlower: () => _repeatCurrentStep(slower: true),
      onStop: _stopLearningExplanation,
      onCancel: _cancelCoachMedia,
      onTryMyself: _tryMyself,
      onProposeAnswer: _proposeAnswer,
      onFocus: (id, action) {
        if (!mounted) return;
        setState(() => _activeObjectId = id);
        _coach.present(objectId: id, point: action == LumoLearningAction.point);
      },
    );
    widget.conversationEntry
        ?._bind(this, _openConversation, _presentCompanionMenu);
    LumoCompanionRequests.instance.helpRequested.addListener(_requestTaskHelp);
    LumoActorLibrary.shared.addListener(_actorsChanged);
    _voice.mediaAudibility.addListener(_audibilityChanged);
    _loadNextTask(resetCounter: false);
    unawaited(_restoreRound());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final settings = widget.appState.state.settings;
      if (!settings.voiceEnabled || !settings.autoReadEnabled) return;
      // Always audible with the bundled warm German recording, even when
      // the optional license for synthesizing arbitrary text is not granted.
      unawaited(_playOwnedVoice(
        'Hallo! Schön, dass du da bist. Ich bin Lumo. '
        'Komm, wir entdecken zusammen etwas Neues!',
        style: VoiceStyle.greeting,
      ));
    });
    // Persistente Wiederholungsvermeidung nachladen, ohne den ersten Frame zu blockieren.
    _hydrateRecent();
    // Nachhilfelehrer-Hook (fire and forget):
    //   1. KI-Aufgaben aus Cache laden (kostenlos, lokal)
    //   2. Wenn Cache niedrig und KI freigegeben: vom Server nachfuellen
    _hydrateAiQueueAndMaybeRefill();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _routeVisible = ModalRoute.isCurrentOf(context) ?? true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshConversationScope();
    });
  }

  void _refreshConversationScope() {
    if (!mounted) return;
    if (_taskRouteActive) {
      _publishTaskContext(immediately: true);
    } else {
      _cancelCoachMedia();
      _coach.clear();
    }
  }

  Object? _beginConversationLease() {
    if (!mounted ||
        !_foreground ||
        !_taskRouteActive ||
        _conversationToken != null ||
        !_coach.ownsCurrentTask) {
      return null;
    }
    final token = Object();
    _conversationToken = token;
    _conversationTaskId = _taskInstance.taskInstanceId;
    _conversationScope = _sessionScope;
    return token;
  }

  void _conversationRouteChanged(Object token, ModalRoute<dynamic>? route) {
    if (!mounted || !identical(_conversationToken, token)) return;
    _conversationRoute = route;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(_conversationToken, token)) {
          _refreshConversationScope();
        }
      });
    } else {
      _refreshConversationScope();
    }
  }

  Future<void> _endConversationLease(Object token) async {
    if (!identical(_conversationToken, token)) return;
    _conversationToken = null;
    _conversationRoute = null;
    _conversationTaskId = null;
    _conversationScope = null;
    final refreshed = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _conversationToken == null) {
        _refreshConversationScope();
      }
      refreshed.complete();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
    await refreshed.future;
  }

  Future<void> _openConversation(ValueChanged<LumoSection> onSection) async {
    final token = _beginConversationLease();
    if (token == null) return;
    try {
      await showLumoConversation(context,
          appState: widget.appState,
          onSection: onSection,
          onRouteChanged: (route) => _conversationRouteChanged(token, route));
    } finally {
      await _endConversationLease(token);
    }
  }

  Future<LumoCompanionAction?> _presentCompanionMenu(
      WidgetBuilder builder) async {
    final identity = _coach.identity;
    if (identity == null) return null;
    final token = _beginConversationLease();
    if (token == null) return null;
    final scope = _sessionScope;
    final foregroundRevision = _foregroundRevision;
    var validSelection = false;
    LumoCompanionAction? action;
    try {
      action = await showLumoCompanionMenu(context, builder: builder,
          onRouteChanged: (route) {
        if (route == null) {
          // Check before normal closing releases the lease. A stop, pause,
          // foreign route or replacement task invalidates the old selection.
          validSelection = mounted &&
              identical(_conversationToken, token) &&
              _foreground &&
              scope == _sessionScope &&
              LumoCompanionRequests.instance
                  .isCurrentLearningIdentity(identity);
        }
        _conversationRouteChanged(token, route);
      });
    } finally {
      await _endConversationLease(token);
    }
    // The current task was freshly published above. Let the visible companion
    // rebuild with it before its strict sameLearningScope check dispatches.
    final reboundIdentity = _coach.identity;
    await WidgetsBinding.instance.endOfFrame;
    if (!validSelection ||
        !mounted ||
        !_foreground ||
        foregroundRevision != _foregroundRevision ||
        _conversationToken != null ||
        scope != _sessionScope ||
        identity.taskId != _taskInstance.taskInstanceId ||
        reboundIdentity == null ||
        !_coach.matches(reboundIdentity)) {
      return null;
    }
    return action;
  }

  @override
  void didUpdateWidget(covariant LearningContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.conversationEntry != widget.conversationEntry) {
      oldWidget.conversationEntry?._release(this);
      widget.conversationEntry
          ?._bind(this, _openConversation, _presentCompanionMenu);
    }
    if (_activeSessionScope == _sessionScope) return;
    _skillStates.clear();
    _feedbackEngine = LumoLearningFeedbackEngine();
    _errorBreakdown.clear();
    _recentTaskKeys.clear();
    _recentUnits.clear();
    _sessionTaskKeys.clear();
    _lastTaskMarkers.clear();
    _varietyGuard.reset();
    _aiDraftQueue.clear();
    _aiQueueScope = null;
    _loadNextTask(resetCounter: true);
    unawaited(_restoreRound());
    unawaited(_hydrateRecent());
    unawaited(_hydrateAiQueueAndMaybeRefill());
  }

  Future<void> _hydrateRecent() async {
    final generation = widget.appState.profileGeneration;
    final st = widget.appState.state;
    final childId = _childId;
    final subject = st.subject;
    final keys = await _recentRepo.loadTaskKeys(
      childId: childId,
      subject: subject,
    );
    final units = await _recentRepo.loadUnits(
      childId: childId,
      subject: subject,
    );
    if (!mounted ||
        generation != widget.appState.profileGeneration ||
        childId != _childId ||
        subject != widget.appState.state.subject) {
      return;
    }
    setState(() {
      final currentKeys = List<String>.from(_recentTaskKeys);
      final currentUnits = List<String>.from(_recentUnits);

      _recentTaskKeys
        ..clear()
        ..addAll(keys);
      for (final key in currentKeys) {
        _recentTaskKeys.remove(key);
        _recentTaskKeys.add(key);
      }
      while (_recentTaskKeys.length > _recentTaskMemory) {
        _recentTaskKeys.removeAt(0);
      }

      _recentUnits
        ..clear()
        ..addAll(units);
      for (final unit in currentUnits) {
        _recentUnits.remove(unit);
        _recentUnits.add(unit);
      }
      while (_recentUnits.length > _recentUnitMemory) {
        _recentUnits.removeAt(0);
      }
    });
  }

  Future<void> _hydrateAiQueueAndMaybeRefill() async {
    // Assessments use the checked local curriculum, never free-form tutor drafts.
    if (!_allowHelp || !_aiTaskDraftsAllowed) {
      _aiDraftQueue.clear();
      _aiQueueScope = null;
      return;
    }
    final sessionScope = _sessionScope;
    final generation = widget.appState.profileGeneration;
    final st = widget.appState.state;
    final subject = _aiSubjectName(st.subject);
    if (subject == null) return;
    final childId = _childId;
    final scope = _currentAiScope;
    bool isCurrent() =>
        mounted &&
        _allowHelp &&
        _aiTaskDraftsAllowed &&
        sessionScope == _sessionScope &&
        generation == widget.appState.profileGeneration &&
        _childId == childId &&
        widget.appState.state.grade == st.grade &&
        _aiSubjectName(widget.appState.state.subject) == subject;
    final fresh = await _aiCache.loadFresh(
      childId: childId,
      subject: subject,
      grade: st.grade,
    );
    if (isCurrent()) {
      setState(() {
        _aiQueueScope = scope;
        _aiDraftQueue
          ..clear()
          ..addAll(fresh);
      });
    }
    if (!isCurrent()) return;
    // Refill bei Bedarf - laeuft asynchron, kein Block
    final result = await _tutor.refillIfNeeded(
      settings: st.settings,
      profile: widget.appState.learningProfile,
      childId: childId,
      childName: st.childName,
      grade: st.grade,
      subject: subject,
    );
    if (!isCurrent()) return;
    if (!result.skipped && result.generated > 0) {
      // Neue Drafts in die Queue uebernehmen
      final updated = await _aiCache.loadFresh(
        childId: childId,
        subject: subject,
        grade: st.grade,
      );
      if (!isCurrent()) return;
      setState(() {
        _aiQueueScope = scope;
        _aiDraftQueue
          ..clear()
          ..addAll(updated);
      });
    }
  }

  /// Mappt App-Subject-Bezeichnungen auf Cache/Server-Schluessel.
  /// Null bedeutet: kein KI-Vorrat fuer dieses Subject.
  String? _aiSubjectName(String stateSubject) {
    final s = stateSubject.trim();
    if (s == 'Mathematik' || s == 'Mathe') return 'Mathematik';
    if (s == 'Deutsch') return 'Deutsch';
    if (s == 'Englisch') return 'Englisch';
    if (s == 'Sachunterricht') return 'Sachunterricht';
    return null; // Lesen/Schreiben/Mixed -> Standard-Generator
  }

  LumoTutorSubject _tutorSubjectFor(String subject) {
    final normalized = subject.trim().toLowerCase();
    if (normalized.contains('mathe')) return LumoTutorSubject.mathematik;
    if (normalized.contains('deutsch') ||
        normalized.contains('rechtschreibung') ||
        normalized.contains('schreiben')) {
      return LumoTutorSubject.deutsch;
    }
    if (normalized.contains('lesen')) return LumoTutorSubject.lesen;
    if (normalized.contains('englisch')) return LumoTutorSubject.englisch;
    if (normalized == 'logik') return LumoTutorSubject.logik;
    return LumoTutorSubject.sachunterricht;
  }

  String get _childFirstName {
    final name = widget.appState.state.childName.trim();
    if (name.isEmpty) return 'Kind';
    return name.split(RegExp(r'\s+')).first;
  }

  String get _experienceTitle {
    final st = widget.appState.state;
    final subject = st.subject;
    if (st.sessionKind == LumoSessionKind.schoolwork) {
      return subject == 'Alle' ? 'Lumo-Schularbeit' : '$subject-Schularbeit';
    }
    if (st.sessionKind == LumoSessionKind.test) {
      return subject == 'Alle' ? 'Lumo-Test' : '$subject-Test';
    }
    if (subject == 'Mathematik') {
      final visual = _task.visual.toLowerCase();
      final story = visual.contains('story') ||
          _task.unit.toLowerCase().contains('geschichte') ||
          _task.prompt.length > 62;
      return story ? 'Rechen-Geschichte' : 'Mathe-Abenteuer';
    }
    return switch (subject) {
      'Deutsch' || 'Rechtschreibung' || 'Schreiben' => 'Wort-Abenteuer',
      'Lesen' => 'Lese-Abenteuer',
      'Englisch' => 'English Adventure',
      'Sachunterricht' => 'Entdecker-Abenteuer',
      'Logik' => 'Denk-Abenteuer',
      'Alle' => 'Lumo-Lernabenteuer',
      _ => '$subject-Abenteuer',
    };
  }

  String get _experienceSubtitle {
    final st = widget.appState.state;
    if (st.sessionKind == LumoSessionKind.schoolwork) {
      return 'Wie in der Schule: konzentriert arbeiten, am Ende gemeinsam auswerten.';
    }
    if (st.sessionKind == LumoSessionKind.test) {
      return 'Zeig, was du schon kannst. Ruhig lesen und selbst entscheiden.';
    }
    return switch (st.subject) {
      'Mathematik' => 'Entdecke Zahlen, löse Aufgaben, werde ein Mathe-Profi!',
      'Deutsch' ||
      'Rechtschreibung' ||
      'Schreiben' =>
        'Entdecke Wörter, Sätze und Sprache – Schritt für Schritt.',
      'Lesen' =>
        'Lies genau, verstehe Geschichten und finde die richtige Spur.',
      'Englisch' => 'Listen, speak, read and learn – mit Lumo an deiner Seite.',
      'Sachunterricht' => 'Entdecke Natur, Technik, Österreich und deine Welt.',
      'Logik' => 'Muster erkennen, kombinieren und clevere Lösungen finden.',
      _ => 'Lernen, entdecken und jeden Tag ein Stück weiterkommen.',
    };
  }

  String get _welcomeForKind {
    switch (widget.appState.state.sessionKind) {
      case LumoSessionKind.quickPractice:
        return 'Arbeite wie im Heft. Ruhig lesen, dann erst antworten.';
      case LumoSessionKind.exerciseSet:
        return 'Zwei Runden mit je zehn Aufgaben. Nach jeder Runde darfst du aufhören.';
      case LumoSessionKind.test:
        return 'Testmodus. Lies ruhig und antworte selbst.';
      case LumoSessionKind.schoolwork:
        return 'Wie eine echte Schularbeit: drei Runden, ohne Hilfe. Nach jeder Runde ist eine Pause möglich.';
      case LumoSessionKind.tutoring:
        return 'Nachhilfe. Ich schaue genau, welcher Schritt dir hilft.';
    }
  }

  void _loadNextTask({bool resetCounter = false}) {
    _cancelCoachMedia(rebuild: false);
    _stopListening(rebuild: false);
    _listenNotice = null;
    _stage.goHome();
    _workspace = null;
    _windowTask = null;
    _boardQuestion = null;
    _boardOpen = false;
    _boardSpeechNotice = null;
    _boardAlternate = null;
    _workspaceMethod = null;
    _activeObjectId = null;
    _showHelp = true;
    _slow = false;
    _activeSessionScope = _sessionScope;
    _autoAdvanceTimer?.cancel();
    if (resetCounter) {
      _sessionFinished = false;
      _streak.reset();
      _tutoringExplained = false;
      _testFirstTryCorrect = 0;
      _questionNum = 1;
      _twins.clear();
      _sessionExtension = 0;
      _sessionAlone = 0;
      _sessionTogether = 0;
      _sessionTwinWins = 0;
      _sessionDone = 0;
      _roundBreak = false;
      _resumedAtRound = 0;
    }
    // A mistake from two or three tasks ago comes back as a similar task.
    final twinSource = _allowHelp
        ? _twins.takeFor(_questionNum, lastQuestion: _totalQuestions)
        : null;
    final openMarbles = widget.appState.takeMarbleWorkshop();
    final twin = openMarbles ? null : _twinFor(twinSource);
    _isTwin = twin != null;
    _twinSource = twin == null ? null : twinSource;
    _hilfeFolge = null;
    _gezeigteMethoden.clear();
    _letzteMethode = null;
    _hilfeTitel = null;
    _antwortenSeitMethode = 0;
    // Keep prompt, answer, progress and renderer on the same checked task.
    _task = _adapter.qualityCheckedTask(openMarbles ? const LumoTask(
      id: 'kugelwerkstatt-tim', grade: 1, subject: 'Mathematik', unit: 'Plus bis 10',
      prompt: '2 + 2 = ?', choices: ['3','5','4'], answer: '4',
      explanation: 'Lege die zwei Kugeln von Tim zu den zwei Kugeln von Lumo. Zähle sie einzeln.'
    ) : twin ?? _nextTask());
    _rememberTask(_task);
    _taskInstance = _adapter.toTaskInstance(
      task: _task,
      childId: _childId,
      difficulty: _task.difficulty,
    );
    _taskExplanation = _taskHints.explanationFor(_task);
    _taskStartedAt = DateTime.now();
    _answered = false;
    _lastCorrect = null;
    _lastRewardDelta = null;
    _lastFeedback = null;
    _tutorHint = null;
    _placeValueLesson = null;
    _sceneRequestSerial = 0;
    _pendingSceneCompletion = null;
    _sceneCompletionError = null;
    _sceneMethod = ExplanationMethod.verbal;
    _requestedHelpLevel = 0;
    _aiHelpReply = null;
    _aiHelpLoading = false;
    _rechentricks = null;
    _attemptCount = 0;
    _totalTaskAttempts = 0;
    _lastGivenAnswer = null;
    _questionHadWrong = false;
    _wrongCount = 0;
    _mistakeMessage = null;
    _mistakeRecognised = false;
    _mistakeHintShown = false;
    _workedSteps = const <String>[];
    _guidedNudge = false;
    _twinScheduled = false;
    _lastSolvedAlone = null;
    _publishTaskContext();
    _scheduleAutoRead();
    _beginTutoringStep();
  }

  /// Lumo führt durch die Stunde: Er kündigt jeden Abschnitt an und begleitet
  /// beim gemeinsamen Üben jede Aufgabe mit ihrem Lernziel (keine Lösung).
  void _beginTutoringStep() {
    if (!_tutoringHour) return;
    final phase = _tutoringPhase;
    final unit = Curriculum.prettifyUnit(_task.unit);
    if (phase == LumoTutoringPhase.explain) {
      // Erst erklären, dann die Aufgabe: nichts liest sich selbst vor.
      _autoReadTimer?.cancel();
      return;
    }
    final firstOfPhase = _questionNum == 1 ||
        _questionNum ==
            LumoTutoringHourPlan.warmUpTasks +
                LumoTutoringHourPlan.togetherTasks +
                1;
    final text = phase == LumoTutoringPhase.together
        ? 'Gemeinsam: ${InteractiveTaskWorkspace.goalFor(_taskInstance)}'
        : firstOfPhase
            ? LumoTutoringHourPlan.introFor(phase, unit)
            : null;
    if (text != null) {
      _stage.helpAt('learning-task', text,
          delay: const Duration(milliseconds: 700), reveal: false);
    }
  }

  bool get _tutoringExplaining =>
      _tutoringHour && _tutoringPhase == LumoTutoringPhase.explain;

  void _finishTutoringExplanation() {
    if (!mounted) return;
    _stopLearningExplanation();
    setState(() => _tutoringExplained = true);
    _beginTutoringStep();
  }

  Widget? get _tutoringIllustration {
    final settings = widget.appState.state.settings;
    final total = _boardFrame.halfTotal;
    return total == null ? null : HalvingBoardMaterial(
        key: ValueKey(_taskInstance.taskInstanceId), total: total,
        quiet: settings.reduceAnimations || settings.calmMode);
  }

  List<String> get _tutoringExplainSteps => [
        _taskHints.explain(_task, level: 1),
        _taskHints.explain(_task, level: 2),
        'Dann lösen wir zusammen Aufgaben. Ich zeige dir jedes Mal, '
            'worauf es ankommt.',
      ];

  Future<void> _openTutoringPictureCourse(GuidedLesson lesson) async {
    _stopLearningExplanation();
    await Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => GuidedLessonScreen(
          appState: widget.appState, lesson: lesson, discovery: false),
    ));
  }

  /// Read the whole prompt at every grade when the family enables it.
  bool get _autoReadApplies {
    final st = widget.appState.state;
    return st.settings.voiceEnabled &&
        st.settings.autoReadEnabled &&
        !st.settings.calmMode;
  }

  /// Reads the new task a moment after it appeared. Publishing a task ends
  /// whatever was still being said about the previous one, so reading waits
  /// for that, and for a greeting that is still playing.
  void _scheduleAutoRead([int waited = 0]) {
    _autoReadTimer?.cancel();
    if (!_autoReadApplies) return;
    final taskId = _taskInstance.taskInstanceId;
    _autoReadTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted ||
          taskId != _taskInstance.taskInstanceId ||
          !_foreground ||
          _totalTaskAttempts > 0) {
        return;
      }
      if (_voiceRequest != null && waited < 20) {
        _scheduleAutoRead(waited + 1);
        return;
      }
      _autoReadTask();
    });
  }

  void _autoReadTask() {
    if (!_autoReadApplies || _sessionFinished || _roundBreak || _answered) {
      return;
    }
    unawaited(_speakTutorHint(
      _currentTaskSpeech,
      automatic: true,
      taskReading: true,
    ));
  }

  String get _currentTaskSpeech =>
      LumoTaskNarration.read(_task.prompt, twin: _isTwin);

  /// A different task for the same competency in the same unit, preferably
  /// with the same task pattern. It deliberately bypasses the no-repeat memory.
  LumoTask? _twinFor(LumoTask? source) {
    if (source == null) return null;
    final grade = source.grade.clamp(1, 4).toInt();
    if (!Curriculum.unitsForGrade(source.subject, grade)
        .contains(source.unit)) {
      return null;
    }
    final kind = _varietyGuard.promptPattern(source.prompt);
    // Eine Vergleichsaufgabe prüft dieselbe Kompetenz (z. B. „Addition ohne
    // Zehnerübergang“), sonst gingen Verständnis-Indiz und Methodenwechsel,
    // die je Kompetenz geführt werden, ins Leere.
    const classifier = CompetencyClassifier();
    String competencyOf(LumoTask task) => classifier.classify(
        subject: task.subject, unit: task.unit, prompt: task.prompt);
    final competency = competencyOf(source);
    final st = widget.appState.state;
    LumoTask? sameCompetency;
    for (var attempt = 0; attempt < 60; attempt++) {
      final candidate = _factory.nextExact(
        grade: grade,
        subject: source.subject,
        unit: source.unit,
        weakSkills: st.weakSkills,
        childName: st.childName,
      );
      if (!_taskQualityGuard.validate(candidate) ||
          candidate.subject != source.subject ||
          candidate.unit != source.unit ||
          candidate.handwriting != source.handwriting ||
          candidate.prompt.trim() == source.prompt.trim() ||
          competencyOf(candidate) != competency) {
        continue;
      }
      if (source.dataChart case final chart?) {
        final next = candidate.dataChart;
        if (next == null ||
            next.tallyToTable != chart.tallyToTable ||
            next.horizontal != chart.horizontal ||
            next.pictogram != chart.pictogram ||
            candidate.answer == source.answer) {
          continue;
        }
      }
      if (candidate.visual == source.visual &&
          _varietyGuard.promptPattern(candidate.prompt) == kind) {
        return candidate;
      }
      sameCompetency ??= candidate;
    }
    return sameCompetency;
  }

  /// Ähnliche Aufgaben für die Fach-Nachhilfe (Beispiel und Prüfaufgabe):
  /// gleiches Thema, andere Lösung. Ein eigener, je Aufgabe fester Generator,
  /// damit die Reihenfolge der Übung unverändert bleibt.
  List<FachAufgabe> _fachBeispiele(FachAufgabe original, {int anzahl = 2}) {
    final grade = _task.grade.clamp(1, 4).toInt();
    if (!Curriculum.unitsForGrade(_task.subject, grade).contains(_task.unit)) {
      return const [];
    }
    var seed = 17;
    for (final c in _task.prompt.codeUnits) {
      seed = (seed * 31 + c) & 0x7fffffff;
    }
    final generator = ExerciseFactory(seed: seed);
    final kind = _varietyGuard.promptPattern(_task.prompt);
    final gleich = <FachAufgabe>[], anders = <FachAufgabe>[];
    for (var versuch = 0; versuch < 40 && gleich.length < anzahl; versuch++) {
      final LumoTask t;
      try {
        t = generator.nextExact(
            grade: grade, subject: _task.subject, unit: _task.unit);
      } catch (_) {
        break;
      }
      if (!_taskQualityGuard.validate(t)) continue;
      final f = FachAufgabe.ausTask(t);
      if (f == null ||
          f.prompt == original.prompt ||
          f.antwort == original.antwort ||
          [...gleich, ...anders].any((x) => x.prompt == f.prompt)) {
        continue;
      }
      (_varietyGuard.promptPattern(t.prompt) == kind ? gleich : anders).add(f);
    }
    return [...gleich, ...anders].take(anzahl).toList();
  }

  /// Fach-Nachhilfe Englisch, Lesen, Sachunterricht: fünf Stufen wie in
  /// Mathematik. Das Öffnen zählt als Hilfe für die folgende Antwort; nur die
  /// eigenständige Prüfaufgabe wird als Vergleichsaufgabe gespeichert.
  Future<void> _openFachNachhilfe(FachAufgabe aufgabe) async {
    if (!mounted ||
        _activeSessionScope != _sessionScope ||
        !_allowHelp ||
        _answered ||
        _sessionFinished ||
        _nativeLearningOpen) {
      return;
    }
    const tutor = FachNachhilfe();
    final taskId = _taskInstance.taskInstanceId;
    final generation = widget.appState.profileGeneration;
    final settings = widget.appState.state.settings;
    final subject = _task.subject, unit = _task.unit;
    final originalPrompt = _task.prompt;
    final kompetenz = _kompetenz;
    final stopping = _cancelCoachMedia();
    setState(() => _requestedHelpLevel = math.max(1, _requestedHelpLevel));
    _publishTaskContext(immediately: true);
    LumoCompanionRequests.instance.recordLearningEvent(
        LumoLearningEventKind.hintRequested,
        context: _publishedTaskContext);
    final lernstand = await _nachhilfeLernstand(subject, unit, _task.prompt);
    await stopping;
    if (!mounted ||
        widget.appState.profileGeneration != generation ||
        _taskInstance.taskInstanceId != taskId) {
      return;
    }
    final aehnliche = _fachBeispiele(aufgabe);
    final beispiel = aehnliche.isEmpty ? null : aehnliche.first;
    final pruefung = aehnliche.length > 1 ? aehnliche[1] : beispiel;
    final stufe =
        lernstand?.startStufe(const LumoNachhilfe(), versuche: _attemptCount) ??
            tutor.startStufe(versuche: _attemptCount);
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => FachNachhilfeScreen(
        appState: widget.appState,
        aufgabe: aufgabe,
        beispiel: beispiel,
        pruefung: pruefung,
        startStufe:
            stufe == NachhilfeStufe.ueben ? NachhilfeStufe.vorzeigen : stufe,
        reduceMotion: settings.reduceAnimations || settings.calmMode,
        lernstandSatz: lernstand?.kindSatz,
        onMethode: (methode) {
          if (!mounted ||
              widget.appState.profileGeneration != generation ||
              _taskInstance.taskInstanceId != taskId ||
              methode == 'pruefen') {
            return;
          }
          _gezeigteMethoden.add(methode);
          _letzteMethode = methode;
          _antwortenSeitMethode = 0;
        },
        onPruefung: (pruefung) {
          if (!mounted ||
              widget.appState.profileGeneration != generation ||
              _taskInstance.taskInstanceId != taskId ||
              !_allowHelp) {
            return;
          }
          // Vergleichsaufgabe nach der Hilfe – ohne Sterne oder XP.
          unawaited(widget.appState.recordLearningAnswer(
            subject: subject,
            unit: unit,
            correct: pruefung.richtig,
            hintUsed: !pruefung.selbststaendig,
            prompt: pruefung.aufgabe.prompt,
            given: pruefung.antwort,
            expected: pruefung.aufgabe.antwort,
            check: Attempt.vergleichNachHilfe,
            reference: originalPrompt,
            method: pruefung.methode,
          ));
          if (!pruefung.richtig) {
            _methodenOhneErfolg
                .putIfAbsent(kompetenz, () => <String>{})
                .addAll(_gezeigteMethoden);
          }
        },
        onSpeak: settings.voiceEnabled
            ? (text, {bool langsam = false}) => _voice.speak(text,
                style: VoiceStyle.explain, speedFactor: langsam ? .7 : 1)
            : null,
        onStopSpeech: () => unawaited(_voice.stop()),
      ),
    ));
    if (mounted &&
        widget.appState.profileGeneration == generation &&
        _taskInstance.taskInstanceId == taskId) {
      _publishTaskContext();
    }
  }

  /// Lumos Holo-Stunde zu Umfang oder Flächeninhalt. Sie rechnet an einem
  /// eigenen Beispiel vor, nie an der Aufgabe des Kindes. Für die Wertung
  /// zählt sie wie jede Nachhilfe als genutzte Hilfe; sie vergibt nichts.
  Future<void> _openShapeLesson(ShapeLesson lesson) async {
    if (!mounted ||
        _activeSessionScope != _sessionScope ||
        !_allowHelp ||
        _answered ||
        _sessionFinished ||
        _nativeLearningOpen) {
      return;
    }
    final taskId = _taskInstance.taskInstanceId;
    final generation = widget.appState.profileGeneration;
    final settings = widget.appState.state.settings;
    final stopping = _cancelCoachMedia();
    setState(() => _requestedHelpLevel = math.max(1, _requestedHelpLevel));
    _publishTaskContext(immediately: true);
    LumoCompanionRequests.instance.recordLearningEvent(
        LumoLearningEventKind.hintRequested,
        context: _publishedTaskContext);
    await stopping;
    if (!mounted ||
        widget.appState.profileGeneration != generation ||
        _taskInstance.taskInstanceId != taskId) {
      return;
    }
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => LumoShapeLessonScreen(
        lesson: lesson,
        reduceMotion: settings.reduceAnimations || settings.calmMode,
        doneLabel: 'Zurück zur Aufgabe',
        onSpeak: settings.voiceEnabled
            ? (text) => _voice.speak(text, style: VoiceStyle.explain)
            : null,
        onStopSpeech: () => unawaited(_voice.stop()),
      ),
    ));
    if (mounted &&
        widget.appState.profileGeneration == generation &&
        _taskInstance.taskInstanceId == taskId) {
      _publishTaskContext();
    }
  }

  /// Opens a long session at the round where the child stopped last time.
  Future<void> _restoreRound() async {
    final total = _plannedQuestions;
    if (!SessionRounds.applies(total)) return;
    final scope = _roundScope;
    final sessionScope = _sessionScope;
    final position =
        await widget.appState.loadSessionRound(scope, totalTasks: total);
    if (!mounted ||
        position == null ||
        sessionScope != _sessionScope ||
        scope != _roundScope ||
        _questionNum != 1 ||
        _totalTaskAttempts > 0 ||
        _answered ||
        _sessionFinished) {
      return;
    }
    setState(() {
      _questionNum = position.completedTasks + 1;
      _resumedAtRound = position.nextRound;
    });
  }

  void _publishTaskContext(
      {VoidCallback? afterPublish, bool immediately = false}) {
    final visibleIds = _workspace?.visibleState['objectIds'];
    final objectIds = <String>{
      'learning-task',
      if (visibleIds is List) ...visibleIds.whereType<String>(),
    }.toList(growable: false);
    final context = LumoCompanionTaskContext(
      subject: _task.subject,
      unit: _task.unit,
      prompt: _task.prompt,
      isExam: !_allowHelp,
      answering: !_answered && !_sessionFinished,
      taskId: _taskInstance.taskInstanceId,
      attempts: _totalTaskAttempts,
      helpLevel: _effectiveHelpLevel,
      lastAnswer: _lastGivenAnswer,
      lastCorrect: _lastCorrect,
      previousHelp: _tutorHint,
      localHelp: _allowHelp
          ? _taskHints.explain(_task,
              level: (_requestedHelpLevel + 1).clamp(1, 3))
          : null,
      activity: _task.visual.contains('writ') ? 'writing' : 'learning',
      profileGeneration: widget.appState.profileGeneration,
      stepId: _workspaceMethod?.action ?? _workspace?.action ?? 'observe',
      objectIds: objectIds,
      explanation: _showHelp && _tutorHint != null
          ? _tutorHint
          : _workspace?.explanation,
      answerChoices: _taskInstance.options.map((o) => o.label).toList(),
      isExplanation: _showHelp && _tutorHint != null,
      allowedActions: {
        LumoLearningAction.stop,
        if (!_answered && !_sessionFinished) ...{
          LumoLearningAction.repeat,
          LumoLearningAction.slower,
        },
        if (_allowHelp && !_answered && !_sessionFinished) ...{
          ...lumoDefaultLearningActions,
          LumoLearningAction.highlight,
          LumoLearningAction.point,
          LumoLearningAction.look,
          if (_taskInstance.options.isNotEmpty)
            LumoLearningAction.proposeAnswer,
        },
      },
    );
    _tutorCoordinator.enterTask(context.tutorScope);
    _publishedTaskContext = context;
    void publish() {
      if (!mounted || !identical(_publishedTaskContext, context)) return;
      if (_coach.publish(context) != null) {
        afterPublish?.call();
      } else {
        // A task change must not leave the old dialog's snapshot on the bus.
        _coach.clear();
      }
    }

    if (immediately) {
      publish();
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => publish());
    }
  }

  void _requestTaskHelp() {
    if (!mounted ||
        _activeSessionScope != _sessionScope ||
        !_allowHelp ||
        _answered ||
        _sessionFinished) {
      return;
    }
    final priorMaterial = _inBoardWindow && _boardOpen
        ? TaskTutorFrame.forTask(_taskInstance, _workspace, _requestedHelpLevel, _tutorHint ?? '', explanation: _taskExplanation).instruction
        : null;
    final priorInstruction = _boardOpen ? _boardFrame.instruction : null;
    _boardOpen = true;
    _boardQuestion = null;
    _boardAlternate = null;
    _autoReadTimer?.cancel();
    _showHelp = true;
    _requestedHelpLevel = (_requestedHelpLevel + 1).clamp(1, 3);
    _sceneRequestSerial++;
    final placeValueNumber =
        LumoPlaceValueWorkshop.numberForPrompt(_task.prompt);
    if (_placeValueLesson == null && placeValueNumber != null) {
      final target = const LumoIntelligenceEngine().transferNumber(
          placeValueNumber, widget.appState.learningProfile.sceneMemory);
      if (target != null) {
        _placeValueLesson = PlaceValueLessonSession(
            sourceNumber: placeValueNumber,
            targetNumber: target,
            sourceProblemId: _publishedTaskContext!.tutorScope.problemId,
            sourceTaskId: _taskInstance.taskInstanceId,
            generation: widget.appState.profileGeneration);
      }
    }
    // Additional hints during the new task remain assisted, including requests
    // after all four scene methods have already been tried. Only a displayed
    // scene may change the method attached to its later completion receipt.
    _placeValueLesson?.markTransferHelp();
    // Methodenwechsel: jede weitere Bitte bringt eine andere Erklärweise –
    // nie zweimal hintereinander denselben Hinweis. Erklärweisen, die bei
    // einer ähnlichen Aufgabe nicht geholfen haben, kommen erst am Ende.
    final variante = _naechsteHilfe();
    final hint = variante.text;
    if (_requestedHelpLevel >= 3) {
      if (_task.subject == 'Mathematik') {
        // The strategy, but not the result: the child is still solving.
        _rechentricks = const LumoRechentricks().explain(
            prompt: _task.prompt,
            correctAnswer: '${_taskInstance.correctAnswer}',
            grade: widget.appState.state.grade,
            revealResult: false);
      }
    }
    _lumo.think();
    setState(() {
      _tutorHint = hint;
      _hilfeTitel = variante.titel;
      if (priorInstruction != null && hint != priorInstruction &&
          (_boardFrame.instruction == priorInstruction || _boardFrame.instruction == priorMaterial)) {
        _boardAlternate = hint;
      }
    });
    if (priorInstruction == null) _bringBoardIntoView();
    final instruction = _boardFrame.instruction;
    if (widget.appState.state.settings.voiceEnabled && !(_inBoardWindow && _startLesson)) {
      unawaited(_speakTutorHint(instruction));
    }
    LumoCompanionRequests.instance
        .recordInteraction(LumoInteractionKind.helpRequested);
    _publishTaskContext(afterPublish: () {
      _coach.present(
          objectId: _activeObjectId ?? 'learning-task',
          point: true,
          state: 'explaining');
      // Stufe 1 zeigt auf die Rechnung, Stufe 2 auf die Darstellung (Bild,
      // Zehnerfeld …), die erklärt, ohne die Lösung zu verraten. Ist dort
      // kein Platz, zeigt Lumo wieder auf die Rechnung.
      if (!_inBoardWindow) {
        _stage.helpAt(
          _activeObjectId == null && _requestedHelpLevel == 2
              ? 'task-workspace'
              : _stageTargetFor(_activeObjectId),
          hint);
      }
      if (_cloudHelpAllowed) unawaited(_askAiTutor());
    });
    LumoCompanionRequests.instance.recordLearningEvent(
        LumoLearningEventKind.hintRequested,
        context: _publishedTaskContext);
    LumoCompanionRequests.instance.recordLearningEvent(
        LumoLearningEventKind.hintAccepted,
        context: _publishedTaskContext);
  }

  String get _kompetenz => const CompetencyClassifier()
      .classify(subject: _task.subject, unit: _task.unit, prompt: _task.prompt);

  /// Erklärweisen dieser Aufgabe in der Reihenfolge der Hilfeleiter.
  List<HilfeVariante> _hilfeVarianten() {
    final rechnung = NachhilfeAufgabe.ausTask(_taskInstance);
    final fach = rechnung == null ? FachAufgabe.ausTask(_task) : null;
    final folge = HilfeFolge.folge(
      stufen: HilfeFolge.stufen(
        _taskHints.explain(_task, level: 1),
        _buildTutorHint(_lastGivenAnswer ?? '', const []) ??
            _taskHints.explain(_task, level: 2),
        _taskHints.explain(_task, level: 3),
      ),
      wege: rechnung != null
          ? HilfeFolge.rechenwege(rechnung)
          : fach != null
              ? const FachNachhilfe().hilfeVarianten(fach,
                  beispiel: _fachBeispiele(fach, anzahl: 1).firstOrNull)
              : const [],
      nachhilfeVerfuegbar: rechnung != null || fach != null,
    );
    return HilfeMethodenwechsel.zuerstNeue(folge, {
      for (final v in folge)
        if (_methodenOhneErfolg[_kompetenz]?.contains(v.methode) ?? false) v,
    });
  }

  /// Nächste, noch nicht gezeigte Erklärweise (nie dieselbe zweimal
  /// hintereinander).
  HilfeVariante _naechsteHilfe() {
    final folge = _hilfeFolge ??= _hilfeVarianten();
    final zuletzt = _letzteMethode == null
        ? null
        : folge.where((v) => v.methode == _letzteMethode).firstOrNull;
    final variante = HilfeMethodenwechsel.naechste(folge,
        gezeigt: folge.where((v) => _gezeigteMethoden.contains(v.methode)),
        zuletzt: zuletzt)!;
    _gezeigteMethoden.add(variante.methode);
    _letzteMethode = variante.methode;
    _antwortenSeitMethode = 0;
    // „Anders gesagt“ richtet sich nach der zuletzt gegebenen Antwort.
    if (variante.methode == HilfeFolge.anders) {
      return HilfeVariante(
          methode: variante.methode,
          titel: variante.titel,
          text: _buildTutorHint(_lastGivenAnswer ?? '', const []) ??
              variante.text);
    }
    return variante;
  }

  /// Merkt sich, welche Erklärweisen bei dieser Kompetenz (nicht) geholfen
  /// haben.
  void _merkeMethoden({required bool richtig}) {
    final erste = _antwortenSeitMethode == 0;
    _antwortenSeitMethode++;
    if (_gezeigteMethoden.isEmpty) return;
    final ohneErfolg =
        _methodenOhneErfolg.putIfAbsent(_kompetenz, () => <String>{});
    if (!richtig) {
      ohneErfolg.addAll(_gezeigteMethoden);
    } else if (erste) {
      // Gleich danach richtig: Diese Erklärweise hat geholfen.
      ohneErfolg.remove(_letzteMethode);
    }
  }

  void _workspaceChanged(TaskWorkspaceInteraction event) {
    if (!mounted ||
        event.taskId != _taskInstance.taskInstanceId ||
        _activeSessionScope != _sessionScope) {
      return;
    }
    if (event.action == 'openMarbleWorkshop') {
      _autoReadTimer?.cancel();
      if (_boardOpen) _closeBoard();
    }
    final wasExplaining = _workspaceMethod != null;
    final priorInstruction = _boardOpen ? _boardFrame.instruction : null;
    final explicit = event.isHelp && (event.action == 'explainLearningWay' || event.action == 'requestHelp' || event.action == 'revealSyllables');
    // A renderer's tip event may carry just its help level (e.g. a chart).
    if (_workspace == null || event.visibleState.containsKey('kind') || !explicit) {
      _workspace = event;
    }
    if (_allowHelp && !_answered && explicit) {
      _boardOpen = true;
      _autoReadTimer?.cancel();
      if (priorInstruction == null) _bringBoardIntoView();
    }
    if (event.action != 'helpStateChanged' && event.action != 'workspaceReady') {
      _boardAlternate = event.action == 'explainLearningWay' && widget.appState.state.settings.localVoiceLicenseAccepted
          ? event.explanation : null;
    }
    final visible = event.visibleState['objectIds'];
    final keepFocus = event.action == 'helpStateChanged' &&
        visible is List && visible.contains(_activeObjectId);
    if (!keepFocus) {
      _activeObjectId = event.objectId;
      _workspaceMethod = event.isHelp && event.action == 'explainLearningWay'
          ? event
          : null;
    }
    if (_boardOpen || wasExplaining != (_workspaceMethod != null)) setState(() {});
    final boardInstruction = _boardOpen && _allowHelp && !_answered
        ? _boardFrame.instruction : null;
    final speakBoard = boardInstruction != null && (explicit ||
        (priorInstruction != null && priorInstruction != boardInstruction));
    if (event.isHelp && _allowHelp) {
      _requestedHelpLevel = math.max(1, _requestedHelpLevel);
      LumoCompanionRequests.instance.recordLearningEvent(
          LumoLearningEventKind.hintAccepted,
          context: _publishedTaskContext);
    }
    _publishTaskContext(afterPublish: () {
      if (speakBoard && _boardOpen && !_answered && _boardFrame.instruction == boardInstruction &&
          widget.appState.state.settings.voiceEnabled) {
        unawaited(_speakTutorHint(boardInstruction));
      }
      final ids = _publishedTaskContext?.objectIds ?? const <String>[];
      final objectId =
          ids.contains(_activeObjectId) ? _activeObjectId! : 'learning-task';
      _coach.present(objectId: objectId);
      if (event.action == 'explainLearningWay' &&
          event.isHelp &&
          _allowHelp &&
          !_answered &&
          identical(_workspaceMethod, event)) {
        _stage.helpAt(_stageTargetFor(objectId), event.explanation);
        if (!_boardOpen) unawaited(_speakTutorHint(event.explanation));
      }
    });
  }

  void _repeatCurrentStep({bool slower = false}) {
    if (!_coach.ownsCurrentTask || _sessionFinished) return;
    setState(() => _slow = slower);
    // Assessments explicitly allow reading only the visible instruction.
    final text = !_allowHelp
        ? _task.prompt
        : (_boardOpen ? _boardFrame.instruction : null) ?? (_showHelp ? _tutorHint : null) ??
            _workspace?.explanation ??
            _task.prompt;
    LumoCompanionRequests.instance.recordLearningEvent(
        LumoLearningEventKind.taskRepeated,
        context: _publishedTaskContext);
    if (_allowHelp && !_inBoardWindow) _stage.helpAt(_stageTargetFor(_activeObjectId), text);
    unawaited(
        _speakTutorHint(text, slower: slower, explainAvailability: true));
  }

  Future<void> _cancelCoachMedia(
      {bool rebuild = true, bool discardCandidate = true}) {
    ++_speechSerial;
    final stopping = _stopOwnedVoice();
    void clear() {
      if (discardCandidate) {
        _candidateIdentity = null;
        _answerCandidate.clear();
        _candidateNotice = null;
      }
      _aiHelpLoading = false;
    }

    if (rebuild && mounted) {
      setState(clear);
    } else {
      clear();
    }
    return stopping;
  }

  Future<void> _stopOwnedVoice() async {
    final request = _voiceRequest;
    _voiceRequest = null;
    if (request != null && _voice.requestRevision == request) {
      await _voice.stop();
    }
  }

  Future<void> _playOwnedVoice(String text,
      {VoiceStyle style = VoiceStyle.warm, double speedFactor = 1,
      bool allowLocalLessonSpeech = false,
      bool originalWebsiteOnly = false}) async {
    // Never start audio while the family has switched Lumo's voice off.
    if (!widget.appState.state.settings.voiceEnabled) return;
    final before = _voice.requestRevision;
    final playing = originalWebsiteOnly
        ? _voice.speakBundledWebsiteRecording(text).then<void>((_) {})
        : allowLocalLessonSpeech
            ? _voice.speakAndWaitCompleted(text, style: style, speedFactor: speedFactor,
                  allowLocalLessonSpeech: true).then<void>((_) {})
            : _voice.speakAndWait(text, style: style, speedFactor: speedFactor);
    final request =
        _voice.requestRevision == before ? null : _voice.requestRevision;
    _voiceRequest = request;
    _ownedVoiceText = text;
    try {
      await playing;
    } finally {
      if (_voiceRequest == request) _voiceRequest = null;
    }
  }

  void _actorsChanged() {
    if (mounted) setState(() {});
  }

  /// Bühnenziel zum gerade besprochenen Aufgabenteil.
  static String _stageTargetFor(String? objectId) =>
      objectId == null || objectId == 'learning-task'
          ? 'learning-task'
          : 'task-workspace';

  /// Lumo hört zu: das Kind sagt einen der festen Befehle (Stopp, nochmal,
  /// langsamer, Hilfe/Tipp, erklären oder eine Antwort zum Bestätigen).
  Future<void> _askLumo() async {
    if (_listening) {
      _stopListening();
      return;
    }
    if (!_allowHelp || _answered) return;
    final allowed =
        await LumoFeaturePermissions.microphone(context, widget.appState);
    if (!allowed || !mounted) return;
    final taskId = _taskInstance.taskInstanceId;
    await _cancelCoachMedia(discardCandidate: false);
    if (!mounted) return;
    _stage.goHome();
    setState(() {
      _listening = true;
      _listenNotice = null;
    });
    final speech = _speech ??= widget.speechListener ?? LumoSpeechListener();
    final ready = await speech.initialize();
    if (!mounted || !_listening || taskId != _taskInstance.taskInstanceId) {
      return;
    }
    if (!ready) {
      setState(() {
        _listening = false;
        _listenNotice = speech.error ??
            'Die Spracheingabe ist gerade nicht bereit. Die Knöpfe gehen immer.';
      });
      return;
    }
    await speech.startListening(
      onFinalResult: (text) => _heard(text, taskId),
      onNoMatch: () {
        if (!mounted || !_listening) return;
        setState(() {
          _listening = false;
          _listenNotice = 'Ich habe nichts gehört. Tipp nochmal auf '
              '„Frag Lumo“ oder nimm die Knöpfe.';
        });
      },
    );
  }

  void _heard(String text, String taskId) {
    if (!mounted || !_listening) return;
    setState(() => _listening = false);
    if (taskId != _taskInstance.taskInstanceId || _answered) return;
    final intent =
        LumoLearningDialogueIntent.parse(text, _publishedTaskContext);
    if (intent == null) {
      setState(() => _listenNotice = 'Das habe ich nicht verstanden. Sag zum '
          'Beispiel „Hilf mir“, „nochmal“ oder „langsamer“.');
      return;
    }
    if (intent.action == LumoLearningAction.stop) {
      _coach.interrupt('stop');
      return;
    }
    // Dieselben Abläufe wie die Knöpfe; eine Antwort wird nur vorgeschlagen.
    _coach.request(intent.action, candidate: intent.candidate);
  }

  void _stopListening({bool rebuild = true}) {
    final speech = _speech;
    if (speech != null && (_listening || speech.listening)) {
      unawaited(speech.cancel());
    }
    if (!_listening) return;
    if (rebuild && mounted) {
      setState(() => _listening = false);
    } else {
      _listening = false;
    }
  }

  void _stopLearningExplanation({bool discardCandidate = true}) {
    _stopListening();
    _stage.goHome();
    _autoAdvanceTimer?.cancel();
    // After "Stopp" nothing starts speaking by itself.
    _autoReadTimer?.cancel();
    _cancelCoachMedia(discardCandidate: discardCandidate);
    if (mounted) {
      setState(() {
        _activeObjectId = null;
        _windowTask = null;
        _boardQuestion = null;
        _boardOpen = false;
        _boardSpeechNotice = null;
        _boardAlternate = null;
        _workspaceMethod = null;
      });
    }
    _coach.present();
  }

  void _tryMyself() {
    if (!_coach.ownsCurrentTask) return;
    _coach.interrupt('self_try');
    _cancelCoachMedia();
    _stage.goHome();
    setState(() {
      _showHelp = false;
      _windowTask = null;
      _boardQuestion = null;
      _boardOpen = false;
      _boardSpeechNotice = null;
      _boardAlternate = null;
      _activeObjectId = null;
      _workspaceMethod = null;
      _aiHelpReply = null;
    });
    // Assistance remains recorded even after the child hides the explanation.
    _publishTaskContext();
  }

  void _proposeAnswer(String value) {
    if (!_allowHelp || _answered || _taskInstance.options.isEmpty) return;
    final identity = _coach.identity;
    if (identity == null) return;
    setState(() {
      _candidateIdentity = identity;
      _answerCandidate.text = value;
      _candidateNotice = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final card = _candidateCardKey.currentContext;
      if (mounted && card != null && _candidateIdentity?.matches(identity) == true) {
        revealIdleLearningTarget(card, alignment: .2);
      }
    });
  }

  VoidCallback? _boundCandidateConfirmation() {
    final captured = _candidateIdentity;
    if (captured == null) return null;
    return () {
      if (_candidateIdentity?.matches(captured) != true) return;
      _confirmProposedAnswer();
    };
  }

  void _confirmProposedAnswer() {
    final identity = _candidateIdentity;
    if (identity == null || !_coach.matches(identity) || _answered) return;
    final value = _answerCandidate.text.trim();
    var matches = _taskInstance.options.where((o) => o.label == value).toList();
    if (matches.isEmpty) {
      matches = _taskInstance.options
          .where((o) => o.label.toLowerCase() == value.toLowerCase())
          .toList();
    }
    if (matches.length != 1) {
      setState(() =>
          _candidateNotice = 'Das kann ich noch nicht eindeutig zuordnen. '
              'Ändere den Text oder tippe unten auf deine Antwort.');
      return;
    }
    final answer = matches.single.payload ?? matches.single.label;
    _candidateIdentity = null;
    _answerCandidate.clear();
    _answerAdaptive(AdaptiveTaskAnswer(
        task: _taskInstance,
        answer: answer,
        correct: '$answer' == '${_taskInstance.correctAnswer}'));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (foreground != _foreground) _foregroundRevision++;
    _foreground = foreground;
    if (!_foreground) {
      _autoReadTimer?.cancel();
      _stopListening();
      _cancelCoachMedia(discardCandidate: !_nativeLearningOpen);
      if (!_nativeLearningOpen) {
        _autoAdvanceTimer?.cancel();
        _coach.clear();
      }
    } else {
      if (_nativeReturnPending) {
        _nativeReturnPending = false;
        _nativeLearningOpen = false;
      }
      _publishTaskContext();
    }
  }

  /// Open the actual subject-specific learning laboratories from every
  /// ordinary lesson. This does not falsely attach an unrelated 3D model
  /// to the current exercise or submit its answer to a second evaluator.
  Future<void> _open3DWorkshop() async {
    if (!mounted ||
        !_allowHelp ||
        widget.appState.resetting ||
        _nativeLearningOpen) {
      return;
    }
    final generation = widget.appState.profileGeneration;
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(
      builder: (_) => LearningLabHub(appState: widget.appState),
    ));
    if (mounted &&
        !widget.appState.resetting &&
        widget.appState.profileGeneration == generation) {
      _publishTaskContext();
    }
  }

  /// Lumo-Nachhilfe: nur für geprüfte Aufgabentypen und nur, wenn Hilfe
  /// erlaubt ist. Wie die bestehende 3D-Hilfe zählt das Öffnen als Hilfe für
  /// die folgende Antwort; die Nachhilfe selbst schreibt keinen Fortschritt.
  Future<void> _openNachhilfe(NachhilfeAufgabe aufgabe) async {
    if (!mounted ||
        _activeSessionScope != _sessionScope ||
        !_allowHelp ||
        _answered ||
        _sessionFinished ||
        _nativeLearningOpen) {
      return;
    }
    const tutor = LumoNachhilfe();
    final taskId = _taskInstance.taskInstanceId;
    final generation = widget.appState.profileGeneration;
    final settings = widget.appState.state.settings;
    final subject = _task.subject, unit = _task.unit;
    final originalPrompt = _task.prompt;
    final kompetenz = _kompetenz;
    final stopping = _cancelCoachMedia();
    setState(() => _requestedHelpLevel = math.max(1, _requestedHelpLevel));
    _publishTaskContext(immediately: true);
    LumoCompanionRequests.instance.recordLearningEvent(
        LumoLearningEventKind.hintRequested,
        context: _publishedTaskContext);
    // Lernstand aus den vorhandenen Antworten dieser Kompetenz: wiederkehrende
    // mögliche Muster oder später bestätigtes Verständnis wählen Stufe und
    // Weg. Bei wenigen Antworten wird nichts behauptet.
    final lernstand = await _nachhilfeLernstand(subject, unit, _task.prompt);
    await stopping;
    if (!mounted ||
        widget.appState.profileGeneration != generation ||
        _taskInstance.taskInstanceId != taskId) {
      return;
    }
    // Rückmeldung nur zur tatsächlichen letzten Antwort; ein Muster aus dem
    // Verlauf wählt still den passenden Weg.
    final fehler = tutor.erkenneFehler(aufgabe, _lastGivenAnswer);
    final verlaufsMuster =
        lernstand?.haeufigstesMuster ?? NachhilfeFehlermuster.keines;
    // Methodenwechsel: Wege, die in dieser Sitzung oder laut Protokoll nicht
    // geholfen haben, kommen erst später.
    final schonVersucht = <NachhilfeWeg>{
      ...?lernstand?.wenigHilfreicheWege,
      for (final w in NachhilfeWeg.values)
        if (_methodenOhneErfolg[kompetenz]?.contains(w.name) ?? false) w,
    };
    final startWeg = fehler == NachhilfeFehlermuster.keines &&
            verlaufsMuster != NachhilfeFehlermuster.keines
        ? tutor.wegFuer(aufgabe,
            fehler: verlaufsMuster, schonVersucht: schonVersucht)
        : null;
    final stufe = lernstand?.startStufe(tutor, versuche: _attemptCount) ??
        tutor.startStufe(versuche: _attemptCount);
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => LumoNachhilfeScreen(
        appState: widget.appState,
        aufgabe: aufgabe,
        rechenwegVisuell: true,
        fehler: fehler,
        antwort: _lastGivenAnswer,
        startStufe: stufe,
        startWeg: startWeg,
        tutor: tutor,
        reduceMotion: settings.reduceAnimations || settings.calmMode,
        lernstandSatz: lernstand?.kindSatz,
        schonVersucht: schonVersucht,
        onWegGesehen: (weg) {
          if (!mounted ||
              widget.appState.profileGeneration != generation ||
              _taskInstance.taskInstanceId != taskId) {
            return;
          }
          _gezeigteMethoden.add(weg.name);
          _letzteMethode = weg.name;
          _antwortenSeitMethode = 0;
        },
        // Nur die eigenständige Prüfaufgabe (Stufe 5) wird als Lernnachweis
        // gespeichert – wie der Zwilling der 3D-Nachhilfe, ohne Sterne/XP.
        onPruefung: (pruefung) {
          if (!mounted ||
              widget.appState.profileGeneration != generation ||
              _taskInstance.taskInstanceId != taskId ||
              !_allowHelp) {
            return;
          }
          unawaited(widget.appState.recordLearningAnswer(
            subject: subject,
            unit: unit,
            correct: pruefung.richtig,
            hintUsed: !pruefung.selbststaendig,
            prompt: pruefung.prompt,
            given: '${pruefung.antwort}',
            expected: '${pruefung.ergebnis}',
            // Vergleichsaufgabe nach der Hilfe, mit Bezug zur Aufgabe.
            check: Attempt.vergleichNachHilfe,
            reference: originalPrompt,
            method: pruefung.weg.name,
          ));
        },
        onSpeak: settings.voiceEnabled
            ? (text) => _voice.speak(text, style: VoiceStyle.explain)
            : null,
        onStopSpeech: () => unawaited(_voice.stop()),
        // Dieselben Pläne in der Godot-Szene "tutor" (Lern-Route, gleicher
        // Scope). Ohne Android-Engine bleibt der 2D-Weg; launchLumo3D meldet
        // das selbst.
        open3D: (screenContext, activity) => _openNachhilfe3D(
            screenContext, activity,
            taskId: taskId, generation: generation),
      ),
    ));
    if (mounted &&
        widget.appState.profileGeneration == generation &&
        _taskInstance.taskInstanceId == taskId) {
      _publishTaskContext();
    }
  }

  /// Lernstand der Kompetenz dieser Aufgabe aus dem Antwortprotokoll des
  /// aktiven Kindes. Fehler beim Lesen lassen die Nachhilfe ohne Lernstand
  /// starten (keine Behauptung ohne Daten).
  Future<NachhilfeLernstand?> _nachhilfeLernstand(
      String subject, String unit, String prompt) async {
    final app = widget.appState;
    Future<NachhilfeLernstand?> laden() async {
      final owner = await app.captureLearningProfile();
      if (!app.canUseLearningLease(owner)) return null;
      final attempts = await app.attemptLog.load(studentId: owner.logStudentId);
      return NachhilfeLernstand.aus(attempts,
          fach: subject,
          kompetenz: const CompetencyClassifier()
              .classify(subject: subject, unit: unit, prompt: prompt));
    }

    try {
      // Die Hilfe wartet nie lange auf den Speicher.
      return await laden().timeout(const Duration(seconds: 2));
    } catch (_) {
      return null;
    }
  }

  /// 3D-Nachhilfe: Lumo zeigt am Rechenrahmen oder Zahlenstrahl, das Kind
  /// übt an Zwillingsaufgaben. Die Originalaufgabe bleibt offen; die Szene
  /// meldet nur eine Zusammenfassung, die wie bei den Holo-Räumen genau einmal
  /// je Ergebnis-ID verbucht wird (Zwilling als Lernnachweis, keine Sterne).
  Future<bool> _openNachhilfe3D(
      BuildContext screenContext, NativeLearningActivity activity,
      {required String taskId, required int generation}) async {
    final bound = activity.boundToTask(taskId);
    if (!mounted ||
        bound == null ||
        _activeSessionScope != _sessionScope ||
        _answered ||
        _sessionFinished ||
        _nativeLearningOpen ||
        widget.appState.profileGeneration != generation ||
        _taskInstance.taskInstanceId != taskId) {
      return false;
    }
    setState(() => _nativeLearningOpen = true);
    Map<String, Object?>? summary;
    var returned = false;
    try {
      returned = await launchLumo3D(screenContext,
          scene: 'learning',
          appState: widget.appState,
          subject: _task.subject,
          learning: bound,
          onLearningResult: (result) => summary = result);
      if (summary != null) {
        _applyHoloResult(summary!, taskId: taskId, generation: generation);
      }
    } finally {
      if (mounted) {
        setState(() {
          _nativeReturnPending = !_foreground;
          _nativeLearningOpen = !_foreground;
        });
      }
    }
    return returned;
  }

  Future<void> _openNativeLearning() async {
    if (!mounted ||
        _activeSessionScope != _sessionScope ||
        !_allowHelp ||
        _answered ||
        _sessionFinished ||
        _nativeLearningOpen) {
      return;
    }
    final activity = NativeLearningActivity.forTask(_taskInstance);
    if (activity == null) return;
    final taskId = _taskInstance.taskInstanceId;
    final generation = widget.appState.profileGeneration;
    final stopping = _cancelCoachMedia();
    final stopRequest = _voice.requestRevision;
    setState(() {
      _nativeLearningOpen = true;
      // An explicitly requested 3D solution is assistance. The existing
      // result writer receives helpUsed for the following answer.
      _requestedHelpLevel = math.max(1, _requestedHelpLevel);
    });
    _publishTaskContext(immediately: true);
    LumoCompanionRequests.instance.recordLearningEvent(
        LumoLearningEventKind.hintRequested,
        context: _publishedTaskContext);
    try {
      await stopping;
      if (!mounted ||
          _voice.requestRevision != stopRequest ||
          widget.appState.profileGeneration != generation ||
          _taskInstance.taskInstanceId != taskId) {
        return;
      }
      Map<String, Object?>? holoResult;
      await launchLumo3D(context,
          scene: 'learning',
          appState: widget.appState,
          subject: _task.subject,
          learning: activity,
          onLearningResult: (summary) => holoResult = summary);
      if (holoResult != null) {
        _applyHoloResult(holoResult!, taskId: taskId, generation: generation);
      }
    } finally {
      if (mounted) {
        setState(() {
          _nativeReturnPending = !_foreground;
          _nativeLearningOpen = !_foreground;
        });
        if (widget.appState.profileGeneration == generation &&
            _taskInstance.taskInstanceId == taskId) {
          _publishTaskContext();
        }
      }
    }
  }

  /// Ergebnis-IDs aus Holo-Lernräumen, die schon gebucht wurden (über
  /// Seitenwechsel hinweg): Ein Ergebnis zählt genau einmal.
  static final Set<String> _bookedHoloResults = <String>{};

  /// Bucht die im Holo-Raum gegebene Antwort wie eine Antwort in der App:
  /// gleiche Aufgabe, gleicher Bewerter, Hilfegrad nach den bestehenden
  /// Regeln (3D zählt als Hilfe). Die selbstständig gelöste Zwillingsaufgabe
  /// kommt als eigener Lernnachweis ohne Sterne ins Protokoll.
  void _applyHoloResult(Map<String, Object?> result,
      {required String taskId, required int generation}) {
    final resultId = result['resultId'] as String;
    if (!mounted ||
        widget.appState.profileGeneration != generation ||
        _taskInstance.taskInstanceId != taskId ||
        result['taskId'] != taskId ||
        _bookedHoloResults.contains(resultId)) {
      return;
    }
    _bookedHoloResults.add(resultId);
    final given = result['originalAnswer'] as String;
    if (result['originalCorrect'] == true && !_answered) {
      AnswerOption? option;
      for (final candidate in _taskInstance.options) {
        if (candidate.label == given) option = candidate;
      }
      if (option != null) {
        _answerAdaptive(AdaptiveTaskAnswer(
          task: _taskInstance,
          answer: option.payload ?? given,
          correct: '${option.payload}' == '${_taskInstance.correctAnswer}',
          hintUsed: true,
        ));
      }
    }
    if (result['twinSolved'] == true) {
      widget.appState.recordLearningAnswer(
        subject: _task.subject,
        unit: _task.unit,
        correct: true,
        hintUsed: (result['twinAttempts'] as int) > 1,
        prompt: result['twinPrompt'] as String,
        given: result['kind'] == 'tutor'
            ? 'Nachhilfe 3D: allein gelöst'
            : 'Holo-Raum: allein gelöst',
        // Ähnliche Aufgabe nach der Hilfe in 3D, mit Bezug zur Aufgabe.
        check: Attempt.vergleichNachHilfe,
        reference: _task.prompt,
      );
    }
  }

  /// Spoken lessons use the shipped warm German Lumo-Frei voice first.
  /// Arbitrary task hints are only synthesized after the parent accepts
  /// the local model license; never silently switch to a different voice.
  Future<void> _speakTutorHint(String text,
      {bool explainAvailability = false,
      bool slower = false,
      bool automatic = false,
      bool taskReading = false,
      String? recordedFallback,
      bool repeatTaskWithFallback = false}) async {
    final generation = widget.appState.profileGeneration;
    final taskId = _taskInstance.taskInstanceId;
    final serial = ++_speechSerial;
    final transportBeforePreparation = _voice.requestRevision;
    bool isCurrent() =>
        mounted &&
        _foreground &&
        serial == _speechSerial &&
        generation == widget.appState.profileGeneration &&
        _activeSessionScope == _sessionScope &&
        _routeVisible &&
        !_nativeLearningOpen &&
        taskId == _taskInstance.taskInstanceId;
    if (!isCurrent()) return;
    if (explainAvailability && _boardSpeechNotice != null) {
      setState(() => _boardSpeechNotice = null);
    }
    final settings = widget.appState.state.settings;
    if (!settings.voiceEnabled || !_voice.isEnabled) {
      if (explainAvailability && mounted) {
        _showTutorSpeechNotice(
          'Lumos Stimme ist ausgeschaltet. Bitte im Elternbereich '
          'unter Ton und Stimme aktivieren.',
        );
      }
      return;
    }

    await LumoVoiceClips.ensureFreeLoaded();
    if (!isCurrent() || _voice.requestRevision != transportBeforePreparation) {
      return;
    }
    if (taskReading && LumoVoiceClips.website) {
      final candidates = text == _currentTaskSpeech
          ? LumoTaskNarration.recordingAlternatives(_task.prompt, twin: _isTwin)
          : [text];
      if (recordedFallback != null) {
        candidates.addAll([
          if (repeatTaskWithFallback) ...[
            '$recordedFallback $_currentTaskSpeech',
            if (!_isTwin) ...LumoTaskNarration.recordingAlternatives(_task.prompt)
                .skip(1).map((question) => '$recordedFallback $question'),
          ],
          recordedFallback,
        ]);
      }
      for (final candidate in candidates) {
        final clips = LumoVoiceClips.freeLessonSequence(candidate);
        if (clips.isNotEmpty &&
            LumoTaskNarration.matchesRecording(
                candidate, clips.map((clip) => clip.text))) {
          await _playOwnedVoice(candidate, originalWebsiteOnly: true);
          return;
        }
      }
      if (explainAvailability) {
        _showTutorSpeechNotice(
          'Für diese Frage gibt es noch keine Aufnahme mit Lumos Originalstimme. '
          'Der vollständige Text bleibt sichtbar.',
        );
      }
      return;
    }
    final recorded = LumoVoiceClips.freeLessonSequence(text).isNotEmpty;
    if (!recorded && !settings.localVoiceLicenseAccepted) {
      if (recordedFallback != null &&
          LumoVoiceClips.freeLookup(recordedFallback) != null) {
        await _playOwnedVoice(recordedFallback);
        return;
      }
      if (taskReading) {
        if (explainAvailability) {
          _showTutorSpeechNotice(
            'Für diese Frage gibt es noch keine Originalaufnahme. '
            'Neue Aufgabentexte können nach Freigabe im Elternbereich '
            'offline vorgelesen werden.',
          );
        }
        return;
      }
      // Automatic reading of a task stays silent instead of announcing a
      // tip that nobody asked for; the read-aloud button explains why.
      if (automatic) return;
      // This complete German phrase is in the signed local catalog. The
      // explanation stays readable instead of disappearing or using TTS.
      const intro = 'Hier ist ein kleiner Tipp:';
      if (LumoVoiceClips.freeLookup(intro) != null) {
        await _playOwnedVoice(intro, style: VoiceStyle.explain);
      }
      if (isCurrent() && explainAvailability) {
        _showTutorSpeechNotice(
          'Lumo kann die Einleitung sprechen. Für ganze neue Erklärungen '
          'bitte im Elternbereich unter Ton und Stimme '
          '„Neue Sätze offline vorlesen“ freigeben.',
        );
      }
      return;
    }
    if (!recorded && !await _voice.localSpeechAvailable()) {
      if (isCurrent() && recordedFallback != null &&
          LumoVoiceClips.freeLookup(recordedFallback) != null) {
        await _playOwnedVoice(recordedFallback);
      } else if (isCurrent() && !automatic) {
        _showTutorSpeechNotice(
          'Die lokale Lumo-Sprachausgabe ist auf diesem Gerät '
          'noch nicht verfügbar. Der Text bleibt lesbar.',
        );
      }
      return;
    }
    if (!isCurrent() || _voice.requestRevision != transportBeforePreparation) {
      return;
    }
    await _playOwnedVoice(text,
        style: VoiceStyle.explain, speedFactor: slower ? .7 : 1,
        allowLocalLessonSpeech:
            !automatic && !recorded && LumoVoiceClips.website);
  }

  void _showTutorSpeechNotice(String message) {
    if (!mounted) return;
    if (_boardOpen) {
      // The board covers the activity, so explain a silent replay there.
      setState(() => _boardSpeechNotice =
          (taskId: _taskInstance.taskInstanceId, message: message));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 7),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  bool get _cloudHelpAllowed =>
      widget.aiProxy.isConfigured(widget.appState.state.settings) &&
      widget.appState.state.settings.lumoAiLearningAccess.allows(
          _task.subject == 'Lesen'
              ? LumoAiLearningArea.readingHelp
              : LumoAiLearningArea.taskHelp);

  bool get _aiTaskDraftsAllowed =>
      widget.aiProxy.isConfigured(widget.appState.state.settings) &&
      widget.appState.state.settings.lumoAiLearningAccess
          .allows(LumoAiLearningArea.taskHelp);

  /// Holt KI-Hilfe vom Cloud-Tutor fuer die aktuelle Aufgabe.
  /// Heinz' Wunsch: pro Bereich zugeschnittener Helfer.
  /// Wenn aiProxyEnabled = false: lokaler Hinweis wird gezeigt.
  Future<void> _askAiTutor() async {
    if (_aiHelpLoading || !_allowHelp || _answered || !_cloudHelpAllowed) {
      return;
    }
    if (!mounted) return;
    final generation = widget.appState.profileGeneration;
    final taskId = _taskInstance.taskInstanceId;
    final serial = _speechSerial;
    setState(() => _aiHelpLoading = true);
    try {
      // Bereich basierend auf Subject und Unit waehlen.
      final subject = _task.subject;
      final context = _aiContextForSubject(subject);
      // Konkrete Frage an Lumo: "Hilf mir bei dieser Aufgabe".
      final question = 'Aufgabe: "${_task.prompt}" '
          'Mein bisheriger Versuch: ${_attemptCount > 0 ? 'noch nicht richtig' : 'noch keiner'}. '
          'Bitte gib mir EINEN kleinen Tipp, ohne die Loesung zu verraten.';
      final response = await widget.aiProxy.ask(
        settings: widget.appState.state.settings,
        state: widget.appState.state,
        message: question,
        context: context,
        extras: <String, Object?>{
          'subject': _task.subject,
          'unit': _task.unit,
          'attempt': _attemptCount,
          'visual': _task.visual,
        },
      );
      if (!mounted ||
          generation != widget.appState.profileGeneration ||
          _taskInstance.taskInstanceId != taskId ||
          serial != _speechSerial) {
        return;
      }
      if (_answered || !_allowHelp || !_cloudHelpAllowed) {
        setState(() => _aiHelpLoading = false);
        return;
      }
      setState(() {
        // Network or provider failures keep the actual local task help visible.
        _aiHelpReply = response.isCloudAnswer ? response.reply : null;
        _aiHelpLoading = false;
      });
      // Antwort gleich vorlesen, damit auch nicht-lesende Kinder es hoeren.
      if (response.isCloudAnswer &&
          widget.appState.state.settings.voiceEnabled) {
        unawaited(_speakTutorHint(response.reply));
      }
    } catch (e) {
      if (!mounted ||
          generation != widget.appState.profileGeneration ||
          _taskInstance.taskInstanceId != taskId ||
          serial != _speechSerial) {
        return;
      }
      setState(() {
        // The immediate offline explanation remains usable after network errors.
        _aiHelpReply = null;
        _aiHelpLoading = false;
      });
    }
  }

  LumoAiContext _aiContextForSubject(String subject) {
    switch (subject.toLowerCase()) {
      case 'mathematik':
      case 'mathe':
        return LumoAiContext.mathCoach;
      case 'deutsch':
      case 'rechtschreibung':
        return LumoAiContext.writingHelper;
      case 'lesen':
        return LumoAiContext.readingBuddy;
      case 'sachunterricht':
      case 'natur':
        return LumoAiContext.scienceExplorer;
      default:
        return LumoAiContext.learningTutor;
    }
  }

  String get _childId {
    final st = widget.appState.state;
    final safeName = st.childName.trim().isEmpty
        ? 'kind'
        : st.childName.trim().toLowerCase().replaceAll(
              RegExp(r'[^a-z0-9]+'),
              '_',
            );
    return 'local_${safeName}_${st.grade}';
  }

  /// Klassenstufe der Aufgaben: Im Test wählt das Kind leicht, mittel oder
  /// schwer (eine Klasse darunter, die eigene, eine darüber).
  int get _taskGrade {
    final st = widget.appState.state;
    if (st.sessionKind != LumoSessionKind.test) return st.grade;
    return (st.grade + st.testLevel).clamp(1, 4).toInt();
  }

  LumoTask _nextTask() {
    final st = widget.appState.state;
    final taskGrade = _taskGrade;
    final factorySubject = _factorySubjectFor(st.subject, st.unit);
    final factoryUnit = _factoryUnitFor(st.subject, st.unit);
    final exactSelection = factoryUnit != 'Alle' &&
        Curriculum.unitsForGrade(factorySubject, taskGrade)
            .contains(factoryUnit);
    LumoTask generate(Set<String> avoidUnits) => exactSelection
        ? _factory.nextExact(
            grade: taskGrade,
            subject: factorySubject,
            unit: factoryUnit,
            weakSkills: st.weakSkills,
            childName: st.childName,
          )
        : _factory.next(
            grade: taskGrade,
            subject: factorySubject,
            unit: factoryUnit,
            weakSkills: st.weakSkills,
            avoidUnits: avoidUnits,
            childName: st.childName,
            // Tests and Schularbeiten count every planned question; the
            // ungraded writing trainer cannot be one of them.
            gradedOnly: !_allowHelp,
          );

    // Nachhilfelehrer-Bypass: wenn KI-Vorrat vorhanden ist und das
    // Subject Mathe oder Deutsch ist, bevorzuge eine KI-Aufgabe.
    // Kein Crash bei Validierungs-Problemen - dann faellt es einfach
    // auf den Standard-Generator zurueck.
    final aiSubject = _aiSubjectName(st.subject);
    LumoTask? relaxedFallback;
    if (_allowHelp &&
        _aiTaskDraftsAllowed &&
        aiSubject != null &&
        factoryUnit == 'Alle' &&
        _aiQueueScope == _currentAiScope &&
        taskGrade == st.grade &&
        _aiDraftQueue.isNotEmpty) {
      while (_aiDraftQueue.isNotEmpty) {
        final draft = _aiDraftQueue.removeAt(0);
        // Cache-Markierung im Hintergrund
        _aiCache.markConsumed(
          childId: _childId,
          subject: aiSubject,
          grade: st.grade,
          prompt: draft.prompt,
        );
        final aiTask = _draftToLumoTask(
          draft,
          st.grade,
          factorySubject,
          factoryUnit,
        );
        if (aiTask == null) continue;
        if (_canUseTask(aiTask, relaxed: false)) return aiTask;
        relaxedFallback ??= _canUseTask(aiTask, relaxed: true) ? aiTask : null;
      }
      // Wenn der KI-Vorrat nur Wiederholungen enthaelt, ziehen wir lieber
      // lokal weiter, statt dem Kind direkt wieder dieselbe Aufgabe zu zeigen.
    }

    final avoidUnits =
        factoryUnit == 'Alle' ? _recentUnits.toSet() : <String>{};
    LumoTask? fallback;
    LumoTask? repeatedFallback;

    for (var attempt = 0; attempt < 80; attempt++) {
      final task = generate(attempt < 40 ? avoidUnits : const <String>{});

      if (!_taskQualityGuard.validate(task)) continue;
      repeatedFallback ??= task;

      if (!_wasRecentlySeen(task)) fallback ??= task;

      // Direkte und persistierte Wiederholungen verhindern: gleicher Task
      // oder gleiche Aufgaben-Familie -> weiter ziehen.
      if (_wasRecentlySeen(task)) continue;

      // SessionVarietyGuard: prueft auch Antwort-/Muster-/Wort-Wiederholung,
      // nicht nur den exakten Aufgaben-Key. Bei strikter Pruefung erst.
      if (_varietyGuard.allows(task, relaxed: false)) {
        return task;
      }
      // Falls strikt nicht passt, merken wir uns den ersten Treffer der
      // wenigstens beim relaxed-Check durchkommt.
      relaxedFallback ??=
          _varietyGuard.allows(task, relaxed: true) ? task : null;
    }

    // Finite topic banks may repeat after exhaustion. Keep a checked task
    // in the selected subject and topic instead of switching a reading lesson
    // to German simply because all its word cards were already seen.
    return relaxedFallback ??
        fallback ??
        repeatedFallback ??
        generate(const <String>{});
  }

  /// Wandelt einen vom Server gelieferten Draft in einen LumoTask um.
  /// Liefert null wenn die Pflichtfelder nicht passen oder der TaskQualityGuard
  /// die Aufgabe als fachlich/strukturell unsicher bewertet.
  LumoTask? _draftToLumoTask(
    LumoAiTaskDraft draft,
    int grade,
    String subject,
    String unit,
  ) {
    if (draft.prompt.trim().isEmpty || draft.answer.trim().isEmpty) return null;
    if (draft.choices.length < 2) return null;
    if (!draft.choices.any(
      (c) => c.trim().toLowerCase() == draft.answer.trim().toLowerCase(),
    )) {
      return null;
    }
    final probe = LumoTask(
      id: 'ai_${DateTime.now().microsecondsSinceEpoch}',
      grade: grade,
      subject: subject == 'Alle' ? 'Mathematik' : subject,
      unit: unit == 'Alle' ? 'KI Nachhilfe' : unit,
      prompt: draft.prompt,
      answer: draft.answer,
      choices: draft.choices,
      explanation: draft.explanation.isEmpty
          ? 'Lumo erklärt dir das gleich Schritt für Schritt.'
          : draft.explanation,
      visual: draft.visual,
      difficulty: grade,
      missionTag: 'ai_cache',
    );
    if (!_taskQualityGuard.validate(probe)) return null;
    return probe;
  }

  String _factorySubjectFor(String subject, String unit) {
    final normalizedUnit = unit.trim().toLowerCase();
    if (normalizedUnit == 'schreiben üben' ||
        normalizedUnit == 'schreiben ueben') {
      return 'Schreiben';
    }
    if (normalizedUnit == 'aktives lesen' || normalizedUnit == 'vorlesen') {
      return 'Lesen';
    }
    return subject == 'Alle Themen' ? 'Alle' : subject;
  }

  String _factoryUnitFor(String subject, String unit) {
    final normalized = unit.trim().toLowerCase();
    if (normalized.isEmpty || normalized == 'alle themen') return 'Alle';

    final available =
        Curriculum.unitsForGrade(_factorySubjectFor(subject, unit), _taskGrade);
    // A real topic always wins over an old shortcut with the same label.
    // Display labels such as Wörter lesen resolve back to their stable key.
    if (available.contains(unit.trim())) return unit.trim();
    for (final candidate in available) {
      if (candidate.toLowerCase() == normalized ||
          Curriculum.prettifyUnit(candidate).toLowerCase() == normalized) {
        return candidate;
      }
    }

    const aliases = <String, String>{
      'wörter lesen': 'Satz verstehen',
      'woerter lesen': 'Satz verstehen',
      'buchstaben finden': 'Anfangslaute',
      'reime erkennen': 'Reime',
      'satz bilden': 'Satz bauen',
      'schreiben üben': 'Buchstaben nachspuren',
      'schreiben ueben': 'Buchstaben nachspuren',
      'silben klatschen': 'Silben',
      'mengen zählen': 'Plus bis 10',
      'mengen zaehlen': 'Plus bis 10',
      'rechenhaus': 'Rechenhaeuser',
      'zahlenstrahl': 'Zahlenreihe',
      'zwanzigerfeld': 'Zehner und Einer',
    };
    return aliases[normalized] ?? unit;
  }

  void _rememberTask(LumoTask task) {
    final markers = _taskMemoryKeys(task);
    _lastTaskMarkers = markers.toSet();
    _sessionTaskKeys.addAll(markers);
    for (final marker in markers) {
      _recentTaskKeys.remove(marker);
      _recentTaskKeys.add(marker);
    }
    while (_recentTaskKeys.length > _recentTaskMemory) {
      _recentTaskKeys.removeAt(0);
    }

    // Variety-Guard merkt sich die Aufgabe ueber den exakten Key hinaus
    // (Antwort, Prompt-Muster, Schluesselwoerter).
    _varietyGuard.remember(task);

    _recentUnits.remove(task.unit);
    _recentUnits.add(task.unit);
    while (_recentUnits.length > _recentUnitMemory) {
      _recentUnits.removeAt(0);
    }

    _recentRepo
        .saveTaskKeys(
          childId: _childId,
          subject: widget.appState.state.subject,
          keys: List<String>.from(_recentTaskKeys),
        )
        .ignore();
    _recentRepo
        .saveUnits(
          childId: _childId,
          subject: widget.appState.state.subject,
          units: List<String>.from(_recentUnits),
        )
        .ignore();
  }

  bool _canUseTask(LumoTask task, {required bool relaxed}) {
    if (_wasRecentlySeen(task)) return false;
    return _varietyGuard.allows(task, relaxed: relaxed);
  }

  bool _wasRecentlySeen(LumoTask task) {
    final markers = _taskMemoryKeys(task);
    return markers.any(
      (marker) =>
          _lastTaskMarkers.contains(marker) ||
          _sessionTaskKeys.contains(marker) ||
          _recentTaskKeys.contains(marker),
    );
  }

  List<String> _taskMemoryKeys(LumoTask task) =>
      _varietyGuard.taskMemoryKeys(task);

  void _answerAdaptive(AdaptiveTaskAnswer answer) {
    if (_answered ||
        _activeSessionScope != _sessionScope ||
        answer.task.taskInstanceId != _taskInstance.taskInstanceId) {
      return;
    }
    _completeAnswer(
      correct: answer.correct,
      hintUsed: _allowHelp &&
          (answer.hintUsed || _tutorHint != null || _aiHelpReply != null),
      answerGiven: answer.answer,
      workshopFeedback: answer.workshopFeedback,
    );
  }

  void _answerWriting(WritingTaskResult result) {
    if (!mounted ||
        _answered ||
        _activeSessionScope != _sessionScope ||
        result.task.taskInstanceId != _taskInstance.taskInstanceId) {
      return;
    }
    final typedAnswer = result.typedAnswer;
    if (typedAnswer != null) {
      // Keyboard-mode is actual spelling practice, not handwriting.
      // Compare real text directly, without manufacturing an ink score.
      final target = WritingTargetParser.parse(result.task.prompt);
      String normalize(String value) =>
          value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
      _completeAnswer(
        correct: normalize(typedAnswer) == normalize(target),
        hintUsed: false,
        answerGiven: typedAnswer,
      );
      return;
    }
    if (result.skipped) {
      // "Andere Aufgabe": a different task at the same position. No XP, no
      // wrong answer and no progress that was not earned.
      if (!mounted) return;
      setState(() => _loadNextTask());
      return;
    }
    // Handwriting is ungraded practice: a real attempt in the trainer always
    // leads on. Low contour scores never block progress or become a grade.
    // The typed-answer branch above remains an assessed spelling task.
    _nextQuestion();
  }

  void _speakWritingPraise(String text) {
    if (!widget.appState.state.settings.voiceEnabled) return;
    _playOwnedVoice(text);
  }

  /// 2026-06-05 Iter 20: Form-Nachzeichnen-Aufgaben.
  /// Der Canvas evaluiert intern (bounding box + Ecken-Zahl) und
  /// liefert correct/feedback. Hier wird das in den Standard-Pfad
  /// eingespeist.
  void _answerShapeTrace(ShapeTraceTaskResult result) {
    if (!mounted ||
        _answered ||
        _activeSessionScope != _sessionScope ||
        result.task.taskInstanceId != _taskInstance.taskInstanceId) {
      return;
    }
    _completeAnswer(
      correct: result.correct,
      hintUsed: false,
      answerGiven: 'shape_trace:${result.shape}',
    );
  }

  String? _buildTutorHint(Object answerGiven, List<ErrorType> errorTypes) {
    if (!_allowHelp || _requestedHelpLevel == 0) return null;
    final helpLevel = _requestedHelpLevel >= 3
        ? LumoTutorHelpLevel.visualExplanation
        : LumoTutorHelpLevel.guidedStep;
    const mode = LumoTutorMode.mistakeExplanation;
    final request = LumoTutorRequest(
      mode: mode,
      subject: _tutorSubjectFor(_task.subject),
      grade: widget.appState.state.grade,
      unit: _task.unit,
      helpLevel: helpLevel,
      childFirstName: _childFirstName,
      currentPrompt: _task.prompt,
      childAnswer: '$answerGiven',
      correctAnswer: '${_taskInstance.correctAnswer}',
      attemptCount: _attemptCount,
      weaknessTags: errorTypes.map((type) => type.name).toList(growable: false),
    );
    final response = _localTutorEngine.buildLocalFallback(request);
    return response.shortHint ?? response.explanation ?? response.speech;
  }

  /// Help the child has had on this task, as the tutor sees it: an opened
  /// tip counts, and a worked solution counts as full support.
  int get _effectiveHelpLevel =>
      math.max(_requestedHelpLevel, _guided ? 3 : (_mistakeHintShown ? 1 : 0));

  /// Where a wrong answer to a × b (up to 10 × 10) went off track, in the
  /// words of the Punktefeld. Display only: the learning profile still uses
  /// the Fehlerdetektiv result, stars and progress are untouched.
  String? _multiplicationTurn(String answer) {
    final data = _taskInstance.visualPayload.data;
    final a = data['left'], b = data['right'];
    if (data['operation'] != 'multiplication' || a is! int || b is! int) {
      return null;
    }
    if (a < 1 || b < 1 || a > 10 || b > 10) return null;
    if (int.tryParse('${_taskInstance.correctAnswer}'.trim()) != a * b) {
      return null;
    }
    return GuidedProductArray.explainMistake(a, b, int.tryParse(answer.trim()),
        marked: _allowHelp && _showHelp);
  }

  static const String _neutralMistakeMessage =
      'Das passt noch nicht. Lies die Aufgabe noch einmal in Ruhe und '
      'schau genau, was gefragt ist.';

  /// The answer as the child sees it on the screen.
  String get _visibleAnswer {
    if (_task.handwriting) return WritingTargetParser.parse(_task.prompt);
    final correct = '${_taskInstance.correctAnswer}';
    for (final option in _taskInstance.options) {
      if ('${option.payload ?? option.label}' == correct) return option.label;
    }
    return correct;
  }

  /// The way to the solution in a few short steps: how to start, a second
  /// step if it is brief enough for a young reader, then why the answer is
  /// right. Used after the second wrong answer in practice and after a
  /// wrong answer in tests and schoolwork.
  List<String> _buildWorkedSteps() {
    final steps = <String>[];
    void add(String? text) {
      final clean = text?.trim() ?? '';
      if (clean.isNotEmpty && !steps.contains(clean)) steps.add(clean);
    }

    final guided = _taskInstance.helpPayload.guidedSteps;
    final start =
        guided.length >= 3 ? guided[1] : _taskHints.explain(_task, level: 2);
    final detail =
        guided.length >= 3 ? guided[2] : _taskHints.explain(_task, level: 3);
    add(start);
    // The third hint level is often a long general strategy. It only joins
    // the path when it is a short, concrete step.
    if (detail.trim().length <= 130) add(detail);
    final reason = _task.explanation.trim();
    final answer = _visibleAnswer.trim();
    final reasonNamesAnswer =
        RegExp('(^|[^0-9A-Za-zÄÖÜäöüß])${RegExp.escape(answer)}[.!]?\$')
            .hasMatch(reason);
    if (_task.visual == 'shape_trace' || answer.isEmpty) {
      add(reason);
    } else if (reason.isEmpty || reason.startsWith('Lumo erklärt dir')) {
      add('Die Lösung ist: $answer.');
    } else if (reasonNamesAnswer) {
      // "Zusammen sind es 4." already ends with the solution.
      add(reason);
    } else {
      add('$reason Die Lösung ist: $answer.');
    }
    return List<String>.unmodifiable(steps);
  }

  /// What the child does once the solution is explained.
  String get _guidedCallToAction {
    if (_task.dataChart case final chart?) {
      return chart.tallyToTable
          ? 'Wähle die Zahl. Tippe auf Prüfen.'
          : 'Trage die Anzahl ein und prüfe deinen Eintrag.';
    }
    if (_taskInstance.options.isNotEmpty) {
      return 'Tippe jetzt die richtige Antwort an.';
    }
    return _task.visual == 'shape_trace'
        ? 'Zeichne die Form jetzt noch einmal nach.'
        : 'Schreib die Lösung jetzt selbst.';
  }

  /// Brings the help for the last answer into view on small screens.
  void _revealFeedback() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _feedbackKey.currentContext;
      if (!mounted || target == null) return;
      final st = widget.appState.state.settings;
      final still = st.reduceAnimations ||
          st.calmMode ||
          MediaQuery.disableAnimationsOf(context);
      revealIdleLearningTarget(
        target,
        alignment: .1,
        alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
        duration: still ? Duration.zero : const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    });
  }

  /// Opens hint level 1 inside the feedback card. From here on the task is
  /// solved together.
  void _showMistakeHint() {
    if (!_allowHelp || _answered || _mistakeHintShown) return;
    setState(() => _mistakeHintShown = true);
    _lumo.think();
    _stage.helpAt('task-feedback', _taskHints.explain(_task, level: 1));
    LumoCompanionRequests.instance
        .recordInteraction(LumoInteractionKind.helpRequested);
    _publishTaskContext(afterPublish: () {
      LumoCompanionRequests.instance.recordLearningEvent(
          LumoLearningEventKind.hintRequested,
          context: _publishedTaskContext);
      LumoCompanionRequests.instance.recordLearningEvent(
          LumoLearningEventKind.hintAccepted,
          context: _publishedTaskContext);
      if (widget.appState.state.settings.voiceEnabled) {
        unawaited(_speakTutorHint(_taskHints.explain(_task, level: 1)));
      }
    });
  }

  void _showStreakBurst(int count) {
    _streakBurstTimer?.cancel();
    setState(() => _streakBurst = count);
    _streakBurstTimer = Timer(const Duration(milliseconds: 2600), () {
      if (mounted) setState(() => _streakBurst = null);
    });
  }

  void _completeAnswer({
    required bool correct,
    required bool hintUsed,
    required Object answerGiven,
    double? handwritingScore,
    bool workshopFeedback = false,
  }) {
    if (!mounted || _activeSessionScope != _sessionScope) return;
    // While the solution is worked through together, a wrong tap only gets a
    // pointer back to the explained answer. The task already counts as
    // solved together; nothing more is recorded and nothing is skipped.
    if (!correct && _guided) {
      _lumo.comfort();
      setState(() => _guidedNudge = true);
      if (!workshopFeedback) _revealFeedback();
      return;
    }
    _autoReadTimer?.cancel();
    final firstTry = _wrongCount == 0;
    // "Allein gelöst" needs both: the first try and no help of any kind. A
    // right answer after a mistake was found with Lumo's feedback.
    hintUsed = _allowHelp &&
        (hintUsed ||
            !firstTry ||
            _effectiveHelpLevel > 0 ||
            _tutorCoordinator.helpLevel > 0);
    _totalTaskAttempts++;
    _lastGivenAnswer = '$answerGiven';
    _publishTaskContext();
    LumoCompanionRequests.instance
        .recordInteraction(LumoInteractionKind.answerChecked);
    if (_totalTaskAttempts > 1) {
      LumoCompanionRequests.instance.recordLearningEvent(
          LumoLearningEventKind.taskRepeated,
          context: _publishedTaskContext);
    }
    LumoCompanionRequests.instance.recordLearningEvent(
        LumoLearningEventKind.answerSubmitted,
        context: _publishedTaskContext);
    final before = _skillStates[_taskInstance.skillId.value] ??
        SkillState(
          childId: _childId,
          skillId: _taskInstance.skillId,
          currentDifficulty: widget.appState.state.grade,
          masteryScore: .20,
          repetitionNeed: .50,
        );

    final responseTimeMs =
        DateTime.now().difference(_taskStartedAt).inMilliseconds;
    // Lumo Fehlerdetektiv: recognises the most likely kind of mistake.
    final detection = correct
        ? null
        : const ErrorDetective().analyze(
            subject: _task.subject,
            prompt: _task.prompt,
            correctAnswer: '${_taskInstance.correctAnswer}',
            givenAnswer: '$answerGiven',
          );
    final errorTypes = detection == null || hintUsed
        ? const <ErrorType>[]
        : _errorTypesFor(detection);
    if (widget.appState.state.sessionKind == LumoSessionKind.test) {
      if (correct && !_questionHadWrong) _testFirstTryCorrect++;
      if (!correct) _questionHadWrong = true;
    }
    final streakMilestone =
        _streak.answer(correct: correct, firstTry: firstTry && !_guided);
    if (correct) {
      _attemptCount = 0;
      if (streakMilestone != null) _showStreakBurst(streakMilestone);
      // Heinz' Wunsch: Konfetti bei Erfolgen. Wird ueber Trigger-Int
      // ausgeloest, damit der CustomPainter neu animiert.
      _confettiTrigger++;
      _lumo.cheer();
      HapticFeedback.mediumImpact();
    } else {
      _lumo.comfort();
      if (_allowHelp) _attemptCount++;
    }

    // Only an unaided mistake with a recognised pattern is counted for the
    // learning profile. Accompanied attempts stay in the answer log only.
    final nextTutorHint = _tutorHint;
    if (detection != null && !hintUsed && detection.isRecognised) {
      final key = detection.pattern.germanShortLabel;
      _errorBreakdown[key] = (_errorBreakdown[key] ?? 0) + 1;
      unawaited(widget.appState.recordLearningErrorType(key));
    }

    // Every task that was started wrong or solved together comes back as a
    // similar task. A twin itself is not queued again in this session; it
    // stays due in the spaced review of the following days.
    final together = _allowHelp && (!correct || hintUsed);
    if (together && !_isTwin && !_twinScheduled) {
      _twins.schedule(_task, question: _questionNum);
      _twinScheduled = true;
      _sessionExtension =
          math.max(_sessionExtension, _twins.extensionFor(_plannedQuestions));
    }

    final result = TaskResult(
      taskInstanceId: _taskInstance.taskInstanceId,
      childId: _childId,
      skillId: _taskInstance.skillId,
      correct: correct,
      responseTimeMs: responseTimeMs,
      helpUsed: hintUsed,
      detectedErrorTypes: errorTypes,
      handwritingScore: handwritingScore,
      frustrationSignal: !correct && responseTimeMs > 18000,
    );
    final after = _resultHandler.applyResult(before: before, result: result);
    final rewardDelta = _rewardEngine.calculateAnswerReward(
      result: result,
      mode: _learningModeForSession,
      completedSession: _questionNum >= _totalQuestions,
    );

    final feedback = _feedbackEngine.record(
      LumoInteractionEvent(
        subject: _task.subject,
        unit: _task.unit,
        prompt: _task.prompt,
        correctAnswer: _taskInstance.correctAnswer,
        givenAnswer: answerGiven,
        correct: correct,
        helpUsed: hintUsed,
        responseTimeMs: responseTimeMs,
        errorTypes: errorTypes,
        masteryBefore: before.masteryScore,
        masteryAfter: after.masteryScore,
        taskIndex: _questionNum,
        totalTasks: _totalQuestions,
        sessionKind: widget.appState.state.sessionKind.name,
        handwritingScore: handwritingScore,
      ),
    );

    _skillStates[_taskInstance.skillId.value] = after;

    // Help that fits the mistake, in two steps. With only one untried
    // answer left a second "try" would be a blind tap, so the solution is
    // worked through together right away.
    String? mistakeMessage;
    var recognised = false;
    var workedSteps = _workedSteps;
    if (!correct && _allowHelp) {
      _wrongCount++;
      final options = _taskInstance.options.length;
      final blindTapLeft = options > 0 && options - _wrongCount <= 1;
      if (_wrongCount >= 2 || blindTapLeft) {
        workedSteps = _buildWorkedSteps();
      } else {
        recognised = detection!.isRecognised;
        mistakeMessage = _task.dataChart != null
            ? _taskHints.explain(_task)
            : recognised
                ? detection.childFriendlyMessage
                : _multiplicationTurn('$answerGiven') ??
                    // Nur der Satz: Erkennung, Statistik und Sterne bleiben.
                    _taskHints.mistakeTurn(_task, '$answerGiven') ??
                    _neutralMistakeMessage;
      }
    }
    if (correct) {
      if (hintUsed) {
        _sessionTogether++;
      } else {
        _sessionAlone++;
        if (_isTwin) _sessionTwinWins++;
      }
    }

    setState(() {
      _answered = correct || !_allowHelp;
      _lastCorrect = correct;
      _lastSolvedAlone = correct ? !hintUsed : null;
      _lastRewardDelta = rewardDelta;
      _lastFeedback = feedback;
      _tutorHint = nextTutorHint;
      _workedSteps = workedSteps;
      _guidedNudge = false;
      if (correct || workedSteps.isNotEmpty) {
        _mistakeMessage = null;
      } else if (mistakeMessage != null) {
        _mistakeMessage = mistakeMessage;
        _mistakeRecognised = recognised;
      }
    });
    if (!correct && _allowHelp && !workshopFeedback) {
      _revealFeedback();
      // Nach dem Trösten läuft Lumo zur Rückmeldung und erklärt dort.
      final stageText = _guided ? _guidedCallToAction : _mistakeMessage;
      if (stageText != null) {
        _stage.helpAt('task-feedback', stageText,
            delay: const Duration(milliseconds: 650), reveal: false);
      }
    } else if (correct) {
      _stage.goHome();
    }
    // Publish the new attempt identity before queuing its voice. Otherwise the
    // post-frame identity change cancels the just-started feedback.
    _publishTaskContext(immediately: true);
    final evidence = LumoCompanionRequests.instance.recordLearningEvent(
        correct
            ? LumoLearningEventKind.answerCorrect
            : LumoLearningEventKind.answerIncorrect,
        context: _publishedTaskContext);
    if (evidence != null) {
      unawaited(widget.appState.recordTutorEvidence(
          subject: _task.subject, unit: _task.unit, evidence: evidence));
    }

    // Lumo erkennt Verständnis: Die erste Antwort auf die ähnliche Aufgabe
    // nach einer Hilfe ist eine Vergleichsaufgabe. Nur ohne jede Hilfe richtig
    // zählt sie später als Indiz (Attempt.confirmsAfterHelp).
    final vergleich = _isTwin && _twinSource != null && _totalTaskAttempts == 1;
    final methode = _letzteMethode;
    _merkeMethoden(richtig: correct);
    if (correct) {
      widget.appState.correctAnswer(_task.unit,
          stars: rewardDelta.stars, xp: rewardDelta.xp);
      widget.appState.recordLearningAnswer(
        subject: _task.subject,
        unit: _task.unit,
        correct: true,
        hintUsed: hintUsed,
        taskId: _taskInstance.taskInstanceId,
        prompt: _task.prompt,
        given: '$answerGiven',
        expected: '${_taskInstance.correctAnswer}',
        durationMs: responseTimeMs,
        check: vergleich ? Attempt.vergleichNachHilfe : null,
        reference: vergleich ? _twinSource!.prompt : '',
        method: methode,
      );
      if (!workshopFeedback) {
        final specific = LumoTaskNarration.praise(
            unit: _task.unit, alone: !hintUsed && !_isTwin);
        final praise = specific.isNotEmpty
            ? specific : _praiseFor(feedback, alone: !hintUsed).message;
        const recordedPraise = ['Genau richtig!', 'Toll gemacht!', 'Voll richtig!'];
        unawaited(_speakTutorHint(praise, automatic: true, taskReading: true,
            recordedFallback: recordedPraise[(_questionNum - 1) % recordedPraise.length]));
        _autoAdvanceTimer = Timer(
          Duration(milliseconds: feedback.autoAdvanceDelayMs),
          _nextQuestion,
        );
      }
    } else {
      // A wrong answer never costs stars, in practice or in a test.
      widget.appState.wrongAnswer(_task.unit, independentEvidence: !hintUsed);
      widget.appState.recordLearningAnswer(
        subject: _task.subject,
        unit: _task.unit,
        correct: false,
        hintUsed: hintUsed,
        taskId: _taskInstance.taskInstanceId,
        prompt: _task.prompt,
        given: '$answerGiven',
        expected: '${_taskInstance.correctAnswer}',
        durationMs: responseTimeMs,
        check: vergleich ? Attempt.vergleichNachHilfe : null,
        reference: vergleich ? _twinSource!.prompt : '',
        method: methode,
      );
      if (_allowHelp && workedSteps.isEmpty) {
        final retry = LumoTaskNarration.retry(_task.prompt,
            unit: _task.unit, attempt: _wrongCount);
        unawaited(_speakTutorHint(retry,
            automatic: true, taskReading: true, repeatTaskWithFallback: true,
            recordedFallback: _wrongCount.isOdd
                ? 'Schau noch einmal genau hin.'
                : 'Das war fast richtig. Probier nochmal!'));
      } else {
        _playOwnedVoice(_allowHelp
            ? 'Wir lösen es gemeinsam, Schritt für Schritt.'
            : _wrongTestMessage(detection!));
      }
    }
  }

  /// Praise that says what actually happened: solved alone, solved alone on
  /// the second meeting, or solved together.
  ({String title, String message}) _praiseFor(LumoFeedbackTurn feedback,
      {required bool alone}) {
    if (alone && _isTwin) {
      return (
        title: 'Jetzt allein geschafft!',
        message: 'So eine Aufgabe haben wir vorhin gemeinsam gelöst. '
            'Diese hast du ganz allein geschafft.',
      );
    }
    if (!alone && _twinScheduled) {
      return (
        title: 'Gemeinsam gelöst',
        message: 'Wir haben die Aufgabe gemeinsam gelöst. Eine ähnliche '
            'kommt gleich noch einmal – dann probierst du sie allein.',
      );
    }
    if (!alone) {
      return (
        title: 'Gemeinsam gelöst',
        message: 'Wir haben die Aufgabe gemeinsam gelöst. Gut, dass du '
            'drangeblieben bist.',
      );
    }
    return (title: feedback.title, message: feedback.cardMessage);
  }

  /// One try in tests and schoolwork: say calmly what happened. The card
  /// then explains why the right answer is right.
  String _wrongTestMessage(ErrorDetection detection) => detection.isRecognised
      ? detection.childFriendlyMessage
      : 'Das war noch nicht die richtige Antwort. Schau dir an, wie man '
          'darauf kommt.';

  LearningMode get _learningModeForSession {
    switch (widget.appState.state.sessionKind) {
      case LumoSessionKind.quickPractice:
      case LumoSessionKind.exerciseSet:
        return LearningMode.practice;
      case LumoSessionKind.test:
        return LearningMode.subjectTest;
      case LumoSessionKind.schoolwork:
        return LearningMode.exam;
      case LumoSessionKind.tutoring:
        return LearningMode.tutoring;
    }
  }

  /// The error tag for the session feedback. A sign mix-up is only named
  /// when the given answer really is the result of the opposite operation.
  List<ErrorType> _errorTypesFor(ErrorDetection detection) {
    if (_task.subject == 'Mathematik') {
      if (!detection.isRecognised) {
        return const <ErrorType>[ErrorType.quantityError];
      }
      return switch (detection.pattern) {
        ErrorPattern.plusMinusSwap => const <ErrorType>[
            ErrorType.plusMinusConfusion
          ],
        ErrorPattern.offByOne ||
        ErrorPattern.countingError =>
          const <ErrorType>[ErrorType.countingError],
        ErrorPattern.placeValueError ||
        ErrorPattern.digitInversion =>
          const <ErrorType>[ErrorType.placeValueWeak],
        _ => const <ErrorType>[ErrorType.quantityError],
      };
    }
    if (_task.unit.toLowerCase().contains('silben')) {
      return const <ErrorType>[ErrorType.syllableCountWrong];
    }
    if (_task.unit.toLowerCase().contains('laut') ||
        _task.unit.toLowerCase().contains('st oder sp')) {
      return const <ErrorType>[ErrorType.soundMisread];
    }
    if (_task.unit.toLowerCase().contains('schreiben') ||
        _task.unit.toLowerCase().contains('mehrzahl')) {
      return const <ErrorType>[ErrorType.wordImageMismatch];
    }
    return const <ErrorType>[ErrorType.conceptConfusion];
  }

  void _nextQuestion() {
    if (!mounted || _activeSessionScope != _sessionScope) return;
    _autoAdvanceTimer?.cancel();
    _sessionDone++;
    if (_questionNum >= _totalQuestions) {
      final st = widget.appState.state;
      if (st.sessionKind == LumoSessionKind.test) {
        unawaited(const TestResultRepository().record(
          st.childName,
          TestResult(
            subject: st.subject,
            correct: _testFirstTryCorrect,
            total: _totalQuestions,
            finishedAt: DateTime.now(),
          ),
        ));
      }
      // The whole session is done: next time it starts at round 1 again.
      if (SessionRounds.applies(_plannedQuestions)) {
        unawaited(widget.appState.saveSessionRound(_roundScope, null));
      }
      setState(() => _sessionFinished = true);
      _publishTaskContext();
      LumoCompanionRequests.instance.recordLearningEvent(
          LumoLearningEventKind.lessonCompleted,
          context: _publishedTaskContext);
      return;
    }
    if (SessionRounds.endsRound(_questionNum, _plannedQuestions)) {
      // A round is done. Remember the place right away, so that stopping
      // here (or closing the app) continues with the next round.
      unawaited(widget.appState.saveSessionRound(
          _roundScope,
          SessionRoundPosition(
              completedTasks: _questionNum, totalTasks: _plannedQuestions)));
      _cancelCoachMedia(rebuild: false);
      setState(() => _roundBreak = true);
      return;
    }
    setState(() {
      _questionNum++;
      _loadNextTask(resetCounter: false);
    });
  }

  void _continueAfterRound() {
    if (!mounted || !_roundBreak) return;
    setState(() {
      _roundBreak = false;
      _resumedAtRound = 0;
      _questionNum++;
      _loadNextTask(resetCounter: false);
    });
  }

  /// "Für heute aufhören": the position is already saved.
  void _stopAfterRound() {
    if (!mounted) return;
    widget.appState.setSection(LumoSection.home);
  }

  @override
  void dispose() {
    widget.conversationEntry?._release(this);
    WidgetsBinding.instance.removeObserver(this);
    _cancelCoachMedia(rebuild: false);
    _coach.dispose();
    _answerCandidate.dispose();
    LumoCompanionRequests.instance.helpRequested
        .removeListener(_requestTaskHelp);
    LumoActorLibrary.shared.removeListener(_actorsChanged);
    _voice.mediaAudibility.removeListener(_audibilityChanged);
    _talkBeat?.cancel();
    // A renderer callback can have queued a newer context which never reached
    // the bus before disposal. Clear the binding's last actual publication,
    // not that pending snapshot. Its owner check preserves a successor page.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _coach.clear();
    });
    _autoAdvanceTimer?.cancel();
    _autoReadTimer?.cancel();
    _streakBurstTimer?.cancel();
    _lumo.dispose();
    _stage.dispose();
    _stopListening(rebuild: false);
    if (widget.speechListener == null) _speech?.dispose();
    super.dispose();
  }

  /// Eine Kachel in „Lumos Hilfe“: Symbol, Name und in einem Satz, was
  /// passiert. Alle Lernwege sehen gleich aus und stehen bei jeder Aufgabe in
  /// derselben Reihenfolge.
  Widget _helpWay({
    Key? key,
    required IconData icon,
    required String label,
    required String hint,
    required VoidCallback? onPressed,
    Color? background,
    Color? foreground,
    Color? hintColor,
    BorderSide? side,
    Key? hintKey,
    bool hintForScreenReader = false,
  }) {
    Widget hintText = Text(hint,
        key: hintKey,
        style: TextStyle(
            fontSize: 12.5,
            height: 1.2,
            fontWeight: FontWeight.w600,
            color: hintColor));
    // Vorlesehilfen und Geräteprüfungen finden die Kachel weiter unter ihrem
    // bisherigen Namen.
    if (!hintForScreenReader) hintText = ExcludeSemantics(child: hintText);
    final content = Row(children: [
      Icon(icon, size: 24),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 15, height: 1.15, fontWeight: FontWeight.w800)),
            hintText,
          ],
        ),
      ),
    ]);
    const shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)));
    const padding = EdgeInsets.symmetric(horizontal: 10, vertical: 8);
    if (side != null) {
      return OutlinedButton(
        key: key,
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 56),
          foregroundColor: foreground,
          backgroundColor: background,
          side: side,
          padding: padding,
          shape: shape,
        ),
        child: content,
      );
    }
    return FilledButton(
      key: key,
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 56),
        foregroundColor: foreground,
        backgroundColor: background,
        padding: padding,
        shape: shape,
      ),
      child: content,
    );
  }

  /// Die Nachhilfe-Kachel sieht bei jeder Aufgabe gleich aus, egal welche
  /// Nachhilfe dahinter liegt.
  Widget _schrittFuerSchritt(Key key, VoidCallback open) => _helpWay(
        key: key,
        icon: Icons.school_rounded,
        label: 'Schritt für Schritt mit Lumo',
        hint: 'Nachhilfe: ein Schritt nach dem anderen',
        onPressed: _nativeLearningOpen ? null : open,
        background: const Color(0xFFFFC94A),
        foreground: const Color(0xFF10243A),
      );

  Widget _nachhilfeEinstieg(NachhilfeAufgabe aufgabe) => _schrittFuerSchritt(
      const ValueKey('nachhilfe-open'),
      () => unawaited(_openNachhilfe(aufgabe)));

  Widget _fachNachhilfeEinstieg(FachAufgabe aufgabe) => _schrittFuerSchritt(
      const ValueKey('fach-nachhilfe-open'),
      () => unawaited(_openFachNachhilfe(aufgabe)));

  /// Lumos Beispiel an der Tafel. Ohne eigene Lektion öffnete dieser Knopf
  /// dieselbe Tafel wie „Hilf mir“; dann gibt es nur noch die eine Kachel.
  Widget? _buildDirectTutorEntry() {
    final lesson = lessonFor(_taskInstance);
    if (lesson == null) return null;
    return _helpWay(
      key: const ValueKey('principle-preview'),
      icon: Icons.auto_stories_rounded,
      label: _wrongCount > 0
          ? 'Mit LUMO an der Tafel üben'
          : 'LUMO erklärt · ${lesson.topic}',
      hint: 'Lumo zeigt ein Beispiel',
      onPressed: () => _openBoardWindow(lesson: true),
    );
  }

  /// „Lumos Hilfe“: alle Hilfen einer Aufgabe in einem Feld und in fester
  /// Reihenfolge – Tafel, Beispiel, Nachhilfe, Anfassen, Fragen; darunter
  /// Lumos Stimme und aufklappbar die weiteren Hilfen.
  Widget _coachControls({required bool window}) {
    const outline = BorderSide(color: Color(0xFF73D4ED));
    Widget action(String label, IconData icon, VoidCallback onPressed,
            {Key? key}) =>
        OutlinedButton.icon(
          key: key,
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: Colors.white,
            backgroundColor: const Color(0xFF12366A),
            side: outline,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
          icon: Icon(icon, size: 22),
          label: Text(label),
        );
    final settings = widget.appState.state.settings;
    final active = !_answered && !_tutoringExplaining;
    final entries = !_answered && !window && !_sessionFinished;
    final arithmetic = active ? NachhilfeAufgabe.ausTask(_taskInstance) : null;
    final subject =
        active && arithmetic == null ? FachAufgabe.ausTask(_task) : null;
    final example = entries ? _buildDirectTutorEntry() : null;
    // Umfang und Flächeninhalt haben ihre eigene Holo-Stunde.
    final shape = active && arithmetic == null && subject == null
        ? ShapeLesson.forModel(_taskExplanation?.model)
        : null;
    return Column(children: [
      LearningHelpChoices(
        key: ValueKey('help-choices-${_taskInstance.taskInstanceId}-$active'),
        openMore: _requestedHelpLevel > 0,
        ways: [
          if (active)
            // The board with Baby-Lumo opens here for every task.
            _helpWay(
              icon: Icons.co_present_rounded,
              label: 'Hilf mir',
              hint: 'Lumo kommt an die Tafel',
              hintKey: const ValueKey('help-board-hint'),
              hintForScreenReader: true,
              onPressed: _openBoardWindow,
              background: const Color(0xFF12366A),
              foreground: Colors.white,
              hintColor: const Color(0xFFBFE9F6),
              side: outline,
            ),
          if (example != null) example,
          if (arithmetic case final nachhilfe?)
            _nachhilfeEinstieg(nachhilfe)
          else if (subject case final fach?)
            _fachNachhilfeEinstieg(fach)
          else if (shape != null)
            _schrittFuerSchritt(const ValueKey('shape-lesson-open'),
                () => unawaited(_openShapeLesson(shape))),
          if (!_answered &&
              NativeLearningActivity.forTask(_taskInstance) != null)
            _helpWay(
              key: const ValueKey('adaptive-open-3d'),
              icon: Icons.view_in_ar_rounded,
              label: 'Mit Lumo in 3D ausprobieren',
              hint: 'Anfassen und selbst probieren',
              onPressed: _nativeLearningOpen
                  ? null
                  : () => unawaited(_openNativeLearning()),
            ),
          if (active && settings.microphoneEnabled)
            _helpWay(
              key: const ValueKey('learning-ask-lumo'),
              icon: _listening ? Icons.mic_off_rounded : Icons.mic_rounded,
              label: _listening ? 'Zuhören beenden' : 'Frag Lumo',
              hint: _listening ? 'Lumo hört dir gerade zu' : 'Sag Lumo deine Frage',
              onPressed: () => unawaited(_askLumo()),
              background: const Color(0xFF12366A),
              foreground: Colors.white,
              hintColor: const Color(0xFFBFE9F6),
              side: outline,
            ),
        ],
        featured: [
          // Die Zehner-Werkstatt ist von Anfang an sichtbar angeboten und
          // nicht mehr hinter drei Hinweisen und dem Tafelfenster verborgen.
          if (entries && !_placeValueWorkshopOpen && _placeValueNumber != null)
            _PlaceValueWorkshopEntry(
              number: _placeValueNumber!,
              onOpen: _openPlaceValueWorkshop,
            ),
          // Plus und Minus bis 100: mit Zehnerstangen und Würfeln selbst
          // legen, bündeln oder aufbrechen und zählen.
          if (entries && !_arithmeticWorkshopOpen && _arithmeticProblem != null)
            _ArithmeticWorkshopEntry(
              problem: _arithmeticProblem!,
              onOpen: _openArithmeticWorkshop,
            ),
        ],
        voice: [
          if (active) ...[
            action('Noch einmal', Icons.replay_rounded,
                () => _coach.request(LumoLearningAction.repeat)),
            action('Langsamer', Icons.slow_motion_video_rounded,
                () => _coach.request(LumoLearningAction.slower)),
            if (settings.voiceEnabled || _listening || _requestedHelpLevel > 0)
              action('Stopp', Icons.stop_circle_outlined,
                  () => _coach.interrupt('stop')),
          ],
        ],
        more: [
          if (active) ...[
            action('Anders erklären', Icons.swap_horiz_rounded,
                () => _coach.request(LumoLearningAction.explain)),
            action('Selbst versuchen', Icons.touch_app_outlined, () {
              final identity = _coach.identity;
              if (identity != null) _coach.tryMyself(identity);
            }, key: const ValueKey('learning-self-try')),
          ],
          OutlinedButton.icon(
            key: const ValueKey('learning-3d-workshop'),
            onPressed:
                _nativeLearningOpen ? null : () => unawaited(_open3DWorkshop()),
            icon: const Icon(Icons.view_in_ar_rounded),
            label: const Text('3D-LUMO-Werkstatt öffnen'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(48, 56),
              foregroundColor: LumoVisualTokens.cyanBright,
              side: const BorderSide(color: Color(0xFF41DCFB)),
            ),
          ),
        ],
      ),
      if (_listening)
        Semantics(
          liveRegion: true,
          child: Container(
            key: const ValueKey('learning-listening'),
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF0E4C3A),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFF6CF0B5), width: 2),
            ),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.hearing_rounded, color: Color(0xFF6CF0B5)),
              SizedBox(width: 8),
              Text('Lumo hört dir zu …',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800)),
            ]),
          ),
        ),
      if (_listenNotice != null && !_listening)
        Text(_listenNotice!,
            key: const ValueKey('learning-listen-notice'),
            style: const TextStyle(color: Colors.white, height: 1.3)),
    ]);
  }

  Widget _candidateCard() => Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF0F9FF),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF187CAD), width: 2),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Habe ich dich richtig verstanden?',
              style: TextStyle(
                  color: Color(0xFF12366A),
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text(
              'Du kannst die Antwort ändern. Erst dein Bestätigen zählt.',
              style: TextStyle(color: Color(0xFF12366A))),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('learning-answer-candidate'),
            controller: _answerCandidate,
            style: const TextStyle(color: Color(0xFF12366A), fontSize: 22),
            maxLength: 160,
            decoration: const InputDecoration(
              labelText: 'Deine Antwort',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(),
            ),
          ),
          if (_candidateNotice != null)
            Text(_candidateNotice!,
                style: const TextStyle(color: Color(0xFF633C00))),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(
              key: const ValueKey('learning-confirm-candidate'),
              onPressed: _boundCandidateConfirmation(),
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              icon: const Icon(Icons.check_rounded),
              label: const Text('Diese Antwort bestätigen'),
            ),
            TextButton(
              onPressed: () => setState(() {
                _candidateIdentity = null;
                _answerCandidate.clear();
                _candidateNotice = null;
              }),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: const Text('Verwerfen'),
            ),
          ]),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final st = widget.appState.state;
    if (_sessionFinished) {
      // Diese Anzeige verwendet ausschließlich echte Konto-/Lernwerte.
      // Keine erfundenen "+25 XP" oder vorgetäuschten Freischaltungen.
      Widget stat(IconData icon, String label, String value, Color accent) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [Color(0xEE154886), Color(0xEE081D43)]),
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: accent.withValues(alpha: .65)),
            boxShadow: [
              BoxShadow(color: accent.withValues(alpha: .16), blurRadius: 15)
            ],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: accent, size: 27),
            const SizedBox(height: 6),
            Text(value,
                style: const TextStyle(
                    fontFamily: 'Nunito',
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 21)),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontFamily: 'Nunito',
                    color: LumoVisualTokens.muted,
                    fontWeight: FontWeight.w800,
                    fontSize: 11)),
          ]),
        );
      }

      final header = LumoGlassCard(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 17),
        radius: 25,
        child: Column(children: [
          Row(children: [
            LumoCharacter(
              pose: LumoDesignFoxPose.cheer,
              size: 112,
              controller: _lumo,
              reduceMotion:
                  st.settings.reduceAnimations || st.settings.calmMode,
              onTap: _lumo.cheer,
            ),
            const SizedBox(width: 6),
            const Expanded(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Einheit beendet',
                    style: TextStyle(
                        fontFamily: 'Nunito',
                        color: LumoVisualTokens.cyanBright,
                        fontWeight: FontWeight.w900,
                        fontSize: 13)),
                SizedBox(height: 4),
                Text('Lektion abgeschlossen!',
                    style: TextStyle(
                        fontFamily: 'Nunito',
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 24)),
                SizedBox(height: 4),
                Text('Das hast du heute geschafft:',
                    style: TextStyle(
                        fontFamily: 'Nunito',
                        color: LumoVisualTokens.muted,
                        fontWeight: FontWeight.w700,
                        fontSize: 12)),
              ],
            )),
          ]),
          const SizedBox(height: 10),
          Text(
              _sessionDone == 1
                  ? 'Du hast 1 Aufgabe bearbeitet.'
                  : 'Du hast $_sessionDone Aufgaben bearbeitet.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontFamily: 'Nunito',
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 14)),
          const SizedBox(height: 10),
          _SessionEvidenceSummary(
            alone: _sessionAlone,
            together: _sessionTogether,
            twinWins: _sessionTwinWins,
          ),
          const SizedBox(height: 15),
          Row(children: [
            Expanded(
                child: stat(Icons.star_rounded, 'Sterne gesamt',
                    st.stars.toString(), LumoVisualTokens.gold)),
            const SizedBox(width: 8),
            Expanded(
                child: stat(Icons.bolt_rounded, 'XP gesamt', st.xp.toString(),
                    LumoVisualTokens.cyanBright)),
            const SizedBox(width: 8),
            Expanded(
                child: stat(
                    Icons.local_fire_department_rounded,
                    'Lerntage in Folge',
                    widget.appState.learningStreakDays().toString(),
                    const Color(0xFFFFB36D))),
          ]),
          const SizedBox(height: 18),
          SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: LumoVisualTokens.cyanBright,
                  foregroundColor: LumoVisualTokens.night,
                  minimumSize: const Size(48, 56),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17)),
                ),
                onPressed: () => setState(() {
                  _sessionTaskKeys.clear();
                  _loadNextTask(resetCounter: true);
                }),
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Neue Einheit starten',
                    style: TextStyle(
                        fontFamily: 'Nunito', fontWeight: FontWeight.w900)),
              )),
          const SizedBox(height: 7),
          const Text('Du kannst im Menü auch ein anderes Thema auswählen.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'Nunito',
                  color: LumoVisualTokens.muted,
                  fontWeight: FontWeight.w700,
                  fontSize: 11)),
        ]),
      );
      // Rückblick der Nachhilfestunde: nur echte Ergebnisse dieser Stunde.
      final review = _tutoringHour
          ? LumoTutoringReviewCard(
              review: LumoTutoringReview.from(
              unit: st.unit == 'Alle'
                  ? 'dieses Thema'
                  : Curriculum.prettifyUnit(st.unit),
              alone: _sessionAlone,
              together: _sessionTogether,
              twinWins: _sessionTwinWins,
              mistakes: _errorBreakdown,
            ))
          : null;
      final tree = LumoLearningTreeCard(
        skills: widget.appState.learningSkills(),
        compact: true,
        onOpenWorld: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => LumoWeltScreen(appState: widget.appState),
          ),
        ),
      );
      return LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth >= 760;
        return Center(
            child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 950),
            child: wide
                ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                        child: Column(children: [
                      header,
                      if (review != null) ...[
                        const SizedBox(height: 13),
                        review,
                      ],
                    ])),
                    const SizedBox(width: 15),
                    Expanded(child: tree),
                  ])
                : Column(children: [
                    header,
                    if (review != null) ...[
                      const SizedBox(height: 13),
                      review,
                    ],
                    const SizedBox(height: 13),
                    tree,
                  ]),
          ),
        ));
      });
    }
    if (_roundBreak) {
      final rounds = SessionRounds.count(_plannedQuestions);
      final round = SessionRounds.roundOf(_questionNum, _plannedQuestions);
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: LumoGlassCard(
              key: const ValueKey('round-break'),
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
              radius: 25,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                LumoCharacter(
                  pose: LumoDesignFoxPose.cheer,
                  size: 104,
                  controller: _lumo,
                  reduceMotion:
                      st.settings.reduceAnimations || st.settings.calmMode,
                  onTap: _lumo.cheer,
                ),
                const SizedBox(height: 8),
                Text('Runde $round von $rounds geschafft!',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontFamily: 'Nunito',
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 23)),
                const SizedBox(height: 8),
                const Text(
                    'Zehn Aufgaben sind fertig. Du kannst weitermachen oder '
                    'für heute aufhören. Ich merke mir die Stelle.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontFamily: 'Nunito',
                        color: LumoVisualTokens.muted,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        height: 1.35)),
                const SizedBox(height: 14),
                LumoRoundSurprise(
                    key: ValueKey('round-surprise-$round'),
                    index: _surpriseOffset + round),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('round-continue'),
                    style: FilledButton.styleFrom(
                      backgroundColor: LumoVisualTokens.cyanBright,
                      foregroundColor: LumoVisualTokens.night,
                      minimumSize: const Size(48, 56),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(17)),
                    ),
                    onPressed: _continueAfterRound,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text('Weiter mit Runde ${round + 1}',
                        style: const TextStyle(
                            fontFamily: 'Nunito', fontWeight: FontWeight.w900)),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const ValueKey('round-stop'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 56),
                      side: const BorderSide(color: Color(0xFF73D4ED)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(17)),
                    ),
                    onPressed: _stopAfterRound,
                    icon: const Icon(Icons.nightlight_round),
                    label: const Text('Für heute aufhören',
                        style: TextStyle(
                            fontFamily: 'Nunito', fontWeight: FontWeight.w900)),
                  ),
                ),
              ]),
            ),
          ),
        ),
      );
    }
    final title = _experienceTitle;
    final experienceSubtitle = _experienceSubtitle;
    // prettifyUnit setzt Umlaute in Code-stabilen Unit-Namen wieder ein
    // (z.B. 'Rechenhaeuser' -> 'Rechenhäuser') ohne die internen Keys
    // zu aendern, die als Lookup in template-Maps weiter funktionieren.
    final unitDisplay =
        st.unit == 'Alle' ? 'alle Themen' : Curriculum.prettifyUnit(st.unit);
    final chip = st.subject == 'Alle'
        ? 'Klasse ${st.grade} • adaptiv'
        : '${st.subject} • $unitDisplay';
    final progressTitle = !_allowHelp
        ? 'Klasse $_taskGrade • ${st.subject == 'Alle' ? 'alle Fächer' : st.subject}'
        : st.subject == 'Mathematik'
            ? 'Mathe-Abenteuer • $unitDisplay'
            : chip;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 560;
        // Stack mit Confetti-Overlay: bei richtigen Antworten regnet es
        // physikalisch korrektes Konfetti (Newton-Schwerkraft + Luftwiderstand)
        // ueber den gesamten Inhalt.
        final actors = LumoActorLibrary.shared.value;
        // Neue Karten verschieben die Aufgabe: Lumo prüft danach seinen Platz.
        if (actors != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _stage.layoutChanged();
          });
        }
        final window = _inBoardWindow && _allowHelp && !_answered;
        final board = !_boardOpen ? const SizedBox.shrink() : TaskTutorBoard(
          key: ValueKey('task-tutor-board-${_taskInstance.taskInstanceId}'),
          task: _taskInstance,
          frame: _boardFrame,
          sharedHint: _boardIsHint || window,
          hintMethod: _hilfeTitel,
          quiet: st.settings.reduceAnimations || st.settings.calmMode ||
              !_foreground || !_routeVisible || MediaQuery.disableAnimationsOf(context),
          voice: st.settings.voiceEnabled && identical(_voice, LumoVoice.instance) ? _voice : null,
          ownsVoice: _ownsBoardVoice,
          onRepeat: () => _repeatCurrentStep(slower: true),
          onNext: _requestTaskHelp,
          onClose: _closeBoard,
          workspace: window ? _workspace : null,
          startLesson: _startLesson,
          lastWrong: int.tryParse((_lastGivenAnswer ?? '').trim()),
          onModelSpeech: window ? (text, slow) async {
            if (!_inBoardWindow || !_allowHelp || _answered) return;
            await _speakTutorHint(text, slower: slow, explainAvailability: slow);
          } : null,
          onStopModel: () {
            _startLesson = false;
            unawaited(_cancelCoachMedia(rebuild: false, discardCandidate: false));
          },
          onQuestion: window ? _chooseBoardQuestion : null,
          question: _boardQuestion,
          speechNotice: _boardSpeechNotice?.taskId == _taskInstance.taskInstanceId
              ? _boardSpeechNotice?.message
              : null,
        );
        return PopScope(
          canPop: !window,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && window) _closeBoard();
          },
          child: Stack(
          children: [
            ExcludeFocus(excluding: window, child: LumoStageScope(
              targets: _stage.targets,
              child: NotificationListener<ScrollNotification>(
                onNotification: (_) {
                  _stage.layoutChanged();
                  return false;
                },
                child: SingleChildScrollView(
                  // Unten Platz für Lumos Standardplatz bzw. seinen Fuchs-Knopf,
                  // damit er keine Antwort verdeckt.
                  padding: EdgeInsets.fromLTRB(
                      compact ? 14 : 26,
                      compact ? 10 : 26,
                      compact ? 14 : 26,
                      actors == null ? 80 : (compact ? 140 : 156)),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 840),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (_candidateIdentity != null)
                            LumoStageTarget(
                                key: _candidateCardKey, id: 'answer-candidate',
                                kind: LumoStageRegionKind.control,
                                child: _candidateCard()),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: 'Nunito',
                                        fontSize: 28,
                                        fontWeight: FontWeight.w900,
                                        color: LumoVisualTokens.white,
                                        height: 1.05,
                                        shadows: [
                                          Shadow(
                                              color: Color(0x88000000),
                                              blurRadius: 8)
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      experienceSubtitle,
                                      style: const TextStyle(
                                        fontFamily: 'Nunito',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w900,
                                        color: LumoVisualTokens.cyanBright,
                                        height: 1.3,
                                        shadows: [
                                          Shadow(
                                              color: Color(0xCC000000),
                                              blurRadius: 8)
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      _welcomeForKind,
                                      style: const TextStyle(
                                        fontFamily: 'Nunito',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: LumoVisualTokens.muted,
                                        height: 1.25,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Vorlesen: runder Glasknopf wie in den Zielbildern.
                              Material(
                                color: const Color(0xFF1E6FD9),
                                shape: const CircleBorder(
                                    side: BorderSide(
                                        color: LumoVisualTokens.cyanBright)),
                                child: IconButton(
                                  tooltip: 'Aufgabe vorlesen',
                                  icon: const Icon(Icons.volume_up_rounded,
                                      color: Colors.white, size: 24),
                                  onPressed: () {
                                    unawaited(_speakTutorHint(
                                      _allowHelp && !_answered && _wrongCount > 0
                                          ? LumoTaskNarration.retry(_task.prompt,
                                              unit: _task.unit, attempt: _wrongCount)
                                          : _currentTaskSpeech,
                                      explainAvailability: true,
                                      taskReading: true,
                                    ));
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (_tutoringHour) ...[
                            LumoTutoringPhaseBar(phase: _tutoringPhase),
                            const SizedBox(height: 10),
                          ],
                          _LessonProgressRow(
                            currentStep: _questionNum,
                            totalSteps: _totalQuestions,
                            streak: _streak.count,
                            roundLabel: SessionRounds.applies(_plannedQuestions)
                                ? 'Runde ${SessionRounds.roundOf(_questionNum, _plannedQuestions)} '
                                    'von ${SessionRounds.count(_plannedQuestions)}'
                                : null,
                            subject: progressTitle,
                            avatar: LumoBabyLessonAvatar(
                              key: const ValueKey('lesson-lumo'),
                              taskId: _taskInstance.taskInstanceId,
                              controller: _lumo,
                              listening: _listening,
                              explaining: !_answered &&
                                  ((_showHelp && _tutorHint != null) ||
                                      _workspaceMethod != null),
                              reduceMotion: st.settings.reduceAnimations ||
                                  st.settings.calmMode,
                              voice: st.settings.voiceEnabled &&
                                      identical(_voice, LumoVoice.instance)
                                  ? _voice
                                  : null,
                              ownsPlayback: () =>
                                  _routeVisible &&
                                  _foreground &&
                                  !_nativeLearningOpen &&
                                  _voiceRequest != null &&
                                  _voice.playbackRequestRevision ==
                                      _voiceRequest,
                            ),
                            reduceMotion: st.settings.reduceAnimations ||
                                st.settings.calmMode ||
                                MediaQuery.disableAnimationsOf(context),
                          ),
                          const SizedBox(height: 12),
                          if (_allowHelp)
                            LumoStageTarget(
                              id: 'coach-controls',
                              kind: LumoStageRegionKind.control,
                              child: _coachControls(window: window),
                            ),
                          if (_showHelp && _rechentricks != null) ...[
                            const SizedBox(height: 14),
                            RechentricksMentorCard(explanation: _rechentricks!),
                          ],
                          // The worked solution already is the offered help.
                          if (_allowHelp &&
                              !_answered &&
                              !_guided &&
                              _tutorCoordinator.shouldOffer) ...[
                            const SizedBox(height: 14),
                            LumoStageTarget(
                                id: 'tutor-offer',
                                kind: LumoStageRegionKind.control,
                                child: LumoTutorOfferCard(
                                  reduceMotion: st.settings.reduceAnimations ||
                                      st.settings.calmMode,
                                  onAccept: _requestTaskHelp,
                                  onDecline: () {
                                    setState(() => LumoCompanionRequests
                                        .instance
                                        .recordLearningEvent(
                                            LumoLearningEventKind.hintDeclined,
                                            context: _publishedTaskContext));
                                  },
                                )),
                          ],
                          if (widget.appState.tutorSaveError != null) ...[
                            Text(widget.appState.tutorSaveError!,
                                style: const TextStyle(color: Colors.white)),
                            TextButton(
                                onPressed: () => unawaited(
                                    widget.appState.flushTutorEvidence()),
                                style: TextButton.styleFrom(
                                    minimumSize: const Size(48, 48)),
                                child:
                                    const Text('Lernschritt erneut speichern')),
                          ],
                          if (_showHelp && _tutorHint != null && !_boardIsHint && !window) ...[
                            const SizedBox(height: 14),
                            LumoStageTarget(
                                id: 'tutor-hint',
                                kind: LumoStageRegionKind.control,
                                child: LumoTutorHintCard(
                                  text: _tutorHint!,
                                  methode: _hilfeTitel,
                                  reduceMotion: st.settings.reduceAnimations ||
                                      st.settings.calmMode,
                                  onSpeak: () => unawaited(_speakTutorHint(
                                      _tutorHint!,
                                      explainAvailability: true)),
                                )),
                          ],
                          // After choosing three explicit help steps, let the
                          // child count actual tens instead of merely rereading
                          // the explanation. No rewards or automatic answers.
                          if (_allowHelp &&
                              !_answered &&
                              _requestedHelpLevel > 0 &&
                              _placeValueLesson != null) ...[
                            const SizedBox(height: 14),
                            LumoLearningSceneCard(
                                key: ValueKey(
                                    'scene-${_taskInstance.taskInstanceId}'),
                                appState: widget.appState,
                                scope: _publishedTaskContext!.tutorScope,
                                number: _placeValueLesson!.sourceNumber,
                                requestedHelpLevel: _requestedHelpLevel,
                                requestSerial: _sceneRequestSerial,
                                reduceMotion: st.settings.reduceAnimations ||
                                    st.settings.calmMode,
                                onDifferentTask: () =>
                                    setState(() => _loadNextTask()),
                                onMethodChosen: (method) {
                                  if (!_allowHelp || _answered) return;
                                  _placeValueLesson?.markTransferHelp();
                                  setState(() {
                                    _sceneMethod = method;
                                    _requestedHelpLevel = math.max(
                                        _requestedHelpLevel,
                                        (method.index + 1).clamp(1, 3));
                                  });
                                  _publishTaskContext();
                                  LumoCompanionRequests.instance
                                      .recordLearningEvent(
                                          LumoLearningEventKind.hintRequested,
                                          context: _publishedTaskContext);
                                }),
                          ],
                          if (_sceneCompletionError != null) ...[
                            Text(_sceneCompletionError!,
                                style: const TextStyle(color: Colors.white)),
                            TextButton(
                                onPressed: () =>
                                    unawaited(_saveSceneCompletion()),
                                style: TextButton.styleFrom(
                                    minimumSize: const Size(48, 48)),
                                child:
                                    const Text('Lernschritt erneut speichern')),
                          ],
                          if (_placeValueWorkshopOpen) ...[
                            SizedBox(key: _placeValuePosition, height: 14),
                            LumoPlaceValueWorkshop(
                              key: ValueKey(
                                  'lumo-place-value-${_taskInstance.taskInstanceId}'),
                              number: _placeValueNumber!,
                              lesson: _placeValueLesson,
                              onTransferChecked: (result) {
                                if (!_allowHelp || result.proof == null) return;
                                if (_tutorCoordinator
                                        .checkSceneTransfer(result.proof!) ==
                                    null) {
                                  return;
                                }
                                _pendingSceneCompletion = result.proof;
                                _pendingSceneMethod = _sceneMethod;
                                unawaited(_saveSceneCompletion());
                              },
                              reduceMotion: st.settings.reduceAnimations ||
                                  st.settings.calmMode,
                              sounds: st.settings.soundEnabled,
                            ),
                          ],
                          if (_arithmeticWorkshopOpen) ...[
                            SizedBox(
                                key: _arithmeticWorkshopPosition, height: 14),
                            LumoArithmeticWorkshop(
                              key: ValueKey(
                                  'lumo-arithmetic-${_taskInstance.taskInstanceId}'),
                              problem: _arithmeticProblem!,
                              onSpeak: (text) =>
                                  unawaited(_speakTutorHint(text, automatic: true)),
                              onClose: () => setState(
                                  () => _arithmeticWorkshopTaskId = null),
                              reduceMotion: st.settings.reduceAnimations ||
                                  st.settings.calmMode,
                            ),
                          ],
                          if (_allowHelp && _showHelp && !_answered)
                            ArithmeticTaskAid(
                              task: _taskInstance,
                              showExtended: _requestedHelpLevel > 0,
                              lastWrongAnswer:
                                  int.tryParse((_lastGivenAnswer ?? '').trim()),
                              reduceMotion: st.settings.reduceAnimations ||
                                  st.settings.calmMode,
                            ),
                          // KI-Hilfe-Button: nur sichtbar wenn aiProxyEnabled.
                          // Heinz wollte KI in alle Bereiche integrieren - wenn aktiviert.
                          if (_allowHelp &&
                              !_answered &&
                              !_tutoringExplaining) ...[
                            if (_aiHelpLoading)
                              const Text('Lumo prüft einen weiteren Hinweis …',
                                  style: TextStyle(color: Colors.white)),
                          ],
                          if (_aiHelpReply != null) ...[
                            const SizedBox(height: 12),
                            _AiHelpBubble(
                              text: _aiHelpReply!,
                              onSpeak: () {
                                unawaited(
                                  _playOwnedVoice(
                                    _aiHelpReply!,
                                    style: VoiceStyle.explain,
                                  ),
                                );
                              },
                            ),
                          ],
                          if (_resumedAtRound > 1 &&
                              _questionNum ==
                                  (_resumedAtRound - 1) * SessionRounds.size +
                                      1) ...[
                            const SizedBox(height: 12),
                            Text(
                              'Runde ${_resumedAtRound - 1} hast du schon '
                              'geschafft. Du machst bei Runde $_resumedAtRound '
                              'weiter.',
                              key: const ValueKey('round-resume-notice'),
                              style: const TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: LumoVisualTokens.cyanBright,
                                height: 1.3,
                              ),
                            ),
                          ],
                          if (_isTwin && !_answered) ...[
                            const SizedBox(height: 12),
                            const LumoTwinTaskBanner(),
                          ],
                          const SizedBox(height: 12),
                          if (_boardOpen && _allowHelp && !_answered && !window) ...[
                            const SizedBox(height: 10),
                            KeyedSubtree(key: _boardPosition, child: board),
                          ],
                          // Keyed: cards above and below come and go with an
                          // answer. Without the key the task would be rebuilt
                          // from scratch and forget which answer was tapped.
                          if (_tutoringHour &&
                              _tutoringPhase == LumoTutoringPhase.explain)
                            LumoStageTarget(
                              id: 'tutoring-explain',
                              child: LumoTutoringExplainCard(
                                unit: Curriculum.prettifyUnit(_task.unit),
                                steps: _tutoringExplainSteps,
                                illustration: _tutoringIllustration,
                                quiet: st.settings.reduceAnimations || st.settings.calmMode,
                                voice: st.settings.voiceEnabled ? _voice : null,
                                ownsVoice: _ownsBoardVoice,
                                onEnter: st.settings.voiceEnabled && !st.settings.calmMode
                                    ? (step) => unawaited(_speakTutorHint(step)) : null,
                                onSpeak: st.settings.voiceEnabled
                                    ? (step) => unawaited(_speakTutorHint(
                                        step,
                                        explainAvailability: true))
                                    : null,
                                onOpenPictureCourse: switch (
                                    GuidedLessonCatalog.schoolIntroduction(
                                        subject: _task.subject,
                                        unit: _task.unit,
                                        grade: st.grade)) {
                                  final GuidedLesson lesson => () => unawaited(
                                      _openTutoringPictureCourse(lesson)),
                                  null => null,
                                },
                                onContinue: _finishTutoringExplanation,
                              ),
                            )
                          else
                            KeyedSubtree(
                              key: const ValueKey('learning-task-switcher'),
                              child: Semantics(
                                key: ValueKey(_taskInstance.taskInstanceId),
                                label: 'Aktuelle Lernaufgabe',
                                child: AdaptiveTaskRenderer(
                                  key: const ValueKey('learning-task'),
                                  task: _taskInstance,
                                  allowRetry: _allowHelp,
                                  offerLearningWayTransfer: _allowHelp,
                                  onWorkshopContinue: _nextQuestion,
                                  workshopVoice: _foreground && _routeVisible && st.settings.voiceEnabled ? _voice : null,
                                  animatePrompt: true,
                                  onInteraction: _workspaceChanged,
                                  requestedHelpLevel:
                                      _showHelp ? _requestedHelpLevel : 0,
                                  reduceMotion: st.settings.reduceAnimations ||
                                      st.settings.calmMode ||
                                      !_foreground,
                                  slow: _slow,
                                  activeObjectId: _boardOpen && _allowHelp && !_answered ? _boardFrame.objectId : _activeObjectId,
                                  guided: _guided,
                                  feedback: _answered
                                      ? null
                                      : _guided
                                          ? LumoWorkedSolutionCard(
                                              key: _feedbackKey,
                                              steps: _workedSteps,
                                              callToAction: _guidedCallToAction,
                                              nudge: _guidedNudge,
                                            )
                                          : _mistakeMessage != null
                                              ? LumoMistakeFeedbackCard(
                                                  key: _feedbackKey,
                                                  message: _mistakeMessage!,
                                                  recognised:
                                                      _mistakeRecognised,
                                                  hint: _taskHints
                                                      .explain(_task, level: 1),
                                                  hintVisible:
                                                      _mistakeHintShown,
                                                  onShowHint: _showMistakeHint,
                                                )
                                              : null,
                                  onAnswered: _answerAdaptive,
                                  onWritingSubmitted: _answerWriting,
                                  onWritingPraise: _speakWritingPraise,
                                  onShapeTraced: _answerShapeTrace,
                                  // Methodenwechsel auch beim Tipp in der
                                  // Aufgabe; nie in Tests/Schularbeiten.
                                  nextHelp: _allowHelp
                                      ? () {
                                          final v = _naechsteHilfe();
                                          return (v.titel, v.text);
                                        }
                                      : null,
                                ),
                              ),
                            ),
                          if (_answered && _lastCorrect != null) ...[
                            const SizedBox(height: 22),
                            LumoStageTarget(
                                id: 'explanation',
                                kind: LumoStageRegionKind.control,
                                child: _ExplanationCard(
                                  correct: _lastCorrect!,
                                  explanation: _task.explanation,
                                  correctAnswer: _visibleAnswer,
                                  rewardDelta: _lastRewardDelta,
                                  feedback: _lastFeedback,
                                  praise: _lastCorrect! && _lastFeedback != null
                                      ? _praiseFor(_lastFeedback!,
                                          alone: _lastSolvedAlone ?? false)
                                      : null,
                                  solvedAlone: _lastSolvedAlone,
                                  wrongMessage: _lastCorrect!
                                      ? null
                                      : _wrongTestMessage(
                                          const ErrorDetective().analyze(
                                          subject: _task.subject,
                                          prompt: _task.prompt,
                                          correctAnswer:
                                              '${_taskInstance.correctAnswer}',
                                          givenAnswer: _lastGivenAnswer ?? '',
                                        )),
                                  solutionSteps: _lastCorrect!
                                      ? const <String>[]
                                      : _buildWorkedSteps(),
                                  onNext: _nextQuestion,
                                )),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            )),
            if (actors != null && !window)
              Positioned.fill(
                child: LumoActorStage(
                  key: const ValueKey('lumo-actor-stage'),
                  controller: _stage,
                  library: actors,
                  character: _lumo,
                  voice: _voice,
                  reduceMotion: st.settings.reduceAnimations ||
                      st.settings.calmMode ||
                      MediaQuery.disableAnimationsOf(context),
                  offerHelp: _allowHelp &&
                      !_answered &&
                      !_guided &&
                      _tutorCoordinator.shouldOffer,
                  onAcceptOffer: _requestTaskHelp,
                  listening: _listening,
                  onTapLumo: () =>
                      LumoCompanionRequests.instance.requestCompanionMenu(),
                ),
              ),
            if (window) ...[
              ModalBarrier(color: Colors.black54, dismissible: true,
                  semanticsLabel: 'Tafel schließen', onDismiss: _closeBoard),
              Dialog(
                insetPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                backgroundColor: const Color(0xff183c3b),
                clipBehavior: Clip.antiAlias,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: board,
                ),
              ),
            ],
            // Konfetti-Layer: feuert bei jeder richtigen Antwort.
            if (_answered &&
                !st.settings.reduceAnimations &&
                !st.settings.calmMode)
              Positioned.fill(
                child: LumoConfettiBurst(trigger: _confettiTrigger),
              ),
            // Turbo-Serie: kurz oben, verdeckt keine Antwort und tippt nichts.
            if (_streakBurst != null && !window)
              Positioned(
                top: 10,
                left: 12,
                right: 12,
                child: IgnorePointer(
                  child: Center(
                    child: LumoStreakBurst(
                      count: _streakBurst!,
                      reduceMotion: st.settings.reduceAnimations ||
                          st.settings.calmMode ||
                          MediaQuery.disableAnimationsOf(context),
                    ),
                  ),
                ),
              ),
          ],
        ));
      },
    );
  }
}

/// 3D-Lernkarte mit Lumo-Fuchs der von Station zu Station huepft.
/// Inspiriert von Golf-Apps und Duolingo - Heinz' Toechter sehen
/// ihren Fortschritt visuell als Reise auf einem Pfad.
///
/// Pfad-Layout: 8-12 Stationen entlang einer geschwungenen Kurve mit
/// Perspektive (kleinere Stationen hinten, groesser vorne).
class _LumoJourneyMap extends StatefulWidget {
  const _LumoJourneyMap({
    required this.currentStep,
    required this.totalSteps,
    required this.subject,
    required this.lastWasCorrect,
  });

  final int currentStep;
  final int totalSteps;
  final String subject;

  /// null = noch nicht beantwortet
  /// true  = Lumo huepft mit Freude-Animation
  /// false = Lumo schwankt sanft (kein Drama)
  final bool? lastWasCorrect;

  @override
  State<_LumoJourneyMap> createState() => _LumoJourneyMapState();
}

class _LumoJourneyMapState extends State<_LumoJourneyMap>
    with TickerProviderStateMixin {
  late final AnimationController _hopController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final AnimationController _idleController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);

  @override
  void didUpdateWidget(covariant _LumoJourneyMap old) {
    super.didUpdateWidget(old);
    // Wenn Lumo zur naechsten Station kommt: Hop-Animation triggern
    if (old.currentStep != widget.currentStep) {
      _hopController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _hopController.dispose();
    _idleController.dispose();
    super.dispose();
  }

  /// Liefert die x/y-Koordinaten einer Station auf dem geschwungenen Pfad.
  /// 0..1 normalisiert. Geschwungene S-Kurve fuer Tiefe-Effekt.
  Offset _stationOffset(int step, int total, double width, double height) {
    final t = (step / (total - 1).clamp(1, double.infinity)).clamp(0.0, 1.0);
    // X laeuft von links unten nach rechts oben mit S-Schwung
    final x = 0.10 + 0.80 * t + 0.12 * (math.sin(t * math.pi * 2));
    // Y: oben (hinten) bei spaeten Stationen, unten (vorne) bei fruehen
    final y = 0.85 - 0.65 * t;
    return Offset(x * width, y * height);
  }

  /// Skalierung fuer 3D-Tiefe: vorne groesser, hinten kleiner.
  double _stationScale(int step, int total) {
    final t = (step / (total - 1).clamp(1, double.infinity)).clamp(0.0, 1.0);
    return 1.0 - 0.40 * t;
  }

  /// Symbol fuer eine Station - rotiert je nach Position fuer Abwechslung.
  String _stationEmoji(int step, int total) {
    if (step == total - 1) return '🏆'; // Ziel
    const symbols = [
      '🌟',
      '🎯',
      '🎨',
      '📚',
      '✏️',
      '🎵',
      '🌈',
      '🦋',
      '🍀',
      '⭐',
      '🎁',
    ];
    return symbols[step % symbols.length];
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.totalSteps.clamp(2, 20);
    final progress = (widget.currentStep / total).clamp(0.0, 1.0);
    final percent = (progress * 100).round();
    return Container(
      width: double.infinity,
      decoration: lumoCard(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xF00B315F), Color(0xF0061D43), Color(0xF0092A56)],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // HEADER mit Fortschritt
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [LumoColors.orange, LumoColors.orangeLight],
                  ),
                  borderRadius: BorderRadius.circular(LumoRadius.pill),
                  boxShadow: [
                    BoxShadow(
                      color: LumoColors.orange.withOpacity(.32),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  'Station ${widget.currentStep}',
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: .3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'von $total',
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: LumoVisualTokens.muted,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xCC0B2D5B),
                  borderRadius: BorderRadius.circular(LumoRadius.pill),
                  border: Border.all(
                    color: LumoVisualTokens.cyan.withOpacity(.38),
                    width: 1.2,
                  ),
                ),
                child: Text(
                  '$percent%',
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: LumoColors.orange,
                    letterSpacing: .2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // SUBJECT-CHIP klein und subtil
          Text(
            widget.subject,
            style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: LumoVisualTokens.muted,
              letterSpacing: .3,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),
          // 3D-PFAD mit Lumo
          AspectRatio(
            aspectRatio: 2.4,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final w = constraints.maxWidth;
                final h = constraints.maxHeight;
                return ClipRRect(
                  borderRadius: BorderRadius.circular(LumoRadius.lg),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFF0B3B67), // holografischer Himmel
                          Color(0xFF061A3E), // dunkler Lernpfad
                        ],
                      ),
                    ),
                    child: AnimatedBuilder(
                      animation: Listenable.merge([
                        _hopController,
                        _idleController,
                      ]),
                      builder: (context, _) => CustomPaint(
                        painter: _JourneyPainter(
                          total: total,
                          currentStep: widget.currentStep,
                          hopProgress: _hopController.value,
                          idlePulse: _idleController.value,
                          stationOffset: _stationOffset,
                          stationScale: _stationScale,
                          stationEmoji: _stationEmoji,
                          lastWasCorrect: widget.lastWasCorrect,
                        ),
                        size: Size(w, h),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          // Progress-Balken als zusaetzliche Lese-Hilfe
          Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(LumoRadius.pill),
                child: TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 480),
                  curve: Curves.easeOutCubic,
                  tween: Tween<double>(begin: 0.0, end: progress),
                  builder: (context, animatedProgress, _) =>
                      LinearProgressIndicator(
                    value: animatedProgress,
                    minHeight: 6,
                    color: LumoColors.orange,
                    backgroundColor: LumoColors.orange.withOpacity(.14),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// CustomPainter fuer die 3D-Lernreise.
/// Zeichnet:
///   - Geschwungenen Pfad (gepunktet bis aktuelle Station, danach gestrichelt)
///   - Stationen als Kreise mit Schatten und Symbol
///   - Lumo-Fuchs an der aktuellen Position mit Hop-Bewegung
class _JourneyPainter extends CustomPainter {
  _JourneyPainter({
    required this.total,
    required this.currentStep,
    required this.hopProgress,
    required this.idlePulse,
    required this.stationOffset,
    required this.stationScale,
    required this.stationEmoji,
    required this.lastWasCorrect,
  });

  final int total;
  final int currentStep;
  final double hopProgress;
  final double idlePulse;
  final Offset Function(int, int, double, double) stationOffset;
  final double Function(int, int) stationScale;
  final String Function(int, int) stationEmoji;
  final bool? lastWasCorrect;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // PFAD ZEICHNEN - geschwungene Linie zwischen allen Stationen
    final pathDone = Path();
    final pathTodo = Path();
    Offset? prev;
    for (var i = 0; i < total; i++) {
      final pos = stationOffset(i, total, w, h);
      if (i == 0) {
        pathDone.moveTo(pos.dx, pos.dy);
        pathTodo.moveTo(pos.dx, pos.dy);
      } else {
        // Bezier-Kurve fuer weichen Schwung
        final ctrl = Offset(
          (prev!.dx + pos.dx) / 2,
          (prev.dy + pos.dy) / 2 + 8,
        );
        if (i < currentStep) {
          pathDone.quadraticBezierTo(ctrl.dx, ctrl.dy, pos.dx, pos.dy);
        }
        if (i >= currentStep - 1) {
          pathTodo.quadraticBezierTo(ctrl.dx, ctrl.dy, pos.dx, pos.dy);
        }
      }
      prev = pos;
    }

    // Done-Pfad: dick und orange
    final donePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        colors: [Color(0xFFFF7A2F), Color(0xFFFFB800)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(pathDone, donePaint);

    // Todo-Pfad: gestrichelt und blass
    final todoPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFF7A2F).withOpacity(.30);
    _drawDashedPath(canvas, pathTodo, todoPaint);

    // STATIONEN ZEICHNEN
    for (var i = 0; i < total; i++) {
      final pos = stationOffset(i, total, w, h);
      final scale = stationScale(i, total);
      final isPast = i < currentStep - 1;
      final isCurrent = i == currentStep - 1;
      final isFuture = i >= currentStep;
      final isFinal = i == total - 1;
      final r = (isFinal ? 22 : 16) * scale;

      // Schatten unter Station
      canvas.drawCircle(
        pos.translate(0, r * 0.8),
        r * 0.7,
        Paint()..color = Colors.black.withOpacity(.10),
      );

      // Station-Kreis
      Color fillColor;
      if (isPast) {
        fillColor = const Color(0xFF22C55E); // Mint - geschafft
      } else if (isCurrent) {
        fillColor = const Color(0xFFFF7A2F); // Orange - aktiv
      } else {
        fillColor = Colors.white;
      }
      canvas.drawCircle(pos, r, Paint()..color = fillColor);
      // Border
      canvas.drawCircle(
        pos,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = isPast
              ? const Color(0xFF15803D)
              : isCurrent
                  ? const Color(0xFFC2410C)
                  : const Color(0xFFFCD34D),
      );

      // Pulse fuer current
      if (isCurrent) {
        final pulse = 1.0 + idlePulse * 0.30;
        canvas.drawCircle(
          pos,
          r * pulse,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..color = const Color(
              0xFFFF7A2F,
            ).withOpacity(.40 * (1 - idlePulse)),
        );
      }

      // Symbol
      final symbol = isPast
          ? '✓'
          : isFinal && isFuture
              ? '🏆'
              : stationEmoji(i, total);
      final tp = TextPainter(
        text: TextSpan(
          text: symbol,
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: r * 1.0,
            fontWeight: FontWeight.w900,
            color: isPast ? Colors.white : Colors.black,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, pos.translate(-tp.width / 2, -tp.height / 2));
    }

    // LUMO-FUCHS an aktueller Position mit Hop-Animation
    final lumoStation = (currentStep - 1).clamp(0, total - 1);
    final lumoBase = stationOffset(lumoStation, total, w, h);
    // Hop: parabel-foermige Bewegung nach oben waehrend hopProgress 0 -> 1
    final hopHeight = lastWasCorrect == false
        ? 4.0 // bei falsch nur leichtes Schwanken
        : 18.0;
    final hopY = -4 * hopHeight * hopProgress * (1 - hopProgress);
    // Idle wackeln: leichte Bewegung wenn nicht gerade gehoppt wird
    final idleY = hopProgress > 0.95 || hopProgress < 0.05
        ? math.sin(idlePulse * math.pi * 2) * 1.5
        : 0.0;
    final lumoPos = lumoBase.translate(0, hopY + idleY - 22);
    // Lumo-Schatten
    canvas.drawCircle(
      lumoBase.translate(0, -2),
      11,
      Paint()..color = Colors.black.withOpacity(.18 - hopProgress * .12),
    );
    // Lumo selbst (Fuchs-Emoji)
    final lumoTp = TextPainter(
      text: const TextSpan(text: '🦊', style: TextStyle(fontSize: 28)),
      textDirection: TextDirection.ltr,
    )..layout();
    lumoTp.paint(
      canvas,
      lumoPos.translate(-lumoTp.width / 2, -lumoTp.height / 2),
    );
  }

  void _drawDashedPath(Canvas canvas, Path path, Paint paint) {
    const dashLen = 6.0;
    const gapLen = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashLen).clamp(0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + gapLen;
      }
    }
  }

  @override
  bool shouldRepaint(_JourneyPainter old) =>
      old.currentStep != currentStep ||
      old.hopProgress != hopProgress ||
      old.idlePulse != idlePulse ||
      old.lastWasCorrect != lastWasCorrect;
}

class _ExplanationCard extends StatefulWidget {
  const _ExplanationCard({
    required this.correct,
    required this.explanation,
    required this.correctAnswer,
    required this.onNext,
    this.rewardDelta,
    this.feedback,
    this.praise,
    this.solvedAlone,
    this.wrongMessage,
    this.solutionSteps = const <String>[],
  });

  final bool correct;
  final String explanation;
  final String correctAnswer;
  final VoidCallback onNext;
  final RewardDelta? rewardDelta;
  final LumoFeedbackTurn? feedback;

  /// What actually happened: solved alone, or solved together.
  final ({String title, String message})? praise;
  final bool? solvedAlone;

  /// Tests and schoolwork: what went wrong, and the way to the right answer.
  final String? wrongMessage;
  final List<String> solutionSteps;

  @override
  State<_ExplanationCard> createState() => _ExplanationCardState();
}

class _ExplanationCardState extends State<_ExplanationCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 540),
  )..forward();

  late final Animation<double> _scale = Tween<double>(
    begin: .92,
    end: 1.0,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutQuart,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reward = widget.rewardDelta;
    final fb = widget.feedback;
    final correct = widget.correct;
    final reason = widget.explanation.trim();
    final hasReason =
        reason.isNotEmpty && !reason.startsWith('Lumo erklärt dir');
    return FadeTransition(
      opacity: _fade,
      child: ScaleTransition(
        scale: _scale,
        alignment: Alignment.topCenter,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(LumoRadius.xl),
            gradient: correct
                ? LumoGradients.successFresh
                : LumoGradients.peachComfort,
            border: Border.all(
              color:
                  (correct ? const Color(0xFF22C55E) : const Color(0xFFF59E0B))
                      .withOpacity(.32),
              width: 1.4,
            ),
            boxShadow: correct
                ? LumoShadow.success
                : LumoShadow.help(const Color(0xFFFB923C)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(LumoRadius.xl),
            child: Stack(
              children: [
                // Dekorativer Glow oben rechts
                Positioned(
                  top: -50,
                  right: -40,
                  child: IgnorePointer(
                    ignoring: true,
                    child: Container(
                      width: 180,
                      height: 180,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            (correct
                                    ? const Color(0xFF34D399)
                                    : const Color(0xFFFB923C))
                                .withOpacity(.32),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                // Konfetti-Sterne dezent bei Erfolg
                if (correct) ...const [
                  Positioned(
                    top: 14,
                    right: 70,
                    child: Text('✨', style: TextStyle(fontSize: 14)),
                  ),
                  Positioned(
                    top: 38,
                    right: 24,
                    child: Text('⭐', style: TextStyle(fontSize: 16)),
                  ),
                  Positioned(
                    top: 62,
                    right: 56,
                    child: Text('✨', style: TextStyle(fontSize: 12)),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: RadialGradient(
                                colors: [
                                  Colors.white,
                                  (correct
                                      ? const Color(0xFFD1FAE5)
                                      : const Color(0xFFFEF3C7)),
                                ],
                                radius: .9,
                              ),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: (correct
                                          ? const Color(0xFF34D399)
                                          : const Color(0xFFF59E0B))
                                      .withOpacity(.32),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Text(
                              correct ? '🎉' : '💪',
                              style: const TextStyle(fontSize: 24),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              widget.praise?.title ??
                                  (correct
                                      ? fb?.title ?? 'Richtig gelöst!'
                                      : 'Schau dir den Weg an'),
                              style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                color: correct
                                    ? const Color(0xFF14532D)
                                    : const Color(0xFF78350F),
                                height: 1.15,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.praise?.message ??
                            (correct
                                ? fb?.cardMessage ?? widget.explanation
                                : widget.wrongMessage ?? widget.explanation),
                        key: const ValueKey('explanation-message'),
                        style: LumoTextStyles.body.copyWith(
                          color: correct
                              ? const Color(0xFF166534)
                              : const Color(0xFF92400E),
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      // A right answer is confirmed with the reason it is
                      // right, not with a tip drawn from a list.
                      if (correct)
                        _LearningTipBox(
                          text: hasReason
                              ? 'Darum stimmt es: $reason'
                              : fb?.learningTip ?? widget.explanation,
                          correct: true,
                        ),
                      if (!correct) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xCC0B2D5B),
                            borderRadius: BorderRadius.circular(LumoRadius.sm),
                            border: Border.all(
                              color: const Color(0xFFF59E0B).withOpacity(.42),
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Text(
                                '✓',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Color(0xFF15803D),
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Richtige Antwort: ${widget.correctAnswer}',
                                  style: const TextStyle(
                                    fontFamily: 'Nunito',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFFFFD39A),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (widget.solutionSteps.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          _SolutionWhyBox(steps: widget.solutionSteps),
                        ],
                      ],
                      if (reward != null) ...[
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (widget.solvedAlone != null)
                              _InfoPill(
                                  text: widget.solvedAlone!
                                      ? 'Allein gelöst'
                                      : 'Gemeinsam gelöst'),
                            if (reward.stars > 0)
                              _InfoPill(
                                  text: reward.stars == 1
                                      ? '+1 Stern'
                                      : '+${reward.stars} Sterne'),
                            if (reward.xp > 0)
                              _InfoPill(text: '+${reward.xp} XP'),
                            if (!correct)
                              const _InfoPill(text: 'Kein Stern geht verloren'),
                            if (fb?.badgeLabel != null)
                              _InfoPill(text: fb!.badgeLabel!),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: GestureDetector(
                          onTap: widget.onNext,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 13,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  LumoColors.orange,
                                  LumoColors.orangeLight,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(
                                LumoRadius.pill,
                              ),
                              boxShadow: LumoShadow.pill,
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Weiter',
                                  style: TextStyle(
                                    fontFamily: 'Nunito',
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(width: 6),
                                Text(
                                  '→',
                                  style: TextStyle(
                                    fontFamily: 'Nunito',
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Why the right answer is right: the way to it in short steps.
class _SolutionWhyBox extends StatelessWidget {
  const _SolutionWhyBox({required this.steps});

  final List<String> steps;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('solution-why-box'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xCC0B2D5B),
        borderRadius: BorderRadius.circular(LumoRadius.md),
        border: Border.all(color: const Color(0xFFF59E0B).withOpacity(.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'So kommst du darauf:',
            style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: Color(0xFFFFD39A),
            ),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${i + 1}.',
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFFD39A),
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      steps[i],
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: LumoVisualTokens.white,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The real result of a session: how many tasks were solved alone, how many
/// together, and how many mistakes were mastered on their return.
class _SessionEvidenceSummary extends StatelessWidget {
  const _SessionEvidenceSummary({
    required this.alone,
    required this.together,
    required this.twinWins,
  });

  final int alone;
  final int together;
  final int twinWins;

  @override
  Widget build(BuildContext context) {
    Widget line(IconData icon, Color color, String text, {Key? key}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text,
                  key: key,
                  style: const TextStyle(
                      fontFamily: 'Nunito',
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      height: 1.3)),
            ),
          ]),
        );
    String tasks(int n) => n == 1 ? '1 Aufgabe' : '$n Aufgaben';
    return Container(
      key: const ValueKey('session-evidence-summary'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xCC0B2D5B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: LumoVisualTokens.cyan.withValues(alpha: .45)),
      ),
      child: Column(children: [
        line(Icons.emoji_objects_rounded, LumoVisualTokens.gold,
            '${tasks(alone)} allein gelöst',
            key: const ValueKey('session-alone')),
        if (together > 0)
          line(Icons.handshake_rounded, LumoVisualTokens.cyanBright,
              '${tasks(together)} gemeinsam gelöst',
              key: const ValueKey('session-together')),
        if (twinWins > 0)
          line(
              Icons.replay_circle_filled_rounded,
              const Color(0xFF5EE6B8),
              twinWins == 1
                  ? 'Eine ähnliche Aufgabe hast du beim zweiten Mal allein '
                      'geschafft.'
                  : '$twinWins ähnliche Aufgaben hast du beim zweiten Mal '
                      'allein geschafft.',
              key: const ValueKey('session-twin-wins')),
      ]),
    );
  }
}

class _LearningTipBox extends StatelessWidget {
  const _LearningTipBox({required this.text, required this.correct});

  final String text;
  final bool correct;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xCC0B2D5B),
        borderRadius: BorderRadius.circular(LumoRadius.md),
        border: Border.all(
          color: (correct ? const Color(0xFF22C55E) : const Color(0xFFF59E0B))
              .withOpacity(.22),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.psychology_rounded,
            color: correct ? const Color(0xFF22C55E) : const Color(0xFFF59E0B),
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: LumoVisualTokens.white,
                height: 1.28,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.text});
  final String text;

  /// Erkennt typische Reward-Texte und zeigt passendes Emoji vorne dran.
  /// Macht die kleinen Pillen sofort lesbar.
  String get _emoji {
    final lower = text.toLowerCase();
    if (lower.contains('stern')) return '⭐';
    if (lower.contains('xp')) return '⚡';
    if (lower.contains('können') || lower.contains('koennen')) return '📈';
    if (lower.contains('badge') || lower.contains('abzeichen')) return '🏅';
    if (lower.contains('streak')) return '🔥';
    if (lower.contains('level')) return '🎖️';
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final em = _emoji;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xE6173F6A),
            Color(0xD00A2854),
          ],
        ),
        borderRadius: BorderRadius.circular(LumoRadius.pill),
        border: Border.all(color: LumoColors.orange.withOpacity(.22)),
        boxShadow: [
          BoxShadow(
            color: LumoColors.orange.withOpacity(.12),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (em.isNotEmpty) ...[
            Text(em, style: const TextStyle(fontSize: 13)),
            const SizedBox(width: 5),
          ],
          // Long labels wrap on a narrow phone with large text.
          Flexible(
            child: Text(
              text,
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: LumoColors.ink700,
                letterSpacing: .1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Premium KI-Hilfe-Button. Sichtbar nur wenn aiProxyEnabled.
/// Hat einen pulsierenden Glow + Sparkle-Icon.
class _AiHelpButton extends StatefulWidget {
  const _AiHelpButton({
    required this.loading,
    required this.onTap,
    required this.subject,
  });

  final bool loading;
  final VoidCallback onTap;
  final String subject;

  @override
  State<_AiHelpButton> createState() => _AiHelpButtonState();
}

class _AiHelpButtonState extends State<_AiHelpButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    // Hologlass is shared across all subjects, unlike the old orange/pink
    // per-subject buttons that clashed with the blue Lumo learning world.
    const color = LumoVisualTokens.cyanBright;
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.loading ? null : widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: Container(
          key: const ValueKey('lumo-help-hologlass-button'),
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xED0C4477), Color(0xF0082852)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(LumoRadius.lg),
            border: Border.all(color: color.withOpacity(.75), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.25),
                blurRadius: 14,
                offset: const Offset(0, 6),
                spreadRadius: -2,
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.loading)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white,
                  ),
                )
              else
                const Icon(
                  Icons.auto_awesome_rounded,
                  key: ValueKey('lumo-help-sparkle'),
                  size: 20,
                  color: Colors.white,
                ),
              const SizedBox(width: 8),
              Flexible(
                child:
                    Text(widget.loading ? 'Lumo denkt nach…' : 'Lumo, hilf mir',
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.2,
                        )),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Antwort-Bubble fuer die KI-Hilfe.
/// Lila Gradient + Sparkles + Vorlese-Button.
class _AiHelpBubble extends StatelessWidget {
  const _AiHelpBubble({required this.text, required this.onSpeak});
  final String text;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xF00D3B70), Color(0xF0082149)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(LumoRadius.lg),
        border: Border.all(
            color: const Color(0xFF4EDCFF).withOpacity(.66), width: 1.4),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF37CFF9).withOpacity(0.18),
            blurRadius: 14,
            offset: const Offset(0, 5),
            spreadRadius: -3,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1B5F93), Color(0xFF0A315B)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF37CFF9).withOpacity(0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const LumoFoxPose(
                    pose: LumoDesignFoxPose.teacherStick, size: 33),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Lumo sagt:',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF81E9FF),
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              IconButton(
                onPressed: onSpeak,
                icon: const Icon(
                  Icons.volume_up_rounded,
                  size: 22,
                  color: Color(0xFF81E9FF),
                ),
                tooltip: 'Lumo vorlesen lassen',
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFFF3FAFF),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

/// Kompakter Fortschritt wie in Bild 02: „Aufgabe N / M“, Leuchtsegmente,
/// Thema und ein lebendiger Lumo, der nach jeder Antwort reagiert.
class _LessonProgressRow extends StatelessWidget {
  const _LessonProgressRow({
    required this.currentStep,
    required this.totalSteps,
    required this.streak,
    required this.subject,
    required this.avatar,
    required this.reduceMotion,
    this.roundLabel,
  });

  final int currentStep;
  final int totalSteps;

  /// Tasks in a row that were right at the first try (Turbo-Serie).
  final int streak;

  /// "Runde 2 von 3" in sessions that are split into rounds of ten. The
  /// task count itself keeps the form "Aufgabe N / M" over the whole session.
  final String? roundLabel;
  final String subject;
  final Widget avatar;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return LumoGlassCard(
      padding: const EdgeInsets.fromLTRB(14, 11, 9, 8),
      radius: 24,
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              subject,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: .25,
                color: LumoVisualTokens.cyanBright,
                shadows: [Shadow(color: Color(0x8837D2FD), blurRadius: 10)],
              ),
            ),
            const SizedBox(height: 6),
            if (roundLabel != null)
              Text(
                roundLabel!,
                key: const ValueKey('lesson-round-label'),
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: LumoVisualTokens.gold,
                ),
              ),
            Text(
              'Aufgabe $currentStep / $totalSteps',
              key: const ValueKey('lesson-progress-label'),
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: LumoVisualTokens.white,
              ),
            ),
            const SizedBox(height: 4),
            LumoLearningRide(
              currentStep: currentStep,
              totalSteps: totalSteps,
              streak: streak,
              reduceMotion: reduceMotion,
            ),
            const SizedBox(height: 6),
            Text(
              streak >= LumoLearningRide.turboFrom
                  ? 'Turbo: $streak hintereinander gleich richtig!'
                  : 'Gemeinsam Schritt für Schritt.',
              key: const ValueKey('lesson-ride-tagline'),
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: streak >= LumoLearningRide.turboFrom
                    ? LumoVisualTokens.gold
                    : LumoVisualTokens.muted,
              ),
            ),
          ]),
        ),
        const SizedBox(width: 6),
        avatar,
      ]),
    );
  }
}

/// Karte in „Lumos Hilfe“: öffnet die Rechenwerkstatt zur Aufgabe.
class _ArithmeticWorkshopEntry extends StatelessWidget {
  const _ArithmeticWorkshopEntry({required this.problem, required this.onOpen});

  final ArithmeticWorkshopProblem problem;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final verb = problem.plus ? 'dazulegen und bündeln' : 'wegnehmen und aufbrechen';
    return Semantics(
      button: true,
      label: 'Rechenwerkstatt öffnen. ${problem.label} mit Zehnerstangen und '
          'Würfeln selbst legen.',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('arithmetic-workshop-open'),
          onTap: onOpen,
          borderRadius: BorderRadius.circular(20),
          child: Ink(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF12447C), Color(0xFF0B2A57)],
              ),
              border: Border.all(color: const Color(0xFFFFD675), width: 1.6),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x55FFD675), blurRadius: 16, spreadRadius: -4),
              ],
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 58,
                  height: 62,
                  child: CustomPaint(
                    painter: _PlaceValueEntryPainter(
                        tens: math.min(problem.a ~/ 10, 4),
                        ones: problem.a % 10),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Mit Stangen und Würfeln rechnen',
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Lege ${problem.label} mit Lumo selbst: $verb, dann zählen.',
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 13.5,
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFBFE9F6),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.touch_app_rounded,
                    color: Color(0xFFFFD675), size: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Gut sichtbarer Einstieg in Lumos Zehner-Werkstatt bei Aufgaben mit
/// Zehnern und Einern.
class _PlaceValueWorkshopEntry extends StatelessWidget {
  const _PlaceValueWorkshopEntry({required this.number, required this.onOpen});

  final int number;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Zehner-Werkstatt öffnen. $number mit Stangen und Würfeln '
          'selbst zählen.',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('place-value-workshop-open'),
          onTap: onOpen,
          borderRadius: BorderRadius.circular(20),
          child: Ink(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF12447C), Color(0xFF0B2A57)],
              ),
              border: Border.all(color: const Color(0xFF53DDFD), width: 1.6),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x5553DDFD), blurRadius: 16, spreadRadius: -4),
              ],
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 58,
                  height: 62,
                  child: CustomPaint(
                    painter: _PlaceValueEntryPainter(
                        tens: number ~/ 10, ones: number % 10),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Lumos Zehner-Werkstatt',
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tippe die Stangen von $number an und zähle selbst.',
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 13.5,
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFBFE9F6),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.touch_app_rounded,
                    color: Color(0xFFFFD675), size: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kleine Vorschau: bis zu vier Zehnerstangen und die Einer der Zahl.
class _PlaceValueEntryPainter extends CustomPainter {
  const _PlaceValueEntryPainter({required this.tens, required this.ones});

  final int tens;
  final int ones;

  @override
  void paint(Canvas canvas, Size size) {
    final rods = tens.clamp(1, 4);
    final rodWidth = size.width / 6.2;
    final rodHeight = size.height * .68;
    final rod = Paint()..color = const Color(0xFF55D3F7);
    final line = Paint()
      ..color = const Color(0xFF0E5F92)
      ..strokeWidth = 1;
    for (var i = 0; i < rods; i++) {
      final left = i * rodWidth * 1.5;
      final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(left, 0, rodWidth, rodHeight),
          const Radius.circular(2.5));
      canvas.drawRRect(rect, rod);
      for (var k = 1; k < 10; k++) {
        final y = rodHeight * k / 10;
        canvas.drawLine(Offset(left, y), Offset(left + rodWidth, y), line);
      }
    }
    final cube = Paint()..color = const Color(0xFFFFC266);
    final side = size.width / 7.5;
    for (var i = 0; i < ones.clamp(0, 5); i++) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(i * side * 1.25, size.height - side, side, side),
              const Radius.circular(2)),
          cube);
    }
  }

  @override
  bool shouldRepaint(_PlaceValueEntryPainter old) =>
      old.tens != tens || old.ones != ones;
}
