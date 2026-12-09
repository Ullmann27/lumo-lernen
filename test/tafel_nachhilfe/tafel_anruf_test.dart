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

/// Echter Anrufbildschirm, offline (ohne Server): Das Kind schreibt die
/// Aufgabe in den Chat, LUMO erkennt sie und zeichnet sie auf die Tafel.
void main() {
  const output = String.fromEnvironment('LUMO_CAPTURE');

  testWidgets('Chat-Aufgabe → Tafel: schriftlich, Einmaleins, Adjektiv',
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

    // Schriftliches Plus mit Zahlwörtern, wie ein Kind es sagt.
    await send('Was ist dreihundertsiebenundvierzig plus 285?');
    expect(find.byKey(const ValueKey('lumo-board-column-col-0')), findsOneWidget);
    expect(find.text('Was ist 7 + 5?'), findsWidgets);
    await send('12');
    expect(find.byKey(const ValueKey('lumo-board-carry-col-1')), findsOneWidget);
    await capture('anruf_schriftlich_merkzahl');
    await send('13');
    await send('6');
    expect(find.text('632'), findsWidgets);

    // Neue Aufgabe: Einmaleins mit Merkhilfe (Anker 5 · 8).
    await send('Wie merke ich mir 7 mal 8?');
    expect(find.text('Was ist 5 · 8?'), findsWidgets);
    // Antworten im Chat gehören zur offenen Tafelfrage.
    await send('40');
    expect(find.byKey(const ValueKey('lumo-board-array-feld')), findsOneWidget);
    await capture('anruf_einmaleins_7mal8');
    await send('16');
    await send('56');
    expect(find.textContaining('56'), findsWidgets);

    // Deutsch: Adjektiv finden.
    await send('Finde das Adjektiv: Der kleine Hund bellt.');
    expect(find.byKey(const ValueKey('lumo-board-words-satz')), findsOneWidget);
    await send('kleine');
    expect(find.text('Wiewort'), findsWidgets);
    await capture('anruf_adjektiv');

    await t.pumpWidget(const SizedBox.shrink());
    await frames();
    app.dispose();
    expect(t.takeException(), isNull);
  });
}
