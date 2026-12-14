import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/games/shared/lumo_board_game_stage.dart';
import 'package:lumo_lernen/features/learning/scenes/place_value/place_value_material.dart';

/// Kleine feste Beschriftungen (Rundenzähler, Zahlenschild) folgen jetzt der
/// System-Schriftgröße, aber begrenzt (max. 1,3-fach), damit das Layout bei
/// großer Systemschrift nicht überläuft. Bei Standardgröße bleibt es 1:1.
Widget _host(double scale, Widget child) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: Scaffold(body: Center(child: SizedBox(width: 320, child: child))),
      ),
    );

double _fontSizeOf(WidgetTester tester, Finder finder) {
  final text = tester.widget<Text>(finder);
  final context = tester.element(finder);
  final style = DefaultTextStyle.of(context).style.merge(text.style);
  final scaler = text.textScaler ?? MediaQuery.textScalerOf(context);
  return scaler.scale(style.fontSize!);
}

void main() {
  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('Rundenzähler bei Systemschrift x$scale: begrenzt, ohne Überlauf',
        (tester) async {
      await tester.pumpWidget(_host(
          scale,
          const LumoBoardRoundProgress(
              currentIndex: 2, total: 5, correct: 1, reduceMotion: true)));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      final size = _fontSizeOf(tester, find.text('4'));
      expect(size, closeTo(11 * scale.clamp(1.0, 1.3), 0.01));
    });

    testWidgets('Zahlenschild bei Systemschrift x$scale: begrenzt, ohne Überlauf',
        (tester) async {
      await tester.pumpWidget(
          _host(scale, const PlaceValueBadge(text: '42', small: true)));
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull);
      final size = _fontSizeOf(tester, find.text('42'));
      expect(size, closeTo(11 * scale.clamp(1.0, 1.3), 0.01));
    });
  }
}
