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
    final appState = LumoAppState();
    addTearDown(appState.dispose);
    appState.state.grade = 2;
    await appState.school.setActiveStudent('stellar-child-a');

    await tester.pumpWidget(
      MaterialApp(home: LumoQuestHubScreen(appState: appState)),
    );

    Future<void> open(String key) async {
      final card = find.byKey(ValueKey(key));
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byType(LumoStellarCrystalAdventure), findsOneWidget);
    }

    Future<void> closeMission() async {
      final mission = find.byType(LumoStellarCrystalAdventure);
      Navigator.of(tester.element(mission)).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(mission, findsNothing);
    }

    Future<void> waitForSave(String profileId, StellarMission mission) async {
      final saved = await StellarCrystalProgressStore().load(
        profileId: profileId,
        grade: 2,
        mission: mission,
      );
      expect(saved, isNotNull);
    }

    await open('quest-start-sternenkristalle');
    expect(find.text('Das Tor der Sterneninsel'), findsOneWidget);
    final enterCrystalMission = find.text('Zum Portal');
    await tester.ensureVisible(enterCrystalMission);
    await tester.tap(enterCrystalMission);
    await tester.pump();
    expect(find.text('Der erste Kristall'), findsOneWidget);
    await waitForSave('stellar-child-a', stellarCrystalMission);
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
    await waitForSave('stellar-child-a', stellarObservatoryMission);
    await closeMission();

    await open('quest-start-sternenobservatorium');
    expect(find.text('Die Sternenfolge'), findsOneWidget);
    await closeMission();

    await open('quest-start-sternenkristalle');
    expect(find.text('Der erste Kristall'), findsOneWidget);
    expect(find.text('Die Sternenfolge'), findsNothing);

    // An open route must never expose or update a previous child's state.
    await appState.school.setActiveStudent('stellar-child-b');
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pump();
    expect(find.text('Das Abenteuer gehört zum vorherigen Kinderprofil.'),
        findsOneWidget);
    expect(find.text('Der erste Kristall'), findsNothing);
    expect(find.byKey(const ValueKey('stellar-choice-0')), findsNothing);
    expect(await StellarCrystalProgressStore().load(
      profileId: 'stellar-child-b',
      grade: 2,
      mission: stellarCrystalMission,
    ), isNull);
    expect(tester.takeException(), isNull);
  });
}
