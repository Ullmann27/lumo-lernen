import 'dart:convert';
import 'dart:io';

import 'package:lumo_lernen/features/kart_friends/kart_friend_ghost.dart';

/// Compare the real engine's catalog with the labels used by invitations.
List<String> nativeTrackCatalogErrors(Object? document) {
  if (document is! Map<String, dynamic>) {
    return ['Native catalog manifest must be a JSON object.'];
  }
  final errors = <String>[];
  if (document['schema'] != 1 ||
      document['catalog_source'] != 'res://scripts/games/kart_catalog.gd') {
    errors.add('Unexpected native catalog schema or source.');
  }
  if (document['passed'] != true ||
      document['failures'] is! List ||
      (document['failures'] as List).isNotEmpty) {
    errors.add('Native catalog did not pass its runtime checks.');
  }
  final engine = document['engine'];
  if (engine is! String || !RegExp(r'^4\.6\.3(?:[.-]|$)').hasMatch(engine)) {
    errors.add('Catalog was not produced by the pinned Godot 4.6.3 engine.');
  }
  final rows = document['tracks'];
  if (rows is! List) return [...errors, 'Native catalog has no track list.'];
  if (document['count'] != rows.length) {
    errors.add('Native catalog count differs from its actual entries.');
  }
  final native = <String, String>{};
  for (final row in rows) {
    if (row is! Map<String, dynamic> ||
        row['id'] is! String ||
        row['name'] is! String ||
        row['record_revision'] is! String ||
        row['course_revision'] is! String) {
      errors.add('Malformed native track entry.');
      continue;
    }
    final id = row['id'] as String;
    final name = row['name'] as String;
    final revision = row['record_revision'] as String;
    if (!RegExp(r'^[a-z0-9_]{1,40}$').hasMatch(id) ||
        name.trim().isEmpty ||
        revision.isEmpty) {
      errors.add('Native track lacks an identity, name or revision: $id');
      continue;
    }
    if (native.containsKey(id)) {
      errors.add('Duplicate native track: $id');
      continue;
    }
    native[id] = name;
  }
  for (final track in KartFriendGhost.trackNames.entries) {
    if (!native.containsKey(track.key)) {
      errors.add('Host track is absent from the runtime catalog: ${track.key}');
    } else if (native[track.key] != track.value) {
      errors.add(
        'Different track name for ${track.key}: '
        'native="${native[track.key]}", host="${track.value}"',
      );
    }
  }
  for (final id in native.keys) {
    if (!KartFriendGhost.trackNames.containsKey(id)) {
      errors.add('Native track has no host invitation name: $id');
    }
  }
  return errors;
}

void main(List<String> arguments) {
  if (arguments.length != 1) {
    stderr.writeln(
      'Usage: dart run scripts/verify_kart_track_mirror.dart '
      '<native-runtime-manifest.json>',
    );
    exitCode = 2;
    return;
  }
  try {
    final document = jsonDecode(File(arguments.single).readAsStringSync());
    final errors = nativeTrackCatalogErrors(document);
    if (errors.isNotEmpty) {
      for (final error in errors) {
        stderr.writeln('[KartTrackMirror] FAIL: $error');
      }
      exitCode = 1;
      return;
    }
    stdout.writeln(
      '[KartTrackMirror] PASS: '
      '${KartFriendGhost.trackNames.length} runtime track names match the host',
    );
  } on Object catch (error) {
    stderr.writeln('[KartTrackMirror] FAIL: $error');
    exitCode = 1;
  }
}
