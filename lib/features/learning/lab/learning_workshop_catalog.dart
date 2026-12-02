import '../../../core/curriculum/primary_activity_catalog.dart';
import '../../../core/school_exercise_generator.dart';
import 'learning_lab_catalog.dart';
import 'learning_workshop_model_definitions.dart';

part 'learning_workshop_guides.dart';
part 'learning_workshop_continuity_guides.dart';
part 'learning_workshop_language_guides.dart';
part 'learning_workshop_german_guides.dart';
part 'learning_workshop_writing_guides.dart';
part 'learning_workshop_science_guides.dart';

enum WorkshopKind { guided, explanation, interactive, activity, practice }

class WorkshopStep {
  const WorkshopStep(this.title, this.text, this.model);
  final String title;
  final String text;
  final List<String> model;
}

/// A response-specific explanation, never a diagnosis of the learner.
class WorkshopResponseHint {
  const WorkshopResponseHint({required this.answers, required this.message});

  final List<String> answers;
  final String message;
}

/// Authored local guidance; reading or self-checking never awards mastery.
class WorkshopGuide {
  const WorkshopGuide({
    required this.id,
    required this.grade,
    required this.subject,
    required this.unit,
    required this.title,
    required this.goal,
    required this.steps,
    required this.mistake,
    required this.challenge,
    required this.answers,
    required this.answerExplanation,
    this.caseSensitive = false,
    this.extension = false,
    this.model,
    this.alternativeSteps = const [],
    this.responseHints = const [],
  });

  final String id, subject, unit, title, goal, mistake, challenge;
  final String answerExplanation;
  final int grade;
  final List<WorkshopStep> steps;
  final List<String> answers;
  final bool caseSensitive, extension;
  final WorkshopModelDefinition? model;
  final List<WorkshopStep> alternativeSteps;
  final List<WorkshopResponseHint> responseHints;

  String _clean(String value) {
    var result = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    // An optional sentence ending should not invalidate a vocabulary or
    // content answer. Writing checks retain their exact punctuation.
    if (!caseSensitive && RegExp(r'[A-Za-zÀ-ÿ0-9]').hasMatch(result)) {
      result = result.replaceFirst(RegExp(r'[.!?]+$'), '').trim();
    }
    return caseSensitive ? result : result.toLowerCase();
  }

  bool accepts(String input) {
    final value = _clean(input);
    if (value.isEmpty) return false;
    return answers.any((answer) => _clean(answer) == value);
  }

  String? explanationForError(String input) {
    if (accepts(input)) return null;
    final value = _clean(input);
    if (value.isEmpty) {
      return 'Schreibe zuerst deine Antwort. Du kannst vorher den Hinweis '
          'ansehen.';
    }
    for (final hint in responseHints) {
      if (hint.answers.any((answer) => _clean(answer) == value)) {
        return hint.message;
      }
    }
    return mistake;
  }
}

class WorkshopEntry {
  const WorkshopEntry({
    required this.id,
    required this.title,
    required this.subject,
    required this.grade,
    required this.kind,
    required this.goal,
    this.unit,
    this.lab,
    this.guide,
    this.moduleId,
    this.activity,
  });

  final String id, title, subject, goal;
  final int grade;
  final WorkshopKind kind;
  final String? unit, moduleId;
  final LabTopic? lab;
  final WorkshopGuide? guide;
  final CurriculumActivity? activity;

  bool get extension =>
      guide?.extension == true ||
      (subject == 'Mathematik' && unit == 'Dezimalzahlen');

  String get kindLabel => switch (kind) {
        WorkshopKind.guided => 'Mit Lumo entdecken',
        WorkshopKind.explanation => 'Schritt für Schritt',
        WorkshopKind.interactive => 'Interaktiv ausprobieren',
        WorkshopKind.activity => 'Selbst machen',
        WorkshopKind.practice => 'Frei üben',
      };

  bool matches(String query) {
    final words = WorkshopCatalog.normalize(query)
        .split(' ')
        .where((word) => word.isNotEmpty);
    final searchable = WorkshopCatalog.normalize(
      '$title $subject ${unit ?? ''} $goal $kindLabel '
      '${activity?.instruction ?? ''} ${activity?.competency ?? ''}',
    );
    return words.every(searchable.contains);
  }
}

/// Availability is derived from executable catalogs, not a claim that the
/// complete official curriculum has been pedagogically approved.
class WorkshopCatalog {
  WorkshopCatalog._();

  static String normalize(String value) => value
      .toLowerCase()
      .replaceAll('ä', 'ae')
      .replaceAll('ö', 'oe')
      .replaceAll('ü', 'ue')
      .replaceAll('ß', 'ss')
      .replaceAll('ae', 'a')
      .replaceAll('oe', 'o')
      .replaceAll('ue', 'u')
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .replaceAll(RegExp(r'\bbruche\b'), 'bruch')
      .trim();

  static const guides = <WorkshopGuide>[
    ..._workshopGuides,
    ..._continuityMathGuides,
    ..._languageWorkshopGuides,
    ..._germanWorkshopGuides,
    ..._writingWorkshopGuides,
    ..._scienceWorkshopGuides,
  ];

  static List<WorkshopEntry> forGrade(int grade, {required int enrolledGrade}) {
    final selected = grade.clamp(1, 4);
    return List.unmodifiable([
      for (final topic in LabCatalog.topics)
        if (topic.minimumGrade <= selected &&
            topic.minimumGrade <= enrolledGrade)
          WorkshopEntry(
              id: 'lab-${topic.id}',
              title: topic.title,
              subject: topic.subject,
              grade: topic.minimumGrade,
              kind: WorkshopKind.guided,
              goal: topic.goal,
              unit: topic.unit,
              lab: topic),
      for (final guide in guides)
        if (guide.grade == selected)
          WorkshopEntry(
              id: guide.id,
              title: guide.title,
              subject: guide.subject,
              grade: guide.grade,
              kind: WorkshopKind.explanation,
              goal: guide.goal,
              unit: guide.unit,
              guide: guide),
      // Existing native modules save to the enrolled profile. Their original
      // writers are only reached at that exact class, never via a fake switch.
      if (selected == enrolledGrade)
        for (final module in modules)
          if (module.grade == selected) module,
      for (final activity in PrimaryActivityCatalog.forGrade(selected))
        WorkshopEntry(
            id: 'activity-${activity.id}',
            title: activity.title,
            subject: activity.subject,
            grade: activity.grade,
            kind: WorkshopKind.activity,
            goal: activity.competency,
            activity: activity),
      for (final subject in Curriculum.exerciseSubjectsForGrade(selected))
        for (final unit in Curriculum.unitsForGrade(subject, selected,
            currentGradeOnly: true))
          WorkshopEntry(
              id: 'practice-$selected-$subject-$unit',
              title: Curriculum.prettifyUnit(unit),
              subject: subject,
              grade: selected,
              kind: WorkshopKind.practice,
              goal:
                  'Eigene Aufgaben zu ${Curriculum.prettifyUnit(unit)} lösen. '
                  'Hilfen und Beispiele sind in der Übung erreichbar.',
              unit: unit),
    ]);
  }

  static List<WorkshopEntry> search(
    Iterable<WorkshopEntry> entries, {
    String query = '',
    String? subject,
    WorkshopKind? kind,
  }) =>
      List.unmodifiable(entries.where((entry) =>
          (subject == null || entry.subject == subject) &&
          (kind == null || entry.kind == kind) &&
          entry.matches(query)));

  static const modules = <WorkshopEntry>[
    WorkshopEntry(
        id: 'module-m1_zahlen10',
        moduleId: 'm1_zahlen10',
        title: 'Zahlen und Mengen bis 10',
        subject: 'Mathematik',
        grade: 1,
        kind: WorkshopKind.interactive,
        goal: 'Mengen betrachten, zählen und vergleichen.'),
    WorkshopEntry(
        id: 'module-m1_plus10',
        moduleId: 'm1_plus10',
        title: 'Plus mit Plättchen',
        subject: 'Mathematik',
        grade: 1,
        kind: WorkshopKind.interactive,
        goal: 'Mengen zusammenlegen und Plus bis 10 verstehen.'),
    WorkshopEntry(
        id: 'module-m1_minus10',
        moduleId: 'm1_minus10',
        title: 'Minus zum Anfassen',
        subject: 'Mathematik',
        grade: 1,
        kind: WorkshopKind.interactive,
        goal: 'Wegnehmen und den Rest bestimmen.'),
    WorkshopEntry(
        id: 'module-m1_formen',
        moduleId: 'm1_formen',
        title: 'Formen entdecken',
        subject: 'Mathematik',
        grade: 1,
        kind: WorkshopKind.interactive,
        goal: 'Kreis, Dreieck und Vierecke unterscheiden.'),
    WorkshopEntry(
        id: 'module-d1_woerter',
        moduleId: 'd1_woerter',
        title: 'Wörter hören und schreiben',
        subject: 'Deutsch',
        grade: 1,
        kind: WorkshopKind.interactive,
        goal: 'Bekannte Wörter in der vorhandenen Diktatwerkstatt üben.'),
    WorkshopEntry(
        id: 'module-s1_tiere',
        moduleId: 's1_tiere',
        title: 'Tierforscher',
        subject: 'Sachunterricht',
        grade: 1,
        kind: WorkshopKind.interactive,
        goal: 'Tiere anhand ihrer Merkmale erkennen.'),
    WorkshopEntry(
        id: 'module-s1_farben',
        moduleId: 's1_farben',
        title: 'Farben entdecken',
        subject: 'Sachunterricht',
        grade: 1,
        kind: WorkshopKind.interactive,
        goal: 'Farben erkennen und benennen.'),
    WorkshopEntry(
        id: 'module-m2_zahlen100',
        moduleId: 'm2_zahlen100',
        title: 'Zahlenraum bis 100',
        subject: 'Mathematik',
        grade: 2,
        kind: WorkshopKind.interactive,
        goal: 'Zahlen ordnen und ihre Beziehungen erforschen.'),
    WorkshopEntry(
        id: 'module-m2_einmaleins',
        moduleId: 'm2_einmaleins',
        title: 'Einmaleins aufbauen',
        subject: 'Mathematik',
        grade: 2,
        kind: WorkshopKind.interactive,
        goal: 'Mit den ersten Einmaleinsreihen vertraut werden.'),
    WorkshopEntry(
        id: 'module-m2_uhr',
        moduleId: 'm2_uhr',
        title: 'Die Uhrenwerkstatt',
        subject: 'Mathematik',
        grade: 2,
        kind: WorkshopKind.interactive,
        goal: 'Stunden, halbe Stunden und Viertelstunden ablesen.'),
    WorkshopEntry(
        id: 'module-m2_geld',
        moduleId: 'm2_geld',
        title: 'Lumos Wechselstube',
        subject: 'Mathematik',
        grade: 2,
        kind: WorkshopKind.interactive,
        goal: 'Geldbeträge mit Münzen und Scheinen darstellen.'),
    WorkshopEntry(
        id: 'module-d2_artikel',
        moduleId: 'd2_artikel',
        title: 'Begleiter der Namenwörter',
        subject: 'Deutsch',
        grade: 2,
        kind: WorkshopKind.interactive,
        goal: 'Der, die und das zu Namenwörtern zuordnen.'),
    WorkshopEntry(
        id: 'module-d2_mehrzahl',
        moduleId: 'd2_mehrzahl',
        title: 'Einzahl und Mehrzahl',
        subject: 'Deutsch',
        grade: 2,
        kind: WorkshopKind.interactive,
        goal: 'Wörter beim Übergang von einem zu mehreren Dingen verändern.'),
    WorkshopEntry(
        id: 'module-s2_jahreszeiten',
        moduleId: 's2_jahreszeiten',
        title: 'Reise durch das Jahr',
        subject: 'Sachunterricht',
        grade: 2,
        kind: WorkshopKind.interactive,
        goal: 'Jahreszeiten und Veränderungen in der Natur erkennen.'),
    WorkshopEntry(
        id: 'module-s2_wetter',
        moduleId: 's2_wetter',
        title: 'Lumos Wetterstation',
        subject: 'Sachunterricht',
        grade: 2,
        kind: WorkshopKind.interactive,
        goal: 'Wettererscheinungen beobachten und benennen.'),
    WorkshopEntry(
        id: 'module-s2_verkehr',
        moduleId: 's2_verkehr',
        title: 'Verkehr verstehen',
        subject: 'Sachunterricht',
        grade: 2,
        kind: WorkshopKind.interactive,
        goal: 'Verkehrssituationen und verständliche Grundregeln üben.'),
    WorkshopEntry(
        id: 'module-m3_einmaleins_voll',
        moduleId: 'm3_einmaleins_voll',
        title: 'Einmaleins vernetzen',
        subject: 'Mathematik',
        grade: 3,
        kind: WorkshopKind.interactive,
        goal: 'Alle Einmaleinsreihen wiederholen und Zusammenhänge nutzen.'),
    WorkshopEntry(
        id: 'module-d3_wortarten',
        moduleId: 'd3_wortarten',
        title: 'Wortarten erforschen',
        subject: 'Deutsch',
        grade: 3,
        kind: WorkshopKind.interactive,
        goal: 'Namenwörter, Tunwörter und Wiewörter im Satz unterscheiden.'),
    WorkshopEntry(
        id: 'module-d3_zeitformen',
        moduleId: 'd3_zeitformen',
        title: 'Zeitreise mit Verben',
        subject: 'Deutsch',
        grade: 3,
        kind: WorkshopKind.interactive,
        goal: 'Erkennen, wann eine Handlung stattfindet.'),
    WorkshopEntry(
        id: 'module-m4_bruch',
        moduleId: 'm4_bruch',
        title: 'Bruchteile entdecken',
        subject: 'Mathematik',
        grade: 4,
        kind: WorkshopKind.interactive,
        goal: 'Gleich große Teile mit dem Ganzen verbinden.'),
  ];
}
