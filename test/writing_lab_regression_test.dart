import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/features/deutsch/lumo_deutsch_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
      'Deutsch öffnet das Schreiblabor und ein Fehler bleibt korrigierbar',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = LumoAppState();
    app.updateSettings(app.state.settings.copyWith(voiceEnabled: false));
    await tester.binding.setSurfaceSize(const Size(412, 892));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester
        .pumpWidget(MaterialApp(home: LumoDeutschScreen(appState: app)));
    await tester.pump(const Duration(milliseconds: 450));
    Future<void> tap(Finder target) async {
      expect(target, findsOneWidget);
      await tester.ensureVisible(target);
      await tester.pump();
      await tester.tap(target);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
    }

    await tap(find.text('Schreiblabor'));
    expect(find.text('Buchstaben schreiben'), findsOneWidget);
    expect(find.text('Wortdiktat'), findsOneWidget);
    await tap(find.text('Groß oder klein?'));
    await tap(find.text('Üben'));
    await tap(find.text('hund'));
    await tap(find.text('Prüfen'));
    expect(find.textContaining('Begleiter „der“'), findsOneWidget);
    expect(find.text('Weiter'), findsNothing);
    await tap(find.text('Hund'));
    await tap(find.text('Prüfen'));
    expect(find.text('Weiter'), findsOneWidget);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tap(find.text('Beistriche setzen'));
    await tap(find.text('Test'));
    expect(find.text('Denkhilfe'), findsNothing);
    await tap(find.bySemanticsLabel('Beistrich nach Äpfel'));
    await tap(find.bySemanticsLabel('Beistrich nach Birnen'));
    await tap(find.text('Prüfen'));
    expect(find.textContaining('vor „und“'), findsOneWidget);
    expect(find.text('Weiter'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });
}
