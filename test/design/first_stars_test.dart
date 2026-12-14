import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lumo_lernen/core/lumo_music.dart';
import 'package:lumo_lernen/features/home/widgets/home_music_switch.dart';
import 'package:lumo_lernen/features/onboarding/lumo_intro_tour.dart';

void main() {
  testWidgets('Quiet music defaults on and an explicit mute is remembered',
      (tester) async {
    final music = LumoMusic.instance;
    await music.dispose();
    addTearDown(music.dispose);
    SharedPreferences.setMockInitialValues({});
    Widget home() => MaterialApp(
            home: Scaffold(
          body: HomeMusicSwitch(builder: (control) => control),
        ));
    await tester.pumpWidget(home());
    await tester.pumpAndSettle();
    final tile = find.byKey(const ValueKey('home-quiet-music'));
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    // Simulate reopening the app, not just rebuilding a widget that would
    // retain the singleton's in-memory mute while losing the stored setting.
    await music.dispose();
    await tester.pumpWidget(home());
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);

    await tester.tap(tile);
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await music.dispose();
    await tester.pumpWidget(home());
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
  });

  testWidgets('An explicit mute from the old home menu is kept on upgrade',
      (tester) async {
    final music = LumoMusic.instance;
    await music.dispose();
    addTearDown(music.dispose);
    SharedPreferences.setMockInitialValues({'home_quiet_music_v1': false});
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: HomeMusicSwitch(builder: (control) => control)),
    ));
    await tester.pumpAndSettle();
    final tile = find.byKey(const ValueKey('home-quiet-music'));
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);
  });

  for (final size in [const Size(320, 640), const Size(740, 360)]) {
    testWidgets('Optional welcome stars and navigation at $size',
        (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
            data: MediaQueryData(size: size, disableAnimations: true),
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
