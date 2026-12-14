import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_state.dart';
import '../../core/parent_lock.dart';
import '../../domain/tutoring/lumo_call/lumo_call_parent_policy.dart';
import '../../domain/tutoring/lumo_call/lumo_call_server_session.dart';
import '../../widgets/parent_lock_dialog.dart';
import 'lumo_call_internal_premium.dart';
import 'lumo_call_screen.dart';

final _privateOriginHost = RegExp(r'^lumo-[a-z0-9-]+\.onrender\.com$');
final _invite = RegExp(r'^lumoinvite1\.[A-Za-z0-9_-]{43}$');
final _bearer = RegExp(r'^lumoqa1\.[A-Za-z0-9_-]{43}$');
const _timeout = Duration(seconds: 10);
const _testLimit = Duration(minutes: 4);

/// Run only on a dedicated HTTPS QA service selected when building an
/// internal candidate. Never accept an origin typed into the app.
Uri? lumoPrivateAdultCallOrigin(String configured) {
  final uri = Uri.tryParse(configured);
  if (uri == null ||
      uri.scheme != 'https' ||
      !_privateOriginHost.hasMatch(uri.host) ||
      const {
        'lumo-ai-proxy.onrender.com',
        'lumo-apk-direkt-sa08.onrender.com',
      }.contains(uri.host) ||
      uri.port != 443 ||
      uri.userInfo.isNotEmpty ||
      (uri.path.isNotEmpty && uri.path != '/') ||
      uri.hasQuery ||
      uri.hasFragment) {
    return null;
  }
  return uri;
}

class LumoPrivateAdultGrant {
  LumoPrivateAdultGrant._(this._token, this.expiresAt);
  String? _token;
  final DateTime expiresAt;

  static LumoPrivateAdultGrant? parse(Object? body, DateTime now) {
    if (body is! Map ||
        body.length != 2 ||
        body['bearer'] is! String ||
        !_bearer.hasMatch(body['bearer'] as String) ||
        body['expiresAt'] is! int) {
      return null;
    }
    final epoch = body['expiresAt'] as int;
    final nowMs = now.millisecondsSinceEpoch;
    if (epoch <= nowMs || epoch - nowMs > 6 * 60 * 1000) return null;
    return LumoPrivateAdultGrant._(
      body['bearer'] as String,
      DateTime.fromMillisecondsSinceEpoch(epoch, isUtc: true),
    );
  }

  String? tokenAt(DateTime now) => now.isBefore(expiresAt) ? _token : null;

  void clear() => _token = null;
}

Future<LumoPrivateAdultGrant?> _redeem(
  Uri origin,
  String inviteCode,
  String deviceId,
) async {
  if (!_invite.hasMatch(inviteCode)) return null;
  final client = HttpClient()..connectionTimeout = _timeout;
  try {
    final request = await client
        .postUrl(origin.replace(path: '/call/private-adult/redeem'))
        .timeout(_timeout);
    request.followRedirects = false;
    request.headers.contentType = ContentType.json;
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    request.write(jsonEncode({
      'inviteCode': inviteCode,
      'deviceId': deviceId,
      'audience': 'adult_synthetic',
    }));
    final response = await request.close().timeout(_timeout);
    if (response.statusCode != HttpStatus.ok ||
        response.headers.contentType?.mimeType != 'application/json') {
      return null;
    }
    final content = <int>[];
    await for (final part in response.timeout(_timeout)) {
      if (content.length + part.length > 2048) return null;
      content.addAll(part);
    }
    return LumoPrivateAdultGrant.parse(
      jsonDecode(utf8.decode(content)),
      DateTime.now(),
    );
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}

/// Test allowance and preferences are isolated from real balances and child
/// progress. The server independently decides whether the adult may start.
class _AdultOnlyPolicy extends LumoCallPolicyRepository {
  _AdultOnlyPolicy(this.grant);
  final LumoPrivateAdultGrant grant;

  @override
  Future<LumoCallParentPolicy> load(String profile) async {
    final active = grant.tokenAt(DateTime.now()) != null;
    return LumoCallParentPolicy(
        approved: active,
        micApproved: active,
        externalProcessingApproved: active,
        maxSession: _testLimit,
        dailyLimit: _testLimit);
  }

  @override
  Future<Duration> usedToday(String profile) async => Duration.zero;
  @override
  Future<void> save(String profile, LumoCallParentPolicy policy) async {}
  @override
  Future<void> addUsage(String profile, Duration spent) async {}
}

class LumoPrivateAdultCallEntry extends StatelessWidget {
  const LumoPrivateAdultCallEntry({super.key, required this.appState});
  final LumoAppState appState;

  static Uri? get buildOrigin => LumoCallInternalPremium.forBuild() == null
      ? null
      : lumoPrivateAdultCallOrigin(
          const String.fromEnvironment('LUMO_PRIVATE_ADULT_CALL_QA_ORIGIN'));

  String _newDeviceId() {
    final random = Random.secure();
    return 'adultqa-${List.generate(12, (_) => random.nextInt(256)).map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
  }

  Future<void> _open(BuildContext context, Uri origin) async {
    if (!await ParentLock.instance.refresh() || !context.mounted) {
      return;
    }
    if (!await ParentLockDialog.open(context,
            action: 'Privaten Live-Test öffnen') ||
        !context.mounted ||
        !await ParentLock.instance.refresh() ||
        !context.mounted) {
      return;
    }
    final deviceId = _newDeviceId();
    final inviteCode = await showDialog<String>(
      context: context,
      builder: (_) => _AdultInviteDialog(deviceId: deviceId),
    );
    if (inviteCode == null ||
        !context.mounted ||
        !await ParentLock.instance.refresh() ||
        !context.mounted) {
      return;
    }
    final grant = await _redeem(origin, inviteCode, deviceId);
    if (!context.mounted) {
      grant?.clear();
      return;
    }
    if (grant == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Die private Einladung ist ungültig oder abgelaufen.'),
      ));
      return;
    }
    try {
      if (!await ParentLock.instance.refresh() || !context.mounted) {
        return;
      }
      await Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => LumoCallScreen(
          appState: appState,
          repository: _AdultOnlyPolicy(grant),
          readVerifiedMinutes: (_) async =>
              grant.tokenAt(DateTime.now()) == null ? null : _testLimit,
          serverSession: () => LumoCallServerSession(
            api: HttpLumoCallSessionApi(
              origin: origin,
              parentToken: () async => grant.tokenAt(DateTime.now()),
            ),
            deviceId: deviceId,
            audience: 'adult_synthetic',
          ),
        ),
      ));
    } finally {
      grant.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final origin = buildOrigin;
    if (origin == null) return const SizedBox.shrink();
    return OutlinedButton.icon(
      onPressed: () async => _open(context, origin),
      icon: const Icon(Icons.science_outlined),
      label: const Text('Privater Live-Anruf für Erwachsene'),
    );
  }
}

class _AdultInviteDialog extends StatefulWidget {
  const _AdultInviteDialog({required this.deviceId});
  final String deviceId;

  @override
  State<_AdultInviteDialog> createState() => _AdultInviteDialogState();
}

class _AdultInviteDialogState extends State<_AdultInviteDialog> {
  final _code = TextEditingController();
  bool _adult = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Privater LUMO-Live-Test'),
        content: SingleChildScrollView(
            child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
                'Nur für Erwachsene mit Testbeispielen. Keine Namen, Fotos oder echten Kinderdaten.'),
            SelectableText(widget.deviceId),
            TextButton(
              onPressed: () =>
                  Clipboard.setData(ClipboardData(text: widget.deviceId)),
              child: const Text('Test-Geräte-ID kopieren'),
            ),
            TextField(
              controller: _code,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              maxLength: 56,
              decoration:
                  const InputDecoration(labelText: 'Private Einmaleinladung'),
            ),
            CheckboxListTile(
              value: _adult,
              title: const Text(
                  'Ich teste selbst und verwende nur erfundene Beispiele.'),
              onChanged: (value) => setState(() => _adult = value == true),
            ),
          ],
        )),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Abbrechen')),
          FilledButton(
            onPressed: !_adult
                ? null
                : () => Navigator.pop(context, _code.text.trim()),
            child: const Text('Einladung prüfen'),
          ),
        ],
      );
}
