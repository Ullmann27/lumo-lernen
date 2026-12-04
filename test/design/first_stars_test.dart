import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/onboarding/lumo_intro_tour.dart';

void main() {
  for (final size in [const Size(320, 640), const Size(740, 360)]) {
    testWidgets('Optional welcome stars and navigation at $size', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(data: MediaQueryData(size: size, disableAnimations: true),
          child: const LumoIntroTour(speak: false)),
      ));
      for (final i in [2, 0, 0, 1]) {
        final star = find.byKey(ValueKey('intro-star-$i'));
        await tester.ensureVisible(star);
        await tester.pump();
        await tester.tap(star);
        await tester.pump();
      }
      expect(find.textContaining('Alle drei leuchten'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('intro-next')));
      await tester.pumpAndSettle();
      expect(find.text('Wähle ein Fach'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
