import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/ai_task_cache.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/features/agent/lumo_agent_content.dart';
import 'package:lumo_lernen/features/learning/learning_content.dart';
import 'package:lumo_lernen/features/learning/renderers/adaptive_task_renderer.dart';
import 'package:lumo_lernen/features/parents/lumo_insight_dashboard.dart';
import 'package:lumo_lernen/features/settings/local_lumo_help_notice.dart';
import 'package:lumo_lernen/features/settings/parent_report_card.dart';
import 'package:lumo_lernen/features/settings/settings_content.dart';

import 'external_service_candidate_test.dart' show preservedDraft;

const _capture = ValueKey('candidate-policy-capture');

Future<void> _frames(WidgetTester tester, [int count = 35]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 16));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
}

Future<LumoAppState> _state(WidgetTester tester) async {
  final app = (await tester.runAsync(() async => LumoAppState()))!;
  await tester.runAsync(() async {
    app.update(app.state.copyWith(
        childName: 'Candidate',
        grade: 1,
        subject: 'Mathematik',
        unit: 'Alle',
        section: LumoSection.learn,
        sessionKind: LumoSessionKind.quickPractice));
    await app.school.setActiveStudent('candidate-policy-child');
    await app.loadLearningProfile();
    app.updateSettings(AppSettings.fromJson({
      ...const AppSettings().toJson(),
      'aiProxyEnabled': true,
      'cloudVoiceEnabled': true,
      'aiLearningMode': AiLearningMode.fullCoach.name,
      'voiceEnabled': false,
      'autoReadEnabled': false,
      'soundEnabled': false,
      'reduceAnimations': true,
      'calmMode': true,
    }));
  });
  return app;
}

Future<void> _captureIfRequested(WidgetTester tester, String name) async {
  final output = Platform.environment['LUMO_CANDIDATE_POLICY_CAPTURES'];
  if (output == null) return;
  final boundary =
      tester.renderObject<RenderRepaintBoundary>(find.byKey(_capture));
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1);
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('$output/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('Nunito')
          ..addFont(rootBundle.load('assets/fonts/Nunito-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Nunito-Bold.ttf')))
        .load();
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LumoVoice.instance.isEnabled = false;
  });

  for (final screen in ['settings', 'report', 'insight']) {
    testWidgets(
        '$screen shows local help and cannot re-enable old online choices',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final app = await _state(tester);
      addTearDown(app.dispose);
      var clients = 0;
      await HttpOverrides.runZoned(() async {
        final child = switch (screen) {
          'settings' => Scaffold(body: SettingsContent(appState: app)),
          'report' => Scaffold(
              body: SingleChildScrollView(
                  child: ParentReportCard(appState: app))),
          _ => LumoInsightDashboard(appState: app),
        };
        await tester.pumpWidget(MaterialApp(
            theme: LumoAppTheme.light(),
            home: RepaintBoundary(key: _capture, child: child)));
        await _frames(tester);
        expect(find.byType(LocalLumoHelpNotice), findsWidgets);
        for (final text in [
          'Lumo KI aktivieren',
          'Lumo KI ist AN',
          'Lumo-KI-Server erlauben',
          'Server prüfen',
          'KI-Testantwort prüfen',
          'KI fragen',
          'KI-Analyse anfordern'
        ]) {
          expect(find.text(text), findsNothing, reason: '$screen: $text');
        }
        await tester.ensureVisible(find.byType(LocalLumoHelpNotice).first);
        await _frames(tester, 5);
        await _captureIfRequested(tester, 'local-help-$screen-360x800');
        expect(tester.takeException(), isNull);
        expect(app.state.settings.aiProxyEnabled, isTrue,
            reason: 'Existing preferences are not erased to hide the failure.');
        expect(app.state.settings.cloudVoiceEnabled, isTrue);
        await tester.pumpWidget(const SizedBox.shrink());
        await _frames(tester, 5);
      }, createHttpClient: (_) {
        clients++;
        throw StateError(
            'Parent controls must not contact an unapproved provider.');
      });
      expect(clients, 0);
    });
  }

  testWidgets('child header reports local availability with old enabled flags',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final app = await _state(tester);
    addTearDown(app.dispose);
    var clients = 0;
    await HttpOverrides.runZoned(() async {
      await tester.pumpWidget(MaterialApp(
          theme: LumoAppTheme.light(),
          home: RepaintBoundary(
              key: _capture,
              child: Scaffold(
                  body: LumoAgentContent(appState: app, onSection: (_) {})))));
      await _frames(tester);
      final status = find.byKey(const ValueKey('lumo-agent-help-status'));
      expect(status, findsOneWidget);
      expect(tester.widget<Text>(status).data, 'Lumo hilft lokal');
      expect(find.text('Online-Hilfe erlaubt'), findsNothing);
      await _captureIfRequested(tester, 'local-child-help-360x800');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await _frames(tester, 5);
    }, createHttpClient: (_) {
      clients++;
      throw StateError(
          'Opening the child helper must not warm an unapproved server.');
    });
    expect(clients, 0);
  });

  testWidgets(
      'real lesson ignores a preserved AI draft after next-task navigation',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(690, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final app = await _state(tester);
    addTearDown(app.dispose);
    const cache = AiTaskCache();
    const child = 'local_candidate_1';
    Map<String, Object?>? before;
    await tester.runAsync(() async {
      await cache.saveBatch(
          childId: child,
          subject: 'Mathematik',
          grade: 1,
          drafts: [preservedDraft]);
      final prefs = await SharedPreferences.getInstance();
      before = {
        for (final key
            in prefs.getKeys().where((k) => k.startsWith('lumo_ai_tasks')))
          key: prefs.get(key)
      };
    });
    var clients = 0;
    await HttpOverrides.runZoned(() async {
      await tester.pumpWidget(MaterialApp(
          theme: LumoAppTheme.light(),
          home: Scaffold(body: LearningContent(appState: app, taskSeed: 42))));
      await _frames(tester, 50);
      final renderer = tester
          .widget<AdaptiveTaskRenderer>(find.byType(AdaptiveTaskRenderer));
      final task = renderer.task;
      expect(task.parameters['legacyId'], isNot(startsWith('ai_')));
      // Exercise the existing renderer's real answer callback, then the actual
      // visible next-task action. This test targets draft hydration/selection.
      renderer.onAnswered!(AdaptiveTaskAnswer(
          task: task, answer: task.correctAnswer, correct: true));
      await _frames(tester, 50);
      final next = find.text('Weiter');
      expect(next, findsOneWidget);
      await tester.ensureVisible(next);
      await tester.tap(next);
      await _frames(tester, 50);
      final second = tester
          .widget<AdaptiveTaskRenderer>(find.byType(AdaptiveTaskRenderer))
          .task;
      expect(second.taskInstanceId, isNot(task.taskInstanceId));
      expect(second.parameters['legacyId'], isNot(startsWith('ai_')));
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        expect(
            await cache.freshCount(
                childId: child, subject: 'Mathematik', grade: 1),
            1);
        final prefs = await SharedPreferences.getInstance();
        expect({
          for (final key
              in prefs.getKeys().where((k) => k.startsWith('lumo_ai_tasks')))
            key: prefs.get(key)
        }, before);
      });
      await tester.pumpWidget(const SizedBox.shrink());
      await _frames(tester, 10);
    }, createHttpClient: (_) {
      clients++;
      throw StateError(
          'A saved AI flag cannot generate candidate task traffic.');
    });
    expect(clients, 0);
  });
}
