import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';

import '../helpers/learning_workshop_model_harness.dart';
import '../helpers/lumo_capture.dart';

/// Real Flutter rasterization of the shipped guide and original Baby assets.
/// This is a desktop widget render, not an Android device or audio recording.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final directory = Platform.environment['LUMO_TEAM_B_CAPTURE_DIR'];
  setUpAll(loadLumoCaptureFonts);

  for (final (label, size) in [
    ('phone', const Size(412, 915)),
    ('fold-open', const Size(840, 720)),
  ]) {
    testWidgets('original Workshop tutor renders on $label', (tester) async {
      final app = await mountWorkshopGuide(tester, 'guide-g1-plus', size: size);
      app.updateSettings(app.state.settings.copyWith(voiceEnabled: true));
      LumoVoice.instance.isEnabled = true;
      await workshopFrames(tester);
      expect(find.byKey(const ValueKey('workshop-tutor-original-baby')),
          findsOneWidget);
      for (final key in ['workshop-tutor-read', 'workshop-tutor-slower']) {
        final control = find.byKey(ValueKey(key));
        expect(control.hitTestable(), findsOneWidget);
        final bounds = tester.getSize(control);
        expect(bounds.width, greaterThanOrEqualTo(48));
        expect(bounds.height, greaterThanOrEqualTo(48));
      }
      if (directory != null) {
        await captureLumoBoundary(
            tester, workshopModelCaptureKey, '$directory/tutor-$label.png',
            pixelRatio: 1.5);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
