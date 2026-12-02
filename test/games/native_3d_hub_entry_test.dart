import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/features/games/games_content.dart';
import 'package:lumo_lernen/features/games/world/world_school_lesson_screen.dart';

class _HubOwnerState extends LumoAppState {
  int generation = 0;

  @override
  int get profileGeneration => generation;
}

void _worldHandoffTest({required bool changeOwner}) {
  testWidgets(
      changeOwner
          ? 'profile change during hub return cannot launch another childs World'
          : 'real hub entry reopens World with its profile and school callback',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    const bridge = MethodChannel('lumo_lernen/bridge');
    final calls = <MethodCall>[];
    final app = _HubOwnerState();
    app.state.grade = 2;
    addTearDown(app.dispose);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(bridge, (call) async {
      if (call.method != 'launch3D') return null;
      calls.add(call);
      if ((call.arguments as Map)['scene'] == 'games') {
        return {'destination': 'games', 'openGame': 'world'};
      }
      return {
        'destination': 'learn',
        'worldMission': jsonEncode({
          'version': 1,
          'id': 'school_numbers',
          'requestId': 'world-school-hub-request-001',
          'subject': 'Mathematik',
          'grade': 2,
          'returnGame': 'world',
        }),
      };
    });
    try {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: GamesContent(
                appState: app,
                onGameReturn: () async {
                  if (changeOwner) app.generation++;
                })),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 700));
      final entry = find.byKey(const ValueKey('spielwelt-native-3d-hub'));
      await tester.ensureVisible(entry);
      await tester.pump();
      await tester.tap(entry);
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(milliseconds: 700));
      // The new route first lays out offstage, then becomes visible on the
      // following frame. Assert the visible school after that real transition.
      await tester.pump();
      expect(calls, hasLength(changeOwner ? 1 : 2));
      expect((calls.first.arguments as Map)['scene'], 'games');
      if (changeOwner) {
        expect(find.byType(WorldSchoolLessonScreen), findsNothing);
      } else {
        final hub = calls.first.arguments as Map;
        final world = calls.last.arguments as Map;
        expect(world['scene'], 'world');
        expect(world['grade'], 2);
        expect(world['subject'], 'Mathematik');
        expect(world['childKey'], hub['childKey']);
        expect(world.containsKey('worldLearningReceipt'), isFalse);
        expect(find.byType(WorldSchoolLessonScreen), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    } finally {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(bridge, null);
      debugDefaultTargetPlatformOverride = null;
      await tester.binding.setSurfaceSize(null);
    }
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  _worldHandoffTest(changeOwner: false);
  _worldHandoffTest(changeOwner: true);

  testWidgets('real native 3D games hub is visibly enterable from Flutter',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    const bridge = MethodChannel('lumo_lernen/bridge');
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(bridge, (call) async {
      calls.add(call);
      return {'destination': 'games'};
    });
    try {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      final app = LumoAppState();
      addTearDown(app.dispose);
      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: GamesContent(appState: app))),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump(const Duration(milliseconds: 700));
      const key = ValueKey('spielwelt-native-3d-hub');
      final entry = find.byKey(key);
      expect(entry, findsOneWidget,
          reason: 'The existing Godot game_hub must not remain unreachable');
      await tester.ensureVisible(entry);
      await tester.pump();
      expect(tester.getSize(entry).height, greaterThanOrEqualTo(48));
      await tester.tap(entry);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump(const Duration(milliseconds: 700));
      final launches =
          calls.where((call) => call.method == 'launch3D').toList();
      expect(launches.length, 1);
      final request = launches.single.arguments as Map;
      expect(request['scene'], 'games',
          reason: 'Never silently replace the real 3D hub with Kart');
      expect(request['grade'], inInclusiveRange(1, 4));
      expect(request['childKey'], isNotNull);
      expect(tester.takeException(), isNull);
    } finally {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(bridge, null);
      debugDefaultTargetPlatformOverride = null;
      await tester.binding.setSurfaceSize(null);
    }
  });
}
