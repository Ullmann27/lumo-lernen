import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Serverseitig bestätigtes Minutenkonto eines Elternkontos (Bot 1).
/// JSON-Vertrag: /tmp/lumo-anruf-20261208/SCHNITTSTELLEN.md bzw.
/// docs/qa/2026-12-08-lumo-anruf-kauf-minutenkonto.md.
/// Die App erzeugt hier nie selbst Guthaben; alle Werte kommen vom Server.
class LumoVerifiedBalance {
  const LumoVerifiedBalance({
    required this.availableSeconds,
    required this.reservedSeconds,
    required this.purchasedSeconds,
    required this.usedSeconds,
    required this.refundedSeconds,
    required this.correctionSeconds,
    required this.debtSeconds,
    required this.asOf,
  });

  final int availableSeconds;
  final int reservedSeconds;
  final int purchasedSeconds;
  final int usedSeconds;
  final int refundedSeconds;
  final int correctionSeconds;
  final int debtSeconds;
  final DateTime asOf;

  Duration get available => Duration(seconds: availableSeconds);

  static int _int(Map<String, Object?> json, String key) {
    final v = json[key];
    if (v is int && v >= -360000000 && v <= 360000000) return v;
    throw const FormatException('Ungültiges Minutenkonto');
  }

  /// Wirft [FormatException], wenn die Antwort nicht verifiziert ist.
  factory LumoVerifiedBalance.fromJson(Map<String, Object?> json) {
    if (json['accountVerified'] != true || json['source'] != 'server') {
      throw const FormatException('Minutenkonto nicht bestätigt');
    }
    final asOf = DateTime.tryParse('${json['asOf']}');
    if (asOf == null) throw const FormatException('Zeitpunkt fehlt');
    final b = LumoVerifiedBalance(
      availableSeconds: _int(json, 'availableSeconds'),
      reservedSeconds: _int(json, 'reservedSeconds'),
      purchasedSeconds: _int(json, 'purchasedSeconds'),
      usedSeconds: _int(json, 'usedSeconds'),
      refundedSeconds: _int(json, 'refundedSeconds'),
      correctionSeconds: _int(json, 'correctionSeconds'),
      debtSeconds: _int(json, 'debtSeconds'),
      asOf: asOf,
    );
    if (b.availableSeconds < 0 ||
        b.reservedSeconds < 0 ||
        b.purchasedSeconds < 0 ||
        b.usedSeconds < 0 ||
        b.refundedSeconds < 0 ||
        b.debtSeconds < 0) {
      throw const FormatException('Ungültiges Minutenkonto');
    }
    return b;
  }
}

enum LumoLedgerKind { purchase, usage, refund, correction }

class LumoLedgerEntry {
  const LumoLedgerEntry({
    required this.kind,
    required this.seconds,
    required this.at,
    this.productId,
  });
  final LumoLedgerKind kind;
  final int seconds;
  final DateTime at;
  final String? productId;

  static LumoLedgerEntry? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final kind = LumoLedgerKind.values
        .where((k) => k.name == raw['kind'])
        .firstOrNull;
    final seconds = raw['seconds'];
    final at = DateTime.tryParse('${raw['at']}');
    if (kind == null || seconds is! int || at == null) return null;
    final product = raw['productId'];
    return LumoLedgerEntry(
      kind: kind,
      seconds: seconds,
      at: at,
      productId: product is String ? product : null,
    );
  }
}

enum LumoPurchaseResult { credited, alreadyCredited, pending, canceled, rejected }

class LumoPurchaseOutcome {
  const LumoPurchaseOutcome({
    required this.result,
    required this.creditedSeconds,
    required this.consumed,
    required this.balance,
  });
  final LumoPurchaseResult result;
  final int creditedSeconds;
  final bool consumed;
  final LumoVerifiedBalance balance;

  static LumoPurchaseResult _result(Object? raw) => switch (raw) {
        'credited' => LumoPurchaseResult.credited,
        'already_credited' => LumoPurchaseResult.alreadyCredited,
        'pending' => LumoPurchaseResult.pending,
        'canceled' => LumoPurchaseResult.canceled,
        'rejected' => LumoPurchaseResult.rejected,
        _ => throw const FormatException('Unbekanntes Kaufergebnis'),
      };

  factory LumoPurchaseOutcome.fromJson(Map<String, Object?> json) {
    final balance = json['balance'];
    final credited = json['creditedSeconds'];
    if (balance is! Map<String, Object?> || credited is! int || credited < 0) {
      throw const FormatException('Unvollständige Kaufantwort');
    }
    return LumoPurchaseOutcome(
      result: _result(json['result']),
      creditedSeconds: credited,
      consumed: json['consumed'] == true,
      balance: LumoVerifiedBalance.fromJson(balance),
    );
  }
}

class LumoCallProduct {
  const LumoCallProduct(this.productId, this.seconds);
  final String productId;
  final int seconds;
  int get minutes => seconds ~/ 60;
}

class LumoBillingAccount {
  const LumoBillingAccount({
    required this.obfuscatedAccountId,
    required this.products,
  });
  final String obfuscatedAccountId;
  final List<LumoCallProduct> products;
}

/// Fehler des Minutenkontos mit Servercode (z. B. `account_mismatch`).
class LumoBillingException implements Exception {
  const LumoBillingException(this.code, [this.status = 0]);
  final String code;
  final int status;

  /// Verständlicher Text für Eltern (de-AT).
  String get parentMessage => switch (code) {
        'billing_not_configured' =>
          'Das Minutenkonto ist in dieser App-Version noch nicht verbunden.',
        'parent_authorization_required' =>
          'Bitte melde dich im Elternbereich erneut an.',
        'account_mismatch' || 'purchase_owned_by_other_account' =>
          'Dieser Kauf gehört zu einem anderen Elternkonto.',
        'play_unavailable' =>
          'Google Play ist gerade nicht erreichbar. Der Kauf ist nicht '
              'verloren, wir prüfen ihn beim nächsten Öffnen erneut.',
        'test_purchase_not_allowed' =>
          'Testkäufe werden in dieser Version nicht gutgeschrieben.',
        _ => 'Das Minutenkonto konnte gerade nicht geprüft werden.',
      };

  @override
  String toString() => 'LumoBillingException($code)';
}

abstract interface class LumoBalanceService {
  Future<LumoBillingAccount> account();
  Future<LumoVerifiedBalance> balance();
  Future<List<LumoLedgerEntry>> history({int limit = 50});
  Future<LumoPurchaseOutcome> verify(String productId, String purchaseToken);
}

/// Liefert den bestehenden Seam `LumoCallScreen.readVerifiedMinutes`.
/// Die Profilkennung des Kindes wird NICHT an den Server geschickt.
/// Jeder Fehler → null (fail-closed, Start bleibt gesperrt).
Future<Duration?> Function(String profileId) readVerifiedMinutesFrom(
  LumoBalanceService service,
) =>
    (_) async {
      try {
        return (await service.balance()).available;
      } catch (_) {
        return null;
      }
    };

/// HTTP-Anbindung an den Lumo-Server (`server/lumo-ai-proxy`).
/// [parentToken] liefert ein kurzlebiges Eltern-Token des bestehenden
/// Identitätsdienstes; es wird nie gespeichert oder geloggt.
class HttpLumoBalanceService implements LumoBalanceService {
  HttpLumoBalanceService({
    required Uri baseUri,
    required Future<String?> Function() parentToken,
    HttpClient Function()? clientFactory,
    this.timeout = const Duration(seconds: 12),
  })  : _base = baseUri,
        _token = parentToken,
        _client = clientFactory ?? HttpClient.new {
    if (baseUri.scheme != 'https' &&
        !(baseUri.scheme == 'http' &&
            (baseUri.host == '127.0.0.1' || baseUri.host == 'localhost'))) {
      throw ArgumentError('Minutenkonto nur über HTTPS');
    }
  }

  final Uri _base;
  final Future<String?> Function() _token;
  final HttpClient Function() _client;
  final Duration timeout;

  Future<Map<String, Object?>> _send(
    String method,
    String path, {
    Map<String, Object?>? body,
    Map<String, String>? query,
  }) async {
    final token = await _token();
    if (token == null || token.isEmpty) {
      throw const LumoBillingException('parent_authorization_required', 401);
    }
    final client = _client();
    try {
      final uri = _base.replace(
        path: '${_base.path.replaceAll(RegExp(r'/$'), '')}$path',
        queryParameters: query,
      );
      final req = await client.openUrl(method, uri).timeout(timeout);
      req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      req.headers.contentType = ContentType.json;
      if (body != null) req.write(jsonEncode(body));
      final res = await req.close().timeout(timeout);
      final text = await res.transform(utf8.decoder).join().timeout(timeout);
      Object? decoded;
      try {
        decoded = jsonDecode(text);
      } on FormatException {
        decoded = null;
      }
      if (res.statusCode != 200) {
        final code = decoded is Map && decoded['error'] is String
            ? decoded['error'] as String
            : 'http_${res.statusCode}';
        throw LumoBillingException(code, res.statusCode);
      }
      if (decoded is! Map<String, Object?>) {
        throw const LumoBillingException('invalid_response');
      }
      return decoded;
    } on TimeoutException {
      throw const LumoBillingException('timeout');
    } on SocketException {
      throw const LumoBillingException('offline');
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<LumoBillingAccount> account() async {
    final json = await _send('GET', '/v1/billing/account');
    final id = json['obfuscatedAccountId'];
    final raw = json['products'];
    if (id is! String || !RegExp(r'^[0-9a-f]{64}$').hasMatch(id) || raw is! List) {
      throw const LumoBillingException('invalid_response');
    }
    final products = <LumoCallProduct>[
      for (final p in raw)
        if (p is Map && p['productId'] is String && p['seconds'] is int)
          LumoCallProduct(p['productId'] as String, p['seconds'] as int),
    ];
    return LumoBillingAccount(obfuscatedAccountId: id, products: products);
  }

  @override
  Future<LumoVerifiedBalance> balance() async =>
      LumoVerifiedBalance.fromJson(await _send('GET', '/v1/balance'));

  @override
  Future<List<LumoLedgerEntry>> history({int limit = 50}) async {
    final json = await _send(
      'GET',
      '/v1/balance/history',
      query: {'limit': '${limit.clamp(1, 200)}'},
    );
    final raw = json['entries'];
    if (raw is! List) throw const LumoBillingException('invalid_response');
    return raw
        .map(LumoLedgerEntry.tryParse)
        .whereType<LumoLedgerEntry>()
        .toList(growable: false);
  }

  @override
  Future<LumoPurchaseOutcome> verify(
    String productId,
    String purchaseToken,
  ) async =>
      LumoPurchaseOutcome.fromJson(
        await _send(
          'POST',
          '/v1/purchases/verify',
          body: {'productId': productId, 'purchaseToken': purchaseToken},
        ),
      );
}
