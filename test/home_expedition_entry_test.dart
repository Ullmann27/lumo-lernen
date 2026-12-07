import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/features/home/home_content.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('lumo_lernen/bridge');

  for (final (width, scale, refuse) in [
    (320.0, 1.5, false), (690.0, 1.0, false),
    (320.0, 1.5, true), (690.0, 1.0, true),
  ]) {
    testWidgets('Weltall uses the actual route at $width dp, refused=$refuse',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(Size(width, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final app = LumoAppState();
      addTearDown(app.dispose);
      final calls = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'launch3D') {
          calls.add(call);
          if (refuse) throw PlatformException(code: 'invalid_scene');
          return {'destination': 'games'};
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(width, 915),
            textScaler: TextScaler.linear(scale),
            disableAnimations: true,
          ),
          child: Scaffold(
            body: HomeContent(
              appState: app,
              onSection: (_) {},
              drawBackground: false,
            ),
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('home-learn')), findsOneWidget);
      expect(find.byKey(const ValueKey('home-games')), findsOneWidget);
      final entry = find.byKey(const ValueKey('home-register-space-expedition'));
      final register = find.byKey(const ValueKey('home-subject-register'));
      await tester.ensureVisible(register);
      await tester.pump();
      if (entry.evaluate().isEmpty) {
        final row = find.descendant(
            of: register, matching: find.byType(Scrollable));
        await tester.scrollUntilVisible(entry, 92, scrollable: row);
      }
      await tester.ensureVisible(entry);
      await tester.pump(const Duration(milliseconds: 100));
      expect(entry.hitTestable(), findsOneWidget);
      expect(tester.getSize(entry).shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(entry);
      for (var i = 0; i < 10 && calls.isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(calls, hasLength(1));
      expect(calls.single.arguments['scene'], 'expedition');
      expect(calls.single.arguments['subject'], 'Sachunterricht');
      expect(calls.single.arguments['livingVillage'], isNull);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      if (refuse) {
        expect(find.textContaining('Die angeforderte 3D-Welt ist nicht verfügbar'),
            findsOneWidget);
        expect(find.byType(HomeContent), findsOneWidget);
        expect(calls.map((call) => call.arguments['scene']), ['expedition']);
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }, variant: TargetPlatformVariant({TargetPlatform.android}));
  }
}
