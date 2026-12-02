import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/reward_wallet_repository.dart';
import 'package:lumo_lernen/domain/tutoring/lumo_nachhilfe.dart';
import 'package:lumo_lernen/features/learning/learning_content.dart';
import 'package:lumo_lernen/features/learning/renderers/adaptive_task_renderer.dart';
import 'package:lumo_lernen/features/tutoring/lumo_nachhilfe_screen.dart';

/// Nachhilfelehrer (gestufte Rechenhilfe) dort, wo Kinder „Plus bis 20“
/// üben: Einstieg sichtbar, Rückmeldung zur tatsächlichen falschen Antwort,
/// kein Einstieg mehr nach der richtigen Antwort. Port-Prüfung zu #530.
Future<void> _frames(WidgetTester tester, [int count = 20]) async {
  for (var index = 0; index < count; index++) {
    await tester.pump(const Duration(milliseconds: 16));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
}

Future<LumoAppState> _app(WidgetTester tester, String studentId) async {
  late LumoAppState app;
  await tester.runAsync(() async {
    app = LumoAppState(walletRepository: RewardWalletRepository());
    app.update(app.state.copyWith(
        grade: 1,
        subject: 'Mathematik',
        unit: 'Plus bis 20',
        sessionKind: LumoSessionKind.quickPractice,
        section: LumoSection.learn));
    await app.school.setActiveStudent(studentId);
    await app.hydrateFromWallet();
    await app.loadLearningProfile();
    app.updateSettings(const AppSettings(
        voiceEnabled: false, autoReadEnabled: false, reduceAnimations: true));
  });
  return app;
}

/// Seed 3 öffnet in Klasse 1 „6 + 8 = ?“ – eine Aufgabe mit Zehnerübergang.
const _seedZehnerUebergang = 3;

Future<(LumoAppState, NachhilfeAufgabe)> _starte(
    WidgetTester tester, String studentId) async {
  await tester.binding.setSurfaceSize(const Size(690, 1400));
  final app = await _app(tester, studentId);
  await tester.pumpWidget(MaterialApp(
      home: Scaffold(
          body: LearningContent(
              appState: app, taskSeed: _seedZehnerUebergang))));
  await _frames(tester, 40);
  final task = _renderer(tester).task;
  final aufgabe = NachhilfeAufgabe.ausTask(task);
  expect(aufgabe, isNotNull, reason: '"${task.prompt}" ist Plus bis 20');
  expect(aufgabe!.typ, NachhilfeTyp.additionBis20);
  expect((aufgabe.a, aufgabe.b, aufgabe.ergebnis), (6, 8, 14),
      reason: 'Seed $_seedZehnerUebergang muss 6 + 8 öffnen: '
          '"${task.prompt}"');
  expect(aufgabe.zehnerUebergang, isTrue);
  return (app, aufgabe);
}

AdaptiveTaskRenderer _renderer(WidgetTester tester) =>
    tester.widget<AdaptiveTaskRenderer>(find.byType(AdaptiveTaskRenderer));

Future<void> _antworte(WidgetTester tester, Object antwort,
    {required bool richtig}) async {
  final renderer = _renderer(tester);
  renderer.onAnswered!(AdaptiveTaskAnswer(
      task: renderer.task, answer: antwort, correct: richtig));
  await _frames(tester, 10);
}

Future<void> _aufraeumen(WidgetTester tester, LumoAppState? app) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  app?.dispose();
  await tester.binding.setSurfaceSize(null);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
      'Plus bis 20 (6 + 8): Einstieg sichtbar, öffnet die gestufte Hilfe '
      'ohne Lösung, Rückweg zur selben Aufgabe', (tester) async {
    LumoAppState? app;
    try {
      final (a, aufgabe) = await _starte(tester, 'plus20-sichtbar');
      app = a;
      final taskId = _renderer(tester).task.taskInstanceId;
      final entry = find.byKey(const ValueKey('nachhilfe-open'));
      expect(entry, findsOneWidget);
      expect(find.text('Schritt für Schritt mit Lumo'), findsOneWidget);
      await tester.ensureVisible(entry);
      await tester.pump();
      await tester.tap(entry);
      await _frames(tester, 40);

      final screen = find.byType(LumoNachhilfeScreen);
      expect(screen, findsOneWidget);
      final widget = tester.widget<LumoNachhilfeScreen>(screen);
      expect(widget.aufgabe.text, '6 + 8');
      expect(widget.fehler, NachhilfeFehlermuster.keines,
          reason: 'Ohne Antwort gibt es keine Fehler-Rückmeldung.');
      expect(widget.reduceMotion, isTrue,
          reason: 'Die Einstellung „weniger Bewegung“ wird durchgereicht.');
      expect(find.byKey(const ValueKey('nachhilfe-rueckmeldung')),
          findsNothing);
      expect(find.byKey(const ValueKey('nachhilfe-stufe-titel')),
          findsOneWidget);
      expect(find.textContaining('6 + 8 = 14'), findsNothing,
          reason: 'Die Lösung der Originalaufgabe wird nie verraten.');

      await tester.tap(find.byKey(const ValueKey('nachhilfe-zurueck')));
      await _frames(tester, 40);
      expect(find.byType(LumoNachhilfeScreen), findsNothing);
      expect(_renderer(tester).task.taskInstanceId, taskId);
      expect(aufgabe.ergebnis, 14);
      expect(tester.takeException(), isNull);
    } finally {
      await _aufraeumen(tester, app);
    }
  });

  for (final (antwort, muster, satz) in [
    (
      4,
      NachhilfeFehlermuster.zehnerVergessen,
      'Die volle Zehnerreihe ist wichtig. Wir machen sie zusammen voll.'
    ),
    // QA C (5367f909): nur bis zum Zehner gerechnet → eigener Satz mit Rest.
    (
      10,
      NachhilfeFehlermuster.zehnerVergessen,
      'Den Zehner hast du schon voll – super! Jetzt fehlt noch der Rest: noch 4.'
    ),
    (
      2,
      NachhilfeFehlermuster.rechenzeichen,
      'Schau aufs Zeichen: Plus heißt, es kommt etwas dazu.'
    ),
    (
      13,
      NachhilfeFehlermuster.einsDaneben,
      'Du warst ganz knapp dran. Wir zählen die Sprünge, nicht die Steine.'
    ),
  ]) {
    testWidgets(
        'Falsche Antwort $antwort bei 6 + 8: Einstieg bleibt, Lumo erkennt '
        '${muster.name} und sagt es freundlich', (tester) async {
      LumoAppState? app;
      try {
        final (a, aufgabe) = await _starte(tester, 'plus20-falsch-$antwort');
        app = a;
        expect(const LumoNachhilfe().erkenneFehler(aufgabe, antwort), muster);
        await _antworte(tester, antwort, richtig: false);
        final entry = find.byKey(const ValueKey('nachhilfe-open'));
        expect(entry, findsOneWidget,
            reason: 'Nach einem Fehler braucht das Kind die Hilfe am meisten.');
        await tester.ensureVisible(entry);
        await tester.pump();
        await tester.tap(entry);
        await _frames(tester, 40);
        final screen = find.byType(LumoNachhilfeScreen);
        expect(screen, findsOneWidget);
        expect(tester.widget<LumoNachhilfeScreen>(screen).fehler, muster);
        final text = tester.widget<Text>(
            find.byKey(const ValueKey('nachhilfe-rueckmeldung')));
        expect(text.data, satz);
        expect(find.textContaining('6 + 8 = 14'), findsNothing);
        expect(tester.takeException(), isNull);
      } finally {
        await _aufraeumen(tester, app);
      }
    });
  }

  testWidgets('Richtige Antwort 14: kein Nachhilfe-Einstieg mehr',
      (tester) async {
    LumoAppState? app;
    try {
      final (a, _) = await _starte(tester, 'plus20-richtig');
      app = a;
      expect(find.byKey(const ValueKey('nachhilfe-open')), findsOneWidget);
      await _antworte(tester, 14, richtig: true);
      expect(find.byKey(const ValueKey('nachhilfe-open')), findsNothing,
          reason: 'Gelöste Aufgaben brauchen keine Nachhilfe.');
      expect(tester.takeException(), isNull);
    } finally {
      await _aufraeumen(tester, app);
    }
  });
}
