import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/features/writing/lumo_writing_coach_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Schreibcoach wartet auf Fertig und eigenes Weiter',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = LumoAppState();
    app.updateSettings(app.state.settings.copyWith(voiceEnabled: false));
    await tester.binding.setSurfaceSize(const Size(412, 892));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: LumoWritingCoachScreen(appState: app, customWords: const ['O']),
    ));
    await tester.pumpAndSettle();
    final surface = find.byKey(const ValueKey('lumo-letter-ink-surface'));

    Future<void> draw(double ratio) async {
      final center = tester.getCenter(surface);
      final pen = await tester.startGesture(center + const Offset(59, 0));
      for (var i = 1; i <= 48; i++) {
        final t = 2 * math.pi * ratio * i / 48;
        await pen.moveTo(center + Offset(59 * math.cos(t), 68 * math.sin(t)));
      }
      await pen.up();
      await tester.pump();
    }

    Future<void> tapText(String label) async {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.pump();
      await tester.tap(target);
      await tester.pump();
    }

    await draw(.92);
    expect(find.text('Weiter'), findsNothing);
    await tapText('Fertig');
    expect(find.text('Weiter'), findsNothing, reason: 'Das O ist noch offen.');
    await tapText('Selbst schreiben');
    await draw(.99);
    await tapText('Fertig');
    expect(find.text('Weiter'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Aufgabe 1 / 8'), findsOneWidget);
    await tapText('Weiter');
    await tester.pumpAndSettle();
    expect(find.text('Aufgabe 2 / 8'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });
  testWidgets('Lumo zeigt den Weg, Kind kann danach selbst und mit Hilfe üben',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = LumoAppState();
    app.updateSettings(app.state.settings.copyWith(voiceEnabled: false));
    await tester.binding.setSurfaceSize(const Size(412, 892));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: LumoWritingCoachScreen(appState: app, customWords: const ['O']),
    ));
    await tester.pumpAndSettle();
    final surface = find.byKey(const ValueKey('lumo-letter-ink-surface'));

    Future<void> tapText(String label) async {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.pump();
      await tester.tap(target);
      await tester.pump();
    }

    Future<void> arc(double ratio) async {
      final center = tester.getCenter(surface);
      final pen = await tester.startGesture(center + const Offset(59, 0));
      for (var i = 1; i <= 48; i++) {
        final t = 2 * math.pi * ratio * i / 48;
        await pen.moveTo(center + Offset(59 * math.cos(t), 68 * math.sin(t)));
      }
      await pen.up();
      await tester.pump();
    }

    await arc(.89);
    await tapText('Fertig');
    expect(
        find.text(
            'Der Kreis ist noch offen. Verbinde das Ende mit dem Anfang.'),
        findsOneWidget);
    expect(find.text('Lumo zeichnet vor'), findsOneWidget);
    expect(find.text('Weiter'), findsNothing);
    await tester.pumpAndSettle();
    await tapText('Mit Spur üben');
    expect(find.text('Folge der hellen Spur.'), findsOneWidget);
    await arc(.89);
    final center = tester.getCenter(surface);
    final stray = await tester.startGesture(center);
    await stray.moveBy(const Offset(35, 40));
    await stray.up();
    await tester.pump();
    await tapText('Strich zurück');
    await tapText('Fertig');
    expect(find.textContaining('Kreis ist noch offen'), findsOneWidget);
    expect(find.text('Weiter'), findsNothing);
    await tester.pumpAndSettle();
    await tapText('Zeichnung ergänzen');
    expect(find.text('Strich zurück'), findsOneWidget);
    expect(find.text('Fertig'), findsOneWidget);
    await tapText('Lumo zeigt');
    await tester.pumpAndSettle();
    await tapText('Mit Spur üben');
    await arc(.995);
    final stars = app.state.stars;
    await tapText('Fertig');
    expect(find.text('Jetzt ohne Spur!'), findsOneWidget);
    expect(find.text('Weiter'), findsNothing);
    expect(app.state.stars, stars);
    await tapText('Selbst schreiben');
    expect(find.text('Folge der hellen Spur.'), findsNothing);
    await arc(.995);
    await tapText('Fertig');
    expect(find.text('Weiter'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });
}
