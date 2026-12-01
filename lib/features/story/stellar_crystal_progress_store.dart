import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'stellar_crystal_graph.dart';

/// Local checkpoints for the branched stellar missions.
class StellarCrystalProgressStore {
  StellarCrystalProgressStore(
      {Future<SharedPreferences> Function()? loadPreferences})
      : _loadPreferences = loadPreferences ?? SharedPreferences.getInstance;

  static const _version = 1;
  static final Map<String, Future<void>> _pendingWrites = {};

  final Future<SharedPreferences> Function() _loadPreferences;

  Future<StellarCrystalSession?> load({
    required String profileId,
    required int grade,
    required StellarMission mission,
  }) async {
    final profile = profileId.trim();
    if (profile.isEmpty) return null;
    final key = _key(profile, mission.id);
    final pending = _pendingWrites[key];
    if (pending != null) {
      try {
        await pending;
      } catch (_) {
        // A failed earlier write must not prevent reading the last good copy.
      }
    }

    final raw = (await _loadPreferences()).getString(key);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> ||
          decoded['version'] != _version ||
          decoded['missionId'] != mission.id ||
          decoded['grade'] != grade.clamp(2, 4).toInt()) {
        return null;
      }
      final nodeId = decoded['nodeId'];
      final rawCrystals = decoded['crystals'];
      final errorHelp = decoded['showingErrorHelp'];
      if (nodeId is! String ||
          rawCrystals is! List ||
          rawCrystals.any((slot) => slot is! int) ||
          errorHelp is! bool) {
        return null;
      }
      return StellarCrystalSession.restore(
        grade: grade,
        mission: mission,
        nodeId: nodeId,
        crystals: rawCrystals.cast<int>(),
        showingErrorHelp: errorHelp,
      );
    } on FormatException {
      return null;
    }
  }

  Future<void> save({
    required String profileId,
    required StellarCrystalSession session,
  }) async {
    final profile = profileId.trim();
    if (profile.isEmpty) return;
    final mission = session.mission;
    final key = _key(profile, mission.id);
    final payload = jsonEncode(<String, Object>{
      'version': _version,
      'missionId': mission.id,
      'grade': session.grade,
      'nodeId': session.nodeId,
      'crystals': session.crystalSlots.toList()..sort(),
      'showingErrorHelp': session.showingErrorHelp,
    });
    final previous = _pendingWrites[key];
    final pending = _writeAfter(previous, key, payload);
    _pendingWrites[key] = pending;
    try {
      await pending;
    } finally {
      if (identical(_pendingWrites[key], pending)) {
        _pendingWrites.remove(key);
      }
    }
  }

  Future<void> _writeAfter(
      Future<void>? previous, String key, String payload) async {
    if (previous != null) {
      try {
        await previous;
      } catch (_) {
        // Keep the queue moving so the newest checkpoint can still be saved.
      }
    }
    final saved =
        await (await _loadPreferences()).setString(key, payload);
    if (!saved) throw StateError('Mission checkpoint was not saved');
  }

  static String _key(String profileId, String missionId) {
    final identity = sha256.convert(utf8.encode('$profileId\u0000$missionId'));
    return 'lumo_stellar_mission_v1_$identity';
  }
}
