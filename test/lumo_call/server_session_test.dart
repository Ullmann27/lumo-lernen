// Bot 2: App-Seite der serverseitigen Anrufsitzung. Nur Mocks und
// synthetische Erwachsenenkonten; kein Netz, kein Kauf, keine Kinderdaten.

import 'dart:typed_data';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_mesh.dart';
import 'package:lumo_lernen/features/writing/writing_engine.dart';
import '../helpers/lumo_capture.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/lumo_speech_listener.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_sulafat_client.dart';
import 'package:lumo_lernen/core/parent_lock.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_parent_policy.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/board/lumo_board_scene.dart';
import 'package:lumo_lernen/features/tutoring/lumo_board_scene_view.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_server_session.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_screen.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_trace_coach.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mock-Server: verhält sich wie /call/session/* für ein Konto.
class FakeCallApi implements LumoCallSessionApi, LumoCallSpeechApi {
  FakeCallApi({this.reserved = 1800, this.startError, this.connectFails = false});

  int reserved;
  int billed = 0;
  bool ended = false;
  String? endReason;
  final LumoCallServerException? startError;
  final bool connectFails;
  final startRequests = <String>[];
  final heartbeats = <(int, LumoCallLinkPhase)>[];
  var failed = 0;
  var turns = 0;
  final turnInputs = <String>[];
  var stops = 0;

  /// Optional: eigene Antwort mit Sprachsegmenten und Tafelaktionen.
  LumoCallServerTurn Function(String turnId, LumoCallServerStatus status)?
      turnBuilder;

  LumoCallServerStatus _s() => LumoCallServerStatus(
    sessionId: 'cs_test',
    state: ended ? 'ended' : 'connected',
    phase: ended ? LumoCallLinkPhase.ended : LumoCallLinkPhase.connected,
    reservedSeconds: reserved,
    billedSeconds: billed,
    remainingSeconds: ended ? 0 : reserved - billed,
    warnAtSeconds: 60,
    endReason: endReason,
  );

  /// Server-Uhr läuft (nur der Server zählt).
  void serverTick(int seconds) {
    if (ended) return;
    billed = (billed + seconds).clamp(0, reserved);
    if (billed >= reserved) {
      ended = true;
      endReason = 'balance_exhausted';
    }
  }

  @override
  Future<LumoCallServerStatus> start({
    required String deviceId,
    required String clientRequestId,
    required String audience,
    int? maxSeconds,
  }) async {
    startRequests.add(clientRequestId);
    if (startError != null) throw startError!;
    return _s();
  }

  @override
  Future<LumoCallServerStatus> connected(String id, String device) async {
    if (connectFails) {
      throw const LumoCallServerException('connect_failed', 'nicht verbunden');
    }
    return _s();
  }

  @override
  Future<LumoCallServerStatus> fail(String id, String device) async {
    failed++;
    ended = true;
    endReason = 'connect_failed';
    return _s();
  }

  @override
  Future<LumoCallServerStatus> heartbeat(
    String id,
    String device,
    int seq,
    LumoCallLinkPhase phase,
  ) async {
    heartbeats.add((seq, phase));
    return _s();
  }

  @override
  Future<LumoCallServerTurn> turn(
    String id,
    String device,
    String turnId,
    String text,
  ) async {
    if (ended) {
      throw const LumoCallServerException('balance_exhausted', 'aufgebraucht');
    }
    turns++;
    turnInputs.add(text);
    if (turnBuilder != null) return turnBuilder!(turnId, _s());
    return LumoCallServerTurn(
      reply: 'Synthetische Antwort',
      boardActions: const [],
      status: _s(),
    );
  }

  final audioRequests = <(String, int)>[];
  Future<Uint8List?> originalFoxAudio(
    String sessionId, String deviceId, String turnId, int cue,
    LumoSpeechCancellation cancellation,
  ) async {
    audioRequests.add((turnId, cue));
    return Uint8List.fromList([7, 8, 9]);
  }

  @override
  Future<LumoCallServerStatus> stop(
    String id,
    String device, {
    String reason = 'hangup',
  }) async {
    stops++;
    if (!ended) {
      ended = true;
      endReason = reason;
    }
    return _s();
  }
}

class _Settings extends LumoCallPolicyRepository {
  LumoCallParentPolicy policy = const LumoCallParentPolicy(
    approved: true,
    micApproved: true,
  );
  final charged = <Duration>[];
  @override
  Future<LumoCallParentPolicy> load(String profile) async => policy;
  @override
  Future<Duration> usedToday(String profile) async => Duration.zero;
  @override
  Future<void> addUsage(String profile, Duration duration) async =>
      charged.add(duration);
}

class _CountingVoice extends Fake implements LumoVoice {
  void Function(String)? onBundledLine;
  final adultWav = <String>[];
  Future<bool> playOriginalFoxCallWav(String text, Uint8List data,
      {double speedFactor = 1}) async {
    adultWav.add(text);
    expect(data, [7, 8, 9]);
    return true;
  }
  var stops = 0;
  @override
  Future<void> stop() async => stops++;
  @override
  Future<bool> speakBundledWebsiteRecording(
    String text, {
    double speedFactor = 1,
  }) async {
    onBundledLine?.call(text);
    return onBundledLine != null;
  }
}

class _CountingMic extends LumoSpeechListener {
  var cancels = 0;
  ValueChanged<String>? finalResult;

  @override
  Future<void> startListening({
    ValueChanged<String>? onResult,
    ValueChanged<String>? onFinalResult,
    VoidCallback? onNoMatch,
  }) async {
    finalResult = onFinalResult;
  }

  @override
  Future<void> cancel() async {
    cancels++;
    finalResult = null;
  }

  void finish(String words) {
    final callback = finalResult;
    finalResult = null;
    callback?.call(words);
  }
}

Future<void> _frames(WidgetTester t, [int count = 8]) async {
  for (var i = 0; i < count; i++) {
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 220));
  }
}

void main() {
  group('LumoCallServerSession', () {
    test('fehlgeschlagener Aufbau: nichts aktiv, Server-Freigabe gemeldet', () async {
      final api = FakeCallApi(connectFails: true);
      final link = LumoCallServerSession(api: api, deviceId: 'dev1',
          audience: 'adult_synthetic', newRequestId: () => 'r1');
      await expectLater(link.connect(), throwsA(isA<LumoCallServerException>()));
      await Future<void>.delayed(Duration.zero);
      expect(link.active, isFalse);
      expect(api.failed, 1);
      expect(api.heartbeats, isEmpty);
      link.dispose();
    });

    test('erneuter Start nutzt dieselbe Anfrage-ID (keine Doppelreservierung)', () async {
      var n = 0;
      final api = FakeCallApi(startError: const LumoCallServerException('network', 'weg'));
      final link = LumoCallServerSession(api: api, deviceId: 'dev1',
          newRequestId: () => 'r${++n}');
      await expectLater(link.connect(), throwsA(isA<LumoCallServerException>()));
      await expectLater(link.connect(), throwsA(isA<LumoCallServerException>()));
      expect(api.startRequests, ['r1', 'r1']);
      link.dispose();
    });

    test('5 Restsekunden: Server-Ende meldet genau einmal, danach kein Turn', () async {
      final api = FakeCallApi(reserved: 5);
      final ends = <String>[];
      final link = LumoCallServerSession(api: api, deviceId: 'dev1',
          audience: 'adult_synthetic', heartbeatEvery: const Duration(hours: 1));
      link.onEnded = (_, reason) => ends.add(reason);
      await link.connect();
      api.serverTick(3);
      await link.beat();
      expect(link.warn, isTrue);
      expect(link.remaining, const Duration(seconds: 2));
      api.serverTick(2);
      await link.beat();
      await link.beat();
      expect(ends, ['balance_exhausted']);
      expect(link.active, isFalse);
      expect(await link.ask('Noch eine Frage?'), isNull);
      expect(api.turns, 0);
      await link.hangUp();
      expect(ends, hasLength(1));
      link.dispose();
    });

    test('Pause wird sofort gemeldet', () async {
      final api = FakeCallApi();
      final link = LumoCallServerSession(api: api, deviceId: 'dev1',
          heartbeatEvery: const Duration(hours: 1));
      await link.connect();
      link.report(LumoCallLinkPhase.paused);
      await Future<void>.delayed(Duration.zero);
      expect(api.heartbeats.last.$2, LumoCallLinkPhase.paused);
      link.dispose();
    });
  });

  group('LumoCallScreen mit Server-Sitzung', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<(LumoAppState, _CountingMic)> boot(WidgetTester t) async {
      final app = LumoAppState();
      final mic = _CountingMic();
      await t.runAsync(() async {
        await ParentLock.instance.enable('4826');
        await app.captureLearningProfile();
      });
      return (app, mic);
    }

    testWidgets('Server meldet 0 Sekunden: Ende, Mikrofon und Stimme aus, Offline-Tafel', (t) async {
      final (app, mic) = await boot(t);
      final voice = _CountingVoice();
      final repo = _Settings();
      final api = FakeCallApi(reserved: 5);
      late LumoCallServerSession link;
      await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
          appState: app,
          repository: repo,
          readVerifiedMinutes: (_) async => const Duration(minutes: 10),
          voice: voice,
          speechListener: mic,
          serverSession: () => link = LumoCallServerSession(
            api: api, deviceId: 'dev1', audience: 'adult_synthetic',
            heartbeatEvery: const Duration(hours: 1)),
        ),
      ));
      await _frames(t);
      final start = find.byKey(const ValueKey('lumo-call-start'));
      await t.ensureVisible(start);
      await t.tap(start);
      await _frames(t);
      expect(find.text('Auflegen'), findsOneWidget);
      // Restzeit-Hinweis (Server reserviert nur 5 s).
      expect(find.byKey(const ValueKey('lumo-call-time-warning')), findsOneWidget);
      final stopsBefore = voice.stops;
      final cancelsBefore = mic.cancels;
      api.serverTick(5);
      await t.runAsync(link.beat);
      await _frames(t, 3);
      expect(find.text('Auflegen'), findsNothing);
      expect(find.textContaining('Nachhilfezeit ist für heute um'), findsOneWidget);
      expect(find.byKey(const ValueKey('lumo-call-ended-offline-preview')), findsOneWidget);
      expect(voice.stops, greaterThan(stopsBefore), reason: 'Wiedergabe gestoppt');
      expect(mic.cancels, greaterThan(cancelsBefore), reason: 'Aufnahme gestoppt');
      expect(link.active, isFalse);
      expect(api.turns, 0);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 8));
      await t.runAsync(() async { mic.dispose(); app.dispose(); });
    });

    testWidgets('Kinder-Cloud aus: Server lehnt ab, kein Anruf, Offline-Tafel bleibt', (t) async {
      final (app, mic) = await boot(t);
      final api = FakeCallApi(startError: const LumoCallServerException(
        'child_cloud_disabled',
        'Der Cloud-Anruf für Kinder ist noch nicht freigegeben. Die Offline-Tafel bleibt verfügbar.',
        status: 403));
      await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
          appState: app,
          repository: _Settings(),
          readVerifiedMinutes: (_) async => const Duration(minutes: 10),
          voice: _CountingVoice(),
          speechListener: mic,
          serverSession: () => LumoCallServerSession(api: api, deviceId: 'dev1'),
        ),
      ));
      await _frames(t);
      final start = find.byKey(const ValueKey('lumo-call-start'));
      await t.ensureVisible(start);
      await t.tap(start);
      await _frames(t);
      expect(find.text('Auflegen'), findsNothing);
      expect(find.textContaining('noch nicht freigegeben'), findsOneWidget);
      expect(find.byKey(const ValueKey('lumo-call-offline-preview')), findsOneWidget);
      expect(find.byKey(const ValueKey('lumo-call-retry-availability')), findsNothing);
      await t.pumpWidget(const SizedBox.shrink());
      await t.runAsync(() async { mic.dispose(); app.dispose(); });
    });

    testWidgets('Auflegen stoppt die Server-Sitzung', (t) async {
      final (app, mic) = await boot(t);
      final api = FakeCallApi();
      await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
          appState: app,
          repository: _Settings(),
          readVerifiedMinutes: (_) async => const Duration(minutes: 10),
          voice: _CountingVoice(),
          speechListener: mic,
          serverSession: () => LumoCallServerSession(api: api, deviceId: 'dev1',
              audience: 'adult_synthetic', heartbeatEvery: const Duration(hours: 1)),
        ),
      ));
      await _frames(t);
      final start = find.byKey(const ValueKey('lumo-call-start'));
      await t.ensureVisible(start);
      await t.tap(start);
      await _frames(t);
      final hang = find.text('Auflegen');
      expect(hang, findsOneWidget);
      await t.ensureVisible(hang);
      await t.tap(hang);
      await _frames(t, 3);
      expect(api.stops, 1);
      expect(find.byKey(const ValueKey('lumo-call-ended-offline-preview')), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 8));
      await t.runAsync(() async { mic.dispose(); app.dispose(); });
    });
    testWidgets('Prädikat und Adjektiv wechseln eine offene Mathestunde offline zu Deutsch', (t) async {
      final (app, mic) = await boot(t);
      await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
          appState: app,
          repository: _Settings(),
          readVerifiedMinutes: (_) async => const Duration(minutes: 10),
          voice: _CountingVoice(),
          speechListener: mic,
        ),
      ));
      await _frames(t);
      final start = find.byKey(const ValueKey('lumo-call-start'));
      await t.ensureVisible(start);
      await t.tap(start);
      await _frames(t);

      Future<void> say(String text) async {
        await t.enterText(find.byKey(const ValueKey('lumo-call-input')), text);
        await t.testTextInput.receiveAction(TextInputAction.send);
        await _frames(t, 3);
      }

      final view = find.byType(LumoBoardSceneView);
      for (final math in ['8 + 7', '347 + 285']) {
        await say(math);
        await say('Lumo kannst du mir helfen bitte bei Prädikat, Adjektiv? Wie funktioniert das? Was ist das?');
        expect(find.textContaining('Wähle eine Zahl'), findsNothing);
        expect(view, findsOneWidget);
        for (var i = 0; i < 10; i++) {
          await t.pump(const Duration(seconds: 2));
        }
        final scene = t.widget<LumoBoardSceneView>(view).scene;
        expect(scene.elements.keys, containsAll(['satz', 'frage', 'merk']));
        expect(find.textContaining('Prädikat'), findsWidgets);
        expect(find.textContaining('Adjektiv'), findsWidgets);
      }
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 8));
      await t.runAsync(() async { mic.dispose(); app.dispose(); });
    });

    testWidgets('Eine freie Rückfrage bleibt bei offener Rechenaufgabe nicht hängen', (t) async {
      final (app, mic) = await boot(t);
      final api = FakeCallApi();
      await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
          appState: app,
          repository: _Settings(),
          readVerifiedMinutes: (_) async => const Duration(minutes: 10),
          voice: _CountingVoice(),
          speechListener: mic,
          serverSession: () => LumoCallServerSession(api: api,
              deviceId: 'dev1', audience: 'adult_synthetic',
              heartbeatEvery: const Duration(hours: 1)),
        ),
      ));
      await _frames(t);
      final start = find.byKey(const ValueKey('lumo-call-start'));
      await t.ensureVisible(start);
      await t.tap(start);
      await _frames(t);
      Future<void> say(String text) async {
        await t.enterText(find.byKey(const ValueKey('lumo-call-input')), text);
        await t.testTextInput.receiveAction(TextInputAction.send);
        await _frames(t, 3);
      }
      await say('8 + 7');
      expect(api.turns, 0, reason: 'Die konkrete Rechnung bleibt lokal.');
      await say('Wer sitzt im Parlament?');
      expect(api.turns, 0, reason: 'Die Eingabesperre hat Vorrang.');
      await say('Warum ist der Himmel blau?');
      expect(api.turns, 1, reason: 'Eine sichere freie Frage darf weitergehen.');
      expect(find.textContaining('Synthetische Antwort'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 8));
      await t.runAsync(() async { mic.dispose(); app.dispose(); });
    });

    testWidgets('Live-Tafel wartet und nimmt eine Mikrofonantwort ohne Fragewort an', (t) async {
      await t.binding.setSurfaceSize(const Size(1000, 720));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final (app, mic) = await boot(t);
      final api = FakeCallApi();
      api.turnBuilder = (turnId, status) => LumoCallServerTurn(
        turnId: turnId,
        seq: api.turns,
        reply: api.turns == 1
            ? 'Woran erinnert dich der blaue Himmel?'
            : 'Wolken können wie Watte aussehen.',
        boardActions: const [
          {'type': 'write', 'id': 'himmel', 'slot': 'title',
           'content': {'kind': 'text', 'text': 'Der Himmel und seine Wolken'}},
        ],
        status: status,
      );
      await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
          appState: app,
          repository: _Settings(),
          readVerifiedMinutes: (_) async => const Duration(minutes: 10),
          voice: _CountingVoice(),
          speechListener: mic,
          serverSession: () => LumoCallServerSession(api: api,
              deviceId: 'dev1', audience: 'adult_synthetic',
              heartbeatEvery: const Duration(hours: 1)),
        ),
      ));
      await _frames(t);
      final start = find.byKey(const ValueKey('lumo-call-start'));
      await t.ensureVisible(start);
      await t.tap(start);
      await _frames(t);
      Future<void> say(String text) async {
        await t.enterText(find.byKey(const ValueKey('lumo-call-input')), text);
        await t.testTextInput.receiveAction(TextInputAction.send);
        await _frames(t, 3);
      }
      await say('Warum ist der Himmel blau?');
      expect(api.turns, 1);
      await t.pump(const Duration(seconds: 5));
      await _frames(t, 2);
      expect(find.textContaining('LUMO wartet auf deine Antwort'), findsOneWidget);
      expect(api.turns, 1, reason: 'Ohne Antwort kein zweiter Server-Turn.');
      final speak = find.text('Sprechen');
      await t.ensureVisible(speak);
      await t.tap(speak);
      await _frames(t, 3);
      expect(find.textContaining('LUMO hört zu'), findsOneWidget);
      expect(mic.finalResult, isNotNull);
      mic.finish('Die Wolken sehen wie Watte aus.');
      await _frames(t, 3);
      expect(api.turnInputs, ['Warum ist der Himmel blau?', 'Die Wolken sehen wie Watte aus.']);
      expect(find.textContaining('Wolken können wie Watte aussehen.'), findsOneWidget);
      expect(t.getSize(find.byType(LumoBoardSceneView)).width, greaterThan(630));
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 8));
      await t.runAsync(() async { mic.dispose(); app.dispose(); });
    });

    testWidgets('Neue Serverantwort wird ausschließlich mit der Original-Fuchsstimme abgespielt', (t) async {
      final (app, mic) = await boot(t);
      final api = FakeCallApi();
      final voice = _CountingVoice();
      api.turnBuilder = (turnId, status) => LumoCallServerTurn(
        turnId: turnId,
        seq: 1,
        reply: 'Das Wort malt ist das Prädikat. Welches Wort beschreibt den Fuchs?',
        boardActions: const [
          {'type': 'write', 'id': 'satz', 'slot': 'work', 'cue': 0,
            'content': {'kind': 'words', 'parts': ['Der', 'blaue', 'Fuchs', 'malt'],
              'tags': ['artikel', 'adjektiv', 'subjekt', 'praedikat']}},
          {'type': 'pointAt', 'target': 'satz', 'part': 3, 'cue': 0},
        ],
        status: status,
      );
      await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
          appState: app,
          repository: _Settings()..policy = const LumoCallParentPolicy(
            approved: true, micApproved: true, externalProcessingApproved: true,
          ),
          readVerifiedMinutes: (_) async => const Duration(minutes: 10),
          voice: voice,
          speechListener: mic,
          serverSession: () => LumoCallServerSession(api: api, deviceId: 'dev1',
              audience: 'adult_synthetic', heartbeatEvery: const Duration(hours: 1)),
        ),
      ));
      await _frames(t);
      final start = find.byKey(const ValueKey('lumo-call-start'));
      await t.ensureVisible(start);
      await t.tap(start);
      await _frames(t);
      await t.enterText(find.byKey(const ValueKey('lumo-call-input')),
          'Was bedeuten Prädikat und Adjektiv?');
      await t.testTextInput.receiveAction(TextInputAction.send);
      await _frames(t, 6);
      expect(voice.adultWav, ['Das Wort malt ist das Prädikat. Welches Wort beschreibt den Fuchs?']);
      expect(api.audioRequests, [('t1', 0)]);
      final scene = t.widget<LumoBoardSceneView>(
          find.byType(LumoBoardSceneView)).scene;
      expect(scene.pointer?.target, 'satz');
      expect(scene.pointer?.part, 3, reason: 'Wort „malt“, nicht Satzmitte');

      expect(api.turnInputs, ['Was bedeuten Prädikat und Adjektiv?']);
      expect(find.textContaining('LUMO wartet auf deine Antwort'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 8));
      await t.runAsync(() async { mic.dispose(); app.dispose(); });
    });

    testWidgets('Erstklassfrage am Mikrofon öffnet die A-Schreibspur lokal', (t) async {
      final (app, mic) = await boot(t);
      final captureDir = Platform.environment['LUMO_CHALK_CAPTURES'];
      final width = captureDir == null
          ? 344.0
          : double.tryParse(Platform.environment['LUMO_CHALK_CAPTURE_WIDTH'] ?? '') ?? 690.0;
      t.view.physicalSize = Size(width, width < 400 ? 882 : 829);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final capture = GlobalKey();
      var captureNumber = 0;
      final playedLines = <Map<String, Object>>[];
      final captureVoice = _CountingVoice();
      if (captureDir != null) {
        captureVoice.onBundledLine = (text) {
          playedLines.add({'frame': captureNumber, 'text': text});
        };
      }
      if (captureDir != null) {
        await t.runAsync(() async {
          await BabyTutorMesh.load();
          await loadLumoCaptureFonts();
          await Directory(captureDir).create(recursive: true);
        });
      }
      Future<void> frames(int count) async {
        if (captureDir == null) return;
        for (var i = 0; i < count; i++) {
          await t.pump(const Duration(milliseconds: 67));
          final render = capture.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
          final n = (captureNumber++).toString().padLeft(4, '0');
          await t.runAsync(() async {
            final image = await render.toImage(pixelRatio: 1);
            final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
            await File('$captureDir/frame-$n.png').writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      }
      final api = FakeCallApi();
      await t.pumpWidget(MaterialApp(
        theme: captureDir == null ? null : ThemeData(fontFamily: 'Nunito'),
        home: RepaintBoundary(key: capture, child: LumoCallScreen(
          appState: app,
          repository: _Settings()..policy = const LumoCallParentPolicy(
            approved: true, micApproved: true, externalProcessingApproved: true,
          ),
          readVerifiedMinutes: (_) async => const Duration(minutes: 10),
          voice: captureVoice,
          speechListener: mic,
          serverSession: () => LumoCallServerSession(api: api, deviceId: 'dev1',
              audience: 'adult_synthetic', heartbeatEvery: const Duration(hours: 1)),
        )),
      ));
      await _frames(t);
      final start = find.byKey(const ValueKey('lumo-call-start'));
      await t.ensureVisible(start);
      await t.tap(start);
      await _frames(t);
      final speak = find.text('Sprechen');
      await t.ensureVisible(speak);
      await t.tap(speak);
      await _frames(t, 3);
      expect(mic.finalResult, isNotNull);
      await frames(18);
      mic.finish('Wie schreibt man ein A?');
      await _frames(t, captureDir == null ? 4 : 1);
      await frames(39);
      expect(api.turns, 0, reason: 'ABC bleibt eine lokale Übung.');
      expect(find.byKey(const ValueKey('lumo-call-trace-canvas')), findsOneWidget);
      final coach = t.widget<LumoCallTraceCoach>(
          find.byType(LumoCallTraceCoach));
      expect(coach.symbols, ['A']);
      expect(find.textContaining('Wähle eine Zahl'), findsNothing);
      final c = find.byKey(const ValueKey('lumo-call-trace-canvas'));
      expect(t.getTopLeft(c).dy, greaterThanOrEqualTo(
          t.getBottomLeft(find.byType(AppBar)).dy),
        reason: 'Opening the board must discard the microphone scroll offset.');
      if (captureDir != null) {
        final paths = LetterTemplates.all['A']!.demoStrokes;
        Future<void> illustrate(List<Offset> stroke, int pause) async {
          final r = t.getRect(c);
          Offset place(Offset p) => r.center + Offset(-r.width * .03, r.height * .24) +
              (p - const Offset(50, 50)) * (r.shortestSide * .0034);
          final g = await t.startGesture(place(stroke.first));
          for (var i = 1; i < stroke.length; i++) {
            for (var sub = 1; sub <= 9; sub++) {
              await g.moveTo(place(Offset.lerp(
                  stroke[i - 1], stroke[i], sub / 9)!));
              await frames(1);
            }
          }
          await g.up();
          await frames(pause);
        }
        await illustrate(paths.first.reversed.toList(), 39);
        expect(find.text('Starte am orangefarbenen Punkt.'), findsOneWidget);
        for (final stroke in paths) {
          await illustrate(stroke, 24);
        }
        expect(find.text('Fertig'), findsOneWidget);
        await frames(30);
        await t.tap(find.text('Fertig'));
        await frames(35);
        expect(c, findsNothing);
        await t.runAsync(() => File('$captureDir/original-cues.json')
            .writeAsString(jsonEncode(playedLines)));
      }
      await t.enterText(find.byKey(const ValueKey('lumo-call-input')),
          'Wie liest man Sonne?');
      await t.testTextInput.receiveAction(TextInputAction.send);
      await _frames(t, 6);
      expect(find.byKey(const ValueKey('lumo-call-trace-canvas')), findsNothing);
      final reading = find.byType(LumoBoardSceneView);
      expect(reading, findsOneWidget);
      final scene = t.widget<LumoBoardSceneView>(reading).scene;
      expect(scene.elements.keys, contains('right'));
      expect(scene.pointer?.target, 'right');
      expect(find.text('Son'), findsOneWidget);
      expect(find.text('ne'), findsOneWidget);
      expect(api.turns, 0, reason: 'Auch das Lese-Beispiel bleibt lokal.');
      for (final attempt in ['Suppe', 'Sonne']) {
        await t.enterText(find.byKey(const ValueKey('lumo-call-input')), attempt);
        await t.testTextInput.receiveAction(TextInputAction.send);
        await _frames(t, 6);
        final actual = t.widget<LumoBoardSceneView>(reading).scene;
        if (attempt == 'Suppe') {
          expect(actual.ask?.id, 'q-read-along',
              reason: 'Unklarer Wortlaut bleibt eine Wiederholung, keine Note.');
        } else {
          expect(actual.marks.length, 2);
        }
        expect(api.turns, 0);
      }

      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 8));
      await t.runAsync(() async { mic.dispose(); app.dispose(); });
    });

    testWidgets('Getippte Schreibfrage blendet die Tastatur aus und zeigt die ganze Tafel', (t) async {
      final (app, mic) = await boot(t);
      final api = FakeCallApi();
      t.view.physicalSize = const Size(344, 882);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetViewInsets);
      await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
          appState: app,
          repository: _Settings()..policy = const LumoCallParentPolicy(
            approved: true, micApproved: true, externalProcessingApproved: true,
          ),
          readVerifiedMinutes: (_) async => const Duration(minutes: 10),
          voice: _CountingVoice(),
          speechListener: mic,
          serverSession: () => LumoCallServerSession(api: api, deviceId: 'dev1',
              audience: 'adult_synthetic', heartbeatEvery: const Duration(hours: 1)),
        ),
      ));
      await _frames(t);
      final start = find.byKey(const ValueKey('lumo-call-start'));
      await t.ensureVisible(start);
      await t.tap(start);
      await _frames(t);
      final input = find.byKey(const ValueKey('lumo-call-input'));
      t.view.viewInsets = const FakeViewPadding(bottom: 320);
      await _frames(t, 3);
      await t.ensureVisible(input);
      await t.showKeyboard(input);
      await t.enterText(input, 'Wie schreibt man ein A?');
      expect(t.testTextInput.isVisible, isTrue);
      await t.testTextInput.receiveAction(TextInputAction.send);
      await _frames(t, 4);
      final board = find.byKey(const ValueKey('lumo-call-trace-canvas'));
      expect(board, findsOneWidget);
      expect(t.testTextInput.isVisible, isFalse);
      expect(api.turns, 0, reason: 'Auch die getippte Frage bleibt lokal.');
      t.view.viewInsets = const FakeViewPadding();
      await _frames(t, 3);
      expect(t.getTopLeft(board).dy, greaterThanOrEqualTo(
        t.getBottomLeft(find.byType(AppBar)).dy));
      expect(t.getBottomRight(board).dy, lessThan(882));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 8));
      await t.runAsync(() async { mic.dispose(); app.dispose(); });
    });

    testWidgets('Gesperrte Server-Inhalte gelangen weder als Text noch auf die Tafel', (t) async {
      final (app, mic) = await boot(t);
      final api = FakeCallApi();
      api.turnBuilder = (turnId, status) => LumoCallServerTurn(
        turnId: turnId,
        seq: 1,
        reply: 'Eine sichere Zusammenfassung',
        speech: const [
          (cue: 0, text: 'Das Parlament.'),
          (cue: 1, text: 'Darüber erzähle ich dir etwas.'),
        ],
        boardActions: const [
          {'type': 'write', 'id': 'eq',
           'content': {'kind': 'math', 'text': '8 + 7 = ?'}},
        ],
        status: status,
      );
      await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
          appState: app,
          repository: _Settings(),
          readVerifiedMinutes: (_) async => const Duration(minutes: 10),
          voice: _CountingVoice(),
          speechListener: mic,
          serverSession: () => LumoCallServerSession(api: api,
              deviceId: 'dev1', audience: 'adult_synthetic',
              heartbeatEvery: const Duration(hours: 1)),
        ),
      ));
      await _frames(t);
      final start = find.byKey(const ValueKey('lumo-call-start'));
      await t.ensureVisible(start);
      await t.tap(start);
      await _frames(t);
      await t.enterText(find.byKey(const ValueKey('lumo-call-input')),
          'Warum ist der Himmel blau');
      await t.testTextInput.receiveAction(TextInputAction.send);
      await _frames(t, 3);
      expect(api.turns, 1);
      expect(find.textContaining('Parlament'), findsNothing);
      expect(find.byType(LumoBoardSceneView), findsNothing);
      expect(find.textContaining('Darüber kann ich nicht sprechen'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 8));
      expect(api.stops, 1, reason: 'Wegnavigation beendet den Anruf genau einmal.');
      expect(t.takeException(), isNull);
      await t.runAsync(() async { mic.dispose(); app.dispose(); });
    });

    testWidgets('Tafel läuft sprachsynchron zu den Server-Segmenten (cue) ; Auflegen beendet die Sitzung', (t) async {
      final (app, mic) = await boot(t);
      final api = FakeCallApi();
      api.turnBuilder = (turnId, status) => LumoCallServerTurn(
        turnId: turnId,
        seq: 1,
        reply: 'Erst die Gleichung. Dann die Plättchen.',
        speech: const [
          (cue: 0, text: 'Erst die Gleichung, ganz in Ruhe.'),
          (cue: 1, text: 'Dann kommen die Plättchen dazu.'),
        ],
        boardActions: const [
          {'type': 'write', 'id': 'eq', 'slot': 'title', 'cue': 0,
           'content': {'kind': 'math', 'text': '8 + 7 = ?'}},
          {'type': 'write', 'id': 'a', 'slot': 'work', 'cue': 1,
           'content': {'kind': 'dots', 'count': 8, 'color': 'blue'}},
        ],
        status: status,
      );
      await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
          appState: app,
          repository: _Settings(),
          readVerifiedMinutes: (_) async => const Duration(minutes: 10),
          voice: _CountingVoice(),
          speechListener: mic,
          serverSession: () => LumoCallServerSession(api: api,
              deviceId: 'dev1', audience: 'adult_synthetic',
              heartbeatEvery: const Duration(hours: 1)),
        ),
      ));
      await _frames(t);
      final start = find.byKey(const ValueKey('lumo-call-start'));
      await t.ensureVisible(start);
      await t.tap(start);
      await _frames(t);
      // Begrüßung läuft ohne Server-Tafel; erst jetzt die freie Frage.
      await t.enterText(find.byKey(const ValueKey('lumo-call-input')),
          'Warum ist der Himmel blau');
      await t.testTextInput.receiveAction(TextInputAction.send);
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump(const Duration(milliseconds: 100));
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump(const Duration(milliseconds: 100));
      expect(api.turns, 1);
      LumoBoardScene scene() => t
          .widget<LumoBoardSceneView>(find.byType(LumoBoardSceneView))
          .scene;
      // Segment 0 läuft: nur die Gleichung liegt auf der Tafel.
      expect(scene().elements.keys, ['eq']);
      // Nach Segment 0 beginnt Segment 1: die Plättchen kommen dazu.
      for (var i = 0; i < 40 && scene().elements.length < 2; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(scene().elements.keys.toSet(), {'eq', 'a'});
      // Auflegen: Sitzung und Tafel-Player enden.
      final hang = find.text('Auflegen');
      await t.ensureVisible(hang);
      await t.tap(hang);
      await _frames(t, 3);
      expect(api.stops, 1);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 8));
      await t.runAsync(() async { mic.dispose(); app.dispose(); });
    });
  });
}
