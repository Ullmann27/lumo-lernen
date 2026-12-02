/// Explicit, local learning models. None of these values is inferred from a
/// question, answer, translated label or free-form explanation.
sealed class WorkshopModelDefinition {
  const WorkshopModelDefinition({
    required this.id,
    required this.title,
    required this.instruction,
  });

  final String id, title, instruction;

  bool get hasIdentity =>
      id.trim().isNotEmpty &&
      title.trim().isNotEmpty &&
      instruction.trim().isNotEmpty;
  bool get isValid;
}

final class WorkshopNumberLineModel extends WorkshopModelDefinition {
  const WorkshopNumberLineModel(
      {required super.id,
      required super.title,
      required super.instruction,
      required this.start,
      required this.change,
      this.unitHops = false,
      this.maximum = 20});
  final int start, change, maximum;
  final bool unitHops;
  @override
  bool get isValid =>
      hasIdentity &&
      maximum > 0 &&
      maximum <= 20 &&
      start >= 0 &&
      start <= maximum &&
      change != 0 &&
      start + change >= 0 &&
      start + change <= maximum;
}

final class WorkshopBridgeModel extends WorkshopModelDefinition {
  const WorkshopBridgeModel({
    required super.id,
    required super.title,
    required super.instruction,
    required this.start,
    required this.addend,
  });

  final int start, addend;
  int get gap => 10 - start;
  int get total => start + addend;

  @override
  bool get isValid =>
      hasIdentity && start > 0 && start < 10 && addend > gap && addend <= 10;
}

final class WorkshopGroupsModel extends WorkshopModelDefinition {
  const WorkshopGroupsModel({
    required super.id,
    required super.title,
    required super.instruction,
    required this.groups,
    required this.groupSize,
    this.division = false,
  });

  final int groups, groupSize;
  final bool division;
  int get total => groups * groupSize;

  @override
  bool get isValid =>
      hasIdentity &&
      groups >= 2 &&
      groups <= 4 &&
      groupSize >= 1 &&
      groupSize <= 6;
}

final class WorkshopPlaceValueModel extends WorkshopModelDefinition {
  const WorkshopPlaceValueModel({
    required super.id,
    required super.title,
    required super.instruction,
    required this.number,
  });

  final int number;

  @override
  bool get isValid => hasIdentity && number >= 10 && number <= 99;
}

final class WorkshopFractionModel extends WorkshopModelDefinition {
  const WorkshopFractionModel({
    required super.id,
    required super.title,
    required super.instruction,
    required this.numerator,
    required this.denominator,
    this.divisions = const [2, 4, 8],
  });

  final int numerator, denominator;
  final List<int> divisions;

  bool hasSameShare(int selected, int dividedInto) =>
      dividedInto > 0 &&
      selected >= 0 &&
      selected <= dividedInto &&
      selected * denominator == numerator * dividedInto;

  @override
  bool get isValid =>
      hasIdentity &&
      numerator > 0 &&
      numerator < denominator &&
      divisions.contains(denominator) &&
      divisions.toSet().length == divisions.length &&
      divisions.every((value) => value >= 2 && value <= 8);
}

final class WorkshopTokensModel extends WorkshopModelDefinition {
  const WorkshopTokensModel({
    required super.id,
    required super.title,
    required super.instruction,
    required this.target,
    required this.tokens,
    required this.targetOrder,
    this.separator = '',
    this.syllables = true,
    this.pictureName,
  });

  final String target, separator;
  final List<String> tokens;
  final List<int> targetOrder;
  final bool syllables;
  final String? pictureName;

  String arrange(Iterable<int> indices) =>
      indices.map((index) => tokens[index]).join(separator);

  bool matches(Iterable<int> indices) {
    final selected = indices.toList(growable: false);
    return selected.length == targetOrder.length &&
        List.generate(selected.length, (i) => selected[i] == targetOrder[i])
            .every((same) => same);
  }

  @override
  bool get isValid =>
      hasIdentity &&
      tokens.length >= 2 &&
      tokens.length <= 8 &&
      tokens.every((token) => token.trim().isNotEmpty) &&
      targetOrder.length == tokens.length &&
      targetOrder.toSet().length == tokens.length &&
      targetOrder.every((index) => index >= 0 && index < tokens.length) &&
      arrange(targetOrder) == target;
}

enum WorkshopWaterStage {
  water('Wasser im Gewässer', 'Sammeln und fließen',
      'Flüssiges Wasser sammelt sich zum Beispiel in einem See. Ein Teil kann wieder verdunsten.'),
  vapour('Unsichtbarer Wasserdampf', 'Verdunsten',
      'Wasser geht von der Oberfläche in die Luft über. Wasserdampf ist unsichtbar. Die Pfeile zeigen nur den Weg.'),
  cloud('Kleine Tröpfchen in der Wolke', 'Kondensieren',
      'Wenn feuchte Luft abkühlt, können winzige Wassertröpfchen entstehen. Viele Tröpfchen bilden eine sichtbare Wolke.'),
  rain('Niederschlag', 'Als Regen fallen',
      'Wasser fällt als Niederschlag zurück. Es kann versickern oder über Bäche und Flüsse in Gewässer gelangen.');

  const WorkshopWaterStage(this.title, this.action, this.explanation);
  final String title, action, explanation;
}

final class WorkshopWaterCycleModel extends WorkshopModelDefinition {
  const WorkshopWaterCycleModel({
    required super.id,
    required super.title,
    required super.instruction,
  });

  @override
  bool get isValid => hasIdentity;
}

final class WorkshopClockModel extends WorkshopModelDefinition {
  const WorkshopClockModel({
    required super.id,
    required super.title,
    required super.instruction,
    required this.startHour,
    required this.startMinute,
    required this.targetHour,
    required this.targetMinute,
    required this.targetExplanation,
  });

  final int startHour, startMinute, targetHour, targetMinute;
  final String targetExplanation;
  int get initialMinutes => startHour * 60 + startMinute;
  int get targetMinutes => targetHour * 60 + targetMinute;

  @override
  bool get isValid =>
      hasIdentity &&
      targetExplanation.trim().isNotEmpty &&
      startHour >= 0 &&
      startHour <= 23 &&
      targetHour >= 0 &&
      targetHour <= 23 &&
      startMinute >= 0 &&
      startMinute < 60 &&
      targetMinute >= 0 &&
      targetMinute < 60;
}

/// One explicit day-time value drives the 24-hour display and 12-hour hands.
class WorkshopClockTime {
  const WorkshopClockTime._(this.minutesSinceTwelve);
  factory WorkshopClockTime.fromMinutes(int value) =>
      WorkshopClockTime._((value % 1440 + 1440) % 1440);

  // Absolute minutes within a day. Keep the legacy getter for callers.
  final int minutesSinceTwelve;
  int get minutesSinceMidnight => minutesSinceTwelve;
  int get minute => minutesSinceMidnight % 60;
  int get hour24 => minutesSinceTwelve ~/ 60;
  int get hour => hour24 % 12 == 0 ? 12 : hour24 % 12;
  int get nextHour => hour == 12 ? 1 : hour + 1;
  double get hourTurns => ((hour24 % 12) * 60 + minute) / 720;
  double get minuteTurns => minute / 60;
  String get digital =>
      '${hour24.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

class WorkshopModels {
  WorkshopModels._();

  static const placeValue = WorkshopPlaceValueModel(
    id: 'place-value-thirty-four',
    title: 'Zehner bündeln und wieder öffnen',
    instruction:
        'Entdecke die 34 mit Lumo. Eine Zehnerstange enthält zehn Einer. '
        'Du kannst Bündel öffnen, Einer zusammenlegen und eine andere Zahl bauen.',
    number: 34,
  );

  static const bridge = WorkshopBridgeModel(
    id: 'ten-bridge-8-5',
    title: 'Baue über die Zehn',
    instruction:
        'Verschiebe die fünf blauen Steine. Fülle zuerst das Zehnerfeld und lege dann den Rest daneben.',
    start: 8,
    addend: 5,
  );

  static const times = WorkshopGroupsModel(
    id: 'three-groups-of-four',
    title: 'Gleiche Gruppen wachsen lassen',
    instruction:
        'Lege auf jeden der drei Teller gleich viele Steine. Baue drei Vierergruppen und vergleiche Plus und Mal.',
    groups: 3,
    groupSize: 4,
  );

  static const division = WorkshopGroupsModel(
    id: 'twelve-shared-by-three',
    title: 'Zwölf Steine gerecht verteilen',
    instruction:
        'Verteile alle zwölf Steine auf drei Teller. Jeder Teller soll am Ende gleich viele bekommen. Du darfst Steine zurücklegen.',
    groups: 3,
    groupSize: 4,
    division: true,
  );

  static const fraction = WorkshopFractionModel(
    id: 'three-quarters',
    title: 'Dasselbe Ganze, andere Teile',
    instruction:
        'Markiere drei Viertel. Teile danach dasselbe Ganze in Achtel. Wie viele Achtel sind gleich viel?',
    numerator: 3,
    denominator: 4,
  );

  static const syllables = WorkshopTokensModel(
    id: 'build-banana-syllables',
    title: 'Baue das Wort Banane',
    instruction:
        'Lege die Sprechstücke in die richtige Reihenfolge. Sprich jedes Stück beim Anlegen mit.',
    target: 'Banane',
    tokens: ['ne', 'Ba', 'na'],
    targetOrder: [1, 2, 0],
    pictureName: 'Banane',
  );

  static const sentence = WorkshopTokensModel(
    id: 'build-dog-sentence',
    title: 'Drei Wörter, ein Satz',
    instruction:
        'Baue den Satz: Der Hund bellt. Jedes Wort behält seinen eigenen Platz und Abstand.',
    target: 'Der Hund bellt.',
    tokens: ['bellt.', 'Der', 'Hund'],
    targetOrder: [1, 2, 0],
    separator: ' ',
    syllables: false,
    pictureName: 'Hund',
  );

  static const water = WorkshopWaterCycleModel(
    id: 'water-cycle',
    title: 'Wasser auf seinem Weg begleiten',
    instruction:
        'Wir starten am See. Wähle den nächsten Vorgang und beobachte, was sich verändert. Ein Kreislauf hat keinen festen Anfang.',
  );

  static const clock = WorkshopClockModel(
    id: 'clock-half-past-three',
    title: 'Zwei Zeiger, dieselbe Zeit',
    instruction:
        'Stelle 03:30 ein. Beobachte, wie der kurze Zeiger mitwandert, wenn du eine Viertelstunde weitergehst.',
    startHour: 3,
    startMinute: 0,
    targetHour: 3,
    targetMinute: 30,
    targetExplanation:
        '03:30 heißt halb vier. Die nächste volle Stunde ist vier. '
        'Beide Darstellungen zeigen dieselbe Zeit.',
  );

  static const clockPrecision = WorkshopClockModel(
    id: 'clock-minute-1520',
    title: 'Stelle die Uhr selbst ein',
    instruction:
        'Stelle 15:20 ein. Tippe auf das Zifferblatt oder ziehe den langen blauen Zeiger direkt zur Minute.',
    startHour: 15,
    startMinute: 0,
    targetHour: 15,
    targetMinute: 20,
    targetExplanation:
        'Geschafft: 15:20! Der lange Zeiger steht bei 20 Minuten; '
        'der kurze Zeiger ist schon ein Stück nach der Drei.',
  );

  static const all = <WorkshopModelDefinition>[
    placeValue,
    bridge,
    times,
    division,
    fraction,
    syllables,
    sentence,
    water,
    clock,
  ];
}
