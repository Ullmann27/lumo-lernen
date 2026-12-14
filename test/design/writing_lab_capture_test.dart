import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/features/writing/lumo_writing_coach_screen.dart';
import 'package:lumo_lernen/features/writing/lumo_writing_lab_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/lumo_capture.dart';

final out = Platform.environment['LUMO_CAPTURE_DIR'];
const boundary = ValueKey('writing-lab-capture');

void main() {
  setUpAll(loadLumoCaptureFonts);
  for (final (name, size, coach) in [
    ('Schreiblabor-Handy', const Size(412, 915), false),
    ('Schreiblabor-Fold-aussen', const Size(344, 882), false),
    ('Schreiblabor-Fold-innen', const Size(690, 829), false),
    ('Schreibcoach-Vorzeichnen', const Size(412, 915), true),
  ]) {
    testWidgets('Echte App-Ansicht: $name', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final state = LumoAppState();
      state.updateSettings(state.state.settings.copyWith(voiceEnabled: false));
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      // Boundary above the navigator so captures include opened exercises.
      await tester.pumpWidget(RepaintBoundary(
        key: boundary,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: LumoAppTheme.light(),
          home: coach
              ? LumoWritingCoachScreen(
                  appState: state, customWords: const ['O'])
              : LumoWritingLabScreen(appState: state),
        ),
      ));
      await tester.pumpAndSettle();
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.pump();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      if (coach) {
        final paper = find.byKey(const ValueKey('lumo-letter-ink-surface'));
        final center = tester.getCenter(paper);
        final pen = await tester.startGesture(center + const Offset(59, 0));
        for (var i = 1; i <= 42; i++) {
          final t = 2 * math.pi * .89 * i / 42;
          await pen.moveTo(center + Offset(59 * math.cos(t), 69 * math.sin(t)));
        }
        await pen.up();
        await tester.pump();
        await tap(find.text('Fertig'));
        expect(find.text('Lumo zeichnet vor'), findsOneWidget);
      }
      await captureLumoBoundary(tester, boundary, '$out/$name.png');
      if (coach) {
        final paper = tester
            .getRect(find.byKey(const ValueKey('lumo-letter-ink-surface')));
        final render =
            tester.renderObject<RenderRepaintBoundary>(find.byKey(boundary));
        final count = await tester.runAsync(() async {
          final image = await render.toImage();
          final pixels =
              (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
          var tealPixels = 0;
          for (var y = paper.top.ceil() + 10;
              y < paper.bottom.floor() - 10;
              y++) {
            for (var x = paper.left.ceil() + 10;
                x < paper.right.floor() - 10;
                x++) {
              final offset = (y * image.width + x) * 4;
              if (pixels.getUint8(offset) == 0x12 &&
                  pixels.getUint8(offset + 1) == 0x7B &&
                  pixels.getUint8(offset + 2) == 0x9B) tealPixels++;
            }
          }
          image.dispose();
          return tealPixels;
        });
        expect(count, greaterThan(450),
            reason:
                'Nicht nur einen Punkt anzeigen: Lumo muss das O wirklich vorzeichnen.');
      }
      if (name == 'Schreiblabor-Handy') {
        await tap(find.text('Beistriche setzen'));
        await tap(find.text('Üben'));
        await tap(find.bySemanticsLabel('Beistrich nach Äpfel'));
        await captureLumoBoundary(
            tester, boundary, '$out/Schreiblabor-Beistriche.png');
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
    }, skip: out == null);
  }
}
