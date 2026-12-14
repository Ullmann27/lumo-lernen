import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_mesh.dart';
import 'package:lumo_lernen/widgets/baby_tutor/baby_tutor_stage.dart';
import 'package:lumo_lernen/widgets/baby_tutor/lesson_presenter.dart';
import 'package:lumo_lernen/widgets/baby_tutor/lumo_board_pointing.dart';

void main() {
  testWidgets('Lumo folgt der echten Tafelposition und wartet ohne Lob',
      (t) async {
    final dest = Platform.environment['LUMO_BOARD_WATCH_CAPTURE'];
    final boundary = GlobalKey();
    await t.runAsync(() async {
      await BabyTutorMesh.load();
    });
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(900, 720);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.view.resetPhysicalSize);

    Widget stage(String location, {bool watch = true, bool quiet = false}) {
      final below = location == 'below';
      final left = location == 'left';
      final screen = Size(below ? 360 : 840, 620);
      final fox = LumoBoardPointerOrigin(
          builder: (aim) => LessonPresenter(
                size: 320,
                height: 310,
                voice: null,
                ownedText: () => null,
                beat: 1,
                quiet: quiet,
                pointing: false,
                watchingBoard: watch,
                aim: aim,
              ));
      final letter = LumoBoardPointerTarget(
        child: SizedBox(
            width: 42,
            height: 55,
            child: DecoratedBox(
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: const Color(0xffddeaff), width: 4)),
            )),
      );
      return MaterialApp(
          home: Material(
              child: Center(
                  child: RepaintBoundary(
        key: boundary,
        child: SizedBox.fromSize(
            size: screen,
            child: ColoredBox(
              color: const Color(0xff10263d),
              child: LumoBoardPointing(
                quiet: quiet,
                drawGuideLine: false,
                child: Stack(children: [
                  Positioned(left: left ? 510 : 0, top: 0, child: fox),
                  if (location != 'none')
                    Positioned(
                      left: below
                          ? 40
                          : left
                              ? 35
                              : 465,
                      top: below ? 315 : 50,
                      width: 280,
                      height: 168,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                            color: const Color(0xff22465f),
                            borderRadius: BorderRadius.circular(20)),
                        child: Center(child: letter),
                      ),
                    ),
                ]),
              ),
            )),
      ))));
    }

    final finder = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is BabyTutorMeshPainter,
    );
    BabyTutorMeshPainter painter() =>
        t.widget<CustomPaint>(finder.first).painter! as BabyTutorMeshPainter;
    Future<void> put(Widget widget) async {
      await t.pumpWidget(widget);
      await t.runAsync(() => Future<void>.delayed(Duration.zero));
      await t.pump();
    }

    Future<void> snap(String name) async {
      if (dest == null) return;
      await t.runAsync(() async {
        final image = await (boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary)
            .toImage(pixelRatio: 1);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('$dest/$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
    }

    await put(stage('none', watch: false));
    await t.pump(const Duration(milliseconds: 350));
    expect(painter().boardWatch, (horizontal: 0.0, down: 0.0));
    await snap('wartet');

    await put(stage('right'));
    expect(painter().boardWatch.horizontal, closeTo(0, .02));
    await t.pump(const Duration(milliseconds: 120));
    final mid = painter().boardWatch.horizontal;
    expect(mid, inExclusiveRange(.15, .75));
    await put(stage('left'));
    expect(painter().boardWatch.horizontal, closeTo(mid, .02));
    await t.pump(const Duration(milliseconds: 350));
    expect(painter().boardWatch.horizontal, lessThan(-.85));
    await put(stage('right'));
    await t.pump(const Duration(milliseconds: 350));
    expect(painter().boardWatch.horizontal, greaterThan(.85));
    expect(painter().motionClip, TutorAct.idle);
    await snap('breit-rechts');

    await put(stage('below'));
    await t.pump(const Duration(milliseconds: 350));
    expect(painter().boardWatch.horizontal, closeTo(0, .18));
    expect(painter().boardWatch.down, greaterThan(.85));
    expect(painter().mouth, 'rest');
    await snap('schmal-unten');

    await put(stage('none'));
    await t.pump(const Duration(milliseconds: 350));
    expect(painter().boardWatch.down, closeTo(0, .02));
    await put(stage('right', quiet: true));
    expect(painter().boardWatch, (horizontal: 0.0, down: 0.0));
    expect(t.takeException(), isNull);
  });
}
