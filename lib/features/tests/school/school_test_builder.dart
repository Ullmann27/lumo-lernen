import 'dart:math';

import '../../../core/school_exercise_generator.dart';
import 'school_test_catalog.dart';

/// Eine Aufgabe eines Schultests mit ihrem Themenbereich.
class SchoolTestItem {
  const SchoolTestItem({required this.area, required this.task});

  final SchoolTestArea area;
  final LumoTask task;

  /// Lesetext oberhalb der Frage (leer, wenn die Aufgabe nur eine Frage ist).
  String get passage {
    final lines = _lines;
    return lines.length < 2 ? '' : lines.sublist(0, lines.length - 1).join('\n');
  }

  /// Die eigentliche Frage.
  String get question => _lines.isEmpty ? task.prompt.trim() : _lines.last;

  List<String> get _lines => [
        for (final line in task.prompt.split('\n'))
          if (line.trim().isNotEmpty) line.trim(),
      ];
}

/// Ein fertig zusammengestellter Test: feste Aufgaben in fester Reihenfolge.
class SchoolTestPaper {
  const SchoolTestPaper({
    required this.definition,
    required this.seed,
    required this.items,
  });

  final SchoolTestDefinition definition;
  final int seed;
  final List<SchoolTestItem> items;
}

/// Stellt einen Schultest aus dem vorhandenen Aufgabenbestand der Klasse
/// zusammen. Es entstehen keine neuen Aufgaben: Jede kommt geprüft aus
/// `ExerciseFactory.nextExact` für genau Klasse, Lernbereich und Thema.
class SchoolTestBuilder {
  const SchoolTestBuilder();

  /// Darstellungen, die ohne eigenes Bild oder eigene Eingabe nicht lösbar
  /// sind (Uhr ablesen, Form nachzeichnen, Balken ergänzen). Der Test zeigt
  /// bewusst keine Hilfsbilder; solche Aufgaben bleiben im Übungsbereich.
  static const Set<String> _needsOwnSurface = <String>{
    'clock',
    'shape_trace',
    'data_chart_transfer',
    'writing',
  };

  /// Kann die Aufgabe allein mit Text und Antwortkarten gestellt werden?
  static bool usable(LumoTask task) {
    if (task.handwriting || task.dataChart != null) return false;
    if (_needsOwnSurface.contains(task.visual)) return false;
    if (task.prompt.trim().isEmpty) return false;
    final choices = task.choices.toSet();
    return choices.length >= 2 &&
        choices.length <= 4 &&
        choices.length == task.choices.length &&
        choices.contains(task.answer);
  }

  /// Themen eines Bereichs, die es für die Klasse im Bestand wirklich gibt.
  static List<String> availableUnits(SchoolTestArea area, int grade) {
    final offered = Curriculum.unitsForGrade(area.subject, grade).toSet();
    return [
      for (final unit in area.units)
        if (offered.contains(unit)) unit,
    ];
  }

  SchoolTestPaper build(SchoolTestDefinition test, {int? seed}) {
    final usedSeed = seed ?? DateTime.now().microsecondsSinceEpoch & 0x7fffffff;
    final random = Random(usedSeed);
    final factory = ExerciseFactory(seed: usedSeed);
    final seen = <String>{};
    final items = <SchoolTestItem>[];
    for (final area in test.areas) {
      final units = availableUnits(area, test.grade)..shuffle(random);
      if (units.isEmpty) {
        throw StateError('Kein Thema für ${test.key}/${area.id}');
      }
      for (var slot = 0; slot < area.count; slot++) {
        final task = _draw(factory, test.grade, area, units, slot, seen);
        seen.add(_signature(task));
        items.add(SchoolTestItem(area: area, task: task));
      }
    }
    return SchoolTestPaper(
      definition: test,
      seed: usedSeed,
      items: List.unmodifiable(items),
    );
  }

  LumoTask _draw(ExerciseFactory factory, int grade, SchoolTestArea area,
      List<String> units, int slot, Set<String> seen) {
    LumoTask? repeated;
    // Erst das Thema, das an der Reihe ist; danach die übrigen Themen des
    // Bereichs, damit die feste Aufgabenzahl immer erreicht wird.
    for (var turn = 0; turn < units.length; turn++) {
      final unit = units[(slot + turn) % units.length];
      for (var attempt = 0; attempt < 14; attempt++) {
        final LumoTask task;
        try {
          task = factory.nextExact(
              grade: grade, subject: area.subject, unit: unit);
        } on StateError {
          break;
        }
        if (!usable(task)) continue;
        if (!seen.contains(_signature(task))) return task;
        repeated ??= task;
      }
    }
    // Ein endlicher Bestand kann erschöpft sein. Dann lieber eine echte
    // Aufgabe wiederholen als die Aufgabenzahl des Tests zu verändern.
    if (repeated != null) return repeated;
    throw StateError('Keine prüfbare Aufgabe für ${area.subject}/${area.id}');
  }

  /// Manche Themen fragen immer gleich („Welches Wort ist richtig
  /// geschrieben?“) und unterscheiden sich nur in den Antwortkarten.
  static String _signature(LumoTask task) => '${task.prompt}|${task.answer}';
}
