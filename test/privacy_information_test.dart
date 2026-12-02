import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/features/onboarding/lumo_onboarding_holo_screen.dart';
import 'package:lumo_lernen/features/settings/lumo_privacy_screen.dart';
import 'package:lumo_lernen/features/settings/settings_content.dart';

Future<void> _frames(WidgetTester tester, [int count = 30]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
}

Future<void> _withoutNetwork(Future<void> Function() body) async {
  var clients = 0;
  await HttpOverrides.runZoned(body, createHttpClient: (_) {
    clients++;
    throw StateError(
        'Reading data information must not create a network client');
  });
  expect(clients, 0);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('Nunito')
          ..addFont(rootBundle.load('assets/fonts/Nunito-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Nunito-Bold.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({'privacy-keep': 'unchanged'});
    LumoVoice.instance.isEnabled = false;
  });

  testWidgets('information is reachable before a profile is submitted',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var submittedProfiles = 0;
    await _withoutNetwork(() async {
      await tester.pumpWidget(MaterialApp(
        theme: LumoAppTheme.light(),
        home: LumoOnboardingScreen(onFinished: (_) => submittedProfiles++),
      ));
      await _frames(tester);
      final button = find.byType(LumoPrivacyButton);
      await tester.ensureVisible(button);
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      await tester.tap(button);
      await _frames(tester);
      expect(find.byType(LumoPrivacyScreen), findsOneWidget);
      expect(find.text('Datenschutz bei Lumo'), findsOneWidget);
      expect(submittedProfiles, 0);
      await tester.pageBack();
      await _frames(tester);
      expect(find.byType(LumoPrivacyScreen), findsNothing);
      expect(find.text("Los geht's!"), findsOneWidget);
      expect(submittedProfiles, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await _frames(tester, 3);
    });
  });

  testWidgets('parent settings open local information without changing data',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final app = (await tester.runAsync(() async => LumoAppState()))!;
    addTearDown(app.dispose);
    await tester.runAsync(() async {
      app.update(app.state.copyWith(childName: 'Hanna', grade: 2));
      await app.school.setActiveStudent('privacy-information-child');
      await app.loadLearningProfile();
      app.updateSettings(const AppSettings(
        voiceEnabled: false,
        autoReadEnabled: false,
        soundEnabled: false,
        reduceAnimations: true,
        calmMode: true,
      ));
    });
    await _withoutNetwork(() async {
      await tester.pumpWidget(MaterialApp(
        theme: LumoAppTheme.light(),
        home: Scaffold(body: SettingsContent(appState: app)),
      ));
      await _frames(tester);
      final button = find.byType(LumoPrivacyButton);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await _frames(tester);
      expect(find.byType(LumoPrivacyScreen), findsOneWidget);
      expect(find.textContaining('Google ML Kit'), findsOneWidget);
      expect(app.state.childName, 'Hanna');
      expect(app.state.grade, 2);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('privacy-keep'), 'unchanged');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await _frames(tester, 3);
    });
  });

  for (final (size, scale) in [
    (const Size(320, 640), 2.0),
    (const Size(360, 800), 1.0),
    (const Size(840, 1100), 1.8),
  ]) {
    testWidgets('all data controls remain readable at $size with scale $scale',
        (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const captureKey = ValueKey('privacy-information-capture');
      await _withoutNetwork(() async {
        await tester.pumpWidget(MaterialApp(
          theme: LumoAppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
            ),
            child: child!,
          ),
          home: const RepaintBoundary(
            key: captureKey,
            child: LumoPrivacyScreen(),
          ),
        ));
        await _frames(tester, 5);
        final directory = Platform.environment['LUMO_PRIVACY_CAPTURE_DIR'];
        if (directory != null) {
          final boundary = tester
              .renderObject<RenderRepaintBoundary>(find.byKey(captureKey));
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 1);
            try {
              final bytes =
                  await image.toByteData(format: ui.ImageByteFormat.png);
              final path = File('$directory/privacy-${size.width.toInt()}x'
                  '${size.height.toInt()}-scale-$scale.png');
              await path.parent.create(recursive: true);
              await path.writeAsBytes(bytes!.buffer.asUint8List());
            } finally {
              image.dispose();
            }
          });
        }
        await tester.ensureVisible(find.text('App-Aktualisierungen'));
        await tester.pump();
        expect(find.text('App-Aktualisierungen').hitTestable(), findsOneWidget);
        expect(find.text('Daten ansehen und zurücksetzen'), findsOneWidget);
        expect(find.textContaining('selbst löschen'), findsOneWidget);
        expect(find.textContaining('nicht automatisch an den Entwickler'),
            findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    });
  }
}
