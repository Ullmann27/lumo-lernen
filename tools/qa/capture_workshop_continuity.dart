import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers/learning_workshop_model_harness.dart';
import '../../test/helpers/lumo_capture.dart';

Future<void> capture(WidgetTester tester, String name) async {
  final directory = Platform.environment['LUMO_WORKSHOP_CAPTURE_DIR'];
  if (directory == null || !directory.startsWith('/')) {
    throw StateError('LUMO_WORKSHOP_CAPTURE_DIR must name a fresh absolute directory.');
  }
  final path = File('$directory/$name.png');
  if (path.existsSync()) throw StateError('Refusing to replace ${path.path}');
  await workshopFrames(tester);
  await tester.runAsync(() async {
    for (final image in tester.widgetList<Image>(find.byType(Image))) {
      await precacheImage(image.image, tester.element(find.byWidget(image)));
    }
  });
  await workshopFrames(tester);
  expect(tester.takeException(), isNull);
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(workshopModelCaptureKey),
  );
  await tester.runAsync(() async {
    await path.parent.create(recursive: true);
    final image = await boundary.toImage(pixelRatio: 1.5);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Flutter did not produce PNG bytes.');
      await path.writeAsBytes(data.buffer.asUint8List(), flush: true);
      await File('$directory/$name.json').writeAsString(
        '${const JsonEncoder.withIndent('  ').convert({
          'schema': 'lumo.workshop-widget-capture/v1',
          'file': '$name.png',
          'width': image.width,
          'height': image.height,
          'pixel_ratio': 1.5,
          'renderer': 'original local Flutter test engine',
          'android_device_capture': false,
          'visual_acceptance': 'requires separate image review',
        })}\n',
        flush: true,
      );
    } finally {
      image.dispose();
    }
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadLumoCaptureFonts();
    await loadLumoCaptureEmojiFont();
  });

  testWidgets('capture the original interactive place-value model in its guide',
      (tester) async {
    await mountWorkshopGuide(tester, 'guide-g2-place',
        size: const Size(840, 1000));
    await workshopTap(tester, 'lumo-tens-block-0');
    await workshopShow(tester, 'workshop-model-place-value-thirty-four');
    await capture(tester, 'place-value-interaction');
    expect(tester.takeException(), isNull);
  });

  testWidgets('capture the new alternative explanation with large phone text',
      (tester) async {
    await mountWorkshopGuide(tester, 'guide-g4-continuity-zeit-dauer',
        size: const Size(320, 740), scale: 2);
    await workshopTap(tester, 'workshop-alternative-path');
    await workshopShow(tester, 'workshop-alternative-path');
    await capture(tester, 'time-alternative-large-text');
    expect(tester.takeException(), isNull);
  });
}
