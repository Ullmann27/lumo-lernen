import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/iq/test_history_queue.dart';
import 'spatial_model.dart';

/// Speichert die letzten zwölf Holo-Denktests je Kind auf dem Gerät –
/// getrennt von Sternen, XP und Lernfortschritt.
class SpatialTestRepository {
  const SpatialTestRepository();

  static const _prefix = 'lumo.holo_denktest.v1.';
  static const keep = 12;

  String _key(String studentId) => _prefix + studentId;

  /// Älteste zuerst. Unlesbare Daten ergeben eine leere Liste.
  Future<List<SpatialTestResult>> loadAll(String studentId) =>
      TestHistoryQueue.run(_key(studentId), () async {
        try {
          return await _read(studentId);
        } catch (_) {
          return const <SpatialTestResult>[];
        }
      });

  Future<List<SpatialTestResult>> _read(String studentId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(studentId));
    if (raw == null || raw.isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Ungültiger Holo-Denktest-Verlauf');
    }
    final values = decoded.map(SpatialTestResult.fromJson).toList();
    if (values.any((v) => v == null || v.studentId != studentId)) {
      throw const FormatException('Ungültiges Holo-Denktest-Ergebnis');
    }
    return values.cast<SpatialTestResult>();
  }

  Future<SpatialTestResult?> latest(String studentId) async {
    final all = await loadAll(studentId);
    return all.isEmpty ? null : all.last;
  }

  /// Wirft bei unlesbaren alten Daten, statt sie zu überschreiben.
  Future<void> save(SpatialTestResult result) =>
      TestHistoryQueue.run(_key(result.studentId), () async {
        if (result.id.isEmpty || result.studentId.isEmpty) {
          throw ArgumentError('Ergebnis ohne Test- oder Kinderkennung');
        }
        final current = await _read(result.studentId);
        final next = <SpatialTestResult>[
          ...current.where((item) => item.id != result.id),
          result,
        ]..sort((a, b) => a.finishedAt.compareTo(b.finishedAt));
        final kept =
            next.length > keep ? next.sublist(next.length - keep) : next;
        final prefs = await SharedPreferences.getInstance();
        final ok = await prefs.setString(
          _key(result.studentId),
          jsonEncode(kept.map((item) => item.toJson()).toList(growable: false)),
        );
        if (!ok) {
          throw StateError('Holo-Denktest konnte nicht gespeichert werden');
        }
      });
}
