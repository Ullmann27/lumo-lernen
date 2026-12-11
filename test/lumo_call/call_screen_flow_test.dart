import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'dart:io';
import 'dart:async';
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
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_lesson.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_screen.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_internal_premium.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_board_view.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_mesh.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_motion.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_stage.dart';
import 'package:lumo_lernen/widgets/baby_tutor/lumo_board_pointing.dart';

// The host test has no Android audio plugin. Verify requested original clips
// and exercise the real text fallback when playback fails.
class _UnavailableAudio implements LumoVoice {
  _UnavailableAudio({this.completed = false});
  final bool completed;
  final requested = <String>[];
  final generalSpeechRequests = <String>[];
  @override
  Future<void> stop() async {}
  @override
  Future<bool> speakAndWaitCompleted(String text,
      {VoiceStyle style = VoiceStyle.warm,
      double speedFactor = 1,
      bool allowLocalLessonSpeech = false}) async {
    generalSpeechRequests.add(text);
    return false;
  }

  @override
  Future<bool> speakBundledWebsiteRecording(String text,
      {double speedFactor = 1}) async {
    expect(LumoVoiceClips.freeLessonSequence(text), isNotEmpty,
        reason: 'Nur Zeilen mit Originalaufnahme an den Spieler übergeben.');
    requested.add(text);
    return completed;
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

class _ControlledAi implements LumoCallInternalAiRequest {
  final output = Completer<LumoCallQaResult>();
  bool closed = false;
  LumoCallDemoQuestion? question;

  @override
  Future<LumoCallQaResult> ask(
    LumoCallDemoQuestion value, {
    ValueChanged<LumoCallQaStage>? onStage,
  }) {
    question = value;
    onStage?.call(LumoCallQaStage.checkingServer);
    return output.future; // Deliberately delivers late even after close.
  }

  @override
  void close() => closed = true;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _qaFrames(WidgetTester t, [int count = 6]) async {
  for (var i = 0; i < count; i++) {
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 220));
  }
}

Future<void> _qaTap(WidgetTester t, Finder finder) async {
  await t.ensureVisible(finder);
  await t.pump();
  await t.tap(finder);
  await _qaFrames(t);
}

void main() {
  const output = String.fromEnvironment('LUMO_CAPTURE');
  if (output.isNotEmpty) {
    TestWidgetsFlutterBinding.ensureInitialized();
    setUpAll(() async {
      final mesh = await BabyTutorMesh.load();
      final motion = await BabyTutorMotion.load(TutorAct.set);
      expect(mesh.texture, isNotNull);
      expect(motion.clips.keys, contains('tafel_show'));
    });
  }
  testWidgets(
      'Erwachsenen-QA: Prüfen, gekürzte Ausgabe, Sperrgrund und Abbruch',
      (t) async {
    await t.binding.setSurfaceSize(const Size(420, 860));
    addTearDown(() => t.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    const premium = LumoCallInternalPremium.forTesting();
    final repo = LumoCallPolicyRepository(internalTest: true);
    final app = LumoAppState();
    final mic = _OneTurnMic();
    final voice = _UnavailableAudio();
    final qa = <_ControlledAi>[];
    await t.runAsync(() async {
      await ParentLock.instance.enable('4826');
      final owner = await app.captureLearningProfile();
      await premium.simulatePurchase(owner.studentId);
      await repo.save(
          owner.studentId,
          const LumoCallParentPolicy(
            approved: true,
            externalProcessingApproved: true,
          ));
    });
    await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
      appState: app,
      repository: repo,
      internalPremium: premium,
      internalAiRequestForTest: () {
        final request = _ControlledAi();
        qa.add(request);
        return request;
      },
      speechListener: mic,
      voice: voice,
    )));
    await _qaFrames(t);
    await _qaTap(t, find.byKey(const ValueKey('lumo-call-start')));
    final open = find.byKey(const ValueKey('lumo-call-openai-test'));
    final rendered = find.byKey(const ValueKey('lumo-call-openai-answer'));
    Future<void> request() async {
      await _qaTap(t, open);
      await t.enterText(
          find.byKey(const ValueKey('parent-lock-field')), '4826');
      await _qaTap(t, find.byKey(const ValueKey('parent-lock-open')));
      await _qaTap(t, find.text(LumoCallDemoQuestion.dayNight.text));
      await _qaTap(t, find.text('Senden erlauben'));
      expect(find.textContaining('Testserver wird geprüft'), findsOneWidget);
      expect(qa.last.question, LumoCallDemoQuestion.dayNight);
    }

    await request();
    qa.last.output
        .complete((outcome: LumoCallQaOutcome.providerUnavailable, text: null));
    await _qaFrames(t);
    expect(
        find.textContaining('keine bestätigte OpenAI-Antwort'), findsOneWidget);
    expect(rendered, findsNothing);

    await request();
    qa.last.output.complete((outcome: LumoCallQaOutcome.blocked, text: null));
    await _qaFrames(t);
    expect(find.textContaining('Antwort blockiert'), findsOneWidget);
    expect(rendered, findsNothing);
    await request();
    const display = 'Die Erde dreht sich.';
    qa.last.output
        .complete((outcome: LumoCallQaOutcome.shortenedReply, text: display));
    await _qaFrames(t);
    expect(find.text('Antwort von OpenAI · gekürzt'), findsOneWidget);
    expect(t.widget<Text>(rendered).data, display);
    expect(voice.requested, isNot(contains(display)));
    expect(mic.starts, 0);

    await request();
    await _qaTap(t, find.byKey(const ValueKey('lumo-call-cancel-openai-test')));
    expect(qa.last.closed, isTrue);
    qa.last.output
        .complete((outcome: LumoCallQaOutcome.reply, text: 'Altes Ergebnis.'));
    await _qaFrames(t);
    expect(rendered, findsNothing);
    expect(find.text('KI-Test abgebrochen.'), findsOneWidget);

    await request();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    expect(qa.last.closed, isTrue);
    qa.last.output
        .complete((outcome: LumoCallQaOutcome.reply, text: 'Spätes Ergebnis.'));
    await _qaFrames(t);
    expect(rendered, findsNothing);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpWidget(const SizedBox.shrink());
    await _qaFrames(t);
    app.dispose();
    expect(t.takeException(), isNull);
  });

  testWidgets('Elternfreigabe allein schaltet Premium-Anruf nicht frei',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    final app = LumoAppState();
    final repo = LumoCallPolicyRepository();
    await ParentLock.instance.enable('4826');
    final owner = await app.captureLearningProfile();
    await repo.save(owner.studentId,
        const LumoCallParentPolicy(approved: true, premiumLabel: 'Premium'));
    await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(appState: app, repository: repo, task: '5 × 4')));
    await t.pump();
    expect(find.textContaining('bestätigte Nachhilfeminuten'), findsOneWidget);
    expect(find.byKey(const ValueKey('lumo-call-start')), findsNothing);
    expect(find.byType(LumoCallBoardView), findsNothing);
  });

  final failures = <(String, Future<Duration?> Function(String), String)>[
    ('unbestätigt', (_) async => null, 'nicht bestätigt'),
    ('null Minuten', (_) async => Duration.zero, 'keine Nachhilfeminuten'),
    ('negativ', (_) async => const Duration(minutes: -5), 'nicht bestätigt'),
    ('Fehler', (_) async => throw StateError('test'), 'nicht geprüft'),
    ('Timeout', (_) => Completer<Duration?>().future, 'nicht geprüft'),
  ];
  for (final (name, readMinutes, feedback) in failures) {
    testWidgets('Minutenprüfung bleibt bei $name gesperrt', (t) async {
      SharedPreferences.setMockInitialValues({});
      final app = LumoAppState();
      final repo = LumoCallPolicyRepository();
      await ParentLock.instance.enable('4826');
      final owner = await app.captureLearningProfile();
      await repo.save(owner.studentId,
          const LumoCallParentPolicy(approved: true, micApproved: true));
      final mic = _OneTurnMic();
      await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
            appState: app,
            repository: repo,
            readVerifiedMinutes: readMinutes,
            speechListener: mic,
            task: '5 × 4'),
      ));
      await t.pump();
      await t.pump(const Duration(seconds: 6));
      expect(find.textContaining(feedback), findsOneWidget);
      expect(find.byKey(const ValueKey('lumo-call-start')), findsNothing);
      expect(find.byType(LumoCallBoardView), findsNothing);
      expect(mic.starts, 0);
      expect(await repo.usedToday(owner.studentId), Duration.zero);
      await t.pumpWidget(const SizedBox.shrink());
      mic.dispose();
      app.dispose();
    });
  }

  testWidgets('freihändig nur nach Zustimmung, Frage und Audiopause',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    LumoVoiceClips.useWebsiteVoice();
    // The test assumes a complete, audible question. The shipped
    // recording catalog does not cover every generated 7 + 5 sentence.
    final lines = LumoCallLesson.bridgeTen(7, 5, direct: true).current().lines;
    LumoVoiceClips.debugSetFreeCatalog({
      for (final (index, line) in lines.indexed)
        LumoVoiceClips.keyFor(line): LumoVoiceClip(
          id: 'web_hands_free_test_$index',
          text: line,
          duration: const Duration(milliseconds: 100),
          envelope: const [],
          fps: 25,
        ),
    });
    addTearDown(() => LumoVoiceClips.debugSetFreeCatalog(null));
    final app = LumoAppState();
    app.updateSettings(app.state.settings
        .copyWith(voiceEnabled: true, localVoiceLicenseAccepted: true));
    final repo = LumoCallPolicyRepository();
    final mic = _OneTurnMic();
    await ParentLock.instance.enable('4826');
    final owner = await app.captureLearningProfile();
    await repo.save(owner.studentId,
        const LumoCallParentPolicy(approved: true, micApproved: true));
    await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
            appState: app,
            repository: repo,
            readVerifiedMinutes: (_) async => const Duration(minutes: 10),
            voice: _UnavailableAudio(completed: true),
            speechListener: mic,
            task: '7 + 5')));
    await t.pump();
    expect(mic.starts, 0);
    final toggle = find.byKey(const ValueKey('lumo-call-hands-free'));
    await t.ensureVisible(toggle);
    await t.tap(toggle);
    await t.pump();
    await t.pump(const Duration(milliseconds: 449));
    expect(mic.starts, 0);
    await t.pump(const Duration(milliseconds: 1));
    expect(mic.starts, 1);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    mic.finalResult!('Drei');
    await t.pump(const Duration(seconds: 1));
    expect(mic.starts, 1);
    await t.pumpWidget(const SizedBox());
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    app.dispose();
  });

  testWidgets('one authorized microphone turn opens and voices the right board',
      (t) async {
    LumoVoiceClips.useWebsiteVoice();
    await t.runAsync(() => LumoVoiceClips.ensureFreeLoaded());
    SharedPreferences.setMockInitialValues({});
    final app = LumoAppState();
    app.updateSettings(app.state.settings
        .copyWith(voiceEnabled: true, localVoiceLicenseAccepted: true));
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
            readVerifiedMinutes: (_) async => const Duration(minutes: 10),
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
    mic.finalResult!('Teile achtzehn Plättchen auf drei Gruppen.');
    await t.pump();
    final divided = t.widget<LumoCallBoardView>(boardView).board;
    expect((divided.kind, divided.a, divided.rows),
        (LumoCallBoardKind.division, 18, 3));
    expect(find.text('18 ÷ 3'), findsOneWidget);
    expect(audio.generalSpeechRequests, isEmpty,
        reason: 'Auch mit erlaubter Geräte-Sprache bleibt der Anruf beim Fuchs.');

    await t.ensureVisible(speech);
    await t.tap(speech);
    await t.pump();
    expect(mic.starts, 3);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    mic.finalResult!('Die Zehnerreihe bitte');
    await t.pump();
    expect(t.widget<LumoCallBoardView>(boardView).board.kind,
        LumoCallBoardKind.division);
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
                appState: app,
                repository: repo,
                voice: audio,
                readVerifiedMinutes: (_) async =>
                    const Duration(minutes: 10)))));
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
    await send('Ich rechne zwei plus vier ist sechs');
    expect(find.textContaining('Du hast die beiden Zahlen zusammengezählt.'),
        findsOneWidget);
    final explained =
        t.widget<LumoCallBoardView>(find.byType(LumoCallBoardView)).board;
    expect((explained.rows, explained.cols), (2, 4));
    expect(explained.focus, LumoCallFocus.group);
    expect(explained.arrayMode, LumoCallArrayMode.separateRows);
    final boardPointer = t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<LumoBoardPointerPainter>()
        .single;
    expect(boardPointer.drawGuideLine, isFalse);
    await capture('Malrechnen-Denkfehler');
    if (output.isNotEmpty) {
      // Proof captures must show the live vertex painter, not a stand-in.
      expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is CustomPaint && widget.painter is BabyTutorMeshPainter,
          ),
          findsOneWidget);
      expect(find.byKey(const ValueKey('lumo-original-loading-portrait')),
          findsNothing);
    }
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
