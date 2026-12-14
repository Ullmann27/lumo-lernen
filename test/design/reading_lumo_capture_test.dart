import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_speech_listener.dart';
import 'package:lumo_lernen/features/reading/reading_content.dart';
import 'package:lumo_lernen/widgets/fox/lumo_character.dart';
import 'package:lumo_lernen/widgets/fox/lumo_companion_requests.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/lumo_capture.dart';

class _LocalSpeech extends LumoSpeechListener {
  bool active = false;
  ValueChanged<String>? preview;
  @override
  bool get listening => active;
  @override
  Future<void> startListening({
    ValueChanged<String>? onResult,
    ValueChanged<String>? onFinalResult,
    VoidCallback? onNoMatch,
  }) async {
    active = true;
    preview = onResult;
    notifyListeners();
  }

  @override
  Future<void> cancel() async {
    active = false;
    notifyListeners();
  }
}

class _LocalReadingApp extends LumoAppState {
  @override
  Future<void> ensureSettingsLoaded() async {}
}

final out = Platform.environment['LUMO_CAPTURE_DIR'];

void main() {
  setUpAll(loadLumoCaptureFonts);
  for (final item in lumoCaptureSizes.entries) {
    testWidgets('Lesesalon: ${item.key}', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = _LocalReadingApp();
      state.state.settings = const AppSettings(
          microphoneEnabled: true,
          voiceEnabled: false,
          reduceAnimations: false);
      await tester.binding.setSurfaceSize(item.value);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const boundary = ValueKey('reading-new-frame');
      final speech = _LocalSpeech();
      await tester.pumpWidget(RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: LumoAppTheme.light(),
          home: Scaffold(
              body: ReadingContent(
                  appState: state,
                  onBack: () {},
                  speechListener: speech)),
        ),
      ));
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 45));
      }
      final mic = find.byKey(const ValueKey('reading-microphone'));
      await tester.ensureVisible(mic);
      await tester.tap(mic);
      await tester.pump(const Duration(milliseconds: 250));
      // Lumo liest mit: die erste Satzhälfte ist gehört, die Spur steht davor.
      final sentence =
          LumoCompanionRequests.instance.taskContext.value!.prompt.split(' ');
      speech.preview!(sentence.take(sentence.length ~/ 2).join(' '));
      await tester.pump(const Duration(milliseconds: 160));
      final partner = find.byKey(const ValueKey('reading-lumo-listening'));
      final fox =
          find.descendant(of: partner, matching: find.byType(LumoCharacter));
      expect(fox, findsOneWidget);
      final matrices =
          find.descendant(of: fox, matching: find.byType(Transform));
      final before = tester
          .widgetList<Transform>(matrices)
          .map((w) => w.transform.toString())
          .toList();
      await tester.pump(const Duration(milliseconds: 640));
      final after = tester
          .widgetList<Transform>(matrices)
          .map((w) => w.transform.toString())
          .toList();
      expect(after, isNot(equals(before)));
      await captureLumoBoundary(
          tester, boundary, '$out/Lesemodus-${item.key}.png');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
    }, skip: out == null);
  }
}
