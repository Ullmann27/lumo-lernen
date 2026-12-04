import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/features/home/home_content.dart';
import 'package:lumo_lernen/features/tutoring/lumo_call_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final (width, scale) in [(320.0, 2.0), (412.0, 1.0), (720.0, 1.0)]) {
    testWidgets('main menu opens the existing call at width $width, scale $scale',
        (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final app = LumoAppState();
      addTearDown(app.dispose);
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: Size(width, 915),
            textScaler: TextScaler.linear(scale),
            disableAnimations: true,
          ),
          child: Scaffold(
            body: HomeContent(
              appState: app,
              onSection: (_) {},
              drawBackground: false,
            ),
          ),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('home-learn')), findsOneWidget);
      expect(find.byKey(const ValueKey('home-games')), findsOneWidget);

      final call = find.byKey(const ValueKey('lumo-call-open'));
      if (call.evaluate().isEmpty) {
        await tester.scrollUntilVisible(call, 160,
            scrollable: find.byType(Scrollable).first);
      }
      await tester.ensureVisible(call);
      await tester.pump(const Duration(milliseconds: 100));
      expect(call.hitTestable(), findsOneWidget);
      expect(tester.getSize(call).shortestSide, greaterThanOrEqualTo(48));

      await tester.tap(call);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(LumoCallScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
