import '../../../core/school_exercise_generator.dart' show Curriculum;
import 'school_test_result.dart';

/// Ein Übungsvorschlag für das Kind: ein Satz und der Weg zum Üben.
class SchoolPracticeHint {
  const SchoolPracticeHint({
    required this.areaTitle,
    required this.sentence,
    required this.subject,
    required this.unit,
  });

  final String areaTitle;
  final String sentence;

  /// Lernbereich und Thema im Übungsbereich (null: nichts Bestimmtes).
  final String? subject;
  final String? unit;

  /// Thema mit echten Umlauten für die Anzeige.
  String? get unitLabel => unit == null ? null : Curriculum.prettifyUnit(unit!);
}

/// Schriftliche Rückmeldung für das Kind.
///
/// Sie nennt nie eine Note und kein „schlecht“: Sie sagt in kurzen Sätzen,
/// was schon gelingt, was noch geübt wird und wie es weitergeht. Alles
/// stammt aus den echten Antworten des Tests.
class SchoolChildFeedback {
  const SchoolChildFeedback._({
    required this.headline,
    required this.summary,
    required this.strengths,
    required this.practice,
    required this.nextStep,
  });

  factory SchoolChildFeedback.from(SchoolTestResult result) {
    final areas = result.areas;
    final strong = [
      for (final area in areas)
        if (area.strong) area,
    ]..sort((a, b) => _ratio(b).compareTo(_ratio(a)));
    final open = [
      for (final area in areas)
        if (!area.strong) area,
    ]..sort((a, b) => _ratio(a).compareTo(_ratio(b)));

    final strengths = <String>[
      for (final area in strong.take(maxLines))
        area.correct == area.total
            ? '${area.title}: Alles richtig!'
            : '${area.title}: Das kannst du schon sicher.',
    ];
    if (strengths.isEmpty) {
      strengths.add(result.points > 0
          ? 'Du hast alle Aufgaben bis zum Ende bearbeitet. '
              '${_tasks(result.points)} davon ${result.points == 1 ? 'war' : 'waren'} richtig.'
          : 'Du hast alle Aufgaben bis zum Ende bearbeitet. Das ist stark.');
    }

    final practice = <SchoolPracticeHint>[
      for (final area in open.take(maxLines))
        SchoolPracticeHint(
          areaTitle: area.title,
          sentence: area.weak
              ? '${area.title}: Das üben wir noch gemeinsam.'
              : '${area.title}: Das klappt schon oft. Schau noch einmal genau hin.',
          subject: area.practiceSubject,
          unit: area.practiceUnit,
        ),
    ];

    final first = practice.where((hint) => hint.unit != null).firstOrNull;
    final String nextStep;
    if (practice.isEmpty) {
      nextStep = 'Du bist bereit für den nächsten Test.';
    } else if (first != null) {
      nextStep = 'Übe als Nächstes „${first.unitLabel}“. '
          'Danach probierst du den Test noch einmal.';
    } else {
      nextStep = 'Übe noch ein wenig. Danach probierst du den Test noch einmal.';
    }

    return SchoolChildFeedback._(
      headline: switch (result.percent) {
        >= 90 => 'Großartig gearbeitet!',
        // Bewusst ohne die Notenwörter „Sehr gut“, „Gut“, „Genügend“.
        >= 65 => 'Stark gearbeitet!',
        >= 50 => 'Du bist auf dem richtigen Weg.',
        _ => 'Danke fürs Durchhalten!',
      },
      summary: 'Du hast ${result.points} von ${_tasks(result.maxPoints)} '
          'richtig gelöst.',
      strengths: List.unmodifiable(strengths),
      practice: List.unmodifiable(practice),
      nextStep: nextStep,
    );
  }

  /// Höchstens so viele Sätze je Abschnitt – ein Kind liest wenig.
  static const maxLines = 3;

  final String headline;
  final String summary;

  /// „Das konntest du gut“.
  final List<String> strengths;

  /// „Das üben wir noch“ (leer, wenn alles sicher war).
  final List<SchoolPracticeHint> practice;

  /// „So geht es weiter“.
  final String nextStep;

  /// Der ganze Text zum Vorlesen.
  String get spoken => [
        headline,
        summary,
        'Das konntest du gut.',
        ...strengths,
        if (practice.isNotEmpty) 'Das üben wir noch.',
        for (final hint in practice) hint.sentence,
        'So geht es weiter.',
        nextStep,
      ].join(' ');

  static double _ratio(SchoolAreaResult area) =>
      area.total <= 0 ? 0 : area.correct / area.total;

  static String _tasks(int count) => count == 1 ? '1 Aufgabe' : '$count Aufgaben';
}
