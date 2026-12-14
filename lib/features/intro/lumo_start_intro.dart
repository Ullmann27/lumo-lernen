import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/lumo_music.dart';
import '../../core/lumo_sound.dart';

/// Lumos Einstieg beim App-Start: ein kurzer Flug durchs Portal ins
/// Lernuniversum, das Lumo-Zeichen, dann gleitet das Bild in die App.
///
/// Der Einstieg liegt über der App und nimmt ihr nichts weg: Tippen
/// überspringt ihn sofort, bei ausgeschalteten Animationen und bei einem
/// Start über einen direkten Link entfällt er. Er läuft nur beim Öffnen der
/// App, einmal: nicht, wenn Android die Oberfläche nach einem Spiel oder einer
/// Aufgabe wiederherstellt, und nicht bei einem Neustart unmittelbar nach der
/// letzten Nutzung. Der Ton folgt den vorhandenen Stumm-Schaltern.
class LumoStartIntroGate extends StatefulWidget {
  const LumoStartIntroGate({
    super.key,
    required this.child,
    this.skip = false,
    this.clip = const AssetImage(clipAsset),
    this.finalFrame = const AssetImage(finalFrameAsset),
    this.playSound,
    this.stopSound,
  });

  static const clipAsset = 'assets/videos/lumo-einstieg.webp';
  static const finalFrameAsset = 'assets/videos/lumo-einstieg-ende.webp';
  static const soundAsset = 'audio/sfx/lumo_einstieg.ogg';

  /// Länge des Bewegtbilds; danach steht das Schlussbild.
  static const clipLength = Duration(milliseconds: 6100);

  /// Das Lumo-Zeichen erscheint über der Landung.
  static const logoAt = Duration(milliseconds: 4500);

  /// Ab hier wird die App darunter aufgebaut, noch verdeckt.
  static const appMountAt = Duration(milliseconds: 6300);

  /// Beginn des Übergleitens in die App.
  static const glideAt = Duration(milliseconds: 6900);
  static const glideLength = Duration(milliseconds: 750);

  /// In Widget-Tests bleibt der Einstieg aus, damit bestehende Abläufe
  /// unverändert starten. Tests des Einstiegs schalten ihn hiermit ein.
  @visibleForTesting
  static bool? debugEnabled;

  @visibleForTesting
  static void debugReset() {
    _playedThisStart = false;
    debugEnabled = null;
    hostRestored = false;
    launcherStart = false;
    lastActive = null;
  }

  static bool _playedThisStart = false;

  /// Der Android-Host startet Dart mit diesem Argument, wenn er die Oberfläche
  /// nur wiederherstellt: Rückkehr aus einem Spiel oder einer Aufgabe, nachdem
  /// das Gerät Speicher freigegeben hat, oder ein Bildschirmwechsel. Das Kind
  /// ist dann schon in der App; der Einstieg gehört nur zum Öffnen der App.
  static const restoredHostArgument = '--lumo-restored-host';

  /// Der Android-Host startet Dart mit diesem Argument, wenn das Kind die App
  /// über ihr Symbol (oder die Liste der letzten Apps) neu öffnet und kein
  /// gespeicherter Zustand vorliegt. Das ist belegt ein Öffnen der App und geht
  /// der Zeitregel [recentUse] vor (Hinweis zur Android-Abnahme, 11.12.2026).
  static const launcherStartArgument = '--lumo-launcher-start';

  /// Startet die App so kurz nach ihrer letzten Nutzung neu, war das kein
  /// Öffnen durch das Kind (etwa ein Neustart nach einem Fehler).
  static const recentUse = Duration(seconds: 45);

  /// Abstand, in dem die App im Vordergrund ihre Nutzung vermerkt.
  static const activeMark = Duration(seconds: 20);

  static const _activeKey = 'lumo.app.active_at_ms';

  /// Vom Host gemeldet: Oberfläche wiederhergestellt, nicht neu geöffnet.
  static bool hostRestored = false;

  /// Vom Host gemeldet: über das App-Symbol frisch geöffnet.
  static bool launcherStart = false;

  /// Letzte vermerkte Nutzung der App, beim Start gelesen.
  static DateTime? lastActive;

  /// Vor `runApp`: Startargumente des Hosts und die letzte Nutzung lesen.
  static Future<void> prepareStart(List<String> args) async {
    hostRestored = args.contains(restoredHostArgument);
    launcherStart = !hostRestored && args.contains(launcherStartArgument);
    try {
      final prefs = await SharedPreferences.getInstance();
      final ms = prefs.getInt(_activeKey);
      lastActive = ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
    } catch (_) {
      lastActive = null;
    }
  }

  /// Gehört dieser Start zum Öffnen der App? Ein wiederhergestellter Host
  /// nie; ein belegtes Öffnen über das App-Symbol immer; ohne Angabe des
  /// Hosts (andere Plattformen, Links) gilt die Zeitregel [recentlyActive].
  @visibleForTesting
  static bool freshEntry(DateTime now) {
    if (hostRestored) return false;
    if (launcherStart) return true;
    return !recentlyActive(now);
  }

  /// War die App eben noch in Benutzung? Eine zurückgestellte Uhr zählt nicht.
  @visibleForTesting
  static bool recentlyActive(DateTime now) {
    final last = lastActive;
    if (last == null) return false;
    final gap = now.difference(last);
    return gap > const Duration(seconds: -60) && gap < recentUse;
  }

  static Future<void> _markActive() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_activeKey, DateTime.now().millisecondsSinceEpoch);
    } catch (_) {
      // Ohne Speicher bleibt es beim Einstieg pro App-Start.
    }
  }

  /// Der Einstieg liegt gerade über der App. Wer danach etwas zeigen oder
  /// sagen will (Lumos erste Runde), wartet darauf.
  static final ValueNotifier<bool> playing = ValueNotifier<bool>(false);

  static bool get enabled =>
      debugEnabled ??
      (kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST'));

  final Widget child;

  /// Start über einen direkten Link: gleich zum Ziel, ohne Einstieg.
  final bool skip;
  final ImageProvider clip;
  final ImageProvider finalFrame;

  /// Ersetzt in Tests die Tonausgabe.
  final Future<void> Function()? playSound;
  final Future<void> Function()? stopSound;

  @override
  State<LumoStartIntroGate> createState() => _LumoStartIntroGateState();
}

class _LumoStartIntroGateState extends State<LumoStartIntroGate>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _childKey = GlobalKey(debugLabel: 'LumoStartIntroGate.child');
  late final AnimationController _time;
  Timer? _activeMarks;
  AudioPlayer? _player;
  bool _decided = false;
  bool _active = false;
  bool _appMounted = false;
  bool _clipReady = false;
  bool _skipped = false;

  static int get _totalMs =>
      (LumoStartIntroGate.glideAt + LumoStartIntroGate.glideLength)
          .inMilliseconds;

  double _at(Duration moment) => moment.inMilliseconds / _totalMs;

  @override
  void initState() {
    super.initState();
    _time = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _totalMs),
    )
      ..addListener(_onTime)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _finish();
      });
    if (LumoStartIntroGate.enabled) {
      WidgetsBinding.instance.addObserver(this);
      _keepMarkingUse();
    }
  }

  /// Solange die App im Vordergrund ist, vermerkt sie ihre Nutzung.
  void _keepMarkingUse() {
    _activeMarks?.cancel();
    unawaited(LumoStartIntroGate._markActive());
    _activeMarks = Timer.periodic(
      LumoStartIntroGate.activeMark,
      (_) => unawaited(LumoStartIntroGate._markActive()),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _keepMarkingUse();
    } else {
      // Beim Wechsel in ein Spiel oder in den Hintergrund ein letzter Vermerk.
      _activeMarks?.cancel();
      _activeMarks = null;
      unawaited(LumoStartIntroGate._markActive());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_decided) return;
    _decided = true;
    final wanted = LumoStartIntroGate.enabled &&
        !LumoStartIntroGate._playedThisStart &&
        !widget.skip &&
        LumoStartIntroGate.freshEntry(DateTime.now()) &&
        !MediaQuery.disableAnimationsOf(context);
    if (!wanted) {
      _appMounted = true;
      return;
    }
    LumoStartIntroGate._playedThisStart = true;
    _active = true;
    LumoStartIntroGate.playing.value = true;
    unawaited(_prepare());
  }

  Future<void> _prepare() async {
    try {
      await Future.wait<void>([
        precacheImage(widget.clip, context),
        precacheImage(widget.finalFrame, context),
      ]).timeout(const Duration(seconds: 3));
    } catch (_) {
      // Fehlt das Bild oder dauert es zu lange, geht es ohne Einstieg weiter.
      if (mounted) _finish();
      return;
    }
    if (!mounted || !_active) return;
    setState(() => _clipReady = true);
    unawaited(_startSound());
    unawaited(_time.forward());
  }

  Future<void> _startSound() async {
    try {
      if (widget.playSound != null) {
        await widget.playSound!();
        return;
      }
      if (LumoSound.instance.muted || LumoMusic.instance.muted) return;
      final player = AudioPlayer();
      _player = player;
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(0.7);
      await player.play(AssetSource(LumoStartIntroGate.soundAsset));
    } catch (_) {
      // Ohne Ton läuft der Einstieg trotzdem.
    }
  }

  Future<void> _endSound() async {
    try {
      if (widget.stopSound != null) {
        await widget.stopSound!();
        return;
      }
      final player = _player;
      _player = null;
      if (player == null) return;
      await player.stop();
      await player.dispose();
    } catch (_) {
      // Ein schon beendeter Spieler ist kein Fehler.
    }
  }

  void _onTime() {
    if (!_appMounted && _time.value >= _at(LumoStartIntroGate.appMountAt)) {
      setState(() => _appMounted = true);
    }
  }

  void _skip() {
    if (!_active || _skipped) return;
    _skipped = true;
    unawaited(_endSound());
    setState(() => _appMounted = true);
    final glide = _at(LumoStartIntroGate.glideAt);
    if (_time.value < glide) _time.value = glide;
    unawaited(_time.forward());
  }

  void _finish() {
    LumoStartIntroGate.playing.value = false;
    if (!mounted) return;
    unawaited(_endSound());
    setState(() {
      _active = false;
      _appMounted = true;
    });
  }

  @override
  void dispose() {
    if (_active) LumoStartIntroGate.playing.value = false;
    _activeMarks?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _time.dispose();
    unawaited(_endSound());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_appMounted)
          KeyedSubtree(key: _childKey, child: widget.child)
        else
          const ColoredBox(color: _IntroLook.night),
        if (_active)
          AnimatedBuilder(
            animation: _time,
            builder: (context, _) => _overlay(context),
          ),
      ],
    );
  }

  Widget _overlay(BuildContext context) {
    final glideStart = _at(LumoStartIntroGate.glideAt);
    final glide = Curves.easeInOutCubic.transform(
      ((_time.value - glideStart) / (1 - glideStart)).clamp(0.0, 1.0),
    );
    final stillStart = _at(LumoStartIntroGate.clipLength);
    final still =
        ((_time.value - stillStart) / _at(const Duration(milliseconds: 220)))
            .clamp(0.0, 1.0);
    final logoStart = _at(LumoStartIntroGate.logoAt);
    final logo = Curves.easeOutCubic.transform(
      ((_time.value - logoStart) / _at(const Duration(milliseconds: 700)))
          .clamp(0.0, 1.0),
    );
    return IgnorePointer(
      ignoring: glide >= 1,
      child: Opacity(
        opacity: 1 - glide,
        child: Transform.scale(
          scale: 1 + 0.18 * glide,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _skip,
            child: Semantics(
              label: 'Lumos Einstieg. Tippen zum Überspringen.',
              button: true,
              // Der Einstieg liegt über dem Navigator; die Schrift braucht
              // deshalb hier ihre eigene Material-Grundlage.
              child: Material(
                type: MaterialType.transparency,
                child: LayoutBuilder(
                  builder: (context, box) {
                    // Das Bild ist hochkant (3:4). Auf hohen Schirmen füllt es
                    // die Fläche; auf breiten steht es ganz in der Mitte und
                    // läuft an den Seiten weich in den Nachthimmel aus.
                    final wide = box.maxWidth > box.maxHeight * 0.95;
                    return Stack(
                      fit: StackFit.expand,
                      children: [
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              radius: 1.1,
                              colors: [_IntroLook.dusk, _IntroLook.night],
                            ),
                          ),
                        ),
                        if (_clipReady) _picture(widget.clip, wide),
                        if (_clipReady && still > 0)
                          Opacity(
                            opacity: still,
                            child: _picture(widget.finalFrame, wide),
                          ),
                        if (logo > 0)
                          _IntroLogo(progress: logo, wide: wide, box: box),
                        if (_clipReady && !_skipped)
                          const Align(
                            alignment: Alignment.bottomRight,
                            child: SafeArea(
                              minimum: EdgeInsets.all(12),
                              child: _SkipHint(),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _picture(ImageProvider image, bool wide) {
    final picture = Image(
      image: image,
      fit: wide ? BoxFit.fitHeight : BoxFit.cover,
      alignment: Alignment.topCenter,
      gaplessPlayback: true,
      excludeFromSemantics: true,
    );
    if (!wide) return picture;
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) {
        final edge = ((rect.width - rect.height * 0.75) / 2 / rect.width)
            .clamp(0.0, 0.45);
        return LinearGradient(
          colors: const [
            Colors.transparent,
            Colors.white,
            Colors.white,
            Colors.transparent,
          ],
          stops: [edge, edge + 0.11, 1 - edge - 0.11, 1 - edge],
        ).createShader(rect);
      },
      child: picture,
    );
  }
}

abstract final class _IntroLook {
  static const night = Color(0xFF050B2C);
  static const dusk = Color(0xFF1A1763);
  static const turquoise = Color(0xFF39E6F5);
  static const gold = Color(0xFFFFC53D);
}

/// „LUMO LERNEN · Entdecken. Spielen. Verstehen.“ – auf hohen Schirmen im
/// Himmel über Lumo, auf breiten links neben ihm.
class _IntroLogo extends StatelessWidget {
  const _IntroLogo({
    required this.progress,
    required this.wide,
    required this.box,
  });

  final double progress;
  final bool wide;
  final BoxConstraints box;

  @override
  Widget build(BuildContext context) {
    final w = box.maxWidth;
    final h = box.maxHeight;
    // Breite Schirme: Platz links vom Bild plus dessen ruhiger linker Rand.
    final zone = wide ? (w - h * 0.75) / 2 + h * 0.2 : w;
    final big = wide
        ? (zone / 3.5).clamp(28.0, h * 0.13)
        : (h * 0.078).clamp(30.0, w * 0.24);
    final block = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'LUMO',
          key: const ValueKey('lumo-start-intro-logo'),
          maxLines: 1,
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: big,
            height: 1,
            fontWeight: FontWeight.w900,
            letterSpacing: big * 0.06,
            color: Colors.white,
            shadows: [
              Shadow(
                color: _IntroLook.turquoise.withValues(alpha: 0.9),
                blurRadius: big * 0.28,
              ),
              Shadow(
                color: _IntroLook.turquoise.withValues(alpha: 0.5),
                blurRadius: big * 0.7,
              ),
            ],
          ),
        ),
        SizedBox(height: big * 0.06),
        Text(
          'LERNEN',
          maxLines: 1,
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: big * 0.26,
            height: 1,
            fontWeight: FontWeight.w800,
            letterSpacing: big * 0.16,
            color: _IntroLook.turquoise,
            shadows: const [Shadow(color: Colors.black87, blurRadius: 6)],
          ),
        ),
        SizedBox(height: big * 0.16),
        Text(
          wide
              ? 'Entdecken.\nSpielen.\nVerstehen.'
              : 'Entdecken.  Spielen.  Verstehen.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: big * (wide ? 0.24 : 0.2),
            height: 1.2,
            fontWeight: FontWeight.w800,
            color: _IntroLook.gold,
            shadows: const [Shadow(color: Colors.black87, blurRadius: 8)],
          ),
        ),
      ],
    );
    final shown = Opacity(
      opacity: progress,
      child: Transform.translate(
        offset: Offset(0, (1 - progress) * -big * 0.3),
        child: Transform.scale(
          scale: 0.86 + 0.14 * progress,
          child: ExcludeSemantics(child: block),
        ),
      ),
    );
    if (wide) {
      return Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(width: zone, child: Center(child: shown)),
      );
    }
    return SafeArea(
      minimum: EdgeInsets.only(top: h * 0.012),
      child: Align(alignment: Alignment.topCenter, child: shown),
    );
  }
}

class _SkipHint extends StatelessWidget {
  const _SkipHint();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.38),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Überspringen',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            SizedBox(width: 4),
            Icon(Icons.skip_next_rounded, color: Colors.white, size: 22),
          ],
        ),
      ),
    );
  }
}
