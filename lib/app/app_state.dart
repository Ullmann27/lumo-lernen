import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/session_round_resume.dart';
import '../core/app_settings.dart';
import '../domain/games/memory_board.dart';
import '../domain/games/game_level_catalog.dart';
import '../domain/games/game_level_model.dart';
import '../features/games/logic/logic_progress_store.dart';
import '../features/games/logic/trail_progress_store.dart';
import '../features/story/stellar_crystal_progress_store.dart';
import '../core/daily_mission_repository.dart';
import '../core/learning_profile_engine.dart';
import '../core/learning_journey.dart';
import '../core/learning_attempt_id.dart';
import '../domain/learning_intelligence/scene_memory.dart';
import '../domain/learning_intelligence/lesson_scene_engine.dart';
import '../domain/learning_intelligence/learning_scene_contract.dart';
import '../core/legacy_learning_data.dart';
import '../core/lumo_cosmos.dart';
import '../core/progress_repository.dart';
import '../core/profile_repository.dart';
import '../core/recommendation_engine.dart';
import '../core/attempt_log_repository.dart';
import '../core/achievements/achievement_claim.dart';
import '../core/achievements/achievement_repository.dart';
import '../core/error_breakdown_repository.dart';
import '../core/lumo_error_log.dart';
import '../core/reward_wallet_repository.dart';
import '../core/reward_shop_repository.dart';
import '../core/lumo_room_repository.dart';
import '../core/school_repository.dart';
import '../domain/school/attempt.dart';
import '../domain/school/competency.dart';
import '../domain/rewards/reward_shop.dart';
import '../domain/room/lumo_room.dart';
import '../core/scanned_work_analysis.dart';
import '../core/settings_repository.dart';
import '../widgets/fox/lumo_companion_requests.dart';

enum LumoSection {
  home,
  learn,
  exercises,
  reading,
  games,
  tests,
  schoolwork,
  scanner,
  missions,
  progress,
  rewards,
  agent,
  profile,
  settings,
}

enum LumoMood { greet, point, celebrate, comfort, think, wave, idle }

class _PendingRewardWrite {
  const _PendingRewardWrite({
    required this.owner,
    this.stars = 0,
    this.xp = 0,
    this.cardsWon,
    this.resultId,
    this.quizMilestone = false,
  });
  final int stars;
  final int xp;
  final bool? cardsWon;
  final String? resultId;
  final bool quizMilestone;
  final Future<String?> owner;

  Future<RewardWallet> persist(RewardWalletRepository wallet) async {
    final ownerId = await owner;
    return cardsWon != null
          ? wallet.awardLumoCardsResult(won: cardsWon!, resultId: resultId, ownerId: ownerId)
          : quizMilestone
              ? wallet.awardQuizResult(resultId: resultId!, stars: stars, ownerId: ownerId)
              : resultId == null
                  ? wallet.applyRewardDelta(starsDelta: stars, xpDelta: xp, ownerId: ownerId)
                  : wallet.awardGameResult(resultId: resultId!, stars: stars, xp: xp, ownerId: ownerId);
  }
}

enum LumoSessionKind { quickPractice, exerciseSet, test, schoolwork, tutoring }

class LumoSessionState {
  LumoSessionState({
    this.section = LumoSection.home,
    this.childName = 'Lena',
    this.grade = 1,
    this.subject = 'Alle',
    this.unit = 'Alle',
    this.stars = 0,
    this.xp = 0,
    this.lastGrade = 0,
    this.mood = LumoMood.greet,
    this.lumoMessage = 'Hallo!\nWomit wollen wir\nheute lernen?',
    this.practiceErrors = 0,
    this.solved = const {},
    this.weakSkills = const {},
    this.settings = const AppSettings(),
    this.learningRecommendationText,
    this.learningRecommendationSubject,
    this.learningRecommendationUnit,
    this.sessionKind = LumoSessionKind.quickPractice,
    this.testLevel = 0,
    this.lastScanAnalysis,
  });

  LumoSection section;
  String childName;
  int grade;
  String subject;
  String unit;
  int stars;
  int xp;
  int lastGrade;
  LumoMood mood;
  String lumoMessage;
  int practiceErrors;
  Map<String, int> solved;
  Map<String, int> weakSkills;
  AppSettings settings;
  String? learningRecommendationText;
  String? learningRecommendationSubject;
  String? learningRecommendationUnit;
  LumoSessionKind sessionKind;

  /// Schwierigkeit eines Tests: -1 leicht (Aufgaben eine Klasse darunter),
  /// 0 mittel (eigene Klasse), 1 schwer (eine Klasse darüber).
  int testLevel;
  ScannedWorkAnalysis? lastScanAnalysis;

  int get level => xp ~/ 400 + 1;
  int get levelXpPercent => ((xp % 400) / 4).round().clamp(0, 100);
  int get progressPercent =>
      ((solved.values.fold(0, (a, b) => a + b) / 30) * 100).round().clamp(
            0,
            100,
          );

  LumoSessionState copyWith({
    LumoSection? section,
    String? childName,
    int? grade,
    String? subject,
    String? unit,
    int? stars,
    int? xp,
    int? lastGrade,
    LumoMood? mood,
    String? lumoMessage,
    int? practiceErrors,
    Map<String, int>? solved,
    Map<String, int>? weakSkills,
    AppSettings? settings,
    String? learningRecommendationText,
    String? learningRecommendationSubject,
    String? learningRecommendationUnit,
    LumoSessionKind? sessionKind,
    int? testLevel,
    ScannedWorkAnalysis? lastScanAnalysis,
  }) =>
      LumoSessionState(
        section: section ?? this.section,
        childName: childName ?? this.childName,
        grade: grade ?? this.grade,
        subject: subject ?? this.subject,
        unit: unit ?? this.unit,
        stars: stars ?? this.stars,
        xp: xp ?? this.xp,
        lastGrade: lastGrade ?? this.lastGrade,
        mood: mood ?? this.mood,
        lumoMessage: lumoMessage ?? this.lumoMessage,
        practiceErrors: practiceErrors ?? this.practiceErrors,
        solved: solved ?? this.solved,
        weakSkills: weakSkills ?? this.weakSkills,
        settings: settings ?? this.settings,
        learningRecommendationText:
            learningRecommendationText ?? this.learningRecommendationText,
        learningRecommendationSubject:
            learningRecommendationSubject ?? this.learningRecommendationSubject,
        learningRecommendationUnit:
            learningRecommendationUnit ?? this.learningRecommendationUnit,
        sessionKind: sessionKind ?? this.sessionKind,
        testLevel: testLevel ?? this.testLevel,
        lastScanAnalysis: lastScanAnalysis ?? this.lastScanAnalysis,
      );
}

/// An accepted learning action keeps this owner through every asynchronous
/// write. A selection change invalidates UI continuations, not its ownership.
class LearningProfileLease {
  LearningProfileLease._(
    this._session,
    this.generation,
    this._resetEpoch,
    this._sessionEpoch,
    this.logStudentId,
  );

  final _LearningSession _session;
  final int generation;
  final int _resetEpoch;
  final int _sessionEpoch;
  final String logStudentId;
  String get studentId => _session.studentId;
  LearningProfileEngine get profile => _session.profile;
  CosmosWorld get cosmos => _session.cosmos;
}

class _PendingMissionAnswer {
  _PendingMissionAnswer(this.taskId, this.subject);
  final String taskId;
  final String subject;
  bool schoolSaved = false;
}

class _LearningSession {
  _LearningSession(this.studentId, this.profile, {required this.local})
      : cosmos = CosmosWorld(studentId: studentId);
  final String studentId;
  final bool local;
  final LearningProfileEngine profile;
  final CosmosWorld cosmos;
  final Queue<_PendingMissionAnswer> pendingMissionAnswers = Queue();
  Future<void>? missionDrain;
  final Queue<({String subject, String unit, LearningEvidence evidence})>
      tutorPending = Queue();
  Future<void>? tutorDrain;
  String? tutorError;
  int epoch = 0;
}

/// An accepted module action keeps its original selection across storage
/// retries and reserves that child's destination until the action settles.
class LearningProfileAction {
  LearningProfileAction._(this._app)
      : _generation = _app._profileGeneration,
        _resetEpoch = _app._learningResetEpoch,
        _selection = _app.school.activeStudentId(),
        _selectionKnown = _app.school.hasLoadedSelection,
        _schoolStudentId = _app.school.cachedActiveStudentId;

  final LumoAppState _app;
  final int _generation;
  final int _resetEpoch;
  Future<String?>? _selection;
  bool _selectionKnown;
  String? _schoolStudentId;
  LearningProfileLease? _lease;
  Future<LearningProfileLease>? _resolving;
  bool _closed = false;

  bool get invalidated =>
      _closed ||
      _app._resetting ||
      _resetEpoch != _app._learningResetEpoch ||
      (_lease != null && !_app.canUseLearningLease(_lease!)) ||
      (!_selectionKnown &&
          _selection == null &&
          _generation != _app._profileGeneration);

  bool _mayBelongTo(String id) => _lease != null
      ? _lease!.studentId == id
      : !_selectionKnown || _schoolStudentId == null || _schoolStudentId == id;

  Future<LearningProfileLease> resolve() {
    if (invalidated) {
      return Future.error(StateError('Learning action was reset'));
    }
    if (_lease != null) return Future.value(_lease);
    return _resolving ??= _app._trackLearning(_resolve());
  }

  Future<LearningProfileLease> _resolve() async {
    try {
      if (!_selectionKnown) {
        try {
          _schoolStudentId =
              await (_selection ??= _app.school.activeStudentId());
          _selectionKnown = true;
        } catch (_) {
          _selection = null;
          rethrow;
        }
      }
      final lease = await _app._captureLearningProfile(
        Future.value(_schoolStudentId),
        _generation,
        _resetEpoch,
      );
      if (invalidated) throw StateError('Learning action was reset');
      _lease = lease;
      return lease;
    } finally {
      // A failed local-ID/platform read may be retried, without selecting the
      // child who happened to become visible during the failed write.
      _resolving = null;
    }
  }

  void close() {
    _closed = true;
    _app._learningActions.remove(this);
  }
}

class LumoAppState extends ChangeNotifier {
  bool _openMarbleWorkshop = false;
  void requestMarbleWorkshop() => _openMarbleWorkshop = true;
  bool takeMarbleWorkshop() {
    final requested = _openMarbleWorkshop;
    _openMarbleWorkshop = false;
    return requested && state.grade == 1 && state.subject == 'Mathematik' &&
        state.unit == 'Plus bis 10' && state.sessionKind == LumoSessionKind.quickPractice;
  }

  LumoAppState(
      {RewardWalletRepository? walletRepository,
      LearningProfileEngine? learningProfile,
      LearningProfileEngine Function(String studentId)? learningProfileFactory,
      DailyMissionRepository Function(String studentId)? dailyMissionFactory,
      AttemptLogRepository? attemptLog})
      : _walletRepository = walletRepository ?? RewardWalletRepository.instance,
        _learningProfile = learningProfile ?? LearningProfileEngine(),
        _learningProfileFactory = learningProfileFactory,
        _dailyMissionFactory = dailyMissionFactory,
        attemptLog = attemptLog ?? AttemptLogRepository() {
    _localProfileSeed = _learningProfile;
    school.addListener(_schoolSelectionChanged);
  }

  /// Aufgabenprotokoll des Kindes (Grundlage für Lernbericht und Lehrerbereich).
  final AttemptLogRepository attemptLog;

  /// Schulstruktur (Klassen, Gruppen, Aufgaben) und das Kind dieses Geräts.
  final SchoolRepository school = SchoolRepository();
  int _attemptSerial = 0;

  final RewardWalletRepository _walletRepository;
  LumoSessionState _state = LumoSessionState();
  LumoSessionState get state => _state;

  LearningProfileEngine _learningProfile;
  late LearningProfileEngine _localProfileSeed;
  final LearningProfileEngine Function(String)? _learningProfileFactory;
  final DailyMissionRepository Function(String)? _dailyMissionFactory;
  final Map<String, DailyMissionRepository> _dailyMissionRepositories = {};
  DailyMissionSnapshot? _dailyMission;
  String? _dailyMissionError;

  DailyMissionSnapshot? get dailyMission => _dailyMission;
  String? get dailyMissionError => _dailyMissionError;

  /// A presentation/access decision, never a native authorization token.
  /// Call loadDailyMission immediately before a game start to refresh the day.
  bool get canPlayToday =>
      !_state.settings.requireDailyMissionForGames ||
      (!_resetting &&
          _dailyMissionError == null &&
          _dailyMission?.isComplete == true &&
          _dailyMission?.clockUncertain == false);

  DailyMissionRepository _missionRepository(LearningProfileLease owner) =>
      _dailyMissionRepositories.putIfAbsent(
          owner.studentId,
          () =>
              _dailyMissionFactory?.call(owner.studentId) ??
              DailyMissionRepository(studentId: owner.studentId));

  Future<void> loadDailyMission() {
    if (_disposed || _resetting) return Future<void>.value();
    final generation = _profileGeneration;
    final source = captureLearningProfile();
    return _trackLearning(() async {
      LearningProfileLease? owner;
      try {
        owner = await source;
        if (!canUseLearningLease(owner)) return;
        _installLearningLease(owner);
        if (owner._session.pendingMissionAnswers
            .any((answer) => !answer.schoolSaved)) {
          await flushLearningProgress(lease: owner);
        } else {
          await _flushDailyMission(owner);
        }
        final snapshot = await _missionRepository(owner)
            .load(tasksPerStation: _state.settings.missionTasksPerStation);
        if (isCurrentLearningLease(owner)) {
          _dailyMission = snapshot;
          _dailyMissionError = null;
          _safeNotify();
        }
      } catch (_) {
        if ((owner != null && isCurrentLearningLease(owner)) ||
            (owner == null && !_disposed && generation == _profileGeneration)) {
          _dailyMissionError = 'Deine Tagesmission konnte nicht sicher '
              'gespeichert oder geladen werden. Bitte versuche es erneut.';
          _safeNotify();
        }
      }
    }());
  }

  Future<void> _flushDailyMission(LearningProfileLease owner) {
    final session = owner._session;
    return session.missionDrain ??= () async {
      while (session.pendingMissionAnswers.isNotEmpty &&
          canUseLearningLease(owner)) {
        final answer = session.pendingMissionAnswers.first;
        if (!answer.schoolSaved) return;
        final snapshot = await _missionRepository(owner).recordAnswer(
          taskId: answer.taskId,
          subject: answer.subject,
          correct: true,
          tasksPerStation: _state.settings.missionTasksPerStation,
        );
        session.pendingMissionAnswers.removeFirst();
        if (isCurrentLearningLease(owner)) {
          _dailyMission = snapshot;
          _dailyMissionError = null;
        }
      }
    }()
        .whenComplete(() => session.missionDrain = null);
  }

  final LegacyLearningDataRepository legacyLearningData =
      LegacyLearningDataRepository();
  final Map<String, _LearningSession> _learningSessions = {};
  final Set<Future<dynamic>> _learningOperations = {};
  final Set<LearningProfileAction> _learningActions = {};
  final Set<String> _resolvingLegacy = {};
  _LearningSession? _activeLearningSession;
  int _learningResetEpoch = 0;

  final ScannedWorkAnalysisEngine _scanAnalysis =
      const ScannedWorkAnalysisEngine();
  bool _learningProfileLoaded = false;
  bool _disposed = false;
  bool _resetting = false;
  bool _backupBusy = false;
  int _profileGeneration = 0;
  bool _settingsLoaded = false;
  Future<void>? _settingsLoad;

  bool get settingsLoaded => _settingsLoaded;
  int get profileGeneration => _profileGeneration;
  bool get resetting => _resetting;
  bool get backupBusy => _backupBusy;

  Future<void> ensureSettingsLoaded() => _settingsLoad ??= _loadSettings();

  Future<void> _loadSettings() async {
    final generation = _profileGeneration;
    final settings = await SettingsRepository.load();
    if (_disposed || generation != _profileGeneration) return;
    _settingsLoaded = true;
    updateSettings(settings);
    try {
      final wallet = await _walletRepository.load();
      if (_disposed || generation != _profileGeneration) return;
      _lumoCardsWinStreak = wallet.lumoCardsWinStreak;
      _safeNotify();
    } catch (_) {
      // A rewards read failure must not block the parent's explicit settings.
    }
  }

  Future<void> _pendingRewards = Future<void>.value();
  Future<void>? _rewardDrain;
  final _rewardWrites = Queue<_PendingRewardWrite>();
  String? _rewardSaveError;

  String? get rewardSaveError => _rewardSaveError;
  bool get hasPendingRewards => _rewardWrites.isNotEmpty;

  Future<void> flushRewards() {
    if (_rewardDrain != null) return _rewardDrain!;
    if (_rewardWrites.isNotEmpty) return _beginRewardDrain();
    return _pendingRewards;
  }

  Future<void> retryRewards() => flushRewards();

  Future<String?> _rewardOwner([LearningProfileLease? lease]) {
    if (lease != null) return Future.value(lease.studentId);
    // Capture the selection now. A later profile switch must never adopt a
    // reward which was already accepted for another child. An unreadable owner
    // keeps the real wallet credit, without inventing achievement attribution.
    return captureLearningProfile().then<String?>((owner) => owner.studentId,
        onError: (Object _, StackTrace __) => null);
  }

  void _persistRewards({int stars = 0, int xp = 0, LearningProfileLease? lease}) {
    if (stars == 0 && xp == 0) return;
    _rewardWrites.add(_PendingRewardWrite(stars: stars, xp: xp, owner: _rewardOwner(lease)));
    _beginRewardDrain();
  }

  Future<void> _beginRewardDrain() {
    if (_rewardDrain != null) return _rewardDrain!;
    final pending = _drainRewardWrites();
    _rewardDrain = pending;
    _pendingRewards = pending;
    // Void UI callers have an error handler, while flush/retry callers still
    // receive the original failure and cannot acknowledge an unsaved reward.
    unawaited(pending.then<void>((_) {
      _rewardDrain = null;
    }, onError: (Object _, StackTrace __) {
      _rewardDrain = null;
    }));
    return pending;
  }

  Future<void> _drainRewardWrites() async {
    try {
      do {
        while (_rewardWrites.isNotEmpty) {
          final wallet = await _rewardWrites.first.persist(_walletRepository);
          _rewardWrites.removeFirst();
          _lumoCardsWinStreak = wallet.lumoCardsWinStreak;
        }
        final saved = _walletRepository.snapshot;
        final hadError = _rewardSaveError != null;
        _rewardSaveError = null;
        _state = _state.copyWith(
          stars: saved.stars,
          xp: saved.xp,
          lumoMessage: hadError
              ? 'Deine Sterne sind jetzt gespeichert. Weiter geht’s!'
              : _state.lumoMessage,
        );
        _safeNotify();
        // A listener may award another lesson while refreshing its UI. That
        // reward belongs to this flush too, rather than waiting for another one.
      } while (_rewardWrites.isNotEmpty);
    } catch (_) {
      _rewardSaveError = 'Deine Sterne warten noch aufs Speichern. '
          'Sobald dein Gerät wieder speichern kann, versuchen wir es erneut.';
      _state = _state.copyWith(
          lumoMessage: _rewardSaveError, mood: LumoMood.comfort);
      _safeNotify();
      rethrow;
    }
  }

  int get weeklyProgressPercent {
    final daily = learningProfileDailyMap();
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day - now.weekday + 1);
    final goal = _state.settings.dailyGoal;
    var completed = 0;
    for (var offset = 0; offset < 7; offset++) {
      final day = DateTime(monday.year, monday.month, monday.day + offset);
      final key =
          '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      completed += (daily[key] ?? 0).clamp(0, goal);
    }
    return (completed * 100 / (goal * 7)).round();
  }

  LearningProfileEngine get learningProfile => _learningProfile;
  bool get learningProfileLoaded => _learningProfileLoaded;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  /// Belohne Sterne (z.B. nach Mini-Spiel / Kart-Lauf).
  /// Stoesst notifyListeners aus damit HUD/Dashboard sich aktualisieren.
  /// Schreibt sofort in die persistente RewardWallet -> bleibt nach Neustart.
  void addStars(int delta) {
    if (_disposed || _resetting || delta == 0) return;
    _state = _state.copyWith(stars: (_state.stars + delta).clamp(0, 999999));
    _persistRewards(stars: delta);
    _safeNotify();
  }

  /// Belohne XP nach erfolgreichem Mini-Spiel / Kart-Lauf.
  /// Schreibt sofort in die persistente RewardWallet.
  void addXp(int delta) {
    if (_disposed || _resetting || delta == 0) return;
    final newXp = (_state.xp + delta).clamp(0, 9999999);
    _state = _state.copyWith(xp: newXp);
    _persistRewards(xp: delta);
    _safeNotify();
  }

  /// Books a game reward's stars and XP in one persisted wallet transaction.
  void addRewards({required int stars, required int xp, LearningProfileLease? lease}) {
    if (_disposed || _resetting || (stars == 0 && xp == 0) ||
        (lease != null && !canUseLearningLease(lease))) {
      return;
    }
    _state = _state.copyWith(
      stars: (_state.stars + stars).clamp(0, 999999),
      xp: (_state.xp + xp).clamp(0, 9999999),
    );
    _persistRewards(stars: stars, xp: xp, lease: lease);
    _safeNotify();
  }

  /// Beim App-Start aufgerufen: laedt die Wallet und schreibt
  /// Sterne/XP in den State zurueck.
  Future<void> hydrateFromWallet() async {
    if (_disposed || _resetting) return;
    final generation = _profileGeneration;
    try {
      while (!_disposed && generation == _profileGeneration) {
        final pending = flushRewards();
        await pending;
        final wallet = await _walletRepository.load();
        if (_disposed || generation != _profileGeneration) return;
        // Rewards can arrive while disk loading is in progress. Only install
        // a snapshot once every reward queued during that load is persisted.
        if (!identical(pending, _pendingRewards)) continue;
        _state = _state.copyWith(stars: wallet.stars, xp: wallet.xp);
        _lumoCardsWinStreak = wallet.lumoCardsWinStreak;
        _safeNotify();
        return;
      }
    } catch (_) {
      // Wallet-Fehler ist nicht App-kritisch
    }
  }

  _LearningSession _sessionFor(String studentId, {required bool local}) =>
      _learningSessions.putIfAbsent(
        studentId,
        () => _LearningSession(
          studentId,
          _learningProfileFactory?.call(studentId) ??
              (local
                  ? _localProfileSeed
                  : LearningProfileEngine(
                      repository: ProgressRepository(studentId: studentId),
                    )),
          local: local,
        ),
      );

  /// Starts identity capture synchronously, before the caller's first await.
  Future<LearningProfileLease> captureLearningProfile() {
    final selected = school.activeStudentId();
    final generation = _profileGeneration;
    final epoch = _learningResetEpoch;
    return _trackLearning(_captureLearningProfile(selected, generation, epoch));
  }

  LearningProfileAction beginLearningAction() {
    final action = LearningProfileAction._(this);
    _learningActions.add(action);
    return action;
  }

  Future<LearningProfileLease> _captureLearningProfile(
    Future<String?> selected,
    int generation,
    int epoch,
  ) async {
    final schoolId = await selected;
    final id = schoolId ?? await legacyLearningData.localStudentId();
    if (_resolvingLegacy.contains(id)) {
      throw LegacyLearningDataException('assignment-busy');
    }
    final session = _sessionFor(id, local: schoolId == null);
    return LearningProfileLease._(
      session,
      generation,
      epoch,
      session.epoch,
      schoolId ?? 'self',
    );
  }

  bool canUseLearningLease(LearningProfileLease lease) =>
      !_resetting &&
      lease._resetEpoch == _learningResetEpoch &&
      lease._sessionEpoch == lease._session.epoch &&
      !_resolvingLegacy.contains(lease.studentId);

  bool isCurrentLearningLease(LearningProfileLease lease) =>
      !_disposed &&
      canUseLearningLease(lease) &&
      lease.generation == _profileGeneration &&
      identical(_activeLearningSession, lease._session);

  /// Journal I/O participates in the same drain as backups and full resets.
  /// A pending operation keeps its captured owner; no new write may start
  /// while a backup or reset is freezing storage.
  Future<T> runJournalStorage<T>(
      LearningProfileLease lease, Future<T> Function() operation) {
    if (_disposed || _resetting || _backupBusy ||
        !canUseLearningLease(lease) ||
        lease.generation != _profileGeneration ||
        school.cachedActiveStudentId !=
            (lease.logStudentId == 'self' ? null : lease.studentId)) {
      return Future<T>.error(StateError('Journalprofil nicht verfügbar.'));
    }
    return _trackLearning(Future<T>.sync(operation));
  }

  /// Profile-owned story I/O must drain before backup/reset, just like journals.
  Future<T> runStellarStorage<T>(
      LearningProfileLease lease, Future<T> Function() operation) {
    if (_backupBusy || !isCurrentLearningLease(lease) ||
        school.cachedActiveStudentId !=
            (lease.logStudentId == 'self' ? null : lease.studentId)) {
      return Future<T>.error(StateError('Abenteuerprofil nicht verfügbar.'));
    }
    return _trackLearning(Future<T>.sync(operation));
  }

  Future<T> _trackLearning<T>(Future<T> operation) {
    _learningOperations.add(operation);
    unawaited(
      operation.then<void>(
        (_) => _learningOperations.remove(operation),
        onError: (Object _, StackTrace __) {
          _learningOperations.remove(operation);
        },
      ),
    );
    return operation;
  }

  Future<void> _drainLearningOperations() async {
    while (_learningOperations.isNotEmpty) {
      final pending = List<Future<dynamic>>.of(_learningOperations);
      await Future.wait(
        pending.map(
          (operation) => operation.then<void>(
            (_) {},
            onError: (Object _, StackTrace __) {},
          ),
        ),
      );
    }
  }

  void _clearLearningDisplay() {
    final requests = LumoCompanionRequests.instance;
    requests.tutor.activateProfile(_profileGeneration);
    if (requests.taskContext.value?.profileGeneration != _profileGeneration) {
      requests.clearLearningScope();
    }
    _state = _state.copyWith(
      solved: {},
      weakSkills: {},
      practiceErrors: 0,
      lastGrade: 0,
    );
    _state.learningRecommendationText = null;
    _state.learningRecommendationSubject = null;
    _state.learningRecommendationUnit = null;
    _state.lastScanAnalysis = null;
    _dailyMission = null;
    _dailyMissionError = null;
  }

  void _schoolSelectionChanged() {
    if (_disposed || _resetting) return;
    _profileGeneration++;
    _activeLearningSession = null;
    _learningProfileLoaded = false;
    final selected = school.cachedActiveStudentId;
    _learningProfile = selected == null
        ? _localProfileSeed
        : _sessionFor(selected, local: false).profile;
    _clearLearningDisplay();
    _safeNotify();
    unawaited(loadLearningProfile());
  }

  void _installLearningLease(LearningProfileLease lease) {
    if (_disposed ||
        !canUseLearningLease(lease) ||
        lease.generation != _profileGeneration) {
      return;
    }
    if (!identical(_activeLearningSession, lease._session)) {
      _clearLearningDisplay();
    }
    _activeLearningSession = lease._session;
    _learningProfile = lease.profile;
    _learningProfileLoaded = lease.profile.isLoaded;
  }

  Future<void> prepareLearningLease(LearningProfileLease lease) =>
      _trackLearning(_prepareLearningLease(lease));

  Future<void> _prepareLearningLease(LearningProfileLease lease) async {
    if (!canUseLearningLease(lease)) {
      throw StateError('Learning profile was reset or is being assigned');
    }
    _installLearningLease(lease);
    await lease.profile.load();
    if (isCurrentLearningLease(lease)) {
      _learningProfileLoaded = true;
      _syncLearningRecommendation();
      _safeNotify();
    }
  }

  Future<void> loadLearningProfile() {
    if (_disposed || _resetting) return Future<void>.value();
    final lease = captureLearningProfile();
    return _trackLearning(_loadActiveLearningProfile(lease));
  }

  Future<void> _loadActiveLearningProfile(
    Future<LearningProfileLease> source,
  ) async {
    LearningProfileLease? lease;
    try {
      lease = await source;
      await _prepareLearningLease(lease);
      try {
        await lease.profile.loadJourney();
        await lease.profile.loadSceneMemory();
      } catch (_) {
        lease._session.tutorError =
            'Dein Lernweg konnte noch nicht geladen werden.';
      }
      if (isCurrentLearningLease(lease)) _safeNotify();
    } catch (_) {
      if (_disposed ||
          (lease != null && lease.generation != _profileGeneration)) {
        return;
      }
      _state = _state.copyWith(
        mood: LumoMood.comfort,
        lumoMessage: 'Ich starte sicher.\nGleich geht es weiter.',
      );
      _safeNotify();
    }
  }

  /// Accepted independent error evidence retains its actual profile owner.
  /// Diagnostic storage is optional; the canonical answer log remains separate.
  Future<void> recordLearningErrorType(String label) {
    if (_disposed || _resetting) return Future<void>.value();
    final source = captureLearningProfile();
    return _trackLearning(() async {
      try {
        final owner = await source;
        if (!canUseLearningLease(owner)) return;
        await const ErrorBreakdownRepository().incrementForProfile(
            owner.studentId, label,
            mayWrite: () => canUseLearningLease(owner));
      } catch (_) {
        // A diagnostic failure must not manufacture evidence or replace an
        // existing, potentially damaged record. Answer persistence is separate.
      }
    }());
  }

  Future<void> recordLearningAnswer({
    required String subject,
    required String unit,
    required bool correct,
    bool hintUsed = false,
    bool requireSaved = false,
    String prompt = '',
    String given = '',
    String expected = '',
    int? durationMs,
    double? score,
    LearningProfileLease? lease,
    String? taskId,
    String? check,
    String reference = '',
    String? method,
  }) {
    if (_disposed || _resetting) return Future<void>.value();
    final source = lease == null
        ? captureLearningProfile()
        : Future<LearningProfileLease>.value(lease);
    Future<void> record() async {
      LearningProfileLease? owner;
      try {
        owner = await source;
        await _prepareLearningLease(owner);
        if (!canUseLearningLease(owner)) return;
        DailyMissionSnapshot? achievementBefore;
        final achievementTaskId = taskId ?? newLearningAttemptId();
        if (const ['Mathematik', 'Deutsch', 'Englisch', 'Sachunterricht'].contains(subject)) {
          try {
            achievementBefore = await _missionRepository(owner)
                .load(tasksPerStation: _state.settings.missionTasksPerStation);
          } catch (_) {
            // Missing badge evidence must not block a real school answer.
          }
        }
        if (correct && taskId != null) {
          owner._session.pendingMissionAnswers
              .add(_PendingMissionAnswer(taskId, subject));
        }
        try {
          await owner.profile.recordAnswer(
            subject: subject,
            unit: unit,
            isCorrect: correct,
            hintUsed: hintUsed,
          );
          // The serialized school write also includes earlier accepted work
          // for this owner, including a previous failed-save attempt.
          for (final pending in owner._session.pendingMissionAnswers) {
            pending.schoolSaved = true;
          }
        } finally {
          // A failed progress write is retried without counting again. Keep
          // this accepted attempt's original owner in its log during retry.
          await _logAttempt(
            studentId: owner.logStudentId,
            subject: subject,
            unit: unit,
            correct: correct,
            hintUsed: hintUsed,
            prompt: prompt,
            given: given,
            expected: expected,
            durationMs: durationMs,
            score: score,
            check: check,
            reference: reference,
            method: method,
          );
        }
        // Only an explicit identity from an assessed task can enter a mission.
        // Legacy callers keep their school progress without invented evidence.
        if (correct && taskId != null) {
          try {
            await _flushDailyMission(owner);
          } catch (_) {
            if (isCurrentLearningLease(owner)) {
              _dailyMissionError = 'Deine Tagesmission wartet noch aufs '
                  'Speichern. Bitte versuche es erneut.';
              _safeNotify();
            }
            rethrow;
          }
        }
        if (achievementBefore != null && unsavedAttempts == 0 && canUseLearningLease(owner)) {
          try {
            final after = await _missionRepository(owner)
                .load(tasksPerStation: _state.settings.missionTasksPerStation);
            final attempts = await attemptLog.load(studentId: owner.logStudentId);
            final hasWrongToday = attempts.any((attempt) {
              final at = attempt.at.toLocal();
              final day = '${at.year}-${at.month.toString().padLeft(2, '0')}-'
                  '${at.day.toString().padLeft(2, '0')}';
              return !attempt.correct && day == after.dayKey &&
                  const ['Mathematik', 'Deutsch', 'Englisch', 'Sachunterricht']
                      .contains(attempt.subject);
            });
            await AchievementRepository(studentId: owner.studentId,
                mayWrite: () => canUseLearningLease(owner!)).recordMissionAnswer(
                    taskId: achievementTaskId, subject: subject,
                    correct: correct && !hasWrongToday,
                    before: achievementBefore, after: after);
          } catch (_) {
            // The school answer and its log are already durable. Badge failure
            // must never repeat that answer or invent an unobserved mission.
          }
        }
        if (isCurrentLearningLease(owner)) {
          _syncLearningRecommendation();
          _safeNotify();
        }
      } catch (_) {
        if (requireSaved) rethrow;
      }
    }

    return _trackLearning(record());
  }

  Future<void> grantCosmosReward({
    required String subjectId,
    required bool isMath,
    required bool isPerfect,
    LearningProfileLease? lease,
    bool requireSaved = false,
  }) {
    if (_disposed || _resetting) return Future<void>.value();
    final source = lease == null
        ? captureLearningProfile()
        : Future<LearningProfileLease>.value(lease);
    Future<void> grant() async {
      LearningProfileLease? owner;
      try {
        owner = await source;
        if (!canUseLearningLease(owner)) return;
        await owner.cosmos.load();
        if (!canUseLearningLease(owner)) return;
        await owner.cosmos.grantReward(
          subjectId: subjectId,
          isMath: isMath,
          isPerfect: isPerfect,
        );
        if (isCurrentLearningLease(owner)) _safeNotify();
      } catch (_) {
        if (owner != null && isCurrentLearningLease(owner)) {
          _state = _state.copyWith(
            mood: LumoMood.comfort,
            lumoMessage: 'Deine Lernwelt wartet noch aufs Speichern.',
          );
          _safeNotify();
        }
        if (requireSaved) rethrow;
      }
    }

    return _trackLearning(grant());
  }

  Future<void> flushCosmos({LearningProfileLease? lease}) {
    final source = lease == null
        ? captureLearningProfile()
        : Future<LearningProfileLease>.value(lease);
    return _trackLearning(() async {
      final owner = await source;
      if (!canUseLearningLease(owner)) return;
      await owner.cosmos.flush();
      if (isCurrentLearningLease(owner)) _safeNotify();
    }());
  }

  Future<void> loadCosmos({required LearningProfileLease lease}) =>
      _trackLearning(() async {
        await _prepareLearningLease(lease);
        if (!canUseLearningLease(lease)) return;
        await lease.cosmos.load();
      }());

  /// Called only after the parent's explicit destination confirmation.
  Future<void> resolveLegacyLearningData(String studentId) async {
    final id = studentId.trim();
    if (_learningActions.any((action) => action._mayBelongTo(id))) {
      throw LegacyLearningDataException('assignment-busy');
    }
    if (_resetting || !_resolvingLegacy.add(id)) {
      throw LegacyLearningDataException('assignment-busy');
    }
    try {
      await _drainLearningOperations();
      if (_learningActions.any((action) => action._mayBelongTo(id))) {
        throw LegacyLearningDataException('assignment-busy');
      }
      final existing = _learningSessions[id];
      if ((existing?.profile.hasUnsavedChanges ?? false) ||
          (existing?.cosmos.hasPendingSave ?? false)) {
        throw LegacyLearningDataException('destination-not-empty');
      }
      await legacyLearningData.assignTo(id);
      if (existing != null) existing.epoch++;
      _learningSessions.remove(id);
      if (id == await legacyLearningData.localStudentId()) {
        _localProfileSeed = LearningProfileEngine();
      }
      if (_activeLearningSession?.studentId == id) {
        _activeLearningSession = null;
        _learningProfileLoaded = false;
        _profileGeneration++;
        _clearLearningDisplay();
      }
    } finally {
      _resolvingLegacy.remove(id);
    }
    await loadLearningProfile();
    _safeNotify();
  }

  /// The round at which this child stopped a long session, or null.
  /// Storage problems simply mean "start at round 1".
  Future<SessionRoundPosition?> loadSessionRound(String scope,
      {required int totalTasks}) async {
    if (_disposed || _resetting) return null;
    try {
      final owner = await captureLearningProfile();
      if (!canUseLearningLease(owner)) return null;
      return await SessionRoundResumeStore(studentId: owner.studentId)
          .load(scope, totalTasks: totalTasks);
    } catch (_) {
      return null;
    }
  }

  /// Remembers a finished round, or forgets the place with a null
  /// [position] once the whole session is done.
  Future<void> saveSessionRound(
      String scope, SessionRoundPosition? position) async {
    if (_disposed || _resetting) return;
    try {
      final owner = await captureLearningProfile();
      if (!canUseLearningLease(owner)) return;
      final store = SessionRoundResumeStore(studentId: owner.studentId);
      if (position == null) {
        await store.clear(scope);
      } else {
        await store.save(scope, position);
      }
    } catch (_) {
      // Losing a resume point only means starting at round 1 again.
    }
  }

  /// Einträge, die noch nicht gespeichert werden konnten. Sie gehen nicht
  /// verloren: Beim nächsten Eintrag (oder [flushAttemptLog]) wird erneut
  /// geschrieben. Die Oberfläche kann [unsavedAttempts] anzeigen.
  final List<Attempt> _unsavedAttempts = <Attempt>[];
  int get unsavedAttempts => _unsavedAttempts.length;

  /// Schreibt die Antwort ins Aufgabenprotokoll. Ein Fehler hier verhindert
  /// nie den Lernfortschritt, wird aber gemerkt und erneut versucht.
  Future<void> _logAttempt({
    required String studentId,
    required String subject,
    required String unit,
    required bool correct,
    required bool hintUsed,
    required String prompt,
    required String given,
    required String expected,
    int? durationMs,
    double? score,
    String? check,
    String reference = '',
    String? method,
  }) async {
    final now = DateTime.now();
    _unsavedAttempts.add(Attempt(
      id: '${now.microsecondsSinceEpoch}-${_attemptSerial++}',
      studentId: studentId,
      subject: subject,
      unit: unit,
      competency: const CompetencyClassifier()
          .classify(subject: subject, unit: unit, prompt: prompt),
      correct: correct,
      at: now,
      hintUsed: hintUsed,
      prompt: prompt,
      given: given,
      expected: expected,
      durationMs: durationMs,
      score: score,
      check: check,
      reference: reference,
      method: method,
    ));
    await flushAttemptLog();
  }

  /// Versucht, alle noch offenen Protokolleinträge zu speichern.
  /// Liefert true, wenn nichts mehr offen ist.
  Future<bool> flushAttemptLog() async {
    if (_unsavedAttempts.isEmpty) return true;
    final batch = List<Attempt>.of(_unsavedAttempts);
    try {
      await attemptLog.appendAll(batch);
      _unsavedAttempts.removeWhere(batch.contains);
      return _unsavedAttempts.isEmpty;
    } catch (error, stack) {
      // Keine Kinderdaten ins Fehlerprotokoll, nur Art und Anzahl.
      unawaited(LumoErrorLog.instance.record(FlutterErrorDetails(
        exception: StateError(
            'Aufgabenprotokoll: ${batch.length} Einträge warten aufs Speichern'),
        stack: stack,
        library: 'attempt_log',
      )));
      _safeNotify();
      return false;
    }
  }

  /// Retries the existing learning state without counting the answer again.
  Future<void> flushLearningProgress({LearningProfileLease? lease}) {
    final source = lease == null
        ? captureLearningProfile()
        : Future<LearningProfileLease>.value(lease);
    return _trackLearning(() async {
      final owner = await source;
      if (!canUseLearningLease(owner)) return;
      await owner.profile.flush();
      for (final pending in owner._session.pendingMissionAnswers) {
        pending.schoolSaved = true;
      }
      await flushAttemptLog();
      await _flushDailyMission(owner);
      if (isCurrentLearningLease(owner)) {
        _syncLearningRecommendation();
        _safeNotify();
      }
    }());
  }

  Future<ScannedWorkAnalysis> analyzeScannedWork(String rawText) async {
    final lease = await captureLearningProfile();
    try {
      await prepareLearningLease(lease);
    } catch (_) {}
    final analysis = _scanAnalysis.analyze(
      rawText: rawText,
      grade: _state.grade,
      existingSkills: lease.profile.isLoaded
          ? lease.profile.skills
          : <String, SkillRecord>{},
    );
    final newWeak = Map<String, int>.from(_state.weakSkills);
    for (final unit in analysis.weakUnits) {
      newWeak[unit] = (newWeak[unit] ?? 0) + 1;
      await recordLearningAnswer(
        subject: analysis.nextPracticeSubject,
        unit: unit,
        correct: false,
        lease: lease,
      );
    }
    for (final unit in analysis.strengthUnits) {
      await recordLearningAnswer(
        subject: analysis.nextPracticeSubject,
        unit: unit,
        correct: true,
        lease: lease,
      );
    }
    if (!isCurrentLearningLease(lease)) return analysis;
    update(
      _state.copyWith(
        section: LumoSection.exercises,
        subject: analysis.nextPracticeSubject,
        unit: analysis.nextPracticeUnit,
        weakSkills: newWeak,
        mood: analysis.hasWeaknesses ? LumoMood.comfort : LumoMood.point,
        lumoMessage: analysis.childSummary,
        sessionKind: analysis.workType == ScannedWorkType.schoolwork ||
                analysis.workType == ScannedWorkType.test
            ? LumoSessionKind.test
            : LumoSessionKind.quickPractice,
        lastScanAnalysis: analysis,
      ),
    );
    return analysis;
  }

  Recommendation? topLearningRecommendation() => _learningProfileLoaded
      ? _learningProfile.topRecommendation(
          dailyGoalTarget: _state.settings.dailyGoal,
        )
      : null;

  void _syncLearningRecommendation() {
    final recommendation = topLearningRecommendation();
    if (recommendation == null) {
      _state.learningRecommendationText = null;
      _state.learningRecommendationSubject = null;
      _state.learningRecommendationUnit = null;
      return;
    }
    _state = _state.copyWith(
      learningRecommendationText: recommendation.message,
      learningRecommendationSubject: recommendation.subject,
      learningRecommendationUnit: recommendation.unit,
    );
  }

  int learningDailyDone() =>
      _learningProfileLoaded ? _learningProfile.dailyDone() : 0;
  int learningStreakDays() =>
      _learningProfileLoaded ? _learningProfile.currentStreakDays() : 0;

  /// 2026-06-06 Iter 27: ganzer Daily-Map fuer Streak-Wochen-Kalender.
  Map<String, int> learningProfileDailyMap() =>
      _learningProfileLoaded ? _learningProfile.daily : const <String, int>{};
  Map<String, List<String>> learningWeaknessesBySubject() =>
      _learningProfileLoaded
          ? _learningProfile.weaknessesBySubject()
          : <String, List<String>>{};
  Map<String, SkillRecord> learningSkills() => _learningProfileLoaded
      ? _learningProfile.skills
      : <String, SkillRecord>{};

  Map<String, JourneySkill> learningJourney() =>
      _learningProfileLoaded && _learningProfile.isJourneyLoaded
          ? _learningProfile.journey.records
          : const {};

  String? get tutorSaveError => _activeLearningSession?.tutorError;

  /// Capture the owner before asynchronous storage, just like school answers.
  /// Only semantic evidence enters the existing per-child journal; no rewards.
  Future<void> recordTutorEvidence(
      {required String subject,
      required String unit,
      required LearningEvidence evidence,
      LearningProfileLease? lease}) {
    evidence.validate();
    if (_disposed || _resetting) return Future.value();
    final source =
        lease == null ? captureLearningProfile() : Future.value(lease);
    return _trackLearning(() async {
      final owner = await source;
      if (!canUseLearningLease(owner)) return;
      owner._session.tutorPending
          .add((subject: subject, unit: unit, evidence: evidence));
      await _drainTutorEvidence(owner);
    }());
  }

  Future<void> _drainTutorEvidence(LearningProfileLease owner) async {
    final session = owner._session;
    if (session.tutorDrain != null) {
      await session.tutorDrain;
      if (session.tutorPending.isNotEmpty && session.tutorError == null) {
        return _drainTutorEvidence(owner);
      }
      return;
    }
    final operation = () async {
      try {
        await _prepareLearningLease(owner);
        await owner.profile.loadJourney();
        while (session.tutorPending.isNotEmpty && canUseLearningLease(owner)) {
          final pending = session.tutorPending.first;
          await owner.profile.recordJourneyEvidence(
              subject: pending.subject,
              unit: pending.unit,
              evidence: pending.evidence);
          session.tutorPending.removeFirst();
        }
        session.tutorError = null;
      } catch (_) {
        session.tutorError = 'Dein Lernschritt wartet noch aufs Speichern.';
      }
      if (isCurrentLearningLease(owner)) _safeNotify();
    }();
    session.tutorDrain = operation;
    try {
      await operation;
    } finally {
      session.tutorDrain = null;
    }
  }

  Future<bool> saveLearningScene({required SceneObservation observation, LearningProfileLease? lease}) {
    final source = lease == null ? captureLearningProfile() : Future.value(lease);
    return _trackLearning(() async {
      final owner = await source;
      if (!canUseLearningLease(owner)) return false;
      await _prepareLearningLease(owner);
      await owner.profile.loadSceneMemory();
      if (!canUseLearningLease(owner)) return false;
      await owner.profile.recordSceneObservation(observation);
      if (isCurrentLearningLease(owner)) _safeNotify();
      return true;
    }());
  }

  Future<bool> saveLearningSceneCompletion({required String subject, required String unit,
      required SceneCompletion proof, required ExplanationMethod method, LearningProfileLease? lease}) {
    if (lease == null && proof.generation != _profileGeneration) return Future.value(false);
    final source = lease == null ? captureLearningProfile() : Future.value(lease);
    return _trackLearning(() async {
      final owner = await source;
      if (!canUseLearningLease(owner) || proof.generation != owner.generation) return false;
      await _prepareLearningLease(owner);
      await owner.profile.loadSceneMemory();
      await owner.profile.loadJourney();
      if (!canUseLearningLease(owner)) return false;
      await owner.profile.recordSceneCompletion(subject: subject, unit: unit, proof: proof, method: method);
      if (isCurrentLearningLease(owner)) _safeNotify();
      return true;
    }());
  }

  Future<void> flushTutorEvidence() => _trackLearning(() async {
        final owner = await captureLearningProfile();
        if (canUseLearningLease(owner)) await _drainTutorEvidence(owner);
      }());

  Future<void> loadTutorJourney() => _trackLearning(() async {
        final owner = await captureLearningProfile();
        try {
          await _prepareLearningLease(owner);
          await owner.profile.loadJourney();
        } catch (_) {
          owner._session.tutorError =
              'Dein Lernweg konnte noch nicht geladen werden.';
        }
        if (isCurrentLearningLease(owner)) _safeNotify();
      }());

  /// Heinz 2026-05-21: 'Lumo Cards ist zu langweilig'. Streak-Counter
  /// fuer aufeinanderfolgende Siege gegen Lumo - gibt Bonus-Sterne und
  /// macht Wiederspielen attraktiver. Wallet speichert Serie und Belohnung atomar.
  int _lumoCardsWinStreak = 0;
  int get lumoCardsWinStreak => _lumoCardsWinStreak;

  /// Wird nach einem Lumo-Cards-Spiel aufgerufen. Bei Sieg: Streak +1,
  /// Bonus-Sterne nach Streak-Hoehe. Bei Niederlage: Streak auf 0,
  /// kleiner Trost-Stern.
  Future<void> recordLumoCardsResult({required bool won, String? resultId}) {
    if (_disposed || _resetting) return Future<void>.value();
    _rewardWrites.add(_PendingRewardWrite(cardsWon: won, resultId: resultId, owner: _rewardOwner()));
    return _beginRewardDrain();
  }

  /// Existing C4 amounts through the injected, idempotent wallet transaction.
  Future<void> recordConnectFourResult({
    required LearningProfileLease lease,
    required String resultId,
    required int stars,
    required int xp,
  }) async {
    final owner = sha256.convert(utf8.encode(lease.studentId)).toString();
    void guard() {
      if (!canUseLearningLease(lease) ||
          lease.generation != _profileGeneration ||
          school.cachedActiveStudentId !=
              (lease.logStudentId == 'self' ? null : lease.studentId) ||
          _disposed || _resetting ||
          !RegExp('^c4:$owner:[a-f0-9]{32}\$').hasMatch(resultId) ||
          !const {(3, 20), (5, 40), (2, 16)}.contains((stars, xp))) {
        throw StateError('Vier-Gewinnt-Ergebnis nicht freigegeben');
      }
    }
    guard();
    // Do not enqueue an old child's result behind an unrelated pending write.
    // Once this write starts it keeps its captured owner/result ID, and the
    // caller must recheck the lease before acknowledging the round.
    await flushRewards();
    guard();
    _rewardWrites.add(_PendingRewardWrite(stars: stars, xp: xp, resultId: resultId, owner: _rewardOwner(lease)));
    await _beginRewardDrain();
    guard();
  }


  /// The existing five mini-game routes settle a completed, journaled round
  /// once. Their level order, wallet amounts and school progress stay unchanged.
  Future<void> recordMiniGameResult({
    required LearningProfileLease lease,
    required String resultId,
    required int levelId,
    required int stars,
    required int xp,
  }) async {
    final level = GameLevelCatalog.byId(levelId);
    if (level == null || level.id == 50 || stars < 0 || xp < 0) {
      throw StateError('Lernspiel-Ergebnis nicht freigegeben');
    }
    final valid = switch (level.miniType) {
      // These routes finish only after all five problems have been solved;
      // first-attempt mistakes select 1/2/3 stars, never an invented score.
      GameMiniType.starsPath || GameMiniType.numberHouse =>
        xp == 40 && stars >= 1 && stars <= level.maxStars,
      GameMiniType.colorBoxes => stars == 5 && xp == 25,
      // LetterFill retains its original six first-answer reward formula.
      GameMiniType.letterFill => xp <= 48 && xp % 8 == 0 &&
        stars == ((xp ~/ 8) * 5 / 6).round().clamp(1, 5),
      GameMiniType.numberPath || GameMiniType.wordForest || GameMiniType.mixedQuiz =>
        xp == (level.id == 13 ? 80 : 40) &&
        stars >= 1 && stars <= level.maxStars,
    };
    if (!valid) throw StateError('Die Belohnung passt nicht zur Lernspiel-Runde');
    await _recordTableGameResult(lease: lease, resultId: resultId,
        game: 'mini', stars: stars, xp: xp);
  }

  /// Preserve the existing Memory reward formula with an owner-bound result ID.
  Future<void> recordMemoryResult({
    required LearningProfileLease lease,
    required String resultId,
    required String difficulty,
    required int kindPairs,
    required int lumoPairs,
  }) async {
    final level = MemoryDifficulty.values.where((v) => v.name == difficulty);
    if (level.length != 1 || kindPairs < 0 || lumoPairs < 0 ||
        kindPairs + lumoPairs != level.single.pairs) {
      throw StateError('Memory-Ergebnis nicht freigegeben');
    }
    final stars = level.single.starsFor(
        won: kindPairs > lumoPairs, draw: kindPairs == lumoPairs);
    await _recordTableGameResult(lease: lease, resultId: resultId,
        game: 'memory', stars: stars, xp: stars * 8);
  }

  /// Quiz milestones use the existing 50/200/800/5000-star amounts and no XP.
  Future<void> recordQuizShowResult({
    required LearningProfileLease lease,
    required String resultId,
    required int stars,
  }) async {
    if (!const {50, 200, 800, 5000}.contains(stars)) {
      throw StateError('Quiz-Ergebnis nicht freigegeben');
    }
    await _recordTableGameResult(lease: lease, resultId: resultId,
        game: 'quiz', stars: stars, xp: 0);
  }

  void _checkActiveRewardOwner(LearningProfileLease lease) {
    if (_disposed || _resetting ||
        !canUseLearningLease(lease) ||
        lease.generation != _profileGeneration ||
        school.cachedActiveStudentId !=
            (lease.logStudentId == 'self' ? null : lease.studentId)) {
      throw StateError('Die Belohnung gehört nicht zum aktiven Kinderprofil.');
    }
  }

  /// A durable parent-task attempt keeps the same owner-bound ID on retry.
  Future<void> awardParentTaskResult({
    required LearningProfileLease lease,
    required String resultId,
    required int stars,
    required int xp,
  }) => _trackLearning(() async {
    void guard() {
      _checkActiveRewardOwner(lease);
      final owner = sha256.convert(utf8.encode(lease.studentId)).toString();
      if (!RegExp('^parent:$owner:[a-f0-9]{32}\$').hasMatch(resultId) ||
          stars < 0 || stars > 12 || xp < 0 || xp > 70) {
        throw StateError('Elternaufgaben-Ergebnis ist nicht gültig.');
      }
    }
    guard();
    await flushRewards();
    guard();
    _rewardWrites.add(_PendingRewardWrite(
        stars: stars, xp: xp, resultId: resultId, owner: _rewardOwner(lease)));
    await _beginRewardDrain();
    guard();
  }());

  Future<RewardWallet> loadRewardShopWallet({
    required LearningProfileLease lease,
  }) => _trackLearning(() async {
    _checkActiveRewardOwner(lease);
    await flushRewards();
    _checkActiveRewardOwner(lease);
    final wallet = await _walletRepository.load();
    _checkActiveRewardOwner(lease);
    return wallet;
  }());

  Future<void> awardRecognizedTaskResult({
    required LearningProfileLease lease,
    required String resultId,
    required int stars,
    required int xp,
  }) => _trackLearning(() async {
    void guard() {
      _checkActiveRewardOwner(lease);
      final owner = sha256.convert(utf8.encode(lease.studentId)).toString();
      if (!RegExp('^recognized:$owner:[a-f0-9]{32}\$').hasMatch(resultId) ||
          !const {(0, 0), (2, 10), (6, 25)}.contains((stars, xp))) {
        throw StateError('Das Ergebnis der erkannten Aufgabe ist nicht gültig.');
      }
    }
    guard();
    await flushRewards();
    guard();
    _rewardWrites.add(_PendingRewardWrite(stars: stars, xp: xp,
        resultId: resultId, owner: _rewardOwner(lease)));
    await _beginRewardDrain();
    guard();
  }());

  Future<RewardWallet> claimAchievement({
    required LearningProfileLease lease,
    required AchievementClaim claim,
  }) => _trackLearning(() async {
    void guard() {
      _checkActiveRewardOwner(lease);
      claim.validate();
      if (claim.ownerId != lease.studentId) {
        throw StateError('Die Auszeichnung gehört zu einem anderen Kinderprofil.');
      }
    }
    guard();
    await flushRewards();
    guard();
    final achievements = await AchievementRepository(studentId: lease.studentId).load();
    if (!achievements.unlocked.containsKey(claim.achievementId)) {
      throw StateError('Diese Auszeichnung ist noch nicht freigeschaltet.');
    }
    guard();
    final wallet = await _walletRepository.claimAchievement(claim: claim, validateOwner: guard);
    guard();
    _state = _state.copyWith(stars: wallet.stars, xp: wallet.xp);
    _lumoCardsWinStreak = wallet.lumoCardsWinStreak;
    _safeNotify();
    return wallet;
  }());

  Future<RewardWallet> redeemShopReward({
    required LearningProfileLease lease,
    required RewardShopRedemption redemption,
  }) => _trackLearning(() async {
    void guard() {
      _checkActiveRewardOwner(lease);
      if (redemption.ownerId != lease.studentId) {
        throw StateError('Der Gutschein gehört zu einem anderen Kinderprofil.');
      }
    }
    guard();
    await flushRewards();
    guard();
    final wallet = await _walletRepository.redeemShopReward(
        redemption: redemption, validateOwner: guard);
    guard();
    _state = _state.copyWith(stars: wallet.stars, xp: wallet.xp);
    _lumoCardsWinStreak = wallet.lumoCardsWinStreak;
    _safeNotify();
    return wallet;
  }());

  Future<RewardWallet> performLumoRoomAction({
    required LearningProfileLease lease,
    required LumoRoomActionRequest request,
  }) => _trackLearning(() async {
    void guard() {
      _checkActiveRewardOwner(lease);
      if (request.ownerId != lease.studentId) {
        throw StateError('Die Zimmeraktion gehört zu einem anderen Kinderprofil.');
      }
    }
    guard();
    await flushRewards();
    guard();
    final wallet = await _walletRepository.performLumoRoomAction(
        request: request, validateOwner: guard);
    guard();
    _state = _state.copyWith(stars: wallet.stars, xp: wallet.xp);
    _lumoCardsWinStreak = wallet.lumoCardsWinStreak;
    _safeNotify();
    return wallet;
  }());

  /// Flushes accepted work before a local snapshot or staged cold-start import.
  /// The import itself runs before the next Flutter engine is created, so no
  /// cached repository from this process can overwrite restored data.
  Future<T> withBackupStoragePaused<T>(Future<T> Function() operation) async {
    if (_disposed || _resetting || _backupBusy) {
      throw StateError('Die Datensicherung ist gerade nicht verfügbar.');
    }
    _backupBusy = true;
    try {
      await school.pauseSelectionForReset();
      if (_settingsLoad != null) await _settingsLoad;
      await _drainLearningOperations();
      await flushRewards();
      await RewardShopRepository.flushPendingWrites();
      await LumoRoomRepository.flushPendingWrites();
      final activeSession = _activeLearningSession;
      for (final session in _learningSessions.values.toList()) {
        // Inactive profiles may flush their own accepted work, but must not
        // install their session in the currently selected child's display.
        final generation = identical(session, activeSession)
            ? _profileGeneration : -1;
        final lease = LearningProfileLease._(session, generation,
            _learningResetEpoch, session.epoch,
            session.local ? 'self' : session.studentId);
        await session.profile.flush();
        for (final answer in session.pendingMissionAnswers) {
          answer.schoolSaved = true;
        }
        await session.cosmos.flush();
        await _drainTutorEvidence(lease);
        if (session.tutorPending.isNotEmpty) {
          throw StateError('Ein Lernschritt wartet noch aufs Speichern.');
        }
        await _flushDailyMission(lease);
      }
      if (!await flushAttemptLog()) {
        throw StateError('Ein Aufgabenprotokoll wartet noch aufs Speichern.');
      }
      await _drainLearningOperations();
      await flushRewards();
      _resetting = true;
      await LogicProgressStore.flushPendingWrites();
      await TrailProgressStore.flushPendingWrites();
      await StellarCrystalProgressStore.flushPendingWrites();
      return await LearningStorage.run((prefs) async {
        await prefs.reload();
        return operation();
      });
    } finally {
      _resetting = false;
      _backupBusy = false;
      school.resumeSelectionAfterReset();
      _safeNotify();
    }
  }

  Future<void> _recordTableGameResult({
    required LearningProfileLease lease,
    required String resultId,
    required String game,
    required int stars,
    required int xp,
  }) async {
    final owner = sha256.convert(utf8.encode(lease.studentId)).toString();
    void guard() {
      if (!canUseLearningLease(lease) ||
          lease.generation != _profileGeneration ||
          school.cachedActiveStudentId !=
              (lease.logStudentId == 'self' ? null : lease.studentId) ||
          _disposed || _resetting ||
          !const {'memory', 'quiz', 'mini'}.contains(game) ||
          !RegExp('^$game:$owner:[a-f0-9]{32}\$').hasMatch(resultId)) {
        throw StateError('Spielergebnis gehört nicht zum aktiven Kinderprofil');
      }
    }
    guard();
    await flushRewards();
    guard();
    _rewardWrites.add(_PendingRewardWrite(
        stars: stars, xp: xp, resultId: resultId,
        quizMilestone: game == 'quiz', owner: _rewardOwner(lease)));
    await _beginRewardDrain();
    guard();
  }

  /// A resumed Cards question/call can replay its pending star safely.
  Future<void> recordLumoCardsBonus({required String resultId}) {
    if (_disposed || _resetting) return Future<void>.value();
    _rewardWrites.add(_PendingRewardWrite(stars: 1, resultId: resultId, owner: _rewardOwner()));
    return _beginRewardDrain();
  }

  /// Parents may discard tutor assessments without changing real answers,
  /// rewards, discovery, writing or profile identity. Confirm the captured child.
  Future<bool> resetTutorObservations(
      {required LearningProfileLease lease}) async {
    if (!isCurrentLearningLease(lease)) return false;
    final id = lease.studentId;
    if (!_resolvingLegacy.add(id)) return false;
    lease._session.epoch++;
    try {
      await _drainLearningOperations();
      lease._session.tutorPending.clear();
      lease._session.tutorError = null;
      await lease.profile.resetTutorObservations();
      await lease.profile.loadJourney();
      await lease.profile.loadSceneMemory();
    } finally {
      _resolvingLegacy.remove(id);
      // Old lesson actions cannot repopulate the cleared assessments.
      if (identical(_activeLearningSession, lease._session)) {
        _profileGeneration++;
        final requests = LumoCompanionRequests.instance;
        requests.tutor.activateProfile(_profileGeneration);
        requests.clearLearningScope();
      }
      _safeNotify();
    }
    return true;
  }

  Future<void> resetLearningProfile() async {
    if (_disposed || _resetting) return;
    final owner = await captureLearningProfile();
    if (_disposed || !canUseLearningLease(owner)) return;
    await attemptLog.validateProfileClear();
    if (_disposed || !canUseLearningLease(owner)) return;
    final id = owner.studentId;
    if (!_resolvingLegacy.add(id)) return;
    owner._session.epoch++;
    try {
      await _drainLearningOperations();
      await owner.profile.reset();
      await const LogicProgressStore().clear(id);
      await const TrailProgressStore().clear(id);
      await StellarCrystalProgressStore().clearProfile(id);
      await const ErrorBreakdownRepository().resetForProfile(id);
      await _missionRepository(owner).reset();
      owner._session.pendingMissionAnswers.clear();
      await owner.cosmos.reset();
      await attemptLog.clear(studentId: owner.logStudentId);
      _unsavedAttempts.removeWhere(
        (attempt) => attempt.studentId == owner.logStudentId,
      );
      if (_activeLearningSession?.studentId == id) {
        _profileGeneration++;
        _activeLearningSession = null;
        _learningProfileLoaded = false;
        _clearLearningDisplay();
      }
    } finally {
      _resolvingLegacy.remove(id);
    }
    await loadLearningProfile();
    _safeNotify();
  }

  /// Heinz 2026-05-21: 'Mann muss immer die Moeglichkeit haben das Profil
  /// auf neu zurueckzusetzen - extra Option bei den Eltern.' Loescht das
  /// gespeicherte Kind-Profil, Sterne/XP, Cosmos, Reading- und Writing-
  /// Progress, Companion-State, Settings - im Grunde alle SharedPreferences-
  /// Keys der App. Danach startet die App wie beim ersten Mal mit dem
  /// Onboarding-Flow.
  Future<void> resetAllProfile() async {
    if (_disposed || _resetting) return;
    _resetting = true;
    _profileGeneration++;
    _learningResetEpoch++;
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await const MethodChannel('lumo_lernen/bridge')
            .invokeMethod<bool>('clearGameEvents');
      }
    } on MissingPluginException {
      // Widget previews do not contain the native engine host.
    } catch (_) {
      _resetting = false;
      rethrow;
    }
    try {
      // Drain old writes before deleting their storage, then reset the cached
      // singleton too; otherwise the next earned star restores the old balance.
      await _pendingRewards;
      await school.pauseSelectionForReset();
      await _drainLearningOperations();
      if (_settingsLoad != null) await _settingsLoad;
      await LogicProgressStore.flushPendingWrites();
      await TrailProgressStore.flushPendingWrites();
      await StellarCrystalProgressStore.flushPendingWrites();
      await _walletRepository.reset();
      for (final session in _learningSessions.values) {
        try {
          await session.profile.reset();
        } catch (_) {}
        try {
          await session.cosmos.reset();
        } catch (_) {}
        session.epoch++;
      }
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.clear()) throw StateError('Profile reset was not saved');
      school.resetSelectionCache();
      _learningSessions.clear();
      _dailyMissionRepositories.clear();
      _dailyMission = null;
      _dailyMissionError = null;
      for (final action in _learningActions.toList()) {
        action.close();
      }
      _activeLearningSession = null;
      _localProfileSeed = LearningProfileEngine();
      _learningProfile = _localProfileSeed;
      _unsavedAttempts.clear();
      _state = LumoSessionState();
      _lumoCardsWinStreak = 0;
      _learningProfileLoaded = false;
      _settingsLoaded = false;
      _settingsLoad = null;
    } finally {
      school.resumeSelectionAfterReset();
      _resetting = false;
    }
    await ensureSettingsLoaded();
    _safeNotify();
  }

  void update(LumoSessionState next) {
    if (_disposed) return;
    _state = next;
    _safeNotify();
  }

  /// Parent-controlled school-year promotion. Saves the existing profile
  /// before changing the active curriculum; never resets earned progress.
  Future<void> changeEnrolledGrade(int grade) async {
    if (grade < 1 || grade > 4) {
      throw RangeError.range(grade, 1, 4, 'grade');
    }
    if (_disposed || _resetting) {
      throw StateError('Derzeit kann die Klasse nicht gewechselt werden.');
    }
    final repository = ProfileRepository();
    final profile = await repository.loadProfile();
    if (profile == null) {
      throw StateError('Kein gespeichertes Kinderprofil vorhanden.');
    }
    if (profile.grade != grade) {
      await repository.saveProfile(profile.copyWith(grade: grade));
    }
    if (_disposed || _resetting) return;
    // A current lesson may belong to the previous grade. Reset only its
    // navigation, not the child's results, rewards or learning records.
    _state = _state.copyWith(
      grade: grade,
      subject: 'Alle',
      unit: 'Alle',
      lumoMessage: 'Willkommen in der $grade. Klasse! Ich lerne mit dir.',
    );
    _safeNotify();
  }

  void updateSettings(AppSettings settings) {
    _state = _state.copyWith(settings: settings);
    _syncLearningRecommendation();
    _safeNotify();
  }

  void setSection(LumoSection section) {
    final messages = <LumoSection, String>{
      LumoSection.home: 'Hallo!\nWomit wollen wir\nheute lernen?',
      LumoSection.games:
          'Wähle ein Spiel.\nSonnenhafen wartet\nauf unser Kart!',
      LumoSection.learn: 'Such dir ein\nFach aus. Ich\nbegleite dich!',
      LumoSection.exercises: 'Los gehts!\nEine kleine Übung\nreicht schon.',
      LumoSection.reading: 'Ich höre dir\nbeim Lesen zu.\nGanz ruhig!',
      LumoSection.tests: 'Testmodus.\nRuhig lesen,\ndann antworten.',
      LumoSection.schoolwork: 'Wie in der\nSchule – nur\nfreundlicher.',
      LumoSection.scanner: 'Mach ein Foto\ndeiner Aufgabe.\nIch helfe dir!',
      LumoSection.missions: 'Deine Missionen\nwarten schon.\nStarten wir?',
      LumoSection.progress: 'Schau mal,\nwie weit du\nschon bist!',
      LumoSection.rewards: 'Du hast dir\nBelohnungen\nverdient!',
      LumoSection.agent: 'Frag mich etwas.\nIch erkläre es\nkindgerecht.',
      LumoSection.profile: 'Das ist dein\nLernprofil.\nSuper stark!',
      LumoSection.settings: 'Hier stellen\nEltern alles\nsicher ein.',
    };
    final moods = <LumoSection, LumoMood>{
      LumoSection.home: LumoMood.greet,
      LumoSection.games: LumoMood.celebrate,
      LumoSection.learn: LumoMood.point,
      LumoSection.exercises: LumoMood.wave,
      LumoSection.reading: LumoMood.think,
      LumoSection.tests: LumoMood.think,
      LumoSection.schoolwork: LumoMood.think,
      LumoSection.scanner: LumoMood.point,
      LumoSection.missions: LumoMood.celebrate,
      LumoSection.progress: LumoMood.think,
      LumoSection.rewards: LumoMood.celebrate,
      LumoSection.agent: LumoMood.greet,
      LumoSection.profile: LumoMood.idle,
      LumoSection.settings: LumoMood.idle,
    };
    update(
      _state.copyWith(
        section: section,
        mood: moods[section],
        lumoMessage: messages[section],
      ),
    );
  }

  void correctAnswer(String unit, {int stars = 3, int xp = 20}) {
    if (_disposed || _resetting) return;
    final earnedStars = stars.clamp(0, 12);
    final earnedXp = xp.clamp(0, 70);
    final solved = Map<String, int>.from(_state.solved);
    solved[unit] = (solved[unit] ?? 0) + 1;
    _persistRewards(stars: earnedStars, xp: earnedXp);
    update(
      _state.copyWith(
        stars: _state.stars + earnedStars,
        xp: _state.xp + earnedXp,
        solved: solved,
        practiceErrors: 0,
        mood: LumoMood.celebrate,
        lumoMessage: 'Juhu!\nDas war richtig.\nWeiter so! ⭐',
      ),
    );
  }

  void wrongAnswer(String unit, {bool independentEvidence = true}) {
    final weak = Map<String, int>.from(_state.weakSkills);
    // Guided attempts still receive encouragement and enter the attempt log.
    // Only unaided evidence may influence the next task's legacy selection.
    if (independentEvidence) {
      weak[unit] = (weak[unit] ?? 0) + 1;
    }
    final errors = _state.practiceErrors + 1;
    update(
      _state.copyWith(
        weakSkills: weak,
        practiceErrors: errors,
        mood: errors >= 2 ? LumoMood.comfort : LumoMood.think,
        lumoMessage: errors >= 2
            ? 'Ganz ruhig.\nIch zeige dir\nden Weg.'
            : 'Schau noch\neinmal genau\nhin.',
      ),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    school.removeListener(_schoolSelectionChanged);
    school.dispose();
    super.dispose();
  }
}
