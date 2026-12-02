import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_ai_proxy_client.dart';
import 'package:lumo_lernen/core/lumo_sulafat_client.dart';
import 'package:lumo_lernen/features/agent/lumo_agent_content.dart';
import 'package:lumo_lernen/widgets/fox/lumo_animated_fox.dart';
import 'package:lumo_lernen/widgets/fox/lumo_baby_conversation_avatar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'local helper fits phone, small cover and Fold with parents access',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final state = LumoAppState();
    addTearDown(state.dispose);
    state.updateSettings(const AppSettings(
      microphoneEnabled: false,
      voiceEnabled: false,
      autoReadEnabled: false,
      reduceAnimations: true,
    ));
    final visited = <LumoSection>[];

    for (final target in [
      (const Size(280, 700), 1.6),
      (const Size(360, 800), 1.0),
      (const Size(967, 805), 1.0),
    ]) {
      await tester.binding.setSurfaceSize(target.$1);
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: target.$1,
            textScaler: TextScaler.linear(target.$2),
            disableAnimations: true,
          ),
          child: Scaffold(
            body: LumoAgentContent(
              key: ValueKey(target.$1.width),
              appState: state,
              onSection: visited.add,
            ),
          ),
        ),
      ));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byKey(const ValueKey('lumo-agent-hologlass-hero')),
          findsOneWidget);
      final avatar = find.byType(LumoBabyConversationAvatar);
      expect(avatar, findsOneWidget);
      final originalRig = find.descendant(
        of: avatar,
        matching: find.byKey(const ValueKey('baby-lumo-original-rig')),
      );
      expect(originalRig, findsOneWidget);
      final rig = tester.widget<LumoAnimatedFox>(originalRig);
      expect(rig.conversationPerformance, isTrue);
      expect(rig.reducedMotion, isTrue);
      expect(rig.mouthOverride, 0.0);
      expect(find.byKey(const ValueKey('baby-lumo-dialogue-state')),
          findsOneWidget);
      final avatarBounds = tester.getRect(avatar);
      expect(avatarBounds.width, greaterThan(0));
      expect(avatarBounds.left, greaterThanOrEqualTo(0));
      expect(avatarBounds.right, lessThanOrEqualTo(target.$1.width));
      expect(find.text('Lumo hilft lokal'), findsOneWidget);
      expect(find.text('Hallo, ich bin Lumo!'), findsOneWidget);
      expect(find.textContaining('Lumo verwendet Filter'), findsNothing,
          reason: 'Parent detail text is collapsed in the child entry flow.');
      expect(find.byKey(const ValueKey('lumo-agent-question-field')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('lumo-agent-send')), findsOneWidget);
      expect(find.textContaining('Mikrofon ist im Elternbereich ausgeschaltet'),
          findsOneWidget);
      expect(tester.takeException(), isNull, reason: target.$1.toString());
      final details = find.byKey(const ValueKey('lumo-agent-parent-details'));
      await tester.ensureVisible(details);
      await tester.tap(details);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Lumo verwendet Filter'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: target.$1.toString());
      final parent = find.byKey(const ValueKey('lumo-agent-parents'));
      await tester.ensureVisible(parent);
      await tester.pump();
      final parentBounds = tester.getRect(parent);
      expect(parentBounds.width, greaterThanOrEqualTo(48));
      expect(parentBounds.height, greaterThanOrEqualTo(48));
      await tester.tap(parent);
      await tester.pump();
      expect(visited.last, LumoSection.settings);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
  });

  for (final verified in [false, true]) {
    testWidgets('online status requires a verified reply: $verified',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final app = LumoAppState();
      app.updateSettings(const AppSettings(
        microphoneEnabled: false,
        voiceEnabled: false,
        autoReadEnabled: false,
        reduceAnimations: true,
        aiProxyEnabled: true,
      ));
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: LumoAgentContent(
            appState: app,
            onSection: (_) {},
            proxy: _StatusProxy(verified: verified),
          ),
        ),
      ));
      await tester.pump();
      expect(find.text('Online-Hilfe erlaubt'), findsOneWidget);
      expect(find.text('Antwort mit Online-Hilfe'), findsNothing);
      final question = find.byKey(const ValueKey('lumo-agent-question-field'));
      await tester.ensureVisible(question);
      await tester.enterText(question, 'Was weißt du über Bäume?');
      final send = find.byKey(const ValueKey('lumo-agent-send'));
      await tester.ensureVisible(send);
      await tester.tap(send);
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(
          find.text(
              verified ? 'Antwort mit Online-Hilfe' : 'Online-Hilfe erlaubt'),
          findsOneWidget);
      expect(find.text('Antwort mit Online-Hilfe'),
          verified ? findsOneWidget : findsNothing);
      final details = find.byKey(const ValueKey('lumo-agent-parent-details'));
      await tester.ensureVisible(details);
      await tester.tap(details);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Die letzte Antwort kam mit Online-Hilfe.'),
          verified ? findsOneWidget : findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      app.dispose();
    });
  }
}

// Provider responses are local test fixtures, never evidence of an online call.
class _StatusProxy extends LumoAiProxyClient {
  const _StatusProxy({required this.verified});
  final bool verified;

  @override
  bool isConfigured(AppSettings settings) => settings.aiProxyEnabled;

  @override
  void warmup(AppSettings settings) {}

  @override
  Future<LumoAiProxyResponse> ask({
    required AppSettings settings,
    required LumoSessionState state,
    required String message,
    List<LumoAiChatTurn> history = const [],
    LumoAiContext context = LumoAiContext.companion,
    Map<String, Object?>? extras,
    LumoSpeechCancellation? cancellation,
  }) async =>
      LumoAiProxyResponse(
        reply: 'Bäume brauchen Licht und Wasser.',
        blocked: false,
        source: verified ? 'openai_proxy' : 'proxy_unreachable',
      );
}
