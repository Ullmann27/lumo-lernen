import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/intro/lumo_start_intro.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  setUp(() {
    LumoStartIntroGate.debugReset();
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });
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

  // 11.12.2026 (Heinz): Der Einstieg erschien bei jeder Rückkehr aus einer
  // Aufgabe oder einem Spiel. Er gehört nur zum Öffnen der App.
  group('nur beim Öffnen der App', () {
    testWidgets(
        'wiederhergestellte Oberfläche nach Spiel oder Aufgabe: '
        'kein Einstieg', (tester) async {
      LumoStartIntroGate.debugEnabled = true;
      await LumoStartIntroGate.prepareStart(
          const [LumoStartIntroGate.restoredHostArgument]);
      expect(LumoStartIntroGate.hostRestored, isTrue);
      final sound = <String>[];
      await tester.pumpWidget(_app(sound: sound));
      await _loadPictures(tester);
      expect(find.text('Lumos Startseite'), findsOneWidget);
      expect(find.text('Überspringen'), findsNothing);
      expect(sound, isEmpty);
      expect(LumoStartIntroGate.playing.value, isFalse);
    });

    testWidgets('Neustart unmittelbar nach der letzten Nutzung: kein Einstieg',
        (tester) async {
      LumoStartIntroGate.debugEnabled = true;
      SharedPreferences.setMockInitialValues(<String, Object>{
        'lumo.app.active_at_ms': DateTime.now()
            .subtract(const Duration(seconds: 10))
            .millisecondsSinceEpoch,
      });
      await LumoStartIntroGate.prepareStart(const []);
      expect(LumoStartIntroGate.hostRestored, isFalse);
      final sound = <String>[];
      await tester.pumpWidget(_app(sound: sound));
      await _loadPictures(tester);
      expect(find.text('Lumos Startseite'), findsOneWidget);
      expect(find.text('Überspringen'), findsNothing);
      expect(sound, isEmpty);
    });

    // Hinweis zur Android-Abnahme (PR #607, 11.12.2026): Ein echtes Öffnen
    // über das App-Symbol kurz nach der letzten Nutzung (etwa nach
    // „Beenden erzwingen“) zeigt den Einstieg trotzdem genau einmal.
    testWidgets(
        'Öffnen über das App-Symbol kurz nach der letzten Nutzung: '
        'Einstieg genau einmal', (tester) async {
      LumoStartIntroGate.debugEnabled = true;
      SharedPreferences.setMockInitialValues(<String, Object>{
        'lumo.app.active_at_ms': DateTime.now()
            .subtract(const Duration(seconds: 10))
            .millisecondsSinceEpoch,
      });
      await LumoStartIntroGate.prepareStart(
          const [LumoStartIntroGate.launcherStartArgument]);
      expect(LumoStartIntroGate.launcherStart, isTrue);
      expect(LumoStartIntroGate.hostRestored, isFalse);
      final sound = <String>[];
      await tester.pumpWidget(_app(sound: sound));
      await _loadPictures(tester);
      expect(find.text('Überspringen'), findsOneWidget);
      expect(sound, ['play']);
      await tester.pump(const Duration(seconds: 9));
      expect(find.text('Lumos Startseite'), findsOneWidget);
      expect(find.text('Überspringen'), findsNothing);
      // Zurück ins Menü im selben App-Lauf: kein zweiter Einstieg.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(_app(sound: sound));
      await _loadPictures(tester);
      expect(find.text('Überspringen'), findsNothing);
      expect(sound.where((entry) => entry == 'play'), hasLength(1));
    });

    testWidgets('wiederhergestellter Host geht jeder Startmeldung vor',
        (tester) async {
      LumoStartIntroGate.debugEnabled = true;
      await LumoStartIntroGate.prepareStart(const [
        LumoStartIntroGate.restoredHostArgument,
        LumoStartIntroGate.launcherStartArgument,
      ]);
      expect(LumoStartIntroGate.hostRestored, isTrue);
      expect(LumoStartIntroGate.launcherStart, isFalse);
      final sound = <String>[];
      await tester.pumpWidget(_app(sound: sound));
      await _loadPictures(tester);
      expect(find.text('Lumos Startseite'), findsOneWidget);
      expect(find.text('Überspringen'), findsNothing);
      expect(sound, isEmpty);
    });

    test('Startentscheidung: Host-Meldung vor Zeitregel', () {
      final now = DateTime(2026, 12, 11, 9);
      LumoStartIntroGate.lastActive = now.subtract(const Duration(seconds: 5));
      LumoStartIntroGate.hostRestored = false;
      LumoStartIntroGate.launcherStart = false;
      expect(LumoStartIntroGate.freshEntry(now), isFalse);
      LumoStartIntroGate.launcherStart = true;
      expect(LumoStartIntroGate.freshEntry(now), isTrue);
      LumoStartIntroGate.hostRestored = true;
      expect(LumoStartIntroGate.freshEntry(now), isFalse);
      LumoStartIntroGate.hostRestored = false;
      LumoStartIntroGate.launcherStart = false;
      LumoStartIntroGate.lastActive = now.subtract(const Duration(minutes: 5));
      expect(LumoStartIntroGate.freshEntry(now), isTrue);
    });

    testWidgets('Öffnen nach einer Pause zeigt den Einstieg wie bisher',
        (tester) async {
      LumoStartIntroGate.debugEnabled = true;
      SharedPreferences.setMockInitialValues(<String, Object>{
        'lumo.app.active_at_ms': DateTime.now()
            .subtract(const Duration(minutes: 10))
            .millisecondsSinceEpoch,
      });
      await LumoStartIntroGate.prepareStart(const []);
      final sound = <String>[];
      await tester.pumpWidget(_app(sound: sound));
      await _loadPictures(tester);
      expect(find.text('Überspringen'), findsOneWidget);
      expect(sound, ['play']);
      await tester.pump(const Duration(seconds: 9));
      expect(find.text('Lumos Startseite'), findsOneWidget);
    });

    testWidgets(
        'erstes Öffnen ohne Vermerk zeigt den Einstieg und vermerkt '
        'die Nutzung', (tester) async {
      LumoStartIntroGate.debugEnabled = true;
      await LumoStartIntroGate.prepareStart(const []);
      expect(LumoStartIntroGate.lastActive, isNull);
      final sound = <String>[];
      await tester.pumpWidget(_app(sound: sound));
      await _loadPictures(tester);
      expect(find.text('Überspringen'), findsOneWidget);
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      final prefs = await SharedPreferences.getInstance();
      final mark = prefs.getInt('lumo.app.active_at_ms');
      expect(mark, isNotNull);
      expect(
        DateTime.now()
            .difference(DateTime.fromMillisecondsSinceEpoch(mark!))
            .abs(),
        lessThan(const Duration(minutes: 1)),
      );
      await tester.pump(const Duration(seconds: 9));
    });

    test('eine weit zurückgestellte Uhr gilt nicht als eben benutzt', () {
      final now = DateTime(2026, 12, 11, 9);
      LumoStartIntroGate.lastActive = now.add(const Duration(hours: 3));
      expect(LumoStartIntroGate.recentlyActive(now), isFalse);
      LumoStartIntroGate.lastActive =
          now.subtract(LumoStartIntroGate.recentUse);
      expect(LumoStartIntroGate.recentlyActive(now), isFalse);
      LumoStartIntroGate.lastActive = now.subtract(const Duration(seconds: 5));
      expect(LumoStartIntroGate.recentlyActive(now), isTrue);
    });
  });
}
