import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/explain/lumo_task_explainer.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/school_exercise_generator.dart';
import 'package:lumo_lernen/features/learning/learning_content.dart';
import 'package:lumo_lernen/features/learning/renderers/adaptive_task_renderer.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _prompt = '1/2 + 1/4 = ?';
final _captureKey = GlobalKey();
Future<void>? _captureFonts;

Future<void> _loadCaptureFonts() async {
  await (FontLoader('Nunito')
        ..addFont(rootBundle.load('assets/fonts/Nunito-Regular.ttf'))
        ..addFont(rootBundle.load('assets/fonts/Nunito-Bold.ttf'))
        ..addFont(rootBundle.load('assets/fonts/Nunito-ExtraBold.ttf'))
        ..addFont(rootBundle.load('assets/fonts/Nunito-Black.ttf')))
      .load();
  await (FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
      .load();
}

Finder _key(String value) => find.byKey(ValueKey(value));

int? _seedForHalfPlusQuarter(int grade, String unit) {
  for (var seed = 0; seed < 80; seed++) {
    final first = ExerciseFactory(seed: seed).nextExact(
      grade: grade,
      subject: 'Mathematik',
      unit: unit,
    );
    if (first.prompt == _prompt) return seed;
  }
  return null;
}

AdaptiveTaskRenderer _task(WidgetTester tester) =>
    tester.widget<AdaptiveTaskRenderer>(_key('learning-task'));

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 22; i++) {
    await tester.pump(const Duration(milliseconds: 25));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  }
}

Future<LumoAppState> _open(
  WidgetTester tester, {
  required int grade,
  required String unit,
  required int seed,
  Size size = const Size(412, 915),
}) async {
  SharedPreferences.setMockInitialValues({});
  if (Platform.environment.containsKey('LUMO_FRACTION_CAPTURES')) {
    await tester.runAsync(() => _captureFonts ??= _loadCaptureFonts());
  }

  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final voice = LumoVoice.instance;
  final wasEnabled = voice.isEnabled;
  voice.isEnabled = false;
  addTearDown(() => voice.isEnabled = wasEnabled);
  final app = LumoAppState();
  addTearDown(app.dispose);
  await tester.runAsync(() async {
    await app.school.setActiveStudent('fraction-workshop-grade-$grade');
    await app.loadLearningProfile();
  });
  app.updateSettings(const AppSettings(
    voiceEnabled: false,
    autoReadEnabled: false,
    soundEnabled: false,
    reduceAnimations: true,
  ));
  app.update(
      app.state.copyWith(grade: grade, subject: 'Mathematik', unit: unit));
  await tester.pumpWidget(MaterialApp(
    theme: LumoAppTheme.light(),
    builder: (context, child) =>
        RepaintBoundary(key: _captureKey, child: child),
    home: Scaffold(body: LearningContent(appState: app, taskSeed: seed)),
  ));
  await _frames(tester);
  return app;
}

Future<void> _tap(WidgetTester tester, String key) async {
  final target = _key(key);
  expect(target, findsOneWidget);
  await tester.ensureVisible(target);
  await tester.pump();
  await tester.tap(target);
  await _frames(tester);
}

Future<void> _save(WidgetTester tester, String name) async {
  final directory = Platform.environment['LUMO_FRACTION_CAPTURES'];
  if (directory == null) return;
  await tester.pump();
  await tester.runAsync(() async {
    final boundary = _captureKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    final image = await boundary.toImage();
    try {
      final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      await File('$directory/$name.png').writeAsBytes(png.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}

Future<void> _dispose(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 3));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Lumos Holo-Bild legt das zusätzliche Viertel nicht vorab', () {
    const unit = 'Bruchrechnen einfach';
    final seed = _seedForHalfPlusQuarter(4, unit);
    expect(seed, isNotNull);
    final task = ExerciseFactory(seed: seed!).nextExact(
      grade: 4,
      subject: 'Mathematik',
      unit: unit,
    );
    final explanation =
        const LumoTaskExplainer().explain(ExplainInput.of(task));
    expect(explanation, isNotNull);
    final picture = explanation!.model as FractionModel;
    expect(picture.pizza, isFalse);
    expect(
        (picture.numerator, picture.denominator, picture.split, picture.second),
        (1, 2, 2, 0));
    expect([...explanation.steps, explanation.check].join(' '),
        isNot(contains('3/4')));
  });

  testWidgets('bestehender Bruchrechen-Einstieg ist normal erreichbar',
      (tester) async {
    final captureBaseline =
        Platform.environment['LUMO_FRACTION_BASELINE'] == '1';
    await _open(tester, grade: 4, unit: 'Bruchrechnen einfach', seed: 3);
    final task = _task(tester).task;
    expect(task.options, isNotEmpty);
    expect(task.prompt, contains('/'));
    if (captureBaseline) await _save(tester, '00-vorher-lernaufgabe');
    await _dispose(tester);
  });

  for (final (grade, unit) in [
    (3, 'Brüche Vorbereitung'),
    (4, 'Bruchrechnen einfach'),
  ]) {
    testWidgets(
        'Klasse $grade: 2/6 öffnet die Bruchhilfe derselben Lernaufgabe',
        (tester) async {
      final seed = _seedForHalfPlusQuarter(grade, unit);
      expect(seed, isNotNull,
          reason: 'Die reguläre Einheit muss 1/2 + 1/4 selbst erzeugen.');
      final app = await _open(tester, grade: grade, unit: unit, seed: seed!);
      final task = _task(tester).task;
      expect(task.prompt, _prompt);
      expect(task.options.map((option) => option.label), contains('2/6'));
      expect(_key('fraction-workshop-open'), findsOneWidget);
      final stars = app.state.stars;
      final xp = app.state.xp;

      if (grade == 4) await _save(tester, '01-lernaufgabe');
      await _tap(tester, 'math-crystal-2/6');
      final workshop = _key('fraction-workshop');
      expect(workshop, findsOneWidget);
      expect(_key('fraction-denominator-feedback'), findsOneWidget);
      expect(
          find.descendant(of: workshop, matching: find.textContaining('3/4')),
          findsNothing);
      expect(_key('fraction-empty-2'), findsNothing,
          reason: 'Das Kind muss den Streifen erst selbst unterteilen.');
      final whole = tester.getSize(_key('fraction-whole'));
      final half = tester.getSize(_key('fraction-half-fill'));
      expect(half.width, closeTo(whole.width / 2, .01));
      expect(half.height, whole.height);
      if (grade == 4) await _save(tester, '02-zwei-sechstel');

      await _tap(tester, 'fraction-split');
      expect(tester.getSize(_key('fraction-whole')), whole);
      expect(tester.getSize(_key('fraction-half-fill')), half,
          reason: 'Das Unterteilen darf kein Stück hinzufügen oder entfernen.');
      for (var i = 0; i < 4; i++) {
        final part = tester.getSize(_key('fraction-part-$i'));
        expect(part.width, closeTo(whole.width / 4, .01));
        expect(part.height, whole.height);
      }
      expect(_key('fraction-added-fill'), findsNothing);
      if (grade == 4) await _save(tester, '03-haelfte-unterteilt');

      await _tap(tester, 'fraction-empty-2');
      final added = tester.getSize(_key('fraction-added-fill'));
      expect(added.width, closeTo(whole.width / 4, .01));
      expect(added.height, whole.height);
      expect(tester.getSize(_key('fraction-half-fill')), half);
      expect(
          find.descendant(of: workshop, matching: find.textContaining('3/4')),
          findsNothing);
      if (grade == 4) await _save(tester, '04-viertel-gelegt');

      await _tap(tester, 'fraction-workshop-return');
      expect(workshop, findsNothing);
      expect(_task(tester).task.taskInstanceId, task.taskInstanceId);
      expect(_task(tester).task.prompt, _prompt);
      expect(app.state.stars, stars);
      expect(app.state.xp, xp);
      expect(_key('math-crystal-3/4').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      if (grade == 4) await _save(tester, '05-zur-selben-aufgabe');
      await _dispose(tester);
    });
  }

  testWidgets('freiwillige Bruchhilfe ist auch am schmalen Bildschirm offen',
      (tester) async {
    const unit = 'Bruchrechnen einfach';
    final seed = _seedForHalfPlusQuarter(4, unit);
    expect(seed, isNotNull);
    await _open(tester,
        grade: 4, unit: unit, seed: seed!, size: const Size(320, 680));
    final id = _task(tester).task.taskInstanceId;
    await _tap(tester, 'fraction-workshop-open');
    expect(_key('fraction-workshop'), findsOneWidget);
    expect(_key('fraction-denominator-feedback'), findsNothing,
        reason: 'Das Kind hat noch keine Antwort gegeben.');
    await _tap(tester, 'fraction-split');
    await _tap(tester, 'fraction-empty-3');
    expect(_key('fraction-added-fill'), findsOneWidget,
        reason:
            'Ein Viertel bleibt auch auf dem anderen freien Platz gleich groß.');
    await _tap(tester, 'fraction-workshop-return');
    expect(_task(tester).task.taskInstanceId, id);
    expect(tester.takeException(), isNull);
    await _dispose(tester);
  });
}
