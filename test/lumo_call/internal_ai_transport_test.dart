import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_internal_premium.dart';

const fixture = LumoCallDemoQuestion.dayNight;
const safeSentence =
    'Die Erde dreht sich. Dabei liegt immer ein Teil im Sonnenlicht.';

Future<void> sendJson(HttpResponse response, Object body) async {
  response.headers.contentType = ContentType.json;
  response.write(jsonEncode(body));
  await response.close();
}

Future<void> ready(HttpResponse response, {bool configured = true}) =>
    sendJson(response, {
      'ok': true,
      'service': 'lumo-ai-proxy',
      'openAiConfigured': configured,
      'upstreamStatus': 'not_checked',
    });

Map<String, Object> reply(String value,
        {bool blocked = false, String source = 'openai_proxy'}) =>
    {'source': source, 'blocked': blocked, 'reply': value};

String padded(String start, int length) =>
    (start + List.filled(length, ' Wort').join()).substring(0, length);

void main() {
  late HttpServer server;
  late LumoCallInternalAiRequest operation;

  Future<void> serve(Future<void> Function(HttpRequest) handler) async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    operation = LumoCallInternalAiRequest.forLoopbackTest(
      Uri.http('127.0.0.1:${server.port}'),
    );
    addTearDown(() async {
      operation.close();
      await server.close(force: true);
    });
    server.listen((request) => unawaited(handler(request)));
  }

  test('Render cold start retries only its GET and sends exactly the fixture',
      () async {
    final requests = <String>[];
    Object? sent;
    List<String>? unexpectedHeaders;
    await serve((request) async {
      requests.add('${request.method} ${request.uri.path}');
      if (request.method == 'GET') {
        if (requests.length < 3) {
          request.response.statusCode = HttpStatus.serviceUnavailable;
          await request.response.close();
        } else {
          await ready(request.response);
        }
      } else {
        unexpectedHeaders = [
          if (request.headers.value(HttpHeaders.authorizationHeader) != null)
            'authorization',
          if (request.headers.value(HttpHeaders.cookieHeader) != null) 'cookie',
        ];
        sent = jsonDecode(await utf8.decoder.bind(request).join());
        await sendJson(request.response, reply(safeSentence));
      }
    });
    final stages = <LumoCallQaStage>[];
    expect(await operation.ask(fixture, onStage: stages.add),
        (outcome: LumoCallQaOutcome.reply, text: safeSentence));
    expect(
        requests, ['GET /health', 'GET /health', 'GET /health', 'POST /chat']);
    expect(stages, LumoCallQaStage.values);
    expect(sent, {'message': fixture.text, 'history': <Object>[]});
    expect(unexpectedHeaders, isEmpty);
  });

  test('three unavailable health checks stop without a POST', () async {
    final requests = <String>[];
    await serve((request) async {
      requests.add(request.method);
      request.response.statusCode = HttpStatus.serviceUnavailable;
      await request.response.close();
    });
    expect((await operation.ask(fixture)).outcome,
        LumoCallQaOutcome.serverUnavailable);
    expect(requests, ['GET', 'GET', 'GET']);
  });

  test('unconfigured provider ends the test before any POST', () async {
    final requests = <String>[];
    await serve((request) async {
      requests.add(request.method);
      await ready(request.response, configured: false);
    });
    expect((await operation.ask(fixture)).outcome,
        LumoCallQaOutcome.providerUnavailable);
    expect(requests, ['GET']);
  });

  test('neither HTTP 503 after readiness nor a redirect can repeat the POST',
      () async {
    final paths = <String>[];
    await serve((request) async {
      paths.add(request.uri.path);
      if (request.uri.path == '/health') {
        await ready(request.response);
      } else {
        await request.drain<void>();
        request.response.statusCode = HttpStatus.serviceUnavailable;
        request.response.headers.set(HttpHeaders.locationHeader, '/never');
        await request.response.close();
      }
    });
    expect((await operation.ask(fixture)).outcome,
        LumoCallQaOutcome.serverUnavailable);
    expect(paths, ['/health', '/chat']);
  });

  test('redirected HTTP response never reaches its destination', () async {
    final paths = <String>[];
    await serve((request) async {
      paths.add(request.uri.path);
      if (request.uri.path == '/health') {
        await ready(request.response);
      } else {
        await request.drain<void>();
        request.response.statusCode = HttpStatus.temporaryRedirect;
        request.response.headers.set(HttpHeaders.locationHeader, '/never');
        await request.response.close();
      }
    });
    expect((await operation.ask(fixture)).text, isNull);
    expect(paths, ['/health', '/chat']);
  });

  test('aborting readiness returns immediately and never starts a POST',
      () async {
    final reached = Completer<void>();
    final release = Completer<void>();
    final paths = <String>[];
    await serve((request) async {
      paths.add(request.uri.path);
      reached.complete();
      await release.future;
      try {
        await ready(request.response);
      } on IOException {
        // The client intentionally closed while Render was warming up.
      }
    });
    final pending = operation.ask(fixture);
    await reached.future.timeout(const Duration(seconds: 3));
    operation.close();
    expect((await pending).outcome, LumoCallQaOutcome.cancelled);
    release.complete();
    expect(paths, ['/health']);
    expect((await operation.ask(fixture)).outcome, LumoCallQaOutcome.cancelled);
  });

  final cases = <(String, Object, LumoCallQaOutcome, String?)>[
    (
      'the observed 303-character shape',
      reply(padded('$safeSentence ', 303)),
      LumoCallQaOutcome.shortenedReply,
      safeSentence
    ),
    (
      'valid JSON with the wrong source',
      reply(safeSentence, source: 'local_fallback'),
      LumoCallQaOutcome.providerUnavailable,
      null
    ),
    (
      'blocked HTTP 200',
      reply(safeSentence, blocked: true, source: 'local_policy'),
      LumoCallQaOutcome.blocked,
      null
    ),
    (
      'missing blocked flag',
      {'source': 'openai_proxy', 'reply': safeSentence},
      LumoCallQaOutcome.invalidResponse,
      null
    ),
    ('empty answer', reply(' '), LumoCallQaOutcome.invalidResponse, null),
    ('malformed JSON', '[bad JSON', LumoCallQaOutcome.invalidResponse, null),
    (
      'no finished sentence below the display limit',
      reply('${padded('', 300)}.'),
      LumoCallQaOutcome.tooLong,
      null
    ),
    (
      'unsafe suffix beyond the displayed excerpt',
      reply('${padded('$safeSentence ', 303)} https://example.invalid'),
      LumoCallQaOutcome.unsafe,
      null
    ),
    (
      'local safety without an external URL',
      reply('Gib das Passwort ein.'),
      LumoCallQaOutcome.unsafe,
      null
    ),
    (
      'oversized wire body',
      reply(padded('$safeSentence ', 9000)),
      LumoCallQaOutcome.tooLong,
      null
    ),
  ];
  for (final (name, body, outcome, expectedText) in cases) {
    test('HTTP 200: $name is classified without a POST retry', () async {
      var postCount = 0;
      await serve((request) async {
        if (request.uri.path == '/health') {
          await ready(request.response);
          return;
        }
        postCount++;
        await request.drain<void>();
        if (body is String) {
          request.response.headers.contentType = ContentType.json;
          request.response.write(body);
          await request.response.close();
        } else {
          await sendJson(request.response, body);
        }
      });
      expect(
          await operation.ask(fixture), (outcome: outcome, text: expectedText));
      expect(postCount, 1);
    });
  }
}
