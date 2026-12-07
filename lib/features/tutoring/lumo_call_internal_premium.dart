import 'dart:async';
import 'dart:convert';
import 'dart:io';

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

  static const _enabled =
      bool.fromEnvironment('LUMO_INTERNAL_PREMIUM_TEST') &&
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

/// Owns one cancellable adult QA request. Only the fixed, authored fixture
/// selected by the adult is serialised. No profile, microphone or chat data.
class LumoCallInternalAiRequest {
  LumoCallInternalAiRequest._(this._http);

  static final _endpoint = Uri.https('lumo-ai-proxy.onrender.com', '/chat');
  static const _timeout = Duration(seconds: 30);
  static const _maxResponseBytes = 8192;

  final HttpClient _http;
  bool _closed = false;

  static LumoCallInternalAiRequest? forBuild() {
    if (LumoCallInternalPremium.forBuild() == null) return null;
    return LumoCallInternalAiRequest._(
      HttpClient()
        ..connectionTimeout = const Duration(seconds: 8)
        ..findProxy = (_) => 'DIRECT',
    );
  }

  @visibleForTesting
  static Map<String, Object> demoBody(LumoCallDemoQuestion question) => {
    'message': question.text,
    'history': const [],
  };

  Future<String?> ask(LumoCallDemoQuestion question) async {
    if (_closed) return null;
    try {
      return await _send(question).timeout(_timeout);
    } on Exception {
      return null;
    } finally {
      close();
    }
  }

  Future<String?> _send(LumoCallDemoQuestion question) async {
    final request = await _http.postUrl(_endpoint);
    request.followRedirects = false;
    request.headers.contentType = ContentType.json;
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    request.write(jsonEncode(demoBody(question)));
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok ||
        response.headers.contentType?.mimeType != 'application/json' ||
        response.contentLength > _maxResponseBytes)
      return null;
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in response) {
      if (bytes.length + chunk.length > _maxResponseBytes) return null;
      bytes.add(chunk);
    }
    return verifiedReply(utf8.decode(bytes.takeBytes()));
  }

  @visibleForTesting
  static String? verifiedReply(String body) {
    try {
      final result = jsonDecode(body);
      if (result is! Map<String, dynamic> ||
          result['source'] != 'openai_proxy' ||
          result['blocked'] != false ||
          result['reply'] is! String)
        return null;
      final reply = (result['reply'] as String).trim();
      if (reply.isEmpty ||
          reply.length > 240 ||
          LumoCallSafety.redirect(reply) != null ||
          RegExp(r'https?://|www\.', caseSensitive: false).hasMatch(reply)) {
        return null;
      }
      return reply;
    } on FormatException {
      return null;
    }
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _http.close(force: true);
  }
}
