import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ParentLockResult { opened, wrong, paused }

/// Freiwillige Sperre für den Elternbereich.
///
/// Ohne Zutun der Eltern ist sie aus: Der Elternbereich öffnet direkt und es
/// gibt keine voreingestellte PIN (Vorgabe vom 3.10.2026). Seit dem 3.12.2026
/// können Eltern den Bereich mit einer selbst gewählten PIN absperren.
///
/// Das ist ein Kinderschutz und keine Verschlüsselung. Gespeichert wird nur ein
/// gesalzener Prüfwert, nie die PIN. Wer die PIN vergisst, kann das Aufheben
/// anfordern; die Sperre endet dann nach [releaseDelay], ohne dass Lernstände
/// verloren gehen. Die richtige PIN bricht das ab.
class ParentLock extends ChangeNotifier {
  ParentLock({DateTime Function()? clock, Random? random})
      : _clock = clock ?? DateTime.now,
        _random = random ?? Random.secure();

  static final ParentLock instance = ParentLock();

  /// „pin“ steht im Schlüssel, damit die lokale Sicherung ihn auslässt
  /// (LocalBackupPolicy.allowsPreference).
  static const storageKey = 'lumo_parent_pin_lock_v1';
  static const noticeKey = 'lumo_parent_pin_lock_notice_v1';
  static const attemptsBeforePause = 5;
  static const pause = Duration(seconds: 30);
  static const releaseDelay = Duration(hours: 24);
  static const _rounds = 4000;
  static final _digits = RegExp(r'^\d{4,6}$');

  final DateTime Function() _clock;
  final Random _random;
  Map<String, Object?>? _record;
  DateTime? _releasedNotice;

  bool get enabled => _record != null;

  /// Wann die Sperre von selbst endet, falls das angefordert wurde.
  DateTime? get releaseAt => _time(_record?['releaseAt']);

  /// Wann die Sperre zuletzt nach der Wartezeit von selbst endete. Bleibt
  /// stehen, bis die Eltern den Hinweis gesehen haben.
  DateTime? get releasedNotice => _releasedNotice;

  Duration get pauseLeft {
    final until = _time(_record?['pauseUntil']);
    if (until == null) return Duration.zero;
    final left = until.difference(_clock());
    return left.isNegative ? Duration.zero : left;
  }

  /// Fehlertext zu einer neuen PIN, sonst null.
  static String? problemWith(String code, String repeat) {
    if (!_digits.hasMatch(code)) return 'Die PIN braucht 4 bis 6 Ziffern.';
    if (code != repeat) return 'Die zwei Eingaben sind verschieden.';
    return null;
  }

  /// Liest den gespeicherten Stand neu und beendet eine abgelaufene Sperre.
  Future<bool> refresh() async {
    final before = (_record == null, _releasedNotice);
    Map<String, Object?>? next;
    try {
      final prefs = await SharedPreferences.getInstance();
      _releasedNotice = _time(prefs.getInt(noticeKey));
      final raw = prefs.getString(storageKey);
      final decoded = raw == null || raw.isEmpty ? null : jsonDecode(raw);
      // Ein unlesbarer Eintrag sperrt niemanden aus: Die Sperre gilt als aus.
      if (decoded is Map &&
          decoded['salt'] is String &&
          decoded['code'] is String) {
        next = Map<String, Object?>.from(decoded);
        final end = _time(next['releaseAt']);
        if (end != null && !_clock().isBefore(end)) {
          await prefs.remove(storageKey);
          await prefs.setInt(noticeKey, end.millisecondsSinceEpoch);
          _releasedNotice = end;
          next = null;
        }
      }
    } catch (_) {
      next = null;
    }
    _record = next;
    if (before != (_record == null, _releasedNotice)) notifyListeners();
    return enabled;
  }

  /// Sperrt den Elternbereich mit [code] ab oder ersetzt die bisherige PIN.
  Future<void> enable(String code) async {
    if (!_digits.hasMatch(code)) {
      throw ArgumentError('Die PIN braucht 4 bis 6 Ziffern.');
    }
    final salt = base64Url
        .encode([for (var i = 0; i < 16; i++) _random.nextInt(256)]);
    await _write({'v': 1, 'salt': salt, 'code': _digest(salt, code)});
    await clearNotice();
  }

  /// Prüft [code]. Die richtige PIN bricht ein angefordertes Aufheben ab.
  Future<ParentLockResult> tryOpen(String code) async {
    await refresh();
    final record = _record;
    if (record == null) return ParentLockResult.opened;
    if (pauseLeft > Duration.zero) return ParentLockResult.paused;
    if (_digest(record['salt']! as String, code.trim()) == record['code']) {
      if (record.length > 3) {
        await _write({
          'v': 1,
          'salt': record['salt'],
          'code': record['code'],
        });
      }
      return ParentLockResult.opened;
    }
    final failed = ((record['failed'] as num?)?.toInt() ?? 0) + 1;
    final pausing = failed % attemptsBeforePause == 0;
    await _write({
      ...record,
      'failed': failed,
      'pauseUntil': pausing ? _clock().add(pause).millisecondsSinceEpoch : 0,
    });
    return pausing ? ParentLockResult.paused : ParentLockResult.wrong;
  }

  /// PIN vergessen: Die Sperre endet nach [releaseDelay] von selbst.
  Future<DateTime?> requestRelease() async {
    await refresh();
    final record = _record;
    if (record == null) return null;
    final pending = releaseAt;
    if (pending != null) return pending;
    final end = _clock().add(releaseDelay);
    await _write({...record, 'releaseAt': end.millisecondsSinceEpoch});
    return end;
  }

  /// Schaltet die Sperre aus. Die Oberfläche verlangt davor die PIN.
  Future<void> disable() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
    if (_record != null) {
      _record = null;
      notifyListeners();
    }
  }

  Future<void> clearNotice() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(noticeKey);
    if (_releasedNotice != null) {
      _releasedNotice = null;
      notifyListeners();
    }
  }

  Future<void> _write(Map<String, Object?> record) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(storageKey, jsonEncode(record))) {
      throw StateError('Die Elternsperre konnte nicht gespeichert werden.');
    }
    _record = record;
    notifyListeners();
  }

  static DateTime? _time(Object? value) => value is num && value > 0
      ? DateTime.fromMillisecondsSinceEpoch(value.toInt())
      : null;

  static String _digest(String salt, String code) {
    final key = utf8.encode(salt);
    var bytes = Hmac(sha256, key).convert(utf8.encode(code)).bytes;
    for (var i = 1; i < _rounds; i++) {
      bytes = Hmac(sha256, key).convert(bytes).bytes;
    }
    return base64Url.encode(bytes);
  }
}
