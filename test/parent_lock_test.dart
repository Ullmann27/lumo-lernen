import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_shell.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/settings_repository.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_parent_policy.dart';
import 'package:lumo_lernen/core/parent_lock.dart';
import 'package:lumo_lernen/core/reward_wallet_repository.dart';
import 'package:lumo_lernen/domain/backup/local_backup.dart';
import 'package:lumo_lernen/features/settings/parent_lock_card.dart';
import 'package:lumo_lernen/features/settings/settings_content.dart';
import 'package:lumo_lernen/widgets/parent_lock_dialog.dart';

const _field = ValueKey('parent-lock-field');

Future<void> _settle(WidgetTester tester) async {
  // The lock reads and writes through real futures; the clock stands still.
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _type(WidgetTester tester, Key field, String text) async {
  await tester.enterText(find.byKey(field), text);
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Der Klick-Ton der App meldet sich je nach Testreihenfolge beim
  // Audio-Kanal an; ohne Gegenstück gilt das als Fehler des Tests.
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

  group('Elternsperre: Regeln', () {
    test('ohne Einrichtung ist sie aus und jede Eingabe öffnet', () async {
      final lock = ParentLock();
      expect(await lock.refresh(), isFalse);
      expect(lock.enabled, isFalse);
      expect(await lock.tryOpen(''), ParentLockResult.opened);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);
    });

    test('eine neue PIN braucht 4 bis 6 Ziffern und zwei gleiche Eingaben',
        () async {
      expect(ParentLock.problemWith('123', '123'), contains('4 bis 6'));
      expect(ParentLock.problemWith('1234567', '1234567'), contains('4 bis 6'));
      expect(ParentLock.problemWith('12a4', '12a4'), contains('4 bis 6'));
      expect(ParentLock.problemWith('4821', '4812'), contains('verschieden'));
      expect(ParentLock.problemWith('4821', '4821'), isNull);
      expect(ParentLock.problemWith('482193', '482193'), isNull);
      expect(() => ParentLock().enable('12'), throwsArgumentError);
    });

    test('gespeichert wird ein Prüfwert, nie die PIN', () async {
      final lock = ParentLock();
      await lock.enable('4821');
      expect(lock.enabled, isTrue);
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(ParentLock.storageKey)!;
      expect(stored, isNot(contains('4821')));
      expect((jsonDecode(stored) as Map).keys, {'v', 'salt', 'code'});
      // Ein zweites Gerät oder ein Neustart liest denselben Stand.
      final restarted = ParentLock();
      expect(await restarted.refresh(), isTrue);
      expect(await restarted.tryOpen('4812'), ParentLockResult.wrong);
      expect(await restarted.tryOpen('4821'), ParentLockResult.opened);
      expect(restarted.enabled, isTrue, reason: 'Öffnen schaltet nicht aus');
    });

    test('nach fünf falschen Versuchen folgt eine Pause von 30 Sekunden',
        () async {
      var now = DateTime(2026, 12, 3, 10);
      final lock = ParentLock(clock: () => now);
      await lock.enable('4821');
      for (var i = 0; i < 4; i++) {
        expect(await lock.tryOpen('0000'), ParentLockResult.wrong);
      }
      expect(await lock.tryOpen('0000'), ParentLockResult.paused);
      expect(lock.pauseLeft, const Duration(seconds: 30));
      expect(await lock.tryOpen('4821'), ParentLockResult.paused,
          reason: 'in der Pause zählt auch die richtige PIN nicht');
      now = now.add(const Duration(seconds: 31));
      expect(lock.pauseLeft, Duration.zero);
      expect(await lock.tryOpen('4821'), ParentLockResult.opened);
      // Der Zähler beginnt neu.
      expect(await lock.tryOpen('0000'), ParentLockResult.wrong);
    });

    test('PIN vergessen: Die Sperre endet nach 24 Stunden von selbst',
        () async {
      var now = DateTime(2026, 12, 3, 10);
      final lock = ParentLock(clock: () => now);
      await lock.enable('4821');
      final end = await lock.requestRelease();
      expect(end, DateTime(2026, 12, 4, 10));
      expect(await lock.requestRelease(), end,
          reason: 'ein zweiter Tipp verschiebt das Ende nicht');
      now = now.add(const Duration(hours: 23, minutes: 59));
      expect(await lock.refresh(), isTrue);
      expect(lock.releasedNotice, isNull);
      now = now.add(const Duration(minutes: 1));
      expect(await lock.refresh(), isFalse);
      expect(lock.releasedNotice, end);
      // Der Hinweis bleibt über einen Neustart, bis ihn die Eltern schließen.
      final restarted = ParentLock(clock: () => now);
      expect(await restarted.refresh(), isFalse);
      expect(restarted.releasedNotice, end);
      await restarted.clearNotice();
      expect(restarted.releasedNotice, isNull);
      expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    });

    test('die richtige PIN bricht das angeforderte Aufheben ab', () async {
      var now = DateTime(2026, 12, 3, 10);
      final lock = ParentLock(clock: () => now);
      await lock.enable('4821');
      await lock.requestRelease();
      expect(lock.releaseAt, isNotNull);
      expect(await lock.tryOpen('4821'), ParentLockResult.opened);
      expect(lock.releaseAt, isNull);
      now = now.add(const Duration(days: 3));
      expect(await lock.refresh(), isTrue);
    });

    test('ein unlesbarer Eintrag sperrt niemanden aus', () async {
      SharedPreferences.setMockInitialValues(
          {ParentLock.storageKey: '{"salt":7'});
      expect(await ParentLock().refresh(), isFalse);
      SharedPreferences.setMockInitialValues(
          {ParentLock.storageKey: jsonEncode({'salt': 'x'})});
      expect(await ParentLock().refresh(), isFalse);
    });

    test('die lokale Sicherung nimmt die Sperre nicht mit', () {
      expect(LocalBackupPolicy.allowsPreference(ParentLock.storageKey), isFalse);
      expect(LocalBackupPolicy.allowsPreference(ParentLock.noticeKey), isFalse);
    });
  });

  group('Elternsperre: Karte im Elternbereich', () {
    Future<ParentLock> show(WidgetTester tester,
        {DateTime Function()? clock}) async {
      final lock = ParentLock(clock: clock);
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(child: ParentLockCard(lock: lock)))));
      await _settle(tester);
      return lock;
    }

    testWidgets('einschalten, ändern und ausschalten', (tester) async {
      final lock = await show(tester);
      expect(find.text('Aus: Der Elternbereich ist offen.'), findsOneWidget);
      expect(find.byKey(const ValueKey('parent-lock-change')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('parent-lock-switch')));
      await _settle(tester);
      await _type(tester, const ValueKey('parent-lock-new'), '4821');
      await _type(tester, const ValueKey('parent-lock-repeat'), '4812');
      await tester.tap(find.byKey(const ValueKey('parent-lock-save')));
      await _settle(tester);
      expect(find.text('Die zwei Eingaben sind verschieden.'), findsOneWidget);
      expect(lock.enabled, isFalse);
      await _type(tester, const ValueKey('parent-lock-repeat'), '4821');
      await tester.tap(find.byKey(const ValueKey('parent-lock-save')));
      await _settle(tester);
      expect(lock.enabled, isTrue);
      expect(find.text('Ein: Beim Öffnen wird die PIN verlangt.'),
          findsOneWidget);

      // Ändern verlangt zuerst die bisherige PIN.
      await tester.tap(find.byKey(const ValueKey('parent-lock-change')));
      await _settle(tester);
      await _type(tester, _field, '4821');
      await tester.tap(find.byKey(const ValueKey('parent-lock-open')));
      await _settle(tester);
      await _type(tester, const ValueKey('parent-lock-new'), '730915');
      await _type(tester, const ValueKey('parent-lock-repeat'), '730915');
      await tester.tap(find.byKey(const ValueKey('parent-lock-save')));
      await _settle(tester);
      expect(await lock.tryOpen('4821'), ParentLockResult.wrong);

      // Ausschalten: falsche PIN lässt die Sperre an, die richtige schaltet aus.
      await tester.tap(find.byKey(const ValueKey('parent-lock-switch')));
      await _settle(tester);
      await _type(tester, _field, '1111');
      await tester.tap(find.byKey(const ValueKey('parent-lock-open')));
      await _settle(tester);
      expect(find.text('Die PIN stimmt nicht.'), findsOneWidget);
      expect(lock.enabled, isTrue);
      await _type(tester, _field, '730915');
      await tester.tap(find.byKey(const ValueKey('parent-lock-open')));
      await _settle(tester);
      expect(lock.enabled, isFalse);
      expect(find.text('Aus: Der Elternbereich ist offen.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('PIN vergessen nennt das Ende und hinterlässt einen Hinweis',
        (tester) async {
      var now = DateTime(2026, 12, 3, 14, 5);
      await ParentLock(clock: () => now).enable('4821');
      final lock = await show(tester, clock: () => now);
      await tester.tap(find.byKey(const ValueKey('parent-lock-switch')));
      await _settle(tester);
      for (final key in const [
        ValueKey('parent-lock-forgot'),
        ValueKey('parent-lock-open'),
      ]) {
        expect(tester.getSize(find.byKey(key)).height,
            greaterThanOrEqualTo(48));
      }
      await tester.tap(find.byKey(const ValueKey('parent-lock-forgot')));
      await _settle(tester);
      expect(find.textContaining('Alles Gelernte bleibt erhalten'),
          findsOneWidget);
      expect(
          tester
              .getSize(find.byKey(const ValueKey('parent-lock-release')))
              .height,
          greaterThanOrEqualTo(48));
      await tester.tap(find.byKey(const ValueKey('parent-lock-release')));
      await _settle(tester);
      expect(find.textContaining('Die Sperre endet am 4.12. um 14:05 Uhr'),
          findsOneWidget);
      expect(find.byKey(const ValueKey('parent-lock-release')), findsNothing);
      await tester.tap(find.text('Zurück'));
      await _settle(tester);
      expect(find.byKey(const ValueKey('parent-lock-release-note')),
          findsOneWidget);
      await tester.tap(find.text('Abbrechen'));
      await _settle(tester);
      expect(lock.enabled, isTrue);

      now = now.add(const Duration(hours: 24));
      await tester.runAsync(lock.refresh);
      await tester.pump();
      expect(lock.enabled, isFalse);
      expect(find.byKey(const ValueKey('parent-lock-notice')), findsOneWidget);
      expect(find.textContaining('am 4.12. um 14:05 Uhr'), findsOneWidget);
      await tester.tap(find.byTooltip('Hinweis schließen'));
      await _settle(tester);
      expect(find.byKey(const ValueKey('parent-lock-notice')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('Elternsperre: Weg in den Elternbereich', () {
    Future<void> open(WidgetTester tester, LumoSection section, int id) async {
      await tester.pumpWidget(MaterialApp(
          home: AppShell(initialSection: section, deepLinkRequestId: id)));
      await _settle(tester);
    }

    setUp(() => RewardWalletRepository.instance.reset());

    testWidgets('ohne PIN öffnet der Elternbereich direkt', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await open(tester, LumoSection.settings, 0);
      expect(find.byType(SettingsContent), findsOneWidget);
      expect(find.byType(ParentLockDialog), findsNothing);
      expect(find.byKey(_field), findsNothing);
      expect(find.byKey(const ValueKey('parent-lock-card')), findsOneWidget);
      expect(find.text('Aus: Der Elternbereich ist offen.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });

    testWidgets('Mehr → Elternbereich zeigt Kindersperre und ggf. Erwachsenen-Test',
        (tester) async {
      const isPrivateQa =
          bool.fromEnvironment('LUMO_INTERNAL_PREMIUM_TEST') &&
          bool.fromEnvironment('LUMO_SIDE_BY_SIDE');
      await tester.binding.setSurfaceSize(const Size(360, 820));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.runAsync(() async {
        await ParentLock.instance.enable('4821');
        await SettingsRepository.save(const AppSettings(
          aiProxyEnabled: true, soundEnabled: false, voiceEnabled: false,
          autoReadEnabled: false, reduceAnimations: true, calmMode: true,
        ));
      });
      await tester.pumpWidget(const MaterialApp(home: AppShell()));
      await _settle(tester);
      await tester.tap(find.byKey(const ValueKey('lumo-nav-more')));
      await _settle(tester);
      final nav = find.byKey(const ValueKey('lumo-nav-extra-settings'));
      await tester.scrollUntilVisible(
        nav, 220,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('lumo-nav-extra-scroll')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.ensureVisible(nav);
      await _settle(tester);
      expect(nav.hitTestable(), findsOneWidget);
      await tester.tap(nav);
      await _settle(tester);
      final childSwitch = find.widgetWithText(SwitchListTile, 'Online-KI für Kinder');
      expect(childSwitch, findsNothing);
      await _type(tester, _field, '4821');
      await tester.tap(find.byKey(const ValueKey('parent-lock-open')));
      await _settle(tester);
      expect(find.byType(SettingsContent), findsOneWidget);
      expect(childSwitch, findsOneWidget);
      await tester.ensureVisible(childSwitch);
      await _settle(tester);
      final childTile = tester.widget<SwitchListTile>(childSwitch);
      expect(childTile.value, isFalse);
      expect(childTile.onChanged, isNull);
      expect(find.textContaining('Die Offline-Lernhilfe bleibt verfügbar.'), findsOneWidget);
      final settings = tester.widget<SettingsContent>(find.byType(SettingsContent));
      expect(settings.appState.state.settings.aiProxyEnabled, isTrue);

      final testEntry = find.byKey(const ValueKey('lumo-parent-adult-ai-entry'));
      if (isPrivateQa) {
        expect(testEntry, findsOneWidget);
        await tester.ensureVisible(testEntry);
        await tester.tap(testEntry);
        await _settle(tester);
        await _type(tester, _field, '4821');
        await tester.tap(find.byKey(const ValueKey('parent-lock-open')));
        await _settle(tester);
        final consent = find.byKey(const ValueKey('lumo-call-parent-online-consent'));
        await tester.ensureVisible(consent);
        expect(tester.widget<SwitchListTile>(consent).value, isFalse);
        await tester.tap(consent);
        await _settle(tester);
        expect(tester.widget<SwitchListTile>(consent).value, isTrue);
        final saved = find.text('Fertig');
        await tester.ensureVisible(saved);
        await tester.tap(saved);
        await _settle(tester);
        await tester.runAsync(() async {
          final owner = await settings.appState.captureLearningProfile();
          expect((await LumoCallPolicyRepository(internalTest: true)
              .load(owner.studentId)).externalProcessingApproved, isTrue);
          expect((await LumoCallPolicyRepository().load(owner.studentId))
              .externalProcessingApproved, isFalse);
        });
      } else {
        expect(testEntry, findsNothing);
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await _settle(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('mit PIN bleibt er zu, bis die richtige PIN kommt',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.runAsync(() => ParentLock().enable('4821'));
      await open(tester, LumoSection.settings, 0);
      expect(find.byType(ParentLockDialog), findsOneWidget);
      expect(find.byType(SettingsContent), findsNothing);

      await tester.tap(find.text('Abbrechen'));
      await _settle(tester);
      expect(find.byType(SettingsContent), findsNothing,
          reason: 'Abbrechen öffnet nichts');

      await open(tester, LumoSection.settings, 1);
      await _type(tester, _field, '1234');
      await tester.tap(find.byKey(const ValueKey('parent-lock-open')));
      await _settle(tester);
      expect(find.text('Die PIN stimmt nicht.'), findsOneWidget);
      expect(find.byType(SettingsContent), findsNothing);

      await _type(tester, _field, '4821');
      await tester.tap(find.byKey(const ValueKey('parent-lock-open')));
      await _settle(tester);
      expect(find.byType(SettingsContent), findsOneWidget);
      expect(find.text('Ein: Beim Öffnen wird die PIN verlangt.'),
          findsOneWidget);

      // Verlassen sperrt wieder ab.
      await open(tester, LumoSection.home, 2);
      expect(find.byType(SettingsContent), findsNothing);
      await open(tester, LumoSection.settings, 3);
      expect(find.byType(ParentLockDialog), findsOneWidget);
      expect(find.byType(SettingsContent), findsNothing);
      await tester.tap(find.text('Abbrechen'));
      await _settle(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    });
  });
}
