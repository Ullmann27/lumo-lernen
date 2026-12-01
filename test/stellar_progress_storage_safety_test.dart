import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/backup/local_backup.dart';
import 'package:lumo_lernen/features/story/stellar_crystal_graph.dart';
import 'package:lumo_lernen/features/story/stellar_crystal_progress_store.dart';
import 'package:lumo_lernen/features/story/stellar_observatory_graph.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('clear removes both missions of one child without touching another', () async {
    final store = StellarCrystalProgressStore();
    for (final mission in stellarMissions) {
      for (final owner in ['child-a', 'child-b']) {
        final session = StellarCrystalSession(grade: 2, mission: mission);
        expect(session.choose(session.revision, 0), isTrue);
        await store.save(profileId: owner, session: session);
      }
    }
    await StellarCrystalProgressStore.flushPendingWrites();
    await store.clearProfile('child-a');
    for (final mission in stellarMissions) {
      expect(await store.load(profileId: 'child-a', grade: 2, mission: mission), isNull);
      final other = await store.load(profileId: 'child-b', grade: 2, mission: mission);
      expect(other?.nodeId, 'first');
    }
  });

  test('new checkpoints reject accidental copies between child storage keys', () async {
    final store = StellarCrystalProgressStore();
    final mission = stellarCrystalMission;
    final session = StellarCrystalSession(grade: 2, mission: mission);
    expect(session.choose(session.revision, 0), isTrue);
    await store.save(profileId: 'child-a', session: session);
    final prefs = await SharedPreferences.getInstance();
    final keyA = prefs.getKeys().singleWhere(
        (k) => k.startsWith(StellarCrystalProgressStore.preferencePrefix));
    final valueA = prefs.getString(keyA)!;
    final documentA = jsonDecode(valueA) as Map<String, dynamic>;
    expect(documentA['version'], 2);
    expect(documentA['storageKey'], keyA);
    await store.save(profileId: 'child-b',
        session: StellarCrystalSession(grade: 2, mission: mission));
    final keyB = prefs.getKeys().singleWhere(
        (k) => k.startsWith(StellarCrystalProgressStore.preferencePrefix) && k != keyA);
    expect(() => LocalBackupPolicy.validateLearningData({keyB: valueA}),
        throwsFormatException);
    expect(await prefs.setString(keyB, valueA), isTrue);
    expect(await store.load(profileId: 'child-b', grade: 2, mission: mission), isNull);
    expect((await store.load(profileId: 'child-a', grade: 2, mission: mission))?.nodeId,
        'first');

    // Previous development snapshots without a key binding remain readable.
    final legacy = Map<String, dynamic>.from(documentA)
      ..['version'] = 1
      ..remove('storageKey');
    expect(await prefs.setString(keyA, jsonEncode(legacy)), isTrue);
    final restored = await store.load(profileId: 'child-a', grade: 2, mission: mission);
    expect(restored?.nodeId, 'first');
    await store.save(profileId: 'child-a', session: restored!);
    expect((jsonDecode(prefs.getString(keyA)!) as Map)['storageKey'], keyA);
  });

  test('portable backup validates genuine progress and rejects unreachable nodes', () async {
    final store = StellarCrystalProgressStore();
    final session = StellarCrystalSession(grade: 2, mission: stellarCrystalMission);
    expect(session.choose(session.revision, 0), isTrue);
    await store.save(profileId: 'child-a', session: session);
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getKeys().singleWhere(
        (k) => k.startsWith(StellarCrystalProgressStore.preferencePrefix));
    final value = prefs.getString(key)!;
    final backup = LocalBackup.create(preferences: {key: value}, nativeFiles: []);
    expect(LocalBackup.parse(backup.bytes).preferences[key], value);
    final invalid = jsonDecode(value) as Map<String, dynamic>;
    invalid['nodeId'] = 'end';
    invalid['crystals'] = <int>[];
    expect(() => LocalBackupPolicy.validateLearningData({key: jsonEncode(invalid)}),
        throwsFormatException);
    expect(() => LocalBackupPolicy.validateLearningData({
      '${StellarCrystalProgressStore.preferencePrefix}broken': value,
    }), throwsFormatException);
  });
}
