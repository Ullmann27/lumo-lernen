import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/lumo_news_archive_install.dart';
import 'package:lumo_lernen/features/news/lumo_news_screen.dart';

const _redJpeg =
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAoHBwgHBgoICAgLCgoLDhgQDg0NDh0VFhEYIx8lJCIfIiEmKzcvJik0KSEiMEExNDk7Pj4+JS5ESUM8SDc9Pjv/2wBDAQoLCw4NDhwQEBw7KCIoOzs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozv/wAARCAAFAAQDASIAAhEBAxEB/8QAFQABAQAAAAAAAAAAAAAAAAAAAAX/xAAUEAEAAAAAAAAAAAAAAAAAAAAA/8QAFQEBAQAAAAAAAAAAAAAAAAAABQf/xAAUEQEAAAAAAAAAAAAAAAAAAAAA/9oADAMBAAIRAxEAPwCMAFVJ/9k=';
const _blueJpeg =
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAoHBwgHBgoICAgLCgoLDhgQDg0NDh0VFhEYIx8lJCIfIiEmKzcvJik0KSEiMEExNDk7Pj4+JS5ESUM8SDc9Pjv/2wBDAQoLCw4NDhwQEBw7KCIoOzs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozs7Ozv/wAARCAAFAAQDASIAAhEBAxEB/8QAFQABAQAAAAAAAAAAAAAAAAAAAAb/xAAUEAEAAAAAAAAAAAAAAAAAAAAA/8QAFQEBAQAAAAAAAAAAAAAAAAAABgf/xAAUEQEAAAAAAAAAAAAAAAAAAAAA/9oADAMBAAIRAxEAPwCaAUcff//Z';

class _MagazineBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key.startsWith('assets/lumo_news/')) {
      return ByteData.sublistView(File(key).readAsBytesSync());
    }
    return rootBundle.load(key);
  }
}

Finder _issue(int number) => find.byKey(ValueKey('lumo-news-issue-$number'));

ImageProvider _originalProvider(Image widget) {
  final provider = widget.image;
  return provider is ResizeImage ? provider.imageProvider : provider;
}

Future<void> _waitFor(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 150; attempt++) {
    await tester.pump(const Duration(milliseconds: 16));
    if (finder.evaluate().isNotEmpty) return;
    await tester
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
  }
  expect(finder, findsWidgets);
}

void main() {
  testWidgets(
      'embedded issue and installed JPEG pages coexist; broken copies stay hidden',
      (tester) async {
    final temp = Directory.systemTemp.createTempSync('lumo-news-reader-');
    addTearDown(() => temp.deleteSync(recursive: true));
    final red = base64Decode(_redJpeg);
    final blue = base64Decode(_blueJpeg);
    final installer = LumoNewsArchiveInstaller(temp, bundledIssueNumbers: {});
    LumoNewsArchiveManifest install(int number, String title) {
      final entry = LumoNewsArchiveManifest(
        number: number,
        date: '2026-12-11',
        title: title,
        pages: ['Synthetischer Lesetext eins.', 'Synthetischer Lesetext zwei.'],
        pageByteLengths: [red.length, blue.length],
      );
      installer
          .install(entry, {entry.imageName(1): red, entry.imageName(2): blue});
      return entry;
    }

    install(1, 'Darf das Original nicht ersetzen');
    install(2, 'Synthetische Ausgabe zwei');
    final truncated = install(3, 'Unvollständiges Archiv');
    installer.imageFile(truncated, 2).writeAsBytesSync([0xff, 0xd8]);
    final corrupt = install(4, 'Beschädigtes Bild bei gleicher Länge');
    final invalid = Uint8List(blue.length)
      ..[0] = 0xff
      ..[1] = 0xd8
      ..[blue.length - 2] = 0xff
      ..[blue.length - 1] = 0xd9;
    installer.imageFile(corrupt, 2).writeAsBytesSync(invalid);
    final stage = temp.createTempSync('.lumo-news-stage-');
    File('${stage.path}/w005_p01.jpg').writeAsBytesSync(red);

    final archiveReady = Completer<Directory?>();
    await tester.pumpWidget(DefaultAssetBundle(
      bundle: _MagazineBundle(),
      child: MaterialApp(
          home: LumoNewsScreen(archiveDirectory: () => archiveReady.future)),
    ));
    await _waitFor(tester, _issue(1));
    expect(_issue(2), findsNothing);
    archiveReady.complete(temp);
    await _waitFor(tester, _issue(2));
    expect(_issue(1), findsOneWidget);
    expect(find.text('Darf das Original nicht ersetzen'), findsNothing);
    for (final absent in [3, 4, 5]) {
      expect(_issue(absent), findsNothing);
    }
    final original = tester.widget<Image>(
        find.descendant(of: _issue(1), matching: find.byType(Image)));
    expect((_originalProvider(original) as AssetImage).assetName,
        'assets/lumo_news/w001_p01.jpg');

    await tester.tap(_issue(2));
    await tester.pumpAndSettle();
    expect(find.text('LUMO News · Woche 02'), findsOneWidget);

    Future<void> page(int number) async {
      final localPage = find.descendant(
        of: find.byType(PageView),
        matching: find.byWidgetPredicate((widget) {
          if (widget is! Image) return false;
          final provider = _originalProvider(widget);
          return provider is FileImage &&
              provider.file.path.endsWith('w002_p0$number.jpg');
        }),
      );
      await _waitFor(
          tester,
          find.descendant(
              of: localPage,
              matching: find.byWidgetPredicate(
                  (widget) => widget is RawImage && widget.image != null)));
      expect(find.text('Seite $number von 2'), findsOneWidget);
    }

    await page(1);
    await tester.tap(find.byTooltip('Nächste Seite'));
    await tester.pumpAndSettle();
    await page(2);

    await tester.tap(find.byTooltip('Seite vergrößern'));
    await tester.pumpAndSettle();
    final zoom = find.descendant(
        of: find.byType(InteractiveViewer), matching: find.byType(Image));
    final zoomImage =
        _originalProvider(tester.widget<Image>(zoom)) as FileImage;
    expect(zoomImage.file.path, endsWith('w002_p02.jpg'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('unavailable private storage leaves the embedded archive usable',
      (tester) async {
    await tester.pumpWidget(DefaultAssetBundle(
      bundle: _MagazineBundle(),
      child: MaterialApp(
          home: LumoNewsScreen(
        archiveDirectory: () async =>
            throw const FileSystemException('test-only'),
      )),
    ));
    await _waitFor(tester, _issue(1));
    expect(_issue(2), findsNothing);
    expect(find.text('Archiv erneut öffnen'), findsNothing);
  });
}
