import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/intro/lumo_start_intro.dart';

/// 1×1-PNG, damit der Einstieg im Test ohne die große Bilddatei läuft.
final _pixel = MemoryImage(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
    '60e6kgAAAABJRU5ErkJggg==',
  ),
);

Widget _app({
  bool skip = false,
  bool reduceMotion = false,
  required List<String> sound,
}) {
  return MediaQuery(
    data: MediaQueryData(
      size: const Size(412, 915),
      disableAnimations: reduceMotion,
    ),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: LumoStartIntroGate(
        skip: skip,
        clip: _pixel,
        finalFrame: _pixel,
        playSound: () async => sound.add('play'),
        stopSound: () async => sound.add('stop'),
        child: const Center(child: Text('Lumos Startseite')),
      ),
    ),
  );
}

Future<void> _loadPictures(WidgetTester tester) async {
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 60));
  });
  await tester.pump();
  await tester.pump();
}

void main() {
  setUp(LumoStartIntroGate.debugReset);
  tearDown(LumoStartIntroGate.debugReset);

  testWidgets('in Tests bleibt der Einstieg aus und die App ist sofort da',
      (tester) async {
    final sound = <String>[];
    await tester.pumpWidget(_app(sound: sound));
    expect(find.text('Lumos Startseite'), findsOneWidget);
    expect(find.text('Überspringen'), findsNothing);
    expect(sound, isEmpty);
  });

  testWidgets('läuft einmal, zeigt das Zeichen und gleitet in die App',
      (tester) async {
    LumoStartIntroGate.debugEnabled = true;
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final sound = <String>[];
    await tester.pumpWidget(_app(sound: sound));
    await _loadPictures(tester);

    expect(find.text('Überspringen'), findsOneWidget);
    expect(find.text('Lumos Startseite'), findsNothing,
        reason: 'Die App wird erst kurz vor dem Übergang aufgebaut.');
    expect(sound, ['play']);

    await tester
        .pump(LumoStartIntroGate.logoAt + const Duration(milliseconds: 800));
    expect(find.byKey(const ValueKey('lumo-start-intro-logo')), findsOneWidget);
    expect(find.text('Entdecken.  Spielen.  Verstehen.'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('Lumos Startseite'), findsOneWidget,
        reason: 'Vor dem Übergleiten steht die App schon darunter.');

    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.text('Überspringen'), findsNothing);
    expect(find.byKey(const ValueKey('lumo-start-intro-logo')), findsNothing);
    expect(find.text('Lumos Startseite'), findsOneWidget);
    expect(sound.last, 'stop');

    // Ein zweiter Aufbau im selben App-Start zeigt den Einstieg nicht erneut.
    await tester.pumpWidget(const SizedBox.shrink());
    sound.clear();
    await tester.pumpWidget(_app(sound: sound));
    await _loadPictures(tester);
    expect(find.text('Überspringen'), findsNothing);
    expect(find.text('Lumos Startseite'), findsOneWidget);
    expect(sound, isEmpty);
  });

  testWidgets('Tippen überspringt sofort und stoppt den Ton', (tester) async {
    LumoStartIntroGate.debugEnabled = true;
    final sound = <String>[];
    await tester.pumpWidget(_app(sound: sound));
    await _loadPictures(tester);
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tapAt(const Offset(200, 400));
    await tester.pump();
    expect(sound, containsAllInOrder(['play', 'stop']));
    expect(find.text('Lumos Startseite'), findsOneWidget);

    await tester.pump(LumoStartIntroGate.glideLength);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Überspringen'), findsNothing);
    expect(find.text('Lumos Startseite'), findsOneWidget);
  });

  testWidgets('Start über einen Link kommt ohne Einstieg ans Ziel',
      (tester) async {
    LumoStartIntroGate.debugEnabled = true;
    final sound = <String>[];
    await tester.pumpWidget(_app(skip: true, sound: sound));
    await _loadPictures(tester);
    expect(find.text('Lumos Startseite'), findsOneWidget);
    expect(find.text('Überspringen'), findsNothing);
    expect(sound, isEmpty);
  });

  testWidgets('ohne Animationen entfällt der Einstieg', (tester) async {
    LumoStartIntroGate.debugEnabled = true;
    final sound = <String>[];
    await tester.pumpWidget(_app(reduceMotion: true, sound: sound));
    await _loadPictures(tester);
    expect(find.text('Lumos Startseite'), findsOneWidget);
    expect(find.text('Überspringen'), findsNothing);
    expect(sound, isEmpty);
  });

  testWidgets('breiter Schirm: Zeichen steht links, nichts läuft über',
      (tester) async {
    LumoStartIntroGate.debugEnabled = true;
    tester.view.physicalSize = const Size(1920, 1200);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.reset);
    final sound = <String>[];
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: LumoStartIntroGate(
          clip: _pixel,
          finalFrame: _pixel,
          playSound: () async => sound.add('play'),
          stopSound: () async => sound.add('stop'),
          child: const SizedBox.expand(),
        ),
      ),
    );
    await _loadPictures(tester);
    await tester
        .pump(LumoStartIntroGate.logoAt + const Duration(milliseconds: 900));
    final logo = tester.getRect(
      find.byKey(const ValueKey('lumo-start-intro-logo')),
    );
    expect(logo.right, lessThan(1280 * 0.42));
    expect(logo.left, greaterThanOrEqualTo(0));
    expect(find.text('Entdecken.\nSpielen.\nVerstehen.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 4));
  });
}
