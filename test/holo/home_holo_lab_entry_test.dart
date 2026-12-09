import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/features/holo_lab/lumo_holo_lab_screen.dart';
import 'package:lumo_lernen/features/home/home_content.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Holo-Labor ist vom Hauptmenü aus erreichbar', (t) async {
    await t.binding.setSurfaceSize(const Size(412, 980));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final app = LumoAppState();
    addTearDown(app.dispose);
    app.updateSettings(app.state.settings.copyWith(
      voiceEnabled: false,
      autoReadEnabled: false,
      reduceAnimations: true,
    ));
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: HomeContent(
      appState: app,
      onSection: (_) {},
      drawBackground: false,
    ))));
    await t.pump(const Duration(milliseconds: 400));
    // Ohne Empfehlung nennt die Startkarte das Fach, das sie startet.
    expect(find.textContaining('null'), findsNothing);

    final tile = find.byKey(const ValueKey('home-holo-lab'));
    await t.scrollUntilVisible(tile, 160,
        scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(tile);
    await t.pump();
    expect(tile.hitTestable(), findsOneWidget);
    expect(t.getSize(tile).height, greaterThanOrEqualTo(48));
    await t.tap(tile);
    await t.pump(const Duration(milliseconds: 450));
    await t.pump();
    expect(find.byType(LumoHoloLabScreen), findsOneWidget);
    expect(find.text('Dreh den Würfel und tippe jede Ecke einmal an.'),
        findsOneWidget);
    expect(find.text('Freies Entdecken – ohne Sterne und ohne Wertung.'),
        findsOneWidget);
  });
}
