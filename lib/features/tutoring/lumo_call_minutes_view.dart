import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/billing/lumo_call_store_adapter.dart';
import '../../core/billing/lumo_verified_balance.dart';

/// „Minuten für LUMO anrufen“ im Elternbereich: Restzeit, Käufe, Verbrauch,
/// Rückerstattungen und Korrekturen in einfachem Deutsch. Alle Zahlen kommen
/// vom Server; ohne Serverbestätigung wird nichts als Guthaben gezeigt.
Future<void> showLumoCallMinutesSheet(
  BuildContext context, {
  required LumoBalanceService service,
  required LumoCallPurchaseCoordinator coordinator,
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: LumoCallMinutesView(service: service, coordinator: coordinator),
      ),
    );

String lumoMinutesText(int seconds) {
  final s = seconds.abs();
  final m = s ~/ 60;
  final r = s % 60;
  if (m == 0) return '$r Sekunden';
  final minutes = m == 1 ? '1 Minute' : '$m Minuten';
  return r == 0 ? minutes : '$minutes $r Sekunden';
}

String _date(DateTime t) {
  final l = t.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(l.day)}.${two(l.month)}.${l.year}, ${two(l.hour)}:${two(l.minute)}';
}

String lumoLedgerLine(LumoLedgerEntry e) => switch (e.kind) {
      LumoLedgerKind.purchase => 'Gekauft: ${lumoMinutesText(e.seconds)}',
      LumoLedgerKind.usage => 'Gespräch mit LUMO: ${lumoMinutesText(e.seconds)}',
      LumoLedgerKind.refund =>
        'Rückerstattet über Google Play: ${lumoMinutesText(e.seconds)} abgezogen',
      LumoLedgerKind.correction => e.seconds >= 0
          ? 'Korrektur: ${lumoMinutesText(e.seconds)} gutgeschrieben'
          : 'Korrektur: ${lumoMinutesText(e.seconds)} abgezogen',
    };

String lumoPurchaseMessage(LumoPurchaseOutcome o) => switch (o.result) {
      LumoPurchaseResult.credited =>
        'Danke! ${lumoMinutesText(o.creditedSeconds)} sind gutgeschrieben.',
      LumoPurchaseResult.alreadyCredited =>
        'Dieser Kauf ist schon gutgeschrieben. Es wurde nichts doppelt verrechnet.',
      LumoPurchaseResult.pending =>
        'Die Zahlung ist noch offen. Die Minuten kommen, sobald Google Play '
            'die Zahlung bestätigt.',
      LumoPurchaseResult.canceled =>
        'Der Kauf wurde abgebrochen. Es wurden keine Minuten gutgeschrieben.',
      LumoPurchaseResult.rejected =>
        'Google Play hat den Kauf nicht bestätigt. Es wurden keine Minuten '
            'gutgeschrieben.',
    };

class LumoCallMinutesView extends StatefulWidget {
  const LumoCallMinutesView({
    super.key,
    required this.service,
    required this.coordinator,
  });
  final LumoBalanceService service;
  final LumoCallPurchaseCoordinator coordinator;

  @override
  State<LumoCallMinutesView> createState() => _LumoCallMinutesViewState();
}

class _LumoCallMinutesViewState extends State<LumoCallMinutesView> {
  LumoVerifiedBalance? _balance;
  List<LumoLedgerEntry> _history = const [];
  List<LumoCallProduct> _products = const [];
  bool _storeAvailable = false;
  bool _loading = true;
  bool _buying = false;
  String? _message;
  String? _error;
  final _subs = <StreamSubscription<Object>>[];

  @override
  void initState() {
    super.initState();
    _subs.add(widget.coordinator.results.listen((o) {
      if (!mounted) return;
      setState(() {
        _message = lumoPurchaseMessage(o);
        _balance = o.balance;
        _buying = false;
      });
      unawaited(_load(quiet: true));
    }));
    _subs.add(widget.coordinator.errors.listen((e) {
      if (!mounted) return;
      setState(() {
        _error = e.parentMessage;
        _buying = false;
      });
    }));
    unawaited(_load());
  }

  @override
  void dispose() {
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    super.dispose();
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet) setState(() => _loading = true);
    try {
      final account = await widget.service.account();
      final balance = await widget.service.balance();
      final history = await widget.service.history(limit: 30);
      final store = await widget.coordinator.store.isAvailable();
      if (!mounted) return;
      setState(() {
        _products = account.products;
        _balance = balance;
        _history = history;
        _storeAvailable = store;
        _loading = false;
        if (!quiet) _error = null;
      });
    } on LumoBillingException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _balance = null;
        _error = e.parentMessage;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _balance = null;
        _error = const LumoBillingException('unknown').parentMessage;
      });
    }
  }

  Future<void> _buy(LumoCallProduct p) async {
    setState(() {
      _buying = true;
      _message = null;
      _error = null;
    });
    try {
      await widget.coordinator.buy(p);
    } on LumoBillingException catch (e) {
      if (mounted) {
        setState(() {
          _buying = false;
          _error = e.code == 'store_unavailable'
              ? 'Kaufen geht nur in der Google-Play-Version der App.'
              : e.parentMessage;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final b = _balance;
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Minuten für LUMO anrufen', style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Die Minuten gehören zu deinem Elternkonto und bleiben auch nach '
              'einer Neuinstallation oder auf einem neuen Gerät erhalten. '
              'Gezählt wird nur, solange das Gespräch wirklich läuft.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (b != null) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Noch übrig: ${lumoMinutesText(b.availableSeconds)}',
                        key: const Key('lumo-minutes-available'),
                        style: theme.textTheme.titleMedium,
                      ),
                      if (b.reservedSeconds > 0)
                        Text('Gerade im Gespräch reserviert: '
                            '${lumoMinutesText(b.reservedSeconds)}'),
                      Text('Insgesamt gekauft: ${lumoMinutesText(b.purchasedSeconds)}'),
                      Text('Schon verbraucht: ${lumoMinutesText(b.usedSeconds)}'),
                      if (b.refundedSeconds > 0)
                        Text('Rückerstattet: ${lumoMinutesText(b.refundedSeconds)}'),
                      if (b.correctionSeconds != 0)
                        Text('Korrekturen: ${b.correctionSeconds > 0 ? '+' : '−'}'
                            '${lumoMinutesText(b.correctionSeconds)}'),
                      if (b.debtSeconds > 0)
                        Text(
                          'Nach einer Rückerstattung waren '
                          '${lumoMinutesText(b.debtSeconds)} schon verbraucht. '
                          'Sie werden mit dem nächsten Kauf verrechnet.',
                        ),
                    ],
                  ),
                ),
              ),
            ],
            if (_message != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_message!, key: const Key('lumo-minutes-message')),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _error!,
                  key: const Key('lumo-minutes-error'),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            const SizedBox(height: 12),
            for (final p in _products)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FilledButton(
                  key: Key('lumo-buy-${p.productId}'),
                  onPressed: _storeAvailable && !_buying ? () => _buy(p) : null,
                  child: Text('${p.minutes} Minuten kaufen'),
                ),
              ),
            if (!_loading && !_storeAvailable && _products.isNotEmpty)
              const Text(
                'Kaufen geht nur in der Google-Play-Version der App.',
                key: Key('lumo-minutes-store-missing'),
              ),
            if (_history.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Verlauf', style: theme.textTheme.titleMedium),
              for (final e in _history)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(lumoLedgerLine(e)),
                  subtitle: Text(_date(e.at)),
                ),
            ],
            TextButton(
              onPressed: _loading ? null : () => _load(),
              child: const Text('Neu laden'),
            ),
          ],
        ),
      ),
    );
  }
}
