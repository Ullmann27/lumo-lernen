import 'package:flutter/material.dart';

import '../../domain/tutoring/lumo_call/lumo_call_parent_policy.dart';
import '../../core/billing/lumo_call_store_adapter.dart';
import '../../core/billing/lumo_verified_balance.dart';
import 'lumo_call_internal_premium.dart';
import 'lumo_call_minutes_view.dart';

/// Serverseitiges Minutenkonto (Bot 1). Null, solange kein verifiziertes
/// Elternkonto und kein Lumo-Server-Minutenkonto verbunden sind.
class LumoCallMinutesAccount {
  const LumoCallMinutesAccount({
    required this.service,
    required this.coordinator,
  });
  final LumoBalanceService service;
  final LumoCallPurchaseCoordinator coordinator;
}

/// Vorschau-Paket (Nebeneinander-Installation): Ohne Minutenkonto und ohne
/// Server führt LUMO den Anruf mit dem eingebauten Tutor. Elternfreigabe,
/// Eltern-PIN und Zeitlimits gelten unverändert; es wird nichts gebucht und
/// kein Testguthaben freigeschaltet.
const lumoCallLocalPreviewBuild = bool.fromEnvironment('LUMO_SIDE_BY_SIDE');

const lumoCallNoMinutesService =
    'In dieser App-Version ist kein Minutenkonto verbunden. '
    'Der Premium-Anruf bleibt gesperrt.';

/// Elternbereich für „LUMO anrufen“: Freigabe, Gesprächsdauer, Tageslimit,
/// Restzeit und Abschaltung. Die Freigabe allein ist kein Kaufnachweis.
Future<bool> showLumoCallParentSheet(
  BuildContext context,
  String studentId,
  LumoCallPolicyRepository repo, {
  String? accountMessage,
  LumoCallInternalPremium? internalPremium,
  LumoCallMinutesAccount? minutesAccount,
  bool? localCall,
}) async {
  final policy = await repo.load(studentId);
  final used = await repo.usedToday(studentId);
  final testBalance = await internalPremium?.balance(studentId);
  if (!context.mounted) return false;
  final local = internalPremium == null &&
      minutesAccount == null &&
      (localCall ?? lumoCallLocalPreviewBuild);
  return await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        builder: (_) => _ParentSheet(
          studentId: studentId,
          repo: repo,
          initial: policy,
          used: used,
          accountMessage: local ? null : accountMessage,
          internalPremium: internalPremium,
          testBalance: testBalance,
          minutesAccount: minutesAccount,
          localCall: local,
        ),
      ) ??
      false;
}

/// Freitext darf nur nach Elternfreigabe an eine freie KI gehen.
Future<bool> showLumoCallTextReview(BuildContext context, String text) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eltern prüfen'),
        content: Text(
          'Dieser Text würde an einen externen Dienst gesendet:\n\n$text',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Verwerfen'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Senden erlauben'),
          ),
        ],
      ),
    ) ??
    false;

class _ParentSheet extends StatefulWidget {
  const _ParentSheet({
    required this.studentId,
    required this.repo,
    required this.initial,
    required this.used,
    required this.accountMessage,
    required this.internalPremium,
    required this.testBalance,
    this.minutesAccount,
    this.localCall = false,
  });
  final String studentId;
  final LumoCallPolicyRepository repo;
  final LumoCallParentPolicy initial;
  final Duration used;
  final String? accountMessage;
  final LumoCallInternalPremium? internalPremium;
  final Duration? testBalance;
  final LumoCallMinutesAccount? minutesAccount;
  final bool localCall;

  @override
  State<_ParentSheet> createState() => _ParentSheetState();
}

class _ParentSheetState extends State<_ParentSheet> {
  late LumoCallParentPolicy _p = widget.initial;

  static const _sessions = [5, 10, 15, 20];
  static const _days = [10, 20, 30, 45, 60];

  bool _saving = false;
  bool _saveFailed = false;
  bool _simulatePurchase = false;

  void _set(LumoCallParentPolicy next) => setState(() => _p = next);

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      await widget.repo.save(widget.studentId, _p);
      if (_simulatePurchase) {
        await widget.internalPremium!.simulatePurchase(widget.studentId);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saveFailed = true;
          _saving = false;
        });
      }
      return;
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final left = _p.remainingToday(widget.used);
    return PopScope(
      canPop: !_saving,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
          left: 16,
          right: 16,
          top: 8,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'LUMO anrufen – Eltern',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              const Text(
                'LUMO ist eine digitale Lernfigur, kein echter Anruf. Es werden '
                'weder Stimme noch Gespräche dauerhaft gespeichert. Der geführte '
                'Modus arbeitet offline.',
              ),
              const SizedBox(height: 12),
              if (widget.accountMessage != null)
                Text(
                  widget.accountMessage!,
                  key: const ValueKey('lumo-call-parent-account'),
                ),
              if (widget.internalPremium == null)
                const Text(
                  'Gesprächs- und Tageslimit sind Obergrenzen, '
                  'kein Guthaben. Hier werden keine Minuten gebucht.',
                )
              else ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.science_outlined),
                  title: const Text('Interner Premium-Test'),
                  subtitle: Text(
                    widget.testBalance == null
                        ? '60 Testminuten einmalig pro Profil. Keine Zahlung.'
                        : 'Restguthaben: ${widget.testBalance!.inMinutes} Min. '
                              '${widget.testBalance!.inSeconds % 60} Sek.',
                  ),
                ),
                if (widget.testBalance == null)
                  FilledButton.tonal(
                    key: const ValueKey('lumo-call-simulate-purchase'),
                    onPressed: _saving || _simulatePurchase
                        ? null
                        : () {
                            setState(() {
                              _simulatePurchase = true;
                              _p = _p.copyWith(approved: true);
                            });
                          },
                    child: Text(
                      _simulatePurchase
                          ? 'Testkauf vorgemerkt. Jetzt Fertig wählen.'
                          : 'Testkauf simulieren',
                    ),
                  ),
              ],
              SwitchListTile(
                key: const ValueKey('lumo-call-approve'),
                title: const Text('LUMO anrufen erlauben'),
                value: _p.approved,
                onChanged: _saving
                    ? null
                    : (v) => _set(_p.copyWith(approved: v)),
              ),
              ListTile(
                title: const Text('Limit pro Gespräch'),
                trailing: DropdownButton<int>(
                  value: _sessions.contains(_p.maxSession.inMinutes)
                      ? _p.maxSession.inMinutes
                      : 10,
                  items: [
                    for (final m in _sessions)
                      DropdownMenuItem(value: m, child: Text('$m Min.')),
                  ],
                  onChanged: _saving
                      ? null
                      : (m) => _set(
                          _p.copyWith(maxSession: Duration(minutes: m ?? 10)),
                        ),
                ),
              ),
              ListTile(
                title: const Text('Tageslimit'),
                subtitle: Text('Vom Tageslimit noch ${left.inMinutes} Min.'),
                trailing: DropdownButton<int>(
                  value: _days.contains(_p.dailyLimit.inMinutes)
                      ? _p.dailyLimit.inMinutes
                      : 30,
                  items: [
                    for (final m in _days)
                      DropdownMenuItem(value: m, child: Text('$m Min.')),
                  ],
                  onChanged: _saving
                      ? null
                      : (m) => _set(
                          _p.copyWith(dailyLimit: Duration(minutes: m ?? 30)),
                        ),
                ),
              ),
              SwitchListTile(
                title: const Text('Mikrofon erlauben'),
                subtitle: const Text(
                  'Aufnahme per Taste oder nach einer gesprochenen Frage, '
                  'wenn das Kind im Anruf „Freihändig antworten“ einschaltet. '
                  'Außerhalb des Anrufs bleibt das Mikrofon aus.',
                ),
                value: _p.micApproved,
                onChanged: _saving
                    ? null
                    : (v) => _set(_p.copyWith(micApproved: v)),
              ),
              SwitchListTile(
                key: const ValueKey('lumo-call-parent-online-consent'),
                title: Text(
                  widget.internalPremium == null
                      ? 'Online-KI für Kinder (gesperrt)'
                      : 'OpenAI-Testfragen im Anruf erlauben',
                ),
                subtitle: Text(
                  widget.internalPremium == null
                      ? 'Die geführte Offline-Hilfe bleibt verfügbar.'
                      : 'Nur vorgegebene Erwachsenenfragen nach PIN-Freigabe '
                            'und Einzelbestätigung. Keine eigenen Texte, '
                            'Mikrofon- oder Profildaten.',
                ),
                value: widget.internalPremium != null &&
                    _p.externalProcessingApproved,
                onChanged: _saving || widget.internalPremium == null
                    ? null
                    : (v) => _set(_p.copyWith(externalProcessingApproved: v)),
              ),
              if (widget.internalPremium == null &&
                  widget.minutesAccount != null)
                ListTile(
                  key: const ValueKey('lumo-call-parent-minutes'),
                  leading: const Icon(Icons.timer_outlined),
                  title: const Text('Minuten kaufen und Verlauf'),
                  subtitle: const Text(
                    '30 oder 60 Minuten für LUMO anrufen. Restzeit, Käufe, '
                    'Verbrauch und Korrekturen.',
                  ),
                  onTap: _saving
                      ? null
                      : () => showLumoCallMinutesSheet(
                            context,
                            service: widget.minutesAccount!.service,
                            coordinator: widget.minutesAccount!.coordinator,
                          ),
                )
              else if (widget.localCall)
                const ListTile(
                  key: ValueKey('lumo-call-parent-local-note'),
                  title: Text('Lokaler Anruf in dieser Vorschau'),
                  subtitle: Text(
                    'Nach deiner Freigabe startet das Gespräch mit dem '
                    'eingebauten Tutor: ohne Internet, ohne Buchung. '
                    'Gesprächs- und Tageslimit gelten.',
                  ),
                )
              else if (widget.internalPremium == null)
                const ListTile(
                  title: Text('Premium · gebuchte Nachhilfeminuten'),
                  subtitle: Text(
                    'Die Elternfreigabe ersetzt keine Buchung. '
                    'Ein Gespräch startet erst mit bestätigtem Minutenguthaben.',
                  ),
                ),
              const SizedBox(height: 8),
              if (_saveFailed)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    'Nicht gespeichert. Bitte versuch es noch einmal.',
                  ),
                ),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Speichert …' : 'Fertig'),
              ),
              TextButton(
                onPressed: _saving ? null : () => Navigator.pop(context, false),
                child: const Text('Abbrechen'),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
