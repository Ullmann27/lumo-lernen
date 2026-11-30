import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/ai_task_cache.dart';
import 'package:lumo_lernen/core/ai_tutor_service.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/learning_profile_engine.dart';
import 'package:lumo_lernen/core/lumo_ai_proxy_client.dart';
import 'package:lumo_lernen/core/lumo_companion_engine.dart';
import 'package:lumo_lernen/core/lumo_external_service_policy.dart';
import 'package:lumo_lernen/core/lumo_speech_readiness.dart';
import 'package:lumo_lernen/core/lumo_sulafat_client.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';

const preservedDraft = LumoAiTaskDraft(
  prompt: 'Rechne 8 + 1.',
  answer: '9',
  choices: ['7', '8', '9', '10'],
  explanation: 'Acht und eins ergibt neun.',
  visual: 'dots',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('candidate and restored parent flags cannot authorize any endpoint', () {
    final old = AppSettings.fromJson({
      'aiProxyEnabled': true,
      'cloudVoiceEnabled': true,
      'aiLearningMode': 'fullCoach',
      'aiProxyUrl': AppSettings.defaultAiProxyUrl,
    });
    expect(old.aiProxyEnabled, isTrue);
    expect(old.cloudVoiceEnabled, isTrue);
    expect(const LumoAiProxyClient().isConfigured(old), isFalse);
    for (final url in [
      AppSettings.defaultAiProxyUrl,
      'https://other.invalid',
      'http://127.0.0.1:1234',
      'http://[::1]:1234',
      'http://localhost:1234',
    ]) {
      expect(
          LumoExternalServicePolicy.candidate.allows(Uri.parse(url)), isFalse);
      expect(
          const LumoAiProxyClient().isConfigured(old.copyWith(aiProxyUrl: url)),
          isFalse);
    }
    expect(AppSettings.fromJson(old.toJson()).aiProxyEnabled, isTrue,
        reason:
            'Approval preferences are preserved, never treated as approval.');
  });

  for (final url in [AppSettings.defaultAiProxyUrl, 'http://127.0.0.1:1']) {
    test('every proxy entry point creates zero clients in candidate: $url',
        () async {
      var clients = 0;
      final settings = AppSettings.fromJson({
        ...const AppSettings().toJson(),
        'aiProxyEnabled': true,
        'cloudVoiceEnabled': true,
        'aiLearningMode': AiLearningMode.fullCoach.name,
        'aiProxyUrl': url,
      });
      expect(settings.aiLearningMode, AiLearningMode.fullCoach);
      await HttpOverrides.runZoned(() async {
        const client = LumoAiProxyClient();
        expect(client.isConfigured(settings), isFalse);
        for (final context in LumoAiContext.values) {
          final answer = await client.ask(
            settings: settings,
            state: LumoSessionState(),
            message: 'Wie rechne ich drei plus vier?',
            context: context,
          );
          expect(answer.isCloudAnswer, isFalse);
          expect(answer.source, 'local_release_policy', reason: context.name);
          expect(answer.blocked, isFalse,
              reason: 'The caller must retain useful local task help.');
        }
        final health = await client.checkHealth(url);
        expect(health.reachable, isFalse);
        expect(health.openAiConfigured, isFalse);
        expect(health.fullyOk, isFalse);
        final smoke = await client.parentSmokeTest(settings);
        expect(smoke.success, isFalse);
        expect(smoke.source, 'local_release_policy');
        expect(
            await client.fetchTaskBatch(
                settings: settings,
                subject: 'Mathematik',
                grade: 1,
                units: ['Plus']),
            isEmpty);
        client.warmup(settings);
        client.warmup(settings); // Repeated startup/resume/keep-alive calls.
        await Future<void>.delayed(Duration.zero);
      }, createHttpClient: (_) {
        clients++;
        throw StateError('The candidate must stop before creating HTTP.');
      });
      expect(clients, 0);
    });
  }

  test('speech status and an apparently valid parent token never create HTTP',
      () async {
    var clients = 0;
    await HttpOverrides.runZoned(() async {
      final result =
          await LumoSpeechReadiness.check(AppSettings.defaultAiProxyUrl);
      expect(result.configured, isFalse);
      expect(result.message, LumoExternalServicePolicy.localHelpMessage);
      await expectLater(
        const LumoSulafatClient().synthesize(
          text: 'Drei und vier ergibt sieben.',
          style: 'explain',
          baseUrl: AppSettings.defaultAiProxyUrl,
          parentAuthorization: 'synthetic-parent-session-only-in-this-test',
        ),
        throwsA(isA<LumoSpeechProviderUnavailable>()),
      );
    }, createHttpClient: (_) {
      clients++;
      throw StateError('A parent token is not provider approval.');
    });
    expect(clients, 0);
  });

  test('legacy voice choice stops before the parent authorization adapter',
      () async {
    final voice = LumoVoice.instance;
    var authorizations = 0;
    var clients = 0;
    await voice.configure(
      enabled: true,
      identity: LumoVoiceIdentity.sulafatOriginal,
      cloudVoiceEnabled: true,
      voiceServerUrl: AppSettings.defaultAiProxyUrl,
      parentSpeechAuthorization: () async {
        authorizations++;
        return 'synthetic-parent-session-only-in-this-test';
      },
    );
    voice.clipsEnabled = false;
    addTearDown(() async {
      voice.clipsEnabled = true;
      await voice.clearParentSpeechAuthorization();
      await voice.configure(
          enabled: false,
          cloudVoiceEnabled: false,
          identity: LumoVoiceIdentity.freeOffline);
    });
    await HttpOverrides.runZoned(() async {
      expect(
          await voice.speak('Dieser neue Satz darf das Gerät nicht verlassen.'),
          isFalse);
    }, createHttpClient: (_) {
      clients++;
      throw StateError('A saved speech preference is not provider approval.');
    });
    expect(authorizations, 0);
    expect(clients, 0);
    expect(voice.lastError.value, LumoExternalServicePolicy.localHelpMessage);
  });

  test('cached AI tasks stay intact but cannot be consumed or refilled',
      () async {
    const cache = AiTaskCache();
    const settings = AppSettings(
        aiProxyEnabled: true,
        cloudVoiceEnabled: true,
        aiLearningMode: AiLearningMode.fullCoach);
    const child = 'local_candidate_1';
    await cache.saveBatch(
        childId: child,
        subject: 'Mathematik',
        grade: 1,
        drafts: [preservedDraft]);
    final prefs = await SharedPreferences.getInstance();
    final before = {for (final key in prefs.getKeys()) key: prefs.get(key)};
    var clients = 0;
    await HttpOverrides.runZoned(() async {
      const tutor = AiTutorService();
      expect(
          await tutor.takeNext(
              childId: child,
              subject: 'Mathematik',
              grade: 1,
              settings: settings),
          isNull);
      final refill = await tutor.refillIfNeeded(
          settings: settings,
          profile: LearningProfileEngine(),
          childId: child,
          childName: 'Candidate',
          grade: 1,
          subject: 'Mathematik');
      expect(refill.skipped, isTrue);
      expect(refill.reason, 'provider_not_approved');
    }, createHttpClient: (_) {
      clients++;
      throw StateError('Candidate task refill must not create HTTP.');
    });
    expect(clients, 0);
    expect(
        await cache.freshCount(childId: child, subject: 'Mathematik', grade: 1),
        1);
    expect({for (final key in prefs.getKeys()) key: prefs.get(key)}, before);
  });

  test('local companion explanation remains available without HTTP', () async {
    var clients = 0;
    await HttpOverrides.runZoned(() async {
      final response = const LumoCompanionEngine()
          .answer(input: 'Wo kann ich Mathe üben?', state: LumoSessionState());
      expect(response.text.trim(), isNotEmpty);
    }, createHttpClient: (_) {
      clients++;
      throw StateError('Local learning must not require a provider.');
    });
    expect(clients, 0);
  });

  test('test approval is scoped and only authorizes numeric HTTP loopback', () {
    expect(LumoExternalServicePolicy.current.isCandidateLocked, isTrue);
    LumoExternalServicePolicy.runLoopbackTransportTest(() {
      final policy = LumoExternalServicePolicy.current;
      expect(policy.allows(Uri.parse('http://127.0.0.1:1234')), isTrue);
      expect(policy.allows(Uri.parse('http://[::1]:1234')), isTrue);
      for (final url in [
        'https://127.0.0.1:1234',
        'http://localhost:1234',
        'http://127.0.0.1.example.invalid',
        'http://127.1',
        'http://2130706433',
        'http://user@127.0.0.1',
        AppSettings.defaultAiProxyUrl,
      ]) {
        expect(policy.allows(Uri.parse(url)), isFalse, reason: url);
      }
      expect(LumoExternalServicePolicy.candidate.isCandidateLocked, isTrue);
    });
    expect(LumoExternalServicePolicy.current.isCandidateLocked, isTrue);
  });
}
