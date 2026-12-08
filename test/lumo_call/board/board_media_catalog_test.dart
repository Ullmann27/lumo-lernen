import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_media_catalog.dart';
import 'package:lumo_lernen/features/tutoring/lumo_board_graphics.dart';

class _Fetcher implements LumoBoardMediaFetcher {
  _Fetcher(this.bytes);
  final Uint8List? bytes;
  final requests = <String>[];
  @override
  Future<Uint8List?> fetch(String mediaId) async {
    requests.add(mediaId);
    return bytes;
  }
}

LumoMediaEntry _remote(String id, Uint8List bytes) => LumoMediaEntry(
      id: id,
      title: 'Test',
      topic: 'Test',
      kind: LumoMediaKind.image,
      availability: LumoMediaAvailability.remote,
      gradeMin: 1,
      gradeMax: 4,
      sources: const [LumoMediaSource('Quelle', 'https://de.wikipedia.org/wiki/Keimung')],
      license: 'CC BY 4.0 (Test)',
      attribution: 'Testperson',
      review: LumoMediaReview.approved,
      reviewNote: 'Test',
      altText: 'Test',
      sha256: sha256.convert(bytes).toString(),
      bytes: bytes.length,
    );

void main() {
  const catalog = LumoBoardMediaCatalog.core;

  test('jeder freigegebene Eintrag hat Quelle, Einzel-Lizenz, Attribution, Stufe, ID', () {
    final ids = <String>{};
    for (final e in catalog.entries) {
      expect(ids.add(e.id), isTrue, reason: 'doppelte ID ${e.id}');
      expect(LumoBoardMediaCatalog.idPattern.hasMatch(e.id), isTrue, reason: e.id);
      expect(e.gradeMin, inInclusiveRange(1, 4));
      expect(e.gradeMax, inInclusiveRange(e.gradeMin, 4));
      expect(e.altText, isNotEmpty);
      if (!e.approved) continue;
      expect(e.license, isNotEmpty, reason: e.id);
      expect(e.attribution, isNotEmpty, reason: e.id);
      expect(e.sources, isNotEmpty, reason: e.id);
      for (final s in e.sources) {
        expect(s.url, startsWith('https://'), reason: e.id);
      }
    }
  });

  test('Offline-Kernbibliothek: jede Vektorgrafik ist wirklich gezeichnet', () {
    final offline = catalog.entries
        .where((e) => e.approved && e.availability == LumoMediaAvailability.offline);
    expect(offline, isNotEmpty);
    for (final e in offline) {
      expect(e.kind, LumoMediaKind.vector);
      expect(LumoBoardGraphics.painterFor(e.id, 1), isNotNull, reason: e.id);
    }
    expect(LumoBoardGraphics.ids, {for (final e in offline) e.id});
  });

  test('Video ohne Lizenz ist angemeldet, aber nicht freigegeben', () {
    final v = catalog.byId('sachkunde.pflanze.keimung_zeitraffer')!;
    expect(v.approved, isFalse);
    expect(LumoBoardMediaLibrary().resolveNow(v.id), isA<LumoMediaFallback>());
  });

  test('Server-Kopie assets/lumo_board/media_catalog.json ist aktuell', () {
    final file = jsonDecode(File('assets/lumo_board/media_catalog.json').readAsStringSync());
    expect(file, jsonDecode(jsonEncode(catalog.toJson())),
        reason: 'dart run tool/lumo_board/export_media_catalog.dart ausführen');
  });

  test('Remote: nur Katalog-ID in der Anfrage, SHA-256 geprüft, Ersatzgrafik offline', () async {
    final good = Uint8List.fromList(List.generate(64, (i) => i));
    final entry = _remote('test.bild.gut', good);
    final lib = LumoBoardMediaLibrary(
        catalog: LumoBoardMediaCatalog([entry]), fetcher: _Fetcher(good));
    expect(lib.resolveNow('test.bild.gut'), isA<LumoMediaFallback>());
    final r = await lib.resolve('test.bild.gut');
    expect(r, isA<LumoMediaBytes>());
    expect((lib.fetcher as _Fetcher).requests, ['test.bild.gut']);
    expect(lib.resolveNow('test.bild.gut'), isA<LumoMediaBytes>(), reason: 'aus dem Cache');

    final bad = LumoBoardMediaLibrary(
        catalog: LumoBoardMediaCatalog([entry]),
        fetcher: _Fetcher(Uint8List.fromList([1, 2, 3])));
    final rb = await bad.resolve('test.bild.gut');
    expect((rb as LumoMediaFallback).reason, 'Prüfsumme falsch');

    final off = LumoBoardMediaLibrary(catalog: LumoBoardMediaCatalog([entry]));
    expect(((await off.resolve('test.bild.gut')) as LumoMediaFallback).reason, 'offline');
    expect(LumoBoardMediaLibrary().resolveNow('gibt.es.nicht'), isA<LumoMediaFallback>());
  });

  test('kleiner LRU-Cache verdrängt das älteste Medium', () async {
    final a = Uint8List(600), b = Uint8List.fromList(List.filled(600, 1));
    final ea = _remote('test.a', a), eb = _remote('test.b', b);
    final lib = LumoBoardMediaLibrary(
        catalog: LumoBoardMediaCatalog([ea, eb]),
        fetcher: _MapFetcher({'test.a': a, 'test.b': b}),
        maxCacheBytes: 1000);
    await lib.resolve('test.a');
    await lib.resolve('test.b');
    expect(lib.cachedIds, ['test.b']);
    expect(lib.cacheBytes, 600);
  });
}

class _MapFetcher implements LumoBoardMediaFetcher {
  _MapFetcher(this.map);
  final Map<String, Uint8List> map;
  @override
  Future<Uint8List?> fetch(String mediaId) async => map[mediaId];
}
