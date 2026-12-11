import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/lumo_music.dart';

/// The shell owns the quiet loop on the home and eligible study routes.
/// A call, another route, or Android taking the foreground pauses playback.
class LumoHostMusicScope extends StatefulWidget {
  const LumoHostMusicScope(
      {super.key,
      required this.enabled,
      required this.learning,
      required this.child});

  final bool enabled, learning;
  final Widget child;

  @override
  State<LumoHostMusicScope> createState() => _LumoHostMusicScopeState();
}

class _LumoHostMusicScopeState extends State<LumoHostMusicScope>
    with WidgetsBindingObserver {
  bool _current = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    binding.addObserver(this);
    _foreground = binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
  }

  void _sync() {
    unawaited(LumoMusic.instance.setMenuActive(
      this,
      widget.enabled && _current && _foreground,
      learning: widget.learning,
    ));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _current =
        (ModalRoute.isCurrentOf(context) ?? true) && TickerMode.of(context);
    _sync();
  }

  @override
  void didUpdateWidget(LumoHostMusicScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled != oldWidget.enabled ||
        widget.learning != oldWidget.learning) _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _current = false;
    _sync();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class HomeMusicSwitch extends StatefulWidget {
  const HomeMusicSwitch({
    super.key,
    required this.builder,
    this.title = 'Leise Musik beim Lernen',
    this.subtitle,
  });

  final Widget Function(Widget control) builder;
  final String title;
  final String? subtitle;

  @override
  State<HomeMusicSwitch> createState() => _HomeMusicSwitchState();
}

class _HomeMusicSwitchState extends State<HomeMusicSwitch> {
  final _music = LumoMusic.instance;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_restore());
  }

  Future<void> _restore() async {
    await _music.init();
    if (mounted) setState(() => _loaded = true);
  }

  @override
  Widget build(BuildContext context) => widget.builder(SwitchListTile(
        key: const ValueKey('home-quiet-music'),
        secondary: const Icon(Icons.music_note_rounded),
        title: Text(widget.title),
        subtitle: widget.subtitle == null ? null : Text(widget.subtitle!),
        value: !_music.muted,
        onChanged:
            !_loaded ? null : (value) => setState(() => _music.muted = !value),
      ));
}
