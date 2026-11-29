import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/kart_friends/kart_friend_ghost.dart';

/// Die Datei stammt aus dem Godot-Test kart_friend_duel_regression.gd (Rückspiel-Geist).
Uint8List _fixture() =>
    File('test/fixtures/kart_friend_ghost_lena.lumogeist').readAsBytesSync();

/// Ersetzt den Vornamen und rechnet die Prüfsumme neu (prüft die Inhaltsregeln).
Uint8List _withName(Uint8List data, List<int> name) {
  var at = 5;
  for (var i = 0; i < 5; i++) {
    at += 1 + data[at];
  }
  final oldLength = data[at];
  final body = <int>[
    ...data.sublist(0, at),
    name.length,
    ...name,
    ...data.sublist(at + 1 + oldLength, data.length - 8),
  ];
  return Uint8List.fromList([
    ...body,
    ...sha256.convert(body).bytes.sublist(0, 8),
  ]);
}

/// Changes a header field without touching the recorded driving payload.
Uint8List _withHeaderText(Uint8List data, int index, String value) {
  var at = 5;
  for (var i = 0; i < index; i++) {
    at += 1 + data[at];
  }
  final encoded = utf8.encode(value);
  final body = <int>[
    ...data.sublist(0, at),
    encoded.length,
    ...encoded,
    ...data.sublist(at + 1 + data[at], data.length - 8),
  ];
  return Uint8List.fromList([...body, ...sha256.convert(body).bytes.take(8)]);
}

Uint8List _withTime(Uint8List data, int milliseconds) {
  var at = 5;
  for (var i = 0; i < 6; i++) {
    at += 1 + data[at];
  }
  final body = Uint8List.fromList(data.sublist(0, data.length - 8));
  ByteData.sublistView(body).setUint32(at, milliseconds, Endian.little);
  return Uint8List.fromList([...body, ...sha256.convert(body).bytes.take(8)]);
}

void main() {
  test('Godot-Geist wird gelesen: Name, Strecke, Zeit, Textform', () {
    final result = KartFriendGhost.read(_fixture());
    expect(result.message, isNull);
    final ghost = result.ghost!;
    expect(ghost.name, 'Lena');
    expect(ghost.track, 'sonnenhafen');
    expect(ghost.trackName, 'Sonnenhafen');
    expect(ghost.timeMs, greaterThan(5000));
    expect(ghost.timeText, matches(RegExp(r'^\d+:\d\d,\d$')));
    expect(KartFriendGhost.isLaunchText(ghost.launchText), isTrue);
    expect(ghost.launchText.contains('='), isFalse);
  });

  test('Windwerk-Geist zeigt den Namen der neuen Rennstrecke', () {
    final source = _fixture();
    final track = 'windwerk_3000'.codeUnits;
    final body = [
      ...source.sublist(0, 5),
      track.length,
      ...track,
      ...source.sublist(6 + source[5], source.length - 8),
    ];
    final data = Uint8List.fromList([
      ...body,
      ...sha256.convert(body).bytes.take(8),
    ]);
    expect(KartFriendGhost.read(data).ghost?.trackName, 'Lumos Windwerk');
  });

  test(
    'Neue Streckennamen und Aufzeichnungsrevision bleiben beim Teilen erhalten',
    () {
      const tracks = {
        'riesengarten_2400': 'Riesengarten',
        'vulkanexpress_3100': 'Vulkanexpress',
        'wolkensturm_3300': 'Wolkensturm',
        'kristallflut_2800': 'Kristallflut',
        'apex_lagune': 'Apex-Lagune',
        'tiefenrausch': 'Tiefenrausch',
      };
      // Only the host envelope is under test. Godot still validates the complete
      // driving line and rejects an obsolete course revision before replay.
      for (final track in tracks.entries) {
        for (final revision in ['old:road:1', 'refresh:road:2']) {
          final data = _withHeaderText(
            _withHeaderText(_fixture(), 0, track.key),
            1,
            revision,
          );
          final result = KartFriendGhost.read(data);
          expect(result.message, isNull);
          final ghost = result.ghost!;
          expect(ghost.track, track.key);
          expect(ghost.trackName, track.value);
          expect(ghost.bytes, orderedEquals(data));
          final encoded = ghost.launchText.substring(
            KartFriendGhost.textPrefix.length,
          );
          expect(
            base64Url.decode(base64Url.normalize(encoded)),
            orderedEquals(data),
          );
        }
      }
    },
  );

  test('Gerundete Zehntelsekunden werden in die nächste Minute übernommen', () {
    const cases = {
      59949: '0:59,9',
      59950: '1:00,0',
      59999: '1:00,0',
      60000: '1:00,0',
      119949: '1:59,9',
      119950: '2:00,0',
      1200000: '20:00,0',
    };
    for (final entry in cases.entries) {
      final ghost = KartFriendGhost.read(
        _withTime(_fixture(), entry.key),
      ).ghost!;
      expect(ghost.timeText, entry.value);
    }
  });

  test('leere, zu große und fremde Dateien werden abgelehnt', () {
    expect(KartFriendGhost.read(null).ghost, isNull);
    expect(KartFriendGhost.read(Uint8List(0)).message, 'Die Datei ist leer.');
    expect(KartFriendGhost.read(Uint8List(65537)).message, contains('zu groß'));
    expect(
      KartFriendGhost.read(Uint8List.fromList('%PDF-1.7'.codeUnits)).message,
      'Das ist kein Lumo-Geist.',
    );
  });

  test('jedes gekippte Byte und jede Kürzung wird abgelehnt', () {
    final data = _fixture();
    var rejected = 0;
    for (var i = 0; i < data.length; i += 7) {
      final broken = Uint8List.fromList(data);
      broken[i] ^= 0x10;
      if (KartFriendGhost.read(broken).ghost == null) rejected++;
    }
    expect(rejected, (data.length + 6) ~/ 7);
    expect(
      KartFriendGhost.read(
        Uint8List.sublistView(data, 0, data.length - 1),
      ).ghost,
      isNull,
    );
    expect(
      KartFriendGhost.read(Uint8List.fromList([...data, 0])).ghost,
      isNull,
    );
  });

  test('neueres Format bekommt einen Aktualisieren-Hinweis', () {
    final data = Uint8List.fromList(_fixture());
    data[4] = 2;
    expect(KartFriendGhost.read(data).message, contains('aktualisieren'));
  });

  test('Name mit Steuerzeichen wird trotz gültiger Prüfsumme abgelehnt', () {
    final data = _fixture();
    expect(
      KartFriendGhost.read(_withName(data, 'Mia'.codeUnits)).ghost?.name,
      'Mia',
    );
    expect(
      KartFriendGhost.read(_withName(data, 'Mi\na'.codeUnits)).ghost,
      isNull,
    );
    expect(
      KartFriendGhost.read(_withName(data, '<b>'.codeUnits)).ghost,
      isNull,
    );
  });

  test('Startoption nur in der geprüften Textform', () {
    expect(KartFriendGhost.isLaunchText('LUMOGEIST1:abc'), isFalse);
    expect(KartFriendGhost.isLaunchText('http://example.com'), isFalse);
    expect(KartFriendGhost.isLaunchText('LUMOGEIST1:${'A' * 40}+'), isFalse);
  });
}
