// dart test/news/check_lumo_news_archive_install.dart
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import '../../lib/core/lumo_news_archive_install.dart';

LumoNewsArchiveManifest manifest(int number, {String date = '2026-12-11'}) =>
    LumoNewsArchiveManifest(
      number: number,
      date: date,
      title: 'Wochenausgabe $number',
      pages: ['Erste Seite.', 'Zweite Seite.'],
      pageByteLengths: [3, 2],
    );

Map<String, Uint8List> images(
  LumoNewsArchiveManifest issue, [
  int variant = 1,
]) => {
  issue.imageName(1): Uint8List.fromList([variant, 2, 3]),
  issue.imageName(2): Uint8List.fromList([4, 5]),
};

void expect(bool value, String message) {
  if (!value) throw StateError(message);
}

void rejects<T>(void Function() action) {
  try {
    action();
  } catch (error) {
    if (error is T) return;
    rethrow;
  }
  throw StateError('Expected $T');
}

Future<String> competingInstall(String root, int number, int variant) =>
    Isolate.run(() {
      final archive = LumoNewsArchiveInstaller(
        Directory(root),
        bundledIssueNumbers: {1},
      );
      final entry = manifest(number);
      try {
        return archive.install(entry, images(entry, variant)).name;
      } on StateError {
        return 'conflict';
      }
    });

Future<void> main() async {
  var passed = 0;
  Future<void> run(
    String name,
    Future<void> Function(Directory, LumoNewsArchiveInstaller) body,
  ) async {
    final scratch = Directory.systemTemp.createTempSync('lumo-news-test-');
    final root = Directory('${scratch.path}/archive');
    try {
      await body(
        root,
        LumoNewsArchiveInstaller(root, bundledIssueNumbers: {1}),
      );
      passed++;
      print('PASS $name');
    } finally {
      scratch.deleteSync(recursive: true);
    }
  }

  await run('canonical names, persisted index and preserved prior original', (
    root,
    store,
  ) async {
    final two = manifest(2);
    expect(two.imageName(2) == 'w002_p02.jpg', 'wrong page naming scheme');
    expect(
      store.install(two, images(two)) == LumoNewsArchiveInstallResult.installed,
      'not installed',
    );
    final priorIndex = File('${root.path}/w002/issue.json').readAsStringSync();
    final priorPage = store.imageFile(two, 1).readAsBytesSync().join(',');
    final three = manifest(3);
    store.install(three, images(three, 7));
    final reopened = LumoNewsArchiveInstaller(root, bundledIssueNumbers: {1});
    final index = reopened.readIndex();
    expect(
      index.map((entry) => entry.number).join(',') == '3,2',
      'index not persisted',
    );
    expect(index.first.pages.last == 'Zweite Seite.', 'editorial text lost');
    expect(
      File('${root.path}/w002/issue.json').readAsStringSync() == priorIndex &&
          store.imageFile(two, 1).readAsBytesSync().join(',') == priorPage,
      'prior bytes changed',
    );
  });

  await run('strict IDs including the reserved bundled issue', (
    root,
    store,
  ) async {
    for (final number in [0, 1000, -1]) {
      rejects<FormatException>(() => store.install(manifest(number), {}));
    }
    rejects<FormatException>(
      () => store.install(manifest(2, date: '2026-02-31'), {}),
    );
    rejects<StateError>(() => store.install(manifest(1), images(manifest(1))));
    expect(!root.existsSync(), 'rejected package created an archive');
  });

  await run(
    'missing, extra, wrong and truncated image data preserve last good issue',
    (root, store) async {
      final two = manifest(2);
      store.install(two, images(two));
      final three = manifest(3);
      for (final invalid in [
        images(three)..remove(three.imageName(2)),
        images(three)..['extra.jpg'] = Uint8List(1),
        images(three)
          ..remove(three.imageName(1))
          ..['../w003_p01.jpg'] = Uint8List(3),
        images(three)..[three.imageName(2)] = Uint8List(1),
      ]) {
        rejects<FormatException>(() => store.install(three, invalid));
        expect(
          store.readIndex().single.number == 2,
          'incomplete package changed the catalog',
        );
        expect(root.listSync().length == 1, 'invalid package touched disk');
      }
    },
  );

  await run('abandoned staging is invisible and does not block retry', (
    root,
    store,
  ) async {
    final two = manifest(2);
    store.install(two, images(two));
    final three = manifest(3);
    final orphan = root.createTempSync('.lumo-news-stage-');
    File(
      '${orphan.path}/${three.imageName(1)}',
    ).writeAsBytesSync([1, 2, 3], flush: true);
    expect(store.readIndex().single.number == 2, 'partial stage was visible');
    store.install(three, images(three));
    expect(
      store.readIndex().first.number == 3 && orphan.existsSync(),
      'retry failed or touched another stage',
    );
  });

  await run(
    'same-byte retry is idempotent but conflicting bytes cannot replace it',
    (_, store) async {
      final two = manifest(2);
      store.install(two, images(two));
      expect(
        store.install(two, images(two)) ==
            LumoNewsArchiveInstallResult.alreadyInstalled,
        'retry rewrote edition',
      );
      rejects<StateError>(() => store.install(two, images(two, 7)));
      expect(
        store.imageFile(two, 1).readAsBytesSync().first == 1,
        'archive overwritten',
      );
    },
  );

  await run(
    'external damage does not hide the last good issue or permit a silent overwrite',
    (_, store) async {
      final two = manifest(2);
      final three = manifest(3);
      store.install(two, images(two));
      store.install(three, images(three));
      store.imageFile(three, 2).writeAsBytesSync([9]);
      expect(
        store.readIndex().single.number == 2,
        'damaged entry suppressed last good issue',
      );
      rejects<StateError>(() => store.install(three, images(three)));
      expect(
        store.imageFile(three, 2).readAsBytesSync().single == 9,
        'damaged original overwritten',
      );
    },
  );

  await run(
    'competing same-issue worker isolates publish once and reject conflicts',
    (root, store) async {
      final outcomes = await Future.wait([
        for (final variant in [1, 1, 7, 7])
          competingInstall(root.path, 2, variant),
      ]);
      expect(
        outcomes.where((value) => value == 'installed').length == 1,
        'multiple writers published',
      );
      expect(
        outcomes.where((value) => value == 'alreadyInstalled').length == 1,
        'same-byte retry not detected',
      );
      expect(
        outcomes.where((value) => value == 'conflict').length == 2,
        'conflicting retry not rejected',
      );
      expect(
        store.readIndex().single.number == 2,
        'competing writes damaged index',
      );
      expect(root.listSync().length == 1, 'worker left staging entries');
    },
  );

  await run(
    'parallel issues and out-of-order installs never move the catalog backwards',
    (root, store) async {
      final outcomes = await Future.wait([
        competingInstall(root.path, 4, 1),
        competingInstall(root.path, 3, 1),
      ]);
      expect(
        outcomes.every((value) => value == 'installed'),
        'independent issue lost',
      );
      final two = manifest(2);
      store.install(two, images(two));
      expect(
        store.readIndex().map((entry) => entry.number).join(',') == '4,3,2',
        'last good issue moved backwards',
      );
    },
  );
  print('$passed archive checks passed');
}
