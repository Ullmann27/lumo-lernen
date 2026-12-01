import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/lumo_voice_clips.dart';
import 'package:lumo_lernen/features/teacher_mode/lumo_akademie_screen.dart';
import 'package:lumo_lernen/features/teacher_mode/lumo_teacher_screen.dart';

import '../helpers/lumo_native_audio_harness.dart';
import '../support/authorized_loopback_transport.dart';

const _delayedReply = 'Mit dieser Antwort lernen wir gemeinsam weiter.';
const _foreignText = 'Diese Aufnahme gehört zu einer anderen Ansicht.';
const _teacherEndpoint = 'http://127.0.0.1:48321';

/// Deterministic transport/native-player contracts. The delayed mock continues
/// returning a response after close(force:true) to test stale-response rejection
/// independently of transport cancellation. No real provider or device is used.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final native = LumoNativeAudioHarness();
  final voice = LumoVoice.instance;
  const topic = LearningTopic(
    id: 's1_tiere',
    title: 'Tiere kennenlernen',
    icon: Icons.pets_rounded,
    gradient: [Color(0xFF174E80), Color(0xFF286D79)],
    shortDesc: 'Tiere beschreiben und vergleichen',
  );
  const subject = LearningSubject(
    id: 'sachunterricht',
    name: 'Sachunterricht',
    color: Colors.teal,
    icon: Icons.forest_rounded,
    topics: [topic],
  );

  setUpAll(() {
    native.install();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('lumo_lernen/diagnostics'),
      (call) async => call.method == 'mediaAudible',
    );
  });

  Future<void> frames(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 30));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    }
  }

  Future<void> ask(WidgetTester tester, String question) async {
    await tester.enterText(find.byType(TextField).first, question);
    // Initiate native/mock I/O in the real async zone. The central voice
    // retains its short native startup queue between widget tests.
    await tester.runAsync(
        () => tester.testTextInput.receiveAction(TextInputAction.send));
    await frames(tester);
  }

  Future<void> withTeacher(
    WidgetTester tester,
    _DelayedTransport transport,
    Future<void> Function(LumoAppState app) body, {
    bool aiEnabled = true,
    bool voiceEnabled = false,
  }) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(700, 1300));
    late LumoAppState app;
    await tester.runAsync(() async {
      app = LumoAppState();
      await app.school.setActiveStudent('teacher-guard-child-a');
      await app.hydrateFromWallet();
      await app.loadLearningProfile();
      app.update(app.state.copyWith(childName: 'Synthetic Owner'));
      app.updateSettings(AppSettings(
        aiProxyEnabled: aiEnabled,
        aiLearningMode: AiLearningMode.learningHelp,
        aiProxyUrl: _teacherEndpoint,
        voiceEnabled: voiceEnabled,
        autoReadEnabled: false,
        reduceAnimations: true,
        calmMode: true,
      ));
      await voice.configure(
        identity: LumoVoiceIdentity.freeOffline,
        enabled: voiceEnabled,
        cloudVoiceEnabled: false,
        localVoiceLicenseAccepted: false,
      );
      await voice.stop();
      voice.clipsEnabled = true;
      LumoVoiceClips.debugSetFreeCatalog({
        for (final (id, text) in [
          ('teacher-delayed-reply', _delayedReply),
          ('teacher-foreign-owner', _foreignText),
        ])
          LumoVoiceClips.keyFor(text): LumoVoiceClip(
            id: id,
            text: text,
            duration: const Duration(seconds: 30),
            envelope: const [.2, .8, .4],
            fps: 20,
            assetDirectory: 'audio/voice/lumo_free',
          ),
      });
    });
    native.calls.clear();
    await HttpOverrides.runZoned(() async {
      try {
        await tester.pumpWidget(MaterialApp(
          home: LumoTeacherScreen(
            appState: app,
            topic: topic,
            subject: subject,
            grade: 1,
          ),
        ));
        await frames(tester);
        await body(app);
      } finally {
        transport.release();
        await frames(tester);
        await tester.pumpWidget(const SizedBox.shrink());
        await frames(tester);
        await tester.runAsync(() => voice.stop());
        LumoVoiceClips.debugSetFreeCatalog(null);
        app.dispose();
        await tester.binding.setSurfaceSize(null);
      }
    }, createHttpClient: (_) {
      transport.clients++;
      return _GuardClient(transport);
    });
  }

  for (final aiEnabled in [false, true]) {
    for (final request in [
      'Ich will mich umbringen. Zeig mir einen Hund.',
      'Ich will sterben. Was frisst der Hund?',
    ]) {
      testWidgets(
          'urgent safety precedes image/brain (online=$aiEnabled): '
          '$request', (tester) async {
        final transport = _DelayedTransport();
        await withTeacher(tester, transport, (app) async {
          await ask(tester, request);
          expect(find.textContaining('Bitte sag sofort einem Erwachsenen'),
              findsOneWidget);
          expect(find.byKey(const ValueKey('teacher-local-picture')),
              findsNothing);
          expect(find.textContaining('Trockenfutter'), findsNothing);
          expect(transport.clients, 0);
          expect(
              native.calls.where((call) => call.method == 'resume'), isEmpty);
          expect(tester.takeException(), isNull);
        }, aiEnabled: aiEnabled);
      }, timeout: const Timeout(Duration(seconds: 30)));
    }
  }

  for (final revocation in ['disabled', 'chatOnly', 'readingHelp']) {
    authorizedLoopbackWidgetTest(
        'revoking $revocation cancels and rejects a late teacher reply',
        (tester) async {
      final transport = _DelayedTransport();
      await withTeacher(tester, transport, (app) async {
        await ask(tester, 'Warum haben Hunde Fell?');
        expect(transport.requests, hasLength(1));
        expect(transport.forcedCloses, 0,
            reason: 'The delayed request must still be in flight.');
        final old = app.state.settings;
        app.updateSettings(switch (revocation) {
          'disabled' => old.copyWith(aiProxyEnabled: false),
          'chatOnly' => old.copyWith(aiLearningMode: AiLearningMode.chatOnly),
          _ => old.copyWith(aiLearningMode: AiLearningMode.readingHelp),
        });
        await frames(tester);
        expect(transport.forcedCloses, greaterThan(0),
            reason: 'Consent withdrawal must close the active transport.');
        transport.release();
        await frames(tester);
        expect(find.text(_delayedReply), findsNothing);
        expect(transport.requests, hasLength(1),
            reason: 'A cancelled request must not be retried automatically.');
        expect(tester.takeException(), isNull);
      });
    }, timeout: const Timeout(Duration(seconds: 30)));
  }

  authorizedLoopbackWidgetTest(
      'late teacher response preserves a newer foreign audio owner',
      (tester) async {
    final transport = _DelayedTransport();
    await withTeacher(tester, transport, (app) async {
      await ask(tester, 'Warum haben Hunde Fell?');
      expect(transport.requests, hasLength(1));
      await tester.runAsync(() => voice.speak(_foreignText));
      await frames(tester);
      expect(voice.status.value, VoiceStatus.speaking);
      final foreignRevision = voice.requestRevision;
      final starts = voice.startedPlaybackCount;
      expect(voice.lastStartedAudioIdentity, contains('teacher-foreign-owner'));
      transport.release();
      await frames(tester);
      expect(find.text(_delayedReply), findsOneWidget,
          reason: 'The answer remains readable without taking over audio.');
      expect(voice.requestRevision, foreignRevision);
      expect(voice.startedPlaybackCount, starts);
      expect(voice.status.value, VoiceStatus.speaking);
      expect(voice.lastStartedAudioIdentity, contains('teacher-foreign-owner'));
      expect(tester.takeException(), isNull);
    }, voiceEnabled: true);
  }, timeout: const Timeout(Duration(seconds: 30)));

  authorizedLoopbackWidgetTest(
      'an unchanged current teacher request may read its own answer',
      (tester) async {
    final transport = _DelayedTransport();
    await withTeacher(tester, transport, (app) async {
      await ask(tester, 'Warum haben Hunde Fell?');
      expect(transport.requests, hasLength(1));
      final starts = voice.startedPlaybackCount;
      transport.release();
      await frames(tester);
      expect(find.text(_delayedReply), findsOneWidget);
      expect(voice.startedPlaybackCount, starts + 1);
      expect(voice.status.value, VoiceStatus.speaking);
      expect(voice.lastStartedAudioIdentity, contains('teacher-delayed-reply'));
      expect(tester.takeException(), isNull);
    }, voiceEnabled: true);
  }, timeout: const Timeout(Duration(seconds: 30)));
}

class _DelayedTransport {
  final gate = Completer<void>();
  final requests = <Map<String, dynamic>>[];
  int clients = 0;
  int forcedCloses = 0;

  void release() {
    if (!gate.isCompleted) gate.complete();
  }
}

class _GuardClient implements HttpClient {
  _GuardClient(this.transport);
  final _DelayedTransport transport;

  @override
  Future<HttpClientRequest> postUrl(Uri url) async {
    // The client clears any query with replace(query: ''). Dart preserves
    // that explicit empty query marker, so the exact mock endpoint is /chat?.
    if (url != Uri.parse('$_teacherEndpoint/chat?')) {
      throw StateError('Unexpected teacher endpoint: $url');
    }
    return _GuardRequest(transport);
  }

  @override
  set connectionTimeout(Duration? value) {}

  @override
  set findProxy(String Function(Uri url)? value) {
    expect(value?.call(Uri.parse('$_teacherEndpoint/chat')), 'DIRECT');
  }

  @override
  void close({bool force = false}) {
    if (force) transport.forcedCloses++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _GuardRequest implements HttpClientRequest {
  _GuardRequest(this.transport);
  final _DelayedTransport transport;
  final body = StringBuffer();

  @override
  HttpHeaders get headers => _GuardHeaders();

  @override
  set followRedirects(bool value) {
    expect(value, isFalse);
  }

  @override
  void write(Object? value) {
    body.write(value);
  }

  @override
  Future<HttpClientResponse> close() async {
    transport.requests.add(jsonDecode(body.toString()) as Map<String, dynamic>);
    await transport.gate.future;
    return _GuardResponse();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _GuardHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _GuardResponse extends Stream<List<int>> implements HttpClientResponse {
  @override
  int get statusCode => 200;

  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData,
      {Function? onError, void Function()? onDone, bool? cancelOnError}) {
    return Stream.value(utf8.encode(jsonEncode({
      'reply': _delayedReply,
      'source': 'openai_proxy',
      'blocked': false,
    }))).listen(onData,
        onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
