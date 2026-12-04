import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/lumo_music.dart';

class HomeMusicSwitch extends StatefulWidget {
  const HomeMusicSwitch({super.key});

  @override
  State<HomeMusicSwitch> createState() => _HomeMusicSwitchState();
}

class _HomeMusicSwitchState extends State<HomeMusicSwitch>
    with WidgetsBindingObserver, AutomaticKeepAliveClientMixin {
  static const _key = 'home_quiet_music_v1';
  bool _enabled = false;
  bool _changed = false;
  bool _current = false;
  bool _foreground = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    unawaited(_restore());
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted || _changed) return;
      setState(() => _enabled = prefs.getBool(_key) ?? false);
      _sync();
    } catch (_) {
      // Storage is optional. The switch still works for this session.
    }
  }

  Future<void> _change(bool value) async {
    _changed = true;
    setState(() => _enabled = value);
    _sync();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, value);
    } catch (_) {
      // Keep the local choice.
    }
  }

  void _sync() {
    if (LumoMusic.nativeMenuEnabled) {
      unawaited(LumoMusic.instance.setMenuActive(
          this, _enabled && _current && _foreground));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _current = (ModalRoute.isCurrentOf(context) ?? true) && TickerMode.of(context);
    _sync();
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
  Widget build(BuildContext context) {
    super.build(context);
    return SwitchListTile(
      key: const ValueKey('home-quiet-music'),
      secondary: const Icon(Icons.music_note_rounded),
      title: const Text('Leise Musik auf der Startseite'),
      value: _enabled,
      onChanged: _change,
    );
  }
}
