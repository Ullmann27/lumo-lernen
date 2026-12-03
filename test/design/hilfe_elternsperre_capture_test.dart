import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_shell.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/parent_lock.dart';
import 'package:lumo_lernen/core/reward_wallet_repository.dart';
import 'package:lumo_lernen/features/help/lumo_help_screen.dart';
import 'package:lumo_lernen/features/home/home_content.dart';

import '../helpers/lumo_capture.dart';

/// Bilder von Startseite, Hilfe und Elternsperre aus dem echten Widget-Baum.
/// Kein Prüfschritt; schreibt nur, wenn `LUMO_HELP_LOOK` ein Zielordner ist.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dest = Platform.environment['LUMO_HELP_LOOK'];
  const look = ValueKey('look');
  setUpAll(loadLumoCaptureFonts);
  // Reine Widget-Tests haben kein natives Audio. Die Tippgeräusche der
  // AppShell melden sich sonst am Ereigniskanal an und scheitern verspätet.
  setUpAll(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final name in const [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers.global/events',
    ]) {
      messenger.setMockMethodCallHandler(
          MethodChannel(name), (_) async => null);
    }
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Widget framed(Size size, Widget child) => RepaintBoundary(
      key: look,
      child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: LumoAppTheme.light(),
          home: MediaQuery(
              data: MediaQueryData(size: size, disableAnimations: true),
              child: child)));

  for (final device in const ['phone', 'fold-cover']) {
    testWidgets('Startseite und Hilfe $device', (tester) async {
      if (dest == null) return;
      final size = lumoCaptureSizes[device]!;
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final state = LumoAppState();
      addTearDown(state.dispose);
      await tester.pumpWidget(framed(size,
          Scaffold(body: HomeContent(appState: state, onSection: (_) {}))));
      await tester.pump(const Duration(milliseconds: 700));
      await captureLumoBoundary(tester, look, '$dest/start_$device.png');
      await tester.tap(find.byKey(const ValueKey('home-register-help')));
      await settle(tester);
      await captureLumoBoundary(tester, look, '$dest/hilfe_${device}_1.png');
      await tester.drag(
          find.byKey(const ValueKey('lumo-help-scroll')), const Offset(0, -620));
      await settle(tester);
      await captureLumoBoundary(tester, look, '$dest/hilfe_${device}_2.png');
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Hilfe mit Website-Knopf', (tester) async {
    if (dest == null) return;
    final size = lumoCaptureSizes['phone']!;
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(framed(
        size,
        LumoHelpScreen(
            onParentArea: () {},
            guide: Uri.parse('https://beispiel.invalid/#anleitung'))));
    await tester.pump();
    await tester.drag(
        find.byKey(const ValueKey('lumo-help-scroll')), const Offset(0, -900));
    await settle(tester);
    await captureLumoBoundary(tester, look, '$dest/hilfe_website.png');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Elternbereich: Sperre einrichten und abfragen', (tester) async {
    if (dest == null) return;
    final size = lumoCaptureSizes['phone']!;
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await RewardWalletRepository.instance.reset();
    Future<void> open(LumoSection section, int id) async {
      await tester.pumpWidget(RepaintBoundary(
          key: look,
          child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: LumoAppTheme.light(),
              home: AppShell(initialSection: section, deepLinkRequestId: id))));
      await settle(tester);
    }

    await open(LumoSection.settings, 0);
    await captureLumoBoundary(tester, look, '$dest/eltern_1_offen.png');
    await tester.ensureVisible(find.byKey(const ValueKey('parent-lock-switch')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('parent-lock-switch')));
    await settle(tester);
    await tester.enterText(
        find.byKey(const ValueKey('parent-lock-new')), '4821');
    await tester.enterText(
        find.byKey(const ValueKey('parent-lock-repeat')), '4821');
    await tester.pump();
    await captureLumoBoundary(tester, look, '$dest/eltern_2_pin_festlegen.png');
    await tester.tap(find.byKey(const ValueKey('parent-lock-save')));
    await settle(tester);
    await captureLumoBoundary(tester, look, '$dest/eltern_3_abgesperrt.png');
    await open(LumoSection.home, 1);
    await open(LumoSection.settings, 2);
    await captureLumoBoundary(tester, look, '$dest/eltern_4_pin_abfrage.png');
    await tester.enterText(
        find.byKey(const ValueKey('parent-lock-field')), '1111');
    await tester.tap(find.byKey(const ValueKey('parent-lock-open')));
    await settle(tester);
    await captureLumoBoundary(tester, look, '$dest/eltern_5_falsche_pin.png');
    await tester.tap(find.byKey(const ValueKey('parent-lock-forgot')));
    await settle(tester);
    await captureLumoBoundary(tester, look, '$dest/eltern_6_pin_vergessen.png');
    await tester.tap(find.text('Zurück'));
    await settle(tester);
    await tester.tap(find.text('Abbrechen'));
    await settle(tester);
    await tester.runAsync(ParentLock.instance.disable);
    await tester.pumpWidget(const SizedBox());
  });
}
