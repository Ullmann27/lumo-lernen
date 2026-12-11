import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/widgets/baby_tutor/lumo_board_pointing.dart';

void main() {
  testWidgets(
      'Lumo points at the exact digit after the target and width change',
      (tester) async {
    Widget stage({required bool wide}) => MaterialApp(
            home: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
              width: wide ? 520 : 280,
              child: LumoBoardPointing(
                quiet: false,
                child: Flex(
                    direction: wide ? Axis.horizontal : Axis.vertical,
                    children: [
                      LumoBoardPointerOrigin(
                          builder: (_) =>
                              const SizedBox(width: 80, height: 100)),
                      LumoBoardPointerTarget(
                          characters: wide ? (12, 14) : (14, 15),
                          child: Text(
                              wide ? 'Zehnerfeld: 12' : 'Neben der 10: 2',
                              style: const TextStyle(fontSize: 16))),
                    ]),
              )),
        ));
    for (final wide in [false, true]) {
      await tester.pumpWidget(stage(wide: wide));
      await tester.pump();
      final painter = tester
          .widget<CustomPaint>(find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is LumoBoardPointerPainter,
          ))
          .painter! as LumoBoardPointerPainter;
      final aim = painter.aim.value!;
      final render = tester.renderObject<RenderParagraph>(
          find.text(wide ? 'Zehnerfeld: 12' : 'Neben der 10: 2'));
      final box = render
          .getBoxesForSelection(TextSelection(
              baseOffset: wide ? 12 : 14, extentOffset: wide ? 14 : 15))
          .single
          .toRect();
      expect((aim.target - render.localToGlobal(box.center)).distance,
          lessThan(.1));
    }
  });
}
