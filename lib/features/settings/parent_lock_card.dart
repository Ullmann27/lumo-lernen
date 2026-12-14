import 'package:flutter/material.dart';

import '../../core/parent_lock.dart';
import '../../widgets/parent_lock_dialog.dart';

/// Der Schalter im Elternbereich: Eltern sperren den Bereich freiwillig mit
/// einer eigenen PIN ab. Ausschalten und Ändern verlangen die bisherige PIN.
class ParentLockCard extends StatefulWidget {
  const ParentLockCard({super.key, this.lock});

  final ParentLock? lock;

  @override
  State<ParentLockCard> createState() => _ParentLockCardState();
}

class _ParentLockCardState extends State<ParentLockCard> {
  late final ParentLock _lock = widget.lock ?? ParentLock.instance;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _lock.refresh();
  }

  Future<void> _run(Future<void> Function() step) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await step();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _switch(bool on) => _run(() async {
        if (on) {
          await ParentLockSetupDialog.show(context, lock: _lock);
        } else if (await ParentLockDialog.open(context,
            lock: _lock, action: 'Sperre ausschalten')) {
          await _lock.disable();
        }
      });

  Future<void> _change() => _run(() async {
        if (await ParentLockDialog.open(context,
                lock: _lock, action: 'Weiter') &&
            mounted) {
          await ParentLockSetupDialog.show(context, lock: _lock);
        }
      });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _lock,
        builder: (context, _) {
          final notice = _lock.releasedNotice;
          return Card(
            key: const ValueKey('parent-lock-card'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Elternbereich absperren',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  const Text(
                      'Ohne Sperre öffnet der Elternbereich direkt. Mit einer '
                      'eigenen PIN kann dein Kind hier nichts verstellen.'),
                  if (notice != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline_rounded),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Die Sperre wurde am '
                              '${parentLockTimeText(notice)} nach 24 Stunden '
                              'Wartezeit aufgehoben, weil „PIN vergessen“ '
                              'gewählt wurde.',
                              key: const ValueKey('parent-lock-notice'),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Hinweis schließen',
                            constraints: const BoxConstraints(
                                minWidth: 48, minHeight: 48),
                            onPressed: _lock.clearNotice,
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                    ),
                  SwitchListTile.adaptive(
                    key: const ValueKey('parent-lock-switch'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Mit PIN absperren'),
                    subtitle: Text(_lock.enabled
                        ? 'Ein: Beim Öffnen wird die PIN verlangt.'
                        : 'Aus: Der Elternbereich ist offen.'),
                    value: _lock.enabled,
                    onChanged: _busy ? null : _switch,
                  ),
                  if (_lock.enabled)
                    OutlinedButton.icon(
                      key: const ValueKey('parent-lock-change'),
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48)),
                      onPressed: _busy ? null : _change,
                      icon: const Icon(Icons.password_rounded),
                      label: const Text('PIN ändern'),
                    ),
                ],
              ),
            ),
          );
        },
      );
}
