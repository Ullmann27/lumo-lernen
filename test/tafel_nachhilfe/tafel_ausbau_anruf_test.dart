import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/core/parent_lock.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_parent_policy.dart';
import 'package:lumo_lernen/features/tutoring/lumo_board_bausteine.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kein Audio-Plugin im Host-Test: Text-Fallback wie im echten Gerät ohne Ton.
class _StilleStimme implements LumoVoice {
  final gesagt = <String>[];
  @override
  Future<void> stop() async {}
  @override
  Future<bool> speakAndWaitCompleted(String text,
      {VoiceStyle style = VoiceStyle.warm,
      double speedFactor = 1,
      bool allowLocalLessonSpeech = false}) async {
    gesagt.add(text);
    return false;
  }

  @override
  Future<bool> speakBundledWebsiteRecording(String text,
      {double speedFactor = 1}) async {
    gesagt.add(text);
    return false;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Tafel-Ausbau „Lumo anrufen“ (14.12.2026) im echten Anrufbildschirm,
/// offline (ohne Server): Staatskunde-Grundbegriff, Zahlenstrahl, Brüche mit
/// wegfliegenden Stücken und selbst bauen, Geld.
void main() {
  const output = String.fromEnvironment('LUMO_CAPTURE');

  testWidgets('Tafel-Ausbau im Anruf: Politik-Grundbegriff, Zahlenstrahl, Bruch, Geld',
      (t) async {
    LumoVoiceClips.useWebsiteVoice();
    await t.runAsync(() => LumoVoiceClips.ensureFreeLoaded());
    SharedPreferences.setMockInitialValues({});
    final app = LumoAppState();
    final repo = LumoCallPolicyRepository();
    await ParentLock.instance.enable('4826');
    final stimme = _StilleStimme();
    final key = GlobalKey();
    if (output.isNotEmpty) {
      await (FontLoader('MaterialIcons')
            ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
          .load();
      await (FontLoader('Nunito')
            ..addFont(rootBundle.load('assets/fonts/Nunito-Regular.ttf')))
          .load();
    }
    await t.binding.setSurfaceSize(const Size(412, 1000));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(fontFamily: 'Nunito'),
            home: LumoCallScreen(
                appState: app,
                repository: repo,
                voice: stimme,
                readVerifiedMinutes: (_) async =>
                    const Duration(minutes: 10)))));
    await t.pump();
    Finder by(String k) => find.byKey(ValueKey('lumo-call-$k'));
    Future<void> frames() async {
      for (var i = 0; i < 40; i++) {
        await t.runAsync(() => Future<void>.delayed(Duration.zero));
        await t.pump(const Duration(milliseconds: 500));
      }
    }

    Future<void> tap(Finder f) async {
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      await t.pump();
    }

    Future<void> send(String s) async {
      await t.ensureVisible(by('input'));
      await t.enterText(by('input'), s);
      await tap(find.byTooltip('Senden'));
      t.testTextInput.hide();
      await frames();
    }

    Future<void> capture(String name) async {
      if (output.isEmpty) return;
      await frames();
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 1.5);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        await File('$output/$name.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    await tap(find.text('Eltern: Einstellungen'));
    await t.pump(const Duration(milliseconds: 500));
    await t.enterText(find.byType(TextField), '4826');
    await tap(find.text('Öffnen'));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    await tap(find.text('LUMO anrufen erlauben'));
    await tap(find.text('Fertig'));
    await t.pump(const Duration(milliseconds: 500));
    await tap(by('start'));

    const stopp = 'Darüber kann ich nicht sprechen';

    // Personen und Parteien bleiben gesperrt: fester Satz, keine Tafel.
    await send('Was macht ein Politiker?');
    expect(find.textContaining(stopp), findsWidgets);
    expect(find.byKey(const ValueKey('lumo-board-process-kette')), findsNothing);

    // Der neutrale Grundbegriff bekommt die feste Offline-Tafel.
    await send('Was ist Politik?');
    expect(find.byKey(const ValueKey('lumo-board-process-kette')), findsOneWidget);
    await capture('ausbau_politik_1');
    await send('Regeln für alle');
    expect(find.byType(LumoBoardBalkenBild), findsOneWidget);
    await capture('ausbau_politik_2');
    await send('Zoo');
    await send('ja');
    expect(find.textContaining('Das war die Tafel dazu'), findsWidgets);

    // Zahlenstrahl Schritt für Schritt (statt der festen Übungsstunde).
    await send('Zeig mir 37 + 25 am Zahlenstrahl');
    expect(find.byType(LumoBoardZahlenstrahlBild), findsOneWidget);
    await send('40');
    await send('60');
    await capture('ausbau_zahlenstrahl');
    await send('62');
    expect(find.textContaining('Also ist 37 plus 25 gleich 62'), findsWidgets);

    // Brüche: zwei Achtel fliegen weg.
    await send('5/8 - 2/8');
    expect(find.byType(LumoBoardBruchBild), findsOneWidget);
    await capture('ausbau_bruch_minus');
    await send('3');
    expect(find.text('5/8 − 2/8 = 3/8'), findsWidgets);
    await capture('ausbau_bruch_ergebnis');
    await send('ja');
    final bau = find.byKey(const ValueKey('lumo-board-fraction-done-bau'));
    expect(bau, findsOneWidget);
    var ziel = 0;
    for (var i = 1; i <= 7; i++) {
      if (find.text('Baue $i/8').evaluate().isNotEmpty) ziel = i;
    }
    expect(ziel, greaterThan(0));
    for (var i = 0; i < ziel; i++) {
      final f = find.byKey(ValueKey('lumo-board-fraction-bau-$i'));
      await t.ensureVisible(f);
      await t.pump();
      await t.tapAt(t.getCenter(f));
      await t.pump(const Duration(milliseconds: 300));
    }
    await capture('ausbau_bruch_bauen');
    await tap(bau);
    await frames();
    expect(find.text('$ziel/8 gebaut'), findsWidgets);
    await capture('ausbau_bruch_gebaut');

    // Wissenstafel Steuern bis zur Klassenkasse.
    await send('Was sind Steuern?');
    await send('Erwachsene, Firmen');
    await send('Schulen, Straßen');
    expect(find.byType(LumoBoardGeldBild), findsOneWidget);
    await capture('ausbau_steuern');
    await send('8');
    expect(find.textContaining('Das war die Tafel dazu'), findsWidgets);

    await t.pumpWidget(const SizedBox.shrink());
    await frames();
    app.dispose();
    expect(t.takeException(), isNull);
  });
}
