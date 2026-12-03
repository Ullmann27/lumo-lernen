import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_state.dart';
import '../../core/lumo_asset_diagnostics.dart';
import '../../core/progress_repository.dart';
import '../../features/shared/widgets/lumo_premium_effects.dart';
import '../../theme/lumo_visual_tokens.dart';
import 'lumo_bar_glint.dart';
import 'lumo_lesson_success.dart';
import 'lumo_motion.dart';
import 'lumo_glass_optics.dart';
import 'lumo_materials.dart';
import 'lumo_scene_artwork.dart';
import 'lumo_adventure_card.dart';

enum LumoDesignFoxPose {
  cardsWelcome('fox_cards_welcome', 'Lumo lädt dich zum Kartenspiel ein'),
  kartWave('fox_kart_wave', 'Lumo winkt im Kart'),
  kartRear('fox_kart_rear', 'Lumo fährt in seinem dunkelblauen Kart'),
  tabletThumb('fox_tablet_thumb', 'Lumo zeigt das Tablet und Daumen hoch'),
  bookPoint('fox_book_point', 'Lumo zeigt auf das Buch'),
  bookWelcome('fox_book_welcome',
      'Lumo lädt dich mit seinem leuchtenden Buch zum Lernen ein'),
  pointSide('fox_point_side', 'Lumo zeigt zur Seite'),
  trophyWink('fox_trophy_wink', 'Lumo jubelt mit einem Pokal'),
  armsOpen('fox_arms_open', 'Lumo begrüßt dich mit offenen Armen'),
  thumbWink('fox_thumb_wink', 'Lumo zwinkert und zeigt Daumen hoch'),
  teacherStick('fox_teacher_stick', 'Lumo erklärt mit dem Zeigestab'),
  cheer('fox_cheer', 'Lumo jubelt'),
  // Keep established pose identifiers while every game and reaction shows
  // the original Lumo with blue goggles, navy jacket and L badge.
  spielweltCards('fox_cards_welcome',
      'Lumo hält seine Karten und freut sich aufs Spiel'),
  spielweltDance('fox_cheer', 'Lumo bewegt sich fröhlich zur Musik'),
  spielweltJump('fox_cheer', 'Lumo freut sich über deinen Sprung'),
  spielweltWave('fox_arms_open',
      'Lumo mit blauer Brille und Jacke begrüßt dich in der Spielwelt'),
  avatar('fox_avatar', 'Lumo, dein Profilbild');

  const LumoDesignFoxPose(this.assetName, this.semanticLabel);

  final String assetName;
  final String semanticLabel;

  String get assetPath => 'assets/lumo_design/fox/$assetName.png';
}

enum LumoScene {
  home,
  learning,
  library,
  tests,
  games,
  profile,
  rewards,
  kart,
  wide,
}

class LumoSceneBackground extends StatelessWidget {
  const LumoSceneBackground({
    super.key,
    this.scene = LumoScene.home,
    this.backgroundAsset,
    this.showPlaceholderLabel = false,
    this.dimmed = false,
    this.child,
  });

  final LumoScene scene;
  final String? backgroundAsset;
  final bool showPlaceholderLabel;

  /// Dunkelt die Szene nach unten zum Nachthimmel ab, damit Glas-Karten und
  /// weiße Schrift lesbar bleiben (wie in den Zielbildern).
  final bool dimmed;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final asset = backgroundAsset ??
        switch (scene) {
          LumoScene.home => 'assets/lumo_design/bg/bg_glass_islands.png',
          LumoScene.learning => 'assets/lumo_design/bg/bg_learn.png',
          LumoScene.library => 'assets/lumo_design/bg/bg_library.png',
          LumoScene.tests => 'assets/lumo_design/bg/bg_tests.png',
          LumoScene.games => 'assets/lumo_design/bg/bg_games.png',
          LumoScene.profile => 'assets/lumo_design/bg/bg_profile.png',
          LumoScene.rewards => 'assets/lumo_design/bg/bg_home.png',
          LumoScene.kart => 'assets/lumo_design/bg/bg_kart.png',
          LumoScene.wide => 'assets/lumo_design/bg/bg_wide.png',
        };
    return Stack(
      fit: StackFit.expand,
      children: [
        // Die Szenenbilder haben einen hellen Rand von wenigen Pixeln.
        Positioned(
          left: -10,
          right: -10,
          top: -10,
          bottom: -10,
          child: Image.asset(
            asset,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            errorBuilder: (_, __, ___) => const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    LumoVisualTokens.night,
                    LumoVisualTokens.glass,
                    LumoVisualTokens.navigation,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.landscape_rounded,
                  size: 72,
                  color: Color(0x4437D2FD),
                ),
              ),
            ),
          ),
        ),
        if (dimmed)
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, .22, .42, .62, 1],
                  colors: [
                    Color(0x5503193F),
                    Color(0x1003193F),
                    Color(0x6603193F),
                    Color(0xD903193F),
                    Color(0xF203193F),
                  ],
                ),
              ),
            ),
          ),
        if (child != null) child!,
        if (showPlaceholderLabel)
          Positioned(
            right: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: LumoVisualTokens.navigation.withOpacity(.92),
                borderRadius: BorderRadius.circular(8),
                border:
                    Border.all(color: LumoVisualTokens.cyan.withOpacity(.65)),
              ),
              child: const Text(
                'SZENENBILD-PLATZHALTER',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 8,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .5,
                  color: LumoVisualTokens.cyan,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Hintergrund für Lernmodule: Bibliotheks-/Lernwelt mit einer dunklen
/// Cyan-Hologlas-Arbeitsfläche. Keine helle Papierinsel mehr – Lernmodule,
/// Aufgaben und Hilfen bleiben visuell Teil derselben Lumo-Welt.
class LumoModuleBackdrop extends StatelessWidget {
  const LumoModuleBackdrop(
      {super.key, required this.child, this.headerHeight = 78});

  final Widget child;
  final double headerHeight;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top + headerHeight;
    return LumoSceneBackground(
      scene: LumoScene.library,
      showPlaceholderLabel: false,
      dimmed: true,
      child: Stack(children: [
        Positioned(
          left: 8,
          right: 8,
          top: top,
          bottom: MediaQuery.paddingOf(context).bottom + 8,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xE90B315F),
                    Color(0xF0081C3F),
                    Color(0xEA0B2A55),
                  ],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: LumoVisualTokens.cyan.withValues(alpha: .55),
                  width: 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: LumoVisualTokens.cyan.withValues(alpha: .24),
                    blurRadius: 22,
                    offset: const Offset(0, 8),
                  ),
                  const BoxShadow(
                    color: Color(0x55000000),
                    blurRadius: 20,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(child: child),
      ]),
    );
  }
}

class LumoGlassCard extends StatelessWidget {
  const LumoGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
    this.color,
    this.borderColor,
    this.surfaceOpacity = .68,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Color? borderColor;
  final double surfaceOpacity;

  @override
  Widget build(BuildContext context) {
    final base = color ?? LumoVisualTokens.glass;
    return Container(
      decoration: LumoMaterials.glass(
        radius: radius,
        base: base,
        border: borderColor,
        opacity: (surfaceOpacity + .12).clamp(0, 1),
      ),
      child: CustomPaint(
        foregroundPainter: LumoGlassOptics(radius: radius),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// One calm glass treatment across learning, games, tests and rewards.
/// Color is an accent; the readable surface always stays deep blue.
class LumoColorTile extends StatelessWidget {
  const LumoColorTile(
      {super.key,
      required this.icon,
      required this.title,
      required this.subtitle,
      required this.color,
      required this.onTap,
      this.sceneAsset,
      this.iconAsset});
  final IconData icon;
  final String? iconAsset;
  final String? sceneAsset;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        if (sceneAsset != null && iconAsset != null) {
          return LumoAdventureCard(
            title: title, subtitle: subtitle, artwork: iconAsset!,
            scene: sceneAsset!, accent: color, onTap: onTap,
            artworkKey: ValueKey('lumo-color-tile-icon-${title.toLowerCase()}'),
          );
        }
        final narrow = constraints.maxWidth < 165;
        final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.2;
        // Symbol wächst mit der Kachel: auf dem Fold-Innendisplay keine leeren Flächen.
        final naturalIconSize = constraints.maxHeight.isFinite
            ? ((constraints.maxHeight - 58) * 0.82).clamp(30.0, 92.0).toDouble()
            : (narrow ? 32.0 : 40.0);
        // Reserve both horizontal padding and the arrow before sizing art.
        // Height alone overflows a 148dp tile (the #392 compact regression).
        final maxIconSize =
            ((constraints.maxWidth - 56) / 1.24).clamp(24.0, 92.0);
        final iconSize = naturalIconSize.clamp(24.0, maxIconSize);
        final titleSize =
            constraints.maxWidth >= 240 ? 24.0 : (narrow ? 15.0 : 18.0);
        return Semantics(
            button: true,
            label: '$title. $subtitle',
            child: LumoPressable(
                glowColor: color,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(22),
                    child: Ink(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            stops: const [
                              0,
                              .52,
                              1
                            ],
                            colors: [
                              Color.lerp(
                                  LumoVisualTokens.navigation, color, .19)!,
                              Color.lerp(LumoVisualTokens.glass, color, .23)!,
                              Color.lerp(
                                  LumoVisualTokens.navigation, color, .14)!,
                            ]),
                        border: Border.all(
                            color: Color.lerp(color, LumoVisualTokens.cyan, .4)!
                                .withValues(alpha: .45)),
                        boxShadow: [
                          BoxShadow(
                              color: color.withValues(alpha: .12),
                              blurRadius: 18,
                              spreadRadius: -5,
                              offset: const Offset(0, 6)),
                          const BoxShadow(
                              color: Color(0x39051432),
                              blurRadius: 5,
                              offset: Offset(0, 4))
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Stack(fit: StackFit.expand, children: [
                          if (sceneAsset != null)
                            LumoSceneArtwork(asset: sceneAsset!),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              gradient: sceneAsset == null
                                  ? null
                                  : const LinearGradient(
                                      begin: Alignment.topRight,
                                      end: Alignment.bottomLeft,
                                      stops: [0, .46, .72, 1],
                                      colors: [
                                        Color(0x1506193F),
                                        Color(0x8F061939),
                                        Color(0xF5061939),
                                        Color(0xFF061839),
                                      ],
                                    ),
                            ),
                            child: Padding(
                              padding:
                                  EdgeInsets.all(constraints.maxHeight < 100
                                      ? 8
                                      : narrow
                                          ? 12
                                          : 14),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                        child: Row(children: [
                                      // Weicher Lichthof in der Akzentfarbe hinter dem Symbol.
                                      DecoratedBox(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: RadialGradient(colors: [
                                            color.withValues(alpha: .26),
                                            color.withValues(alpha: .08),
                                            color.withValues(alpha: 0),
                                          ]),
                                        ),
                                        child: Padding(
                                          padding:
                                              EdgeInsets.all(iconSize * 0.12),
                                          child: iconAsset != null
                                              ? Image.asset(iconAsset!,
                                                  key: ValueKey(
                                                      'lumo-color-tile-icon-${title.toLowerCase()}'),
                                                  width: iconSize,
                                                  height: iconSize,
                                                  fit: BoxFit.contain,
                                                  excludeFromSemantics: true,
                                                  // A local asset still decodes asynchronously
                                                  // on first use. Keep the meaningful icon
                                                  // visible until the PNG frame is painted.
                                                  frameBuilder: (context, image,
                                                          frame, sync) =>
                                                      sync || frame != null
                                                          ? image
                                                          : Icon(icon,
                                                              size: iconSize,
                                                              color: LumoVisualTokens
                                                                  .cyanBright),
                                                  errorBuilder: (_, __, ___) =>
                                                      Icon(icon,
                                                          size: iconSize,
                                                          color:
                                                              LumoVisualTokens
                                                                  .cyanBright))
                                              : Icon(icon,
                                                  size: iconSize,
                                                  color: LumoVisualTokens
                                                      .cyanBright),
                                        ),
                                      ),
                                      const Spacer(),
                                      const Icon(Icons.north_east_rounded,
                                          size: 19,
                                          color: LumoVisualTokens.cyanBright),
                                    ])),
                                    const SizedBox(height: 6),
                                    Text(title,
                                        maxLines: 2,
                                        style: TextStyle(
                                            fontFamily: 'Nunito',
                                            fontSize: titleSize,
                                            height: 1.05,
                                            fontWeight: FontWeight.w900,
                                            color: LumoVisualTokens.white)),
                                    // Symbol + zweizeiliger Titel brauchen auf flachen
                                    // Fold-/Tablet-Kacheln bereits fast die volle Höhe.
                                    // Den Untertitel nur zeigen, wenn dafür real Platz bleibt.
                                    if (!largeText &&
                                        constraints.maxHeight >= 155) ...[
                                      const SizedBox(height: 5),
                                      Text(subtitle,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize:
                                                  iconSize >= 60 ? 14 : 11,
                                              height: 1.15,
                                              color: LumoVisualTokens.muted)),
                                    ],
                                  ]),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                )));
      });
}

class LumoTopBar extends StatelessWidget {
  const LumoTopBar({
    super.key,
    required this.appState,
    this.onTapStatus,
    this.onTapFox,
  });

  final LumoAppState appState;
  final VoidCallback? onTapStatus;
  final VoidCallback? onTapFox;

  /// Smallest drawn fill of the XP bar once any point is earned.
  static const double minXpFill = .09;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: appState,
        builder: (context, _) => _buildForState(context),
      );

  Widget _buildForState(BuildContext context) {
    final state = appState.state;
    final reduceMotion = state.settings.reduceAnimations ||
        state.settings.calmMode ||
        MediaQuery.disableAnimationsOf(context);
    final xpInLevel = state.xp % 400;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 300 ||
            (constraints.maxWidth < 500 &&
                MediaQuery.textScalerOf(context).scale(1) > 1.25);
        final avatarSize = compact ? 32.0 : 52.0;
        const glow = [Shadow(color: LumoVisualTokens.cyan, blurRadius: 14)];
        final logoSize = compact ? 24.0 : 34.0;
        return Row(
          children: [
            Expanded(
              flex: compact ? 5 : 9,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Semantics(
                    label: 'LUMO',
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'LUM',
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: logoSize,
                              height: 1.05,
                              fontWeight: FontWeight.w900,
                              letterSpacing: .6,
                              color: LumoVisualTokens.white,
                              shadows: glow,
                            ),
                          ),
                          // Das O trägt den Stern wie im Logo der Zielbilder.
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Text(
                                'O',
                                style: TextStyle(
                                  fontFamily: 'Nunito',
                                  fontSize: logoSize,
                                  height: 1.05,
                                  fontWeight: FontWeight.w900,
                                  color: LumoVisualTokens.white,
                                  shadows: glow,
                                ),
                              ),
                              Icon(
                                Icons.star_rounded,
                                size: logoSize * .36,
                                color: LumoVisualTokens.cyan,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Lernen. Spielen. Weiterkommen.',
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: compact ? 9 : 10.5,
                        fontWeight: FontWeight.w800,
                        color: LumoVisualTokens.cyanBright,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: compact ? 6 : 8),
            Expanded(
              flex: compact ? 5 : 11,
              child: Semantics(
                button: onTapStatus != null,
                label:
                    'Level ${state.level}, Klasse ${state.grade}, ${state.stars} Sterne, $xpInLevel von 400 XP',
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: onTapStatus,
                    child: LumoGlassCard(
                      padding: EdgeInsets.fromLTRB(
                          compact ? 4 : 5, compact ? 4 : 5, 4, compact ? 4 : 5),
                      radius: 26,
                      child: Row(
                        children: [
                          Semantics(
                            label: 'Lumo, dein Lernfuchs. Hilfe öffnen',
                            button: true,
                            onTap: onTapFox,
                            excludeSemantics: true,
                            child: GestureDetector(
                              key: const ValueKey('mobile-lumo-button'),
                              excludeFromSemantics: true,
                              onTap: onTapFox,
                              child: SizedBox(
                                width: avatarSize,
                                height: avatarSize,
                                child: ExcludeSemantics(
                                  child: reduceMotion
                                      ? _avatar(size: avatarSize)
                                      : LumoFloating(
                                          amplitude: 3,
                                          duration: const Duration(
                                              milliseconds: 2800),
                                          child: LumoGlowPulse(
                                            color: LumoVisualTokens.cyan,
                                            minBlur: 6,
                                            maxBlur: 16,
                                            child: _avatar(size: avatarSize),
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: compact ? 4 : 7),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Level ${state.level}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Nunito',
                                          fontWeight: FontWeight.w900,
                                          fontSize: compact ? 10 : 12.5,
                                          height: 1.1,
                                          color: LumoVisualTokens.white,
                                        ),
                                      ),
                                    ),
                                    // The star hops when real stars arrive.
                                    LumoCountPop(
                                      key: const ValueKey('top-bar-star-pop'),
                                      value: state.stars,
                                      child: Icon(Icons.star_rounded,
                                          size: compact ? 13 : 17,
                                          color: LumoVisualTokens.gold),
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      '${state.stars}',
                                      style: TextStyle(
                                        fontFamily: 'Nunito',
                                        fontWeight: FontWeight.w900,
                                        fontSize: compact ? 11 : 14,
                                        height: 1.1,
                                        color: LumoVisualTokens.white,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '${state.grade}. Klasse',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Nunito',
                                    fontWeight: FontWeight.w700,
                                    fontSize: compact ? 9 : 10.5,
                                    height: 1.15,
                                    color: LumoVisualTokens.muted,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 4,
                                      child: LumoBarGlint(
                                        key: const ValueKey('top-bar-xp-bar'),
                                        value: xpInLevel / 400,
                                        reduceMotion: reduceMotion,
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(5),
                                          child: TweenAnimationBuilder<double>(
                                          tween: Tween(
                                              begin: 0, end: xpInLevel / 400),
                                          duration: reduceMotion
                                              ? Duration.zero
                                              : const Duration(
                                                  milliseconds: 900),
                                          curve: Curves.easeOutCubic,
                                          builder: (context, value, _) =>
                                              LinearProgressIndicator(
                                            // A visible track: the bar reads as
                                            // a bar even with few points.
                                            minHeight: 8,
                                            // Few real points still show as
                                            // a small fill; the number next
                                            // to the bar and the announced
                                            // value stay exact.
                                            value: xpInLevel > 0 &&
                                                    xpInLevel / 400 <
                                                        LumoTopBar.minXpFill
                                                ? LumoTopBar.minXpFill *
                                                    (value / (xpInLevel / 400))
                                                        .clamp(0.0, 1.0)
                                                : value,
                                            semanticsValue:
                                                '${(xpInLevel / 4).round()}%',
                                            backgroundColor:
                                                const Color(0xFF1D4C86),
                                            valueColor:
                                                const AlwaysStoppedAnimation<
                                                    Color>(
                                              LumoVisualTokens.cyanBright,
                                            ),
                                          ),
                                        ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      flex: 5,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          '$xpInLevel / 400 XP',
                                          style: TextStyle(
                                            fontFamily: 'Nunito',
                                            fontWeight: FontWeight.w800,
                                            fontSize: compact ? 8 : 10,
                                            color: LumoVisualTokens.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded,
                              color: LumoVisualTokens.white,
                              size: compact ? 16 : 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _avatar({double size = 52}) => Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: LumoVisualTokens.glass,
          border: Border.all(color: LumoVisualTokens.cyan, width: 2),
          boxShadow: [
            BoxShadow(
              color: LumoVisualTokens.cyan.withOpacity(.40),
              blurRadius: 9,
            ),
          ],
        ),
        child: ClipOval(
          child: LumoFoxPose(
            pose: LumoDesignFoxPose.avatar,
            size: size - 8,
          ),
        ),
      );
}

class LumoSpeechBubble extends StatelessWidget {
  const LumoSpeechBubble({
    super.key,
    required this.text,
    this.handwritten = false,
    this.alignRight = false,
    this.fontSize,
    this.padding,
  });

  final String text;
  final bool handwritten;
  final bool alignRight;
  final double? fontSize;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => Align(
        alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
        child: Transform.rotate(
          angle: alignRight ? -.025 : .012,
          child: LumoGlassCard(
            padding: padding ??
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            radius: 18,
            child: Text(
              text,
              style: TextStyle(
                fontFamily: handwritten ? null : 'Nunito',
                fontSize: fontSize ?? (handwritten ? 20 : 14),
                fontWeight: handwritten ? FontWeight.w700 : FontWeight.w800,
                fontStyle: handwritten ? FontStyle.italic : FontStyle.normal,
                letterSpacing: handwritten ? .35 : 0,
                color: LumoVisualTokens.white,
              ),
            ),
          ),
        ),
      );
}

/// Glas-Sprechblase mit Cyan-Rand über der Szene, mit Herz am Ende
/// (Bild 02/03: „Du kannst das!“, „Kleine Schritte Große Zukunft!“).
class LumoHeroBubble extends StatelessWidget {
  const LumoHeroBubble({
    super.key,
    required this.text,
    this.title,
    this.handwritten = false,
  });

  final String? title;
  final String text;
  final bool handwritten;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: 'Nunito',
      color: LumoVisualTokens.white,
      fontSize: handwritten ? 12.5 : 11,
      height: 1.15,
      fontStyle: handwritten ? FontStyle.italic : FontStyle.normal,
      fontWeight: handwritten ? FontWeight.w700 : FontWeight.w800,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 10, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF0B3C78).withOpacity(.78),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: LumoVisualTokens.cyan.withOpacity(.8)),
        boxShadow: [
          BoxShadow(
            color: LumoVisualTokens.cyan.withOpacity(.35),
            blurRadius: 14,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null)
            Text(
              title!,
              style: const TextStyle(
                fontFamily: 'Nunito',
                color: LumoVisualTokens.white,
                fontSize: 15,
                height: 1.05,
                fontWeight: FontWeight.w900,
              ),
            ),
          if (title != null) const SizedBox(height: 3),
          Text.rich(
              TextSpan(children: [
                TextSpan(text: '$text '),
                // Herz wie in den Zielbildern (als Symbol, nicht als Schriftzeichen).
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(Icons.favorite_border_rounded,
                      size: style.fontSize! + 3, color: LumoVisualTokens.white),
                ),
              ]),
              style: style),
        ],
      ),
    );
  }
}

class LumoFoxPose extends StatelessWidget {
  const LumoFoxPose({
    super.key,
    required this.pose,
    this.size = 120,
  });

  final LumoDesignFoxPose pose;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: pose.semanticLabel,
        child: Image.asset(
          pose.assetPath,
          width: size,
          height: size,
          fit: BoxFit.contain,
          cacheWidth: (size * 2).round(),
          cacheHeight: (size * 2).round(),
          errorBuilder: (context, error, stackTrace) {
            reportLumoAssetError(pose.assetPath, error);
            if (stackTrace != null) {
              debugPrintStack(
                label: 'LUMO_ASSET_STACK asset=${pose.assetPath}',
                stackTrace: stackTrace,
              );
            }
            return SizedBox(
              width: size,
              height: size,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: LumoVisualTokens.glass,
                  border: Border.all(color: LumoVisualTokens.cyan),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    'POSE FEHLT\n${pose.assetName}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      color: LumoVisualTokens.cyanBright,
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
}

/// Five permanent portrait destinations plus the full scrollable Fold menu.
class LumoBottomNavigation extends StatelessWidget {
  const LumoBottomNavigation({
    super.key,
    required this.active,
    required this.onSelect,
  });

  final LumoSection active;
  final ValueChanged<LumoSection> onSelect;

  static const _items = <_LumoNavigationItem>[
    _LumoNavigationItem(LumoSection.home, Icons.home_rounded, 'Start'),
    _LumoNavigationItem(LumoSection.learn, Icons.menu_book_rounded, 'Lernen'),
    _LumoNavigationItem(
        LumoSection.games, Icons.sports_esports_rounded, 'Spielen'),
    _LumoNavigationItem(LumoSection.tests, Icons.emoji_events_rounded, 'Tests'),
    _LumoNavigationItem(
        LumoSection.profile, Icons.sentiment_satisfied_rounded, 'Profil'),
  ];

  // Match the Fold sidebar's additional destinations, including rewards.
  static const _moreItems = <_LumoNavigationItem>[
    _LumoNavigationItem(LumoSection.rewards, Icons.star_rounded, 'Belohnungen'),
    _LumoNavigationItem(
        LumoSection.reading, Icons.record_voice_over_rounded, 'Lesemodus'),
    _LumoNavigationItem(LumoSection.exercises, Icons.edit_rounded, 'Übungen'),
    _LumoNavigationItem(
        LumoSection.schoolwork, Icons.description_rounded, 'Schularbeit'),
    _LumoNavigationItem(
        LumoSection.scanner, Icons.photo_camera_rounded, 'Foto'),
    _LumoNavigationItem(LumoSection.missions, Icons.flag_rounded, 'Missionen'),
    _LumoNavigationItem(
        LumoSection.progress, Icons.bar_chart_rounded, 'Fortschritt'),
    _LumoNavigationItem(LumoSection.agent, Icons.smart_toy_rounded, 'Lumo'),
    _LumoNavigationItem(
        LumoSection.settings, Icons.settings_rounded, 'Elternbereich'),
  ];

  void _showMore(BuildContext context) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: LumoVisualTokens.navigation,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .78,
        minChildSize: .4,
        maxChildSize: .95,
        builder: (context, controller) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              key: const ValueKey('lumo-nav-more-handle'),
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: LumoVisualTokens.cyan.withOpacity(.7),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Mehr mit Lumo',
                            style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                                color: LumoVisualTokens.white)),
                        Text('Alle Bereiche – nach unten scrollen',
                            style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 12,
                                color: LumoVisualTokens.muted)),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('lumo-nav-more-close'),
                    tooltip: 'Menü schließen',
                    icon: const Icon(Icons.close_rounded,
                        color: LumoVisualTokens.cyanBright),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
            ),
            Divider(color: LumoVisualTokens.cyan.withOpacity(.25), height: 1),
            Expanded(
              child: ListView.builder(
                key: const ValueKey('lumo-nav-extra-scroll'),
                controller: controller,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                itemCount: _moreItems.length,
                itemBuilder: (context, index) {
                  final item = _moreItems[index];
                  final selected = item.section == active;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Material(
                      color: selected
                          ? LumoVisualTokens.cyan.withOpacity(.16)
                          : LumoVisualTokens.glass.withOpacity(.5),
                      borderRadius: BorderRadius.circular(18),
                      child: ListTile(
                        key: ValueKey('lumo-nav-extra-' + item.section.name),
                        minTileHeight: 56,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                          side: BorderSide(
                              color: selected
                                  ? LumoVisualTokens.cyan.withOpacity(.8)
                                  : LumoVisualTokens.cyan.withOpacity(.16)),
                        ),
                        leading: Icon(item.icon,
                            size: 25, color: LumoVisualTokens.cyanBright),
                        title: Text(item.label,
                            style: const TextStyle(
                                fontFamily: 'Nunito',
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: LumoVisualTokens.white)),
                        trailing: Icon(
                            selected
                                ? Icons.check_circle_rounded
                                : Icons.chevron_right_rounded,
                            color: LumoVisualTokens.cyanBright),
                        selected: selected,
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          onSelect(item.section);
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool get _moreSelected => _moreItems.any((item) => item.section == active);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(4, 5, 4, 4),
        decoration: BoxDecoration(
          color: LumoVisualTokens.navigation.withOpacity(.98),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(
              top: BorderSide(color: LumoVisualTokens.cyan.withOpacity(.42))),
          boxShadow: [
            BoxShadow(
                color: LumoVisualTokens.cyan.withOpacity(.16),
                blurRadius: 20,
                offset: const Offset(0, -3))
          ],
        ),
        child: Row(
          children: [
            Expanded(child: LayoutBuilder(
              builder: (context, constraints) {
                // Full five tabs fit at normal phone width. Extra-narrow covers
                // can swipe the primary rail; the More control never scrolls away.
                final minTabWidth = 56.0 *
                    MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.5);
                final tabWidth =
                    constraints.maxWidth / _items.length >= minTabWidth
                        ? constraints.maxWidth / _items.length
                        : minTabWidth;
                return SingleChildScrollView(
                  key: const ValueKey('lumo-nav-primary-scroll'),
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(children: [
                    for (final item in _items)
                      SizedBox(width: tabWidth, child: _buildTab(item)),
                  ]),
                );
              },
            )),
            Container(
                width: 1,
                height: 40,
                color: LumoVisualTokens.cyan.withOpacity(.30)),
            SizedBox(
              width: 67,
              child: Semantics(
                button: true,
                selected: _moreSelected,
                label: 'Mehr',
                child: InkWell(
                  key: const ValueKey('lumo-nav-more'),
                  borderRadius: BorderRadius.circular(15),
                  onTap: () => _showMore(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.keyboard_arrow_up_rounded,
                            size: 25,
                            color: _moreSelected
                                ? LumoVisualTokens.cyanBright
                                : LumoVisualTokens.cyan),
                        const SizedBox(height: 2),
                        Text('Mehr',
                            style: TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: _moreSelected
                                    ? LumoVisualTokens.cyanBright
                                    : LumoVisualTokens.muted)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildTab(_LumoNavigationItem item) {
    final selected = active == item.section;
    final color =
        selected ? LumoVisualTokens.cyanBright : LumoVisualTokens.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: InkWell(
        key: ValueKey('lumo-nav-' + item.label.toLowerCase()),
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.selectionClick();
          onSelect(item.section);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            AnimatedScale(
                scale: selected ? 1.12 : 1,
                duration: const Duration(milliseconds: 180),
                child: Icon(item.icon,
                    size: 25,
                    color: color,
                    shadows: selected
                        ? const [
                            Shadow(
                                color: LumoVisualTokens.cyan, blurRadius: 12),
                          ]
                        : null)),
            const SizedBox(height: 2),
            Text(item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                    fontSize: 11,
                    color: color,
                    shadows: selected
                        ? const [
                            Shadow(color: LumoVisualTokens.cyan, blurRadius: 8),
                          ]
                        : null)),
          ]),
        ),
      ),
    );
  }
}

class LumoFoldProgressPanel extends StatelessWidget {
  const LumoFoldProgressPanel({
    super.key,
    required this.appState,
    required this.onOpenRewards,
  });

  final LumoAppState appState;
  final VoidCallback onOpenRewards;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: appState,
        builder: (context, _) {
          final skills = appState.learningSkills();
          final dailyGoal = appState.state.settings.dailyGoal.clamp(1, 500);
          final dailyDone = appState.learningDailyDone();
          return SizedBox(
            width: 226,
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(left: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LumoGlassCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Dein Lernfortschritt',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: LumoVisualTokens.white,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          runSpacing: 12,
                          children: [
                            _FoldSkillRing(
                              label: 'Mathe',
                              value: _masteryFor(skills.values, 'Mathematik'),
                            ),
                            _FoldSkillRing(
                              label: 'Deutsch',
                              value: _masteryFor(skills.values, 'Deutsch'),
                            ),
                            _FoldSkillRing(
                              label: 'Lesen',
                              value: _masteryFor(skills.values, 'Lesen'),
                            ),
                            _FoldSkillRing(
                              label: 'Sachunterricht',
                              value:
                                  _masteryFor(skills.values, 'Sachunterricht'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  LumoGlassCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Tägliche Aufgaben',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            fontWeight: FontWeight.w900,
                            color: LumoVisualTokens.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$dailyDone von $dailyGoal Aufgaben geschafft',
                          style: const TextStyle(
                            fontFamily: 'Nunito',
                            color: LumoVisualTokens.muted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LumoAnimatedValue(
                            value: (dailyDone / dailyGoal).clamp(0.0, 1.0),
                            builder: (context, v) => LinearProgressIndicator(
                              value: v,
                              minHeight: 7,
                              backgroundColor: LumoVisualTokens.navigation,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                LumoVisualTokens.cyanBright,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onOpenRewards,
                      borderRadius: BorderRadius.circular(24),
                      child: LumoGlassCard(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              color: LumoVisualTokens.gold,
                              size: 28,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Deine Belohnungen',
                                    style: TextStyle(
                                      fontFamily: 'Nunito',
                                      fontWeight: FontWeight.w900,
                                      color: LumoVisualTokens.white,
                                    ),
                                  ),
                                  Text(
                                    '${appState.state.stars} Sterne',
                                    style: const TextStyle(
                                      fontFamily: 'Nunito',
                                      color: LumoVisualTokens.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right_rounded,
                                color: LumoVisualTokens.cyan),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

  double _masteryFor(Iterable<SkillRecord> records, String subject) {
    final matching =
        records.where((record) => record.subject == subject).toList();
    if (matching.isEmpty) return 0;
    return matching.fold<int>(0, (total, record) => total + record.mastery) /
        matching.length /
        100;
  }
}

class _FoldSkillRing extends StatelessWidget {
  const _FoldSkillRing({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 84,
        child: Column(
          children: [
            SizedBox(
              width: 62,
              height: 62,
              child: LumoAnimatedValue(
                value: value,
                builder: (context, value) => Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: value,
                      strokeWidth: 6,
                      backgroundColor: LumoVisualTokens.navigation,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        LumoVisualTokens.cyanBright,
                      ),
                    ),
                    Text(
                      '${(value * 100).round()}%',
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: LumoVisualTokens.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: LumoVisualTokens.muted,
              ),
            ),
          ],
        ),
      );
}

class _LumoNavigationItem {
  const _LumoNavigationItem(this.section, this.icon, this.label);

  final LumoSection section;
  final IconData icon;
  final String label;
}
