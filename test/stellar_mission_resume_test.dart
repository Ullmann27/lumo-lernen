import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/features/story/lumo_quest_hub_screen.dart';
import 'package:lumo_lernen/features/story/stellar_crystal_adventure.dart';
import 'package:lumo_lernen/features/story/stellar_crystal_graph.dart';
import 'package:lumo_lernen/features/story/stellar_crystal_progress_store.dart';
import 'package:lumo_lernen/features/story/stellar_observatory_graph.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('stellar branches resume per profile and keep missions separate',
      (tester) async {
    print('resume-test: create state');
    final appState = LumoAppState();
    addTearDown(appState.dispose);
    appState.state.grade = 2;
    print('resume-test: select child a');
    await appState.school.setActiveStudent('stellar-child-a');

    print('resume-test: pump hub');
    await tester.pumpWidget(
      MaterialApp(home: LumoQuestHubScreen(appState: appState)),
    );
    print('resume-test: hub ready');

    Future<void> open(String key) async {
      final card = find.byKey(ValueKey(key));
      print('resume-test: open $key');
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pump();
      print('resume-test: tapped $key');
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      print('resume-test: async settled $key');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(LumoStellarCrystalAdventure), findsOneWidget);
    }

    Future<void> closeMission() async {
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
    }

    Future<void> persist(String profileId, StellarMission mission) async {
      print('resume-test: persist wait $profileId ${mission.id}');
      await tester.runAsync(() async {
        await StellarCrystalProgressStore().load(
          profileId: profileId,
          grade: 2,
          mission: mission,
        );
      });
      print('resume-test: persist done $profileId ${mission.id}');
    }

    await open('quest-start-sternenkristalle');
    print('resume-test: crystal open');
    expect(find.text('Das Tor der Sterneninsel'), findsOneWidget);
    print('resume-test: welcome found');
    final enterCrystalMission = find.text('Zum Portal');
    print('resume-test: ensure enter visible');
    await tester.ensureVisible(enterCrystalMission);
    print('resume-test: enter visible');
    await tester.tap(enterCrystalMission);
    print('resume-test: tapped enter');
    await tester.pump();
    print('resume-test: pumped enter');
    expect(find.text('Der erste Kristall'), findsOneWidget);
    print('resume-test: question found');
    await persist('stellar-child-a', stellarCrystalMission);
    await closeMission();

    await appState.school.setActiveStudent('stellar-child-b');
    await open('quest-start-sternenkristalle');
    expect(find.text('Das Tor der Sterneninsel'), findsOneWidget);
    await closeMission();

    await appState.school.setActiveStudent('stellar-child-a');
    await open('quest-start-sternenkristalle');
    expect(find.text('Der erste Kristall'), findsOneWidget);
    expect(find.text('Zum Portal'), findsNothing);
    await closeMission();

    await open('quest-start-sternenobservatorium');
    expect(find.text('Das Sternenobservatorium'), findsWidgets);
    final enterObservatory = find.text('Ins Observatorium');
    await tester.ensureVisible(enterObservatory);
    await tester.tap(enterObservatory);
    await tester.pump();
    expect(find.text('Die Sternenfolge'), findsOneWidget);
    await persist('stellar-child-a', stellarObservatoryMission);
    await closeMission();

    await open('quest-start-sternenobservatorium');
    expect(find.text('Die Sternenfolge'), findsOneWidget);
    await closeMission();

    await open('quest-start-sternenkristalle');
    expect(find.text('Der erste Kristall'), findsOneWidget);
    expect(find.text('Die Sternenfolge'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
