import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_shell.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_music.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/features/home/home_content.dart';
import 'package:lumo_lernen/features/home/widgets/home_music_switch.dart';
import 'package:lumo_lernen/features/settings/settings_content.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _LocalAudioCache extends AudioCache {
  @override
  Future<Uri> load(String fileName) async => Uri.file('/tmp/$fileName');
}

class _TestArtwork extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key.endsWith('.png') || key.endsWith('.webp')) {
      return ByteData.sublistView(base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGOwT1kPAAI4AVMV7Y4kAAAAAElFTkSuQmCC',
      ));
    }
    return rootBundle.load(key);
  }
}

Future<void> _frames(WidgetTester tester) async {
  for (var index = 0; index < 6; index++) {
    // The audio plugin holds its initialization future across widget tests.
    // Deliver native acknowledgements on the real event loop.
    await tester.runAsync(() => tester.pump(const Duration(milliseconds: 80)));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const playerId = 'lumo-menu-music';
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final music = LumoMusic.instance;
  final calls = <MethodCall>[];
  final voice = LumoVoice.instance.status;
  MockStreamHandlerEventSink? eventSink;
  Completer<void>? awaitingResume;
  VoidCallback? onResume;

  Iterable<MethodCall> native(String method) =>
      calls.where((call) => call.method == method);
  Iterable<double> volumes() => native('setVolume').map(
        (call) => (call.arguments['volume'] as num).toDouble(),
      );

  setUpAll(() {
    AudioCache.instance = _LocalAudioCache();
    messenger.setMockMethodCallHandler(
        const MethodChannel('xyz.luan/audioplayers.global'), (_) async => null);
    messenger.setMockStreamHandler(
      const EventChannel('xyz.luan/audioplayers.global/events'),
      MockStreamHandler.inline(onListen: (_, __) {}),
    );
    messenger.setMockStreamHandler(
      const EventChannel('xyz.luan/audioplayers/events/$playerId'),
      MockStreamHandler.inline(onListen: (_, sink) {
        eventSink = sink;
      }),
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async {
        if (call.arguments['playerId'] != playerId) return null;
        calls.add(call);
        if (call.method == 'setSourceUrl') {
          eventSink?.success({'event': 'audio.onPrepared', 'value': true});
        }
        if (call.method == 'resume' && awaitingResume != null) {
          onResume?.call();
          await awaitingResume!.future;
        }
        return null;
      },
    );
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'lumo_app_settings_v1': jsonEncode(const AppSettings(
        voiceEnabled: false,
        autoReadEnabled: false,
        reduceAnimations: true,
      ).toJson()),
    });
    voice.value = VoiceStatus.idle;
    await music.dispose();
    await music.init();
    calls.clear();
    awaitingResume = null;
    onResume = null;
  });

  Future<void> showHome(WidgetTester tester,
      {GlobalKey<NavigatorState>? navigator,
      Size size = const Size(390, 840)}) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.runAsync(() => tester.pumpWidget(DefaultAssetBundle(
          bundle: _TestArtwork(),
          child: MaterialApp(
            navigatorKey: navigator,
            theme: LumoAppTheme.light(),
            home: const AppShell(),
          ),
        )));
    await _frames(tester);
  }

  LumoAppState appState(WidgetTester tester) =>
      tester.widget<HomeContent>(find.byType(HomeContent)).appState;

  test('stored mute and retired owners do not start or stop a newer menu',
      () async {
    await music.dispose();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('lumo_music_muted', true);
    await music.init();
    final oldShell = Object();
    final newShell = Object();
    await music.setMenuActive(oldShell, true);
    expect(native('resume'), isEmpty);

    music.muted = false;
    await music.setMenuActive(newShell, true);
    expect(native('resume'), hasLength(1));
    await music.setMenuActive(oldShell, false);
    expect(native('stop'), isEmpty);
    await music.setMenuActive(newShell, false);
    expect(native('stop'), hasLength(1));
  });

  testWidgets('explicit music player ducks speech and releases its owner',
      (tester) async {
    final owner = Object();
    await tester.runAsync(() => music.setMenuActive(owner, true));
    expect(native('resume'), hasLength(1),
        reason: 'Calls: ${calls.map((call) => call.method).join(', ')}');
    expect(native('setSourceUrl').single.arguments['url'],
        endsWith('/audio/music/lumo_menu_sanfte_reise.m4a'));
    expect(volumes().last, inInclusiveRange(0.08, 0.14));

    voice.value = VoiceStatus.preparing;
    await _frames(tester);
    expect(volumes().last, inInclusiveRange(0.0, 0.04));
    voice.value = VoiceStatus.speaking;
    await _frames(tester);
    expect(volumes().last, inInclusiveRange(0.0, 0.04));
    voice.value = VoiceStatus.idle;
    await _frames(tester);
    expect(volumes().last, inInclusiveRange(0.08, 0.14));
    expect(native('resume'), hasLength(1));

    await tester.runAsync(() => music.setMenuActive(owner, false));
    await _frames(tester);
    expect(native('stop'), isNotEmpty);
  });

  testWidgets('music carries from home into learning and ducks further there',
      (tester) async {
    final owner = Object();
    await tester.runAsync(() => music.setMenuActive(owner, true));
    final homeVolume = volumes().last;
    await tester.runAsync(() => music.setMenuActive(owner, true, learning: true));
    final studyVolume = volumes().last;
    expect(studyVolume, greaterThan(0));
    expect(studyVolume, lessThan(homeVolume));
    expect(native('resume'), hasLength(1));
    voice.value = VoiceStatus.speaking;
    await _frames(tester);
    expect(volumes().last, lessThan(studyVolume));
    await tester.runAsync(() => music.setMenuActive(owner, false));
    expect(native('stop'), hasLength(1));
  });

  testWidgets(
      'home, navigation, settings changes and resume never start menu playback',
      (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await showHome(tester, navigator: navigator);
    final app = appState(tester);
    expect(native('resume'), isEmpty);

    unawaited(showModalBottomSheet<void>(
      context: navigator.currentState!.overlay!.context,
      builder: (_) => const Text('Spracheingabe'),
    ));
    await _frames(tester);
    expect(native('stop'), isEmpty);
    navigator.currentState!.pop();
    await _frames(tester);
    expect(native('resume'), isEmpty);

    app.updateSettings(app.state.settings.copyWith(calmMode: true));
    await _frames(tester);
    expect(native('stop'), isEmpty);
    app.updateSettings(
        app.state.settings.copyWith(calmMode: false, soundEnabled: false));
    await _frames(tester);
    expect(native('resume'), isEmpty);
    app.updateSettings(app.state.settings.copyWith(soundEnabled: true));
    await _frames(tester);
    expect(native('resume'), isEmpty);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await _frames(tester);
    expect(native('stop'), isEmpty);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _frames(tester);
    expect(native('resume'), isEmpty);

    app.setSection(LumoSection.tests);
    await _frames(tester);
    expect(native('stop'), isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    await _frames(tester);
    expect(native('resume'), isEmpty);
  });

  testWidgets('home plays the calm loop and stops under Kart or system',
      (tester) async {
    final study = ValueNotifier(false);
    final navigator = GlobalKey<NavigatorState>();
    addTearDown(study.dispose);
    await tester.runAsync(() => tester.pumpWidget(MaterialApp(
      navigatorKey: navigator,
      home: ValueListenableBuilder(
        valueListenable: study,
        builder: (_, learning, __) => LumoHostMusicScope(
          enabled: true,
          learning: learning,
          child: const Scaffold(body: Text('Flutter shell')),
        ),
      ),
    )));
    await _frames(tester);
    expect(native('setSourceUrl').single.arguments['url'],
        endsWith('/audio/music/lumo_menu_sanfte_reise.m4a'));
    expect(native('resume'), hasLength(1));
    expect(volumes().last, closeTo(0.12, 0.001));

    study.value = true;
    await _frames(tester);
    expect(native('resume'), hasLength(1));
    expect(volumes().last, closeTo(0.06, 0.001));

    study.value = false;
    await _frames(tester);
    expect(native('stop'), isEmpty);
    expect(volumes().last, closeTo(0.12, 0.001));
    unawaited(navigator.currentState!.push<void>(
      MaterialPageRoute(builder: (_) => const Scaffold(body: Text('Kart'))),
    ));
    await _frames(tester);
    expect(native('stop'), hasLength(1));
    expect(volumes().last, 0);
    expect(music.current, isNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await _frames(tester);
    navigator.currentState!.pop();
    await _frames(tester);
    expect(native('resume'), hasLength(1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _frames(tester);
    expect(native('resume'), hasLength(2));
    expect(native('setSourceUrl'), hasLength(1));
    expect(native('stop'), hasLength(1));
    expect(music.current, LumoMusicTrack.chillLoop);
    await tester.runAsync(() => tester.pumpWidget(const SizedBox.shrink()));
    await _frames(tester);
    expect(native('stop'), hasLength(2));
    // Release the platform player's event subscription while the widget
    // harness is still alive. The next case must not wait on this one.
    await tester.runAsync(
      () => music.dispose().timeout(const Duration(seconds: 5)),
    );
  });

  test('a cancelled native start stays silent even if resume completes late',
      () async {
    awaitingResume = Completer<void>();
    final reachedResume = Completer<void>();
    onResume = reachedResume.complete;
    final owner = Object();
    final start = music.setMenuActive(owner, true);
    await reachedResume.future.timeout(const Duration(seconds: 5));
    expect(volumes().last, 0.0);
    final stop = music.setMenuActive(owner, false);
    awaitingResume!.complete();
    await Future.wait([start, stop]);
    expect(volumes(), everyElement(0.0));
    expect(native('stop'), isNotEmpty);
  });

  testWidgets(
      'Eltern können ruhige Musik unabhängig von den Sprachoptionen abwählen',
      (tester) async {
    const window = Size(900, 940);
    final toggle = find.widgetWithText(SwitchListTile, 'Leise Hintergrundmusik');
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await _frames(tester);
      if (finder == toggle) {
        expect(find.byType(SettingsContent), findsOneWidget);
        // The full settings column is laid out even outside the viewport.
        // Gesture coordinates are inside the desktop content pane, not
        // relative to the potentially off-screen scrollable's render box.
        final gestureStart = Offset(window.width * .62, window.height * .81);
        final gestureDelta = Offset(0, -window.height * .36);
        for (var drag = 0;
            drag < 10 && finder.hitTestable().evaluate().isEmpty;
            drag++) {
          await tester.dragFrom(gestureStart, gestureDelta);
          await _frames(tester);
        }
      }
      expect(finder.hitTestable(), findsOneWidget);
      await tester.runAsync(() => tester.tap(finder));
      await _frames(tester);
    }

    await tester.runAsync(() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('lumo_music_muted', false);
    });
    for (var launch = 0; launch < 2; launch++) {
      await showHome(tester, size: window);
      await tap(find.text('Eltern'));
      expect(find.text('Ton und Stimme'), findsOneWidget);
      expect(find.text('Lumo-Stimme'), findsOneWidget);
      expect(tester.widget<SwitchListTile>(toggle).value, launch == 0);
      if (launch == 0) {
        await tap(toggle);
        expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
        final prefs = await tester.runAsync(SharedPreferences.getInstance);
        expect(prefs?.getBool('lumo_music_muted'), isTrue);
      }
      await tap(find.text('Start'));
      expect(find.byType(HomeContent), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await _frames(tester);
    }
    expect(native('resume'), isEmpty);
    expect(native('setSourceUrl'), isEmpty);
  });
}
