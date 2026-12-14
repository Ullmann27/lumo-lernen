import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/parent_lock.dart';

/// Datum und Uhrzeit, wie sie die Hinweise der Elternsperre nennen.
String parentLockTimeText(DateTime at) =>
    '${at.day}.${at.month}. um ${at.hour.toString().padLeft(2, '0')}:'
    '${at.minute.toString().padLeft(2, '0')} Uhr';

InputDecoration _field(String label, String? error) => InputDecoration(
      labelText: label,
      errorText: error,
      errorMaxLines: 3,
      counterText: '',
      border: const OutlineInputBorder(),
    );

final _digitsOnly = [FilteringTextInputFormatter.digitsOnly];
final _tall = FilledButton.styleFrom(minimumSize: const Size(64, 48));
final _tallText = TextButton.styleFrom(minimumSize: const Size(64, 48));

/// Fragt die PIN des Elternbereichs ab. Ist keine Sperre eingerichtet, öffnet
/// der Bereich ohne Rückfrage.
class ParentLockDialog extends StatefulWidget {
  const ParentLockDialog({super.key, required this.lock, required this.action});

  final ParentLock lock;
  final String action;

  /// true, wenn der Elternbereich offen ist.
  static Future<bool> open(
    BuildContext context, {
    ParentLock? lock,
    String action = 'Öffnen',
  }) async {
    final target = lock ?? ParentLock.instance;
    if (!await target.refresh()) return true;
    if (!context.mounted) return false;
    return await showDialog<bool>(
          context: context,
          builder: (_) => ParentLockDialog(lock: target, action: action),
        ) ??
        false;
  }

  @override
  State<ParentLockDialog> createState() => _ParentLockDialogState();
}

class _ParentLockDialogState extends State<ParentLockDialog> {
  final _code = TextEditingController();
  String? _error;
  bool _forgot = false;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final result = await widget.lock.tryOpen(_code.text);
    if (!mounted) return;
    if (result == ParentLockResult.opened) {
      Navigator.of(context).pop(true);
      return;
    }
    _code.clear();
    setState(() {
      _busy = false;
      _error = result == ParentLockResult.paused
          ? 'Zu viele Versuche. Bitte warte '
              '${widget.lock.pauseLeft.inSeconds.clamp(1, 600)} Sekunden.'
          : 'Die PIN stimmt nicht.';
    });
  }

  Future<void> _release() async {
    if (_busy) return;
    setState(() => _busy = true);
    await widget.lock.requestRelease();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final release = widget.lock.releaseAt;
    return AlertDialog(
      scrollable: true,
      icon: const Icon(Icons.lock_rounded, size: 36),
      title: Text(_forgot ? 'PIN vergessen' : 'Elternbereich'),
      content: _forgot
          ? Text(
              release == null
                  ? 'LUMO kann die Sperre nach 24 Stunden von selbst aufheben. '
                      'Alles Gelernte bleibt erhalten. Mit der richtigen PIN '
                      'lässt sich das jederzeit abbrechen.'
                  : 'Die Sperre endet am ${parentLockTimeText(release)}. Danach öffnet '
                      'der Elternbereich wieder ohne PIN. Mit der richtigen PIN '
                      'lässt sich das abbrechen.',
              key: const ValueKey('parent-lock-forgot-text'),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Dieser Bereich ist für Erwachsene. '
                    'Bitte gib die PIN ein.'),
                if (release != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Das Aufheben der Sperre wurde angefordert. Sie endet am '
                    '${parentLockTimeText(release)}. Die richtige PIN bricht das ab.',
                    key: const ValueKey('parent-lock-release-note'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
                const SizedBox(height: 14),
                TextField(
                  key: const ValueKey('parent-lock-field'),
                  controller: _code,
                  autofocus: true,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: _digitsOnly,
                  maxLength: 6,
                  style: const TextStyle(fontSize: 22, letterSpacing: 4),
                  decoration: _field('PIN', _error),
                  onSubmitted: (_) => _submit(),
                ),
                TextButton(
                  key: const ValueKey('parent-lock-forgot'),
                  style: _tallText,
                  onPressed: () => setState(() => _forgot = true),
                  child: const Text('PIN vergessen?'),
                ),
              ],
            ),
      actions: _forgot
          ? [
              TextButton(
                style: _tallText,
                onPressed: () => setState(() => _forgot = false),
                child: const Text('Zurück'),
              ),
              if (release == null)
                FilledButton(
                  key: const ValueKey('parent-lock-release'),
                  style: _tall,
                  onPressed: _busy ? null : _release,
                  child: const Text('In 24 Stunden aufheben'),
                ),
            ]
          : [
              TextButton(
                style: _tallText,
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Abbrechen'),
              ),
              FilledButton(
                key: const ValueKey('parent-lock-open'),
                style: _tall,
                onPressed: _busy ? null : _submit,
                child: Text(widget.action),
              ),
            ],
    );
  }
}

/// Eltern legen hier ihre PIN fest oder ersetzen sie.
class ParentLockSetupDialog extends StatefulWidget {
  const ParentLockSetupDialog({super.key, required this.lock});

  final ParentLock lock;

  /// true, wenn eine PIN gespeichert wurde.
  static Future<bool> show(BuildContext context, {ParentLock? lock}) async =>
      await showDialog<bool>(
        context: context,
        builder: (_) =>
            ParentLockSetupDialog(lock: lock ?? ParentLock.instance),
      ) ??
      false;

  @override
  State<ParentLockSetupDialog> createState() => _ParentLockSetupDialogState();
}

class _ParentLockSetupDialogState extends State<ParentLockSetupDialog> {
  final _code = TextEditingController();
  final _repeat = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy) return;
    final problem = ParentLock.problemWith(_code.text, _repeat.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.lock.enable(_code.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Speichern nicht möglich. Bitte erneut versuchen.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        icon: const Icon(Icons.lock_outline_rounded, size: 36),
        title: const Text('PIN für den Elternbereich'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Wähle 4 bis 6 Ziffern, die dein Kind nicht kennt. '
                'Wenn du die PIN vergisst, hebt LUMO die Sperre erst nach '
                '24 Stunden Wartezeit auf.'),
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('parent-lock-new'),
              controller: _code,
              autofocus: true,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: _digitsOnly,
              maxLength: 6,
              textInputAction: TextInputAction.next,
              decoration: _field('Neue PIN', null),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('parent-lock-repeat'),
              controller: _repeat,
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: _digitsOnly,
              maxLength: 6,
              decoration: _field('PIN wiederholen', _error),
              onSubmitted: (_) => _save(),
            ),
          ],
        ),
        actions: [
          TextButton(
            style: _tallText,
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            key: const ValueKey('parent-lock-save'),
            style: _tall,
            onPressed: _busy ? null : _save,
            child: const Text('Absperren'),
          ),
        ],
      );
}
