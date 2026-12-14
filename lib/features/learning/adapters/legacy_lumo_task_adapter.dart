import '../../../core/primary_school_word_data.dart';
import '../../../core/checked_task_patterns.dart';
import '../../../core/data_chart_exercise.dart' show DataChartExercise;
import '../../../core/math_task_templates.dart';
import '../../../core/safe_fallback_pool.dart';
import '../../../core/school_exercise_generator.dart';
import '../../../core/task_quality_guard.dart';
import '../../../core/task_hint_service.dart';
import '../../../core/writing_target_parser.dart';
import '../../../domain/learning/lumo_learning_domain.dart';
import '../../../domain/learning/seed_memory_service.dart';

/// Temporary bridge from the current legacy ExerciseFactory/LumoTask flow to
/// the new adaptive TaskInstance renderer.
///
/// This keeps the current app stable while allowing LearningContent to migrate
/// gradually to AdaptiveTaskRenderer without a big-bang rewrite.
class LegacyLumoTaskAdapter {
  const LegacyLumoTaskAdapter();

  static const _qualityGuard = TaskQualityGuard();
  static const _fallbackPool = SafeFallbackPool();
  static const _taskHints = TaskHintService();
  static int _fallbackCounter = 0;

  TaskInstance toTaskInstance({
    required LumoTask task,
    required String childId,
    required int difficulty,
    DateTime? now,
  }) {
    final fixedTask = qualityCheckedTask(task);
    final generatedAt = now ?? DateTime.now();
    final subject = _subject(fixedTask.subject);
    // 2026-06-05 Iter 20: Form-Nachzeichnen hat eigene TaskType, vor writing
    // wird auf shape_trace visual geprueft - Renderer entscheidet dann.
    final isShapeTrace = fixedTask.visual == 'shape_trace';
    final taskType = isShapeTrace
        ? TaskType.shapeTrace
        : (fixedTask.handwriting ? TaskType.writingCanvas : _taskType(fixedTask.visual));
    final visualData = _visualData(fixedTask);
    final decimalOperation = visualData['operation'] == 'decimal_addition' ||
        visualData['operation'] == 'decimal_subtraction';
    // Decimal place values are not a count of whole objects. The exact
    // scaled values remain available to the interactive place-value view.
    final visualType = decimalOperation
        ? VisualType.none
        : fixedTask.subject == 'Mathematik' && fixedTask.unit == 'Rechengeschichten'
            ? VisualType.storyStage
            : _visual(fixedTask.visual, handwriting: fixedTask.handwriting);
    // A semantically equivalent card (e.g. 0,50 for 0.5) must score exactly
    // like the same card rendered below. Preserve its unit and punctuation.
    final correctLabel = fixedTask.choices.isEmpty
        ? fixedTask.answer
        : fixedTask.choices.firstWhere(
            (choice) => _qualityGuard.matchesAnswer(fixedTask, choice));
    final correctAnswer = _payload(correctLabel);
    // Cards belong to the generator's multiple-choice contract. The data
    // workbench lets children enter any number on its counting scale.
    final inputs = fixedTask.dataChart == null
        ? fixedTask.choices
        : <String>[for (var n = 0; n <= DataChartExercise.maxCount; n++) '$n'];

    final rawSeed = '${fixedTask.id}|$childId|${fixedTask.prompt}|${fixedTask.answer}';
    final seedHash = SeedMemoryService.stableSeedHash(rawSeed);

    return TaskInstance(
      taskInstanceId: 'legacy_${SeedMemoryService.stableSeedHash('$rawSeed|${generatedAt.microsecondsSinceEpoch}')}',
      templateId: 'legacy.${fixedTask.subject}.${fixedTask.unit}',
      childId: childId,
      seedHash: seedHash,
      subject: subject,
      skillId: SkillId('legacy.${fixedTask.subject}.${fixedTask.unit}'.toLowerCase().replaceAll(' ', '_')),
      taskType: taskType,
      difficulty: difficulty,
      parameters: <String, Object?>{
        'legacyId': fixedTask.id,
        'grade': fixedTask.grade,
        'unit': fixedTask.unit,
        'visual': fixedTask.visual,
        if (fixedTask.handwriting) 'symbol': WritingTargetParser.parse(fixedTask.prompt),
        // 2026-06-05 Iter 20: Form-Nachzeichnen liest 'shape' aus Parametern.
        if (isShapeTrace) 'shape': _shapeFromAnswer(fixedTask.answer),
      },
      prompt: fixedTask.prompt,
      options: inputs
          .map((choice) => AnswerOption(
                id: choice,
                label: choice,
                payload: _payload(choice),
              ))
          .toList(growable: false),
      correctAnswer: correctAnswer,
      visualPayload: VisualPayload(
        type: visualType,
        data: visualData,
      ),
      helpPayload: HelpPayload(
        level: _helpLevel(fixedTask),
        shortHint: _taskHints.explain(fixedTask),
        guidedSteps: _guidedSteps(fixedTask),
      ),
      generatedAt: generatedAt,
    );
  }

  /// Rendering and scoring must use the same checked task. Already-valid
  /// templates keep their wording, correct answer and every supplied option.
  LumoTask qualityCheckedTask(LumoTask task) {
    if (_qualityGuard.validate(task)) return task;
    final sanitized = _sanitizeTask(task);
    if (_qualityGuard.validate(sanitized)) return sanitized;
    final fallback = _safeFallbackTask(sanitized);
    if (_qualityGuard.validate(fallback)) return fallback;
    // An unchecked fallback is still an unchecked task. Keep invalid content
    // out of the renderer even when recovery cannot produce a valid task.
    throw StateError('No validated replacement for ${task.subject}/${task.unit}');
  }

  LumoTask _safeFallbackTask(LumoTask task) {
    if (task.handwriting || task.visual == 'shape_trace' ||
        task.grade < 1 || task.grade > 4) {
      return task;
    }
    // Prefer a new checked variant of the exact selected lesson. A broken
    // pattern must not become spelling, or division become an addition task.
    LumoTask? replacement;
    if (Curriculum.exerciseSubjectsForGrade(task.grade).contains(task.subject) &&
        Curriculum.unitsForGrade(task.subject, task.grade).contains(task.unit)) {
      try {
        replacement = ExerciseFactory(seed: ++_fallbackCounter).nextExact(
          grade: task.grade, subject: task.subject, unit: task.unit);
      } on StateError {
        // The small local fallback below still has to pass the same gate.
      }
    }
    replacement ??= _fallbackPool.pick(
      subject: task.subject,
      grade: task.grade,
      counter: _fallbackCounter++,
      unit: task.unit,
      difficulty: task.difficulty.clamp(1, task.grade),
      missionTag: task.missionTag,
    );
    return LumoTask(
      id: task.id,
      grade: task.grade,
      subject: task.subject,
      unit: replacement.unit,
      prompt: replacement.prompt,
      choices: replacement.choices,
      answer: replacement.answer,
      explanation: replacement.explanation,
      visual: replacement.visual,
      difficulty: task.difficulty.clamp(1, task.grade),
      missionTag: task.missionTag,
      chartEntries: replacement.chartEntries,
      dataChart: replacement.dataChart,
    );
  }

  /// Sicherheitsnetz fuer alte Generator-Aufgaben:
  /// - falsche Endlaut-Aufgaben werden korrigiert,
  /// - Antwortkarten werden eindeutig gemacht,
  /// - Rechtschreibkarten bekommen keine nur-gross/klein-duplizierten Woerter,
  /// - Bild-Wort-Aufgaben behalten genau eine richtige Antwort,
  /// - generische Dauer-Distraktoren wie Auto/Sonne/Haus werden reduziert,
  /// - Antwortkarten werden rotiert, damit die richtige Antwort nicht immer
  ///   an derselben Stelle steht.
  LumoTask _sanitizeTask(LumoTask task) {
    var answer = task.answer;
    var choices = List<String>.from(task.choices);
    var explanation = task.explanation;

    final endingMatch = RegExp(r'endet\s+mit\s+([A-Za-zÄÖÜäöüß])\?', caseSensitive: false).firstMatch(task.prompt);
    if (endingMatch != null) {
      final ending = (endingMatch.group(1) ?? '').toLowerCase();
      final normalizedAnswer = _normalizeWord(answer);
      final hasValidAnswer = normalizedAnswer.endsWith(ending);
      final validChoices = choices.where((choice) => _normalizeWord(choice).endsWith(ending)).toList(growable: false);
      if (!hasValidAnswer || validChoices.length != 1) {
        answer = _wordEndingWith(ending);
        choices = <String>[answer, ..._wordsNotEndingWith(ending, count: 3)];
        explanation = 'Sprich jedes Wort langsam. Nur $answer endet mit $ending.';
      }
    }

    if (task.subject == 'Rechtschreibung' && task.unit == 'Haeufige Woerter') {
      choices = _spellingChoicesFor(answer);
    }

    if (task.unit == 'Wortende') {
      choices = _singleCorrectEndingChoices(answer, task.prompt, choices);
    }

    if (task.unit == 'Wort-Bild schreiben') {
      choices = _distinctChoices(answer, fallbackPool: const <String>['Blume', 'Rose', 'Apfel', 'Biene', 'Kerze', 'Igel']);
    } else {
      // KRITISCH: Wenn das Template bereits sinnvolle Choices liefert
      // (z.B. Geometrie ['Dreieck','Kreis','Quadrat','Rechteck','Oval']),
      // dann diese BEHALTEN und nur Lucken mit Kategorie-passenden
      // Distraktoren fuellen. Vorher wurden Form-Antworten durch
      // 'Blume'/'Kerze' ersetzt - kompletter Quatsch fuer Geometrie.
      final templateChoices = choices.where((c) => _normalizeChoice(c).isNotEmpty).toList();
      // Sicherstellen dass die richtige Antwort in den Choices ist.
      if (!templateChoices.any((c) => _normalizeChoice(c) == _normalizeChoice(answer))) {
        templateChoices.insert(0, answer);
      }
      if (templateChoices.length >= 3) {
        // Template hat genug gute Choices - alle behalten, deduplizieren.
        choices = _distinctChoices(answer, fallbackPool: templateChoices);
      } else {
        // Template hat zu wenig Choices - mit Kategorie-Pool auffuellen.
        final pool = <String>[
          ...templateChoices,
          ..._fallbackChoicesFor(answer),
        ];
        choices = _distinctChoices(answer, fallbackPool: pool);
      }
    }

    choices = _rotateChoices(choices, '${task.id}|${task.prompt}|$answer');

    final repaired = LumoTask(
      id: task.id,
      grade: task.grade,
      subject: task.subject,
      unit: task.unit,
      prompt: task.prompt,
      choices: choices,
      answer: answer,
      explanation: explanation,
      handwriting: task.handwriting,
      visual: task.visual,
      difficulty: task.difficulty,
      missionTag: task.missionTag,
      chartEntries: task.chartEntries,
      dataChart: task.dataChart,
    );
    return _variedTask(repaired);
  }

  LumoTask _variedTask(LumoTask task) {
    if (task.handwriting) return task;
    final prompt = task.prompt.toLowerCase();

    if (prompt.contains('welcher satz ist richtig')) {
      return _sentenceVariant(task);
    }
    if (prompt.contains('der fuchs liest ein buch')) {
      return _readingActionVariant(task);
    }
    if (prompt.contains('welches wort ist ein namenswort') || prompt.contains('welches wort ist ein hauptwort')) {
      return _nounVariant(task);
    }
    if (prompt.contains('welches wort ist ein tunwort')) {
      return _verbVariant(task);
    }
    if (prompt.contains('beschreibt, wie') || prompt.contains('welches wort ist ein wiewort')) {
      return _adjectiveVariant(task);
    }
    if (prompt.contains('reimt sich auf') && _containsOverusedText('${task.prompt} ${task.answer} ${task.choices.join(' ')}')) {
      return _rhymeVariant(task);
    }
    if ((task.unit == 'Anfangslaute' || task.unit == 'Endlaute') && _containsOverusedText(task.prompt)) {
      return _soundVariant(task);
    }

    return _replaceOverusedDistractors(task);
  }

  LumoTask _sentenceVariant(LumoTask task) {
    const variants = <List<String>>[
      <String>['Die Katze schläft.', 'schläft die Katze', 'Katze die schläft'],
      <String>['Der Igel trinkt.', 'trinkt der Igel', 'Igel der trinkt'],
      <String>['Die Biene fliegt.', 'fliegt die Biene', 'Biene die fliegt'],
      <String>['Das Kind malt.', 'malt das Kind', 'Kind das malt'],
      <String>['Oma liest leise.', 'liest leise Oma', 'leise Oma liest'],
      <String>['Der Vogel singt.', 'singt der Vogel', 'Vogel der singt'],
      <String>['Lumo zählt Sterne.', 'zählt Lumo Sterne', 'Sterne Lumo zählt'],
    ];
    final v = variants[_varietyIndex(task, variants.length)];
    return _copyTask(
      task,
      prompt: 'Welcher Satz ist richtig?',
      answer: v[0],
      choices: _rotateChoices(<String>[v[0], v[1], v[2]], '${task.id}|satz'),
      explanation: 'Ein Satz beginnt groß und endet mit einem Punkt.',
    );
  }

  LumoTask _readingActionVariant(LumoTask task) {
    const variants = <List<String>>[
      <String>['Die Katze schläft auf der Decke. Was macht die Katze?', 'schlafen', 'Katze', 'Decke'],
      <String>['Oma backt einen Kuchen. Was macht Oma?', 'backen', 'Oma', 'Kuchen'],
      <String>['Der Igel trinkt Wasser. Was macht der Igel?', 'trinken', 'Igel', 'Wasser'],
      <String>['Das Kind malt ein Bild. Was macht das Kind?', 'malen', 'Kind', 'Bild'],
      <String>['Der Vogel singt im Baum. Was macht der Vogel?', 'singen', 'Vogel', 'Baum'],
    ];
    final v = variants[_varietyIndex(task, variants.length)];
    return _copyTask(
      task,
      prompt: v[0],
      answer: v[1],
      choices: _rotateChoices(<String>[v[1], v[2], v[3]], '${task.id}|leseaktion'),
      explanation: 'Suche im Satz das Tunwort.',
    );
  }

  LumoTask _nounVariant(LumoTask task) {
    const nouns = <String>['Baum', 'Blume', 'Katze', 'Maus', 'Apfel', 'Rose', 'Buch', 'Lampe', 'Biene', 'Kerze', 'Wolke', 'Tasche'];
    const distractors = <String>['lesen', 'rot', 'malen', 'klein', 'tanzen', 'schnell', 'springen', 'warm', 'laufen', 'leise'];
    final answer = nouns[_varietyIndex(task, nouns.length)];
    final offset = _varietyIndex(task, distractors.length);
    final wrong = <String>[
      distractors[offset],
      distractors[(offset + 3) % distractors.length],
    ];
    return _copyTask(
      task,
      answer: answer,
      choices: _rotateChoices(<String>[answer, ...wrong], '${task.id}|nomen'),
      explanation: 'Namenswörter sind Dinge, Personen oder Tiere und werden groß geschrieben.',
    );
  }

  LumoTask _verbVariant(LumoTask task) {
    const verbs = <String>['laufen', 'malen', 'lesen', 'springen', 'singen', 'lachen', 'spielen', 'tanzen', 'schreiben', 'rechnen'];
    const distractors = <String>['Blume', 'Kerze', 'leise', 'Biene', 'Wolke', 'klein', 'Apfel', 'Rose'];
    final answer = verbs[_varietyIndex(task, verbs.length)];
    final offset = _varietyIndex(task, distractors.length);
    return _copyTask(
      task,
      answer: answer,
      choices: _rotateChoices(<String>[answer, distractors[offset], distractors[(offset + 2) % distractors.length]], '${task.id}|verb'),
      explanation: 'Ein Tunwort sagt, was jemand macht.',
    );
  }

  LumoTask _adjectiveVariant(LumoTask task) {
    const adjectives = <String>['groß', 'klein', 'warm', 'schnell', 'weich', 'kalt', 'hell', 'dunkel', 'schön', 'leise', 'rund', 'langsam'];
    const distractors = <String>['Blume', 'Kerze', 'lesen', 'Biene', 'Apfel', 'malen', 'Rose', 'tanzen'];
    final answer = adjectives[_varietyIndex(task, adjectives.length)];
    final offset = _varietyIndex(task, distractors.length);
    return _copyTask(
      task,
      answer: answer,
      choices: _rotateChoices(<String>[answer, distractors[offset], distractors[(offset + 2) % distractors.length]], '${task.id}|adjektiv'),
      explanation: 'Ein Wiewort beschreibt eine Eigenschaft.',
    );
  }

  LumoTask _rhymeVariant(LumoTask task) {
    const pairs = <List<String>>[
      <String>['Hase', 'Nase', 'Blume', 'Kerze'],
      <String>['Ball', 'Fall', 'Biene', 'Rose'],
      <String>['Kanne', 'Tanne', 'Apfel', 'Wolke'],
      <String>['Stein', 'Bein', 'Blume', 'Tasche'],
      <String>['Hut', 'Mut', 'Kerze', 'Biene'],
    ];
    final v = pairs[_varietyIndex(task, pairs.length)];
    return _copyTask(
      task,
      prompt: 'Was reimt sich auf ${v[0]}?',
      answer: v[1],
      choices: _rotateChoices(<String>[v[1], v[2], v[3]], '${task.id}|reim'),
      explanation: 'Reimwörter klingen am Ende gleich.',
    );
  }

  LumoTask _soundVariant(LumoTask task) {
    final isEnd = task.unit == 'Endlaute';
    final words = PrimarySchoolWordData.nounsForGrade(task.grade).where((word) =>
        (isEnd ? PrimarySchoolWordData.finalSoundFor(word) : PrimarySchoolWordData.initialSoundFor(word)) != null).toList(growable: false);
    if (words.isEmpty) return task;
    final word = words[_varietyIndex(task, words.length)];
    final answer = (isEnd ? PrimarySchoolWordData.finalSoundFor(word) : PrimarySchoolWordData.initialSoundFor(word))!;
    return _copyTask(
      task,
      prompt: isEnd ? 'Mit welchem Laut endet $word?' : 'Mit welchem Laut beginnt $word?',
      answer: answer,
      choices: _rotateChoices(_soundChoices(answer), '${task.id}|laut'),
      explanation: isEnd ? 'Sprich $word langsam. Der letzte Laut ist $answer.' : 'Sprich $word langsam. Der erste Laut ist $answer.',
    );
  }

  LumoTask _replaceOverusedDistractors(LumoTask task) {
    if (!_containsOverusedText(task.choices.join(' '))) return task;
    final targetCount = task.choices.length.clamp(3, 5).toInt();
    final result = <String>[task.answer];
    for (final choice in task.choices) {
      if (_normalizeChoice(choice) == _normalizeChoice(task.answer)) continue;
      if (_isOverused(choice)) continue;
      if (result.length >= targetCount) break;
      if (!result.any((item) => _normalizeChoice(item) == _normalizeChoice(choice))) result.add(choice);
    }
    for (final choice in _fallbackChoicesFor(task.answer)) {
      if (result.length >= targetCount) break;
      if (_isOverused(choice)) continue;
      if (!result.any((item) => _normalizeChoice(item) == _normalizeChoice(choice))) result.add(choice);
    }
    return _copyTask(task, choices: _rotateChoices(result, '${task.id}|generic-clean'));
  }

  LumoTask _copyTask(
    LumoTask task, {
    String? prompt,
    String? answer,
    List<String>? choices,
    String? explanation,
    String? visual,
  }) {
    return LumoTask(
      id: task.id,
      grade: task.grade,
      subject: task.subject,
      unit: task.unit,
      prompt: prompt ?? task.prompt,
      choices: choices ?? task.choices,
      answer: answer ?? task.answer,
      explanation: explanation ?? task.explanation,
      handwriting: task.handwriting,
      visual: visual ?? task.visual,
      difficulty: task.difficulty,
      missionTag: task.missionTag,
      chartEntries:
          prompt == null && visual == null ? task.chartEntries : const [],
      dataChart: prompt == null && visual == null ? task.dataChart : null,
    );
  }

  List<String> _singleCorrectEndingChoices(String answer, String prompt, List<String> choices) {
    final match = RegExp(r'endet\s+mit\s+([A-Za-zÄÖÜäöüß])\?', caseSensitive: false).firstMatch(prompt);
    if (match == null) return choices;
    final ending = (match.group(1) ?? '').toLowerCase();
    final correct = _normalizeWord(answer).endsWith(ending) ? answer : _wordEndingWith(ending);
    return <String>[correct, ..._wordsNotEndingWith(ending, count: 4)];
  }

  List<String> _distinctChoices(String answer, {required List<String> fallbackPool, int targetCount = 3}) {
    final result = <String>[];
    void add(String value) {
      final normalized = _normalizeChoice(value);
      if (normalized.isEmpty) return;
      if (result.any((item) => _normalizeChoice(item) == normalized)) return;
      result.add(value);
    }

    add(answer);
    for (final choice in fallbackPool) {
      if (result.length >= targetCount) break;
      add(choice);
    }
    while (result.length < targetCount) {
      add('$answer ${result.length + 1}');
    }
    return result;
  }

  List<String> _rotateChoices(List<String> choices, String seed) {
    if (choices.length < 2) return choices;
    final offset = (seed.hashCode & 0x7fffffff) % choices.length;
    return <String>[...choices.skip(offset), ...choices.take(offset)];
  }

  int _varietyIndex(LumoTask task, int length) {
    if (length <= 1) return 0;
    return ('${task.id}|${task.prompt}|${task.answer}'.hashCode & 0x7fffffff) % length;
  }

  bool _containsOverusedText(String value) {
    final normalized = _normalizeChoice(value);
    return _overusedWords.any((word) => RegExp('(^|\\s)$word(\\s|4)').hasMatch(normalized));
  }

  bool _isOverused(String value) => _overusedWords.contains(_normalizeChoice(value));

  static const Set<String> _overusedWords = <String>{
    'auto',
    'sonne',
    'haus',
    'mama',
    'hund',
    'fuchs',
  };

  List<String> _soundChoices(String answer) {
    const bank = <String>['A', 'B', 'E', 'I', 'K', 'L', 'N', 'R', 'T', 'W'];
    final result = <String>[answer];
    for (final item in bank) {
      if (result.length >= 3) break;
      if (_normalizeChoice(item) != _normalizeChoice(answer)) result.add(item);
    }
    return result;
  }

  List<String> _fallbackChoicesFor(String answer) {
    final n = int.tryParse(answer.replaceAll(RegExp(r'[^0-9-]'), ''));
    if (n != null) return <String>['$n', '${n + 1}', '${n == 0 ? 2 : n - 1}', '${n + 2}'];
    // Kategorie-bewusste Distraktoren: erst pruefen, ob die Antwort
    // zu einer bekannten Kategorie gehoert (Form, Farbe, Tier, etc).
    // Dann NUR Distraktoren aus derselben Kategorie liefern.
    // Vorher kamen 'Blume'/'Kerze' als Antworten bei Geometrie-Aufgaben - kaputt.
    final category = _categoryOfAnswer(answer);
    if (category != null) return <String>[answer, ...category];
    // Fallback: gemischter Wort-Pool fuer komplett unbekannte Antworten.
    return <String>[answer, 'Blume', 'Kerze', 'Biene', 'Wolke', 'Baum', 'Katze', 'Apfel', 'Rose', 'Igel'];
  }

  /// Erkennt die semantische Kategorie der Antwort und liefert passende
  /// Distraktoren aus derselben Kategorie zurueck.
  /// Verhindert dass z.B. bei 'Kreis' (Geometrie) 'Blume' als Antwort kommt.
  List<String>? _categoryOfAnswer(String answer) {
    final a = answer.trim();
    // Geometrische Formen
    const shapes = <String>['Dreieck', 'Kreis', 'Quadrat', 'Rechteck', 'Oval', 'Stern', 'Raute', 'Pentagon', 'Sechseck'];
    if (shapes.contains(a)) return shapes.where((s) => s != a).take(3).toList();
    // Farben
    const colors = <String>['Rot', 'Blau', 'Gruen', 'Grün', 'Gelb', 'Orange', 'Lila', 'Schwarz', 'Weiss', 'Weiß'];
    if (colors.contains(a)) return colors.where((s) => s != a).take(3).toList();
    // Wochentage
    const weekdays = <String>['Montag', 'Dienstag', 'Mittwoch', 'Donnerstag', 'Freitag', 'Samstag', 'Sonntag'];
    if (weekdays.contains(a)) return weekdays.where((s) => s != a).take(3).toList();
    // Monate
    const months = <String>['Jänner', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', 'August', 'September', 'Oktober', 'November', 'Dezember'];
    if (months.contains(a)) return months.where((s) => s != a).take(3).toList();
    // Jahreszeiten
    const seasons = <String>['Frühling', 'Sommer', 'Herbst', 'Winter'];
    if (seasons.contains(a)) return seasons.where((s) => s != a).take(3).toList();
    // Tiere
    const animals = <String>['Hund', 'Katze', 'Maus', 'Hase', 'Igel', 'Biene', 'Vogel', 'Fisch', 'Pferd', 'Kuh', 'Schaf', 'Ente'];
    if (animals.contains(a)) return animals.where((s) => s != a).take(3).toList();
    // Pflanzen
    const plants = <String>['Blume', 'Rose', 'Tulpe', 'Baum', 'Strauch', 'Gras', 'Apfel'];
    if (plants.contains(a)) return plants.where((s) => s != a).take(3).toList();
    // Wortarten
    const wordTypes = <String>['Nomen', 'Verb', 'Adjektiv', 'Artikel', 'Pronomen'];
    if (wordTypes.contains(a)) return wordTypes.where((s) => s != a).take(3).toList();
    // Artikel
    const articles = <String>['der', 'die', 'das'];
    if (articles.contains(a.toLowerCase())) return articles.where((s) => s != a.toLowerCase()).take(2).toList();
    // Ja/Nein-Fragen
    const yesno = <String>['ja', 'nein', 'vielleicht'];
    if (yesno.contains(a.toLowerCase())) return yesno.where((s) => s != a.toLowerCase()).toList();
    // Vergleich
    const compare = <String>['mehr', 'weniger', 'gleich', 'gleich viel'];
    if (compare.contains(a.toLowerCase())) return compare.where((s) => s != a.toLowerCase()).take(2).toList();
    // Richtung
    const direction = <String>['links', 'rechts', 'oben', 'unten', 'gerade'];
    if (direction.contains(a.toLowerCase())) return direction.where((s) => s != a.toLowerCase()).take(3).toList();
    return null;
  }

  List<String> _spellingChoicesFor(String correct) {
    final lower = correct.toLowerCase();
    final distractors = switch (lower) {
      'und' => const <String>['unt', 'un'],
      'ist' => const <String>['is', 'isst'],
      'mama' => const <String>['Mamma', 'Moma'],
      'papa' => const <String>['Pappa', 'Pupa'],
      'haus' => const <String>['Hauß', 'Has'],
      'ball' => const <String>['Bal', 'Bahl'],
      'sonne' => const <String>['Sone', 'Sonnne'],
      'spielen' => const <String>['spilen', 'schpielen'],
      'kommen' => const <String>['komen', 'komenn'],
      'schule' => const <String>['Schuhle', 'Schulle'],
      'freund' => const <String>['Froind', 'Freunt'],
      'heute' => const <String>['hoite', 'heude'],
      'klein' => const <String>['kline', 'kleinn'],
      'groß' || 'gross' => const <String>['gros', 'grohs'],
      _ => <String>['${correct}e', '${correct}n'],
    };
    return _distinctChoices(correct, fallbackPool: <String>[correct, ...distractors, 'Blume', 'Kerze', 'Biene']);
  }

  String _wordEndingWith(String ending) {
    const bank = <String, List<String>>{
      'a': <String>['Sofa', 'Lama'],
      'b': <String>['Stab', 'Grab', 'Dieb', 'Korb'],
      'd': <String>['Rad', 'Wald', 'Bild', 'Kind', 'Sand', 'Hund'],
      'e': <String>['Hase', 'Rose', 'Lampe', 'Blume', 'Tasse', 'Katze', 'Krone'],
      'f': <String>['Hof', 'Ruf', 'Topf', 'Kopf', 'Brief'],
      'g': <String>['Weg', 'Berg', 'Ring', 'Zug', 'Flug'],
      'h': <String>['Reh', 'Stroh', 'Roh', 'Floh'],
      'i': <String>['Kiwi', 'Mini'],
      'j': <String>['Papagei', 'Meerei'],
      'k': <String>['Blick', 'Strick', 'Haken', 'Back'],
      'l': <String>['Apfel', 'Igel', 'Pinsel', 'Tunnel', 'Vogel'],
      'm': <String>['Baum', 'Traum', 'Rahm', 'Sturm', 'Arm'],
      'n': <String>['Banane', 'Kaninchen', 'Ofen', 'Garten', 'Regen', 'Wagen'],
      'o': <String>['Froh', 'Stroh', 'Solo', 'Kino'],
      'p': <String>['Kap', 'Typ', 'Klapp', 'Stopp'],
      'r': <String>['Tier', 'Meer', 'Tor', 'Bär', 'Ohr', 'Feuer', 'Mauer', 'Wasser'],
      's': <String>['Glas', 'Bus', 'Eis', 'Hals', 'Preis', 'Fluss'],
      't': <String>['Stift', 'Hut', 'Boot', 'Brot', 'Blatt', 'Ast'],
      'u': <String>['Kanu', 'Tofu'],
      'v': <String>['Brav', 'Aktiv'],
      'w': <String>['Bau', 'Tau'],
      'x': <String>['Axt', 'Wachs'],
      'y': <String>['Hobby', 'Baby'],
      'z': <String>['Schatz', 'Platz', 'Sitz', 'Schutz', 'Netz'],
      'ß': <String>['Straße', 'Strauss', 'Gruß', 'Fluss'],
    };
    final words = bank[ending] ?? bank['t']!;
    return words.first;
  }

  List<String> _wordsNotEndingWith(String ending, {required int count}) {
    const bank = <String>[
      'Hase', 'Rose', 'Apfel', 'Igel', 'Schule', 'Banane', 'Blume', 'Kerze',
      'Biene', 'Wolke', 'Tasche', 'Garten', 'Lampe', 'Krone', 'Fenster',
      'Tanne', 'Gabel', 'Katze', 'Vogel', 'Brille', 'Sonne', 'Kette',
      'Mütze', 'Puppe', 'Wiese', 'Nase', 'Buch', 'Hemd', 'Seife',
    ];
    return bank
        .where((word) => !_normalizeWord(word).endsWith(ending))
        .take(count)
        .toList(growable: false);
  }

  String _normalizeChoice(String value) => value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  String _normalizeWord(String value) => value.toLowerCase().replaceAll(RegExp(r'[^a-zäöüß]'), '');

  LearningSubject _subject(String value) {
    return switch (value) {
      'Deutsch' || 'Rechtschreibung' || 'Schreiben' || 'Lesen' => LearningSubject.deutsch,
      'Sachunterricht' => LearningSubject.sachkunde,
      'Englisch' => LearningSubject.englisch,
      'Logik' => LearningSubject.logik,
      _ => LearningSubject.mathematik,
    };
  }

  TaskType _taskType(String value) {
    return switch (value) {
      'line' => TaskType.numberLine,
      'sequence' => TaskType.numberLine,
      'dots' => TaskType.dotGroups,
      'ten_ones' => TaskType.tenOnes,
      'number_house' => TaskType.multipleChoice,
      'sound_choice' => TaskType.multipleChoice,
      'writing_line' => TaskType.multipleChoice,
      'blitz_grid' => TaskType.multipleChoice,
      _ => TaskType.multipleChoice,
    };
  }

  VisualType _visual(String value, {required bool handwriting}) {
    if (handwriting) return VisualType.writingPath;
    return switch (value) {
      'dots' => VisualType.dots,
      'line' => VisualType.numberLine,
      'sequence' => VisualType.numberLine,
      'pattern' => VisualType.sequence,
      'shape' => VisualType.shape,
      'syllables' => VisualType.syllables,
      'writing' => VisualType.writingPath,
      'ten_ones' => VisualType.tenOnes,
      'number_house' => VisualType.none,
      'sound_choice' => VisualType.none,
      'writing_line' => VisualType.none,
      'blitz_grid' => VisualType.none,
      // Heinz' neue Templates (Mai 2026):
      'number_line' => VisualType.numberLine,
      'quantity_compare' => VisualType.quantityCompare,
      'quantity' => VisualType.quantityCompare,
      'clock' => VisualType.clock,
      'money_coins' => VisualType.money,
      'shape_choice' => VisualType.shape,
      'fraction_pizza' => VisualType.fractionPizza,
      'bar_chart' => VisualType.barChart,
      // Deutsch:
      'rhyme_bubble' => VisualType.rhymeBubble,
      'syllable_clap' => VisualType.syllableClap,
      'word_family_tree' => VisualType.wordFamilyTree,
      'sentence_blocks' => VisualType.sentenceBlocks,
      'word_type_color' => VisualType.wordTypeColor,
      'article_cards' => VisualType.articleCards,
      'letters' => VisualType.none,
      // Geometrie + Groessen 2026-06-03 (Heinz: Rechteck mit Mass-Beschriftung):
      'perimeter' => VisualType.rectangleMeasure,
      'area' => VisualType.rectangleMeasure,
      'ruler' => VisualType.rulerCompare,
      'mass' => VisualType.scaleMeasure,
      'volume' => VisualType.scaleMeasure,
      // 2026-06-05 Iter 18/B1: Existierende Visuals fuer weitere IDs
      // nutzen (vorher fielen viele auf VisualType.none zurueck).
      'money' => VisualType.money,
      'money_change' => VisualType.money,
      // Preisvergleich: beide Beträge nebeneinander als 1-€-Münzen.
      'money_compare' => VisualType.quantityCompare,
      'fraction_half' => VisualType.fractionPizza,
      'fraction_add' => VisualType.fractionPizza,
      'fraction_expand' => VisualType.fractionPizza,
      // Symmetrie-Aufgaben haben „ja/nein“ oder Zahlen als Karten. Die
      // „Formenhilfe“ zeichnet nur Formen, die als Karte vorkommen, und
      // blieb deshalb leer.
      'symmetry' => VisualType.none,
      'family' => VisualType.wordFamilyTree,
      'category' => VisualType.wordFamilyTree,
      'word_type' => VisualType.wordTypeColor,
      'comma' => VisualType.sentenceBlocks,
      // Neue Custom-Painter (siehe lumo_premium_visuals.dart):
      'written_add' => VisualType.writtenArithmetic,
      'written_sub' => VisualType.writtenArithmetic,
      'written_mul' => VisualType.writtenArithmetic,
      'division' => VisualType.divisionGroups,
      'compare' => VisualType.numberCompare,
      'chart' => VisualType.simpleBarChart,
      // 2026-06-05 Iter 19/B3: Story-Visuals fuer Sachaufgaben (G2/G3/G4).
      // Vorher fielen alle 21 Story-Szenarien auf VisualType.none.
      'story' => VisualType.storyStage,
      'story_two' => VisualType.storyStage,
      'story_three' => VisualType.storyStage,
      // 2026-06-05 Iter 20: Form-Nachzeichnen verwendet eigenen Renderer,
      // braucht aber einen VisualType-Eintrag, damit der Switch in
      // adaptive_task_renderer NICHT auf _SchoolbookFallbackVisual faellt.
      // Renderer dispatcht direkt auf TaskType.shapeTrace bevor das Visual
      // ueberhaupt gerendert wird.
      'shape_trace' => VisualType.shapeTrace,
      _ => VisualType.none,
    };
  }

  Map<String, Object?> _visualData(LumoTask task) {
    if (task.handwriting) {
      return <String, Object?>{'symbol': WritingTargetParser.parse(task.prompt)};
    }

    if (task.subject == 'Mathematik' && const {'story_two', 'story_three'}.contains(task.visual)) {
      // Preserve independent branches too, e.g. juice crates and water crates
      // are counted separately before combining their subtotals.
      final steps = <List<Object>>[];
      for (final match in RegExp(r'(\d+)\s*([+−·:])\s*(\d+)\s*=\s*(\d+)').allMatches(task.explanation)) {
        final a = int.parse(match[1]!);
        final op = match[2]!;
        final b = int.parse(match[3]!);
        final result = int.parse(match[4]!);
        final valid = switch (op) {
          '+' => a + b == result,
          '−' => a - b == result,
          '·' => a * b == result,
          ':' => b > 0 && result * b == a,
          _ => false,
        };
        if (!valid) return const {};
        steps.add([a, op, b, result]);
      }
      if (steps.length >= 2 && steps.length <= 4 && steps.last.last.toString() == task.answer) {
        return {'storyEquations': steps};
      }
      return const {};
    }
    if (task.subject == 'Mathematik' && (task.visual == 'story' || task.unit == 'Rechengeschichten')) {
      // Only bind a counter model to the exact equation supplied by the authored
      // story. Equal-looking numbers in an unrelated story remain plain evidence.
      final equation = RegExp(r'(\d+) ([+−]) (\d+) = (\d+)').firstMatch(task.explanation);
      final given = RegExp(r'\b\d+\b').allMatches(task.prompt).map((m) => m[0]).toList();
      if (equation != null && given.length == 2 && given[0] == equation[1] &&
          given[1] == equation[3] && task.answer == equation[4]) {
        final start = int.parse(equation[1]!);
        final change = int.parse(equation[3]!);
        final subtract = equation[2] == '−';
        if (task.prompt.contains('mehr als') && subtract && start - change == int.parse(equation[4]!)) {
          final names = RegExp(r'(\S+) hat \d+').allMatches(task.prompt).map((m) => m[1]!).toList();
          if (names.length == 2) {
            return {'operation': 'story_comparison', 'left': start, 'right': change, 'names': names};
          }
          return const {};
        }
        if (!task.prompt.contains('mehr als') && start <= 30 && change <= 20 && (subtract ? start - change : start + change) == int.parse(equation[4]!)) {
          return {'storyStart': start, 'storyChange': change, 'storySubtract': subtract};
        }
      }
      return const {};
    }

    if (task.subject == 'Logik' && task.unit == 'Muster') {
      final pattern = CheckedShapePattern.fromPrompt(task.prompt);
      if (pattern == null) return const {};
      return <String, Object?>{
        'sequence': pattern.sequence,
        'period': pattern.period,
        'group': pattern.group,
      };
    }

    if (task.subject == 'Logik' && task.unit == 'Zahlenmuster') {
      final pattern = CheckedNumberPattern.fromPrompt(task.prompt);
      if (pattern == null) return const {};
      return <String, Object?>{
        'sequence': pattern.sequence,
        'step': pattern.step,
      };
    }

    if (task.subject == 'Mathematik' && task.visual == 'compare') {
      final comparison = comparePromptPattern.firstMatch(task.prompt.trim());
      final left = comparison == null ? null : parseGroupedNumber(comparison[1]!);
      final right = comparison == null ? null : parseGroupedNumber(comparison[2]!);
      if (left == null || right == null) return const {};
      return <String, Object?>{'left': left, 'right': right};
    }

    if (task.subject == 'Sachunterricht') {
      // These pairs are drawn from the existing curated science bank. A word
      // merely containing "Pflanze" is not enough to invent a scene or focus.
      const plants = <String, (String, String)>{
        'Welcher Teil einer Pflanze ist meist grün?': ('Blatt', 'leaf'),
        'Welcher Pflanzenteil nimmt Wasser auf?': ('Wurzel', 'root'),
        'Welcher Teil trägt Blätter und Blüten?': ('Stamm', 'stem'),
        'Was lockt oft Bienen an?': ('Blüte', 'flower'),
        'Welche Aufgabe hat die Blüte?': ('sie hilft bei der Fortpflanzung', 'flower'),
      };
      final plant = plants[task.prompt];
      if (plant != null && task.answer == plant.$1) {
        return <String, Object?>{
          'sceneKind': 'plant_parts',
          'plantPart': plant.$2,
        };
      }
    }

    final soundTask = _basicSoundTaskData(task);
    if (soundTask != null) return soundTask;

    if (task.visual == 'number_house') {
      return _numberHouseData(task);
    }

    if (task.visual == 'sound_choice') {
      return _soundChoiceData(task);
    }

    if (task.visual == 'writing_line') {
      return _writingLineData(task);
    }

    if (task.visual == 'blitz_grid') {
      return _blitzGridData(task);
    }

    if (task.visual == 'ten_ones') {
      final n = RegExp(r'(\d+)').firstMatch(task.prompt);
      final value = int.tryParse(n?.group(1) ?? '') ?? 0;
      return <String, Object?>{'tens': value ~/ 10, 'ones': value % 10, 'value': value};
    }

    // Fraction tasks must be parsed before integer operations: 1/4 + 2/4
    // must never produce the unrelated integer payload 4 + 2.
    if (task.visual == 'fraction_add') {
      final sum = RegExp(r'^\s*(\d+)\s*/\s*(\d+)\s*\+\s*(\d+)\s*/\s*(\d+)\s*=\s*\?\s*$')
          .firstMatch(task.prompt);
      if (sum == null) return const <String, Object?>{};
      final numerator = int.tryParse(sum[1]!);
      final denominator = int.tryParse(sum[2]!);
      final extra = int.tryParse(sum[3]!);
      final otherDenominator = int.tryParse(sum[4]!);
      if (numerator == null || denominator == null || extra == null ||
          denominator < 1 || denominator != otherDenominator) {
        return const <String, Object?>{};
      }
      return <String, Object?>{
        'operation': 'fraction_addition',
        'numerator': numerator,
        'denominator': denominator,
        'extra': extra,
      };
    }

    if (task.dataChart case final exercise?) {
      return <String, Object?>{'dataChart': exercise};
    }

    // Säulendiagramm: ein Balken je Wert der Aufgabe, passend beschriftet.
    if (task.visual == 'chart') {
      if (task.chartEntries.isNotEmpty) {
        return <String, Object?>{
          'bars': <int?>[for (final entry in task.chartEntries) entry.value],
          'labels': <String>[for (final entry in task.chartEntries) entry.label],
        };
      }

      // Older tasks may still store the data in two reviewed prompt formats.
      // Only parse the declared data sentence, never numbers from the question.
      final children = RegExp(
              r'^(?:Knobelaufgabe: )?Drei Kinder sammeln Sterne: (\d+), (\d+) und (\d+)\.')
          .firstMatch(task.prompt.trim());
      if (children != null) {
        return <String, Object?>{
          'bars': <int>[for (var i = 1; i <= 3; i++) int.parse(children[i]!)],
          'labels': const <String>['Kind 1', 'Kind 2', 'Kind 3'],
        };
      }
      const days = <String, String>{
        'Montag': 'Mo', 'Dienstag': 'Di', 'Mittwoch': 'Mi', 'Donnerstag': 'Do',
        'Freitag': 'Fr', 'Samstag': 'Sa', 'Sonntag': 'So',
      };
      const prefix = 'Diagramm:';
      final dataEnd = task.prompt.indexOf('.');
      if (task.prompt.startsWith(prefix) && dataEnd > prefix.length) {
        final entryPattern = RegExp(
            '^(${days.keys.join('|')}) (\\d+)(?: Kinder)?\$');
        final entries = task.prompt
            .substring(prefix.length, dataEnd)
            .split(',')
            .map((line) => entryPattern.firstMatch(line.trim()))
            .toList(growable: false);
        if (entries.length < 2 || entries.any((entry) => entry == null)) {
          return const <String, Object?>{};
        }
        return <String, Object?>{
          'bars': <int?>[for (final entry in entries) int.tryParse(entry![2]!)],
          'labels': <String>[for (final entry in entries) days[entry![1]]!],
        };
      }
      return const <String, Object?>{};
    }

    // Erweitern: Die Pizza muss den Bruch aus der Aufgabe zeigen. Ohne diese
    // Daten zeichnete das Bild immer 1 von n Stücken.
    if (task.visual == 'fraction_expand') {
      final expansion =
          RegExp(r'^(?:Knobelaufgabe: )?Erweitere den Bruch (\d+)/(\d+) mit (\d+)\.')
              .firstMatch(task.prompt.trim());
      if (expansion == null) return const <String, Object?>{};
      return <String, Object?>{
        'operation': 'fraction_expansion',
        'numerator': int.parse(expansion[1]!),
        'denominator': int.parse(expansion[2]!),
        'factor': int.parse(expansion[3]!),
      };
    }

    if (task.visual == 'times_table' || task.visual == 'written_mul' ||
        task.visual == 'division') {
      final operation = RegExp(r'^\s*(?:Schriftlich:\s*)?(\d+)\s*([×·*:÷])\s*(\d+)\s*=\s*\?\s*$')
          .firstMatch(task.prompt);
      if (operation != null) {
        final left = int.tryParse(operation[1]!);
        final right = int.tryParse(operation[3]!);
        final division = operation[2] == ':' || operation[2] == '÷';
        if (left != null && right != null &&
            division == (task.visual == 'division')) {
          return <String, Object?>{
            'operation': division ? 'division' : 'multiplication',
            'left': left,
            'right': right,
          };
        }
      }
      return const <String, Object?>{};
    }

    final decimalExpression = RegExp(
      r'^\s*(?:(?:Schriftlich|Blitzlicht):\s*)?([+-]?\d+(?:[.,]\d+)?)\s*([+\-−])\s*([+-]?\d+(?:[.,]\d+)?)\s*=\s*\?\s*$',
    ).firstMatch(task.prompt);
    if (decimalExpression != null &&
        (decimalExpression[1]!.contains(RegExp(r'[.,]')) ||
            decimalExpression[3]!.contains(RegExp(r'[.,]')))) {
      return _decimalData(task, decimalExpression[1]!, decimalExpression[3]!,
          decimalExpression[2] != '+');
    }

    // Match the complete integer exercise. Substrings of 1,5 + 2,5 or
    // 1/4 + 2/4 are not countable integer groups.
    final plus = RegExp(r'^\s*(?:(?:Schriftlich|Blitzlicht):\s*)?(\d+)\s*\+\s*(\d+)\s*=\s*\?\s*$')
        .firstMatch(task.prompt);
    if (plus != null) {
      return <String, Object?>{
        'operation': 'addition',
        'left': int.tryParse(plus.group(1) ?? '0') ?? 0,
        'right': int.tryParse(plus.group(2) ?? '0') ?? 0,
      };
    }

    final minus = RegExp(r'^\s*(?:(?:Schriftlich|Blitzlicht):\s*)?(\d+)\s*[-−]\s*(\d+)\s*=\s*\?\s*$')
        .firstMatch(task.prompt);
    if (minus != null) {
      return <String, Object?>{
        'operation': 'subtraction',
        'left': int.tryParse(minus.group(1) ?? '0') ?? 0,
        'right': int.tryParse(minus.group(2) ?? '0') ?? 0,
        'start': int.tryParse(minus.group(1) ?? '0') ?? 0,
        'takeAway': int.tryParse(minus.group(2) ?? '0') ?? 0,
      };
    }

    if (task.visual == 'syllables') {
      final match = RegExp(r'hat\s+([^?]+)\?').firstMatch(task.prompt);
      final word = match?.group(1)?.trim();
      final syllables = word == null ? null : PrimarySchoolWordData.syllablesFor(word);
      return <String, Object?>{
        'word': word,
        if (syllables != null) 'syllables': syllables,
      };
    }

    // Heinz' neue Visuals (Mai 2026): jeweils Daten aus Prompt extrahieren,
    // damit die Visuals nicht auf 12:00 / 1/2 / leeres Diagramm zurueckfallen.

    if (task.visual == 'clock') {
      // Stunde X und Minute Y im Prompt? -> Datenpunkt
      final hourMin = RegExp(r'Stunde\s+(\d{1,2}).*?Minute\s+(\d{1,2})').firstMatch(task.prompt);
      if (hourMin != null) {
        return <String, Object?>{
          'hour': int.tryParse(hourMin.group(1)!) ?? 12,
          'minute': int.tryParse(hourMin.group(2)!) ?? 0,
        };
      }
      // Alternativ Antwortmuster "7:30 Uhr" oder "07:30"
      final answerTime = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(task.answer);
      if (answerTime != null) {
        return <String, Object?>{
          'hour': int.tryParse(answerTime.group(1)!) ?? 12,
          'minute': int.tryParse(answerTime.group(2)!) ?? 0,
        };
      }
      return const <String, Object?>{};
    }

    if (task.visual == 'fraction_pizza' || task.visual == 'fraction_half') {
      // 1/2 im Prompt oder in der Antwort
      final fracInPrompt = RegExp(r'(\d+)\s*/\s*(\d+)').firstMatch(task.prompt);
      if (fracInPrompt != null) {
        return <String, Object?>{
          'numerator': int.tryParse(fracInPrompt.group(1)!) ?? 1,
          'denominator': int.tryParse(fracInPrompt.group(2)!) ?? 2,
        };
      }
      // "Was ist die Hälfte von 8?" -> 1/2
      if (task.prompt.toLowerCase().contains('hälfte') || task.prompt.toLowerCase().contains('haelfte')) {
        return <String, Object?>{'numerator': 1, 'denominator': 2};
      }
      if (task.prompt.toLowerCase().contains('viertel')) {
        return <String, Object?>{'numerator': 1, 'denominator': 4};
      }
      if (task.prompt.toLowerCase().contains('achtel')) {
        return <String, Object?>{'numerator': 1, 'denominator': 8};
      }
      if (task.prompt.toLowerCase().contains('drittel')) {
        return <String, Object?>{'numerator': 1, 'denominator': 3};
      }
      return const <String, Object?>{};
    }

    // Preisvergleich: Das Bild legt beide Beträge, nicht nur den ersten.
    if (task.visual == 'money_compare') {
      final prices = RegExp(r'kostet (\d+) €')
          .allMatches(task.prompt)
          .map((match) => int.parse(match[1]!))
          .toList(growable: false);
      if (prices.length != 2) return const <String, Object?>{};
      return <String, Object?>{
        'left': prices[0],
        'right': prices[1],
        'emoji': '🪙',
      };
    }

    if (task.visual == 'money_change') {
      final exchange = RegExp(r'^Wie viele (1|2|5|10)-€-(Münzen|Scheine) ergeben (\d+) €\?$')
          .firstMatch(task.prompt.trim());
      if (exchange == null) return const {'cents': null, 'pieces': false};
      final denomination = int.parse(exchange[1]!);
      final euros = int.tryParse(exchange[3]!);
      if ((denomination <= 2) != (exchange[2] == 'Münzen') ||
          euros == null || euros <= 0 || euros > 100 || euros % denomination != 0) {
        return const {'cents': null, 'pieces': false};
      }
      return {
        'cents': euros * 100,
        'targetCents': euros * 100,
        'denominationCents': denomination * 100,
        'pieces': false,
      };
    }

    if (task.visual == 'money_coins' || task.visual == 'money') {
      // Euro-Betrag im Prompt - akzeptiert '1,50€', '1,50 Euro', '1.50 EUR'
      final euro = RegExp(
        r'(?<![\d.,])(\d+)\s*(?:[.,](\d{1,2}))?\s*(?:€|Euro\b|EUR\b)',
        caseSensitive: false,
      ).firstMatch(task.prompt);
      if (euro != null) {
        final e = int.tryParse(euro.group(1)!);
        final fraction = euro.group(2) ?? '';
        final c = int.tryParse(fraction.padRight(2, '0'));
        if (e == null || c == null || e > 1000000) return const {};
        return <String, Object?>{
          'cents': e * 100 + c,
          'amount': e * 100 + c,
        };
      }
      return const <String, Object?>{};
    }

    if (task.visual == 'quantity_compare' || task.visual == 'quantity') {
      final apples = RegExp(
              r'^(🍎+) oder (🍎+) – wo (?:ist mehr|sind mehr Äpfel)\?$',
              unicode: true)
          .firstMatch(task.prompt);
      if (apples != null) {
        return <String, Object?>{
          'left': '🍎'.allMatches(apples[1]!).length,
          'right': '🍎'.allMatches(apples[2]!).length,
        };
      }
      // Zwei Zahlen im Prompt vergleichen
      final nums = RegExp(r'\d+').allMatches(task.prompt).map((m) => int.parse(m.group(0)!)).toList();
      if (nums.length >= 2) {
        return <String, Object?>{'left': nums[0], 'right': nums[1]};
      }
      return const <String, Object?>{};
    }

    if (task.visual == 'rhyme_bubble') {
      // Wort aus "reimt sich auf X" - NUR diese Formulierung erlauben,
      // damit 'auf das Bild schauen' nicht 'das' als Reim-Wort extrahiert.
      final match = RegExp(r'reimt sich auf\s+([A-Za-zÄÖÜäöüß]+)', caseSensitive: false).firstMatch(task.prompt);
      final word = match?.group(1)?.trim();
      return <String, Object?>{
        if (word != null && word.isNotEmpty) 'word': word,
      };
    }

    if (task.visual == 'syllable_clap') {
      // Aus 'Wie viele Silben hat X?'
      final match = RegExp(r'hat\s+([A-Za-zÄÖÜäöüß]+)').firstMatch(task.prompt);
      final word = match?.group(1)?.trim();
      final syllables = word == null ? null : PrimarySchoolWordData.syllablesFor(word);
      return <String, Object?>{
        if (word != null) 'word': word,
        if (syllables != null) 'syllables': syllables,
      };
    }

    if (task.visual == 'word_family_tree') {
      // "Welche Wörter gehören zu fahren?"
      final match = RegExp(r'zu\s+([A-Za-zÄÖÜäöüß]+)').firstMatch(task.prompt);
      final root = match?.group(1)?.trim();
      return <String, Object?>{
        if (root != null) 'root': root,
      };
    }

    return const <String, Object?>{};
  }

  /// Scale all three terms to the same decimal place without floating-point
  /// rounding. Unsupported precision keeps the written task, never fake dots.
  Map<String, Object?> _decimalData(
      LumoTask task, String leftText, String rightText, bool subtraction) {
    int placesIn(String text) {
      final normalized = text.trim().replaceAll(',', '.');
      final dot = normalized.indexOf('.');
      return dot < 0 ? 0 : normalized.length - dot - 1;
    }

    var places = placesIn(leftText);
    for (final text in [rightText, task.answer]) {
      final candidate = placesIn(text);
      if (candidate > places) places = candidate;
    }
    if (places < 1 || places > 6) return const {};

    int? scaled(String text) {
      final normalized = text.trim().replaceAll(',', '.');
      if (!RegExp(r'^[+-]?\d+(?:\.\d+)?$').hasMatch(normalized)) return null;
      final parts = normalized.split('.');
      final fraction = parts.length == 2 ? parts[1] : '';
      final digits = '${parts[0]}${fraction.padRight(places, '0')}';
      if (digits.replaceAll(RegExp(r'[+-]'), '').length > 12) return null;
      return int.tryParse(digits);
    }

    final left = scaled(leftText);
    final right = scaled(rightText);
    final result = scaled(task.answer);
    if (left == null || right == null || result == null ||
        result != (subtraction ? left - right : left + right)) {
      return const {};
    }
    return <String, Object?>{
      'operation': subtraction ? 'decimal_subtraction' : 'decimal_addition',
      'leftMinorUnits': left,
      'rightMinorUnits': right,
      'resultMinorUnits': result,
      'decimalPlaces': places,
      'leftText': leftText,
      'rightText': rightText,
      'resultText': task.answer,
    };
  }

  Map<String, Object?>? _basicSoundTaskData(LumoTask task) {
    if (task.unit == 'Anfangslaute') {
      final match = RegExp(r'Mit welchem Laut beginnt\s+(.+?)\?').firstMatch(task.prompt);
      final word = match?.group(1)?.trim();
      if (word == null || word.isEmpty) return null;
      return <String, Object?>{
        'word': word,
        'highlight': 'start',
        'sound': task.answer,
      };
    }
    if (task.unit == 'Endlaute') {
      final match = RegExp(r'Mit welchem Laut endet\s+(.+?)\?').firstMatch(task.prompt);
      final word = match?.group(1)?.trim();
      if (word == null || word.isEmpty) return null;
      return <String, Object?>{
        'word': word,
        'highlight': 'end',
        'sound': task.answer,
      };
    }
    return null;
  }

  Map<String, Object?> _numberHouseData(LumoTask task) {
    final match = RegExp(r'Rechenhaus\s+(\d+):\s*(\d+)\s*\+\s*\?').firstMatch(task.prompt);
    final target = int.tryParse(match?.group(1) ?? '') ?? _payloadInt(task.answer);
    final left = int.tryParse(match?.group(2) ?? '') ?? 0;
    final right = _payloadInt(task.answer);
    return <String, Object?>{
      'target': target,
      'left': left,
      'right': right,
      'rows': <Object?>[
        <Object?>[left, right],
        <Object?>[(left + 1).clamp(0, target), (target - left - 1).clamp(0, target)],
        <Object?>[0, target],
      ],
    };
  }

  Map<String, Object?> _soundChoiceData(LumoTask task) {
    final match = RegExp(r'St oder Sp\?\s*(.+)$').firstMatch(task.prompt);
    return <String, Object?>{
      'word': match?.group(1)?.trim() ?? task.prompt,
      'choices': const <String>['St', 'Sp'],
    };
  }

  Map<String, Object?> _writingLineData(LumoTask task) {
    final plural = RegExp(r'Aus 1 mach 2:\s*(.+)\s*->').firstMatch(task.prompt);
    final wordImage = RegExp(r'Bild\s*(.+)\?').firstMatch(task.prompt);
    return <String, Object?>{
      'word': plural?.group(1)?.trim() ?? task.answer,
      'target': task.answer,
      'icon': wordImage?.group(1)?.trim(),
    };
  }

  Map<String, Object?> _blitzGridData(LumoTask task) {
    final main = task.prompt.replaceFirst('Blitzlicht:', '').replaceAll('?', '').trim();
    return <String, Object?>{
      'items': <Object?>[main, _variantExpression(main, 1), _variantExpression(main, 2), _variantExpression(main, 3)],
    };
  }

  List<String> _guidedSteps(LumoTask task) {
    return List<String>.generate(
      3, (index) => _taskHints.explain(task, level: index + 1),
      growable: false,
    );
  }

  int _helpLevel(LumoTask task) {
    if (task.handwriting) return 1;
    if (task.visual == 'line' && task.prompt.contains('-')) return 2;
    if (task.visual == 'number_house' || task.visual == 'sound_choice' || task.visual == 'writing_line') return 1;
    return 0;
  }

  String _variantExpression(String expression, int offset) {
    final match = RegExp(r'(\d+)\s*([+-])\s*(\d+)').firstMatch(expression);
    if (match == null) return expression;
    final left = (int.tryParse(match.group(1) ?? '') ?? 0) + offset;
    final op = match.group(2) ?? '+';
    final right = int.tryParse(match.group(3) ?? '') ?? 0;
    return '$left $op $right =';
  }

  Object _payload(String value) {
    // Only a complete integer is an integer answer. Deleting punctuation or
    // units conflates different decimals, times, fractions and measurements.
    final trimmed = value.trim();
    return int.tryParse(trimmed) ?? trimmed;
  }

  int _payloadInt(String value) {
    return int.tryParse(value.replaceAll(RegExp(r'[^0-9-]'), '')) ?? 0;
  }

  /// 2026-06-05 Iter 20: Form-Antwort (deutsch) -> Shape-Key (englisch).
  /// Default Quadrat falls die Antwort nicht zuordenbar ist.
  String _shapeFromAnswer(String answer) {
    return switch (answer.toLowerCase().trim()) {
      'quadrat' => 'square',
      'rechteck' => 'rectangle',
      'kreis' => 'circle',
      'dreieck' => 'triangle',
      'stern' => 'star',
      _ => 'square',
    };
  }
}
