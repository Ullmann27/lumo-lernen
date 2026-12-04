// Unretouched renders of the production start screen during its first
// seconds, with motion on. The profile is a test fixture. With
// LUMO_START_CAPTURES set, the frames are written as PNG.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_shell.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/reward_wallet_repository.dart';
import 'package:lumo_lernen/core/user_profile.dart';
import 'package:lumo_lernen/features/home/widgets/lumo_home_life.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/lumo_capture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadLumoCaptureFonts);
  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'lumo_app_settings_v1': jsonEncode(const AppSettings(
        soundEnabled: false,
        voiceEnabled: false,
        autoReadEnabled: false,
      ).toJson()),
    });
    LumoVoice.instance.isEnabled = false;
    await RewardWalletRepository.instance.reset();
  });

  testWidgets('start screen greets and keeps moving', (tester) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const boundary = ValueKey('start-capture');
    final date = DateTime(2026, 10, 20);
    Widget app() => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: LumoAppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(padding: const EdgeInsets.only(top: 24, bottom: 16)),
            child: child!,
          ),
          home: RepaintBoundary(
            key: boundary,
            child: AppShell(
              profile: UserProfile(
                id: 'start-visual-fixture',
                name: 'Mia',
                age: 8,
                grade: 2,
                createdAt: date,
                lastActiveAt: date,
              ),
            ),
          ),
        );
    final out = Platform.environment['LUMO_START_CAPTURES'];
    Future<void> frames(int ms) async {
      for (var t = 0; t < ms; t += 16) {
        await tester.pump(const Duration(milliseconds: 16));
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      }
    }

    Future<void> shot(String name) async {
      if (out != null) {
        await captureLumoBoundaryNow(tester, boundary, '$out/$name.png');
      }
    }

    // A first pass decodes the artwork; the measured start follows it.
    await tester.pumpWidget(app());
    await frames(600);
    await tester.runAsync(() async {
      await Future.wait(tester.widgetList<Image>(find.byType(Image)).map(
          (image) =>
              precacheImage(image.image, tester.element(find.byWidget(image)))
                  .catchError((_) {})));
    });
    await tester.pumpWidget(const SizedBox());
    await frames(100);
    LumoStartGreeting.resetForTest();

    await tester.pumpWidget(app());
    await frames(48);
    expect(find.text('Hallo, Mia!'), findsOneWidget);
    await shot('0-start');
    await frames(352);
    await shot('1-nach-400ms');
    await frames(800);
    await shot('2-nach-1200ms');
    await frames(1800);
    await shot('3-nach-3000ms');
    expect(find.text('Hallo, Mia!'), findsOneWidget);
    expect(find.text('Bereit für ein neues Abenteuer?'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await frames(200);
  });
}
