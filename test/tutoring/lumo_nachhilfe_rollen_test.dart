import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_catalog.dart';
import 'package:lumo_lernen/features/learning/lab/learning_workshop_guide_screen.dart';
import 'package:lumo_lernen/features/tutoring/lumo_nachhilfe_screen.dart';

import '../helpers/learning_workshop_model_harness.dart';

/// Rollenteilung (#578 ↔ Nachhilfelehrer): In der Lernwerkstatt „Über die
/// Zehn bauen“ (Plus bis 20) erklärt Baby-Lumo mit der Vorlesekarte. Der
/// Nachhilfe-Knopf gehört in die Übungsaufgabe, nicht in die Werkstatt –
/// es gibt keinen zweiten Hilfe-Knopf an derselben Stelle.
void main() {
  testWidgets(
      'Lernwerkstatt Plus bis 20: Baby-Lumo-Karte sichtbar, kein '
      'Nachhilfe-Knopf', (tester) async {
    final guide =
        WorkshopCatalog.guides.singleWhere((g) => g.id == 'guide-g1-ten');
    expect(guide.unit, 'Plus bis 20');
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(const Size(600, 1100));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    late LumoAppState app;
    await tester.runAsync(() async {
      app = LumoAppState();
      await app.school.setActiveStudent('rollen-kind');
      await app.hydrateFromWallet();
      await app.loadLearningProfile();
      app.update(app.state.copyWith(grade: 1));
      app.updateSettings(const AppSettings(
          voiceEnabled: false,
          autoReadEnabled: false,
          reduceAnimations: true,
          calmMode: true));
      await LumoVoice.instance.configure(
        identity: LumoVoiceIdentity.freeOffline,
        enabled: false,
        cloudVoiceEnabled: false,
        localVoiceLicenseAccepted: false,
      );
    });
    await tester.pumpWidget(MaterialApp(
      theme: LumoAppTheme.light(),
      home: LearningWorkshopGuideScreen(appState: app, guide: guide),
    ));
    await workshopFrames(tester);

    expect(find.byKey(const ValueKey('workshop-tutor-card')), findsOneWidget,
        reason: 'Baby-Lumo erklärt in der Werkstatt (#578).');
    expect(find.byKey(const ValueKey('nachhilfe-open')), findsNothing,
        reason: 'Der Nachhilfelehrer sitzt in der Übungsaufgabe.');
    expect(find.byType(LumoNachhilfeScreen), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await workshopFrames(tester);
    app.dispose();
  });
}
