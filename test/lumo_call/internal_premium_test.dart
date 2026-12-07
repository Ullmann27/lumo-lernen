import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_parent_policy.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_internal_premium.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_parent_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  await showLumoCallParentSheet(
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
      await t.tap(find.text('Elternbereich öffnen'));
      await t.pumpAndSettle();
      expect(await premium.balance('qa-a'), isNull);
      final buy = find.byKey(const ValueKey('lumo-call-simulate-purchase'));
      await t.ensureVisible(buy);
      await t.tap(buy);
      await t.pumpAndSettle();
      expect(await premium.balance('qa-a'), isNull);
      await t.ensureVisible(find.text('Fertig'));
      await t.tap(find.text('Fertig'));
      await t.pumpAndSettle();
      expect(await premium.balance('qa-a'), const Duration(minutes: 60));
      expect((await testRepo.load('qa-a')).approved, isTrue);
      expect((await LumoCallPolicyRepository().load('qa-a')).approved, isFalse);
      expect((await testRepo.load('qa-a')).externalProcessingApproved, isFalse);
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
