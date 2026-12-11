import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_audio.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_mesh.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_motion.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_stage.dart';

/// Bildfolge für die Wangenprüfung im Anruf: derselbe Painter, dasselbe
/// Modell und derselbe Bewegungssatz wie „LUMO anrufen“ (LessonPresenter →
/// BabyTutorModelView, `meshy_motion`). Kein Prüfschritt; schreibt nur,
/// wenn `LUMO_NOD_CAPTURE` ein Zielordner ist.
///
/// Szenen: neutral (`tafel_idle`), zuhören (`tafel_yes`, Zeile bridge wie im
/// Anruf), nicken beim Loben (`tafel_yes` + Lächeln + Nick-Morph), sprechen
/// beim Nicken (`tafel_yes` + Mundformen aus `cues.json`). Je frontal und
/// seitlich. 12 Bilder pro Sekunde, 3,3 s.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dest = Platform.environment['LUMO_NOD_CAPTURE'];

  Future<void> shot(BabyTutorMeshPainter painter, String name,
      {Size size = const Size(400, 400),
      double zoom = 2.1,
      Offset focus = const Offset(.40, .36)}) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xff203d55));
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

  test('LUMO anrufen: Nicken, Zuhören und Sprechen als Bildfolge', () async {
    if (dest == null) return;
    final mesh = await BabyTutorMesh.load();
    final motion = await BabyTutorMotion.load(TutorAct.set);
    final cues = (jsonDecode(
            File('assets/baby_tutor/cues.json').readAsStringSync())['intro']
        ['cues'] as List);
    String mouthAt(int ms) {
      var shape = 'rest';
      for (final cue in cues) {
        if ((cue['ms'] as int) <= ms) shape = cue['shape'] as String;
      }
      return shape;
    }

    const fps = 12, frames = 40;
    final yes = motion.clips['tafel_yes']!;
    for (final (view, yaw) in const [('vorn', 0.0), ('seite', 1.05)]) {
      for (final scene in const ['neutral', 'zuhoeren', 'nicken', 'sprechen']) {
        for (var f = 0; f < frames; f++) {
          final seconds = f / fps;
          final clip = scene == 'neutral' ? 'tafel_idle' : 'tafel_yes';
          final length =
              scene == 'neutral' ? motion.clips[clip]!.seconds : yes.seconds;
          final phase = (seconds / length).clamp(0.0, 1.0);
          final clock = ValueNotifier<double>((seconds / 4) % 1);
          final mouth = scene == 'sprechen'
              ? mouthAt(590 + (seconds * 1000).round())
              : 'rest';
          final painter = BabyTutorMeshPainter(
              mesh,
              clock,
              yaw,
              scene == 'nicken' ? TutorLine.right : TutorLine.bridge,
              mouth,
              true,
              false,
              const AlwaysStoppedAnimation(1),
              'rest',
              true,
              const AlwaysStoppedAnimation(0),
              skeleton: motion,
              motionClip: clip,
              body: AlwaysStoppedAnimation(phase),
              celebration: AlwaysStoppedAnimation(phase));
          await shot(painter,
              '${scene}_${view}_${f.toString().padLeft(3, '0')}',
              focus: Offset(yaw == 0 ? .40 : .44, .36));
          clock.dispose();
        }
      }
    }
  });
}
