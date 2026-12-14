import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/parent_lock.dart';
import 'package:lumo_lernen/features/help/lumo_help_screen.dart';
import 'package:lumo_lernen/features/home/home_content.dart';
import 'package:lumo_lernen/features/settings/settings_content.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 400));
  }
}

/// Scrollt die Hilfe, bis [target] auf dem Bildschirm steht.
Future<void> _reach(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(target, 120,
      scrollable: find.descendant(
          of: find.byKey(const ValueKey('lumo-help-scroll')),
          matching: find.byType(Scrollable)));
  await tester.pump();
}

void main() {
  test('Website-Adresse: nur https ergibt die Anleitungsseite', () {
    expect(LumoHelpScreen.guideFor(''), isNull);
    expect(LumoHelpScreen.guideFor('http://lumo.example'), isNull);
    expect(LumoHelpScreen.guideFor('lumo.example'), isNull);
    expect(LumoHelpScreen.guideFor(' https://lumo.example/ ').toString(),
        'https://lumo.example/#anleitung');
    // Ohne Bauwert bleibt der Knopf weg; kein fester Standard im Code.
    expect(LumoHelpScreen.website,
        const String.fromEnvironment('LUMO_WEBSITE_URL'));
    final script = File('scripts/build_unified_apk.sh').readAsStringSync();
    expect(script,
        contains('--dart-define=LUMO_WEBSITE_URL="\$lumo_website_url"'));
    expect(script, isNot(contains('onrender.com')));
    final bundle = File('scripts/build_play_bundle.sh').readAsStringSync();
    expect(bundle,
        contains('--dart-define=LUMO_WEBSITE_URL="\$lumo_website_url"'));
    expect(bundle, isNot(contains('onrender.com')));
  });

  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
      'Erste Schritte und Elternhinweise, auch klein und mit '
      'großer Schrift', (tester) async {
    for (final (size, scale) in const [
      (Size(412, 915), 1.0),
      (Size(320, 640), 1.5),
      (Size(840, 720), 1.0),
    ]) {
      await tester.binding.setSurfaceSize(size);
      // Jede Größe beginnt mit einer frischen, nicht gescrollten Seite.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
              data: MediaQueryData(
                  size: size, textScaler: TextScaler.linear(scale)),
              child: LumoHelpScreen(onParentArea: () {}))));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'Hilfe bei $size');
      for (final step in LumoHelpScreen.start) {
        await _reach(tester, find.text(step.$1));
        expect(find.text(step.$2), findsOneWidget);
      }
      for (final item in LumoHelpScreen.parents) {
        await _reach(tester, find.text(item.$2));
      }
      await _reach(tester, find.byKey(const ValueKey('help-parent-area')));
      expect(
          tester.getSize(find.byKey(const ValueKey('help-parent-area'))).height,
          greaterThanOrEqualTo(48));
      // Ohne veröffentlichte Website gibt es keinen Knopf, der ins Leere führt.
      expect(LumoHelpScreen.websiteGuide, isNull);
      expect(find.byKey(const ValueKey('help-website')), findsNothing);
      expect(tester.takeException(), isNull, reason: 'Hilfe bei $size');
    }
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('die Hilfe nennt nur Bereiche, die der Elternbereich hat',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final state = LumoAppState();
    addTearDown(state.dispose);
    await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: SettingsContent(appState: state))));
    await _settle(tester);
    final named = RegExp('„([^“]+)“');
    final cited = {
      for (final item in LumoHelpScreen.parents)
        for (final match in named.allMatches(item.$3)) match.group(1)!
    };
    expect(cited, hasLength(greaterThanOrEqualTo(6)));
    for (final title in cited) {
      expect(find.text(title, skipOffstage: false), findsWidgets,
          reason: '„$title“ steht in der Hilfe, fehlt aber im Elternbereich');
    }
    // Der Elternbereich führt selbst zur Hilfe.
    await tester.tap(find.byKey(const ValueKey('settings-help')));
    await _settle(tester);
    expect(find.byType(LumoHelpScreen), findsOneWidget);
    expect(find.text('Erste Schritte'), findsOneWidget);
    expect(find.byKey(const ValueKey('help-parent-area')), findsNothing,
        reason: 'aus dem Elternbereich heraus braucht es den Knopf nicht');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'Startseite: Hilfe steht vorn, ist ohne Wischen sichtbar und '
      'führt in den Elternbereich', (tester) async {
    await tester.binding.setSurfaceSize(const Size(344, 882));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final state = LumoAppState();
    addTearDown(state.dispose);
    final sections = <LumoSection>[];
    await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
            data: const MediaQueryData(
                size: Size(344, 882), disableAnimations: true),
            child: Scaffold(
                body: HomeContent(appState: state, onSection: sections.add)))));
    await tester.pump(const Duration(milliseconds: 700));
    final help = find.byKey(const ValueKey('home-register-help'));
    expect(help, findsOneWidget);
    final box = tester.getRect(help);
    expect(
        box.left,
        lessThan(tester
            .getRect(find.byKey(const ValueKey('home-register-Mathematik')))
            .left));
    expect(box.left, greaterThanOrEqualTo(0));
    expect(box.right, lessThanOrEqualTo(344));
    expect(box.bottom, lessThanOrEqualTo(882));
    expect(box.width, greaterThanOrEqualTo(48));
    expect(box.height, greaterThanOrEqualTo(48));
    await tester.tap(help);
    await _settle(tester);
    expect(find.byType(LumoHelpScreen), findsOneWidget);
    await _reach(tester, find.byKey(const ValueKey('help-parent-area')));
    await tester.tap(find.byKey(const ValueKey('help-parent-area')));
    await _settle(tester);
    expect(find.byType(LumoHelpScreen), findsNothing);
    expect(sections, [LumoSection.settings]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Website-Anleitung: nur mit Adresse, bei Sperre erst mit PIN',
      (tester) async {
    final guide = Uri.parse('https://beispiel.invalid/#anleitung');
    final opened = <Uri>[];
    Future<void> show() async {
      await tester.pumpWidget(MaterialApp(
          home: LumoHelpScreen(
              guide: guide,
              openGuide: (uri) async {
                opened.add(uri);
                return true;
              })));
      await tester.pump();
      await _reach(tester, find.byKey(const ValueKey('help-website')));
    }

    await show();
    await tester.tap(find.byKey(const ValueKey('help-website')));
    await _settle(tester);
    expect(opened, [guide]);

    await tester.runAsync(() => ParentLock.instance.enable('4821'));
    await show();
    await tester.tap(find.byKey(const ValueKey('help-website')));
    await _settle(tester);
    expect(find.byKey(const ValueKey('parent-lock-field')), findsOneWidget);
    expect(opened, hasLength(1), reason: 'ohne PIN öffnet kein Browser');
    await tester.enterText(
        find.byKey(const ValueKey('parent-lock-field')), '4821');
    await tester.tap(find.byKey(const ValueKey('parent-lock-open')));
    await _settle(tester);
    expect(opened, [guide, guide]);
    await tester.runAsync(ParentLock.instance.disable);
    final home = find.byKey(const ValueKey('help-family-home'));
    await _reach(tester, home);
    await tester.tap(home);
    await _settle(tester);
    expect(opened.last, Uri.parse('https://beispiel.invalid/'));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
