import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/features/settings/settings_content.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Die Notenkarte muss im echten Elternbereich stehen – nicht nur für sich
/// allein funktionieren.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Elternbereich enthält Schultest-Noten und Denktest-Profil',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = LumoAppState();
    addTearDown(app.dispose);
    app.updateSettings(const AppSettings(
        voiceEnabled: false,
        autoReadEnabled: false,
        reduceAnimations: true,
        calmMode: true));
    LumoVoice.instance.isEnabled = false;
    await tester.binding.setSurfaceSize(const Size(430, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SettingsContent(appState: app)),
    ));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();

    final card = find.byKey(const ValueKey('parent-school-tests-card'),
        skipOffstage: false);
    await tester.scrollUntilVisible(card, 600,
        scrollable: find.byType(Scrollable).first);
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(card, findsOneWidget);
    expect(find.text('Schultests und Noten'), findsOneWidget);
    expect(find.byKey(const ValueKey('parent-school-tests-notice')),
        findsOneWidget);
    expect(find.byKey(const ValueKey('parent-school-tests-empty')),
        findsOneWidget);
    expect(tester.takeException(), isNull);

    // Direkt darunter: das Denktest-Profil mit dem Hinweis zum IQ-Wert.
    final thinking = find.byKey(const ValueKey('parent-thinking-card'),
        skipOffstage: false);
    await tester.scrollUntilVisible(thinking, 400,
        scrollable: find.byType(Scrollable).first);
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.text('Denktest-Profil'), findsOneWidget);
    expect(find.textContaining('Kein normierter IQ-Wert'), findsOneWidget);
    expect(find.text('Noch kein Holo-Denktest gemacht.'), findsOneWidget);
    expect(find.text('Noch kein Knobel-Test gemacht.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
