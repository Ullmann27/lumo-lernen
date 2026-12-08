import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/billing/lumo_call_store_adapter.dart';
import 'package:lumo_lernen/core/billing/lumo_verified_balance.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_minutes_view.dart';

Map<String, Object?> balanceJson({
  int available = 0,
  int purchased = 0,
  int used = 0,
  int refunded = 0,
  int debt = 0,
  bool verified = true,
}) =>
    {
      'accountVerified': verified,
      'availableSeconds': available,
      'reservedSeconds': 0,
      'purchasedSeconds': purchased,
      'usedSeconds': used,
      'refundedSeconds': refunded,
      'correctionSeconds': 0,
      'debtSeconds': debt,
      'asOf': '2026-12-08T13:00:00.000Z',
      'source': 'server',
    };

const _p30 = LumoCallProduct('lumo_call_minutes_30', 1800);
const _p60 = LumoCallProduct('lumo_call_minutes_60', 3600);

/// Synthetischer Server: 30/60 Minuten, nur PURCHASED wird gutgeschrieben.
class FakeService implements LumoBalanceService {
  int available = 0;
  int purchased = 0;
  final credited = <String>{};
  final states = <String, String>{}; // token → purchased|pending|canceled
  final entries = <LumoLedgerEntry>[];
  int verifyCalls = 0;
  LumoBillingException? fail;

  LumoVerifiedBalance get _b => LumoVerifiedBalance.fromJson(
        balanceJson(available: available, purchased: purchased),
      );

  @override
  Future<LumoBillingAccount> account() async {
    if (fail != null) throw fail!;
    return LumoBillingAccount(
      obfuscatedAccountId: 'a' * 64,
      products: const [_p30, _p60],
    );
  }

  @override
  Future<LumoVerifiedBalance> balance() async {
    if (fail != null) throw fail!;
    return _b;
  }

  @override
  Future<List<LumoLedgerEntry>> history({int limit = 50}) async => entries;

  @override
  Future<LumoPurchaseOutcome> verify(String productId, String token) async {
    verifyCalls++;
    final state = states[token] ?? 'unknown';
    LumoPurchaseResult result;
    var creditedSeconds = 0;
    if (credited.contains(token)) {
      result = LumoPurchaseResult.alreadyCredited;
    } else if (state == 'purchased') {
      creditedSeconds = productId == _p60.productId ? 3600 : 1800;
      credited.add(token);
      available += creditedSeconds;
      purchased += creditedSeconds;
      entries.insert(
        0,
        LumoLedgerEntry(
          kind: LumoLedgerKind.purchase,
          seconds: creditedSeconds,
          at: DateTime.utc(2026, 12, 8, 13),
          productId: productId,
        ),
      );
      result = LumoPurchaseResult.credited;
    } else if (state == 'pending') {
      result = LumoPurchaseResult.pending;
    } else if (state == 'canceled') {
      result = LumoPurchaseResult.canceled;
    } else {
      result = LumoPurchaseResult.rejected;
    }
    return LumoPurchaseOutcome(
      result: result,
      creditedSeconds: creditedSeconds,
      consumed: true,
      balance: _b,
    );
  }
}

class FakeStore implements LumoCallStoreAdapter {
  FakeStore({this.available = true});
  bool available;
  final updates = StreamController<List<LumoStorePurchase>>.broadcast();
  final unconsumed = <LumoStorePurchase>[];
  final launched = <(String, String)>[];

  @override
  Future<bool> isAvailable() async => available;
  @override
  Future<void> launchPurchase(String productId, String account) async =>
      launched.add((productId, account));
  @override
  Stream<List<LumoStorePurchase>> get purchaseUpdates => updates.stream;
  @override
  Future<List<LumoStorePurchase>> unconsumedPurchases() async => unconsumed;
}

LumoStorePurchase _purchase(String token, {String product = 'lumo_call_minutes_30', bool pending = false}) =>
    LumoStorePurchase(productId: product, purchaseToken: token, pending: pending);

class _RealHttp extends HttpOverrides {}

void main() {
  group('LumoVerifiedBalance', () {
    test('nur serverbestätigte, gültige Werte werden angenommen', () {
      expect(
        LumoVerifiedBalance.fromJson(balanceJson(available: 1800)).available,
        const Duration(minutes: 30),
      );
      expect(
        () => LumoVerifiedBalance.fromJson(balanceJson(verified: false)),
        throwsFormatException,
      );
      expect(
        () => LumoVerifiedBalance.fromJson({...balanceJson(), 'availableSeconds': -5}),
        throwsFormatException,
      );
      expect(
        () => LumoVerifiedBalance.fromJson({...balanceJson(), 'source': 'local'}),
        throwsFormatException,
      );
    });

    test('readVerifiedMinutesFrom ist fail-closed', () async {
      final s = FakeService()..available = 300;
      expect(await readVerifiedMinutesFrom(s)('kind-1'), const Duration(minutes: 5));
      s.fail = const LumoBillingException('offline');
      expect(await readVerifiedMinutesFrom(s)('kind-1'), isNull);
    });
  });

  group('LumoCallPurchaseCoordinator', () {
    test('abgeschlossen, ausstehend, storniert, doppelt, 30+60', () async {
      final s = FakeService();
      final store = FakeStore();
      final c = LumoCallPurchaseCoordinator(store: store, service: s);
      final results = <LumoPurchaseResult>[];
      c.results.listen((o) => results.add(o.result));
      await c.start();
      s.states
        ..['t-done-30'] = 'purchased'
        ..['t-done-60'] = 'purchased'
        ..['t-pending'] = 'pending'
        ..['t-cancel'] = 'canceled';
      store.updates.add([
        _purchase('t-done-30'),
        _purchase('t-pending', pending: true),
        _purchase('t-cancel'),
        _purchase('t-done-30'),
        _purchase('t-done-60', product: 'lumo_call_minutes_60'),
        _purchase('t-unknown'),
      ]);
      await pumpEventQueue();
      expect(results, [
        LumoPurchaseResult.credited,
        LumoPurchaseResult.pending,
        LumoPurchaseResult.canceled,
        LumoPurchaseResult.alreadyCredited,
        LumoPurchaseResult.credited,
        LumoPurchaseResult.rejected,
      ]);
      expect(s.available, 5400);
      await c.dispose();
    });

    test('unverbrauchte Käufe werden beim Start erneut gemeldet', () async {
      final s = FakeService()..states['t-crash'] = 'purchased';
      s.credited.add('t-crash');
      s.available = 3600;
      final store = FakeStore()..unconsumed.add(_purchase('t-crash'));
      final c = LumoCallPurchaseCoordinator(store: store, service: s);
      final results = <LumoPurchaseResult>[];
      c.results.listen((o) => results.add(o.result));
      await c.start();
      await pumpEventQueue();
      expect(results, [LumoPurchaseResult.alreadyCredited]);
      expect(s.available, 3600);
      await c.dispose();
    });

    test('Kauf nutzt die obfuskierte Konto-ID vom Server; ohne Store kein Kauf', () async {
      final s = FakeService();
      final store = FakeStore();
      final c = LumoCallPurchaseCoordinator(store: store, service: s);
      await c.buy(_p60);
      expect(store.launched.single, ('lumo_call_minutes_60', 'a' * 64));
      store.available = false;
      await expectLater(c.buy(_p30), throwsA(isA<LumoBillingException>()));
      await c.dispose();
    });
  });

  group('HttpLumoBalanceService', () {
    test('spricht den Serververtrag und meldet Fehlercodes', () => HttpOverrides.runWithHttpOverrides(() async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final seen = <String>[];
      server.listen((req) async {
        seen.add('${req.method} ${req.uri.path} ${req.headers.value('authorization')}');
        final body = await utf8.decoder.bind(req).join();
        Object payload;
        var status = 200;
        switch (req.uri.path) {
          case '/v1/balance':
            payload = balanceJson(available: 1800, purchased: 1800);
          case '/v1/billing/account':
            payload = {
              'obfuscatedAccountId': 'b' * 64,
              'products': [
                {'productId': 'lumo_call_minutes_30', 'seconds': 1800},
              ],
            };
          case '/v1/balance/history':
            payload = {
              'entries': [
                {'id': 1, 'kind': 'purchase', 'seconds': 1800, 'productId': 'lumo_call_minutes_30', 'reason': 'play_verified', 'at': '2026-12-08T13:00:00.000Z'},
                {'kind': 'bogus'},
              ],
            };
          case '/v1/purchases/verify':
            final j = jsonDecode(body) as Map;
            if (j['purchaseToken'] == 'fremd') {
              status = 409;
              payload = {'error': 'account_mismatch'};
            } else {
              payload = {
                'result': 'credited',
                'creditedSeconds': 1800,
                'consumed': true,
                'balance': balanceJson(available: 1800, purchased: 1800),
              };
            }
          default:
            status = 404;
            payload = {'error': 'not_found'};
        }
        req.response
          ..statusCode = status
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(payload));
        await req.response.close();
      });
      final svc = HttpLumoBalanceService(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
        parentToken: () async => 'eltern-token',
      );
      expect((await svc.balance()).availableSeconds, 1800);
      expect((await svc.account()).products.single.minutes, 30);
      expect((await svc.history()).single.kind, LumoLedgerKind.purchase);
      expect((await svc.verify('lumo_call_minutes_30', 'tok-ok')).result, LumoPurchaseResult.credited);
      await expectLater(
        svc.verify('lumo_call_minutes_30', 'fremd'),
        throwsA(isA<LumoBillingException>().having((e) => e.code, 'code', 'account_mismatch')),
      );
      expect(seen.every((l) => l.endsWith('Bearer eltern-token')), isTrue);
      final noToken = HttpLumoBalanceService(
        baseUri: Uri.parse('http://127.0.0.1:${server.port}'),
        parentToken: () async => null,
      );
      await expectLater(noToken.balance(), throwsA(isA<LumoBillingException>()));
      expect(
        () => HttpLumoBalanceService(baseUri: Uri.parse('http://example.com'), parentToken: () async => 'x'),
        throwsArgumentError,
      );
    }, _RealHttp()));
  });

  group('Eltern-Kaufansicht', () {
    testWidgets('zeigt Restzeit, Verlauf und Kaufergebnis in einfachem Deutsch', timeout: const Timeout(Duration(seconds: 60)), (tester) async {
      final s = FakeService()..states['t1'] = 'purchased';
      final store = FakeStore();
      final c = LumoCallPurchaseCoordinator(store: store, service: s);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: LumoCallMinutesView(service: s, coordinator: c)),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Noch übrig: 0 Sekunden'), findsOneWidget);
      expect(find.text('30 Minuten kaufen'), findsOneWidget);
      expect(find.text('60 Minuten kaufen'), findsOneWidget);
      await c.start();
      store.updates.add([_purchase('t1')]);
      await tester.pumpAndSettle();
      expect(find.text('Danke! 30 Minuten sind gutgeschrieben.'), findsOneWidget);
      expect(find.text('Noch übrig: 30 Minuten'), findsOneWidget);
      expect(find.text('Gekauft: 30 Minuten'), findsOneWidget);
      await tester.tap(find.text('60 Minuten kaufen'));
      await tester.pump();
      expect(store.launched.single.$1, 'lumo_call_minutes_60');
      await tester.pumpWidget(const SizedBox());
      unawaited(c.dispose());
    });

    testWidgets('ohne Play-Store und ohne Server: klare Hinweise, kein Guthaben', (tester) async {
      final s = FakeService();
      final store = FakeStore(available: false);
      final c = LumoCallPurchaseCoordinator(store: store, service: s);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: LumoCallMinutesView(service: s, coordinator: c)),
      ));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('lumo-minutes-store-missing')), findsOneWidget);
      final button = tester.widget<FilledButton>(find.byKey(const Key('lumo-buy-lumo_call_minutes_30')));
      expect(button.onPressed, isNull);
      s.fail = const LumoBillingException('billing_not_configured', 503);
      await tester.tap(find.text('Neu laden'));
      await tester.pumpAndSettle();
      expect(find.text('Das Minutenkonto ist in dieser App-Version noch nicht verbunden.'), findsOneWidget);
      expect(find.byKey(const Key('lumo-minutes-available')), findsNothing);
      await tester.pumpWidget(const SizedBox());
      unawaited(c.dispose());
    });

    test('Texte für Verlauf und Rückerstattung', () {
      expect(lumoMinutesText(3600), '60 Minuten');
      expect(lumoMinutesText(61), '1 Minute 1 Sekunden');
      expect(
        lumoLedgerLine(LumoLedgerEntry(kind: LumoLedgerKind.refund, seconds: -3600, at: DateTime.utc(2026))),
        'Rückerstattet über Google Play: 60 Minuten abgezogen',
      );
      expect(
        lumoLedgerLine(LumoLedgerEntry(kind: LumoLedgerKind.usage, seconds: -125, at: DateTime.utc(2026))),
        'Gespräch mit LUMO: 2 Minuten 5 Sekunden',
      );
    });
  });
}
