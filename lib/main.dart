import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app_shell.dart';
import 'app/app_state.dart';
import 'app/app_theme.dart';
import 'core/deep_link_router.dart';
import 'core/lumo_asset_paths.dart';
import 'core/lumo_error_log.dart';
import 'core/lumo_sound.dart';
import 'core/lumo_voice.dart';
import 'core/lumo_voice_clips.dart';
import 'core/profile_repository.dart';
import 'core/user_profile.dart';
import 'features/companion/lumo_lottie.dart';
import 'features/intro/lumo_start_intro.dart';
import 'features/tutorial/lumo_tutorial.dart';
import 'features/tutorial/lumo_tutorial_host.dart';
import 'features/onboarding/lumo_onboarding_holo_screen.dart';
import 'widgets/fox/stage/lumo_actor_library.dart';

Future<void> main([List<String> args = const <String>[]]) async {
  LumoVoiceClips.useWebsiteVoice();
  WidgetsFlutterBinding.ensureInitialized();
  // Lumos Einstieg nur beim Öffnen der App: der Android-Host meldet eine bloß
  // wiederhergestellte Oberfläche (zurück aus Spiel oder Aufgabe).
  await LumoStartIntroGate.prepareStart(args);

  // Globaler Fehler-Logger: faengt jeden Widget-Crash ein, speichert die
  // letzten 20 in SharedPreferences. Heinz kann sie im Eltern-Bereich
  // unter "Fehlerprotokoll" einsehen und an Claude weiterleiten.
  // Statt nur einem nichtssagenden roten Screen sieht das Kind ein
  // freundliches Fallback-Widget mit Zurueck-Knopf.
  await LumoErrorLog.instance.hydrate();
  final defaultOnError = FlutterError.onError;
  FlutterError.onError = (FlutterErrorDetails details) {
    LumoErrorLog.instance.record(details);
    if (defaultOnError != null) defaultOnError(details);
  };
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return _LumoFallbackErrorWidget(details: details);
  };

  await SystemChrome.setPreferredOrientations(const <DeviceOrientation>[
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
    DeviceOrientation.portraitUp,
  ]);
  // Tier 3 Audio 2026-05-23: Persistierter Mute-Status laden bevor die
  // App startet. Klingt sonst beim ersten Aufruf falsch (kurz an, dann
  // aus). Idempotent + try/catch innen, kann nicht den App-Start blocken.
  await LumoSound.instance.init();
  // PR H3 2026-05-23: Background-Music-Manager init laedt den
  // persistierten Mute-Status. Spielt von sich aus noch nichts ab -
  // das macht der jeweilige Screen ueber play() im initState.
  // Lumos Bewegungsbilder für die Lernbühne. Fehlt der Satz, bleibt die Bühne
  // aus und der bisherige Lumo-Knopf bleibt sichtbar.
  LumoActorLibrary.preload().ignore();
  runApp(const LumoApp());
}

/// Kinderfreundliches Fallback-Widget, das den hartcodierten roten
/// Flutter-Crashscreen ersetzt. Zeigt eine ruhige Karte mit Lumo-Emoji
/// und einem kurzen Text. Den vollen Stacktrace gibt es im
/// Eltern-Bereich unter "Fehlerprotokoll".
class _LumoFallbackErrorWidget extends StatelessWidget {
  const _LumoFallbackErrorWidget({required this.details});

  final FlutterErrorDetails details;

  @override
  Widget build(BuildContext context) {
    const isDebug = kDebugMode;
    return Material(
      color: const Color(0xFFFFF6EE),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🦊', style: TextStyle(fontSize: 56)),
              const SizedBox(height: 14),
              const Text(
                'Hier hat Lumo eine Pause gebraucht.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1F2937),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tippe oben links zurueck zur Startseite.\nDeine Fortschritte sind sicher.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF6B7280),
                  height: 1.4,
                ),
              ),
              if (isDebug) ...[
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 480,
                    maxHeight: 220,
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      details.exceptionAsString(),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        color: Color(0xFFB91C1C),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class LumoApp extends StatefulWidget {
  const LumoApp({super.key});

  @override
  State<LumoApp> createState() => _LumoAppState();
}

class _LumoAppState extends State<LumoApp> with WidgetsBindingObserver {
  final _voiceRouteObserver = LumoVoiceRouteObserver();
  final _repo = ProfileRepository();
  final _scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();
  bool _savingProfile = false;
  bool _loading = true;
  bool _warmedCache = false;
  UserProfile? _profile;

  /// Deep-Link-Section vom Cold-Start. Wird einmalig beim App-Start aus
  /// defaultRouteName ausgelesen (Bridge vom Godot-Hub - lumolernen://).
  /// Bleibt null wenn die App normal gestartet wurde.
  LumoSection? _initialSection;
  int _deepLinkRequestId = 0;

  /// Rückweg aus einem Spiel oder direkter Link: dann ohne Einstiegsfilm.
  bool _startedByLink = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Deep-Link auswerten BEVOR der Shell gebaut wird. defaultRouteName
    // setzt Android beim Intent-Start auf die Deep-Link-URI.
    _initialSection = DeepLinkRouter.parseInitialSection(
      WidgetsBinding.instance.platformDispatcher.defaultRouteName,
    );
    _startedByLink = _initialSection != null;
    _load();
    // Tier 1 Foundation 2026-05-23: Hot-Path Assets vorzeitig dekodieren.
    // Wenn das Kind ins Spiel geht sind die Bilder schon im Bild-Cache
    // -> kein Hitch beim ersten Render, weicher Uebergang.
    WidgetsBinding.instance.addPostFrameCallback((_) => _warmAssetCache());
  }

  @override
  Future<bool> didPushRouteInformation(
    RouteInformation routeInformation,
  ) async {
    final section = DeepLinkRouter.parseInitialSection(
      routeInformation.uri.toString(),
    );
    if (!mounted) return false;
    // An unknown Lumo destination is a no-op, not a named Navigator route.
    if (section == null) return routeInformation.uri.scheme == 'lumolernen';
    setState(() {
      _initialSection = section;
      _deepLinkRequestId++;
    });
    return true;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _warmAssetCache() async {
    if (_warmedCache || !mounted) return;
    _warmedCache = true;
    // Diese Assets werden in fast jedem Screen geladen - Vorab-Dekodieren
    // verhindert sichtbare Lade-Sprünge beim ersten Anzeigen.
    const hotPaths = <String>[
      'assets/lumo_cards/avatars/avatar_player_blue_boy.png',
      'assets/lumo_cards/avatars/avatar_player_red_girl.png',
      'assets/lumo_cards/avatars/avatar_player_green_boy_glasses.png',
      'assets/lumo_cards/avatars/avatar_player_yellow_girl_headphones.png',
    ];
    for (final path in hotPaths) {
      if (!mounted) return;
      try {
        await precacheImage(AssetImage(path), context);
      } catch (_) {
        // Fehlendes Asset darf den App-Start nicht stoeren.
      }
    }
  }

  Future<void> _load() async {
    UserProfile? profile;
    try {
      profile = await _repo.loadProfile();
    } catch (_) {
      // Beschädigte lokale Daten dürfen den App-Start nie blockieren.
      profile = null;
    }
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _loading = false;
    });
  }

  Future<void> _finishOnboarding(UserProfile profile) async {
    if (_savingProfile) return;
    _savingProfile = true;
    final cleanProfile = profile.normalized();
    try {
      await _repo.saveProfile(cleanProfile);
      // Ein neues Profil bekommt beim ersten Erreichen der Startseite Lumos
      // geführte erste Runde. Bestehende Profile bleiben unberührt.
      await LumoTutorial.markPending(cleanProfile.id);
      if (!mounted) return;
      setState(() => _profile = cleanProfile);
    } catch (_) {
      if (!mounted) return;
      // Do not show AppShell or suggest progress is saved after a rejected
      // Android write. Keep all onboarding fields visible for a real retry.
      _scaffoldMessengerKey.currentState?.hideCurrentSnackBar();
      _scaffoldMessengerKey.currentState?.showSnackBar(
        const SnackBar(
          content: Text(
            'Lumo konnte dein Profil noch nicht speichern. '
            'Bitte tippe erneut auf Weiter. Deine bisherigen Daten bleiben erhalten.',
          ),
          duration: Duration(seconds: 8),
        ),
      );
    } finally {
      _savingProfile = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget home;
    if (_loading) {
      // PR D 2026-05-23: LumoLottie ersetzt den generischen Material-
      // Spinner durch eine markenkonforme Lottie-Animation. Bei Lade-
      // Fehler (kaputtes JSON, fehlende Datei) faellt der Wrapper
      // intern auf eine stille Box zurueck - der Lade-Screen friert
      // niemals ein.
      // 2026-06-04 Premium-Splash (Heinz: 'high end Ideen einbauen').
      // Statt nur Lottie-Spinner: Sunset-Gradient + Lumo-Lottie + Brand-
      // Text. Voll zentrierter Premium-Look beim App-Start.
      home = Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFFFFE4C4),
                Color(0xFFFFB07A),
                Color(0xFFFF6B9D),
                Color(0xFFC084FC),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: <double>[0.0, 0.35, 0.70, 1.0],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                LumoLottie(asset: LumoAssetPaths.lottieLoading, size: 150),
                SizedBox(height: 18),
                Text(
                  'Lumo Lernen',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.8,
                    shadows: [
                      Shadow(
                        color: Colors.black26,
                        blurRadius: 12,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'lädt eure Welt...',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else if (_profile == null) {
      home = LumoOnboardingScreen(onFinished: _finishOnboarding);
    } else {
      home = AppShell(
        profile: _profile,
        initialSection: _initialSection,
        deepLinkRequestId: _deepLinkRequestId,
      );
    }

    return MaterialApp(
      title: 'Lumo Lernen',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _scaffoldMessengerKey,
      theme: LumoAppTheme.light(),
      navigatorObservers: [_voiceRouteObserver, LumoTutorial.instance.routes],
      // The URI has already been mapped to an app section above. Letting the
      // Navigator also interpret it would create a second, unknown route.
      initialRoute: '/',
      // Lumos Einstieg liegt beim Start über der App und gleitet in sie über.
      builder: (context, child) => LumoStartIntroGate(
        skip: _startedByLink,
        // Die geführte erste Runde zeigt auf die echte App darunter.
        child: LumoTutorialHost(child: child ?? const SizedBox.shrink()),
      ),
      home: home,
    );
  }
}
