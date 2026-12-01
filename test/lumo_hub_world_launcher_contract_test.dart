import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/features/lumo3d/lumo3d_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _bridge = MethodChannel('lumo_lernen/bridge');

class _OwnerState extends LumoAppState {
  int generation = 0;

  @override
  int get profileGeneration => generation;

  @override
  Future<void> flushRewards() async {}
}

Future<BuildContext> _mount(WidgetTester tester) async {
  late BuildContext context;
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(body: Builder(builder: (value) {
      context = value;
      return const Text('Hub origin');
    })),
  ));
  return context;
}

void _androidTest(String name, Future<void> Function(WidgetTester) body) {
  testWidgets(name, (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      await body(tester);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_bridge, (call) async {
      calls.add(call);
      return {'destination': 'games', 'openGame': 'world'};
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_bridge, null);
  });

  _androidTest('hub hands the captured owner to the existing World caller',
      (tester) async {
    final app = _OwnerState();
    addTearDown(app.dispose);
    final context = await _mount(tester);
    LearningProfileLease? captured;
    final pending = launchLumo3D(context,
        scene: 'games',
        appState: app,
        onWorldHubRequest: (owner) => captured = owner);
    await tester.pump();
    expect(await pending, isTrue);
    expect(calls, hasLength(1));
    expect((calls.single.arguments as Map)['scene'], 'games');
    expect(captured, isNotNull);
    expect(app.canUseLearningLease(captured!), isTrue);
    expect(captured!.generation, app.profileGeneration);
    expect(captured!.studentId, (await app.captureLearningProfile()).studentId);
  });

  _androidTest('World handoff requires the hub and an existing profile owner',
      (tester) async {
    final app = _OwnerState();
    addTearDown(app.dispose);
    final context = await _mount(tester);
    var callbacks = 0;
    for (final scene in ['world', 'kart', 'run', 'learning', 'cards']) {
      expect(
        await launchLumo3D(context,
            scene: scene, appState: app, onWorldHubRequest: (_) => callbacks++),
        isFalse,
      );
    }
    expect(
        await launchLumo3D(context,
            scene: 'games', onWorldHubRequest: (_) => callbacks++),
        isFalse);
    expect(calls, isEmpty);
    expect(callbacks, 0);
  });

  _androidTest('only the exact navigation result opens World', (tester) async {
    final app = _OwnerState();
    addTearDown(app.dispose);
    final context = await _mount(tester);
    var callbacks = 0;
    for (final response in <Map<String, Object?>>[
      {'destination': 'games'},
      {'destination': 'learn', 'openGame': 'world'},
      {'destination': 'games', 'openGame': 'kart'},
      {'destination': 'games', 'openGame': true},
      {'destination': 'games', 'openGame': null},
      {'destination': 'games', 'openGame': 'world', 'grade': 4},
      {'destination': 'games', 'openGame': 'world', 'childKey': 'foreign'},
      {'destination': 'games', 'openGame': 'world', 'worldMission': '{}'},
      {'destination': 'games', 'openGame': 'world', 'stars': 100},
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_bridge, (_) async => response);
      final pending = launchLumo3D(context,
          scene: 'games', appState: app, onWorldHubRequest: (_) => callbacks++);
      await tester.pump();
      expect(await pending, isTrue);
    }
    expect(callbacks, 0);
  });

  _androidTest('a changed profile discards an outstanding World handoff',
      (tester) async {
    final app = _OwnerState();
    addTearDown(app.dispose);
    final response = Completer<Map<String, Object>>();
    var callbacks = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_bridge, (call) {
      calls.add(call);
      return response.future;
    });
    final context = await _mount(tester);
    final pending = launchLumo3D(context,
        scene: 'games', appState: app, onWorldHubRequest: (_) => callbacks++);
    await tester.pump();
    expect(calls, hasLength(1));
    app.generation++;
    response.complete({'destination': 'games', 'openGame': 'world'});
    await tester.pump();
    expect(await pending, isFalse);
    expect(callbacks, 0);
  });

  _androidTest('a covered route does not navigate after a late hub return',
      (tester) async {
    final app = _OwnerState();
    addTearDown(app.dispose);
    final response = Completer<Map<String, Object>>();
    var callbacks = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_bridge, (_) => response.future);
    final context = await _mount(tester);
    final pending = launchLumo3D(context,
        scene: 'games', appState: app, onWorldHubRequest: (_) => callbacks++);
    await tester.pump();
    unawaited(Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => const Scaffold(body: Text('Another page')))));
    await tester.pumpAndSettle();
    response.complete({'destination': 'games', 'openGame': 'world'});
    await tester.pump();
    expect(await pending, isTrue);
    expect(callbacks, 0);
    expect(find.text('Another page'), findsOneWidget);
  });

  _androidTest('hub cannot acquire the existing World mission callback',
      (tester) async {
    final app = _OwnerState();
    addTearDown(app.dispose);
    final context = await _mount(tester);
    expect(
      await launchLumo3D(context,
          scene: 'games', appState: app, onWorldMission: (_) {}),
      isFalse,
    );
    expect(calls, isEmpty);
  });
}
