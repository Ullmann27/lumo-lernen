import 'dart:async';

import 'lumo_verified_balance.dart';

/// Ein Kauf, wie ihn der Store (Google Play Billing) an die App meldet.
/// Das Token wird nur an den eigenen Server weitergegeben, nie gespeichert
/// oder geloggt.
class LumoStorePurchase {
  const LumoStorePurchase({
    required this.productId,
    required this.purchaseToken,
    required this.pending,
  });
  final String productId;
  final String purchaseToken;
  final bool pending;

  @override
  String toString() => 'LumoStorePurchase($productId, pending: $pending)';
}

/// Schnittstelle zum Store. Die native Play-Billing-Anbindung (z. B. Paket
/// `in_app_purchase`) ist in dieser App-Version NICHT eingebaut; siehe
/// docs/qa/2026-12-08-lumo-anruf-kauf-minutenkonto.md.
abstract interface class LumoCallStoreAdapter {
  /// false, wenn kein Store verfügbar ist (Sideload, kein Play, Testbuild).
  Future<bool> isAvailable();

  /// Startet den Play-Kaufdialog. [obfuscatedAccountId] kommt vom Server und
  /// verknüpft den Kauf mit dem Elternkonto (BillingFlowParams).
  Future<void> launchPurchase(String productId, String obfuscatedAccountId);

  /// Kaufmeldungen (neu, ausstehend, abgeschlossen).
  Stream<List<LumoStorePurchase>> get purchaseUpdates;

  /// Noch nicht verbrauchte Käufe (queryPurchasesAsync), z. B. nach Absturz.
  Future<List<LumoStorePurchase>> unconsumedPurchases();
}

/// Standard dieser Version: kein Store angeschlossen → kein Kauf möglich.
class LumoUnavailableStoreAdapter implements LumoCallStoreAdapter {
  const LumoUnavailableStoreAdapter();
  @override
  Future<bool> isAvailable() async => false;
  @override
  Future<void> launchPurchase(String productId, String obfuscatedAccountId) =>
      Future.error(const LumoBillingException('store_unavailable'));
  @override
  Stream<List<LumoStorePurchase>> get purchaseUpdates =>
      const Stream<List<LumoStorePurchase>>.empty();
  @override
  Future<List<LumoStorePurchase>> unconsumedPurchases() async => const [];
}

/// Verbindet Store-Meldungen mit der Serverprüfung. Gutschreiben und
/// Verbrauchen erledigt ausschließlich der Server; die App meldet nur.
class LumoCallPurchaseCoordinator {
  LumoCallPurchaseCoordinator({required this.store, required this.service});

  final LumoCallStoreAdapter store;
  final LumoBalanceService service;
  final _results = StreamController<LumoPurchaseOutcome>.broadcast();
  final _errors = StreamController<LumoBillingException>.broadcast();
  final _inFlight = <String>{};
  StreamSubscription<List<LumoStorePurchase>>? _sub;

  Stream<LumoPurchaseOutcome> get results => _results.stream;
  Stream<LumoBillingException> get errors => _errors.stream;

  /// Abonniert Store-Meldungen und meldet unverbrauchte Käufe erneut
  /// (wiederholbare Verarbeitung nach Ausfall zwischen Gutschrift und consume).
  Future<void> start() async {
    _sub ??= store.purchaseUpdates.listen(_handle);
    if (await store.isAvailable()) {
      await _handle(await store.unconsumedPurchases());
    }
  }

  Future<void> buy(LumoCallProduct product) async {
    if (!await store.isAvailable()) {
      throw const LumoBillingException('store_unavailable');
    }
    final account = await service.account();
    if (!account.products.any((p) => p.productId == product.productId)) {
      throw const LumoBillingException('unknown_product');
    }
    await store.launchPurchase(product.productId, account.obfuscatedAccountId);
  }

  Future<void> _handle(List<LumoStorePurchase> purchases) async {
    for (final p in purchases) {
      // Ausstehende Käufe werden trotzdem gemeldet: der Server antwortet
      // "pending" und schreibt nichts gut.
      if (!_inFlight.add(p.purchaseToken)) continue;
      try {
        _results.add(await service.verify(p.productId, p.purchaseToken));
      } on LumoBillingException catch (e) {
        _errors.add(e);
      } catch (_) {
        _errors.add(const LumoBillingException('verify_failed'));
      } finally {
        _inFlight.remove(p.purchaseToken);
      }
    }
  }

  Future<void> dispose() async {
    await _sub?.cancel();
    await _results.close();
    await _errors.close();
  }
}
