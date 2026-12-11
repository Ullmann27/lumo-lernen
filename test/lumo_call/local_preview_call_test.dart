import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/lumo_speech_listener.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/parent_lock.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_call/lumo_call_parent_policy.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Settings extends LumoCallPolicyRepository {
  _Settings(this.policy);

  LumoCallParentPolicy policy;
  final charged = <Duration>[];

  @override
  Future<LumoCallParentPolicy> load(String profile) async => policy;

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
  Future<bool> speakBundledWebsiteRecording(
    String text, {
    double speedFactor = 1,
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

Future<(LumoAppState, _SilentMic)> _open(
  WidgetTester t,
  _Settings repo, {
  bool? local,
  Future<Duration?> Function(String)? minutes,
}) async {
  final mic = _SilentMic();
  final app = LumoAppState();
  await t.runAsync(() async {
    await ParentLock.instance.enable('4826');
    await app.captureLearningProfile();
  });
  await t.pumpWidget(MaterialApp(
    home: LumoCallScreen(
      appState: app,
      repository: repo,
      localPreviewCall: local,
      readVerifiedMinutes: minutes,
      voice: _SilentVoice(),
      speechListener: mic,
    ),
  ));
  await _frames(t);
  return (app, mic);
}

Future<void> _close(WidgetTester t, LumoAppState app, _SilentMic mic) async {
  await t.pumpWidget(const SizedBox.shrink());
  await t.pump(const Duration(seconds: 8)); // Begrüßung auslaufen lassen.
  await t.runAsync(() async {
    mic.dispose();
    app.dispose();
  });
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Vorschau: Elternfreigabe genügt, der Anruf startet lokal',
      (t) async {
    final repo = _Settings(const LumoCallParentPolicy(approved: true));
    final (app, mic) = await _open(t, repo, local: true);
    expect(t.takeException(), isNull);
    expect(find.byKey(const ValueKey('lumo-call-local-menu')), findsOneWidget);
    expect(find.textContaining('kein Minutenkonto verbunden'), findsNothing);
    final start = find.byKey(const ValueKey('lumo-call-start'));
    expect(start, findsOneWidget);
    await t.ensureVisible(start);
    expect(t.getSize(start).height, greaterThanOrEqualTo(48));
    await t.tap(start);
    await _frames(t);
    expect(find.text('Auflegen'), findsOneWidget);
    expect(find.byKey(const ValueKey('lumo-call-subtitle')), findsOneWidget);
    // Kein Server, kein Testguthaben, keine OpenAI-Schaltfläche.
    expect(find.byKey(const ValueKey('lumo-call-openai-test')), findsNothing);
    await _close(t, app, mic);
  });

  testWidgets('Vorschau: ohne Elternfreigabe bleibt der Anruf gesperrt',
      (t) async {
    final repo = _Settings(const LumoCallParentPolicy(approved: false));
    final (app, mic) = await _open(t, repo, local: true);
    expect(find.byKey(const ValueKey('lumo-call-local-gate')), findsOneWidget);
    expect(find.byKey(const ValueKey('lumo-call-start')), findsNothing);
    expect(find.text('Eltern: Einstellungen'), findsOneWidget);
    await _close(t, app, mic);
  });

  testWidgets('Lumo schreibt vor: sichtbar mit und ohne Anruf-Freigabe',
      (t) async {
    for (final approved in [true, false]) {
      final repo = _Settings(LumoCallParentPolicy(approved: approved));
      final (app, mic) = await _open(t, repo, local: true);
      final key = ValueKey(
          approved ? 'lumo-call-menu-trace' : 'lumo-call-gate-trace');
      final button = find.byKey(key);
      expect(button, findsOneWidget, reason: 'Freigabe: $approved');
      await t.ensureVisible(button);
      await t.pump();
      expect(t.getSize(button).height, greaterThanOrEqualTo(48));
      await t.tap(button);
      await _frames(t, 4);
      expect(find.byKey(const ValueKey('lumo-trace-symbol-picker')),
          findsOneWidget);
      final pick = find.byKey(const ValueKey('lumo-trace-pick-A'));
      await t.ensureVisible(pick);
      await t.pump();
      await t.tap(pick);
      await _frames(t, 6);
      expect(
          find.byKey(const ValueKey('lumo-call-trace-canvas')), findsOneWidget,
          reason: 'Freigabe: $approved');
      expect(t.takeException(), isNull);
      await _close(t, app, mic);
    }
  });

  testWidgets('im laufenden Anruf steht „Lumo schreibt vor“ bei den Themen',
      (t) async {
    final repo = _Settings(const LumoCallParentPolicy(approved: true));
    final (app, mic) = await _open(t, repo, local: true);
    final start = find.byKey(const ValueKey('lumo-call-start'));
    await t.ensureVisible(start);
    await t.tap(start);
    await _frames(t);
    expect(find.byKey(const ValueKey('lumo-call-trace-start')), findsOneWidget);
    expect(t.takeException(), isNull);
    await _close(t, app, mic);
  });

  testWidgets('Vorschau: Elternblatt erklärt den lokalen Anruf', (t) async {
    final repo = _Settings(const LumoCallParentPolicy(approved: false));
    final (app, mic) = await _open(t, repo, local: true);
    final parents = find.text('Eltern: Einstellungen');
    await t.ensureVisible(parents);
    await t.tap(parents);
    await _frames(t, 4);
    await t.enterText(find.byType(TextField).first, '4826');
    await t.tap(find.byKey(const ValueKey('parent-lock-open')));
    await _frames(t, 6);
    expect(find.byKey(const ValueKey('lumo-call-parent-local-note')),
        findsOneWidget);
    expect(find.textContaining('ersetzt keine Buchung'), findsNothing);
    expect(find.textContaining('kein Minutenkonto verbunden'), findsNothing);
    await _close(t, app, mic);
  });

  testWidgets('Vorschau: das Tageslimit der Eltern gilt auch lokal', (t) async {
    final repo = _Settings(const LumoCallParentPolicy(
      approved: true,
      dailyLimit: Duration(minutes: 5),
      maxSession: Duration(minutes: 10),
    ));
    final (app, mic) = await _open(t, repo, local: true);
    final remaining = find.byKey(const ValueKey('lumo-call-remaining'));
    expect(remaining, findsOneWidget);
    final text = t.widget<Text>(remaining).data ?? '';
    expect(text, contains('5'));
    expect(text, isNot(contains('24')));
    await _close(t, app, mic);
  });

  testWidgets('Reguläres Paket: ohne Minutenkonto bleibt alles wie bisher',
      (t) async {
    final repo = _Settings(const LumoCallParentPolicy(approved: true));
    final (app, mic) = await _open(t, repo, local: false);
    expect(find.textContaining('kein Minutenkonto verbunden'), findsOneWidget);
    expect(find.byKey(const ValueKey('lumo-call-local-gate')), findsNothing);
    expect(find.byKey(const ValueKey('lumo-call-start')), findsNothing);
    await _close(t, app, mic);
  });

  testWidgets('Ein verbundenes Minutenkonto schaltet den lokalen Weg ab',
      (t) async {
    final repo = _Settings(const LumoCallParentPolicy(approved: true));
    final (app, mic) = await _open(
      t,
      repo,
      local: true,
      minutes: (_) async => Duration.zero,
    );
    expect(find.byKey(const ValueKey('lumo-call-local-menu')), findsNothing);
    expect(find.byKey(const ValueKey('lumo-call-start')), findsNothing);
    expect(find.textContaining('keine Nachhilfeminuten'), findsOneWidget);
    await _close(t, app, mic);
  });
}
