import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/features/learning/learning_content.dart';
import 'package:lumo_lernen/features/learning/renderers/lumo_premium_visuals.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Das Rechteck-Bild bei Umfang und Flächeninhalt: Die linke Maßzahl ragte
/// aus der Karte, und jedes Rechteck war gleich breit gezeichnet.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> open(WidgetTester tester, int grade, String unit,
      Size size) async {
    SharedPreferences.setMockInitialValues({});
    LumoVoice.instance.isEnabled = false;
    addTearDown(() => LumoVoice.instance.isEnabled = true);
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final app = LumoAppState();
    addTearDown(app.dispose);
    await tester.runAsync(() async {
      await app.school.setActiveStudent('rectangle-visual');
      await app.loadLearningProfile();
    });
    app.updateSettings(const AppSettings(
        voiceEnabled: false,
        autoReadEnabled: false,
        soundEnabled: false,
        reduceAnimations: true));
    app.update(
        app.state.copyWith(grade: grade, subject: 'Mathematik', unit: unit));
    await tester.pumpWidget(MaterialApp(
        theme: LumoAppTheme.light(),
        home: Scaffold(body: LearningContent(appState: app))));
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
  }

  for (final (grade, unit) in const [(3, 'Umfang'), (4, 'Flächeninhalt')]) {
    for (final size in const [Size(412, 915), Size(320, 640)]) {
      testWidgets(
          '$unit bei ${size.width.toInt()} dp: Maße bleiben im Bild, '
          'die Form hat ihre echte Proportion', (tester) async {
        await open(tester, grade, unit, size);
        final visual = find.byType(RectangleMeasureVisual);
        expect(visual, findsOneWidget);
        final task = tester.widget<RectangleMeasureVisual>(visual).task;
        final numbers = RegExp(r'\d+')
            .allMatches(task.prompt)
            .map((m) => int.parse(m[0]!))
            .toList();
        final length = numbers.first;
        final width = numbers.length > 1 ? numbers[1] : length;
        final paint = find.descendant(
            of: visual, matching: find.byType(CustomPaint));
        final canvas = tester.getSize(paint);
        RRect? shape;
        final labels = <Offset>[];
        expect(
            paint,
            paints
              ..everything((method, arguments) {
                if (method == #drawRRect && shape == null) {
                  shape = arguments[0] as RRect;
                }
                if (method == #drawParagraph) {
                  labels.add(arguments[1] as Offset);
                }
                return true;
              }));
        expect(shape, isNotNull);
        expect(labels, hasLength(2), reason: 'Länge oben, Breite links');
        for (final at in labels) {
          expect(at.dx, greaterThanOrEqualTo(0));
          expect(at.dy, greaterThanOrEqualTo(0));
        }
        expect(shape!.left, greaterThan(0));
        expect(shape!.right, lessThanOrEqualTo(canvas.width));
        expect(shape!.bottom, lessThanOrEqualTo(canvas.height));
        // Ein Kästchen ist so breit wie hoch, solange die Form nicht zu
        // schmal für ihre Beschriftung wäre.
        final cellW = shape!.width / length, cellH = shape!.height / width;
        if (cellW * (length < width ? length : width) >= 26) {
          expect(cellW, closeTo(cellH, .01), reason: task.prompt);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
      });
    }
  }
}
