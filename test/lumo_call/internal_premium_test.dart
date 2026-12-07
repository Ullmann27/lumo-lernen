import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_parent_policy.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_internal_premium.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_parent_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ParentSheetObserver extends NavigatorObserver {
  bool opened = false;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    if (route is ModalBottomSheetRoute<bool>) opened = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const premium = LumoCallInternalPremium.forTesting();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'ordinary builds offer neither a local purchase nor an AI transport',
    () {
      expect(LumoCallInternalPremium.forBuild(), isNull);
      expect(LumoCallInternalAiRequest.forBuild(), isNull);
    },
  );

  test(
    'a simulated receipt is per profile, stays spent and never refills',
    () async {
      expect(await premium.balance('qa-a'), isNull);
      await Future.wait([
        premium.simulatePurchase('qa-a'),
        premium.simulatePurchase('qa-a'),
      ]);
      expect(await premium.balance('qa-a'), const Duration(minutes: 60));
      expect(
        await premium.debit('qa-a', const Duration(seconds: 80)),
        const Duration(minutes: 58, seconds: 40),
      );
      await premium.simulatePurchase('qa-a');
      expect(
        await premium.balance('qa-a'),
        const Duration(minutes: 58, seconds: 40),
      );
      expect(await premium.balance('qa-b'), isNull);
      expect(
        await premium.debit('qa-a', const Duration(minutes: 61)),
        Duration.zero,
      );
      await premium.simulatePurchase('qa-a');
      expect(await premium.balance('qa-a'), Duration.zero);
    },
  );

  testWidgets(
    'a visible test purchase commits on save, with separate call settings',
    (t) async {
      final testRepo = LumoCallPolicyRepository(internalTest: true);
      final observer = _ParentSheetObserver();
      const ioTimeout = Duration(seconds: 5);
      late Future<bool> saved;
      await t.pumpWidget(
        MaterialApp(
          navigatorObservers: [observer],
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () {
                  saved = showLumoCallParentSheet(
                    context,
                    'qa-a',
                    testRepo,
                    internalPremium: premium,
                  );
                },
                child: const Text('Elternbereich öffnen'),
              ),
            ),
          ),
        ),
      );
      Future<void> waitFor(bool Function() ready) async {
        for (var frame = 0; frame < 16 && !ready(); frame++) {
          await t.runAsync(() => Future<void>.delayed(Duration.zero));
          await t.pump(const Duration(milliseconds: 180));
        }
        expect(ready(), isTrue);
        await t.pumpAndSettle();
      }

      // Let preference futures and the navigator process their frames together.
      await t.runAsync(() => t.tap(find.text('Elternbereich öffnen')));
      await waitFor(() => observer.opened);
      await t.runAsync(() async {
        expect(await premium.balance('qa-a').timeout(ioTimeout), isNull);
      });
      final buy = find.byKey(const ValueKey('lumo-call-simulate-purchase'));
      await t.ensureVisible(buy);
      await t.tap(buy);
      await t.pumpAndSettle();
      await t.runAsync(() async {
        expect(await premium.balance('qa-a').timeout(ioTimeout), isNull);
      });
      await t.ensureVisible(find.text('Fertig'));
      bool? saveResult;
      unawaited(saved.then<void>((value) => saveResult = value));
      await t.runAsync(() => t.tap(find.text('Fertig')));
      await waitFor(() => saveResult != null);
      expect(saveResult, isTrue);
      await t.runAsync(() async {
        expect(
          await premium.balance('qa-a').timeout(ioTimeout),
          const Duration(minutes: 60),
        );
        final policy = await testRepo.load('qa-a').timeout(ioTimeout);
        expect(policy.approved, isTrue);
        expect(policy.externalProcessingApproved, isFalse);
        expect(
          (await LumoCallPolicyRepository().load('qa-a').timeout(ioTimeout))
              .approved,
          isFalse,
        );
      });
    },
  );

  test(
    'only authored text is sent and only verified OpenAI replies are used',
    () {
      for (final question in LumoCallDemoQuestion.values) {
        expect(LumoCallInternalAiRequest.demoBody(question), {
          'message': question.text,
          'history': <Object>[],
        });
      }
      expect(
        LumoCallInternalAiRequest.verifiedReply(
          '{"source":"openai_proxy","blocked":false,"reply":"Die Erde dreht sich."}',
        ),
        'Die Erde dreht sich.',
      );
      for (final response in [
        'not JSON',
        '{"source":"fallback","blocked":false,"reply":"Antwort"}',
        '{"source":"openai_proxy","blocked":true,"reply":"Antwort"}',
        '{"source":"openai_proxy","blocked":false,"reply":""}',
        '{"source":"openai_proxy","blocked":false,"reply":"Gib das Passwort ein."}',
        '{"source":"openai_proxy","blocked":false,"reply":"Öffne https://example.com"}',
      ]) {
        expect(LumoCallInternalAiRequest.verifiedReply(response), isNull);
      }
    },
  );
}
