import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_ai_proxy_client.dart';
import 'package:lumo_lernen/core/lumo_external_service_policy.dart';
import 'package:lumo_lernen/core/lumo_speech_readiness.dart';
import 'package:lumo_lernen/core/lumo_sulafat_client.dart';

import 'support/authorized_loopback_transport.dart';

void main() {
  for (final operation in [
    'chat',
    'health',
    'warmup',
    'smoke',
    'tasks',
    'speech',
    'speech-status'
  ]) {
    authorizedLoopbackTest('$operation rejects redirects and forces DIRECT',
        () async {
      var redirectedRequests = 0;
      var initialRequests = 0;
      final seen = Completer<void>();
      final target = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      target.listen((request) async {
        redirectedRequests++;
        await request.drain<void>();
        await request.response.close();
      });
      final source = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      source.listen((request) async {
        initialRequests++;
        await request.drain<void>();
        request.response.statusCode = HttpStatus.seeOther;
        request.response.headers.set(HttpHeaders.locationHeader,
            'http://127.0.0.1:${target.port}/redirected');
        await request.response.close();
        if (!seen.isCompleted) seen.complete();
      });
      addTearDown(() => source.close(force: true));
      addTearDown(() => target.close(force: true));
      final url = 'http://127.0.0.1:${source.port}';
      final settings = AppSettings(
          aiProxyEnabled: true,
          aiLearningMode: AiLearningMode.fullCoach,
          aiProxyUrl: url);
      const client = LumoAiProxyClient();
      final overrides = _DirectProxyProbe();
      await HttpOverrides.runWithHttpOverrides(() async {
        switch (operation) {
          case 'chat':
            await client.ask(
                settings: settings,
                state: LumoSessionState(),
                message: 'Wie rechne ich drei plus vier?');
          case 'health':
            await client.checkHealth(url);
          case 'warmup':
            client.warmup(settings);
            await seen.future.timeout(const Duration(seconds: 5));
          case 'smoke':
            await client.parentSmokeTest(settings);
          case 'tasks':
            await client.fetchTaskBatch(
                settings: settings, subject: 'Mathematik', grade: 1, units: []);
          case 'speech':
            await expectLater(
                const LumoSulafatClient().synthesize(
                    text: 'Drei und vier ergibt sieben.',
                    style: 'explain',
                    baseUrl: url,
                    parentAuthorization:
                        'synthetic-parent-session-only-in-this-test'),
                throwsA(isA<LumoSpeechHttpException>()));
          case 'speech-status':
            await LumoSpeechReadiness.check(url);
        }
        await Future<void>.delayed(Duration.zero);
      }, overrides);
      expect(initialRequests, greaterThan(0));
      expect(redirectedRequests, 0);
      expect(overrides.created, greaterThan(0));
      expect(overrides.directConfigured, overrides.created);
    });
  }

  authorizedLoopbackTest('test approval cannot contact an external provider',
      () async {
    var clients = 0;
    await HttpOverrides.runZoned(() async {
      const settings = AppSettings(
          aiProxyEnabled: true, aiLearningMode: AiLearningMode.fullCoach);
      const proxy = LumoAiProxyClient();
      expect(proxy.isConfigured(settings), isFalse);
      expect(
          (await proxy.ask(
                  settings: settings,
                  state: LumoSessionState(),
                  message: 'Wie rechne ich drei plus vier?'))
              .isCloudAnswer,
          isFalse);
      expect((await proxy.checkHealth(settings.aiProxyUrl)).fullyOk, isFalse);
      expect((await proxy.parentSmokeTest(settings)).success, isFalse);
      expect(
          await proxy.fetchTaskBatch(
              settings: settings, subject: 'Mathematik', grade: 1, units: []),
          isEmpty);
      proxy.warmup(settings);
      expect((await LumoSpeechReadiness.check(settings.aiProxyUrl)).configured,
          isFalse);
      await expectLater(
          const LumoSulafatClient().synthesize(
              text: 'Drei und vier ergibt sieben.',
              style: 'explain',
              baseUrl: settings.aiProxyUrl,
              parentAuthorization:
                  'synthetic-parent-session-only-in-this-test'),
          throwsA(isA<LumoSpeechProviderUnavailable>()));
    }, createHttpClient: (_) {
      clients++;
      throw StateError('Test approval does not grant provider approval.');
    });
    expect(clients, 0);
    expect(LumoExternalServicePolicy.current.isCandidateLocked, isFalse,
        reason: 'The result must come from the narrow test policy itself.');
  });
}

class _DirectProxyProbe extends HttpOverrides {
  int created = 0;
  int directConfigured = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    created++;
    return _RecordingClient(super.createHttpClient(context), (resolver) {
      expect(resolver(Uri.parse('http://127.0.0.1:1234')), 'DIRECT');
      expect(resolver(Uri.parse('https://outside.invalid')), 'DIRECT');
      directConfigured++;
    });
  }
}

class _RecordingClient implements HttpClient {
  _RecordingClient(this.inner, this.onProxy);
  final HttpClient inner;
  final void Function(String Function(Uri)) onProxy;

  @override
  set connectionTimeout(Duration? value) => inner.connectionTimeout = value;
  @override
  set findProxy(String Function(Uri)? value) {
    expect(value, isNotNull);
    onProxy(value!);
    inner.findProxy = value;
  }

  @override
  Future<HttpClientRequest> getUrl(Uri url) => inner.getUrl(url);
  @override
  Future<HttpClientRequest> postUrl(Uri url) => inner.postUrl(url);
  @override
  void close({bool force = false}) => inner.close(force: force);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
