import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_mesh.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_motion.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_stage.dart';

BabyTutorMeshPainter _painter(WidgetTester tester) => tester
    .widget<CustomPaint>(find.descendant(
        of: find.byKey(const ValueKey('baby-tutor-model')),
        matching: find.byWidgetPredicate((widget) =>
            widget is CustomPaint && widget.painter is BabyTutorMeshPainter)))
    .painter! as BabyTutorMeshPainter;

Future<void> _show(WidgetTester tester, ValueNotifier<TutorAct> act,
    {ValueNotifier<String>? mouth, bool calm = false}) async {
  await tester.runAsync(() async {
    await BabyTutorMesh.load();
    await BabyTutorMotion.load(TutorAct.set);
  });
  await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
          data: MediaQueryData(disableAnimations: calm),
          child: Center(
              child: SizedBox(
                  width: 200,
                  child: ListenableBuilder(
                      listenable: Listenable.merge([act, mouth]),
                      builder: (context, _) => BabyTutorModelView(
                          height: 250,
                          closeUp: true,
                          interactive: false,
                          mouth: mouth?.value ?? 'rest',
                          act: act.value)))))));
  // The loaded mesh and movements reach the widget through the real event
  // loop; the test clock stands still meanwhile.
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Regie an der Tafel', () {
    test('diagonal hand-off preserves the size of the animated rig', () {
      final a = Float32List.fromList([1, 0, 0, 0, 0, 1, 0, 2, 0, 0, 1, 0]);
      final b = Float32List.fromList([0, -1, 0, 2, 1, 0, 0, 4, 0, 0, 1, 0]);
      blendTutorJoint(a, 0, b, 0, .5, a, 0);
      expect(a[0] * a[0] + a[1] * a[1] + a[2] * a[2], closeTo(1, .00001));
      expect(a[0] * a[4] + a[1] * a[5] + a[2] * a[6], closeTo(0, .00001));
      expect(a[3], 1);
      expect(a[7], 3);
    });
    test('jede gewählte Bewegung liegt im Meshy-Satz', () async {
      final motion = await BabyTutorMotion.load(TutorAct.set);
      final acts = [
        for (final mood in TutorMood.values)
          for (final speaking in [false, true])
            for (final pointing in [false, true])
              for (final writing in [false, true])
                TutorAct(
                    mood: mood,
                    speaking: speaking,
                    pointing: pointing,
                    writing: writing)
      ];
      final used = {TutorAct.walk, TutorAct.wave};
      for (final act in acts) {
        used.add(act.still.$1);
        for (var turn = 0; turn < 4; turn++) {
          used.add(act.clip(turn));
        }
      }
      expect(motion.clips.keys.toSet(), used,
          reason: 'kein fehlender und kein ungenutzter Clip im Paket');
      expect(motion.clips[TutorAct.idle]!.loop, isTrue);
      expect(motion.clips[TutorAct.walk]!.loop, isTrue);
      expect(motion.clips[TutorAct.wave]!.loop, isFalse);
    });

    test('Erklären, Zeigen, Schreiben und Reaktionen', () {
      expect(const TutorAct().clip(0), TutorAct.idle);
      expect(const TutorAct(speaking: true).clip(0), 'tafel_talk');
      expect(const TutorAct(speaking: true).clip(1), 'tafel_talk_open');
      expect(const TutorAct(speaking: true, pointing: true).clip(0),
          'tafel_show');
      expect(const TutorAct(speaking: true, pointing: true).clip(1),
          'tafel_point');
      expect(const TutorAct(speaking: true, pointing: true).clip(2),
          'tafel_talk');
      expect(const TutorAct(speaking: true, pointing: true).clip(3),
          'tafel_talk_open');
      expect(const TutorAct(speaking: true, writing: true).clip(3),
          'tafel_write');
      // Ohne Stimme zeigt Lumo einmal zur Tafel und steht dann ruhig.
      expect(const TutorAct(pointing: true).clip(0), 'tafel_show');
      expect(const TutorAct(pointing: true).clip(1), TutorAct.idle);
      const right = TutorAct(mood: TutorMood.right, speaking: true);
      expect([for (var i = 0; i < 4; i++) right.clip(i)],
          ['tafel_hop', 'tafel_yes', 'tafel_sway', 'tafel_sway']);
      const wrong = TutorAct(mood: TutorMood.wrong);
      expect([for (var i = 0; i < 3; i++) wrong.clip(i)],
          ['tafel_think', 'tafel_talk_open', TutorAct.idle]);
    });

    test('nur ein neuer Schritt beginnt eine neue Szene, Sprechen nicht', () {
      const quiet = TutorAct(pointing: true, beat: 3);
      const talking = TutorAct(pointing: true, beat: 3, speaking: true);
      expect(talking.scene, quiet.scene);
      expect(const TutorAct(pointing: true, beat: 4).scene,
          isNot(quiet.scene));
    });

    test('Mundöffnung einer Stimme ohne Lautmarken', () {
      expect(TutorAct.mouthFor(null), 'rest');
      expect(TutorAct.mouthFor(.02), 'rest');
      expect(TutorAct.mouthFor(.2), 'F');
      expect(TutorAct.mouthFor(.4), 'E');
      expect(TutorAct.mouthFor(.9), 'A');
    });
  });

  testWidgets('Lumo läuft herein, winkt und steht dann an seinem Platz',
      (tester) async {
    final act = ValueNotifier(const TutorAct());
    addTearDown(act.dispose);
    await _show(tester, act);
    var painter = _painter(tester);
    expect(painter.motionClip, TutorAct.walk);
    expect(painter.entrance.value, lessThan(.2));
    final seen = <String>{};
    var last = painter.entrance.value;
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      painter = _painter(tester);
      seen.add(painter.motionClip!);
      expect(painter.entrance.value, greaterThanOrEqualTo(last),
          reason: 'er geht nie rückwärts');
      last = painter.entrance.value;
    }
    expect(last, 1);
    expect(seen, containsAll([TutorAct.walk, TutorAct.wave, TutorAct.idle]));
    expect(painter.motionClip, TutorAct.idle);

    // Ein neuer Hinweis mit Stimme: Lumo zeigt zur Tafel, danach Ruhe.
    act.value = const TutorAct(speaking: true, pointing: true, beat: 1);
    await tester.pump();
    painter = _painter(tester);
    expect(painter.motionClip, 'tafel_show');
    expect(painter.fromClip, TutorAct.idle);
    expect(painter.cross.value, lessThan(1));
    act.value = const TutorAct(pointing: true, beat: 1);
    await tester.pump(const Duration(milliseconds: 500));
    expect(_painter(tester).motionClip, 'tafel_show',
        reason: 'die begonnene Geste läuft zu Ende');
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 50));
    expect(_painter(tester).motionClip, TutorAct.idle);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('ruhiger Bildschirm: kein Hereinlaufen, eine klare Haltung',
      (tester) async {
    final act = ValueNotifier(const TutorAct(pointing: true));
    addTearDown(act.dispose);
    await _show(tester, act, calm: true);
    final painter = _painter(tester);
    expect(painter.entrance.value, 1);
    expect(painter.motionClip, 'tafel_point');
    expect(painter.body.value, .5);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('der Mund gleitet zu und springt nicht', (tester) async {
    final act = ValueNotifier(const TutorAct(entrance: false));
    final mouth = ValueNotifier('rest');
    addTearDown(act.dispose);
    addTearDown(mouth.dispose);
    await _show(tester, act, mouth: mouth);
    mouth.value = 'A';
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    mouth.value = 'rest';
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 40));
    final closing = _painter(tester);
    expect(closing.mouth, 'rest');
    expect(closing.mouthFrom!['A'], closeTo(1, .01));
    expect(closing.blend.value, inExclusiveRange(.2, .6),
        reason: 'nach 40 ms ist der Mund erst teilweise zu');
    await tester.pump(const Duration(milliseconds: 120));
    expect(_painter(tester).blend.value, 1);
    await tester.pumpWidget(const SizedBox());
  });

  test('erhobene Arme verformen das Gesicht nicht', () async {
    // Meshys Armknochen zogen Wangen und Augen mit: Wangenbreite bis −24,8 %,
    // Augenabstand bis −13 % (tafel_hop). Siehe tools/baby_tutor/steady_face.py.
    final motion = await BabyTutorMotion.load(TutorAct.set);
    final mesh = jsonDecode(
            File('assets/baby_tutor/mesh.json').readAsStringSync())
        as Map<String, dynamic>;
    final groups = (mesh['groups'] as List).cast<String>();
    final rest = Float32List.fromList([
      for (final point in mesh['positions'] as List)
        for (final value in point as List) (value as num).toDouble()
    ]);
    var left = -1, right = -1;
    for (var i = 0; i < groups.length; i++) {
      if (groups[i] != 'head') continue;
      if (left < 0 || rest[i * 3] < rest[left * 3]) left = i;
      if (right < 0 || rest[i * 3] > rest[right * 3]) right = i;
    }
    List<double> centre(Float32List xyz, String group) {
      final sum = [0.0, 0.0, 0.0];
      var count = 0;
      for (var i = 0; i < groups.length; i++) {
        if (groups[i] != group) continue;
        count++;
        for (var axis = 0; axis < 3; axis++) {
          sum[axis] += xyz[i * 3 + axis];
        }
      }
      return [for (final value in sum) value / count];
    }

    double distance(List<double> a, List<double> b) => math.sqrt(
        math.pow(a[0] - b[0], 2) +
            math.pow(a[1] - b[1], 2) +
            math.pow(a[2] - b[2], 2));
    double eyes(Float32List xyz) =>
        distance(centre(xyz, 'eyeL'), centre(xyz, 'eyeR'));
    double cheeks(Float32List xyz) => distance(
        xyz.sublist(left * 3, left * 3 + 3),
        xyz.sublist(right * 3, right * 3 + 3));
    final restEyes = eyes(rest), restCheeks = cheeks(rest);
    expect(restEyes, greaterThan(.1));
    expect(restCheeks, greaterThan(.8));
    for (final clip in motion.clips.entries) {
      for (var frame = 0; frame < clip.value.frames; frame++) {
        final xyz = Float32List.fromList(rest);
        motion.deform(xyz, clip.key, frame / (clip.value.frames - 1));
        final reason = '${clip.key}, Bild $frame';
        expect(eyes(xyz) / restEyes, closeTo(1, .01), reason: reason);
        expect(cheeks(xyz) / restCheeks, closeTo(1, .01), reason: reason);
      }
    }
  });

  test('die Nase bleibt bei allen Mundformen an ihrem Platz', () {
    final mesh = jsonDecode(
            File('assets/baby_tutor/mesh.json').readAsStringSync())
        as Map<String, dynamic>;
    final positions = mesh['positions'] as List;
    var tip = 0;
    for (var i = 0; i < positions.length; i++) {
      final y = (positions[i][1] as num).toDouble();
      if (y > 1.2 &&
          y < 1.5 &&
          (positions[i][2] as num) > (positions[tip][2] as num)) {
        tip = i;
      }
    }
    final at = [for (final v in positions[tip]) (v as num).toDouble()];
    // Alle Punkte dicht an der Nasenspitze, auch die an der Texturnaht.
    final nose = <int>{
      for (var i = 0; i < positions.length; i++)
        if ([0, 1, 2].every((k) =>
            ((positions[i][k] as num).toDouble() - at[k]).abs() < .03))
          i
    };
    expect(nose, isNotEmpty);
    for (final shape in ['A', 'E', 'O', 'M', 'F', 'smile']) {
      final moved = [
        for (final entry in (mesh['morphs'] as Map)[shape] as List)
          entry[0] as int
      ].where(nose.contains);
      expect(moved, isEmpty, reason: 'Mundform $shape verschiebt die Nase');
    }
  });
}
