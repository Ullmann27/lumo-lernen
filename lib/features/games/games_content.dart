import 'mini_games/lesson_trail_game.dart';
import 'dart:math' as math;
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app_state.dart';
import '../../app/app_theme.dart';
import '../../core/game_progress_repository.dart';
import '../../core/reward_wallet_repository.dart';
import '../../domain/games/game_world.dart';
import '../../widgets/fox/lumo_character.dart';
import '../../widgets/fox/lumo_companion_requests.dart';
import '../../core/lumo_voice.dart';
import 'spielwelt/spielwelt_hub.dart';
import 'spielwelt/spielwelt_routes.dart';
import '../../widgets/design/lumo_night_scope.dart';
import '../../domain/games/game_level_catalog.dart';
import '../../domain/games/game_level_model.dart';
import '../../domain/games/game_level_readiness.dart';
import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/design/lumo_design_system.dart';
import '../lumo3d/lumo3d_launcher.dart';
import '../quiz/quiz_show_content.dart';
import '../shared/widgets/lumo_mission_journey.dart';
import 'flame/lumo_jump_game.dart';
import 'connect_four/lumo_connect_four_game.dart';
import 'dice_race/lumo_dice_race_game.dart';
import 'star_trail/star_trail_screen.dart';
import 'memory/lumo_memory_game.dart';
import 'logic/logic_games_screen.dart';
import 'world/world_school_lesson_screen.dart';
import '../../domain/world/world_school_mission.dart';
import 'mini_games/color_boxes_game.dart';
import 'mini_games/letter_fill_game.dart';
import 'mini_games/number_house_game.dart';
import 'mini_games/stars_path_game.dart';

/// Haupt-Screen der Lumo Spielewelt.
///
/// Zeigt:
///   - Top-Header mit Stern-Statistik und Block-Indikator
///   - Vertikal scrollende Level-Map mit 50 Levels auf gewundenem Pfad
///   - Aktives Level glueht (Lumo-Avatar sitzt darauf)
///   - Gesperrte Level mit Schloss-Icon
///   - Tap auf entsperrtes Level: zeigt Bottom-Sheet mit Level-Info
///     und startet das passende Mini-Game.
class GamesContent extends StatefulWidget {
  const GamesContent(
      {super.key,
      required this.appState,
      this.onSection,
      this.onGameReturn,
      this.drawBackground = true});

  final LumoAppState appState;

  /// Im App-Rahmen malt die Shell die Szene vollflächig.
  final bool drawBackground;
  final ValueChanged<LumoSection>? onSection;
  final Future<void> Function()? onGameReturn;

  @override
  State<GamesContent> createState() => _GamesContentState();
}

class _GamesContentState extends State<GamesContent> {
  static const _repo = GameProgressRepository();

  Map<int, int> _stars = const <int, int>{};
  Set<int> _preservedLevels = const {};
  Map<int, GameLevelEvidence> _proven = const {};
  Map<GameId, GameUnlockState> _unlocks = const {};
  bool _loaded = false;
  bool _launchingGame = false;
  int? _kartGrade;
  String? _kartSubject;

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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.appState.state.settings.requireDailyMissionForGames) {
      await widget.appState.loadDailyMission();
    }
    final s = await _repo.loadStars(_childId);
    final preserved = await _repo.loadUnlocked(_childId);
    final proven = await _provenLevels(s);
    final wallet = await RewardWalletRepository.instance.load();
    final unlocks = await const GameUnlockService()
        .load(EarnedProgress(totalEarnedStars: wallet.totalEarnedStars));
    final prefs = await SharedPreferences.getInstance();
    Map? options;
    try {
      final raw = prefs.getString('lumo_kart_launch_v1');
      if (raw != null) options = jsonDecode(raw) as Map;
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _stars = s;
      _preservedLevels = preserved;
      _proven = proven;
      _unlocks = unlocks;
      final grade = options?['grade'];
      if (grade is int && grade >= 1 && grade <= 4) _kartGrade = grade;
      final subject = options?['subject'];
      if (const ['Mathematik', 'Deutsch', 'Sachunterricht', 'Logik']
          .contains(subject)) {
        _kartSubject = subject as String;
      }
      _loaded = true;
    });
  }

  /// Adaptive Freischaltung aus dem Übungsprotokoll dieses Kindes. Ohne
  /// sicheren Profilzugriff oder bei einem Lesefehler wird nichts behauptet.
  Future<Map<int, GameLevelEvidence>> _provenLevels(Map<int, int> stars) async {
    final app = widget.appState;
    try {
      final generation = app.profileGeneration;
      final owner = await app.captureLearningProfile();
      if (owner.generation != generation || !app.canUseLearningLease(owner)) {
        return const {};
      }
      final attempts = await app.attemptLog.load(studentId: owner.logStudentId);
      if (generation != app.profileGeneration ||
          !app.canUseLearningLease(owner)) {
        return const {};
      }
      return GameLevelReadiness.proven(attempts, stars: stars);
    } catch (_) {
      return const {};
    }
  }

  Future<void> _saveKartOptions({int? grade, String? subject}) async {
    setState(() {
      _kartGrade = grade ?? _kartGrade ?? widget.appState.state.grade;
      _kartSubject = subject ?? _kartSubject ?? 'Mathematik';
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lumo_kart_launch_v1',
        jsonEncode({'grade': _kartGrade, 'subject': _kartSubject}));
  }

  void _onLevelTap(GameLevelRuntime rt) {
    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) =>
          _LevelDetailSheet(runtime: rt, onPlay: () => _launchLevel(rt)),
    );
  }

  Future<bool> _allowLaunch() async {
    final generation = widget.appState.profileGeneration;
    if (widget.appState.state.settings.requireDailyMissionForGames) {
      await widget.appState.loadDailyMission();
    }
    if (!mounted || generation != widget.appState.profileGeneration) {
      return false;
    }
    if (!widget.appState.canPlayToday) {
      setState(() {});
      return false;
    }
    return true;
  }

  Future<void> _launchAdventure() async {
    if (!await _allowLaunch() || !mounted) return;
    HapticFeedback.mediumImpact();
    // Adventure-Mode nutzt das erste Level-Objekt als Basis (Theme + ID),
    // aber laeuft als eigenstaendiges Plattform-Game. Sterne landen direkt
    // ins Wallet (totalEarnedStars via appState.update im Game selbst).
    final adventureLevel = GameLevelCatalog.levels.first;
    final earnedStars = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) => LumoJumpFlameScreen(
          appState: widget.appState,
          level: adventureLevel,
        ),
      ),
    );
    if (earnedStars != null && earnedStars > 0) {
      await _load();
    }
  }

  Future<void> _launchStars() async {
    if (_launchingGame || !await _allowLaunch() || !mounted) return;
    LumoCompanionRequests.instance
        .recordInteraction(LumoInteractionKind.gameRequested);
    await _launch3D('stars');
  }

  Future<void> _launchEscape() async {
    if (_launchingGame || !await _allowLaunch() || !mounted) return;
    LumoCompanionRequests.instance
        .recordInteraction(LumoInteractionKind.gameRequested);
    await _launch3D('escape');
  }

  Future<void> _launch3D(String scene, {bool livingVillage = false}) async {
    if (_launchingGame || widget.appState.backupBusy) return;
    if (!await _allowLaunch() ||
        !mounted ||
        _launchingGame ||
        widget.appState.backupBusy) return;
    setState(() => _launchingGame = true);
    HapticFeedback.mediumImpact();
    final state = widget.appState.state;
    final originRoute = ModalRoute.of(context);
    LearningProfileLease? worldOwner;
    try {
      final launched = await launchLumo3D(
        context,
        scene: scene,
        livingVillage: livingVillage,
        grade: scene == 'kart' ? (_kartGrade ?? state.grade) : state.grade,
        subject: scene == 'kart'
            ? (_kartSubject ??
                (state.subject == 'Deutsch' ? 'Deutsch' : 'Mathematik'))
            : (state.subject == 'Deutsch' ? 'Deutsch' : 'Mathematik'),
        appState: widget.appState,
        onWorldHubRequest:
            scene == 'games' ? (owner) => worldOwner = owner : null,
      );
      if (launched) await widget.onGameReturn?.call();
    } finally {
      if (mounted) setState(() => _launchingGame = false);
    }
    if (worldOwner != null &&
        mounted &&
        (originRoute == null || originRoute.isCurrent)) {
      await _launchWorld(hubOwner: worldOwner);
      return;
    }
    if (mounted) await _load();
  }

  Future<void> _launchMemory() async {
    if (!await _allowLaunch() || !mounted) return;
    HapticFeedback.mediumImpact();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => LumoMemoryScreen(appState: widget.appState),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _launchChess() async {
    if (!await _allowLaunch() || !mounted) return;
    LumoCompanionRequests.instance
        .recordInteraction(LumoInteractionKind.gameRequested);
    await _launch3D('chess');
  }

  Future<void> _launchLogic() async {
    if (!await _allowLaunch() || !mounted || _launchingGame) return;
    setState(() => _launchingGame = true);
    try {
      await Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => LogicGamesScreen(appState: widget.appState),
      ));
    } finally {
      if (mounted) setState(() => _launchingGame = false);
    }
  }

  Future<void> _launchWorld({LearningProfileLease? hubOwner}) async {
    if (!await _allowLaunch() ||
        !mounted ||
        _launchingGame ||
        widget.appState.backupBusy) return;
    // The return callback may await wallet/navigation work. Never substitute
    // a newly selected child for the original hub's captured owner.
    if (hubOwner != null &&
        (!widget.appState.canUseLearningLease(hubOwner) ||
            hubOwner.generation != widget.appState.profileGeneration ||
            widget.appState.school.cachedActiveStudentId !=
                (hubOwner.logStudentId == 'self'
                    ? null
                    : hubOwner.studentId))) {
      return;
    }
    setState(() => _launchingGame = true);
    Map<String, Object>? receipt;
    try {
      final owner = hubOwner ?? await widget.appState.captureLearningProfile();
      await widget.appState.prepareLearningLease(owner);
      while (mounted && widget.appState.isCurrentLearningLease(owner)) {
        if (!mounted) break;
        WorldSchoolMissionRequest? school;
        final launched = await launchLumo3D(
          context,
          scene: 'world',
          grade: widget.appState.state.grade,
          subject: 'Mathematik',
          appState: widget.appState,
          worldLearningReceipt: receipt,
          onWorldMission: (payload) =>
              school = WorldSchoolMissionRequest.tryParse(payload),
        );
        if (!mounted ||
            !launched ||
            !widget.appState.isCurrentLearningLease(owner)) break;
        final request = school;
        if (request == null || request.grade != widget.appState.state.grade) {
          await widget.onGameReturn?.call();
          break;
        }
        receipt = await Navigator.of(context).push<Map<String, Object>>(
          MaterialPageRoute(
              builder: (_) => WorldSchoolLessonScreen(
                  appState: widget.appState, request: request, owner: owner)),
        );
        // Back returns to the same world with its pending mission intact.
        // Only the assessed school screen produces a completion receipt.
      }
    } catch (error, stack) {
      debugPrint('Lumo World could not complete its launch: $error\n$stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Deine Welt konnte gerade nicht geöffnet werden. '
              'Bitte versuche es noch einmal.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _launchingGame = false);
    }
    if (mounted) await _load();
  }

  Future<void> _launchConnectFour() async {
    if (!await _allowLaunch() || !mounted) return;
    HapticFeedback.mediumImpact();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => LumoConnectFourScreen(appState: widget.appState),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _launchDiceRace() async {
    if (!await _allowLaunch() || !mounted) return;
    HapticFeedback.mediumImpact();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => LumoDiceRaceScreen(appState: widget.appState),
      ),
    );
    if (mounted) await _load();
  }

  /// Original cooperative card adventure. Classic Lumo Cards remains
  /// available separately with its solo and local multiplayer rules.
  Future<void> _launchStarTrail() async {
    if (!await _allowLaunch() || !mounted) return;
    if (_launchingGame) return;
    setState(() => _launchingGame = true);
    HapticFeedback.mediumImpact();
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => LumoStarTrailScreen(appState: widget.appState),
        ),
      );
      if (mounted) await _load();
    } finally {
      if (mounted) setState(() => _launchingGame = false);
    }
  }

  Future<void> _launchLumoMeister() async {
    if (!await _allowLaunch() || !mounted) return;
    if (_launchingGame) return;
    setState(() => _launchingGame = true);
    HapticFeedback.mediumImpact();
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => QuizShowContent(appState: widget.appState),
        ),
      );
      if (mounted) await _load();
    } finally {
      if (mounted) setState(() => _launchingGame = false);
    }
  }

  Future<void> _launchLevel(GameLevelRuntime rt) async {
    if (!await _allowLaunch() || !mounted) return;
    Navigator.of(context).pop(); // Sheet schliessen
    final level = rt.level;

    // Level 50 ist das echte Finale der Spielewelt und muss deshalb in die
    // vollwertige 20-Fragen-Lumo-Meister-Show führen, nicht ins alte Trail-Quiz.
    if (level.id == 50) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => QuizShowContent(appState: widget.appState),
        ),
      );
      if (mounted) await _load();
      return;
    }

    switch (level.miniType) {
      case GameMiniType.starsPath:
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                StarsPathGame(appState: widget.appState, level: level),
          ),
        );
      case GameMiniType.numberHouse:
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                NumberHouseGame(appState: widget.appState, level: level),
          ),
        );
      case GameMiniType.colorBoxes:
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                ColorBoxesGame(appState: widget.appState, level: level),
          ),
        );
      case GameMiniType.letterFill:
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                LetterFillGame(appState: widget.appState, level: level),
          ),
        );
      case GameMiniType.numberPath:
      case GameMiniType.wordForest:
      case GameMiniType.mixedQuiz:
        await Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) =>
                LessonTrailGame(appState: widget.appState, level: level)));
    }
    // Nach Rueckkehr: Fortschritt neu laden damit neue Sterne sichtbar sind.
    await _load();
  }

  GameUnlockState _unlockOf(GameId id) =>
      _unlocks[id] ?? const GameUnlockState(unlocked: true);

  void _comingSoon(GameDefinition game) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ComingSoonSheet(
        game: game,
        reduceMotion: _reduceMotion,
      ),
    );
  }

  void _locked(GameDefinition game, GameUnlockState state) {
    LumoCompanionRequests.instance
        .recordInteraction(LumoInteractionKind.lockedGameTapped);
    final text = switch (state.reason) {
      GameLockReason.needsPreviousGame =>
        'Spiele zuerst ${GameCatalog.byId(state.previous!).title}.',
      GameLockReason.needsEarnedStars =>
        'Dir fehlen noch ${state.missingStars} verdiente Sterne.',
      GameLockReason.none => '',
    };
    if (widget.appState.state.settings.voiceEnabled) {
      LumoVoice.instance.speak('${game.title} ist noch gesperrt. $text',
          style: VoiceStyle.explain);
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('${game.title} ist noch gesperrt. $text'),
        backgroundColor: LumoColors.orange,
        duration: const Duration(seconds: 2),
      ));
  }

  /// Öffnet ein Spiel, wenn die Domain es freigibt und es existiert.
  void _openGame(GameId id, VoidCallback launch) {
    if (_launchingGame) return;
    final game = GameCatalog.byId(id);
    final state = _unlockOf(id);
    if (!state.unlocked) return _locked(game, state);
    if (game.availability != GameAvailability.playable) {
      return _comingSoon(game);
    }
    LumoCompanionRequests.instance
        .recordInteraction(LumoInteractionKind.gameRequested);
    launch();
  }

  VoidCallback _launcherFor(SpielweltRoute route) {
    if (route.isNative) {
      return () => _launch3D(route.target);
    }
    return switch (route.identity) {
      'logic' => _launchLogic,
      'memory' => _launchMemory,
      'connectFour' => _launchConnectFour,
      'quizShow' => _launchLumoMeister,
      _ => () {},
    };
  }

  List<SpielweltPortal> _portals() {
    return [
      for (final route in SpielweltRoutes.all)
        if (route.identity == 'logic')
          SpielweltPortal.logic(onOpen: _launchLogic)
        else if (route.identity == 'world')
          SpielweltPortal.world(onOpen: _launchWorld)
        else if (route.identity == 'chess')
          SpielweltPortal.chess(onOpen: _launchChess)
        else if (route.identity == 'skypost')
          SpielweltPortal.skypost(onOpen: () => _launch3D('skypost'))
        else if (route.identity == 'stars')
          SpielweltPortal.stars(onOpen: _launchStars)
        else if (route.identity == 'escape')
          SpielweltPortal.escape(onOpen: _launchEscape)
        else if (route.identity == 'connectFour')
          SpielweltPortal.connectFour(onOpen: _launchConnectFour)
        else if (route.identity == 'quizShow')
          SpielweltPortal.quizShow(onOpen: _launchLumoMeister)
        else
          SpielweltPortal(
            game: GameCatalog.byId(route.gameId!),
            state: _unlockOf(route.gameId!),
            semanticTitle: route.semanticTitle,
            onOpen: () => _openGame(route.gameId!, _launcherFor(route)),
          ),
    ];
  }

  bool get _reduceMotion {
    final settings = widget.appState.state.settings;
    return settings.reduceAnimations ||
        settings.calmMode ||
        MediaQuery.disableAnimationsOf(context);
  }

  @override
  Widget build(BuildContext context) {
    final runtime = _repo.buildRuntime(_stars,
        preservedUnlocked: _preservedLevels, proven: _proven);
    final totalStars = runtime.fold<int>(0, (sum, r) => sum + r.starsEarned);
    final maxStars = GameLevelCatalog.playableLevels.fold<int>(
      0,
      (s, l) => s + l.maxStars,
    );
    final unlockedCount = runtime.where((r) => !r.locked).length;

    final content = !_loaded
        ? const Center(
            child: CircularProgressIndicator(color: LumoVisualTokens.cyan),
          )
        : widget.appState.state.settings.requireDailyMissionForGames &&
                !widget.appState.canPlayToday
            ? ListView(padding: const EdgeInsets.all(16), children: [
                LumoMissionJourney(
                    appState: widget.appState,
                    onSubject: (subject) {
                      widget.appState.update(widget.appState.state.copyWith(
                          subject: subject,
                          unit: 'Alle',
                          sessionKind: LumoSessionKind.quickPractice));
                      widget.onSection?.call(LumoSection.exercises);
                    }),
              ])
            : CustomScrollView(
                slivers: [
                  // Keep every established portal; the living economy has its own entry.
                  // available, with original Lumo artwork and clear toy icons.
                  SliverToBoxAdapter(
                    child: SpielweltHub(
                      portals: _portals(),
                      stars: widget.appState.state.stars,
                      reduceMotion: _reduceMotion,
                      onAdventure: () => _openGame(
                        GameId.jumpRun,
                        () => _launch3D('run'),
                      ),
                      onEnterNative3D: () async {
                        if (!await _allowLaunch() || !mounted) return;
                        await _launch3D('games');
                      },
                      onHome: () => widget.onSection?.call(LumoSection.home),
                      onLearn: () => widget.onSection?.call(LumoSection.learn),
                      onTests: () => widget.onSection?.call(LumoSection.tests),
                      onParents: () =>
                          widget.onSection?.call(LumoSection.settings),
                      onProgress: () =>
                          widget.onSection?.call(LumoSection.profile),
                      onSettings: () =>
                          widget.onSection?.call(LumoSection.settings),
                    ),
                  ),
                  // Retain the original native campaigns as distinct, directly
                  // reachable adventures. The village shares the existing save path.
                  SliverToBoxAdapter(
                    child: LumoNightScope(
                      child: Material(
                        type: MaterialType.transparency,
                        child: Column(
                          key: const PageStorageKey('games-original-3d'),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const ListTile(
                              leading: Icon(Icons.explore_rounded,
                                  color: LumoVisualTokens.cyanBright),
                              title: Text('Originale 3D-Abenteuer'),
                              subtitle: Text(
                                  'Bauwelt, Schatzsuche und Dorfwirtschaft'),
                            ),
                            ListTile(
                              key: const ValueKey('spielwelt-original-build'),
                              leading: const Icon(Icons.construction_rounded),
                              title: const Text('Bauwelt · 12 Kapitel'),
                              subtitle:
                                  const Text('Die eigenständige Baukampagne'),
                              trailing: const Icon(Icons.play_arrow_rounded),
                              onTap: () => _openGame(
                                  GameId.build, () => _launch3D('build')),
                            ),
                            ListTile(
                              key:
                                  const ValueKey('spielwelt-original-treasure'),
                              leading: const Icon(Icons.diamond_outlined),
                              title: const Text('Schatzsuche'),
                              subtitle: const Text(
                                  'Das ursprüngliche Inselabenteuer'),
                              trailing: const Icon(Icons.play_arrow_rounded),
                              onTap: () => _openGame(
                                  GameId.treasure, () => _launch3D('treasure')),
                            ),
                            ListTile(
                              key: const ValueKey(
                                  'spielwelt-original-settlement'),
                              leading: const Icon(Icons.home_work_rounded),
                              title: const Text('Dorf & Wirtschaft'),
                              subtitle: const Text(
                                  'Dein bestehendes Dorf weiterentwickeln'),
                              trailing: const Icon(Icons.play_arrow_rounded),
                              onTap: () =>
                                  _launch3D('settlement', livingVillage: true),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Retain the original card game, local games and the Flame
                  // adventure alongside the primary 3D and Star Trail portals.
                  SliverToBoxAdapter(
                    child: LumoNightScope(
                      child: Material(
                        type: MaterialType.transparency,
                        child: ExpansionTile(
                          key: const PageStorageKey('games-extra-modes'),
                          leading: const Icon(Icons.extension_rounded,
                              color: LumoVisualTokens.cyanBright),
                          title: const Text('Zusätzliche Spielmodi'),
                          subtitle: const Text(
                              'Sternenpfad, Würfel, Vier gewinnt und Abenteuer'),
                          children: [
                            // Preserve the existing Flame adventure-first order.
                            _AdventureCard(onPlay: _launchAdventure),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                              child: _GameGrid(
                                onConnectFour: _launchConnectFour,
                                onDiceRace: _launchDiceRace,
                              ),
                            ),
                            LumoNightScope(
                              child: Material(
                                type: MaterialType.transparency,
                                child: ExpansionTile(
                                  leading: const Icon(Icons.tune_rounded,
                                      color: LumoVisualTokens.cyanBright),
                                  title: const Text('3D-Profiloptionen'),
                                  subtitle: const Text(
                                      'Keine Aufgaben während des Rennens'),
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: _kartOptions(),
                                    )
                                  ],
                                ),
                              ),
                            ),
                            _VsLumoCard(
                              title: 'Sternenpfad · Kartenabenteuer',
                              subtitle: 'Kooperatives Kartenabenteuer mit Lumo',
                              emoji: '⭐',
                              gradient: const [
                                Color(0xFF6D4BC3),
                                Color(0xFF2C68B8)
                              ],
                              onPlay: _launchStarTrail,
                            ),
                            _VsLumoCard(
                              title: 'Wolkeninseln · 3D-Jump',
                              subtitle: 'Springe mit Lumo von Insel zu Insel',
                              emoji: '☁️',
                              gradient: const [
                                Color(0xFF41A993),
                                Color(0xFF237568)
                              ],
                              onPlay: () => _launch3D('jump'),
                            ),
                            _HeaderStrip(
                              totalStars: totalStars,
                              maxStars: maxStars,
                              unlockedCount: unlockedCount,
                              levelCount: runtime.length,
                            ),
                            _LevelMap(runtime: runtime, onTap: _onLevelTap),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
    return widget.drawBackground ? SpielweltBackdrop(child: content) : content;
  }

  /// Klasse und Fach, mit denen das Kart startet (für ältere Kart-Stände).
  Widget _kartOptions() {
    Widget dropdown<T>({
      required Key key,
      required T value,
      required List<DropdownMenuItem<T>> items,
      required ValueChanged<T?>? onChanged,
    }) =>
        DropdownButton<T>(
          key: key,
          value: value,
          items: items,
          onChanged: onChanged,
          dropdownColor: LumoVisualTokens.navigation,
          iconEnabledColor: LumoVisualTokens.cyanBright,
          underline: const SizedBox.shrink(),
          style: const TextStyle(
            fontFamily: 'Nunito',
            color: LumoVisualTokens.white,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        );
    return Wrap(spacing: 14, runSpacing: 0, children: [
      dropdown<int>(
        key: const ValueKey('kart-grade'),
        value: _kartGrade ?? widget.appState.state.grade,
        items: [
          for (var grade = 1; grade <= 4; grade++)
            DropdownMenuItem(value: grade, child: Text('$grade. Klasse'))
        ],
        onChanged:
            _launchingGame ? null : (grade) => _saveKartOptions(grade: grade),
      ),
      dropdown<String>(
        key: const ValueKey('kart-subject'),
        value: _kartSubject ?? 'Mathematik',
        items: [
          for (final subject in const [
            'Mathematik',
            'Deutsch',
            'Sachunterricht',
            'Logik'
          ])
            DropdownMenuItem(value: subject, child: Text(subject))
        ],
        onChanged: _launchingGame
            ? null
            : (subject) => _saveKartOptions(subject: subject),
      ),
    ]);
  }
}

/// „Kommt bald“ für Spiele, die es noch nicht gibt. Beim Rhythmusspiel tanzt
/// Lumo mit Kopfhörern, sonst winkt er; es wird nichts Spielbares vorgetäuscht.
class _ComingSoonSheet extends StatelessWidget {
  const _ComingSoonSheet({required this.game, required this.reduceMotion});
  final GameDefinition game;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final pose = game.id == GameId.rhythm
        ? LumoDesignFoxPose.spielweltDance
        : LumoDesignFoxPose.spielweltWave;
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xF2123F86), Color(0xF2071A3E)],
          ),
          border: Border.all(color: const Color(0xCC53DDFD), width: 2),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          LumoCharacter(
            pose: pose,
            celebratePose: null,
            size: 150,
            shadow: false,
            reduceMotion: reduceMotion,
          ),
          Text('${game.title} kommt bald!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: LumoVisualTokens.white)),
          const SizedBox(height: 4),
          Text(game.tagline,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFE6F4FF))),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF1E9BE8),
                shape: const StadiumBorder(
                    side: BorderSide(color: Color(0xFFBDF4FF), width: 2)),
              ),
              child: const Text('Okay',
                  style: TextStyle(
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w900,
                      fontSize: 18)),
            ),
          ),
        ]),
      ),
    );
  }
}

class _GameGrid extends StatelessWidget {
  const _GameGrid({
    required this.onConnectFour,
    required this.onDiceRace,
  });

  final VoidCallback onConnectFour;
  final VoidCallback onDiceRace;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _GameTile(
        title: 'Vier gewinnt',
        subtitle: 'Baue zuerst eine Reihe aus 4!',
        art: const _ConnectFourArt(),
        onPlay: onConnectFour,
      ),
      _GameTile(
        title: 'Würfel-Wettlauf',
        subtitle: 'Wer ist zuerst am Stern?',
        art: const _IconArt(
            Icons.casino_rounded, [Color(0xFF34D399), Color(0xFF0B7A5A)]),
        onPlay: onDiceRace,
      ),
    ];
    return LayoutBuilder(builder: (context, constraints) {
      const gap = 10.0;
      final largeText = MediaQuery.textScalerOf(context).scale(14) > 21;
      final columns = constraints.maxWidth >= 620 && !largeText ? 2 : 1;
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(spacing: gap, runSpacing: gap, children: [
        for (final tile in tiles) SizedBox(width: width, child: tile),
      ]);
    });
  }
}

class _GameTile extends StatelessWidget {
  const _GameTile({
    required this.title,
    required this.subtitle,
    required this.art,
    required this.onPlay,
  });

  final String title;
  final String subtitle;
  final Widget art;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onPlay,
          child: Ink(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: LumoVisualTokens.glass.withOpacity(.72),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: LumoVisualTokens.cyan.withOpacity(.6)),
              boxShadow: [
                BoxShadow(
                    color: LumoVisualTokens.cyan.withOpacity(.2),
                    blurRadius: 14),
              ],
            ),
            child: Row(children: [
              SizedBox(
                width: 72,
                height: 80,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: art,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 11,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        color: LumoVisualTokens.white,
                        fontSize: 17,
                        height: 1.1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        color: LumoVisualTokens.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Row(children: [
                      Text('Spielen',
                          style: TextStyle(
                              color: LumoVisualTokens.cyanBright,
                              fontWeight: FontWeight.w800)),
                      Icon(Icons.arrow_forward_rounded,
                          color: LumoVisualTokens.cyanBright, size: 20),
                    ]),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _IconArt extends StatelessWidget {
  const _IconArt(this.icon, this.colors);
  final IconData icon;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: LayoutBuilder(
          builder: (context, c) => Center(
            child: Icon(icon,
                size: c.biggest.shortestSide * .62,
                color: Colors.white,
                shadows: const [
                  Shadow(color: Color(0x99FFFFFF), blurRadius: 14),
                ]),
          ),
        ),
      );
}

/// Drei echte Lumo-Cards-Karten im Fächer.
class _ConnectFourArt extends StatelessWidget {
  const _ConnectFourArt();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF2D6FE0), Color(0xFF123A8C)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: CustomPaint(
          painter: _ConnectFourPainter(),
          child: SizedBox.expand(),
        ),
      );
}

class _ConnectFourPainter extends CustomPainter {
  const _ConnectFourPainter();

  static const _pattern = [
    '.......',
    '...y...',
    '..ry...',
    '.yrry..',
    'ryyrrr.',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 8.0;
    final cell =
        math.min((size.width - 2 * pad) / 7, (size.height - 2 * pad) / 5);
    final left = (size.width - cell * 7) / 2;
    final top = (size.height - cell * 5) / 2;
    final glow = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    for (var row = 0; row < _pattern.length; row++) {
      for (var col = 0; col < 7; col++) {
        final center =
            Offset(left + cell * (col + .5), top + cell * (row + .5));
        final color = switch (_pattern[row][col]) {
          'r' => const Color(0xFFFF4D6D),
          'y' => const Color(0xFFFFD84D),
          _ => const Color(0xFF0B2350),
        };
        if (_pattern[row][col] != '.') {
          canvas.drawCircle(
              center, cell * .48, glow..color = color.withOpacity(.6));
        }
        canvas.drawCircle(center, cell * .4, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─────────────────── LUMO KART (breit) ───────────────────

class _HeaderStrip extends StatelessWidget {
  const _HeaderStrip({
    required this.totalStars,
    required this.maxStars,
    required this.unlockedCount,
    required this.levelCount,
  });
  final int totalStars;
  final int maxStars;
  final int unlockedCount;
  final int levelCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 6),
      child: LumoGlassCard(
        padding: const EdgeInsets.fromLTRB(10, 11, 16, 11),
        radius: 24,
        borderColor: LumoVisualTokens.gold.withValues(alpha: .55),
        child: Row(
          children: [
            const LumoFoxPose(pose: LumoDesignFoxPose.avatar, size: 52),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Lumos Abenteuer',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: LumoVisualTokens.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$unlockedCount von $levelCount Lernlevels offen',
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: LumoVisualTokens.muted,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  children: [
                    const Icon(Icons.star_rounded,
                        color: LumoVisualTokens.gold, size: 24),
                    const SizedBox(width: 2),
                    Text(
                      '$totalStars',
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: LumoVisualTokens.white,
                      ),
                    ),
                  ],
                ),
                Text(
                  'von $maxStars',
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: LumoVisualTokens.muted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────── ADVENTURE-KARTE ───────────────────

class _AdventureCard extends StatefulWidget {
  const _AdventureCard({required this.onPlay});
  final VoidCallback onPlay;

  @override
  State<_AdventureCard> createState() => _AdventureCardState();
}

class _AdventureCardState extends State<_AdventureCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          final pulse = 0.92 + _ctrl.value * 0.08;
          return GestureDetector(
            onTap: widget.onPlay,
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: <Color>[
                    Color(0xFFF97316), // orange
                    Color(0xFFEC4899), // pink
                    Color(0xFF7C3AED), // lila
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFF97316).withOpacity(0.4 * pulse),
                    blurRadius: 24 * pulse,
                    offset: const Offset(0, 8),
                    spreadRadius: -2,
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Animierter Lumo-Avatar
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Transform.scale(
                        scale: pulse,
                        child: const Text('🦊', style: TextStyle(fontSize: 38)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.25),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'NEU',
                                style: TextStyle(
                                  fontFamily: 'Nunito',
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text('⭐', style: TextStyle(fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Lumos Jump Adventure · 2D',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w900,
                            fontSize: 19,
                            color: Colors.white,
                            shadows: [
                              Shadow(
                                color: Color(0x40000000),
                                blurRadius: 4,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Spring durch 5 Welten, sammle Sterne, knack die Truhe!',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: Colors.white,
                            height: 1.25,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Color(0xFFF97316),
                      size: 26,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────── LEVEL-MAP ───────────────────

class _LevelMap extends StatelessWidget {
  const _LevelMap({required this.runtime, required this.onTap});
  final List<GameLevelRuntime> runtime;
  final ValueChanged<GameLevelRuntime> onTap;

  @override
  Widget build(BuildContext context) {
    // Gruppiert nach Block (1-5), je 10 Level, in gewundenem Pfad.
    final groups = <int, List<GameLevelRuntime>>{};
    for (final rt in runtime) {
      final block = GameLevelCatalog.blockOf(rt.level.id);
      groups.putIfAbsent(block, () => <GameLevelRuntime>[]).add(rt);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final block in groups.keys) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 14, 8, 6),
            child: _BlockBanner(
              block: block,
              title: GameLevelCatalog.blockTitle(block),
            ),
          ),
          _PathSegment(levels: groups[block]!, onTap: onTap),
        ],
      ],
    );
  }
}

class _BlockBanner extends StatelessWidget {
  const _BlockBanner({required this.block, required this.title});
  final int block;
  final String title;

  Color _accent() {
    switch (block) {
      case 1:
        return LumoColors.orange;
      case 2:
        return LumoColors.blue;
      case 3:
        return LumoColors.purple;
      case 4:
        return LumoColors.teal;
      default:
        return LumoColors.gold;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accent();
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(LumoRadius.pill),
          ),
          child: Text(
            'Block $block',
            style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: 0.6,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: LumoVisualTokens.white,
            ),
          ),
        ),
      ],
    );
  }
}

/// Ein 10-Level-Pfad als gewundener Schlangenweg.
class _PathSegment extends StatelessWidget {
  const _PathSegment({required this.levels, required this.onTap});
  final List<GameLevelRuntime> levels;
  final ValueChanged<GameLevelRuntime> onTap;

  @override
  Widget build(BuildContext context) {
    // 2 Spalten, abwechselnd links/rechts versetzt fuer Schlangenpfad.
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        const cellHeight = 96.0;
        return SizedBox(
          height: cellHeight * levels.length / 2 + cellHeight,
          width: width,
          child: Stack(
            children: [
              CustomPaint(
                size: Size(width, cellHeight * levels.length / 2 + cellHeight),
                painter: _PathPainter(
                  levelCount: levels.length,
                  width: width,
                  cellHeight: cellHeight,
                ),
              ),
              for (var i = 0; i < levels.length; i++)
                Positioned(
                  left: _xFor(i, width),
                  top: i * (cellHeight / 2),
                  child: _LevelCircle(
                    runtime: levels[i],
                    onTap: () => onTap(levels[i]),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  double _xFor(int i, double width) {
    // Schlangen-Pfad: alle 2 Schritte wechseln zwischen 3 Spalten
    final lane = i % 4;
    const circleSize = 74.0;
    final centers = <double>[
      width * 0.20,
      width * 0.50,
      width * 0.80,
      width * 0.50,
    ];
    return centers[lane] - circleSize / 2;
  }
}

class _PathPainter extends CustomPainter {
  _PathPainter({
    required this.levelCount,
    required this.width,
    required this.cellHeight,
  });
  final int levelCount;
  final double width;
  final double cellHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final dotPaint = Paint()..color = const Color(0xFFFFB347).withOpacity(0.4);
    // Punkte-Linie statt Linie - kindgerechter Pfad-Stil.
    final lanes = <double>[
      width * 0.20,
      width * 0.50,
      width * 0.80,
      width * 0.50,
    ];
    for (var i = 0; i < levelCount - 1; i++) {
      final startX = lanes[i % 4];
      final endX = lanes[(i + 1) % 4];
      final startY = i * (cellHeight / 2) + 37;
      final endY = (i + 1) * (cellHeight / 2) + 37;
      const steps = 6;
      for (var s = 1; s < steps; s++) {
        final t = s / steps;
        final x = startX + (endX - startX) * t;
        final y = startY + (endY - startY) * t;
        canvas.drawCircle(Offset(x, y), 4, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) => false;
}

class _LevelCircle extends StatelessWidget {
  const _LevelCircle({required this.runtime, required this.onTap});
  final GameLevelRuntime runtime;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final locked = runtime.locked;
    final perfect = runtime.isPerfect;
    final isCurrent = runtime.isCurrent;
    const size = 74.0;
    final bg = locked
        ? const Color(0xFFE5E5E5)
        : (perfect ? LumoColors.gold : LumoColors.orange);
    final border = isCurrent ? LumoColors.gold : Colors.white;
    return GestureDetector(
      onTap: locked ? null : onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: Border.all(color: border, width: isCurrent ? 4 : 3),
              boxShadow: [
                if (!locked)
                  BoxShadow(
                    color: bg.withOpacity(isCurrent ? 0.6 : 0.35),
                    blurRadius: isCurrent ? 18 : 10,
                    offset: const Offset(0, 4),
                    spreadRadius: isCurrent ? 1 : 0,
                  ),
              ],
            ),
            alignment: Alignment.center,
            child: locked
                ? const Icon(Icons.lock_rounded, color: Colors.white, size: 28)
                : isCurrent
                    ? const Text('🦊', style: TextStyle(fontSize: 36))
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${runtime.level.id}',
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                          if (runtime.starsEarned > 0)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: List<Widget>.generate(
                                  math.min(runtime.starsEarned, 3),
                                  (_) => const Text(
                                    '⭐',
                                    style: TextStyle(fontSize: 10),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
          ),
          if (!locked) ...[
            const SizedBox(height: 2),
            Text(
              runtime.level.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: LumoColors.ink700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────── DETAIL-SHEET ───────────────────

class _LevelDetailSheet extends StatelessWidget {
  const _LevelDetailSheet({required this.runtime, required this.onPlay});
  final GameLevelRuntime runtime;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final level = runtime.level;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE0E0E0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: LumoColors.orangeSurface,
                  borderRadius: BorderRadius.circular(LumoRadius.md),
                ),
                child: Text(
                  level.miniType.emoji,
                  style: const TextStyle(fontSize: 28),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Level ${level.id}: ${level.title}',
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: LumoColors.ink900,
                      ),
                    ),
                    Text(
                      '${level.subject} · ${level.miniType.germanLabel}',
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: LumoColors.ink500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E6),
              borderRadius: BorderRadius.circular(LumoRadius.sm),
            ),
            child: Row(
              children: [
                const Text('🎯', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    level.learningGoal,
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: LumoColors.ink700,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (runtime.evidenceNote != null) ...[
            const SizedBox(height: 10),
            Text(
              runtime.evidenceNote!,
              key: const ValueKey('level-evidence-note'),
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: LumoColors.ink700,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: List<Widget>.generate(level.maxStars, (i) {
              final earned = i < runtime.starsEarned;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(
                  earned ? '⭐' : '☆',
                  style: TextStyle(
                    fontSize: 28,
                    color: earned ? null : LumoColors.ink300,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: LumoColors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(LumoRadius.pill),
                ),
                elevation: 0,
              ),
              onPressed: () {
                HapticFeedback.mediumImpact();
                onPlay();
              },
              child: const Text(
                'Level starten',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════
// MULTIPLAYER-SEKTION: 3 Spiele gegen Lumo als KI-Gegner
// ════════════════════════════════════════════════════════════════════════
// Heinz' Wunsch (Mai 2026):
//   - Memory mit Lumo (12 Paare, jedes genau 2x)
//   - Vier gewinnt mit Lumo (6x7 Brett, Lumo blockt + gewinnt)
//   - Wuerfel-Wettlauf (Mensch-aergere-dich-nicht light, 30 Felder)
// Statt der Kart-Karte. Lumo spielt jeweils aktiv mit, nicht nur Zufall.

class _VsLumoCard extends StatelessWidget {
  const _VsLumoCard({
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.gradient,
    required this.onPlay,
  });

  final String title;
  final String subtitle;
  final String emoji;
  final List<Color> gradient;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPlay,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(LumoRadius.lg),
          boxShadow: [
            BoxShadow(
              color: gradient.first.withOpacity(0.30),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.22),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(emoji, style: const TextStyle(fontSize: 30)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withOpacity(0.92),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.play_arrow_rounded,
                color: gradient.last,
                size: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
