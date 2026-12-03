import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/reward_wallet_repository.dart';
import 'package:lumo_lernen/features/learning_modules/minus_bis_10/minus_bis_10_screen.dart';
import 'package:lumo_lernen/widgets/design/lumo_answer_crystal.dart';
import 'package:lumo_lernen/widgets/design/lumo_lesson_success.dart'; // NEU
import 'package:lumo_lernen/widgets/design/lumo_motion.dart';
import 'package:lumo_lernen/widgets/design/lumo_task_motion.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/lumo_capture.dart';
import '../helpers/native_storage_fixture.dart';

// The real Minus lesson answers one task correctly. With
// LUMO_SUCCESS_CAPTURES set, the frames of the success moment are written
// as PNG; the answer comes from the displayed task, not from a fixture.

Future<void> _frames(WidgetTester tester, int count) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
}

double _stars(WidgetTester tester) => ((tester // NEU
            .widget<CustomPaint>(find // NEU
                .descendant(
                    // NEU
                    of: find.byType(LumoSuccessStars), // NEU
                    matching: find.byType(CustomPaint)) // NEU
                .first) // NEU
            .foregroundPainter as dynamic) // NEU
        .progress as Animation<double>) // NEU
    .value; // NEU

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadLumoCaptureFonts);
  setUp(() => LumoMotion.appReduced = false);
  tearDown(() => LumoMotion.appReduced = false);

  for (final quiet in [false, true]) {
    testWidgets(
        'Minus bis 10: Erfolgsmoment nach richtiger Antwort'
        '${quiet ? ' (Bewegung reduziert)' : ''}', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final previousVoice = LumoVoice.instance.isEnabled;
      LumoVoice.instance.isEnabled = false;
      addTearDown(() => LumoVoice.instance.isEnabled = previousVoice);
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final app = await nativeStorageFixture(tester,
          () => LumoAppState(walletRepository: RewardWalletRepository()));
      await tester.runAsync(() async {
        await app.hydrateFromWallet();
        await app.loadLearningProfile();
      });
      app.state.settings = app.state.settings
          .copyWith(voiceEnabled: false, autoReadEnabled: false);

      const boundary = ValueKey('success-capture');
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: LumoAppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: quiet),
          child: child!,
        ),
        home: RepaintBoundary(
            key: boundary,
            child: MinusBis10Screen(appState: app, taskRandom: math.Random(4))),
      ));
      await _frames(tester, 90);

      final out = Platform.environment['LUMO_SUCCESS_CAPTURES'];
      final tag = quiet ? 'ruhig' : 'bewegt';
      Future<void> shot(String name) async {
        if (out == null) return;
        // Write the frame as it is now; do not let the capture helper
        // advance the animation.
        await captureLumoBoundaryNow(tester, boundary, '$out/$tag-$name.png');
      }

      final task =
          tester.widget<LumoEquationReveal>(find.byType(LumoEquationReveal));
      final match = RegExp(r'^(\d+) − (\d+) = \?$').firstMatch(task.text)!;
      final correct = int.parse(match[1]!) - int.parse(match[2]!);
      expect(find.text('0 richtig'), findsOneWidget);
      expect(_stars(tester), 1); // NEU
      await shot('0-vor-antwort');

      final target = find.descendant(
          of: find.byType(LumoAnswerCrystal), matching: find.text('$correct'));
      await tester.ensureVisible(target.first);
      await tester.pump();
      await tester.tap(target.first);
      await _frames(tester, 22);
      expect(find.text('1 richtig'), findsOneWidget);
      if (quiet) {
        expect(_stars(tester), 1); // NEU
      } else {
        expect(_stars(tester), inExclusiveRange(0, 1)); // NEU
      }
      await shot('1-nach-350ms');
      await _frames(tester, 22);
      await shot('2-nach-700ms');

      // The lesson moves on by itself; the rail then fills and glints.
      await _frames(tester, 44);
      await shot('3-nach-1400ms');
      await _frames(tester, 200);
      expect(_stars(tester), 1); // NEU
      await tester.pumpWidget(const SizedBox());
      await _frames(tester, 10);
      app.dispose();
      expect(tester.takeException(), isNull);
    });
  }
}
