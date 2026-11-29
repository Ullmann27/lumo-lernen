import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/features/agent/lumo_agent_content.dart';

import '../helpers/lumo_capture.dart';

/// Real Flutter rasterization. These images are not Android-device captures.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadLumoCaptureFonts();
    if (Platform.environment['LUMO_REFRESH_CAPTURES'] != null) {
      await loadLumoCaptureEmojiFont();
    }
  });
  for (final target in <String, Size>{
    'phone': const Size(412, 915),
    'fold': const Size(967, 805),
  }.entries) {
    testWidgets('capture actual Lumo conversation ${target.key}',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(target.value);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final app = LumoAppState();
      app.updateSettings(const AppSettings(
        microphoneEnabled: false,
        voiceEnabled: false,
        autoReadEnabled: false,
        reduceAnimations: true,
      ));
      const boundary = ValueKey('refresh-baby-capture');
      final directory = Platform.environment['LUMO_REFRESH_CAPTURES'];
      var theme = LumoAppTheme.light();
      if (directory != null) {
        // Flutter's Linux test font manager needs an explicit fallback; Android
        // provides its platform emoji font without this capture-only override.
        theme = theme.copyWith(
          textTheme: theme.textTheme.apply(
            fontFamilyFallback: const ['Noto Color Emoji'],
          ),
        );
      }
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: RepaintBoundary(key: boundary, child: child!),
        ),
        home: Scaffold(
          backgroundColor: const Color(0xFF071B3B),
          body: LumoAgentContent(appState: app, onSection: (_) {}),
        ),
      ));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(const ValueKey('lumo-agent-hologlass-hero')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('lumo-agent-question-field')),
          findsOneWidget);
      expect(tester.takeException(), isNull);
      if (directory != null) {
        await captureLumoBoundary(
            tester, boundary, '$directory/baby-${target.key}.png');
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      app.dispose();
    });
  }
}
