import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app/app_state.dart';
import '../app/app_theme.dart';
import '../widgets/shell/left_navigation.dart';
import 'lumo_companion_host.dart';
import '../widgets/fox/lumo_companion_requests.dart';
import '../widgets/fox/lumo_free_companion.dart';
import '../widgets/fox/stage/lumo_actor_library.dart';
import '../core/lumo_asset_paths.dart';
import '../features/kart_friends/kart_friends_inbox.dart';
import '../features/onboarding/lumo_intro_tour.dart';
import '../features/companion/lumo_lottie.dart';
import '../features/agent/lumo_agent_content.dart';
import '../features/games/games_content.dart';
import '../features/games/spielwelt/spielwelt_hub.dart';
import '../features/home/home_content.dart';
import '../features/teacher_mode/lumo_akademie_screen.dart';
import '../features/tests/lumo_tests_screen.dart';
import '../features/learning/learning_content.dart';
import '../features/learning/learning_navigation.dart';
import '../features/reading/reading_content.dart';
import '../features/shared/widgets/lumo_section_transition.dart';
import '../features/sections/section_content.dart';
import '../features/settings/settings_content.dart';
import '../widgets/scan_screen.dart';
import '../widgets/parent_lock_dialog.dart';
import '../widgets/profile_screen.dart';
import '../core/achievements/achievement_tracker.dart';
import '../core/achievements/achievement_events.dart';
import '../core/achievements/achievement_repository.dart';
import '../core/achievements/lumo_achievement.dart';
import '../core/lumo_ai_proxy_client.dart';
import '../core/lumo_companion_agent.dart';
import '../features/home/widgets/lumo_home_life.dart';
import '../core/lumo_voice.dart';
import '../core/parent_lock.dart';
import '../core/lumo_sound.dart';
import '../core/lumo_music.dart';
import '../core/lumo_interaction_feedback_policy.dart';
import '../core/user_profile.dart';
import '../core/embedded_game_service.dart';
import '../widgets/design/lumo_design_system.dart';
import '../widgets/design/lumo_motion.dart';
import '../theme/lumo_visual_tokens.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    this.profile,
    this.initialSection,
    this.deepLinkRequestId = 0,
    this.menuMusic,
  });

  final UserProfile? profile;

  /// Optionale Start-Sektion. Wenn die App ueber einen Deep-Link vom
  /// Godot-3D-Hub (lumolernen://open?section=...) cold-startet, landet
  /// hier z.B. LumoSection.learn - der Shell oeffnet dann direkt den
  /// Lern-Bereich statt das Home.
  final LumoSection? initialSection;

  /// Changes for every platform navigation event, including repeated links to
  /// the same section after the child has navigated elsewhere.
  final int deepLinkRequestId;

  /// Lets widget tests exercise the real scope with mocked native playback.
  final LumoMusic? menuMusic;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _appState = LumoAppState();
  final _learningNavigation = LearningNavigation();
  final _coreConversation = LearningConversationEntry();
  final _menuMusicOwner = Object();
  late final LumoMusic? _menuMusic = widget.menuMusic ??
      (LumoMusic.nativeMenuEnabled ? LumoMusic.instance : null);
  bool _menuRouteCurrent = false;
  bool _menuForeground = false;
  LumoSection? _pendingMenuSection;
  GlobalKey _coreSubtreeKey = GlobalKey(debugLabel: 'core-learning-content');
  String? _coreSubtreeScope;
  int _browsingProfileGeneration = 0;
  late final _embeddedGames = EmbeddedGameService(
    appState: _appState,
    onDestination: (section) {
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      _navigateTo(section);
    },
  );

  // Aggressiver Warmup-Layer (Heinz Screenshot 2026-05-21:
  // 'Verbindung zum KI-Server nicht moeglich'). Render Free-Tier
  // schlaeft nach 15min ein. Wir halten ihn wach solange die App
  // im Vordergrund ist.
  final _proxyClient = const LumoAiProxyClient();
  Timer? _keepAliveTimer;
  StreamSubscription<LumoAchievement>? _achievementSubscription;
  late final AchievementTracker _achievements = AchievementTracker(_appState);
  LumoLearningEvent? _lastAchievementEvent;
  int _navigationRequest = 0;
  bool _parentAreaOpen = false;
  bool _criticalTileArtWarmupStarted = false;

  late final AnimationController _fadeCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1.0,
  );

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    binding.addObserver(this);
    _menuForeground = binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
    _pendingMenuSection = widget.initialSection;
    _appState.addListener(_syncMenuMusic);
    final profile = widget.profile;
    if (profile != null) {
      // 2026-06-04: LumoCompanionAgent angeschlossen. Vorher war die Greeting
      // statisch ('Hallo X! Womit wollen wir heute lernen?'). Jetzt nutzt
      // Lumo seine event-basierte Persoenlichkeits-Engine (12+ Reaktionen
      // wie 'mission_start', 'success_streak', 'wrong_3'). Greeting kommt
      // aus reactToEvent('app_opened') + Personalisierung mit Kindernamen.
      const agent = LumoCompanionAgent();
      final greeting =
          'Hallo ${profile.name}!\n${agent.reactToEvent('app_opened')}';
      _appState.update(
        _appState.state.copyWith(
          childName: profile.name,
          grade: profile.grade,
          lumoMessage: greeting,
        ),
      );
    }
    // Ein per „Öffnen mit Lumo“ angekommener Freundes-Geist (Lumo Kart).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted)
        unawaited(KartFriendsInbox.checkIncoming(context, _appState));
      // Schul-Demo 24.11.2026: Lumo-Intro einmal beim ersten Start
      // (überspringbar, nicht bei Deep-Links aus dem Godot-Hub).
      if (mounted && widget.initialSection == null) {
        unawaited(LumoIntroTour.maybeShowFirstRun(context));
      }
    });
    // Deep-Link vom Godot-Hub: direkt in die angefragte Section springen.
    final deepSection = widget.initialSection;
    if (deepSection != null && deepSection != _appState.state.section) {
      if (_requiresLoadedSettings(deepSection)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _navigateTo(deepSection);
        });
      } else {
        _appState.update(_appState.state.copyWith(section: deepSection));
      }
    }
    _loadSettings();
    _embeddedGames.start();
    // 2026-06-04: Achievement-Tracker hydrieren + Unlock-Toast-Listener.
    _hydrateAchievements();
    LumoCompanionRequests.instance.learningEvents
        .addListener(_recordQuestionAchievement);
    _browsingProfileGeneration = _appState.profileGeneration;
    _appState.addListener(_syncLearningProfile);
    _appState.addListener(_closeParentArea);
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.deepLinkRequestId == widget.deepLinkRequestId) return;
    final target = widget.initialSection;
    if (target == null) return;
    _pendingMenuSection = target;
    _syncMenuMusic();
    final request = widget.deepLinkRequestId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || request != widget.deepLinkRequestId) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
      unawaited(_navigateTo(target));
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _menuRouteCurrent = ModalRoute.isCurrentOf(context) ?? true;
    _syncMenuMusic();
    if (_criticalTileArtWarmupStarted) return;
    _criticalTileArtWarmupStarted = true;
    // The bundled dashboard bitmaps are frequently first decoded only
    // after onboarding. Warm only the four tiny Bento icons and the home
    // backdrop; never stall navigation or preload every 3D/game texture.
    for (final asset in const <String>[
      'assets/lumo_design/bg/bg_glass_islands.png',
      'assets/lumo_design/icons/book_open.png',
      'assets/lumo_design/icons/gamepad.png',
      'assets/lumo_design/icons/trophy_gold.png',
      'assets/lumo_design/icons/treasure_chest.png',
    ]) {
      unawaited(precacheImage(AssetImage(asset), context,
          onError: (error, stackTrace) {
        debugPrint('Lumo home asset cache skipped: $asset');
      }));
    }
  }

  /// 2026-06-04: Lumo Achievements Live-System. Tracker laed Persistence
  /// und bindet einen Unlock-Stream-Listener, der bei jedem freigeschalteten
  /// Achievement einen prominenten Toast/Burst zeigt.
  Future<void> _hydrateAchievements() async {
    _achievementSubscription =
        _achievements.unlockStream.listen(_onAchievementUnlock);
    await _achievements.refresh();
  }

  void _recordQuestionAchievement() {
    final requests = LumoCompanionRequests.instance;
    final events = requests.learningEvents.value;
    if (events.isEmpty || identical(events.last, _lastAchievementEvent)) return;
    final event = events.last;
    _lastAchievementEvent = event;
    if (event.kind != LumoLearningEventKind.childAskedQuestion) return;
    final task = requests.taskContext.value;
    if (task?.profileGeneration != null &&
        task!.profileGeneration != _appState.profileGeneration) {
      return;
    }
    // Capture before the first await. A later profile switch cannot assign
    // the accepted question to the replacement child.
    final source = _appState.captureLearningProfile();
    unawaited(() async {
      try {
        final owner = await source;
        await recordAchievementParticipation(
            _appState, owner, AchievementParticipation.question);
      } catch (_) {/* No durable evidence means no promised bonus. */}
    }());
  }

  void _onAchievementUnlock(LumoAchievement a) {
    if (!mounted) return;
    // Learning and conversations keep their route ownership. The nonmodal
    // notice below still announces their durably unlocked achievement.
    _showAchievementBurstOverlay(a);
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        backgroundColor: const Color(0xFF7C2D12),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 90),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LumoRadius.lg),
        ),
        content: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.22),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(a.emoji, style: const TextStyle(fontSize: 26)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '🏆 Achievement!',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFFCD34D),
                      letterSpacing: 0.6,
                    ),
                  ),
                  Text(
                    a.title,
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.amber.withOpacity(0.30),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                '${a.rewardStars} ★\nabholen',
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _closeParentArea() {
    if (_appState.state.section != LumoSection.settings) {
      _parentAreaOpen = false;
    }
  }

  Future<void> _loadSettings() async {
    await ParentLock.instance.refresh();
    await _appState.ensureSettingsLoaded();
    if (!mounted) return;
    final settings = _appState.state.settings;
    await LumoVoice.instance.configure(
      enabled: settings.voiceEnabled,
      rate: settings.voiceRate,
      pitch: settings.voicePitch,
      cloudVoiceEnabled: settings.cloudVoiceEnabled,
      voiceServerUrl: settings.aiProxyUrl,
      localVoiceLicenseAccepted: settings.localVoiceLicenseAccepted,
      identity: LumoVoiceIdentity.freeOffline,
    );
    try {
      await _appState.loadLearningProfile();
      await _appState.loadDailyMission();
    } catch (_) {}
    // Persistente Sterne/XP laden (Heinz: 'bleibt nach Neustart')
    try {
      await _appState.hydrateFromWallet();
    } catch (_) {}
    // Existing real audio files; audio initialization does not block UI.
    unawaited(LumoSound.instance.init());
    // Exact pre-recorded Lumo Frei clip. Respect preferences and do not
    // greet again when Godot deep-links back into the Flutter shell.
    if (mounted &&
        LumoInteractionFeedbackPolicy.shouldGreet(
          hasProfile: widget.profile != null,
          isDeepLink: widget.initialSection != null,
          enabled: settings.voiceEnabled,
          autoRead: settings.autoReadEnabled,
        )) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _appState.state.section != LumoSection.home) return;
        unawaited(LumoVoice.instance.speak(
          LumoInteractionFeedbackPolicy.recordedGreeting,
          style: VoiceStyle.greeting,
        ));
      });
    }
    // Sofortiger Warmup beim App-Start. Render Free-Tier schlaeft
    // nach 15min ein und braucht 30-45s zum Aufwachen - wenn das
    // Kind direkt in einen Lernmodus geht, wartet es sonst.
    _proxyClient.warmup(settings);
    _startKeepAlive();
  }

  /// Pingt den Proxy alle 14 Minuten solange die App im Vordergrund
  /// ist. Render schlaeft erst nach 15min, also bleibt der Server
  /// immer warm. Best-effort - Fehler werden geschluckt.
  void _startKeepAlive() {
    _keepAliveTimer?.cancel();
    _keepAliveTimer = Timer.periodic(const Duration(minutes: 14), (_) {
      final settings = _appState.state.settings;
      if (settings.aiProxyEnabled) {
        _proxyClient.warmup(settings);
      }
    });
  }

  Future<void> _openConversation() async {
    if (_appState.state.section == LumoSection.exercises && !_isReadingMode()) {
      await _coreConversation.open(_navigateTo);
      return;
    }
    await showLumoConversation(context,
        appState: _appState, onSection: _navigateTo);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    _menuForeground = state == AppLifecycleState.resumed;
    _syncMenuMusic();
    // Wenn App aus Background zurueckkommt: sofort warmup +
    // Keep-Alive-Timer neu starten (im Background war er pausiert).
    if (state == AppLifecycleState.resumed) {
      final settings = _appState.state.settings;
      if (settings.aiProxyEnabled) {
        _proxyClient.warmup(settings);
      }
      _startKeepAlive();
      unawaited(KartFriendsInbox.checkIncoming(context, _appState));
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _keepAliveTimer?.cancel();
      unawaited(LumoVoice.instance.stop());
    }
  }

  /// Celebrate only when no current task or dialog would lose its route.
  void _showAchievementBurstOverlay(LumoAchievement a) {
    if (!mounted) return;
    final settings = _appState.state.settings;
    if (settings.reduceAnimations ||
        settings.calmMode ||
        _appState.state.section == LumoSection.agent ||
        LumoCompanionRequests.instance.taskContext.value != null ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final navigator = Navigator.maybeOf(context, rootNavigator: true);
    if (navigator == null) return;
    final burst = PageRouteBuilder<void>(
      opaque: false,
      barrierDismissible: false,
      transitionDuration: const Duration(milliseconds: 200),
      pageBuilder: (_, __, ___) => _AchievementBurstOverlay(achievement: a),
    );
    navigator.push(burst);
    Future<void>.delayed(const Duration(milliseconds: 1600), () {
      // Another dialog may have opened meanwhile. Remove this celebration
      // only; never pop whichever route happens to be on top now.
      if (navigator.mounted && burst.isActive) navigator.removeRoute(burst);
    });
  }

  @override
  void dispose() {
    _embeddedGames.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _keepAliveTimer?.cancel();
    _achievementSubscription?.cancel();
    LumoCompanionRequests.instance.learningEvents
        .removeListener(_recordQuestionAchievement);
    _achievements.dispose();
    _appState.removeListener(_syncMenuMusic);
    final music = _menuMusic;
    if (music != null) unawaited(music.setMenuActive(_menuMusicOwner, false));
    _appState.removeListener(_syncLearningProfile);
    _appState.removeListener(_closeParentArea);
    _learningNavigation.dispose();
    _appState.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _syncMenuMusic() {
    final music = _menuMusic;
    if (music == null) return;
    final state = _appState.state;
    if (_pendingMenuSection == state.section) _pendingMenuSection = null;
    final active = _menuForeground &&
        _menuRouteCurrent &&
        _appState.settingsLoaded &&
        !_appState.resetting &&
        state.section == LumoSection.home &&
        _pendingMenuSection == null &&
        state.settings.soundEnabled &&
        !state.settings.calmMode;
    // The conversation sheet covers this route before it can enable its mic.
    unawaited(music.setMenuActive(_menuMusicOwner, active));
  }

  void _syncLearningProfile() {
    if (_browsingProfileGeneration == _appState.profileGeneration) return;
    _browsingProfileGeneration = _appState.profileGeneration;
    _learningNavigation.selectGrade(_appState.state.grade);
  }

  void _openLearningSubject(String subject) {
    _learningNavigation.selectGrade(_appState.state.grade);
    _learningNavigation.selectSubject(subject);
    _navigateTo(LumoSection.learn);
  }

  void _navigateFromMenu(LumoSection section) {
    // A menu opens the topic chooser. Only an explicit task CTA starts work.
    _navigateTo(section == LumoSection.exercises ? LumoSection.learn : section);
  }

  void _goBack() {
    final section = _appState.state.section;
    if (section == LumoSection.learn && _learningNavigation.backToSubjects()) {
      return;
    }
    _navigateTo(
        section == LumoSection.exercises || section == LumoSection.reading
            ? LumoSection.learn
            : LumoSection.home);
  }

  bool _isReadingMode() {
    final st = _appState.state;
    final subject = st.subject.trim().toLowerCase();
    final unit = st.unit.trim().toLowerCase();
    return unit == 'aktives lesen' ||
        unit == 'vorlesen' ||
        (subject == 'lesen' && (unit.isEmpty || unit == 'alle'));
  }

  Future<void> _navigateTo(LumoSection section) async {
    // A faster second tap wins; stale animation callbacks cannot navigate
    // to an outdated page or play its sound.
    final request = ++_navigationRequest;
    _pendingMenuSection = section;
    _syncMenuMusic();
    if (_appState.state.section == section) {
      unawaited(_fadeCtrl.forward());
      return;
    }
    if (_requiresLoadedSettings(section)) {
      await _appState.ensureSettingsLoaded();
      if (!mounted ||
          !_appState.settingsLoaded ||
          request != _navigationRequest) {
        return;
      }
    }
    if (!mounted) return;
    if (section == LumoSection.settings) {
      // Freiwillige Elternsperre: Ohne eingerichtete PIN öffnet der Bereich
      // direkt. Die Freigabe gilt, bis der Elternbereich verlassen wird.
      final open = await ParentLockDialog.open(context);
      if (!mounted || request != _navigationRequest) return;
      if (!open) {
        _pendingMenuSection = _appState.state.section;
        _syncMenuMusic();
        return;
      }
    }
    if (section == LumoSection.exercises) {
      _learningNavigation.selectGrade(_appState.state.grade);
      _learningNavigation.selectSubject(_appState.state.subject);
    }
    await _fadeCtrl.reverse();
    if (!mounted || request != _navigationRequest) {
      return;
    }
    _parentAreaOpen = section == LumoSection.settings;
    _appState.setSection(section);
    final settings = _appState.state.settings;
    if (LumoInteractionFeedbackPolicy.shouldPlayTap(
      soundEnabled: settings.soundEnabled,
      destinationChanged: true,
    )) {
      unawaited(LumoSound.instance.play(SoundEffect.click));
    }
    if (!settings.calmMode) {
      unawaited(HapticFeedback.selectionClick());
    }
    if (settings.voiceEnabled && settings.autoReadEnabled) {
      unawaited(LumoVoice.instance.speak(
        _appState.state.lumoMessage.replaceAll('\n', ' '),
      ));
    }
    if (mounted) await _fadeCtrl.forward();
  }

  bool _requiresLoadedSettings(LumoSection section) =>
      section == LumoSection.profile || section == LumoSection.settings;

  Future<void> _openParentSettings() => _navigateTo(LumoSection.settings);

  Future<void> _handleScannedText(String text) async {
    if (!mounted) return;
    _appState.update(
      _appState.state.copyWith(
        lumoMessage: 'Ich analysiere\ndeine Aufgabe\nkurz und ruhig.',
        mood: LumoMood.think,
      ),
    );

    final analysis = await _appState.analyzeScannedWork(text);
    if (!mounted) return;

    if (_appState.state.settings.voiceEnabled) {
      LumoVoice.instance.speak(
        analysis.childSummary,
        style: analysis.hasWeaknesses ? VoiceStyle.comfort : VoiceStyle.explain,
      );
    }

    await _fadeCtrl.reverse();
    if (!mounted) return;
    if (mounted) await _fadeCtrl.forward();
  }

  /// Bildschirme, die schon wie Heinz' Zielbilder aufgebaut sind: Die Szene
  /// liegt auf dem Handy vollflächig hinter Kopfzeile, Inhalt und Leiste.
  static LumoScene? _fullBleedScene(LumoSection section) => switch (section) {
        LumoSection.home => LumoScene.home,
        LumoSection.learn => LumoScene.learning,
        LumoSection.tests => LumoScene.tests,
        LumoSection.profile => LumoScene.profile,
        LumoSection.rewards => LumoScene.rewards,
        LumoSection.games => LumoScene.games,
        LumoSection.exercises => LumoScene.library,
        _ => null,
      };

  Widget _buildContent({bool fullBleed = false}) {
    final section = _appState.state.section;
    if (section != LumoSection.exercises || _isReadingMode()) {
      // A later real navigation gets its own subtree, even while the previous
      // section is still fading out. Width-only reparenting retains this key.
      _coreSubtreeScope = null;
    }
    switch (section) {
      case LumoSection.home:
        return HomeContent(
            appState: _appState,
            onSection: _navigateTo,
            onBrowseSubject: _openLearningSubject,
            drawBackground: !fullBleed);
      case LumoSection.games:
        return GamesContent(
          appState: _appState,
          onSection: (section) {
            if (section == LumoSection.learn) {
              _openLearningSubject(_appState.state.subject);
            } else {
              _navigateTo(section);
            }
          },
          onGameReturn: _embeddedGames.synchronize,
          drawBackground: !fullBleed,
        );
      case LumoSection.tests:
        return LumoTestsScreen(
            appState: _appState,
            onSection: _navigateTo,
            drawBackground: !fullBleed);
      case LumoSection.learn:
        return LumoAkademieScreen(
            appState: _appState,
            navigation: _learningNavigation,
            drawBackground: !fullBleed);
      case LumoSection.exercises:
        if (_isReadingMode()) {
          return ReadingContent(
            appState: _appState,
            onBack: () => _navigateTo(LumoSection.learn),
          );
        }
        final state = _appState.state;
        final scope =
            '${state.grade}:${state.subject}:${state.unit}:${state.sessionKind.name}';
        if (_coreSubtreeScope != scope) {
          _coreSubtreeScope = scope;
          _coreSubtreeKey = GlobalKey(debugLabel: 'core-learning-content');
        }
        return KeyedSubtree(
          key: _coreSubtreeKey,
          child: LearningContent(
            key: ValueKey(scope),
            appState: _appState,
            conversationEntry: _coreConversation,
          ),
        );
      case LumoSection.reading:
        return ReadingContent(
          appState: _appState,
          onBack: () => _navigateTo(LumoSection.learn),
        );
      case LumoSection.agent:
        return LumoAgentContent(appState: _appState, onSection: _navigateTo);
      case LumoSection.scanner:
        if (!_appState.state.settings.scannerEnabled) {
          return _FeatureDisabledContent(
            title: 'Foto-Hilfe ist ausgeschaltet',
            message:
                'Diese Funktion kann nur im Elternbereich wieder aktiviert werden.',
            icon: Icons.no_photography_rounded,
            onBack: () => _navigateTo(LumoSection.home),
            onParentSettings: _openParentSettings,
          );
        }
        return ScanScreen(
          onTextDetected: _handleScannedText,
          onCancel: () => _navigateTo(LumoSection.home),
        );
      case LumoSection.profile:
        return ProfileScreen(
          appState: _appState,
          onSection: _navigateTo,
          childName: _appState.state.childName,
          grade: _appState.state.grade,
          stars: _appState.state.stars,
          xp: _appState.state.xp,
          level: _appState.state.level,
          drawBackground: !fullBleed,
          // Zielbild 17.11.: Auf dem Handy trägt das Profil den Schriftzug
          // selbst; Level, Sterne und XP stehen dort in der Profilkarte.
          showWordmark: fullBleed,
        );
      case LumoSection.settings:
        // Der Elternbereich ist auf einem anderen Weg als über die Navigation
        // erreicht worden, die Sperre gilt trotzdem.
        if (ParentLock.instance.enabled && !_parentAreaOpen) {
          return _FeatureDisabledContent(
            title: 'Elternbereich ist abgesperrt',
            message: 'Dieser Bereich ist für Erwachsene und öffnet mit der PIN.',
            icon: Icons.lock_rounded,
            onBack: () => _navigateTo(LumoSection.home),
            onParentSettings: () async {
              if (await ParentLockDialog.open(context) && mounted) {
                setState(() => _parentAreaOpen = true);
              }
            },
          );
        }
        return SettingsContent(appState: _appState);
      default:
        return SectionContent(
          appState: _appState,
          section: section,
          onSection: _navigateTo,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _appState,
      builder: (context, _) {
        if (!_appState.settingsLoaded) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        final settings = _appState.state.settings;
        LumoMotion.appReduced = settings.reduceAnimations || settings.calmMode;
        final page = PopScope(
            canPop: _appState.state.section == LumoSection.home,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _goBack();
            },
            child: Scaffold(
              backgroundColor: LumoVisualTokens.night,
              body: Listener(
                behavior: HitTestBehavior.translucent,
                onPointerDown: (event) => LumoCompanionRequests.instance
                    .requestMoveTo(event.position),
                child: LayoutBuilder(builder: (context, outer) {
                  // Im geöffneten Fold haben Lernaufgaben Vorrang vor der
                  // Seitenleiste. Spiele, Home und andere Bereiche bleiben
                  // beim bisherigen responsiven Layout.
                  final section = _appState.state.section;
                  final study = section == LumoSection.learn ||
                      section == LumoSection.exercises;
                  final fullBleedScene =
                      outer.maxWidth < 720 || (study && outer.maxWidth < 880)
                          ? _fullBleedScene(section)
                          : null;
                  return Stack(children: [
                    if (fullBleedScene != null)
                      Positioned.fill(
                        child: section == LumoSection.games
                            ? const SpielweltBackdrop()
                            : LumoSceneBackground(
                                scene: fullBleedScene,
                                showPlaceholderLabel: false,
                                dimmed: true,
                              ),
                      ),
                    SafeArea(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth;
                          final mobile = width < 720 || (study && width < 880);
                          final showNav = !mobile;
                          final showProgressSidebar = width >= 900 &&
                              _appState.state.section == LumoSection.home;
                          final navWidth = width < 980 ? 160.0 : 200.0;
                          final gap = width < 980 ? 6.0 : 10.0;
                          final coreMenuPresenter =
                              section == LumoSection.exercises &&
                                      !_isReadingMode()
                                  ? _coreConversation.presentMenu
                                  : null;

                          if (mobile) {
                            final fullBleed = fullBleedScene != null;
                            final content = FadeTransition(
                              opacity: _fadeCtrl,
                              child: LumoSectionTransition(
                                sectionKey: _appState.state.section.name,
                                child: _buildContent(fullBleed: fullBleed),
                              ),
                            );
                            return Column(children: [
                              if (section != LumoSection.games &&
                                  section != LumoSection.profile)
                                LumoGreetingChrome(child: _MobileLumoHeader(
                                    appState: _appState,
                                    onFoxTap: _openConversation)),
                              Expanded(
                                  child: fullBleed
                                      // Zielbild-Seiten: Lumo steht als kleiner
                                      // Fuchs in der Szene; sein Menü bietet
                                      // dieselben Hilfen wie die Leiste.
                                      ? content
                                      : ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                              LumoRadius.lg),
                                          child: content,
                                        )),
                              if (fullBleed)
                                _LumoHelpDock(
                                    appState: _appState,
                                    onSection: _navigateTo,
                                    onAskLumo: _openConversation,
                                    menuPresenter: coreMenuPresenter,
                                    stageAware: coreMenuPresenter != null),
                              if (!fullBleed)
                                LumoCompanionHost(
                                    appState: _appState,
                                    onSection: _navigateTo,
                                    onAskLumo: _openConversation,
                                    menuPresenter: coreMenuPresenter,
                                    stageAware: coreMenuPresenter != null,
                                    compact: constraints.maxHeight < 650),
                              LumoGreetingChrome(navigation: true, child: LumoBottomNavigation(
                                  active: _appState.state.section,
                                  onSelect: _navigateFromMenu)),
                            ]);
                          }

                          return Padding(
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (showNav) ...[
                                  LeftNavigation(
                                    appState: _appState,
                                    onSelect: _navigateFromMenu,
                                    width: navWidth,
                                  ),
                                  SizedBox(width: gap),
                                ],
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius:
                                        BorderRadius.circular(LumoRadius.xl),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: LumoVisualTokens.night,
                                        borderRadius: BorderRadius.circular(
                                          LumoRadius.xl,
                                        ),
                                      ),
                                      child: Column(children: [
                                        if (section != LumoSection.games)
                                          Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                                16, 10, 16, 6),
                                            child: LumoTopBar(
                                              appState: _appState,
                                              onTapStatus: _openConversation,
                                              onTapFox: _openConversation,
                                            ),
                                          ),
                                        Expanded(
                                            child: FadeTransition(
                                          opacity: _fadeCtrl,
                                          child: LumoSectionTransition(
                                            sectionKey:
                                                _appState.state.section.name,
                                            child: _buildContent(),
                                          ),
                                        )),
                                        if (section == LumoSection.home ||
                                            section == LumoSection.games)
                                          _LumoHelpDock(
                                              appState: _appState,
                                              onSection: _navigateTo,
                                              onAskLumo: _openConversation)
                                        else
                                          LumoCompanionHost(
                                              appState: _appState,
                                              onSection: _navigateTo,
                                              onAskLumo: _openConversation,
                                              menuPresenter: coreMenuPresenter,
                                              stageAware:
                                                  coreMenuPresenter != null,
                                              compact:
                                                  constraints.maxHeight < 600),
                                      ]),
                                    ),
                                  ),
                                ),
                                if (showProgressSidebar) ...[
                                  SizedBox(width: gap),
                                  LumoFoldProgressPanel(
                                    appState: _appState,
                                    onOpenRewards: () =>
                                        _navigateTo(LumoSection.rewards),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ]);
                }),
              ),
            ));
        return LumoStartGreeting(
          enabled: _appState.state.section == LumoSection.home && widget.initialSection == null,
          reduceMotion: settings.reduceAnimations || settings.calmMode,
          builder: (_, progress) => LumoGreetingScope(progress: progress, child: page),
        );
      },
    );
  }
}

/// Lumo keeps his initiative/menu listeners, with his own space outside the
/// scrolling page. No game card or answer can be hidden behind the fox.
class _LumoHelpDock extends StatelessWidget {
  const _LumoHelpDock({
    required this.appState,
    required this.onSection,
    required this.onAskLumo,
    this.menuPresenter,
    this.stageAware = false,
  });
  final LumoAppState appState;
  final ValueChanged<LumoSection> onSection;
  final VoidCallback onAskLumo;
  final LumoCompanionMenuPresenter? menuPresenter;

  /// Im Aufgabenbildschirm ersetzt Lumos Bühne den runden Fuchs-Knopf.
  final bool stageAware;

  @override
  Widget build(BuildContext context) {
    if (!stageAware) return _dock();
    return ValueListenableBuilder<LumoActorLibrary?>(
      valueListenable: LumoActorLibrary.shared,
      builder: (context, actors, _) => actors == null
          ? _dock()
          : LumoCompanionHost(
              appState: appState,
              onSection: onSection,
              onAskLumo: onAskLumo,
              menuPresenter: menuPresenter,
              stageAware: true),
    );
  }

  Widget _dock() => Container(
        key: const ValueKey('lumo-help-dock'),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 3),
        decoration: BoxDecoration(
          color: LumoVisualTokens.navigation.withValues(alpha: .92),
          border: Border(
              top: BorderSide(
                  color: LumoVisualTokens.cyan.withValues(alpha: .2))),
        ),
        child: Row(children: [
          const Icon(Icons.auto_awesome_rounded,
              color: LumoVisualTokens.cyanBright, size: 21),
          const SizedBox(width: 12),
          const Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text('Hilfe & Ideen',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 14)),
                Text('Frag deinen Lumo',
                    style:
                        TextStyle(color: LumoVisualTokens.muted, fontSize: 12)),
              ])),
          LumoCompanionHost(
              appState: appState,
              onSection: onSection,
              onAskLumo: onAskLumo,
              menuPresenter: menuPresenter,
              floating: true),
        ]),
      );
}

class _FeatureDisabledContent extends StatelessWidget {
  const _FeatureDisabledContent({
    required this.title,
    required this.message,
    required this.icon,
    required this.onBack,
    required this.onParentSettings,
  });

  final String title;
  final String message;
  final IconData icon;
  final VoidCallback onBack;
  final VoidCallback onParentSettings;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: lumoCard(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFF8ED), Color(0xFFFFFFFF)],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: LumoColors.orangeSurface,
                    borderRadius: BorderRadius.circular(LumoRadius.lg),
                  ),
                  child: Icon(icon, color: LumoColors.orange, size: 34),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: LumoTextStyles.heading2,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: LumoTextStyles.body.copyWith(color: LumoColors.ink700),
                ),
                const SizedBox(height: 18),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: onBack,
                      icon: const Icon(Icons.home_rounded),
                      label: const Text('Zurück'),
                    ),
                    OutlinedButton.icon(
                      onPressed: onParentSettings,
                      icon: const Icon(Icons.lock_rounded),
                      label: const Text('Elternbereich'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MobileLumoHeader extends StatelessWidget {
  const _MobileLumoHeader({required this.appState, required this.onFoxTap});

  final LumoAppState appState;
  final VoidCallback onFoxTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: LumoTopBar(
          appState: appState,
          onTapStatus: onFoxTap,
          onTapFox: onFoxTap,
        ),
      );
}

// 2026-06-05 Iter 16/A2: Achievement-Burst-Overlay
// Vollbild-transparente Page mit Lottie + Emoji + Titel als Belohnungs-Pop.
class _AchievementBurstOverlay extends StatelessWidget {
  const _AchievementBurstOverlay({required this.achievement});

  final LumoAchievement achievement;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withOpacity(0.32),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 260,
              height: 260,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  LumoLottie(asset: LumoAssetPaths.lottieStarBurst, size: 260),
                  Text(achievement.emoji, style: const TextStyle(fontSize: 92)),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.94),
                borderRadius: BorderRadius.circular(LumoRadius.pill),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.20),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Text(
                achievement.title,
                style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF7C2D12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
