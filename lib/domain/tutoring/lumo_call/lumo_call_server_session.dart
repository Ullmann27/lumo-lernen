import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../../../core/lumo_sulafat_client.dart';
import '../../../core/lumo_wav_audio.dart';

/// Serverseitige Sitzung für „LUMO anrufen“ (Bot 2, Schnittstelle in
/// SCHNITTSTELLEN.md „start/stop/status“). Der Server entscheidet über Zeit
/// und Guthaben; die App zeigt nur an und stoppt sofort, wenn der Server ein
/// Ende meldet. Ein lokaler Timer ist nie die Grundlage einer Abbuchung.

/// Sichtbare Zustände des Anrufs.
enum LumoCallLinkPhase {
  connecting,
  connected,
  listening,
  thinking,
  speaking,
  paused,
  reconnecting,
  ending,
  ended,
}

extension LumoCallLinkPhaseWire on LumoCallLinkPhase {
  String get wire => name;
  static LumoCallLinkPhase parse(Object? value) => LumoCallLinkPhase.values
      .firstWhere((p) => p.name == value, orElse: () => LumoCallLinkPhase.ended);
}

/// Antwort `CallSessionStatus` des Servers.
@immutable
class LumoCallServerStatus {
  const LumoCallServerStatus({
    required this.sessionId,
    required this.state,
    required this.phase,
    required this.reservedSeconds,
    required this.billedSeconds,
    required this.remainingSeconds,
    required this.warnAtSeconds,
    this.endReason,
  });

  factory LumoCallServerStatus.fromJson(Map<String, Object?> json) {
    int whole(Object? v) => v is int && v >= 0 ? v : 0;
    final sessionId = json['sessionId'];
    final state = json['state'];
    if (sessionId is! String || state is! String) {
      throw const FormatException('Sitzungsstatus unvollständig');
    }
    return LumoCallServerStatus(
      sessionId: sessionId,
      state: state,
      phase: LumoCallLinkPhaseWire.parse(json['phase']),
      reservedSeconds: whole(json['reservedSeconds']),
      billedSeconds: whole(json['billedSeconds']),
      remainingSeconds: whole(json['remainingSeconds']),
      warnAtSeconds: json['warnAtSeconds'] is int
          ? json['warnAtSeconds']! as int
          : 60,
      endReason: json['endReason'] as String?,
    );
  }

  final String sessionId;
  final String state;
  final LumoCallLinkPhase phase;
  final int reservedSeconds;
  final int billedSeconds;
  final int remainingSeconds;
  final int warnAtSeconds;
  final String? endReason;

  bool get ended => state == 'ended';
  Duration get remaining => Duration(seconds: remainingSeconds);
}

/// Fehler des Anruf-Servers mit kindgerechter Meldung.
class LumoCallServerException implements Exception {
  const LumoCallServerException(this.code, this.message, {this.status});
  final String code;
  final String message;
  final int? status;

  bool get exhausted => code == 'balance_exhausted' || code == 'no_balance';
  bool get ended => code == 'session_ended' || exhausted;

  @override
  String toString() => 'LumoCallServerException($code)';
}

/// Ein Sprachsegment; `cue` synchronisiert Bot 3s Tafel-Aktionen.
typedef LumoCallSpeechSegment = ({int cue, String text});

/// Antwort auf einen KI-Turn. `boardActions` = Feld `actions` aus Bot 3s
/// Hülle `lumo.board.v1` (serverseitig geprüft); die App baut daraus mit
/// `turnId` und `seq` die Hülle und prüft erneut mit Bot 3s Validator.
@immutable
class LumoCallServerTurn {
  const LumoCallServerTurn({
    required this.reply,
    required this.boardActions,
    required this.status,
    this.turnId = '',
    this.seq = 0,
    this.speech = const [],
  });
  final String reply;
  final List<Map<String, Object?>> boardActions;
  final LumoCallServerStatus status;
  final String turnId;
  final int seq;
  final List<LumoCallSpeechSegment> speech;

  /// Zu sprechende Zeilen in Reihenfolge (Original-LUMO-Stimme in der App).
  List<String> get lines => speech.isNotEmpty
      ? [for (final s in speech) s.text]
      : [if (reply.trim().isNotEmpty) reply.trim()];
}

/// Transport zum Anruf-Server. Produktiv: [HttpLumoCallSessionApi]; in Tests
/// ein Mock. Kein Kauf, kein Kinderdatenverkehr in Tests.
abstract interface class LumoCallSessionApi {
  Future<LumoCallServerStatus> start({
    required String deviceId,
    required String clientRequestId,
    required String audience,
    int? maxSeconds,
  });
  Future<LumoCallServerStatus> connected(String sessionId, String deviceId);
  Future<LumoCallServerStatus> fail(String sessionId, String deviceId);
  Future<LumoCallServerStatus> heartbeat(
    String sessionId,
    String deviceId,
    int seq,
    LumoCallLinkPhase phase,
  );
  Future<LumoCallServerTurn> turn(
    String sessionId,
    String deviceId,
    String turnId,
    String text,
  );
  Future<LumoCallServerStatus> stop(
    String sessionId,
    String deviceId, {
    String reason,
  });
}

/// Optional voice channel for a previously accepted adult test turn.
abstract interface class LumoCallSpeechApi {
  Future<Uint8List?> originalFoxAudio(
    String sessionId, String deviceId, String turnId, int cue,
    LumoSpeechCancellation cancellation,
  );
}

/// HTTP-Transport (dart:io). Das Eltern-Token liefert der bestehende
/// Elternkonto-Dienst; es wird nie geloggt oder gespeichert.
class HttpLumoCallSessionApi implements LumoCallSessionApi, LumoCallSpeechApi {
  HttpLumoCallSessionApi({
    required this.origin,
    required this.parentToken,
    HttpClient Function()? openClient,
  }) : _openClient = openClient ?? HttpClient.new;

  final Uri origin;
  final Future<String?> Function() parentToken;
  final HttpClient Function() _openClient;
  static const _timeout = Duration(seconds: 8);
  static const _maxBytes = 16 * 1024;

  @override
  Future<Uint8List?> originalFoxAudio(
    String sessionId, String deviceId, String turnId, int cue,
    LumoSpeechCancellation cancellation,
  ) async {
    if (origin.scheme != 'https' ||
        origin.host.isEmpty ||
        origin.userInfo.isNotEmpty ||
        cancellation.cancelled ||
        cue < 0 ||
        cue > 7 ||
        turnId.isEmpty) {
      return null;
    }
    HttpClient? client;
    try {
      final token = await parentToken().timeout(_timeout);
      if (token == null || token.isEmpty || cancellation.cancelled) return null;
      final scopedClient = _openClient()..connectionTimeout = _timeout;
      client = scopedClient;
      cancellation.attach(() => scopedClient.close(force: true));
      final uri = origin.replace(path: '/call/session/speech', query: '', fragment: '');
      final request = await scopedClient.postUrl(uri).timeout(_timeout);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      request.headers.set(HttpHeaders.acceptHeader, 'audio/wav');
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode({
        'sessionId': sessionId,
        'deviceId': deviceId,
        'turnId': turnId,
        'cue': cue,
      }));
      final response = await request.close().timeout(const Duration(seconds: 14));
      if (response.statusCode != HttpStatus.ok ||
          response.headers.contentType?.mimeType != 'audio/wav' ||
          response.headers.value('x-lumo-voice-id') != 'AVYJxaX5Uon5HKPfdVo9' ||
          response.headers.value('x-lumo-voice-model') != 'eleven_v4' ||
          response.headers.value('x-lumo-voice-locale') != 'de') {
        return null;
      }
      final bytes = BytesBuilder(copy: false);
      const maximum = 960044;
      if (response.contentLength > maximum) return null;
      await for (final part in response.timeout(_timeout)) {
        if (cancellation.cancelled || bytes.length + part.length > maximum) return null;
        bytes.add(part);
      }
      final data = bytes.takeBytes();
      final pcm = LumoWavAudio.parse(data);
      return !cancellation.cancelled &&
              pcm.sampleRate == 24000 &&
              pcm.duration <= const Duration(seconds: 20)
          ? data
          : null;
    } catch (_) {
      // Do not leak credentials, utterances or provider responses.
      return null;
    } finally {
      cancellation.detach();
      client?.close(force: true);
    }
  }

  Future<Map<String, Object?>> _send(
    String method,
    String path,
    Map<String, Object?>? body,
  ) async {
    final token = await parentToken();
    if (token == null || token.isEmpty) {
      throw const LumoCallServerException(
        'parent_authorization_required',
        'Bitte als Elternteil anmelden.',
      );
    }
    final client = _openClient()..connectionTimeout = _timeout;
    try {
      final uri = origin.replace(
        path: path,
        queryParameters: method == 'GET'
            ? body?.map((k, v) => MapEntry(k, '$v'))
            : null,
      );
      final request = await client.openUrl(method, uri).timeout(_timeout);
      request.followRedirects = false;
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (method != 'GET') {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body ?? const {}));
      }
      final response = await request.close().timeout(_timeout);
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in response.timeout(_timeout)) {
        if (bytes.length + chunk.length > _maxBytes) {
          throw const LumoCallServerException(
            'invalid_response',
            'Der Anruf-Server hat ungültig geantwortet.',
          );
        }
        bytes.add(chunk);
      }
      final decoded = jsonDecode(utf8.decode(bytes.takeBytes()));
      if (decoded is! Map<String, Object?>) {
        throw const FormatException('Kein JSON-Objekt');
      }
      if (response.statusCode >= 400) {
        throw LumoCallServerException(
          decoded['error'] as String? ?? 'server_error',
          decoded['message'] as String? ??
              'Der Anruf-Server ist gerade nicht erreichbar.',
          status: response.statusCode,
        );
      }
      return decoded;
    } on LumoCallServerException {
      rethrow;
    } catch (_) {
      throw const LumoCallServerException(
        'network',
        'Die Verbindung zu LUMO ist unterbrochen.',
      );
    } finally {
      client.close(force: true);
    }
  }

  @override
  Future<LumoCallServerStatus> start({
    required String deviceId,
    required String clientRequestId,
    required String audience,
    int? maxSeconds,
  }) async => LumoCallServerStatus.fromJson(
    await _send('POST', '/call/session/start', {
      'deviceId': deviceId,
      'clientRequestId': clientRequestId,
      'audience': audience,
      if (maxSeconds != null) 'maxSeconds': maxSeconds,
    }),
  );

  @override
  Future<LumoCallServerStatus> connected(String sessionId, String deviceId) async =>
      LumoCallServerStatus.fromJson(
        await _send('POST', '/call/session/connected', {
          'sessionId': sessionId,
          'deviceId': deviceId,
        }),
      );

  @override
  Future<LumoCallServerStatus> fail(String sessionId, String deviceId) async =>
      LumoCallServerStatus.fromJson(
        await _send('POST', '/call/session/fail', {
          'sessionId': sessionId,
          'deviceId': deviceId,
          'reason': 'connect_failed',
        }),
      );

  @override
  Future<LumoCallServerStatus> heartbeat(
    String sessionId,
    String deviceId,
    int seq,
    LumoCallLinkPhase phase,
  ) async => LumoCallServerStatus.fromJson(
    await _send('POST', '/call/session/heartbeat', {
      'sessionId': sessionId,
      'deviceId': deviceId,
      'seq': seq,
      'phase': phase.wire,
    }),
  );

  @override
  Future<LumoCallServerTurn> turn(
    String sessionId,
    String deviceId,
    String turnId,
    String text,
  ) async {
    final json = await _send('POST', '/call/session/turn', {
      'sessionId': sessionId,
      'deviceId': deviceId,
      'turnId': turnId,
      'text': text,
    });
    final actions = json['boardActions'];
    final speech = json['speech'];
    return LumoCallServerTurn(
      turnId: json['turnId'] as String? ?? turnId,
      seq: json['seq'] is int ? json['seq']! as int : 0,
      speech: speech is List
          ? [
              for (final seg in speech.whereType<Map>())
                if (seg['text'] is String && seg['cue'] is int)
                  (cue: seg['cue'] as int, text: seg['text'] as String),
            ]
          : const [],
      reply: json['reply'] as String? ?? '',
      boardActions: actions is List
          ? actions.whereType<Map<String, Object?>>().toList(growable: false)
          : const [],
      status: LumoCallServerStatus.fromJson(
        (json['status'] as Map).cast<String, Object?>(),
      ),
    );
  }

  @override
  Future<LumoCallServerStatus> stop(
    String sessionId,
    String deviceId, {
    String reason = 'hangup',
  }) async => LumoCallServerStatus.fromJson(
    await _send('POST', '/call/session/stop', {
      'sessionId': sessionId,
      'deviceId': deviceId,
      'reason': reason,
    }),
  );
}

/// Steuert eine Server-Sitzung aus Sicht der App: Start mit Reservierung,
/// Verbindung, Heartbeat alle 5 s, Restzeit, Turns, Stopp. Meldet ein Ende
/// genau einmal über [onEnded]; danach werden keine Turns mehr geschickt.
class LumoCallServerSession extends ChangeNotifier {
  LumoCallServerSession({
    required this.api,
    required this.deviceId,
    this.audience = 'child',
    this.heartbeatEvery = const Duration(seconds: 5),
    String Function()? newRequestId,
  }) : _newRequestId = newRequestId ?? _randomId;

  final LumoCallSessionApi api;
  final String deviceId;

  /// `child` wird vom Server abgelehnt, solange der Kinder-Cloudbetrieb aus
  /// ist (`child_cloud_disabled`). `adult_synthetic` nur im Testmodus.
  final String audience;
  final Duration heartbeatEvery;
  final String Function() _newRequestId;

  LumoCallServerStatus? _status;
  LumoCallLinkPhase _phase = LumoCallLinkPhase.connecting;
  Timer? _heartbeat;
  int _seq = 0;
  int _turns = 0;
  bool _endReported = false;
  bool _disposed = false;
  String? _requestId;

  /// Wird genau einmal aufgerufen, wenn der Server das Ende meldet oder die
  /// App auflegt. Die App muss dann Mikrofon und Wiedergabe sofort stoppen.
  void Function(LumoCallServerStatus? status, String reason)? onEnded;

  LumoCallServerStatus? get status => _status;
  LumoCallLinkPhase get phase => _phase;
  bool get active => _status != null && !_status!.ended && !_endReported;
  Duration get remaining => _status?.remaining ?? Duration.zero;
  bool get warn =>
      active && _status!.remainingSeconds <= _status!.warnAtSeconds;

  static String _randomId() {
    final now = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final salt = (DateTime.now().hashCode ^ identityHashCode(Object()))
        .toRadixString(36);
    return 'r_${now}_$salt'.replaceAll('-', '');
  }

  /// Reservieren und verbinden. Wirft [LumoCallServerException] ohne dass
  /// Zeit gezählt wird. Eine wiederholte Startanfrage nutzt dieselbe ID.
  Future<LumoCallServerStatus> connect({int? maxSeconds}) async {
    _requestId ??= _newRequestId();
    _setPhase(LumoCallLinkPhase.connecting);
    final reserved = await api.start(
      deviceId: deviceId,
      clientRequestId: _requestId!,
      audience: audience,
      maxSeconds: maxSeconds,
    );
    _status = reserved;
    try {
      _status = await api.connected(reserved.sessionId, deviceId);
    } on LumoCallServerException {
      // Aufbau gescheitert: Server bucht nichts und gibt die Reservierung frei.
      unawaited(
        api.fail(reserved.sessionId, deviceId).then((_) {}, onError: (_) {}),
      );
      _status = null;
      rethrow;
    }
    _setPhase(LumoCallLinkPhase.connected);
    _heartbeat?.cancel();
    _heartbeat = Timer.periodic(heartbeatEvery, (_) => unawaited(beat()));
    return _status!;
  }

  void _setPhase(LumoCallLinkPhase next) {
    if (_phase == next) return;
    _phase = next;
    if (!_disposed) notifyListeners();
  }

  /// Sichtbaren Zustand melden (zuhören/nachdenken/sprechen/pause).
  void report(LumoCallLinkPhase phase) {
    if (!active) return;
    final changed = _phase != phase;
    _setPhase(phase);
    // Pause und Wiederaufnahme sofort melden, damit die Zählung stimmt.
    if (changed &&
        (phase == LumoCallLinkPhase.paused ||
            _status?.phase == LumoCallLinkPhase.paused)) {
      unawaited(beat());
    }
  }

  /// Heartbeat. Bei einem vom Server gemeldeten Ende sofort beenden.
  Future<void> beat() async {
    final s = _status;
    if (s == null || !active) return;
    try {
      _apply(await api.heartbeat(s.sessionId, deviceId, ++_seq, _phase));
    } on LumoCallServerException catch (e) {
      if (e.ended) _finish(_status, e.exhausted ? 'balance_exhausted' : 'session_ended');
      // Netzfehler: Server beendet nach 20 s ohne Lebenszeichen selbst und
      // rechnet nur bis zum letzten Heartbeat ab.
    }
  }

  void _apply(LumoCallServerStatus next) {
    _status = next;
    if (next.ended) {
      _finish(next, next.endReason ?? 'server_stop');
    } else if (!_disposed) {
      notifyListeners();
    }
  }

  /// Ein KI-Turn über den Server. Nach dem Ende: nie ein Aufruf.
  Future<LumoCallServerTurn?> ask(String text) async {
    final s = _status;
    if (s == null || !active) return null;
    try {
      final turn = await api.turn(s.sessionId, deviceId, 't${++_turns}', text);
      _apply(turn.status);
      return active ? turn : null;
    } on LumoCallServerException catch (e) {
      if (e.ended) _finish(_status, e.exhausted ? 'balance_exhausted' : 'session_ended');
      rethrow;
    }
  }

  Future<Uint8List?> originalFoxAudio(
    String turnId, int cue, LumoSpeechCancellation cancellation,
  ) async {
    final s = _status;
    final transport = api;
    if (audience != 'adult_synthetic' ||
        s == null ||
        !active ||
        phase == LumoCallLinkPhase.paused ||
        cancellation.cancelled ||
        transport is! LumoCallSpeechApi) {
      return null;
    }
    final data = await (transport as LumoCallSpeechApi).originalFoxAudio(
      s.sessionId, deviceId, turnId, cue, cancellation,
    );
    return active && phase != LumoCallLinkPhase.paused && !cancellation.cancelled
        ? data
        : null;
  }

  /// Auflegen durch die App (oder Eltern). Wiederholbar.
  Future<void> hangUp({String reason = 'hangup'}) async {
    final s = _status;
    _finish(s, reason);
    if (s == null) return;
    try {
      _status = await api.stop(s.sessionId, deviceId, reason: reason);
    } catch (_) {
      // Server beendet ohne Heartbeat selbst; Rest der Reservierung wird frei.
    }
    if (!_disposed) notifyListeners();
  }

  void _finish(LumoCallServerStatus? s, String reason) {
    _heartbeat?.cancel();
    _heartbeat = null;
    _setPhase(LumoCallLinkPhase.ended);
    if (_endReported) return;
    _endReported = true;
    onEnded?.call(s, reason);
  }

  @override
  void dispose() {
    _disposed = true;
    _heartbeat?.cancel();
    super.dispose();
  }
}

/// Kindgerechter Abschiedstext je Endgrund.
String lumoCallEndMessage(String reason) => switch (reason) {
  'balance_exhausted' =>
    'Unsere Nachhilfezeit ist für heute um. Danke, dass du so toll '
        'mitgemacht hast! An der Offline-Tafel kannst du weiterüben.',
  'heartbeat_timeout' || 'session_ended' =>
    'Die Verbindung zu LUMO ist abgebrochen. Es wurde nur die gesprochene '
        'Zeit gezählt. An der Offline-Tafel kannst du weiterüben.',
  'parent_revoked' => 'Die Eltern haben LUMO anrufen beendet.',
  _ => 'Aufgelegt. Bis bald!',
};
