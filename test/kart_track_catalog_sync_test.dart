import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/kart_friends/kart_friend_ghost.dart';

import '../scripts/verify_kart_track_mirror.dart';

/// Synthetic parser fixtures only. The CI additionally compares a JSON manifest
/// emitted by the real Godot engine running the APK's extracted resource pack.
Map<String, dynamic> _manifest() => {
  'schema': 1,
  'engine': '4.6.3.stable.official.7d41c59c4',
  'catalog_source': 'res://scripts/games/kart_catalog.gd',
  'count': KartFriendGhost.trackNames.length,
  'passed': true,
  'failures': <String>[],
  'tracks': [
    for (final track in KartFriendGhost.trackNames.entries)
      <String, dynamic>{
        'id': track.key,
        'name': track.value,
        'record_revision': 'fixture:road:2',
        'course_revision': '',
      },
  ],
};

List<Map<String, dynamic>> _tracks(Map<String, dynamic> document) =>
    (document['tracks'] as List).cast<Map<String, dynamic>>();

void main() {
  test('Accepts a complete, successful catalog manifest', () {
    expect(nativeTrackCatalogErrors(_manifest()), isEmpty);
  });

  test('Rejects missing host tracks and unrecognized native additions', () {
    final missing = _manifest();
    _tracks(missing).removeWhere((row) => row['id'] == 'apex_lagune');
    missing['count'] = _tracks(missing).length;
    expect(
      nativeTrackCatalogErrors(missing),
      contains('Host track is absent from the runtime catalog: apex_lagune'),
    );

    final extra = _manifest();
    _tracks(extra).add({
      'id': 'unknown_course',
      'name': 'Future course',
      'record_revision': 'fixture:road:2',
      'course_revision': '',
    });
    extra['count'] = _tracks(extra).length;
    expect(
      nativeTrackCatalogErrors(extra),
      contains('Native track has no host invitation name: unknown_course'),
    );
  });

  test('Rejects renamed and duplicated native entries', () {
    final renamed = _manifest();
    _tracks(renamed).first['name'] = 'Unexpected native name';
    expect(
      nativeTrackCatalogErrors(renamed),
      contains(startsWith('Different track name for sonnenhafen:')),
    );

    final duplicate = _manifest();
    _tracks(duplicate).add(Map<String, dynamic>.from(_tracks(duplicate).first));
    duplicate['count'] = _tracks(duplicate).length;
    expect(
      nativeTrackCatalogErrors(duplicate),
      contains('Duplicate native track: sonnenhafen'),
    );
  });

  test('Rejects failed, truncated or malformed native evidence', () {
    for (final document in <Object?>[
      null,
      <Object?>[],
      {..._manifest(), 'schema': 2},
      {..._manifest(), 'catalog_source': 'res://unrelated.gd'},
      {..._manifest(), 'passed': false},
      {
        ..._manifest(),
        'failures': ['Missing production definition'],
      },
      {..._manifest(), 'failures': null},
      {..._manifest(), 'tracks': null},
      {..._manifest(), 'count': 0},
      {..._manifest(), 'engine': '4.6.30.stable'},
      {..._manifest(), 'engine': '4.7.2.stable'},
    ]) {
      expect(nativeTrackCatalogErrors(document), isNotEmpty);
    }
    final noRevision = _manifest();
    _tracks(noRevision).first['record_revision'] = '';
    expect(nativeTrackCatalogErrors(noRevision), isNotEmpty);
    final invalidId = _manifest();
    _tracks(invalidId).first['id'] = '../track';
    expect(nativeTrackCatalogErrors(invalidId), isNotEmpty);
  });
}
