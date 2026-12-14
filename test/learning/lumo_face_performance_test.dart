import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_audio.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_mesh.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_motion.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_stage.dart';

import 'lumo_face_performance_contract.dart' as contract;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Originalmesh: Öffnung, ruhige Übergänge und unabhängiges Blinzeln',
      contract.main);

  test('Zielwechsel im laufenden Übergang hält Haut und Pose am selben Ort',
      () async {
    final mesh = await BabyTutorMesh.load();
    final motion = await BabyTutorMotion.load(TutorAct.set);
    final original = Float32List.fromList(mesh.xyz);
    final before = Float32List.fromList(original);
    motion.deform(before, 'tafel_talk', .31,
        from: 'tafel_yes', fromPhase: .46, mix: .37);
    final source = motion.capturePose('tafel_talk', .31,
        from: 'tafel_yes', fromPhase: .46, mix: .37);
    final after = Float32List.fromList(original);
    motion.deform(after, 'tafel_show', 0,
        bindPose: true, mix: 0, fromPose: source);
    var largestJump = 0.0;
    for (var i = 0; i < before.length; i++) {
      final jump = (after[i] - before[i]).abs();
      if (jump > largestJump) largestJump = jump;
    }
    expect(largestJump, lessThan(.00001));
  });

  test('Optionaler Bildbeleg aus dem originalen Tafel-Painter', () async {
    final dest = Platform.environment['LUMO_FACE_CAPTURE'];
    if (dest == null) return;
    await Directory(dest).create(recursive: true);
    final mesh = await BabyTutorMesh.load();
    final motion = await BabyTutorMotion.load(TutorAct.set);
    for (final (label, shape, seconds, pose, yaw) in [
      ('a-frontal', 'A', .7, 'tafel_idle', .0),
      ('o-halbprofil', 'O', .7, 'tafel_show', .32),
      ('m-geschlossen', 'M', .7, 'tafel_idle', .0),
      ('blink', 'rest', 2.34, 'tafel_idle', .0),
      ('blink-altzeit', 'rest', 4.02, 'tafel_idle', .0),
      ('zeigen', 'rest', .7, 'tafel_point', .0),
    ]) {
      const size = Size(400, 400);
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..drawColor(const Color(0xff203d55), BlendMode.src)
        ..translate(size.width / 2, size.height / 2)
        ..scale(1.7)
        ..translate(-size.width * .40, -size.height * .36);
      final clock = ValueNotifier<double>(seconds / 6);
      BabyTutorMeshPainter(
        mesh,
        clock,
        yaw,
        TutorLine.bridge,
        shape,
        true,
        false,
        const AlwaysStoppedAnimation(1),
        'rest',
        true,
        const AlwaysStoppedAnimation(0),
        skeleton: motion,
        motionClip: pose,
        body: const AlwaysStoppedAnimation(.42),
      ).paint(canvas, size);
      final picture = recorder.endRecording();
      final image = await picture.toImage(400, 400);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('$dest/$label.png').writeAsBytes(png!.buffer.asUint8List());
      image.dispose();
      picture.dispose();
      clock.dispose();
    }
  });
}
