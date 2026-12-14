import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' show BytesBuilder;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/tutoring/lumo_call/lumo_call_safety.dart';

enum LumoCallDemoQuestion {
  dayNight('Warum wird es nachts dunkel?'),
  waterCycle('Wie kommt Wasser vom Meer in die Wolken?'),
  tensBridge('Wie hilft mir die Zehn beim Rechnen von 8 plus 5?');

  const LumoCallDemoQuestion(this.text);
  final String text;
}

/// Local purchase simulation. No store receipt or production entitlement is
/// created. This class has no production factory without both build flags.
class LumoCallInternalPremium {
  const LumoCallInternalPremium._();

  @visibleForTesting
  const LumoCallInternalPremium.forTesting() : this._();

  static const _enabled = bool.fromEnvironment('LUMO_INTERNAL_PREMIUM_TEST') &&
      bool.fromEnvironment('LUMO_SIDE_BY_SIDE');
  static const grant = Duration(minutes: 60);

  static LumoCallInternalPremium? forBuild() =>
      _enabled && !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? const LumoCallInternalPremium._()
          : null;

  static Future<void> _tail = Future<void>.value();

  static Future<T> _ledger<T>(Future<T> Function() access) {
    final request = _tail.then((_) => access());
    _tail = request.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return request;
  }

  // Null = no simulated receipt, zero = a used-up receipt. One value, not
  // separate credit/receipt writes, makes repeated purchase taps idempotent.
  String _key(String profile) => 'lumo_call_internal_test_seconds_v1_$profile';

  Future<Duration?> balance(String profile) => _ledger(() async {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getInt(_key(profile));
        if (raw == null) return null;
        if (raw < 0 || raw > grant.inSeconds) {
          throw StateError('Invalid internal LUMO balance.');
        }
        return Duration(seconds: raw);
      });

  Future<void> simulatePurchase(String profile) => _ledger(() async {
        final prefs = await SharedPreferences.getInstance();
        final key = _key(profile);
        if (prefs.containsKey(key)) return;
        if (!await prefs.setInt(key, grant.inSeconds)) {
          await prefs.reload();
          throw StateError('Could not store the internal receipt.');
        }
      });

  Future<Duration?> debit(String profile, Duration elapsed) =>
      _ledger(() async {
        final prefs = await SharedPreferences.getInstance();
        final key = _key(profile);
        final raw = prefs.getInt(key);
        if (raw == null) return null;
        if (raw < 0 || raw > grant.inSeconds || elapsed.isNegative) {
          throw StateError('Invalid internal LUMO usage.');
        }
        final next = (raw - elapsed.inSeconds).clamp(0, raw).toInt();
        if (raw != next && !await prefs.setInt(key, next)) {
          await prefs.reload();
          throw StateError('Could not store the internal usage.');
        }
        return Duration(seconds: next);
      });
}

enum LumoCallQaStage { checkingServer, waitingForReply }

enum LumoCallQaOutcome {
  reply,
  shortenedReply,
  serverUnavailable,
  providerUnavailable,
  timeout,
  invalidResponse,
  blocked,
  tooLong,
  unsafe,
  cancelled,
}

typedef LumoCallQaResult = ({LumoCallQaOutcome outcome, String? text});

/// Owns one explicitly approved, cancellable adult QA operation. Only the
/// fixed authored fixture is sent. A health GET never carries profile data.
class LumoCallInternalAiRequest {
  LumoCallInternalAiRequest._(this._origin, this._openClient, this._retryDelay);

  static final _originForBuild = Uri.https('lumo-ai-proxy.onrender.com');
  static const _healthTimeout = Duration(seconds: 16);
  static const _replyTimeout = Duration(seconds: 24);
  static const _totalTimeout = Duration(seconds: 78);
  static const _maxHealthAttempts = 3;
  static const _maxResponseBytes = 8192;
  static const _maxDisplayChars = 240;
  static final _links = RegExp(r'https?://|www\.', caseSensitive: false);

  final Uri _origin;
  final HttpClient Function() _openClient;
  final Duration _retryDelay;
  final _cancelled = Completer<LumoCallQaResult>();
  HttpClient? _active;
  bool _closed = false;
  bool _started = false;

  static HttpClient _directClient() => HttpClient()
    ..connectionTimeout = const Duration(seconds: 8)
    ..findProxy = (_) => 'DIRECT';

  static LumoCallInternalAiRequest? forBuild() {
    if (LumoCallInternalPremium.forBuild() == null) return null;
    return LumoCallInternalAiRequest._(
      _originForBuild,
      _directClient,
      const Duration(seconds: 1),
    );
  }

  @visibleForTesting
  factory LumoCallInternalAiRequest.forLoopbackTest(Uri origin) {
    var assertionsEnabled = false;
    assert(() {
      assertionsEnabled = true;
      return true;
    }());
    if (!assertionsEnabled ||
        origin.scheme != 'http' ||
        !const {'127.0.0.1', '::1'}.contains(origin.host) ||
        origin.userInfo.isNotEmpty ||
        (origin.path.isNotEmpty && origin.path != '/') ||
        origin.hasQuery ||
        origin.hasFragment) {
      throw ArgumentError('QA transport fixtures require local loopback.');
    }
    return LumoCallInternalAiRequest._(origin, _directClient, Duration.zero);
  }

  @visibleForTesting
  static Map<String, Object> demoBody(LumoCallDemoQuestion question) => {
        'message': question.text,
        'history': const [],
      };

  static LumoCallQaResult _result(LumoCallQaOutcome outcome, [String? text]) =>
      (outcome: outcome, text: text);

  Future<LumoCallQaResult> ask(
    LumoCallDemoQuestion question, {
    ValueChanged<LumoCallQaStage>? onStage,
  }) async {
    if (_closed || _started) return _result(LumoCallQaOutcome.cancelled);
    _started = true;
    try {
      return await Future.any([
        _run(question, onStage),
        _cancelled.future,
      ]).timeout(_totalTimeout,
          onTimeout: () => _result(LumoCallQaOutcome.timeout));
    } finally {
      close();
    }
  }

  Future<LumoCallQaResult> _run(
    LumoCallDemoQuestion question,
    ValueChanged<LumoCallQaStage>? onStage,
  ) async {
    onStage?.call(LumoCallQaStage.checkingServer);
    var failure = LumoCallQaOutcome.serverUnavailable;
    for (var attempt = 0; attempt < _maxHealthAttempts && !_closed; attempt++) {
      final health = await _exchange('/health', _healthTimeout);
      if (_closed) return _result(LumoCallQaOutcome.cancelled);
      if (health.status == HttpStatus.ok && health.failure == null) {
        final data = _jsonObject(health.body);
        if (data?['ok'] != true ||
            data?['service'] != 'lumo-ai-proxy' ||
            data?['openAiConfigured'] is! bool) {
          return _result(LumoCallQaOutcome.invalidResponse);
        }
        if (data!['openAiConfigured'] != true) {
          return _result(LumoCallQaOutcome.providerUnavailable);
        }
        // Configured is not proof of OpenAI availability. The single POST
        // below still has to deliver a valid, safe, provider-marked answer.
        onStage?.call(LumoCallQaStage.waitingForReply);
        if (_closed) return _result(LumoCallQaOutcome.cancelled);
        final chat =
            await _exchange('/chat', _replyTimeout, question: question);
        if (_closed) return _result(LumoCallQaOutcome.cancelled);
        if (chat.failure != null) return _result(chat.failure!);
        return chat.status == HttpStatus.ok
            ? _inspectReply(chat.body)
            : _result(_isTemporarilyUnavailable(chat.status)
                ? LumoCallQaOutcome.serverUnavailable
                : LumoCallQaOutcome.providerUnavailable);
      }
      failure = health.failure ?? LumoCallQaOutcome.serverUnavailable;
      if (failure == LumoCallQaOutcome.invalidResponse ||
          failure == LumoCallQaOutcome.tooLong ||
          (health.status != null &&
              !_isTemporarilyUnavailable(health.status))) {
        return _result(failure);
      }
      if (attempt + 1 < _maxHealthAttempts && _retryDelay > Duration.zero) {
        final delay = Completer<void>();
        final timer = Timer(_retryDelay * (attempt + 1), delay.complete);
        await Future.any([delay.future, _cancelled.future.then<void>((_) {})]);
        timer.cancel();
      }
    }
    return _result(_closed ? LumoCallQaOutcome.cancelled : failure);
  }

  static bool _isTemporarilyUnavailable(int? status) => const {
        HttpStatus.badGateway,
        HttpStatus.serviceUnavailable,
        HttpStatus.gatewayTimeout,
      }.contains(status);

  Future<({int? status, String? body, LumoCallQaOutcome? failure})> _exchange(
    String path,
    Duration limit, {
    LumoCallDemoQuestion? question,
  }) async {
    if (_closed)
      return (status: null, body: null, failure: LumoCallQaOutcome.cancelled);
    final client = _openClient();
    _active = client;
    try {
      return await _read(client, _origin.resolve(path), question)
          .timeout(limit);
    } on TimeoutException {
      return (status: null, body: null, failure: LumoCallQaOutcome.timeout);
    } on FormatException {
      return (
        status: null,
        body: null,
        failure: LumoCallQaOutcome.invalidResponse
      );
    } on Exception {
      return (
        status: null,
        body: null,
        failure: LumoCallQaOutcome.serverUnavailable
      );
    } finally {
      if (identical(_active, client)) _active = null;
      // Also abort a partial response or a timed-out readiness attempt. A
      // separate client means a slow GET can't outlive and race the next GET.
      client.close(force: true);
    }
  }

  Future<({int? status, String? body, LumoCallQaOutcome? failure})> _read(
    HttpClient client,
    Uri endpoint,
    LumoCallDemoQuestion? question,
  ) async {
    final request = question == null
        ? await client.getUrl(endpoint)
        : await client.postUrl(endpoint);
    if (_closed) {
      request.abort();
      return (status: null, body: null, failure: LumoCallQaOutcome.cancelled);
    }
    request.followRedirects = false;
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    if (question != null) {
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode(demoBody(question)));
    }
    final response = await request.close();
    final status = response.statusCode;
    if (status != HttpStatus.ok)
      return (status: status, body: null, failure: null);
    if (response.headers.contentType?.mimeType != 'application/json') {
      return (
        status: status,
        body: null,
        failure: LumoCallQaOutcome.invalidResponse
      );
    }
    if (response.contentLength > _maxResponseBytes) {
      return (status: status, body: null, failure: LumoCallQaOutcome.tooLong);
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response) {
      if (_closed)
        return (
          status: status,
          body: null,
          failure: LumoCallQaOutcome.cancelled
        );
      if (bytes.length + chunk.length > _maxResponseBytes) {
        return (status: status, body: null, failure: LumoCallQaOutcome.tooLong);
      }
      bytes.add(chunk);
    }
    return (
      status: status,
      body: utf8.decode(bytes.takeBytes()),
      failure: null
    );
  }

  static Map<String, dynamic>? _jsonObject(String? body) {
    if (body == null) return null;
    try {
      final data = jsonDecode(body);
      return data is Map<String, dynamic> ? data : null;
    } on FormatException {
      return null;
    }
  }

  static bool _safe(String text) =>
      LumoCallSafety.redirectProviderReply(text) == null && !_links.hasMatch(text);

  static LumoCallQaResult _inspectReply(String? body) {
    final data = _jsonObject(body);
    if (data == null || data['source'] is! String || data['blocked'] is! bool) {
      return _result(LumoCallQaOutcome.invalidResponse);
    }
    if (data['blocked'] == true) return _result(LumoCallQaOutcome.blocked);
    if (data['source'] != 'openai_proxy' ||
        data['reason'] != null ||
        data['error'] != null) {
      return _result(LumoCallQaOutcome.providerUnavailable);
    }
    final value = data['reply'];
    if (value is! String || value.trim().isEmpty) {
      return _result(LumoCallQaOutcome.invalidResponse);
    }
    final text = value.trim();
    if (text.length > LumoCallSafety.maxProviderReplyChars) {
      return _result(LumoCallQaOutcome.tooLong);
    }
    // Check the entire original, including any suffix that won't be shown.
    if (!_safe(text)) return _result(LumoCallQaOutcome.unsafe);
    if (text.length <= _maxDisplayChars) {
      return _result(LumoCallQaOutcome.reply, text);
    }
    // Leave the display ceiling in place. Never cut words or show the
    // beginning of a sentence that has not ended within the ceiling.
    var end = 0;
    for (final punctuation in RegExp(r'[.!?](?=\s|$)').allMatches(text)) {
      if (punctuation.end > _maxDisplayChars) break;
      end = punctuation.end;
    }
    final excerpt = text.substring(0, end).trim();
    if (excerpt.isEmpty || !_safe(excerpt)) {
      return _result(LumoCallQaOutcome.tooLong);
    }
    return _result(LumoCallQaOutcome.shortenedReply, excerpt);
  }

  @visibleForTesting
  static String? verifiedReply(String body) => _inspectReply(body).text;

  void close() {
    if (_closed) return;
    _closed = true;
    _active?.close(force: true);
    _active = null;
    _cancelled.complete(_result(LumoCallQaOutcome.cancelled));
  }
}
