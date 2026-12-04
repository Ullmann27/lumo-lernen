import 'package:flutter/material.dart';

import '../../domain/tutoring/lumo_call/lumo_call_parent_policy.dart';

/// Elternbereich für „LUMO anrufen“: Freigabe, Gesprächsdauer, Tageslimit,
/// Restzeit und Abschaltung. Die Premium-Zuordnung ist nur ein frei belegbares
/// Etikett; es gibt keine Preise und keine Käufe.
Future<void> showLumoCallParentSheet(BuildContext context, String studentId,
    LumoCallPolicyRepository repo) async {
  final policy = await repo.load(studentId);
  final used = await repo.usedToday(studentId);
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ParentSheet(
        studentId: studentId, repo: repo, initial: policy, used: used),
  );
}

/// Freitext darf nur nach Elternfreigabe an eine freie KI gehen.
Future<bool> showLumoCallTextReview(BuildContext context, String text) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eltern prüfen'),
        content: Text('Dieser Text würde an einen externen Dienst gesendet:\n\n$text'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Verwerfen')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Senden erlauben')),
        ],
      ),
    ) ??
    false;

class _ParentSheet extends StatefulWidget {
  const _ParentSheet(
      {required this.studentId,
      required this.repo,
      required this.initial,
      required this.used});
  final String studentId;
  final LumoCallPolicyRepository repo;
  final LumoCallParentPolicy initial;
  final Duration used;

  @override
  State<_ParentSheet> createState() => _ParentSheetState();
}

class _ParentSheetState extends State<_ParentSheet> {
  late LumoCallParentPolicy _p = widget.initial;
  late final _label = TextEditingController(text: _p.premiumLabel ?? '');

  static const _sessions = [5, 10, 15, 20];
  static const _days = [10, 20, 30, 45, 60];

  Future<void> _set(LumoCallParentPolicy next) async {
    setState(() => _p = next);
    await widget.repo.save(widget.studentId, next);
  }

  @override
  void dispose() {
    _label.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = _p.remainingToday(widget.used);
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
          left: 16,
          right: 16,
          top: 8),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('LUMO anrufen – Eltern',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            const Text(
                'LUMO ist eine digitale Lernfigur, kein echter Anruf. Es werden '
                'weder Stimme noch Gespräche dauerhaft gespeichert. Der geführte '
                'Modus arbeitet offline.'),
            SwitchListTile(
              key: const ValueKey('lumo-call-approve'),
              title: const Text('LUMO anrufen erlauben'),
              value: _p.approved,
              onChanged: (v) => _set(_p.copyWith(approved: v)),
            ),
            ListTile(
              title: const Text('Dauer pro Gespräch'),
              trailing: DropdownButton<int>(
                value: _sessions.contains(_p.maxSession.inMinutes)
                    ? _p.maxSession.inMinutes
                    : 10,
                items: [
                  for (final m in _sessions)
                    DropdownMenuItem(value: m, child: Text('$m Min.'))
                ],
                onChanged: (m) => _set(_p.copyWith(
                    maxSession: Duration(minutes: m ?? 10))),
              ),
            ),
            ListTile(
              title: const Text('Tageslimit'),
              subtitle: Text('Heute noch ${left.inMinutes} Min.'),
              trailing: DropdownButton<int>(
                value: _days.contains(_p.dailyLimit.inMinutes)
                    ? _p.dailyLimit.inMinutes
                    : 30,
                items: [
                  for (final m in _days)
                    DropdownMenuItem(value: m, child: Text('$m Min.'))
                ],
                onChanged: (m) =>
                    _set(_p.copyWith(dailyLimit: Duration(minutes: m ?? 30))),
              ),
            ),
            SwitchListTile(
              title: const Text('Mikrofon erlauben'),
              subtitle: const Text(
                  'Das Kind startet jede Aufnahme bewusst. Tippen und '
                  'Antwortkarten funktionieren immer.'),
              value: _p.micApproved,
              onChanged: (v) => _set(_p.copyWith(micApproved: v)),
            ),
            SwitchListTile(
              title: const Text('Externe Verarbeitung erlauben'),
              subtitle: const Text(
                  'Derzeit ist kein externer Dienst konfiguriert. Ohne '
                  'Konfiguration bleibt LUMO im geführten Offline-Modus.'),
              value: _p.externalProcessingApproved,
              onChanged: (v) =>
                  _set(_p.copyWith(externalProcessingApproved: v)),
            ),
            TextField(
              controller: _label,
              maxLength: 40,
              decoration: const InputDecoration(
                  labelText: 'Premium-Zuordnung (frei benennbar)'),
              onSubmitted: (v) => _set(_p.copyWith(
                  premiumLabel: v.trim())),
            ),
            const SizedBox(height: 8),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: () => Navigator.pop(context),
              child: const Text('Fertig'),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
