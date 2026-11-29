import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/features/learning/lab/learning_lab_hub.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_guide_screen.dart';

import '../helpers/lumo_capture.dart';

Future<void> _settleWorkshop(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 25));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadLumoCaptureFonts);

  for (final config in <(String, Size)>[
    ('phone', const Size(412, 915)),
    ('fold-open', const Size(840, 900)),
  ]) {
    testWidgets('real expanded workshop and guide render on ${config.$1}',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(config.$2);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final voiceEnabled = LumoVoice.instance.isEnabled;
      LumoVoice.instance.isEnabled = false;
      addTearDown(() => LumoVoice.instance.isEnabled = voiceEnabled);
      late LumoAppState app;
      await tester.runAsync(() async {
        app = LumoAppState();
        await app.school.setActiveStudent('workshop-visual-child');
        await app.hydrateFromWallet();
        await app.loadLearningProfile();
        app.update(app.state.copyWith(grade: 1));
        app.updateSettings(const AppSettings(
          voiceEnabled: false,
          autoReadEnabled: false,
          soundEnabled: false,
          reduceAnimations: true,
          calmMode: true,
        ));
      });
      addTearDown(app.dispose);
      const boundary = ValueKey('workshop-real-capture');
      await tester.pumpWidget(MaterialApp(
        theme: LumoAppTheme.light(),
        builder: (context, child) => RepaintBoundary(
          key: boundary,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.noScaling, disableAnimations: true),
            child: child!,
          ),
        ),
        home: LearningLabHub(appState: app),
      ));
      await _settleWorkshop(tester);
      expect(
          find.byKey(const ValueKey('workshop-result-count')), findsOneWidget);
      expect(tester.takeException(), isNull);
      final directory = Platform.environment['LUMO_WORKSHOP_CAPTURES'];
      if (directory != null) {
        await captureLumoBoundary(
            tester, boundary, '$directory/workshop-${config.$1}.png');
      }

      final search = find.byKey(const ValueKey('workshop-search'));
      await tester.ensureVisible(search);
      await tester.enterText(search, 'Plus heißt');
      await tester.pump();
      final entry = find.byKey(const ValueKey('workshop-entry-guide-g1-plus'));
      if (entry.evaluate().isEmpty) {
        await tester.scrollUntilVisible(entry, 240,
            scrollable: find.byType(Scrollable).first);
      }
      await tester.ensureVisible(entry);
      await tester.pump();
      expect(tester.getSize(entry).height, greaterThanOrEqualTo(48));
      if (directory != null) {
        await captureLumoBoundary(
            tester, boundary, '$directory/workshop-${config.$1}-search.png');
      }
      await tester.tap(entry);
      await _settleWorkshop(tester);
      expect(find.byType(LearningWorkshopGuideScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (directory != null) {
        await captureLumoBoundary(
            tester, boundary, '$directory/workshop-${config.$1}-guide.png');
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }
}
