import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Metadata from the caller's already verified editorial package. This type
/// does not verify provenance, signatures, hashes, or JPEG decodability.
/// List order is page order. Keep bundled issues in the reader's asset
/// catalog and merge by number at integration time without replacing assets.
final class LumoNewsArchiveManifest {
  LumoNewsArchiveManifest({
    required this.number,
    required this.date,
    required this.title,
    required List<String> pages,
    required List<int> pageByteLengths,
  }) : pages = List.unmodifiable(pages),
       pageByteLengths = List.unmodifiable(pageByteLengths);

  final int number;
  final String date;
  final String title;
  final List<String> pages;
  final List<int> pageByteLengths;

  static String _issueKey(int number) =>
      'w${number.toString().padLeft(3, '0')}';

  /// Page numbers start at one and match the existing bundled naming scheme.
  String imageName(int page) {
    RangeError.checkValueInInterval(number, 1, 999, 'number');
    RangeError.checkValueInInterval(page, 1, pages.length, 'page');
    return '${_issueKey(number)}_p${page.toString().padLeft(2, '0')}.jpg';
  }

  void _validate() {
    final parsedDate = DateTime.tryParse(date);
    if (number < 1 ||
        number > 999 ||
        date.length != 10 ||
        !RegExp(r'^[0-9]{4}-[0-9]{2}-[0-9]{2}$').hasMatch(date) ||
        parsedDate == null ||
        parsedDate.toIso8601String().split('T').first != date ||
        title.trim().isEmpty ||
        title.length > 240 ||
        pages.isEmpty ||
        pages.length > 40 ||
        pages.any((page) => page.trim().isEmpty || page.length > 32000) ||
        pageByteLengths.length != pages.length ||
        pageByteLengths.any((n) => n < 1 || n > 5 * 1024 * 1024) ||
        pageByteLengths.fold(0, (sum, n) => sum + n) > 80 * 1024 * 1024) {
      throw const FormatException('Ungültiges LUMO-News-Paket.');
    }
  }

  Map<String, Object> _json() => {
    'schema': 1,
    'number': number,
    'date': date,
    'title': title,
    'pages': pages,
    'pageByteLengths': pageByteLengths,
  };
}

enum LumoNewsArchiveInstallResult { installed, alreadyInstalled }

/// Offline installer for a dedicated directory in private app storage.
/// [bundledIssueNumbers] reserves every shipped issue ID so a local package
/// cannot shadow one. The caller supplies only package bytes that passed a
/// separate editorial authenticity and content verification gate.
///
/// The local index is the set of committed issue directories with manifests.
/// Each install writes and flushes a hidden sibling directory and then
/// publishes pages and its manifest together with one same-filesystem rename.
/// On POSIX a competing rename cannot replace a nonempty committed directory.
/// Abandoned staging directories are ignored and do not block retries.
/// No directory sync or power-loss durability beyond the filesystem is claimed.
/// This is synchronous I/O. Call from a worker isolate in the app.
final class LumoNewsArchiveInstaller {
  LumoNewsArchiveInstaller(
    Directory root, {
    required Set<int> bundledIssueNumbers,
  }) : _root = root.absolute,
       _bundled = Set.unmodifiable(bundledIssueNumbers) {
    for (final number in _bundled) {
      RangeError.checkValueInInterval(number, 1, 999, 'bundledIssueNumbers');
    }
  }

  final Directory _root;
  final Set<int> _bundled;
  static const _indexName = 'issue.json';
  static final _issuePattern = RegExp(r'^w[0-9]{3}$');

  static String _path(Directory directory, String name) =>
      '${directory.path}${Platform.pathSeparator}$name';

  Directory _issueDirectory(int number) =>
      Directory(_path(_root, LumoNewsArchiveManifest._issueKey(number)));

  /// Snapshot of the valid local catalog, newest numbered issue first.
  /// Bundled entries remain owned by the separate asset catalog.
  List<LumoNewsArchiveManifest> readIndex() {
    if (!_root.existsSync()) return const [];
    final entries = <LumoNewsArchiveManifest>[];
    for (final entity in _root.listSync(followLinks: false)) {
      final name = entity.uri.pathSegments.where((v) => v.isNotEmpty).last;
      if (entity is! Directory ||
          name.length != 4 ||
          !_issuePattern.hasMatch(name)) {
        continue;
      }
      final number = int.parse(name.substring(1));
      if (_bundled.contains(number)) continue;
      final entry = _readManifest(entity, number);
      if (entry != null) entries.add(entry);
    }
    entries.sort((a, b) => b.number.compareTo(a.number));
    return List.unmodifiable(entries);
  }

  /// A path inside the committed archive for an entry returned by [readIndex].
  File imageFile(LumoNewsArchiveManifest entry, int page) =>
      File(_path(_issueDirectory(entry.number), entry.imageName(page)));

  LumoNewsArchiveInstallResult install(
    LumoNewsArchiveManifest manifest,
    Map<String, Uint8List> images,
  ) {
    manifest._validate();
    images = Map.of(images);
    if (_bundled.contains(manifest.number)) {
      throw StateError('Die Ausgabe ist bereits Bestandteil der App.');
    }
    final names = [
      for (var page = 1; page <= manifest.pages.length; page++)
        manifest.imageName(page),
    ];
    if (images.length != names.length ||
        Iterable<int>.generate(
          names.length,
        ).any((i) => images[names[i]]?.length != manifest.pageByteLengths[i])) {
      throw const FormatException(
        'Bildnamen oder Paketinhalte sind unvollständig.',
      );
    }

    final target = _issueDirectory(manifest.number);
    if (FileSystemEntity.typeSync(target.path, followLinks: false) !=
        FileSystemEntityType.notFound) {
      return _existing(target, manifest, images);
    }
    _root.createSync(recursive: true);
    final staging = _root.createTempSync('.lumo-news-stage-');
    try {
      for (final name in names) {
        File(_path(staging, name)).writeAsBytesSync(images[name]!, flush: true);
      }
      File(
        _path(staging, _indexName),
      ).writeAsStringSync(jsonEncode(manifest._json()), flush: true);
      try {
        staging.renameSync(target.path);
      } on FileSystemException {
        if (FileSystemEntity.typeSync(target.path, followLinks: false) ==
            FileSystemEntityType.notFound) {
          rethrow;
        }
        return _existing(target, manifest, images);
      }
      return LumoNewsArchiveInstallResult.installed;
    } finally {
      if (staging.existsSync()) staging.deleteSync(recursive: true);
    }
  }

  LumoNewsArchiveInstallResult _existing(
    Directory target,
    LumoNewsArchiveManifest manifest,
    Map<String, Uint8List> images,
  ) {
    final existing = _readManifest(target, manifest.number);
    if (existing == null ||
        jsonEncode(existing._json()) != jsonEncode(manifest._json())) {
      throw StateError('Die Ausgabennummer ist bereits belegt.');
    }
    for (final entry in images.entries) {
      final expected = entry.value;
      final stored = File(_path(target, entry.key)).readAsBytesSync();
      if (stored.length != expected.length) {
        throw StateError('Die Ausgabennummer ist bereits belegt.');
      }
      for (var i = 0; i < stored.length; i++) {
        if (stored[i] != expected[i]) {
          throw StateError('Die Ausgabennummer ist bereits belegt.');
        }
      }
    }
    return LumoNewsArchiveInstallResult.alreadyInstalled;
  }

  LumoNewsArchiveManifest? _readManifest(Directory dir, int number) {
    if (FileSystemEntity.typeSync(dir.path, followLinks: false) !=
        FileSystemEntityType.directory) {
      return null;
    }
    final metadata = File(_path(dir, _indexName));
    if (FileSystemEntity.typeSync(metadata.path, followLinks: false) !=
            FileSystemEntityType.file ||
        metadata.lengthSync() > 8 * 1024 * 1024) {
      return null;
    }
    try {
      final raw = jsonDecode(metadata.readAsStringSync());
      if (raw is! Map ||
          raw.length != 6 ||
          raw['schema'] != 1 ||
          raw['number'] != number ||
          raw['date'] is! String ||
          raw['title'] is! String ||
          raw['pages'] is! List ||
          raw['pageByteLengths'] is! List) {
        return null;
      }
      final pages = raw['pages'] as List;
      final lengths = raw['pageByteLengths'] as List;
      if (pages.any((p) => p is! String) || lengths.any((n) => n is! int))
        return null;
      final entry = LumoNewsArchiveManifest(
        number: number,
        date: raw['date'] as String,
        title: raw['title'] as String,
        pages: pages.cast<String>(),
        pageByteLengths: lengths.cast<int>(),
      );
      entry._validate();
      if (dir.listSync(followLinks: false).length != entry.pages.length + 1)
        return null;
      for (var i = 0; i < entry.pages.length; i++) {
        final image = File(_path(dir, entry.imageName(i + 1)));
        if (FileSystemEntity.typeSync(image.path, followLinks: false) !=
                FileSystemEntityType.file ||
            image.lengthSync() != entry.pageByteLengths[i])
          return null;
      }
      return entry;
    } on FormatException {
      return null;
    }
  }
}
