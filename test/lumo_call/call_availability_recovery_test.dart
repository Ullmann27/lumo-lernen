import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/lumo_speech_listener.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/parent_lock.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_parent_policy.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _LocalSettings extends LumoCallPolicyRepository {
  _LocalSettings(this.firstRead);

  final Future<LumoCallParentPolicy> Function() firstRead;
  LumoCallParentPolicy policy = const LumoCallParentPolicy(approved: true);
  var reads = 0;
  final charged = <Duration>[];

  @override
  Future<LumoCallParentPolicy> load(String profile) {
    reads++;
    return reads == 1 ? firstRead() : Future.value(policy);
  }

  @override
  Future<Duration> usedToday(String profile) async => Duration.zero;

  @override
  Future<void> addUsage(String profile, Duration duration) async {
    charged.add(duration);
  }
}

class _SilentVoice extends Fake implements LumoVoice {
  @override
  Future<void> stop() async {}

  @override
  Future<bool> speakAndWaitCompleted(
    String text, {
    VoiceStyle style = VoiceStyle.warm,
    double speedFactor = 1,
    bool allowLocalLessonSpeech = false,
  }) async =>
      false;
}

class _SilentMic extends LumoSpeechListener {
  @override
  Future<void> cancel() async {}
}

Future<void> _frames(WidgetTester t, [int count = 8]) async {
  for (var i = 0; i < count; i++) {
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 220));
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final timeout in [false, true]) {
    testWidgets(
        'call policy ${timeout ? 'timeout' : 'error'} is recoverable and stays locked',
        (t) async {
      final mic = _SilentMic();
      final app = LumoAppState();
      final stuck = Completer<LumoCallParentPolicy>();
      final repo = _LocalSettings(() => timeout
          ? stuck.future
          : Future.error(StateError('simulated unavailable local storage')));
      await t.runAsync(() async {
        await ParentLock.instance.enable('4826');
        await app.captureLearningProfile();
      });
      var entitledChecks = 0;
      await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
          appState: app,
          repository: repo,
          readVerifiedMinutes: (_) async {
            entitledChecks++;
            return Duration.zero;
          },
          voice: _SilentVoice(),
          speechListener: mic,
        ),
      ));
      await _frames(t);
      if (timeout) {
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await t.pump(const Duration(seconds: 6));
        await _frames(t);
      }
      expect(t.takeException(), isNull);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      final retry = find.byKey(const ValueKey('lumo-call-retry-availability'));
      expect(retry, findsOneWidget);
      expect(find.byKey(const ValueKey('lumo-call-offline-preview')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('lumo-call-start')), findsNothing);
      expect(entitledChecks, 0);
      await t.ensureVisible(retry);
      await t.tap(retry);
      await _frames(t);
      expect(repo.reads, 2);
      expect(entitledChecks, 1);
      expect(find.textContaining('keine Nachhilfeminuten'), findsOneWidget);
      expect(find.byKey(const ValueKey('lumo-call-start')), findsNothing);
      if (timeout) {
        stuck.complete(
            const LumoCallParentPolicy(approved: true, micApproved: true));
        await _frames(t);
        expect(entitledChecks, 1);
        expect(find.byKey(const ValueKey('lumo-call-start')), findsNothing);
      }
      await t.pumpWidget(const SizedBox.shrink());
      await t.runAsync(() async {
        mic.dispose();
        app.dispose();
      });
    });
  }

  for (final scenario in [
    'empty',
    'policy',
    'timeout',
    'background',
    'still verified'
  ]) {
    testWidgets('manual start rechecks approval and minutes: $scenario',
        (t) async {
      final mic = _SilentMic();
      final app = LumoAppState();
      final repo = _LocalSettings(
          () async => const LumoCallParentPolicy(approved: true));
      final recheck = Completer<Duration?>();
      var checks = 0;
      await t.runAsync(() async {
        await ParentLock.instance.enable('4826');
        await app.captureLearningProfile();
      });
      await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
          appState: app,
          repository: repo,
          readVerifiedMinutes: (_) async =>
              ++checks == 1 ? const Duration(minutes: 10) : recheck.future,
          voice: _SilentVoice(),
          speechListener: mic,
        ),
      ));
      await _frames(t);
      final start = find.byKey(const ValueKey('lumo-call-start'));
      expect(start, findsOneWidget);
      await t.ensureVisible(start);
      if (scenario == 'policy') {
        repo.policy = const LumoCallParentPolicy(approved: false);
      }
      await t.tap(start);
      await t.tap(start, warnIfMissed: false);
      await _frames(t, 3);
      expect(checks, 2);
      expect(find.text('Auflegen'), findsNothing);
      expect(repo.charged, isEmpty);
      if (scenario == 'background') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      }
      if (scenario == 'timeout') {
        await t.pump(const Duration(seconds: 6));
      } else {
        recheck.complete(
            scenario == 'empty' ? Duration.zero : const Duration(minutes: 10));
      }
      await _frames(t);
      if (scenario == 'still verified') {
        expect(find.text('Auflegen'), findsOneWidget);
      } else if (scenario == 'background') {
        expect(find.text('Auflegen'), findsNothing);
        expect(start, findsOneWidget);
        expect(repo.charged, isEmpty);
      } else {
        expect(find.text('Auflegen'), findsNothing);
        expect(find.byKey(const ValueKey('lumo-call-offline-preview')),
            findsOneWidget);
        expect(repo.charged, isEmpty);
      }
      if (scenario == 'timeout') {
        recheck.complete(const Duration(minutes: 10));
        await _frames(t);
        expect(find.text('Auflegen'), findsNothing);
      }
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 8)); // Drain the simulated greeting.
      await t.runAsync(() async {
        mic.dispose();
        app.dispose();
      });
    });
  }

  for (final (label, initial, changed, expected) in const [
    (
      'shortened maximum',
      LumoCallParentPolicy(approved: true),
      LumoCallParentPolicy(approved: true, maxSession: Duration(seconds: 8)),
      8
    ),
    (
      'shortened daily limit',
      LumoCallParentPolicy(approved: true),
      LumoCallParentPolicy(approved: true, dailyLimit: Duration(seconds: 8)),
      8
    ),
    (
      'increased maximum',
      LumoCallParentPolicy(approved: true, maxSession: Duration(seconds: 8)),
      LumoCallParentPolicy(approved: true),
      8
    ),
  ]) {
    testWidgets('a running call respects policy changes: $label', (t) async {
      final mic = _SilentMic();
      final app = LumoAppState();
      final repo = _LocalSettings(() async => initial)..policy = initial;
      await t.runAsync(() async {
        await ParentLock.instance.enable('4826');
        await app.captureLearningProfile();
      });
      await t.pumpWidget(MaterialApp(
        home: LumoCallScreen(
          appState: app,
          repository: repo,
          readVerifiedMinutes: (_) async => const Duration(minutes: 10),
          voice: _SilentVoice(),
          speechListener: mic,
        ),
      ));
      await _frames(t);
      final start = find.byKey(const ValueKey('lumo-call-start'));
      expect(start, findsOneWidget);
      await t.ensureVisible(start);
      await t.tap(start);
      await t.pump();
      await _frames(t, 3);
      expect(find.text('Auflegen'), findsOneWidget);
      repo.policy = changed;
      final ended = find.byKey(const ValueKey('lumo-call-ended'));
      for (var second = 1; second < expected; second++) {
        await t.pump(const Duration(seconds: 1));
        await t.runAsync(() => Future<void>.delayed(Duration.zero));
        await t.pump();
        expect(ended, findsNothing);
      }
      expect(repo.reads, 3); // Open, manual start, ongoing policy refresh.
      await t.pump(const Duration(seconds: 1));
      await t.pump();
      expect(ended, findsOneWidget);
      expect(find.text('Die Zeit für heute ist um. Bis bald!'), findsOneWidget);
      expect(repo.charged, [Duration(seconds: expected)]);
      await t.pump(const Duration(seconds: 4));
      expect(repo.charged, [Duration(seconds: expected)]);
      await t.pumpWidget(const SizedBox.shrink());
      await t.runAsync(() async {
        mic.dispose();
        app.dispose();
      });
    });
  }
}
