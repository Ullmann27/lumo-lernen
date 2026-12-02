import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';
import 'package:lumo_lernen/features/learning/adapters/legacy_lumo_task_adapter.dart';
import 'package:lumo_lernen/features/learning/renderers/adaptive_task_renderer.dart';

import 'interactive_task_workspace_test.dart' show showWorkspace, tap;

const _movie = 'assets/videos/lumo-kaltes-glas.webp';
const _still = 'assets/videos/lumo-kaltes-glas-still.webp';

void main() {
  for (final (quiet, asset) in [(true, _still), (false, _movie)]) {
    testWidgets(
        'the cold-glass example plays only on request, reduceMotion=$quiet',
        (tester) async {
      final sample = ExerciseFactory(seed: 55).nextExact(
          grade: 3, subject: 'Sachunterricht', unit: 'Wasserkreislauf');
      final task = const LegacyLumoTaskAdapter()
          .toTaskInstance(task: sample, childId: 'way-fixture', difficulty: 3);
      final answers = <AdaptiveTaskAnswer>[];
      await showWorkspace(
          tester,
          AdaptiveTaskRenderer(
              task: task, reduceMotion: quiet, onAnswered: answers.add),
          quiet: quiet,
          size: const Size(344, 882));
      final findClip = find.byKey(const ValueKey('water-condensation-asset'));
      expect(findClip, findsNothing);
      expect(find.byKey(const ValueKey('water-condensation-toggle')),
          findsNothing);
      await tap(tester, 'water-step-1');
      expect(findClip, findsNothing);
      await tap(tester, 'water-condensation-toggle');
      final picture = tester.widget<Image>(findClip);
      expect((picture.image as AssetImage).assetName, asset);
      expect(answers, isEmpty);
      await tap(tester, 'water-step-2');
      expect(findClip, findsNothing);
    });
  }

  testWidgets('the bundled visual decodes as a real moving clip plus a still',
      (tester) async {
    await tester.runAsync(() async {
      for (final (asset, motion) in [(_movie, true), (_still, false)]) {
        final bytes = await rootBundle.load(asset);
        final codec = await ui.instantiateImageCodec(
            bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
        try {
          expect(codec.frameCount > 1, motion);
          final frame = await codec.getNextFrame();
          expect(frame.image.width, greaterThan(300));
          frame.image.dispose();
        } finally {
          codec.dispose();
        }
      }
    });
  });
}
