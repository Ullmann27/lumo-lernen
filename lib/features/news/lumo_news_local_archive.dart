import 'dart:io';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
// Already resolved and registered via the app's locked audioplayers stack.
// Keep the shared dependency files unchanged in this reader-only patch.
// ignore: depend_on_referenced_packages
import 'package:path_provider/path_provider.dart';

import '../../core/lumo_news_archive_install.dart';
import 'lumo_news_issue.dart';

/// Shared private location for the explicit, verified package installer and
/// the reader. Never point this at Downloads, a transport cache or staging.
Future<Directory?> lumoNewsPrivateArchiveDirectory() async {
  if (kIsWeb) return null;
  final support = await getApplicationSupportDirectory();
  return Directory(
    '${support.path}${Platform.pathSeparator}lumo_news_archive',
  );
}

/// Reads committed entries only. The installer requires a prior editorial
/// verification gate. These checks reject damaged local pages, not forged
/// packages, and do not authorize or run any downloads.
Future<List<LumoNewsIssue>> loadLumoNewsArchive(
  List<LumoNewsIssue> bundled, {
  Future<Directory?> Function() directory = lumoNewsPrivateArchiveDirectory,
}) async {
  final bundledNumbers = {for (final issue in bundled) issue.number};
  final installed = <LumoNewsIssue>[];
  try {
    final root = await directory();
    if (root == null) return bundled;
    final catalog = await _readCommittedCatalog(root.path, bundledNumbers);
    for (final item in catalog) {
      final paths = item.paths;
      var readable = true;
      for (final path in paths) {
        if (!await _isReadableJpeg(path)) {
          readable = false;
          break;
        }
      }
      if (!readable) continue;
      final entry = item.entry;
      installed.add(LumoNewsIssue(
        entry.number,
        DateTime.parse(entry.date),
        entry.title,
        entry.pages,
        localPagePaths: List.unmodifiable(paths),
      ));
    }
  } on MissingPluginException {
    return bundled;
  } on PlatformException {
    return bundled;
  } on MissingPlatformDirectoryException {
    return bundled;
  } on FileSystemException {
    return bundled;
  }
  if (installed.isEmpty) return bundled;
  return List<LumoNewsIssue>.unmodifiable(
      <LumoNewsIssue>[...bundled, ...installed]..sort(LumoNewsIssue.compare));
}

Future<List<({LumoNewsArchiveManifest entry, List<String> paths})>>
    _readCommittedCatalog(String path, Set<int> bundledNumbers) =>
        Isolate.run(() {
          final installer = LumoNewsArchiveInstaller(
            Directory(path),
            bundledIssueNumbers: bundledNumbers,
          );
          return [
            for (final entry in installer.readIndex())
              (
                entry: entry,
                paths: [
                  for (var page = 1; page <= entry.pages.length; page++)
                    installer.imageFile(entry, page).path,
                ],
              ),
          ];
        });

Future<bool> _isReadableJpeg(String path) async {
  try {
    final bytes = await File(path).readAsBytes();
    final n = bytes.length;
    if (n < 4 ||
        bytes[0] != 0xff ||
        bytes[1] != 0xd8 ||
        bytes[n - 2] != 0xff ||
        bytes[n - 1] != 0xd9) {
      return false;
    }
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 1);
    try {
      final frame = await codec.getNextFrame();
      frame.image.dispose();
      return true;
    } finally {
      codec.dispose();
    }
  } on Exception {
    // File disappeared, was truncated, or could not be decoded.
    return false;
  }
}
