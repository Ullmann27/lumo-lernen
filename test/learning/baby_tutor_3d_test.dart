import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/features/learning/baby_tutor_lesson.dart';
import 'package:lumo_lernen/features/learning/lab/learning_lab_screen.dart';
import 'package:lumo_lernen/features/learning/lab/learning_lab_catalog.dart';
import 'package:lumo_lernen/features/learning/lab/learning_manipulatives.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_audio.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_mesh.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_chalkboard.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../helpers/lumo_capture.dart';

class _Clip implements TutorClip {
  final position = StreamController<Duration>.broadcast(sync: true),
      done = StreamController<void>.broadcast(sync: true);
  bool output = true, closed = false;
  double? rate;
  TutorLine? line;
  @override
  Stream<Duration> get positions => position.stream;
  @override
  Stream<void> get completions => done.stream;
  @override
  Future<bool> audible() async => output;
  @override
  Future<void> start(TutorLine line, double rate) async {
    this.rate = rate;
    this.line = line;
  }

  @override
  Future<void> close() async {
    closed = true;
    await position.close();
    await done.close();
  }
}

Future<void> tap(WidgetTester t, String key) async {
  final finder = find.byKey(ValueKey(key));
  await t.ensureVisible(finder);
  await t.pump();
  await t.tap(finder);
  await t.pump();
  await t.pump(const Duration(milliseconds: 330));
  for (var i = 0; i < 22; i++) {
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 16));
  }
}

Future<void> frames(WidgetTester t, [int count = 20]) async {
  for (var i = 0; i < count; i++) {
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<TutorLine, TutorRecording> lines;
  setUpAll(() async {
    await loadLumoCaptureFonts();
    lines = await TutorRecording.load();
    final mesh = await BabyTutorMesh.load();
    expect(mesh.vertexCount, greaterThan(1000));
    expect(mesh.texture, isNotNull);
    expect(
        mesh.morphs.keys,
        containsAll([
          'blink',
          'gazeLeft',
          'gazeRight',
          'A',
          'E',
          'O',
          'M',
          'F',
          'smile',
          'pointLeft',
          'pointRight',
          'pointRight25',
          'pointRight50',
          'pointRight75',
          'pointLeft25',
          'pointLeft50',
          'pointLeft75',
          'nod',
          'breathe',
          'weightShift',
          'tailSwayLeft',
          'tailSwayRight',
          'turnLeft',
          'turnRight'
        ]));
    for (final line in TutorLine.values) {
      expect(TutorRecording.captions[line]!.text, lines[line]!.text);
      expect(
          (await rootBundle.load('assets/baby_tutor/${line.name}.m4a'))
              .lengthInBytes,
          greaterThan(1000));
    }
  });

  test(
      'local audio positions select visemes and the teaching mark; quiet output and stop close the mouth',
      () async {
    final clips = <_Clip>[];
    final speech = BabyTutorSpeech(lines, createClip: () {
      final clip = _Clip();
      clips.add(clip);
      return clip;
    });
    await speech.speak(TutorLine.bridge, enabled: true);
    final first = clips.single;
    final cue = lines[TutorLine.bridge]!.cues.firstWhere((c) => c.$2 != 'rest');
    expect(speech.mouth, 'rest');
    first.position.add(Duration(milliseconds: cue.$1));
    await Future<void>.delayed(Duration.zero);
    expect(speech.mouth, cue.$2);
    expect(speech.marked, false);
    first.output = false;
    first.position.add(Duration(milliseconds: lines[TutorLine.bridge]!.mark!));
    await Future<void>.delayed(Duration.zero);
    expect(speech.marked, true);
    expect(speech.writing, 0);
    first.position
        .add(Duration(milliseconds: lines[TutorLine.bridge]!.mark! + 750));
    await Future<void>.delayed(Duration.zero);
    expect(speech.writing, inExclusiveRange(0, 1));
    expect(speech.mouth, 'rest');
    await speech.speak(TutorLine.bridge, enabled: true, rate: .76);
    expect(first.closed, true);
    expect(clips.last.rate, .76);
    clips.last.done.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(speech.playing, false);
    expect(speech.mouth, 'rest');
    await speech.speak(TutorLine.right, enabled: false);
    expect(clips.length, 2);
    expect(speech.marked, true);
    await speech.stop();
    speech.dispose();
  });

  test('textured offline mesh rasterizes from different camera angles',
      () async {
    final mesh = await BabyTutorMesh.load();
    final times = <int>[];
    final path = Platform.environment['LUMO_TUTOR_TIMINGS'];
    final frames = path == null ? 3 : 36;
    final phase = ValueNotifier<double>(.1);
    for (var frame = 0; frame < frames; frame++) {
      final timer = Stopwatch()..start();
      final recorder = ui.PictureRecorder();
      final painter = BabyTutorMeshPainter(
          mesh,
          phase,
          frame * .031,
          TutorLine.bridge,
          frame.isEven ? 'E' : 'O',
          true,
          false,
          const AlwaysStoppedAnimation(1),
          'rest',
          true,
          const AlwaysStoppedAnimation(1));
      painter.paint(Canvas(recorder), const Size(270, 330));
      final picture = recorder.endRecording();
      final image = await picture.toImage(270, 330);
      final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      timer.stop();
      expect(rgba, isNotNull);
      image.dispose();
      picture.dispose();
      if (frame > 0) times.add(timer.elapsedMicroseconds);
    }
    phase.dispose();
    if (path != null) {
      times.sort();
      int percentile(double q) => times[((times.length - 1) * q).round()];
      await File(path).writeAsString(jsonEncode({
        'environment':
            'Linux Flutter widget tester, debug, software raster; 270x330, mesh + texture + CPU pixel readback, warm samples',
        'samples': times.length,
        'median_us': percentile(.5),
        'p95_us': percentile(.95),
        'max_us': times.last
      }));
    }
  });

  testWidgets(
      'closing while cues load never starts abandoned audio, reopen works muted',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    late LumoAppState app;
    await t.runAsync(() async {
      app = LumoAppState();
      await app.school.setActiveStudent('baby-tutor-local');
      await app.hydrateFromWallet();
      await app.ensureSettingsLoaded();
      await app.loadLearningProfile();
      app.updateSettings(
          const AppSettings(voiceEnabled: false, reduceAnimations: true));
    });
    final delayed = Completer<Map<TutorLine, TutorRecording>>();
    var opened = 0, players = 0;
    await t.pumpWidget(MaterialApp(
        home: Builder(
            builder: (context) => Scaffold(
                    body: TextButton(
                  key: const ValueKey('open'),
                  child: const Text('Öffnen'),
                  onPressed: () {
                    opened++;
                    Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                            builder: (_) => BabyTutorLesson(
                                appState: app,
                                loadCues: () => opened == 1
                                    ? delayed.future
                                    : Future.error(const FormatException()),
                                createClip: () {
                                  players++;
                                  return _Clip();
                                })));
                  },
                )))));
    await tap(t, 'open');
    await tap(t, 'baby-tutor-close');
    await t.pump(const Duration(milliseconds: 550));
    delayed.complete(lines);
    await t.pump();
    expect(players, 0);
    expect(find.byType(BabyTutorLesson), findsNothing);
    await tap(t, 'open');
    await tap(t, 'baby-tutor-help');
    expect(find.text(lines[TutorLine.bridge]!.text), findsOneWidget);
    expect(find.text('Ton nicht verfügbar. Du kannst hier mitlesen.'),
        findsOneWidget);
    expect(players, 0);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Hilf mir'), findsOneWidget);
    expect(find.byType(BabyTutorLesson), findsOneWidget);
    await tap(t, 'baby-tutor-close');
    await t.pumpAndSettle();
    app.dispose();
  });

  for (final width in [360.0, 690.0]) {
    testWidgets(
        'existing lab draft, ten-frame and assessment survive tutor help at ${width.toInt()} dp',
        (t) async {
      SharedPreferences.setMockInitialValues({});
      await t.binding.setSurfaceSize(Size(width, 850));
      addTearDown(() => t.binding.setSurfaceSize(null));
      late LumoAppState app;
      await t.runAsync(() async {
        app = LumoAppState();
        await app.school.setActiveStudent('bridge-active-lab');
        await app.hydrateFromWallet();
        await app.loadLearningProfile();
        app.updateSettings(
            const AppSettings(voiceEnabled: false, reduceAnimations: true));
      });
      const boundary = ValueKey('lab-capture');
      final topic = LabCatalog.topics.singleWhere((t) => t.id == 'bridge');
      await t.pumpWidget(RepaintBoundary(
          key: boundary,
          child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme:
                  ThemeData(fontFamily: 'Nunito', brightness: Brightness.dark),
              home: LearningLabScreen(appState: app, topic: topic, seed: 8))));
      await frames(t);
      await tap(t, 'lab-next');
      final target = topic.problems[8].modelTarget;
      for (var i = 0; i < target; i++) {
        await tap(t, 'quantity-add');
      }
      await tap(t, 'lab-check-model');
      await tap(t, 'lab-next');
      expect(find.text(topic.problems[1].prompt), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('lab-answer')), '11');
      for (var i = 0; i < 3; i++) {
        await tap(t, 'lab-help');
      }
      await tap(t, 'quantity-add');
      expect(
          t.widget<QuantityBridgeBoard>(find.byType(QuantityBridgeBoard)).moved,
          1);
      await tap(t, 'baby-tutor-entry');
      expect(
          t.widget<BabyTutorClassroom>(find.byType(BabyTutorClassroom)).answer,
          '11');
      expect(
          t.widget<QuantityBridgeBoard>(find.byType(QuantityBridgeBoard)).moved,
          1);
      await tap(t, 'baby-tutor-help');
      final dest = Platform.environment['LUMO_TUTOR_CAPTURES'];
      if (dest != null) {
        await captureLumoBoundary(
            t, boundary, '$dest/12-labor-${width.toInt()}.png',
            pixelRatio: 1.5);
      }
      await tap(t, 'baby-tutor-step-next');
      await tap(t, 'baby-tutor-dismiss-help');
      await t.binding.handlePopRoute();
      await frames(t);
      expect(find.byType(BabyTutorClassroom), findsNothing);
      expect(
          t
              .widget<TextField>(find.byKey(const ValueKey('lab-answer')))
              .controller!
              .text,
          '11');
      expect(
          t.widget<QuantityBridgeBoard>(find.byType(QuantityBridgeBoard)).moved,
          3);
      await t.enterText(find.byKey(const ValueKey('lab-answer')), '12');
      await tap(t, 'lab-check-answer');
      await frames(t, 40);
      final owner = await t.runAsync(app.captureLearningProfile);
      final record = owner!.profile.journey.records.values.single;
      expect(record.attempts,
          2); // one built example + one deliberate school answer
      expect(record.assistedCorrect, 2);
      expect(record.independentCorrect, 0);
      expect(owner.profile.dailyDone(), 1);
      await t.pumpWidget(const SizedBox());
      await frames(t);
      app.dispose();
    });
  }

  testWidgets(
      'practice opens the local 3D tutor, rotates, explains, retries and continues offline',
      (t) async {
    const boundary = ValueKey('baby-tutor-capture');
    await t.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => t.binding.setSurfaceSize(null));
    SharedPreferences.setMockInitialValues({});
    late LumoAppState app;
    await t.runAsync(() async {
      app = LumoAppState();
      await app.school.setActiveStudent('baby-tutor-local');
      await app.hydrateFromWallet();
      await app.ensureSettingsLoaded();
      await app.loadLearningProfile();
      app.updateSettings(const AppSettings(
          voiceEnabled: true,
          reduceAnimations: true,
          soundEnabled: false,
          aiProxyEnabled: false));
    });
    final clips = <_Clip>[];
    await t.pumpWidget(RepaintBoundary(
        key: boundary,
        child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(fontFamily: 'Nunito', brightness: Brightness.dark),
            home: Builder(
                builder: (context) => Scaffold(
                    body: BabyTutorEntry(
                        onOpen: () =>
                            Navigator.of(context).push(MaterialPageRoute<void>(
                                builder: (_) => BabyTutorLesson(
                                    appState: app,
                                    loadCues: () => Future.value(lines),
                                    createClip: () {
                                      final clip = _Clip();
                                      clips.add(clip);
                                      return clip;
                                    })))))))));
    await t.pumpAndSettle();
    Future<void> capture(String name) async {
      final dest = Platform.environment['LUMO_TUTOR_CAPTURES'];
      if (dest != null) {
        await captureLumoBoundary(t, boundary, '$dest/$name.png',
            pixelRatio: 1.5);
      }
    }

    await tap(t, 'baby-tutor-entry');
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }

    expect(find.text('7 + 5 = ?'), findsOneWidget);
    expect(clips.last.line, TutorLine.intro);
    expect(find.text('Hilf mir'), findsOneWidget);
    await capture('01-klein');
    await tap(t, 'quantity-add');
    expect(find.byKey(const ValueKey('tutor-bank-4')), findsNothing);
    await tap(t, 'baby-tutor-help');
    expect(find.text('Noch einmal'), findsOneWidget);
    expect(find.text('Weiter'), findsOneWidget);
    expect(find.text('1 von 2 · Bis zur Zehn'), findsOneWidget);
    expect(find.text('Stopp'), findsOneWidget);
    expect(find.text('Schließen'), findsOneWidget);
    expect(clips.last.line, TutorLine.bridge);
    final model = find.byKey(const ValueKey('baby-tutor-model'));
    final paint = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is BabyTutorMeshPainter);
    BabyTutorMeshPainter painter() =>
        t.widget<CustomPaint>(paint).painter! as BabyTutorMeshPainter;
    expect(painter().closeUp, true);
    await capture('02-gross-frontal');
    final yaw = painter().yaw;
    await t.drag(model, const Offset(70, 0));
    await t.pump(const Duration(milliseconds: 300));
    expect(painter().yaw, isNot(yaw));
    await capture('03-gedreht');
    await t.drag(model, const Offset(-70, 0));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('tutor-bank-4')), findsNothing);
    await tap(t, 'baby-tutor-repeat');
    expect(clips.last.line, TutorLine.bridge);
    expect(clips.last.rate, .76);
    clips.last.position
        .add(Duration(milliseconds: lines[TutorLine.bridge]!.mark!));
    await t.pump();
    await frames(t);
    expect(painter().marked, true);
    await capture('04-drei-freie-plaetze');
    app.updateSettings(app.state.settings.copyWith(reduceAnimations: false));
    await t.pump();
    clips.last.position
        .add(Duration(milliseconds: lines[TutorLine.bridge]!.mark! + 810));
    await t.pump();
    await frames(t);
    final chalk =
        t.widget<BabyTutorChalkboard>(find.byType(BabyTutorChalkboard));
    expect(chalk.progress, inExclusiveRange(0, 1));
    await capture('08-kreidestift');
    for (final (label, size) in [
      ('10-fold-cover', const Size(344, 882)),
      ('11-fold-open', const Size(690, 829)),
    ]) {
      await t.binding.setSurfaceSize(size);
      await t.pump();
      await capture(label);
      expect(t.takeException(), isNull);
    }
    await t.binding.setSurfaceSize(const Size(400, 800));
    await t.pump();
    app.updateSettings(app.state.settings.copyWith(reduceAnimations: true));
    await t.pump();
    await tap(t, 'baby-tutor-step-next');
    expect(clips.last.line, TutorLine.rest);
    expect(find.text('2 von 2 · Der Rest'), findsOneWidget);
    clips.last.position
        .add(Duration(milliseconds: lines[TutorLine.rest]!.mark!));
    await t.pump();
    expect(find.byKey(const ValueKey('tutor-bank-2')), findsNothing);
    await capture('05-zwei-uebrig');
    final playerBeforeRotation = clips.last;
    await t.binding.setSurfaceSize(const Size(725, 480));
    await t.pump();
    expect(clips.last, same(playerBeforeRotation));
    await capture('07-querformat');
    await t.binding.setSurfaceSize(const Size(400, 800));
    await t.pump();
    await tap(t, 'baby-tutor-answer-10');
    await frames(t, 60);
    expect(clips.last.line, TutorLine.wrong);
    expect(find.byKey(const ValueKey('tutor-bank-2')), findsNothing);
    await tap(t, 'baby-tutor-repeat');
    expect(clips.last.line, TutorLine.wrong);
    expect(clips.last.rate, .76);
    await tap(t, 'baby-tutor-dismiss-help');
    expect(find.text('7 + 5 = ?'), findsOneWidget);
    expect(find.text('Hilf mir'), findsOneWidget);
    expect(clips.last.closed, true);
    expect(find.byKey(const ValueKey('tutor-bank-2')), findsNothing);
    expect(
        t
            .widget<OutlinedButton>(
                find.byKey(const ValueKey('baby-tutor-answer-10')))
            .style!
            .backgroundColor!
            .resolve({}),
        const Color(0xff69492f));
    await capture('09-zurueck-zur-aufgabe');
    await tap(t, 'baby-tutor-help');
    expect(clips.last.line, TutorLine.bridge);
    await tap(t, 'baby-tutor-close');
    expect(find.byType(BabyTutorLesson), findsOneWidget);
    await tap(t, 'baby-tutor-close');
    await t.pumpAndSettle();
    expect(clips.last.closed, true);
    await tap(t, 'baby-tutor-entry');
    for (var i = 0; i < 4; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }

    expect(clips.last.line, TutorLine.wrong);
    expect(clips.last.rate, 1);
    await tap(t, 'baby-tutor-answer-12');
    await frames(t, 60);
    expect(clips.last.line, TutorLine.right);
    clips.last.position
        .add(Duration(milliseconds: lines[TutorLine.right]!.duration - 1));
    await t.pump();
    await frames(t);
    await capture('06-richtig');
    final lease = await t.runAsync(app.captureLearningProfile);
    final record = lease!.profile.journey.records.values.single;
    expect(record.attempts, 2);
    expect(record.assistedCorrect, 1);
    expect(record.independentCorrect, 0);
    expect(app.state.stars, 0);
    expect(app.state.xp, 0);
    await tap(t, 'baby-tutor-next');
    await t.pump(const Duration(milliseconds: 450));
    expect(find.byType(LearningLabScreen), findsOneWidget);
    expect(clips.last.closed, true);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
    app.dispose();
  });
}
