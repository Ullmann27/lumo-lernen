import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/core/reward_wallet_repository.dart';
import 'package:lumo_lernen/features/learning/learning_content.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_audio.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_chalkboard.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_mesh.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_motion.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_stage.dart';
import 'package:lumo_lernen/widgets/fox/lumo_companion_requests.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/lumo_capture.dart';

/// Bildfolge des Tafel-Lumo aus dem echten Painter der App: Mundformen in
/// Nahaufnahme und jede Körperbewegung in mehreren Phasen. Kein Prüfschritt;
/// schreibt nur, wenn `LUMO_TUTOR_LOOK` ein Zielordner ist.
/// Optional: `LUMO_TUTOR_LOOK_SET=meshy_motion` (Bewegungssatz),
/// `LUMO_TUTOR_LOOK_CLIPS=tafel_walk,tafel_wave`, `LUMO_TUTOR_LOOK_STEPS=12`
/// (Bilder je Bewegung) und `LUMO_TUTOR_LOOK_YAW=0.6` (Blickwinkel in Radiant).
/// Der zweite Lauf nimmt das echte Widget neben der Tafel über die Zeit auf:
/// hereinlaufen, winken, erklären, zeigen, schreiben, richtig und falsch.
/// Der dritte Lauf öffnet echte Aufgaben aus vier Klassen und Fächern,
/// tippt „Hilf mir“ und nimmt den Lernbildschirm mit der Tafel auf.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dest = Platform.environment['LUMO_TUTOR_LOOK'];

  Future<void> shot(
    BabyTutorMeshPainter painter,
    String name, {
    Size size = const Size(360, 440),
    double zoom = 1,
    Offset focus = const Offset(.40, .51),
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xff203d55));
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(zoom);
    canvas.translate(-size.width * focus.dx, -size.height * focus.dy);
    painter.paint(canvas, size);
    final picture = recorder.endRecording();
    final image =
        await picture.toImage(size.width.round(), size.height.round());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$dest/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
    image.dispose();
    picture.dispose();
  }

  test('Tafel-Lumo: Mundformen und Bewegungen als Bildfolge', () async {
    if (dest == null) return;
    final mesh = await BabyTutorMesh.load();
    final motion = await BabyTutorMotion.load(
        Platform.environment['LUMO_TUTOR_LOOK_SET'] ?? 'motion');
    final clock = ValueNotifier<double>(.2);
    BabyTutorMeshPainter painter(String mouth,
            {String? clip, double phase = 0, double yaw = 0}) =>
        BabyTutorMeshPainter(
            mesh,
            clock,
            yaw,
            TutorLine.intro,
            mouth,
            false,
            false,
            const AlwaysStoppedAnimation(1),
            'rest',
            true,
            const AlwaysStoppedAnimation(0),
            skeleton: clip == null ? null : motion,
            motionClip: clip,
            body: AlwaysStoppedAnimation(phase));
    for (final mouth in ['rest', 'A', 'E', 'O', 'M', 'F', 'smile']) {
      await shot(painter(mouth), 'mund_${mouth}_vorn',
          zoom: 3.4, focus: const Offset(.40, .40));
      await shot(painter(mouth, yaw: 1.05), 'mund_${mouth}_seite',
          zoom: 3.4, focus: const Offset(.47, .40));
    }
    final wanted = Platform.environment['LUMO_TUTOR_LOOK_CLIPS'];
    final yaw =
        double.tryParse(Platform.environment['LUMO_TUTOR_LOOK_YAW'] ?? '') ??
            .45;
    final steps =
        int.tryParse(Platform.environment['LUMO_TUTOR_LOOK_STEPS'] ?? '') ?? 6;
    final names = wanted == null || wanted.isEmpty
        ? motion.clips.keys.toList()
        : wanted.split(',');
    for (final name in names) {
      expect(motion.clips, contains(name));
      for (var i = 0; i < steps; i++) {
        await shot(painter('rest', clip: name, phase: i / steps, yaw: yaw),
            'clip_${name}_${i.toString().padLeft(2, '0')}');
      }
    }
    clock.dispose();
  });

  testWidgets('Tafel-Lumo: Auftritt neben der Tafel über die Zeit',
      (tester) async {
    if (dest == null) return;
    await tester.binding.setSurfaceSize(const Size(520, 300));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.runAsync(() async {
      await BabyTutorMesh.load();
      await BabyTutorMotion.load(TutorAct.set);
    });
    final stage = GlobalKey();
    final act = ValueNotifier(const TutorAct());
    final line = ValueNotifier(TutorLine.intro);
    final mouth = ValueNotifier('rest');
    await tester.pumpWidget(MaterialApp(
        home: RepaintBoundary(
            key: stage,
            child: ColoredBox(
                color: const Color(0xff203d55),
                child: ListenableBuilder(
                    listenable: Listenable.merge([act, line, mouth]),
                    builder: (context, _) => Row(children: [
                          Expanded(
                              flex: 5,
                              child: BabyTutorModelView(
                                  height: 290,
                                  closeUp: true,
                                  interactive: false,
                                  line: line.value,
                                  marked: act.value.pointing,
                                  mouth: mouth.value,
                                  act: act.value)),
                          Expanded(
                              flex: 6,
                              child: BabyTutorChalkboard(
                                  line: line.value,
                                  progress: 1,
                                  start: 7,
                                  addend: 5,
                                  total: 12,
                                  large: true)),
                        ]))))));
    var frame = 0;
    Future<void> film(String name, int frames, {int step = 200}) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(Duration(milliseconds: step));
        await tester.runAsync(() async {
          final boundary = stage.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File(
              '$dest/zeit_${(frame++).toString().padLeft(3, '0')}_$name.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
    }

    await tester.pump();
    await tester.pump();
    await film('auftritt', 22);
    act.value = const TutorAct(speaking: true, beat: 1);
    mouth.value = 'A';
    await film('erklaeren', 6, step: 300);
    mouth.value = 'rest';
    await film('mund_zu', 4, step: 30);
    line.value = TutorLine.bridge;
    act.value = const TutorAct(speaking: true, pointing: true, beat: 2);
    await film('zeigen', 8, step: 400);
    act.value =
        const TutorAct(speaking: true, pointing: true, writing: true, beat: 3);
    await film('schreiben', 6, step: 500);
    line.value = TutorLine.wrong;
    act.value = const TutorAct(mood: TutorMood.wrong, beat: 4);
    await film('falsch', 8, step: 500);
    line.value = TutorLine.right;
    act.value = const TutorAct(mood: TutorMood.right, beat: 5);
    await film('richtig', 8, step: 400);
    await tester.pumpWidget(const SizedBox());
    act.dispose();
    line.dispose();
    mouth.dispose();
  });

  for (final (grade, subject, unit) in const [
    (1, 'Mathematik', 'Plus bis 10'),
    (2, 'Deutsch', 'Silben'),
    (4, 'Mathematik', 'Schriftliche Division'),
    (4, 'Sachunterricht', 'Wasserkreislauf'),
  ]) {
    testWidgets('Tafel in der echten Aufgabe: Klasse $grade $subject $unit',
        (tester) async {
      if (dest == null) return;
      SharedPreferences.setMockInitialValues({});
      LumoVoice.instance.isEnabled = false;
      LumoCompanionRequests.instance.taskContext.value = null;
      addTearDown(() => LumoVoice.instance.isEnabled = true);
      await tester.binding.setSurfaceSize(lumoCaptureSizes['phone']);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.runAsync(() async {
        await loadLumoCaptureFonts();
        // Android's own text font, so the board's words are readable here.
        final fonts = Directory(
            '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts');
        if (fonts.existsSync()) {
          final roboto = FontLoader('Roboto');
          for (final weight in ['Regular', 'Medium', 'Bold', 'Black']) {
            roboto.addFont(File('${fonts.path}/Roboto-$weight.ttf')
                .readAsBytes()
                .then((bytes) => ByteData.sublistView(bytes)));
          }
          await roboto.load();
        }
        await BabyTutorMesh.load();
        await BabyTutorMotion.load(TutorAct.set);
      });
      final state = LumoAppState(walletRepository: RewardWalletRepository());
      state.update(state.state.copyWith(
        grade: grade,
        subject: subject,
        unit: unit,
        sessionKind: LumoSessionKind.quickPractice,
        settings: const AppSettings(aiProxyEnabled: false, voiceEnabled: false),
      ));
      const screen = ValueKey('tafel-screen');
      await tester.pumpWidget(RepaintBoundary(
          key: screen,
          child: MaterialApp(
              debugShowCheckedModeBanner: false,
              home: Scaffold(body: LearningContent(appState: state)))));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      final name = 'aufgabe_${grade}_${unit.replaceAll(' ', '_')}';
      await captureLumoBoundary(tester, screen, '$dest/${name}_0_vorher.png');
      final help = find.widgetWithText(OutlinedButton, 'Hilf mir');
      await tester.ensureVisible(help);
      await tester.pump();
      await tester.tap(help);
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(milliseconds: 500));
      await captureLumoBoundary(tester, screen, '$dest/${name}_1_kommt.png');
      await tester.pump(const Duration(milliseconds: 900));
      await captureLumoBoundary(tester, screen, '$dest/${name}_2_winkt.png');
      await tester.pump(const Duration(milliseconds: 2400));
      await captureLumoBoundary(tester, screen, '$dest/${name}_3_zeigt.png');
      await tester.pumpWidget(const SizedBox());
    });
  }
}
