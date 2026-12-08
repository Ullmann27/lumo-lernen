import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/features/home/home_content.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('LUMO Startseite: offener und geschlossener Fold',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = LumoAppState();
    addTearDown(app.dispose);
    final frame = GlobalKey();
    final selected = <LumoSection>[];
    const capture = String.fromEnvironment('LUMO_CAPTURE');
    if (capture.isNotEmpty) {
      final nunito = FontLoader('Nunito')
        ..addFont(rootBundle.load('assets/fonts/Nunito-Regular.ttf'));
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await tester.runAsync(() async {
        await nunito.load();
        await icons.load();
      });
    }
    for (final (width, scale) in [(412.0, 1.0), (320.0, 2.0), (720.0, 1.0)]) {
      await tester.binding.setSurfaceSize(Size(width, 915));
      await tester.pumpWidget(RepaintBoundary(
        key: frame,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          themeMode: ThemeMode.dark,
          theme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF091728),
            fontFamily: capture.isEmpty ? null : "Nunito",
          ),
          home: MediaQuery(
            data: MediaQueryData(
                size: Size(width, 915),
                textScaler: TextScaler.linear(scale),
                disableAnimations: true),
            child: Scaffold(
                body: HomeContent(
                    appState: app,
                    onSection: selected.add,
                    drawBackground: true)),
          ),
        ),
      ));
      await tester.pump(const Duration(seconds: 2));
      tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 350));
      });
      await tester.pump(const Duration(seconds: 1));
      if (capture.isNotEmpty && width == 412) {
        final boundary =
            frame.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final data =
              (await image.toByteData(format: ui.ImageByteFormat.png))!;
          File(capture).writeAsBytesSync(data.buffer.asUint8List());
          image.dispose();
        });
      }
      for (final key in ['home-tutor-start', 'home-start-learning']) {
        expect(find.byKey(ValueKey(key)), findsOneWidget);
      }
      final mission = find.byKey(const ValueKey('home-today-practice'));
      if (width / scale < 235) {
        if (mission.evaluate().isEmpty) {
          await tester.scrollUntilVisible(mission, 120,
              scrollable: find.byType(Scrollable).first);
        }
        await tester.ensureVisible(mission);
        await tester.pump();
      }
      expect(mission.hitTestable(), findsOneWidget);
      expect(tester.getSize(mission).height, greaterThanOrEqualTo(48));
      if (width == 412) expect(find.text('Kurze Mathe-Runde'), findsOneWidget);
      await tester.tap(mission);
      await tester.pump();
      expect(selected.last, LumoSection.exercises);
      expect(app.state.subject, 'Mathematik');
      expect(app.state.sessionKind, LumoSessionKind.quickPractice);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.binding.setSurfaceSize(null);
  });
  testWidgets('Empfehlung startet die passende Übung des Profils',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = (await tester.runAsync(() async {
      final saved = LumoAppState();
      for (var i = 0; i < 4; i++) {
        await saved.recordLearningAnswer(
          subject: 'Deutsch',
          unit: 'Silben',
          correct: false,
        );
      }
      saved.dispose();
      final restored = LumoAppState();
      restored.update(restored.state.copyWith(grade: 4));
      await restored.loadLearningProfile();
      return restored;
    }))!;
    addTearDown(app.dispose);
    final routes = <LumoSection>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: HomeContent(appState: app, onSection: routes.add)),
    ));
    await tester.pump(const Duration(seconds: 2));
    final mission = find.byKey(const ValueKey('home-today-practice'));
    expect(find.descendant(of: mission, matching: find.text('Silben')),
        findsOneWidget);
    await tester.tap(mission);
    await tester.pump();
    expect(routes, [LumoSection.exercises]);
    expect(app.state.subject, 'Deutsch');
    expect(app.state.unit, 'Silben');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
