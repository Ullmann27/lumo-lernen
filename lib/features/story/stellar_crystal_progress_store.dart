import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'stellar_crystal_graph.dart';
import 'stellar_observatory_graph.dart';

/// Local checkpoints for the branched stellar missions.
class StellarCrystalProgressStore {
  StellarCrystalProgressStore(
      {Future<SharedPreferences> Function()? loadPreferences})
      : _loadPreferences = loadPreferences ?? SharedPreferences.getInstance;

  // Keep the historical preference key namespace; new documents bind their
  // contents to that exact profile-and-mission key. V1 documents remain readable.
  static const _legacyVersion = 1;
  static const _version = 2;
  static const preferencePrefix = 'lumo_stellar_mission_v1_';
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
      return _decode(jsonDecode(raw), grade.clamp(2, 4).toInt(), mission, key);
    } on FormatException {
      return null;
    }
  }

  static StellarCrystalSession? _decode(
      Object? decoded, int grade, StellarMission mission, String storageKey) {
    if (decoded is! Map<String, dynamic> ||
        decoded['missionId'] != mission.id ||
        decoded['grade'] != grade) {
      return null;
    }
    final version = decoded['version'];
    if (version == _version) {
      if (decoded['storageKey'] != storageKey) return null;
    } else if (version != _legacyVersion || decoded.containsKey('storageKey')) {
      return null;
    }
    final nodeId = decoded['nodeId'];
    final rawCrystals = decoded['crystals'];
    final errorHelp = decoded['showingErrorHelp'];
    if (nodeId is! String || rawCrystals is! List ||
        rawCrystals.length > mission.crystalCount ||
        rawCrystals.any((slot) => slot is! int) || errorHelp is! bool) {
      return null;
    }
    return StellarCrystalSession.restore(
      grade: grade,
      mission: mission,
      nodeId: nodeId,
      crystals: rawCrystals.cast<int>(),
      showingErrorHelp: errorHelp,
    );
  }

  /// Backup validation uses the same reachable-state contract as live loading.
  static void validateBackupEntry(String key, Object? document) {
    if (!RegExp(r'^lumo_stellar_mission_v1_[a-f0-9]{64}$').hasMatch(key) ||
        document is! Map<String, dynamic> ||
        document['grade'] is! int ||
        (document['grade'] as int) < 2 || (document['grade'] as int) > 4) {
      throw const FormatException('Ein Abenteuerstand ist beschädigt.');
    }
    for (final mission in stellarMissions) {
      if (mission.id == document['missionId'] &&
          _decode(document, document['grade'] as int, mission, key) != null) {
        return;
      }
    }
    throw const FormatException('Ein Abenteuerstand ist nicht erreichbar.');
  }

  static Future<void> flushPendingWrites() async {
    while (_pendingWrites.isNotEmpty) {
      await Future.wait(_pendingWrites.values.toList());
    }
  }

  /// The app invalidates the profile lease and drains old I/O before clearing.
  Future<void> clearProfile(String profileId) async {
    final profile = profileId.trim();
    if (profile.isEmpty) return;
    final prefs = await _loadPreferences();
    for (final mission in stellarMissions) {
      final key = _key(profile, mission.id);
      final previous = _pendingWrites[key];
      if (previous != null) {
        try {
          await previous;
        } catch (_) {}
      }
      if (!await prefs.remove(key)) {
        throw StateError('Der Abenteuerstand konnte nicht gelöscht werden.');
      }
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
      'storageKey': key,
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
    final saved = await (await _loadPreferences()).setString(key, payload);
    if (!saved) throw StateError('Mission checkpoint was not saved');
  }

  static String _key(String profileId, String missionId) {
    final identity = sha256.convert(utf8.encode('$profileId\u0000$missionId'));
    return '$preferencePrefix$identity';
  }
}
