import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'dart:io';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_speech_listener.dart';
import 'package:lumo_lernen/core/parent_lock.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_parent_policy.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_screen.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_board_view.dart';

// The host test has no Android audio plugin. Verify requested original clips
// and exercise the real text fallback when playback fails.
class _UnavailableAudio implements LumoVoice {
  final requested = <String>[];
  @override
  Future<void> stop() async {}
  @override
  Future<bool> speakAndWaitCompleted(String text,
      {VoiceStyle style = VoiceStyle.warm,
      double speedFactor = 1,
      bool allowLocalLessonSpeech = false}) async {
    requested.add(text);
    return false;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _OneTurnMic extends LumoSpeechListener {
  ValueChanged<String>? finalResult;
  int starts = 0;

  @override
  Future<void> startListening({
    ValueChanged<String>? onResult,
    ValueChanged<String>? onFinalResult,
    VoidCallback? onNoMatch,
  }) async {
    starts++;
    finalResult = onFinalResult;
  }

  @override
  Future<void> cancel() async {}
}

void main() {
  testWidgets('one authorized microphone turn opens and voices the right board',
      (t) async {
    LumoVoiceClips.useWebsiteVoice();
    await t.runAsync(() => LumoVoiceClips.ensureFreeLoaded());
    SharedPreferences.setMockInitialValues({});
    final app = LumoAppState();
    final repo = LumoCallPolicyRepository();
    final audio = _UnavailableAudio();
    final mic = _OneTurnMic();
    await ParentLock.instance.enable('4826');
    final owner = await app.captureLearningProfile();
    await repo.save(owner.studentId,
        const LumoCallParentPolicy(approved: true, micApproved: true));
    await t.binding.setSurfaceSize(const Size(320, 900));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
            appState: app,
            repository: repo,
            voice: audio,
            speechListener: mic)));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('lumo-call-start')));
    await t.pump();
    final boardView = find.byType(LumoCallBoardView);
    expect(boardView, findsNothing);
    expect(mic.starts, 0);

    final speech = find.text('Sprechen');
    await t.ensureVisible(speech);
    await t.tap(speech);
    await t.pump();
    expect(mic.starts, 1);
    final captured = mic.finalResult!;
    captured('Ich kenne mich bei der Fünferreihe nicht aus.');
    await t.pump();
    expect(boardView, findsOneWidget);
    final board = t.widget<LumoCallBoardView>(boardView).board;
    expect([board.rows, board.cols], [1, 5]);
    expect(
        audio.requested, contains('Eine Reihe mit 5 Kugeln. Einmal 5 ist 5.'));
    captured('Die Neunerreihe bitte');
    await t.pump();
    expect(t.widget<LumoCallBoardView>(boardView).board.cols, 5);
    expect(mic.starts, 1);

    await t.ensureVisible(speech);
    await t.tap(speech);
    await t.pump();
    expect(mic.starts, 2);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    mic.finalResult!('Die Zehnerreihe bitte');
    await t.pump();
    expect(t.widget<LumoCallBoardView>(boardView).board.cols, 5);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump(const Duration(minutes: 1));
    app.dispose();
  });

  testWidgets('Ein Anruf über vier Breiten, Pause, Rechenwechsel und Ende',
      (t) async {
    LumoVoiceClips.useWebsiteVoice();
    await t.runAsync(() => LumoVoiceClips.ensureFreeLoaded());
    expect(LumoVoiceClips.freeCount, greaterThan(0));
    SharedPreferences.setMockInitialValues({});
    final app = LumoAppState();
    final repo = LumoCallPolicyRepository();
    await ParentLock.instance.enable('4826');
    final audio = _UnavailableAudio();
    final key = GlobalKey();
    const output = String.fromEnvironment('LUMO_CAPTURE');
    if (output.isNotEmpty) {
      await (FontLoader('MaterialIcons')
            ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
          .load();
      await (FontLoader('Nunito')
            ..addFont(rootBundle.load('assets/fonts/Nunito-Regular.ttf')))
          .load();
    }
    Future<void> size(double w) async {
      await t.binding.setSurfaceSize(Size(w, 900));
      await t.pump();
    }

    addTearDown(() => t.binding.setSurfaceSize(null));
    await size(320);
    await t.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(fontFamily: 'Nunito'),
            home: LumoCallScreen(
                appState: app, repository: repo, voice: audio))));
    await t.pump();
    Finder by(String k) => find.byKey(ValueKey('lumo-call-$k'));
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
      await t.pump();
    }

    Future<void> capture(String name) async {
      if (output.isEmpty) return;
      for (int i = 0; i < 12; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)));
        await t.pump(const Duration(milliseconds: 40));
      }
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
    await send('13 − 5');
    await tap(by('answer-3'));
    await size(412);
    await send('zwei oder drei');
    expect(by('answer-2'), findsOneWidget);
    await tap(find.text('Noch einmal'));
    await tap(by('answer-2'));
    await size(720);
    await tap(find.text('Pause'));
    await tap(by('resume'));
    await tap(find.text('Noch einmal'));
    await size(1024);
    await t.ensureVisible(by('board'));
    await t.pump();
    await capture('Zehnerbruecke');
    await tap(by('answer-8'));
    await send('Stopp, beim Malrechnen brauche ich auch Hilfe');
    final board =
        t.widget<LumoCallBoardView>(find.byType(LumoCallBoardView)).board;
    expect([board.rows, board.cols], [2, 4]);
    await t.ensureVisible(by('board'));
    await t.pump();
    await capture('Malrechnen');
    await tap(by('answer-8'));
    expect(
        audio.requested, contains('Wie viele Kugeln habe ich jetzt zusammen?'));
    await tap(by('hangup'));
    await t.pump(const Duration(seconds: 12));
    expect(by('ended'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 1));
    app.dispose();
  });
}
