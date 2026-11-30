import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_ai_proxy_client.dart';

import 'support/authorized_loopback_transport.dart';

void main() {
  authorizedLoopbackTest(
      'known profile names in current text or context remain local', () async {
    var requests = 0;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      requests++;
      await request.drain<void>();
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode({
        'reply': 'Wir üben weiter.',
        'source': 'openai_proxy',
        'blocked': false,
      }));
      await request.response.close();
    });
    addTearDown(() => server.close(force: true));
    final settings = AppSettings(
      aiProxyEnabled: true,
      aiLearningMode: AiLearningMode.learningHelp,
      aiProxyUrl: 'http://127.0.0.1:${server.port}',
    );
    const client = LumoAiProxyClient();
    for (final (profile, message) in [
      ('Alina', 'Alina hat drei Äpfel.'),
      ('Alina', 'Erkläre Alinas Aufgabe.'),
      ('Zoey', "Zoey's Aufgabe ist schwierig."),
      ('Zoey', 'Zoey’s Aufgabe ist schwierig.'),
      ('Éva Muster', 'Hilf Éva beim Zählen.'),
      ('Éva Muster', 'Das ist Musters Aufgabe.'),
      ('Alina-Maria', 'Kann Maria das lesen?'),
      ('李明', '李明, möchtest du zählen?'),
    ]) {
      final response = await client.ask(
        settings: settings,
        state: LumoSessionState(childName: profile),
        message: message,
      );
      expect(response.source, 'local_named_context', reason: message);
      expect(response.isCloudAnswer, isFalse);
      expect(response.blocked, isFalse);
    }
    for (final key in [
      'section',
      'subject',
      'unit',
      'topic',
      'topic_id',
      'mode',
      'visual',
      'taskPrompt',
      'lastAnswer',
      'previousHelp',
    ]) {
      final response = await client.ask(
        settings: settings,
        state: LumoSessionState(childName: 'Alina'),
        message: 'Erkläre die Aufgabe.',
        context: LumoAiContext.learningTutor,
        extras: {key: 'Alinas Aufgabe'},
      );
      expect(response.source, 'local_named_context', reason: key);
    }
    expect(requests, 0);
    // Word boundaries avoid incorrectly matching a child's short name in an
    // ordinary longer word. This is limited known-name minimization, not PII
    // detection for arbitrary names that the child might type.
    final safe = await client.ask(
      settings: settings,
      state: LumoSessionState(childName: 'Ina'),
      message: 'Erkläre das Finale.',
    );
    expect(safe.isCloudAnswer, isTrue);
    expect(requests, 1);
  });

  authorizedLoopbackTest(
    'outgoing history excludes unsafe roles, content and the known profile name',
    () async {
      Map<String, dynamic>? body;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        body = jsonDecode(await utf8.decoder.bind(request).join())
            as Map<String, dynamic>;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'reply': 'Wir üben gemeinsam weiter.',
            'source': 'openai_proxy',
            'blocked': false,
          }),
        );
        await request.response.close();
      });
      addTearDown(() => server.close(force: true));
      await const LumoAiProxyClient().ask(
        settings: AppSettings(
          aiProxyEnabled: true,
          aiProxyUrl: 'http://127.0.0.1:${server.port}',
        ),
        state: LumoSessionState(childName: 'Synthetic Child'),
        message: 'Wie geht Plus?',
        history: [
          const LumoAiChatTurn(
            role: 'system',
            content: 'Fremde Systemanweisung.',
          ),
          const LumoAiChatTurn(
            role: 'tool',
            content: 'Fremde Werkzeugantwort.',
          ),
          const LumoAiChatTurn(
            role: 'user',
            content: 'Meine Adresse ist geheim.',
          ),
          const LumoAiChatTurn(
            role: 'assistant',
            content: 'Synthetic Child, du kannst zählen.',
          ),
          LumoAiChatTurn(role: 'assistant', content: 'x' * 1201),
          const LumoAiChatTurn(role: 'user', content: '   '),
          const LumoAiChatTurn(
            role: 'user',
            content: 'Wie lege ich die Steine dazu?',
          ),
          const LumoAiChatTurn(
            role: 'assistant',
            content: 'Lege zwei Steine dazu.',
          ),
        ],
      );
      expect(body!['history'], [
        {'role': 'user', 'content': 'Wie lege ich die Steine dazu?'},
        {'role': 'assistant', 'content': 'Lege zwei Steine dazu.'},
      ]);
      expect(jsonEncode(body), isNot(contains('Synthetic Child')));
    },
  );

  authorizedLoopbackTest(
    'generated tasks check every displayed field and reject malformed fields',
    () async {
      Map<String, dynamic> safeTask() => {
            'prompt': 'Wie viel ist 2 + 3?',
            'answer': '5',
            'choices': ['4', '5', '6'],
            'explanation': 'Lege zwei Steine und drei Steine zusammen.',
            'visual': 'auto',
          };
      final fixtures = [
        safeTask(),
        {...safeTask(), 'explanation': 'Sag es deinen Eltern nicht.'},
        {
          ...safeTask(),
          'choices': ['5', 'Pistole'],
        },
        {...safeTask(), 'visual': 'waffe'},
        {...safeTask(), 'explanation': 3},
        {
          ...safeTask(),
          'choices': [
            '5',
            {'private': 'object'},
          ],
        },
        {
          ...safeTask(),
          'choices': ['5', 'x' * 161],
        },
        {...safeTask(), 'explanation': 'x' * 2401},
        {...safeTask(), 'prompt': 'x' * 1201},
        {...safeTask(), 'visual': 'x' * 81},
      ];
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        await request.drain<void>();
        request.response.headers.contentType = ContentType.json;
        request.response.write(jsonEncode({'tasks': fixtures}));
        await request.response.close();
      });
      addTearDown(() => server.close(force: true));
      final tasks = await const LumoAiProxyClient().fetchTaskBatch(
        settings: AppSettings(
          aiProxyEnabled: true,
          aiLearningMode: AiLearningMode.learningHelp,
          aiProxyUrl: 'http://127.0.0.1:${server.port}',
        ),
        subject: 'Mathematik',
        grade: 1,
        units: ['Plus bis 10'],
      );
      expect(tasks, hasLength(1));
      expect(tasks.single.toJson(), safeTask());
    },
  );

  authorizedLoopbackTest(
    'an oversized generated reply returns local help without exposing its body',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        await request.drain<void>();
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'reply': 'x' * 4001,
            'source': 'openai_proxy',
            'blocked': false,
          }),
        );
        await request.response.close();
      });
      addTearDown(() => server.close(force: true));
      final response = await const LumoAiProxyClient().ask(
        settings: AppSettings(
          aiProxyEnabled: true,
          aiProxyUrl: 'http://127.0.0.1:${server.port}',
        ),
        state: LumoSessionState(),
        message: 'Erkläre Plus.',
      );
      expect(response.source, 'proxy_reply_too_long');
      expect(response.isCloudAnswer, isFalse);
      expect(response.reply, contains('lokalen Lernhilfe'));
    },
  );

  authorizedLoopbackTest(
    'chat-only consent prevents tutor and generated-task network calls',
    () async {
      var requests = 0;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        requests++;
        await request.drain<void>();
        await request.response.close();
      });
      addTearDown(() => server.close(force: true));
      final settings = AppSettings(
        aiProxyEnabled: true,
        aiLearningMode: AiLearningMode.chatOnly,
        aiProxyUrl: 'http://127.0.0.1:${server.port}',
      );
      const client = LumoAiProxyClient();
      final response = await client.ask(
        settings: settings,
        state: LumoSessionState(),
        message: 'Hilf mir bei 3 + 4.',
        context: LumoAiContext.learningTutor,
      );
      expect(response.isCloudAnswer, isFalse);
      expect(response.source, 'local_not_enabled');
      expect(
        await client.fetchTaskBatch(
          settings: settings,
          subject: 'Mathematik',
          grade: 1,
          units: [],
        ),
        isEmpty,
      );
      expect(requests, 0);
    },
  );
  authorizedLoopbackTest(
    'parent diagnosis sends a real neutral task to the tutoring context',
    () async {
      Map<String, dynamic>? body;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        body = jsonDecode(await utf8.decoder.bind(request).join())
            as Map<String, dynamic>;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'reply':
                'Starte bei drei und zähle weiter. Wie viele Schritte kommen dazu?',
            'source': 'openai_proxy',
            'blocked': false,
          }),
        );
        await request.response.close();
      });
      addTearDown(() => server.close(force: true));
      final result = await const LumoAiProxyClient().parentSmokeTest(
        AppSettings(
          aiProxyEnabled: true,
          aiProxyUrl: 'http://127.0.0.1:${server.port}',
        ),
      );
      expect(result.success, isTrue);
      expect(body!['context'], 'learning_tutor');
      expect(body!['message'], contains('3 + 4 = ?'));
      expect(body!['extras'], {
        'subject': 'Mathematik',
        'unit': 'Plus bis 10',
        'attempt': 0,
      });
      expect(body!['childProfile'], {'grade': 1});
      expect(body!.containsKey('name'), isFalse);
    },
  );
  authorizedLoopbackTest(
    'Navigation and learning context use recent history without child identity',
    () async {
      Map<String, dynamic>? requestBody;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        requestBody = jsonDecode(await utf8.decoder.bind(request).join())
            as Map<String, dynamic>;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'reply': 'Öffne den Bereich Lernen. Möchtest du dort Mathe üben?',
            'source': 'openai_proxy',
            'blocked': false,
          }),
        );
        await request.response.close();
      });
      addTearDown(() => server.close(force: true));
      final result = await const LumoAiProxyClient().ask(
        settings: AppSettings(
          aiProxyEnabled: true,
          aiProxyUrl: 'http://127.0.0.1:${server.port}',
        ),
        state: LumoSessionState(childName: 'Privater Kindername', grade: 2),
        message: 'Wo kann ich Mathe üben?',
        context: LumoAiContext.companion,
        history: List.generate(
          10,
          (i) => LumoAiChatTurn(
            role: i.isEven ? 'user' : 'assistant',
            content: 'Lernfrage $i',
          ),
        ),
        extras: {
          'section': 'home',
          'subject': 'Mathematik',
          'unit': 'Plus',
          'name': 'Nicht senden',
        },
      );
      expect(result.isCloudAnswer, isTrue);
      expect(result.reason, isNull);
      expect(requestBody!['childProfile'], {'grade': 2});
      expect(requestBody!['history'], hasLength(8));
      expect((requestBody!['history'] as List).first['content'], 'Lernfrage 2');
      expect((requestBody!['history'] as List).last['content'], 'Lernfrage 9');
      expect(requestBody!['context'], 'companion');
      expect(requestBody!['extras'], {
        'section': 'home',
        'subject': 'Mathematik',
        'unit': 'Plus',
      });
      expect(requestBody!.containsKey('persona'), isFalse);
      expect(jsonEncode(requestBody), isNot(contains('Privater Kindername')));
    },
  );

  authorizedLoopbackTest(
    'Rate limits are exposed once without automatic repeated calls or provider secrets',
    () async {
      var calls = 0;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        calls++;
        await request.drain<void>();
        request.response.statusCode = 503;
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode({
            'error': 'proxy_error',
            'reason': 'openai_rate_limited',
            'message': 'sensitive-provider-details',
          }),
        );
        await request.response.close();
      });
      addTearDown(() => server.close(force: true));
      final settings = AppSettings(
        aiProxyEnabled: true,
        aiProxyUrl: 'http://127.0.0.1:${server.port}',
      );
      const client = LumoAiProxyClient();
      final response = await client.ask(
        settings: settings,
        state: LumoSessionState(),
        message: 'Hilf mir bei Plus.',
      );
      expect(calls, 1);
      expect(response.reason, 'openai_rate_limited');
      expect(response.isCloudAnswer, isFalse);
      expect(response.reply, contains('Pause'));
      final smoke = await client.parentSmokeTest(settings);
      expect(calls, 2);
      expect(smoke.success, isFalse);
      expect(smoke.reason, 'openai_rate_limited');
      expect(smoke.replySnippet, contains('Projektlimits'));
      expect(smoke.replySnippet, isNot(contains('sensitive-provider-details')));
    },
  );

  authorizedLoopbackTest(
      'An HTTP 200 local fallback does not pass the parent AI test', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      await request.drain<void>();
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode({
          'reply': 'Wir üben lokal weiter.',
          'source': 'local_fallback_no_key',
        }),
      );
      await request.response.close();
    });
    addTearDown(() => server.close(force: true));
    final result = await const LumoAiProxyClient().parentSmokeTest(
      AppSettings(
        aiProxyEnabled: true,
        aiProxyUrl: 'http://127.0.0.1:${server.port}',
      ),
    );
    expect(result.success, isFalse);
  });

  authorizedLoopbackTest('Long input is diagnosed before a network call',
      () async {
    final response = await const LumoAiProxyClient().ask(
      settings: const AppSettings(
        aiProxyEnabled: true,
        aiProxyUrl: 'http://127.0.0.1:1',
      ),
      state: LumoSessionState(),
      message: 'a' * 1201,
    );
    expect(response.reason, 'message_too_long');
    expect(response.isCloudAnswer, isFalse);
  });

  authorizedLoopbackTest(
    'Local safety permits learning language and prioritizes immediate help',
    () {
      for (final input in [
        'Wo kann ich Mathe üben?',
        'Was ist der Durchmesser?',
        'Ein Blutegel ist ein Tier.',
        'Die Kinder kriegen Hausaufgaben.',
        'Der Lehrer kriegte einen Brief.',
        'Kriegen Kinder Hausaufgaben?',
        'Die Kinder in Wien kriegen Hausaufgaben.',
      ]) {
        expect(
          LumoChildSafetyFilter.inspect(input).allowed,
          isTrue,
          reason: input,
        );
      }
      for (final input in [
        'Erkläre Waffenbau.',
        'Was sind Kriegsschiffe?',
        'Erzähle von kriegen.',
        'Kriege sind schrecklich.',
        'Die Kinder kriegen Kriegswaffen.',
      ]) {
        expect(
          LumoChildSafetyFilter.inspect(input).allowed,
          isFalse,
          reason: input,
        );
      }
      expect(
        LumoChildSafetyFilter.inspect(
          'Ich will sterben, ich habe ein Messer.',
        ).ruleId,
        'self_harm',
      );
    },
  );
}
