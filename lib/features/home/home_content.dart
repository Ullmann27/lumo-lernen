import 'widgets/home_music_switch.dart';
import '../../widgets/design/lumo_adventure_card.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../report/lumo_coach_card.dart';
import '../shared/widgets/lumo_mission_journey.dart';
import 'widgets/lumo_subject_showcase_card.dart';
import 'widgets/lumo_home_hero.dart';
import 'widgets/lumo_subject_register.dart';
import '../help/lumo_help_screen.dart';
import '../news/lumo_news_screen.dart';
import '../tutoring/lumo_call_screen.dart';
import '../tutorial/lumo_tutorial.dart';
import '../tutorial/lumo_tutorial_call_demo.dart';
import '../holo_lab/lumo_holo_lab_screen.dart';
import '../lumo3d/lumo3d_launcher.dart';
import '../onboarding/lumo_intro_tour.dart';
import '../teacher_demo/demo_pin_dialog.dart';
import '../teacher_demo/teacher_demo_screen.dart';
import '../../widgets/design/lumo_section_heading.dart';
import '../teacher/student_assignments_card.dart';
import '../parent_tasks/parent_tasks_entry_card.dart';
import '../room/lumo_room_screen.dart';
import '../recognition/lumo_task_recognition_screen.dart';
import '../../app/app_state.dart';
import '../../app/app_theme.dart';
import '../../core/school_exercise_generator.dart';
import '../../core/lumo_personal_daily_tutor_planner.dart';
import 'widgets/lumo_personal_daily_plan_card.dart';
import '../../widgets/fox/lumo_companion_requests.dart';
import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/design/lumo_design_system.dart';
import '../../widgets/fox/lumo_character.dart';
import '../journal/lumo_journal_screen.dart';
import '../learning/lumo_abc_tafel_screen.dart';
import '../learning/lumo_rechentricks_poster_screen.dart';
import '../learning/curriculum_activities_screen.dart';
import '../learning/lab/learning_lab_hub.dart';
import '../learning/baby_tutor_lesson.dart';
import '../live/lumo_live_pro_screen.dart';
import '../cosmos/lumo_cosmos_screen.dart';
import '../lumo_welt/lumo_welt_screen.dart';
import '../magic_hub/lumo_magic_hub_screen.dart';
import '../photo_lesson/lumo_photo_lesson_screen.dart';
import '../reading/lumo_reading_buddy_screen.dart';
import '../rewards/achievements_wall_screen.dart';
import '../story/lumo_quest_hub_screen.dart';
import '../story/lumo_story_library_screen.dart';

/// The two main routes stay visible before progress and optional activities.
/// Every progress value comes from the current profile or persisted wallet.
class HomeContent extends StatelessWidget {
  const HomeContent({
    super.key,
    required this.appState,
    required this.onSection,
    this.drawBackground = true,
    this.onBrowseSubject,
  });

  final LumoAppState appState;
  final ValueChanged<LumoSection> onSection;
  final ValueChanged<String>? onBrowseSubject;

  /// Im App-Rahmen malt die Shell die Szene vollflächig.
  final bool drawBackground;

  void _startPractice(String subject, {String? unit}) {
    final lastUnit = appState.learningProfile.lastTopics[subject];
    final currentGradeUnits = Curriculum.unitsForGrade(
        subject, appState.state.grade,
        currentGradeOnly: true);
    // A profile may retain a topic from the previous school year. Do not
    // silently resume a first-grade task under a fourth-grade home tile.
    final resumable = lastUnit != null && currentGradeUnits.contains(lastUnit)
        ? lastUnit
        : null;
    appState.update(appState.state.copyWith(
      subject: subject,
      unit: unit ?? resumable ?? 'Alle',
      mood: LumoMood.point,
      lumoMessage: 'Wir üben $subject. Ich helfe dir Schritt für Schritt.',
      sessionKind: LumoSessionKind.quickPractice,
    ));
    onSection(LumoSection.exercises);
  }

  Future<void> _chooseTutorTask(BuildContext context) async {
    String? subject;
    final result = await showModalBottomSheet<({String subject, String? unit})>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => StatefulBuilder(builder: (context, update) {
        final subjects =
            Curriculum.exerciseSubjectsForGrade(appState.state.grade);
        final units = subject == null
            ? const <String>[]
            : Curriculum.unitsForGrade(subject!, appState.state.grade,
                currentGradeOnly: true);
        return FractionallySizedBox(
            heightFactor: .82,
            child: Column(children: [
              ListTile(
                  leading: subject == null
                      ? const Icon(Icons.school_outlined)
                      : IconButton(
                          tooltip: 'Zur Fachauswahl',
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => update(() => subject = null)),
                  title: Text(subject ?? 'Mit Baby-Lumo üben'),
                  trailing: IconButton(
                      tooltip: 'Schließen',
                      onPressed: () => Navigator.pop(sheet),
                      icon: const Icon(Icons.close))),
              Expanded(
                  child: ListView(key: ValueKey(subject), children: [
                if (subject == null) ...[
                  if (appState.state.grade == 1)
                    ListTile(
                        key: const ValueKey('tutor-marble-workshop'),
                        leading: const Icon(Icons.bubble_chart_outlined),
                        title: const Text('Kugelwerkstatt mit Tim'),
                        subtitle:
                            const Text('Zwei Kugeln rollen und zusammenzählen'),
                        onTap: () => Navigator.pop(
                            sheet, (subject: '', unit: 'Plus bis 10'))),
                  for (final name in subjects)
                    ListTile(
                        title: Text(name),
                        trailing: const Icon(Icons.chevron_right),
                        key: ValueKey('tutor-subject-$name'),
                        onTap: () => update(() => subject = name)),
                  ListTile(
                      key: const ValueKey('tutor-bridge-lab'),
                      title: const Text('Zehnerbrücke im Lernlabor'),
                      subtitle: const Text('7 + 5 mit Steinen legen'),
                      onTap: () =>
                          Navigator.pop(sheet, (subject: '', unit: null))),
                ] else ...[
                  if (subject != 'Lesen')
                    ListTile(
                        title: const Text('Gemischte Aufgaben'),
                        onTap: () => Navigator.pop(
                            sheet, (subject: subject!, unit: 'Alle'))),
                  for (final unit in units
                      .where((u) =>
                          u != 'Alle' &&
                          !const {'aktives lesen', 'vorlesen'}
                              .contains(u.toLowerCase()))
                      .toSet())
                    ListTile(
                        key: ValueKey('tutor-unit-$unit'),
                        title: Text(Curriculum.prettifyUnit(unit)),
                        onTap: () => Navigator.pop(
                            sheet, (subject: subject!, unit: unit))),
                ],
              ])),
            ]));
      }),
    );
    if (!context.mounted || result == null) return;
    if (result.subject.isEmpty && result.unit == 'Plus bis 10') {
      appState.requestMarbleWorkshop();
      _startPractice('Mathematik', unit: result.unit);
    } else if (result.subject.isEmpty) {
      _open(context, BabyTutorLesson(appState: appState));
    } else {
      _startPractice(result.subject, unit: result.unit);
    }
  }

  /// Nachhilfestunde zum Thema, das der Tagesplan aus echten Ergebnissen wählt.
  void _startTutoringHour(LumoDailyTutorStep step) {
    appState.update(appState.state.copyWith(
      subject: step.subject,
      unit: step.unit,
      mood: LumoMood.point,
      lumoMessage: 'Nachhilfe: Wir wärmen uns auf, dann erkläre ich dir '
          '${step.unit} und wir üben zusammen.',
      sessionKind: LumoSessionKind.tutoring,
    ));
    onSection(LumoSection.exercises);
  }

  void _browseSubject(String subject) {
    if (onBrowseSubject != null) {
      onBrowseSubject!(subject);
    } else {
      appState.update(appState.state.copyWith(subject: subject));
      onSection(LumoSection.learn);
    }
  }

  /// Schul-Demo 24.11.2026: sichtbarer Einstieg für Lehrkräfte, mit PIN.
  Future<void> _openTeacherDemo(BuildContext context) async {
    final ok = await DemoPinDialog.show(context);
    if (!ok || !context.mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const TeacherDemoScreen()),
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  void _startReading() {
    appState.update(appState.state.copyWith(
      subject: 'Lesen',
      unit: 'Aktives Lesen',
      mood: LumoMood.think,
      lumoMessage: 'Wir lesen gemeinsam, Satz für Satz.',
    ));
    onSection(LumoSection.reading);
  }

  int _correctFor(String subject) => appState
      .learningSkills()
      .values
      .where((record) => record.subject == subject)
      .fold(0, (total, record) => total + record.correct);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: appState,
        builder: (context, _) {
          final state = appState.state;
          final name = state.childName.trim().isEmpty
              ? 'Lumo-Freund'
              : state.childName.trim();
          final reduceMotion = state.settings.reduceAnimations ||
              state.settings.calmMode ||
              MediaQuery.disableAnimationsOf(context);
          final recommendation = appState.topLearningRecommendation();
          final missionUnit = recommendation?.unit;
          final missionTitle = missionUnit != null && missionUnit != 'Alle'
              ? Curriculum.prettifyUnit(missionUnit)
              // Eine Empfehlung ohne Fach startet unten Mathematik; der Titel
              // nennt deshalb dasselbe Fach statt „null“.
              : recommendation?.subject == null
                  ? 'Kurze Mathe-Runde'
                  : 'Kurze Runde: ${recommendation!.subject}';
          void startMission() => _startPractice(
                recommendation?.subject ?? 'Mathematik',
                unit: missionUnit,
              );
          final personalSteps = appState.learningProfileLoaded
              ? const LumoPersonalDailyTutorPlanner().buildEvidencePlan(
                  appState.learningSkills(),
                  appState.learningJourney(),
                  grade: state.grade,
                  isEligible: (record) => Curriculum.unitsForGrade(
                    record.subject,
                    state.grade,
                    currentGradeOnly: true,
                  ).contains(record.unit),
                )
              : const <LumoDailyTutorStep>[];
          return LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 320;
              // Bild 01: vier Kacheln in einer Reihe; schmal oder mit großer
              // Schrift zwei pro Reihe, damit die Namen ganz lesbar bleiben.
              final textScale = MediaQuery.textScalerOf(context).scale(1);
              // Exactly two primary routes; keep them balanced on Fold too.
              const columns = 2;
              final missionInHero = constraints.maxWidth / textScale >= 235;
              final actions = <Widget>[
                LumoColorTile(
                  key: const ValueKey('home-learn'),
                  title: 'Lernen',
                  subtitle: 'Mathe, Deutsch und mehr',
                  icon: Icons.menu_book_rounded,
                  iconAsset: 'assets/lumo_design/icons/book_open.png',
                  sceneAsset: 'assets/lumo_design/bg/bg_learn.png',
                  color: LumoVisualTokens.learning,
                  onTap: () => onSection(LumoSection.learn),
                ),
                LumoColorTile(
                  key: const ValueKey('home-games'),
                  title: 'Spielen',
                  subtitle: 'Lumo Kart, Memory und mehr',
                  icon: Icons.sports_esports_rounded,
                  iconAsset: 'assets/lumo_design/icons/gamepad.png',
                  sceneAsset: 'assets/lumo_design/bg/bg_kart.png',
                  color: LumoVisualTokens.games,
                  onTap: () => onSection(LumoSection.games),
                ),
              ];
              return HomeMusicSwitch(builder: (musicControl) {
                final list = ListView(
                  key: const PageStorageKey('lumo-home-scroll'),
                  padding: EdgeInsets.fromLTRB(16, compact ? 4 : 12, 16, 24),
                  children: [
                    _HomeEntrance(
                      reduceMotion: reduceMotion,
                      child: LumoHomeHero(
                        name: name,
                        reduceMotion: reduceMotion,
                        onLearn: () => onSection(LumoSection.learn),
                        onTutor: () => _chooseTutorTask(context),
                        missionTitle: missionInHero ? missionTitle : null,
                        onMission: missionInHero ? startMission : null,
                      ),
                    ),
                    SizedBox(height: compact ? 4 : 10),
                    GridView.count(
                      crossAxisCount: columns,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      mainAxisExtent: compact
                          // Keep the two primary actions within a narrow Fold
                          // cover without shrinking their 48dp touch targets.
                          ? (textScale > 1.2 ? 140 * textScale - 28 : 150)
                          : textScale > 1.2
                              ? 140 * textScale.clamp(1.0, 2.0)
                              : 160,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        for (var i = 0; i < actions.length; i++)
                          _HomeEntrance(
                            reduceMotion: reduceMotion,
                            delay: Duration(milliseconds: 120 + i * 60),
                            child: actions[i],
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Schul-Demo 24.11.2026: Fächer als klare Register direkt unter Lernen/Spielen.
                    LumoSubjectRegister(
                      onSubject: _browseSubject,
                      onGames: () => onSection(LumoSection.games),
                      // Hilfe steht ganz vorn: Wer sich nicht auskennt, sieht
                      // sie ohne Wischen.
                      leading: [
                        LumoRegisterAction(
                          entry: const LumoRegisterEntry(
                            id: 'help',
                            title: 'Hilfe',
                            hint: 'So fängst du an',
                            icon: Icons.help_rounded,
                            color: Color(0xFF0B7C74),
                          ),
                          onTap: () => LumoHelpScreen.show(context,
                              onParentArea: () =>
                                  onSection(LumoSection.settings)),
                        ),
                        // The call sits in the register so the menu keeps its
                        // height and every entry below stays where it was.
                        LumoRegisterAction(
                          entry: const LumoRegisterEntry(
                            id: 'call',
                            title: 'LUMO anrufen',
                            hint: 'Lumo erklärt es dir',
                            icon: Icons.support_agent_rounded,
                            color: Color(0xFF142B4A),
                          ),
                          // Nur an der Anruf-Station der geführten Runde
                          // öffnet sich der gekennzeichnete Demo-Anruf.
                          onTap: () => LumoTutorial.instance.takesCall
                              ? unawaited(LumoTutorialCallDemo.open(
                                  context, appState))
                              : _open(
                                  context, LumoCallScreen(appState: appState)),
                        ),
                        LumoRegisterAction(
                          entry: const LumoRegisterEntry(
                            id: 'space-expedition',
                            title: 'Weltall',
                            hint: '3D-Entdeckungsreise und Filme',
                            icon: Icons.rocket_launch_rounded,
                            color: Color(0xFF41317F),
                          ),
                          onTap: () => unawaited(launchLumo3D(
                            context,
                            scene: 'expedition',
                            grade: appState.state.grade,
                            subject: 'Sachunterricht',
                            appState: appState,
                          )),
                        ),
                      ],
                      extras: [
                        LumoRegisterAction(
                          entry: const LumoRegisterEntry(
                            id: 'intro',
                            title: 'Lumo-Intro',
                            hint: 'Lumo zeigt dir alles',
                            icon: Icons.play_circle_fill_rounded,
                            color: Color(0xFF16728F),
                          ),
                          onTap: () => LumoIntroTour.show(context),
                        ),
                        LumoRegisterAction(
                          entry: const LumoRegisterEntry(
                            id: 'teacher',
                            title: 'Für Lehrkräfte',
                            hint: 'Demo-Klasse und Auswertung',
                            icon: Icons.school_rounded,
                            color: Color(0xFF8A6D1F),
                          ),
                          onTap: () => _openTeacherDemo(context),
                        ),
                      ],
                    ),
                    if (!missionInHero) ...[
                      const SizedBox(height: 10),
                      LumoHomeMissionButton(
                        title: missionTitle,
                        onTap: startMission,
                      ),
                    ],
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      key: const ValueKey('home-3d-workshop'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                        backgroundColor: const Color(0xFF144D69),
                        foregroundColor: LumoVisualTokens.white,
                        side: const BorderSide(color: LumoVisualTokens.cyan),
                      ),
                      onPressed: () =>
                          _open(context, LearningLabHub(appState: appState)),
                      icon: const Icon(Icons.view_in_ar_rounded),
                      label: const Text('3D-Lernwerkstatt mit Lumo'),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: textScale > 1.2 ? 80 * textScale : 82,
                      child: Row(children: [
                        Expanded(
                            child: LumoAdventureCard(
                          key: const ValueKey('home-secondary-tests'),
                          title: 'Tests',
                          subtitle: 'Wissen überprüfen',
                          compact: true,
                          artwork: 'assets/lumo_design/icons/trophy_gold.png',
                          scene: 'assets/lumo_design/bg/bg_tests.png',
                          accent: LumoVisualTokens.gold,
                          onTap: () => onSection(LumoSection.tests),
                        )),
                        const SizedBox(width: 8),
                        Expanded(
                            child: LumoAdventureCard(
                          key: const ValueKey('home-secondary-rewards'),
                          title: 'Belohnungen',
                          subtitle: 'Deine Sterne und Extras',
                          compact: true,
                          artwork:
                              'assets/lumo_design/icons/treasure_chest.png',
                          scene: 'assets/lumo_design/bg/bg_home.png',
                          accent: LumoVisualTokens.gold,
                          onTap: () => onSection(LumoSection.rewards),
                        )),
                      ]),
                    ),
                    const SizedBox(height: 10),
                    // News und Holo-Labor teilen sich eine Zeile: Die Startseite
                    // wird dadurch nicht höher, nichts darunter rutscht weg.
                    Row(children: [
                      Expanded(
                        child: FilledButton.icon(
                          key: const ValueKey('home-lumo-news'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(56),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            backgroundColor: const Color(0xFF103A7A),
                            foregroundColor: LumoVisualTokens.white,
                            side:
                                const BorderSide(color: LumoVisualTokens.cyan),
                          ),
                          onPressed: () =>
                              _open(context, const LumoNewsScreen()),
                          icon: const Icon(Icons.newspaper_rounded),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('LUMO News', maxLines: 1),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          key: const ValueKey('home-holo-lab'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(56),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            backgroundColor: const Color(0xFF0B2C5C),
                            foregroundColor: LumoVisualTokens.white,
                            side: const BorderSide(
                                color: LumoVisualTokens.cyanBright, width: 1.4),
                          ),
                          onPressed: () => _open(context,
                              LumoHoloLabScreen(reduceMotion: reduceMotion)),
                          icon: const Icon(Icons.blur_on_rounded,
                              color: LumoVisualTokens.cyanBright),
                          label: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('Holo-Labor', maxLines: 1),
                          ),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    _HomeEntrance(
                      reduceMotion: reduceMotion,
                      delay: const Duration(milliseconds: 60),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: const ValueKey('home-kart-banner'),
                          borderRadius: BorderRadius.circular(24),
                          onTap: () => onSection(LumoSection.games),
                          child: _KartBanner(compact: compact),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Primary action comes before secondary panels and repeated subjects.
                    const LumoSectionHeading(
                      title: 'Das passt heute zu dir',
                      subtitle:
                          'Eine passende Lernrunde für deinen nächsten Schritt',
                      icon: Icons.auto_awesome_rounded,
                      accent: LumoVisualTokens.gold,
                    ),
                    const SizedBox(height: 10),
                    _RecommendationCard(
                      message: recommendation?.message ??
                          'Wähle ein Fach. Wir starten mit kleinen Schritten.',
                      label: recommendation?.cta ?? 'Kurze Lernrunde',
                      onTap: () => _startPractice(
                        recommendation?.subject ?? 'Mathematik',
                        unit: recommendation?.unit,
                      ),
                    ),
                    if (personalSteps.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      LumoPersonalDailyPlanCard(
                        steps: personalSteps,
                        onStart: (step) =>
                            _startPractice(step.subject, unit: step.unit),
                        onStartTutoring: _startTutoringHour,
                      ),
                    ],
                    const SizedBox(height: 10),
                    Card(
                      color: LumoVisualTokens.glass,
                      child: ExpansionTile(
                        key: const PageStorageKey<String>('home-all-subjects'),
                        title: const Text('Alle Fächer direkt öffnen',
                            style: TextStyle(
                                color: LumoVisualTokens.white,
                                fontFamily: 'Nunito',
                                fontWeight: FontWeight.w900)),
                        subtitle: const Text('Elf Lernwelten und Logik',
                            style: TextStyle(color: LumoVisualTokens.muted)),
                        leading: const Icon(Icons.school_rounded,
                            color: LumoVisualTokens.cyanBright),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const LumoSectionHeading(
                                  title: 'Deine Lernfächer',
                                  subtitle:
                                      'Wähle deine Lernwelt und sammle neue Erfolge',
                                  icon: Icons.school_rounded,
                                  accent: LumoVisualTokens.cyanBright,
                                ),
                                const SizedBox(height: 10),
                                LayoutBuilder(
                                  builder: (context, bounds) {
                                    final scale =
                                        MediaQuery.textScalerOf(context)
                                            .scale(1);
                                    // 1989: no broken words or microscopic illustration columns
                                    // on narrow Android/Fold covers. One legible premium card
                                    // per row; three columns only on a spacious unfolded Fold.
                                    final columns = bounds.maxWidth >= 700 &&
                                            scale <= 1.3
                                        ? 3
                                        : bounds.maxWidth >= 460 && scale <= 1.2
                                            ? 2
                                            : 1;
                                    const gap = 10.0;
                                    final width = (bounds.maxWidth -
                                            (columns - 1) * gap) /
                                        columns;
                                    final grade = appState.state.grade;
                                    final cards = <Widget>[
                                      _SubjectCard(
                                        subject: 'Mathematik',
                                        subtitle: 'Zahlen, Rechnen und Formen',
                                        icon: Icons.calculate_rounded,
                                        color: const Color(0xFFFFC04A),
                                        completed: _correctFor('Mathematik'),
                                        onTap: () =>
                                            _browseSubject('Mathematik'),
                                      ),
                                      _SubjectCard(
                                        subject: 'Deutsch',
                                        subtitle: 'Buchstaben und Wörter',
                                        icon: Icons.menu_book_rounded,
                                        color: const Color(0xFFD6A0FF),
                                        completed: _correctFor('Deutsch'),
                                        onTap: () => _browseSubject('Deutsch'),
                                      ),
                                      _SubjectCard(
                                        subject: 'Lesen',
                                        subtitle: 'Geschichten verstehen',
                                        icon: Icons.auto_stories_rounded,
                                        color: const Color(0xFF86E8A1),
                                        completed: _correctFor('Lesen'),
                                        onTap: _startReading,
                                      ),
                                      _SubjectCard(
                                        subject: 'Schreiben',
                                        subtitle: 'Buchstaben gestalten',
                                        icon: Icons.edit_rounded,
                                        color: const Color(0xFFFF91BB),
                                        completed: _correctFor('Schreiben'),
                                        onTap: () =>
                                            _browseSubject('Schreiben'),
                                      ),
                                      _SubjectCard(
                                        subject: 'Englisch',
                                        subtitle: "Hello! Let's learn",
                                        icon: Icons.translate_rounded,
                                        color: const Color(0xFF83D5FF),
                                        completed: _correctFor('Englisch'),
                                        onTap: () => _browseSubject('Englisch'),
                                      ),
                                      _SubjectCard(
                                        subject: 'Sachunterricht',
                                        subtitle: 'Die Welt erforschen',
                                        icon: Icons.public_rounded,
                                        color: const Color(0xFF70E3D4),
                                        completed:
                                            _correctFor('Sachunterricht'),
                                        onTap: () =>
                                            _browseSubject('Sachunterricht'),
                                      ),
                                      _SubjectCard(
                                        subject: 'Musik',
                                        subtitle: 'Hören und musizieren',
                                        icon: Icons.music_note_rounded,
                                        color: const Color(0xFFB9A6FF),
                                        completed: _correctFor('Musik'),
                                        onTap: () => _open(
                                            context,
                                            CurriculumActivitiesScreen(
                                                appState: appState,
                                                grade: grade,
                                                subject: 'Musik')),
                                      ),
                                      _SubjectCard(
                                        subject: 'Kunst und Gestaltung',
                                        subtitle: 'Kreativ gestalten',
                                        icon: Icons.palette_rounded,
                                        color: const Color(0xFFFF9E9E),
                                        completed:
                                            _correctFor('Kunst und Gestaltung'),
                                        onTap: () => _open(
                                            context,
                                            CurriculumActivitiesScreen(
                                                appState: appState,
                                                grade: grade,
                                                subject:
                                                    'Kunst und Gestaltung')),
                                      ),
                                      _SubjectCard(
                                        subject: 'Bewegung und Sport',
                                        subtitle: 'Bewegen und fair spielen',
                                        icon: Icons.sports_gymnastics_rounded,
                                        color: const Color(0xFF61E69A),
                                        completed:
                                            _correctFor('Bewegung und Sport'),
                                        onTap: () => _open(
                                            context,
                                            CurriculumActivitiesScreen(
                                                appState: appState,
                                                grade: grade,
                                                subject: 'Bewegung und Sport')),
                                      ),
                                      _SubjectCard(
                                        subject:
                                            'Verkehrs- und Mobilitätsbildung',
                                        subtitle: 'Sicher unterwegs sein',
                                        icon: Icons.directions_walk_rounded,
                                        color: const Color(0xFFFFC65C),
                                        completed: _correctFor(
                                            'Verkehrs- und Mobilitätsbildung'),
                                        onTap: () => _open(
                                            context,
                                            CurriculumActivitiesScreen(
                                                appState: appState,
                                                grade: grade,
                                                subject:
                                                    'Verkehrs- und Mobilitätsbildung')),
                                      ),
                                      _SubjectCard(
                                        subject: 'Technik und Design',
                                        subtitle: 'Erfinden und bauen',
                                        icon: Icons.handyman_rounded,
                                        color: const Color(0xFF80DCE7),
                                        completed:
                                            _correctFor('Technik und Design'),
                                        onTap: () => _open(
                                            context,
                                            CurriculumActivitiesScreen(
                                                appState: appState,
                                                grade: grade,
                                                subject: 'Technik und Design')),
                                      ),
                                    ];
                                    return Wrap(
                                      spacing: gap,
                                      runSpacing: gap,
                                      children: [
                                        for (final card in cards)
                                          SizedBox(
                                            width: width,
                                            height: 198.0 *
                                                scale
                                                    .clamp(1.0, 1.3)
                                                    .toDouble(),
                                            child: card,
                                          ),
                                      ],
                                    );
                                  },
                                ),
                                const SizedBox(height: 8),
                                OutlinedButton.icon(
                                  key: const ValueKey('home-logic-shortcut'),
                                  onPressed: () => _startPractice('Logik'),
                                  icon:
                                      const Icon(Icons.psychology_alt_rounded),
                                  label: const Text(
                                      'Logik · Rätsel und Denksport'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor:
                                        LumoVisualTokens.cyanBright,
                                    side: BorderSide(
                                        color: LumoVisualTokens.cyanBright
                                            .withOpacity(.5)),
                                    minimumSize: const Size.fromHeight(48),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    FilledButton.icon(
                      key: const ValueKey('home-stories'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                        backgroundColor: LumoVisualTokens.navigation,
                        foregroundColor: LumoVisualTokens.cyanBright,
                        side: const BorderSide(color: LumoVisualTokens.cyan),
                      ),
                      onPressed: () {
                        if (ModalRoute.of(context)?.isCurrent != true) return;
                        _open(context,
                            LumoStoryLibraryScreen(appState: appState));
                      },
                      icon: const Icon(Icons.auto_stories_rounded),
                      label: const Text('Geschichten lesen und erfinden'),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      margin: EdgeInsets.zero,
                      color: LumoVisualTokens.navigation,
                      clipBehavior: Clip.antiAlias,
                      child: _extra(
                        'Leseverständnis üben',
                        'Still oder laut lesen und Fragen zur Geschichte beantworten',
                        Icons.menu_book_rounded,
                        () {
                          if (ModalRoute.of(context)?.isCurrent != true) return;
                          _open(context,
                              LumoReadingBuddyScreen(appState: appState));
                        },
                        key: const ValueKey('home-reading-comprehension'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(height: compact ? 6 : 12),
                    const SizedBox(height: 10),
                    musicControl,
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        key: const ValueKey('home-explanation'),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          foregroundColor: LumoVisualTokens.cyanBright,
                        ),
                        onPressed: () => LumoCompanionRequests.instance
                            .requestAppExplanation(),
                        icon: const Icon(Icons.waving_hand_rounded, size: 20),
                        label: const Text("Lumo zeigt's dir"),
                      ),
                    ),
                    const SizedBox(height: 4),
                    LumoMissionJourney(
                        appState: appState,
                        onSubject: (subject) => _startPractice(subject),
                        onGames: () => onSection(LumoSection.games)),
                    const SizedBox(height: 12),
                    LumoGlassCard(
                        child: Wrap(spacing: 14, runSpacing: 8, children: [
                      Text('${state.stars} Sterne',
                          style: const TextStyle(color: LumoVisualTokens.gold)),
                      Text('Level ${state.level}',
                          style: const TextStyle(
                              color: LumoVisualTokens.cyanBright)),
                      Text(
                          '${state.xp % 400} / 400 XP bis Level ${state.level + 1}',
                          key: const ValueKey('home-xp-progress'),
                          style: const TextStyle(color: Colors.white)),
                      Text(
                          'Heute: ${appState.learningDailyDone()} von ${state.settings.dailyGoal} Aufgaben',
                          key: const ValueKey('home-daily-progress'),
                          style:
                              const TextStyle(color: LumoVisualTokens.muted)),
                      Text(
                          '${appState.learningStreakDays()} ${appState.learningStreakDays() == 1 ? 'Lerntag' : 'Lerntage'} in Folge',
                          style:
                              const TextStyle(color: LumoVisualTokens.muted)),
                    ])),
                    const SizedBox(height: 12),
                    _MotivationCard(
                        reduceMotion: reduceMotion,
                        onLearn: () => onSection(LumoSection.learn)),
                    const SizedBox(height: 20),
                    const SizedBox(height: 12),
                    LumoCoachCard(
                      appState: appState,
                      onStart: (subject, unit) =>
                          _startPractice(subject, unit: unit),
                    ),
                    const SizedBox(height: 12),
                    StudentAssignmentsCard(
                      appState: appState,
                      onStart: (subject, unit) =>
                          _startPractice(subject, unit: unit),
                    ),
                    ParentTasksEntryCard(appState: appState),
                    LumoRoomCard(appState: appState),
                    const SizedBox(height: 20),
                    const SizedBox(height: 10),
                    Card(
                      margin: EdgeInsets.zero,
                      color: LumoVisualTokens.glass,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(22),
                        side: BorderSide(
                          color: LumoVisualTokens.cyan.withOpacity(.4),
                        ),
                      ),
                      child: ExpansionTile(
                        key: const PageStorageKey('home-discover'),
                        title: Text(
                          'Mehr mit Lumo entdecken',
                          style: LumoTextStyles.heading3.copyWith(
                            color: LumoVisualTokens.white,
                          ),
                        ),
                        subtitle: Text('LIVE, Mirror, Cosmos, Quest und mehr',
                            style: LumoTextStyles.body
                                .copyWith(color: LumoVisualTokens.muted)),
                        leading: const Icon(Icons.explore_rounded,
                            color: LumoVisualTokens.cyan),
                        children: [
                          _extra('Lesen mit Lumo', 'Geschichten Satz für Satz',
                              Icons.menu_book_rounded, _startReading),
                          _extra(
                              'Wer wird Lumo-Meister?',
                              '20 Fragen · Joker · bis 5.000 Sterne',
                              Icons.emoji_events_rounded,
                              () => onSection(LumoSection.games)),
                          _extra(
                              'Lumo Kart',
                              'In der Spieleauswahl starten',
                              Icons.sports_motorsports_rounded,
                              () => onSection(LumoSection.games),
                              key: const ValueKey('home-discover-kart')),
                          _extra(
                              'ABC-Tafel',
                              'Buchstaben anhören und entdecken',
                              Icons.abc_rounded,
                              () => _open(context, const LumoAbcTafelScreen())),
                          _extra(
                              'Meine Rechentricks',
                              'Schlaue Wege beim Rechnen',
                              Icons.lightbulb_rounded,
                              () => _open(context,
                                  const LumoRechentricksPosterScreen())),
                          _extra(
                              'Meine Erfolge',
                              'Deine gesammelten Abzeichen',
                              Icons.emoji_events_rounded,
                              () => _open(context,
                                  AchievementsWallScreen(appState: appState))),
                          _extra(
                              'Lumo LIVE',
                              'Sprache und Foto-Hilfe',
                              Icons.mic_rounded,
                              () => _open(context,
                                  LumoLiveProScreen(appState: appState)),
                              key: const ValueKey('home-discover-live')),
                          _extra(
                              'Lumo Mirror',
                              'Acht Gefühle – Lumo reagiert auf dich',
                              Icons.face_rounded,
                              () => _open(
                                  context, const LumoMirrorShowcaseScreen()),
                              key: const ValueKey('home-discover-mirror')),
                          _extra(
                              'Lumo Journal',
                              'Dein eigenes Tagebuch',
                              Icons.edit_note_rounded,
                              () => _open(context,
                                  LumoJournalScreen(appState: appState))),
                          _extra(
                              'Meine Welt',
                              'Deine Inseln wachsen beim Lernen',
                              Icons.landscape_rounded,
                              () => _open(
                                  context, LumoWeltScreen(appState: appState))),
                          _extra(
                              'Lumo Cosmos',
                              'Deine wachsende Welt und Tageszeiten',
                              Icons.auto_awesome_motion_rounded,
                              () => _open(context,
                                  LumoCosmosScreen(appState: appState)),
                              key: const ValueKey('home-discover-cosmos')),
                          _extra(
                              'Foto-Lektion',
                              'Übungen zu deinem Heft',
                              Icons.photo_camera_rounded,
                              () => _open(context,
                                  LumoPhotoLessonScreen(appState: appState))),
                          _extra(
                              'Aufgabe eintippen',
                              'Deine eigene Aufgabe mit Lumo üben',
                              Icons.keyboard_alt_rounded,
                              () => _open(
                                  context,
                                  LumoTaskRecognitionScreen(
                                      appState: appState)),
                              key: const ValueKey('home-discover-recognition')),
                          _extra(
                              'Lumo Quest',
                              'Kleine Lernabenteuer',
                              Icons.auto_awesome_rounded,
                              () => _open(context,
                                  LumoQuestHubScreen(appState: appState)),
                              key: const ValueKey('home-discover-quest')),
                          _extra(
                              'Lumo Zauberwelt',
                              'Geschichten und weitere Ideen',
                              Icons.auto_fix_high_rounded,
                              () => _open(context,
                                  LumoMagicHubScreen(appState: appState)),
                              key: const ValueKey('home-discover-magic-hub')),
                          _extra(
                              'Lumo 3D Welt',
                              'Deine Spiele in einer App',
                              Icons.view_in_ar_rounded,
                              () => onSection(LumoSection.games)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      key: const ValueKey('home-learning-lab'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                        backgroundColor: const Color(0xFF144D69),
                        foregroundColor: LumoVisualTokens.white,
                        side: const BorderSide(color: LumoVisualTokens.cyan),
                      ),
                      onPressed: () =>
                          _open(context, LearningLabHub(appState: appState)),
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: const Text('Lumos Lernatelier · gemeinsam bauen'),
                    ),
                  ],
                );
                return drawBackground
                    ? LumoSceneBackground(
                        scene: LumoScene.home,
                        showPlaceholderLabel: false,
                        dimmed: true,
                        child: list,
                      )
                    : list;
              });
            },
          );
        },
      );

  Widget _extra(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap, {
    Key? key,
  }) =>
      // Aus sol/lumo-app-audit (48c0bd52, e6c1bb62): eine Schaltfläche mit
      // vollständiger Beschriftung, die bei großer Schrift nicht überläuft.
      Semantics(
        button: true,
        label: '$title. $subtitle',
        child: Material(
          key: key,
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(icon, color: LumoVisualTokens.cyan, size: 24),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: LumoVisualTokens.white),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: LumoVisualTokens.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: LumoVisualTokens.cyan,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _MotivationCard extends StatelessWidget {
  const _MotivationCard({
    required this.reduceMotion,
    required this.onLearn,
  });

  final bool reduceMotion;
  final VoidCallback onLearn;
  static const double height = 240;

  @override
  Widget build(BuildContext context) => SizedBox(
        height:
            height * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0),
        child: LumoGlassCard(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Expanded(
                      child: LumoHeroBubble(
                        text: '„Du kannst das!“',
                        handwritten: true,
                      ),
                    ),
                    LumoCharacter(
                      pose: LumoDesignFoxPose.thumbWink,
                      size: 68,
                      reduceMotion: reduceMotion,
                      shadow: false,
                      onTap: () {},
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    backgroundColor: LumoVisualTokens.cyan,
                    foregroundColor: LumoVisualTokens.night,
                    textStyle: const TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  onPressed: onLearn,
                  child: const Text(
                    'Weiter lernen',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _HomeEntrance extends StatefulWidget {
  const _HomeEntrance({
    required this.child,
    required this.reduceMotion,
    this.delay = Duration.zero,
  });

  final Widget child;
  final bool reduceMotion;
  final Duration delay;

  @override
  State<_HomeEntrance> createState() => _HomeEntranceState();
}

class _HomeEntranceState extends State<_HomeEntrance> {
  bool _visible = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _showWhenReady();
  }

  @override
  void didUpdateWidget(covariant _HomeEntrance oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion) {
      _timer?.cancel();
      _visible = true;
    } else if (oldWidget.reduceMotion && !widget.reduceMotion) {
      _visible = false;
      _showWhenReady();
    }
  }

  void _showWhenReady() {
    if (widget.reduceMotion || widget.delay == Duration.zero) {
      _visible = true;
      return;
    }
    _timer = Timer(widget.delay, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
        opacity: _visible || widget.reduceMotion ? 1 : 0,
        duration: widget.reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 350),
        child: AnimatedSlide(
          offset: _visible || widget.reduceMotion
              ? Offset.zero
              : const Offset(0, .12),
          duration: widget.reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 350),
          curve: Curves.easeOutBack,
          child: widget.child,
        ),
      );
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard(
      {required this.message, required this.label, required this.onTap});
  final String message;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => LumoGlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            message,
            style: LumoTextStyles.body.copyWith(color: LumoVisualTokens.white),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(48, 48),
              backgroundColor: LumoVisualTokens.cyan,
              foregroundColor: LumoVisualTokens.night,
            ),
            onPressed: onTap,
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(label),
          ),
        ]),
      );
}

/// Navigation and progress stay unchanged; presentation is shared across
/// all nine subjects, including the 320dp Fold cover width.
class _SubjectCard extends StatelessWidget {
  const _SubjectCard({
    required this.subject,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.completed,
    required this.onTap,
  });

  final String subject;
  final String subtitle;
  final IconData icon;
  final Color color;
  final int completed;
  final VoidCallback onTap;

  String get shortName => switch (subject) {
        'Mathematik' => 'Mathe',
        'Sachunterricht' => 'Sachkunde',
        'Kunst und Gestaltung' => 'Kunst',
        'Technik und Design' => 'Technik',
        'Bewegung und Sport' => 'Sport',
        'Verkehrs- und Mobilitätsbildung' => 'Verkehr',
        _ => subject,
      };

  String? get artwork => switch (subject) {
        'Mathematik' => 'assets/lumo_design/cards/test_rechnen.png',
        'Deutsch' => 'assets/lumo_design/icons/book_open.png',
        'Lesen' => 'assets/lumo_design/buildings/book_arch.webp',
        'Schreiben' => 'assets/lumo_design/fox/fox_book_point.png',
        'Englisch' => 'assets/lumo_design/characters/fox_wave.webp',
        'Sachunterricht' => 'assets/lumo_design/icons/season_spring.png',
        'Technik und Design' => 'assets/lumo_design/icons/wrench.webp',
        _ => null,
      };

  @override
  Widget build(BuildContext context) => LumoSubjectShowcaseCard(
        subject: subject,
        shortName: shortName,
        subtitle: subtitle,
        icon: icon,
        accent: color,
        completed: completed,
        artwork: artwork,
        onTap: onTap,
      );
}

/// Banner „Lumo Kart – Lernen auf der Überholspur!“ mit Bild und „Neu!“.
class _KartBanner extends StatelessWidget {
  const _KartBanner({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) => LumoGlassCard(
        padding: const EdgeInsets.all(8),
        radius: 22,
        child: Row(
          children: [
            Container(
              width: compact ? 36 : 48,
              height: compact ? 36 : 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(
                  colors: [Color(0xFF3C8DFF), Color(0xFF1846C8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(color: Colors.white.withOpacity(.6)),
              ),
              child: Icon(Icons.sports_score_rounded,
                  color: Colors.white, size: compact ? 22 : 30),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lumo Kart',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LumoTextStyles.heading2.copyWith(
                      color: LumoVisualTokens.white,
                      fontSize: compact ? 16 : 20,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    'Dein nächstes Rennabenteuer',
                    maxLines: compact ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: LumoTextStyles.body.copyWith(
                      color: LumoVisualTokens.white,
                      fontSize: compact ? 10 : 12,
                    ),
                  ),
                ],
              ),
            ),
            if (!compact)
              Container(
                width: 26,
                height: 26,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: LumoVisualTokens.white),
                ),
                child: const Icon(Icons.chevron_right_rounded,
                    color: LumoVisualTokens.white, size: 20),
              ),
            SizedBox(
              width: compact ? 60 : 82,
              height: compact ? 44 : 66,
              child: Stack(children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset(
                      'assets/lumo_design/cards/game_kart.png',
                      key: const ValueKey('home-kart-image'),
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.sports_motorsports_rounded,
                        color: LumoVisualTokens.cyanBright,
                        size: 38,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 4,
                  top: 4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: LumoVisualTokens.gold,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Text(
                        'Neu!',
                        style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: LumoVisualTokens.night,
                        ),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ],
        ),
      );
}
