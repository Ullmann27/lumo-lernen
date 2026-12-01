// Local narrative contract. No remote services or executable imported scripts.
class StellarChoice {
  const StellarChoice(this.label, this.target);
  final String label;
  final String target;
}

class StellarNode {
  const StellarNode(
      this.title, this.text, this.rewardSlot, this.motionCue, this.choices);
  final String title;
  final String text;
  final int rewardSlot;
  // A semantic cue, not a Rokoko animation or a guarantee of speech playback.
  final String motionCue;
  final List<StellarChoice> choices;
}

const stellarCrystalNodes = <String, StellarNode>{
  'welcome': StellarNode(
      'Das Tor der Sterneninsel',
      'Hallo, Entdecker! Drei Sternenkristalle bringen unser Wissensportal wieder zum Leuchten. Wir finden sie gemeinsam.',
      0,
      'welcome_wave',
      <StellarChoice>[StellarChoice('Zum Portal', 'first')]),
  'first': StellarNode(
      'Der erste Kristall',
      'Auf dem Tor leuchten 18 Sterne. Sieben weitere kommen dazu. Wie viele Sterne leuchten jetzt insgesamt?',
      0,
      'explain', <StellarChoice>[
    StellarChoice('24 Sterne', 'first_hint_a'),
    StellarChoice('25 Sterne', 'first_success'),
    StellarChoice('11 Sterne', 'first_hint_b')
  ]),
  'first_hint_a': StellarNode(
      'Ein Schritt bis 20',
      'Du bist nah dran! Von 18 bis 20 sind es zwei. Von den sieben neuen Sternen bleiben dann noch fünf übrig. Rechne 20 + 5.',
      0,
      'encourage',
      <StellarChoice>[StellarChoice('Noch einmal versuchen', 'first')]),
  'first_hint_b': StellarNode(
      'Plus bedeutet mehr',
      'Es kommen sieben Sterne dazu. Darum wird die Zahl größer, nicht kleiner. Nimm zuerst zwei, um auf 20 zu kommen, und dann die übrigen fünf.',
      0,
      'explain',
      <StellarChoice>[StellarChoice('Noch einmal versuchen', 'first')]),
  'first_success': StellarNode(
      'Kristall des Rechnens',
      '25 ist richtig! 18 + 2 = 20 und 20 + 5 = 25. Du hast den ersten Kristall entdeckt.',
      1,
      'celebrate',
      <StellarChoice>[StellarChoice('Weiter zum Wegweiser', 'choose')]),
  'choose': StellarNode(
      'Wähle dein Abenteuer',
      'Vor uns liegen die Brücke der Zahlen und der Wald der Geschichten. Welchen Weg möchtest du entdecken?',
      0,
      'point', <StellarChoice>[
    StellarChoice('Brücke der Zahlen', 'math'),
    StellarChoice('Wald der Geschichten', 'read')
  ]),
  'math': StellarNode(
      'Brücke der Zahlen',
      'Vier kleine Boote transportieren jeweils drei Kristalle. Wie viele Kristalle tragen alle Boote zusammen?',
      0,
      'explain', <StellarChoice>[
    StellarChoice('7', 'math_hint'),
    StellarChoice('16', 'math_hint2'),
    StellarChoice('12', 'math_success')
  ]),
  'math_hint': StellarNode(
      'Gleiche Gruppen',
      'Vier Boote mit je drei Kristallen bedeutet viermal die Drei: 3 + 3 + 3 + 3. Zähle die Gruppen zusammen.',
      0,
      'explain',
      <StellarChoice>[StellarChoice('Ich versuche es', 'math')]),
  'math_hint2': StellarNode(
      'Genau hinsehen',
      'Es gibt vier Boote, aber auf jedem liegen drei Kristalle, nicht vier. Zähle vier Gruppen mit je drei.',
      0,
      'encourage',
      <StellarChoice>[StellarChoice('Ich versuche es', 'math')]),
  'math_success': StellarNode(
      'Kristall der Gruppen',
      'Richtig, viermal drei ist zwölf! Du hast den zweiten Kristall. Jetzt folgt das letzte Tor.',
      2,
      'celebrate',
      <StellarChoice>[StellarChoice('Zum letzten Tor', 'final_question')]),
  'read': StellarNode(
      'Wald der Geschichten',
      'Lies: „Mira legt ihren roten Schal auf die Bank. Als es kalt wird, holt sie ihn wieder.“ Was holt Mira?',
      0,
      'listen', <StellarChoice>[
    StellarChoice('Den roten Schal', 'read_success'),
    StellarChoice('Die Bank', 'read_hint'),
    StellarChoice('Einen blauen Hut', 'read_hint2')
  ]),
  'read_hint': StellarNode(
      'Auf das Wort achten',
      '„Ihn“ bezieht sich hier auf den Schal. Die Bank ist nur der Ort, an dem er liegt. Lies den ersten Satz noch einmal.',
      0,
      'explain',
      <StellarChoice>[StellarChoice('Noch einmal lesen', 'read')]),
  'read_hint2': StellarNode(
      'Spurensuche im Satz',
      'Im Text steht kein blauer Hut. Suche den Gegenstand und seine Farbe im ersten Satz.',
      0,
      'encourage',
      <StellarChoice>[StellarChoice('Noch einmal lesen', 'read')]),
  'read_success': StellarNode(
      'Kristall des Lesens',
      'Genau, Mira holt ihren roten Schal. Du hast die richtige Information im Text gefunden! Der zweite Kristall leuchtet.',
      2,
      'celebrate',
      <StellarChoice>[StellarChoice('Zum letzten Tor', 'final_question')]),
  'final_question': StellarNode(
      'Das letzte Tor',
      'Im Portal liegen 20 Kristallstücke. Acht werden für den nächsten Weg gebraucht. Wie viele bleiben zurück?',
      0,
      'explain', <StellarChoice>[
    StellarChoice('28', 'final_hint_a'),
    StellarChoice('12', 'final_success'),
    StellarChoice('8', 'final_hint_b')
  ]),
  'final_hint_a': StellarNode(
      'Wegnehmen statt dazuzählen',
      'Acht werden weggenommen. Rechne deshalb 20 minus 8. Du kannst erst 10 wegnehmen und dann 2 zurückgeben.',
      0,
      'encourage', <StellarChoice>[
    StellarChoice('Noch einmal versuchen', 'final_question')
  ]),
  'final_hint_b': StellarNode(
      'Was bleibt?',
      'Die acht Kristallstücke gehen mit uns. Gefragt ist die Menge, die zurückbleibt. Von 20 ziehen wir 8 ab.',
      0,
      'explain', <StellarChoice>[
    StellarChoice('Noch einmal versuchen', 'final_question')
  ]),
  'final_success': StellarNode(
      'Das Portal erwacht',
      '12 ist richtig! Du hast alle drei Kristalle gesammelt. Das Portal leuchtet, weil du aufmerksam geblieben bist.',
      3,
      'celebrate',
      <StellarChoice>[StellarChoice('Abenteuer abschließen', 'end')]),
  'end': StellarNode(
      'Du hast es geschafft!',
      'Du hast gerechnet, nachgedacht und deinen eigenen Weg gewählt. Fehler durften dir beim Lernen helfen. Bis zum nächsten Abenteuer!',
      0,
      'farewell', <StellarChoice>[]),
};

const _stellarGradeThreeOverrides = <String, StellarNode>{
  'first': StellarNode(
      'Der erste Kristall',
      'Auf dem Tor leuchten 186 Sterne. 47 weitere kommen dazu. Wie viele Sterne leuchten insgesamt?',
      0,
      'explain', <StellarChoice>[
    StellarChoice('233 Sterne', 'first_success'),
    StellarChoice('223 Sterne', 'first_hint_a'),
    StellarChoice('139 Sterne', 'first_hint_b')
  ]),
  'first_hint_a': StellarNode(
      'Zehner richtig bündeln',
      'Zerlege die 47 in 14 und 33. Mit 186 + 14 erreichst du 200. Addiere jetzt die übrigen 33.',
      0,
      'encourage',
      <StellarChoice>[StellarChoice('Noch einmal versuchen', 'first')]),
  'first_hint_b': StellarNode(
      'Dazu statt weg',
      '139 ist das Ergebnis von 186 minus 47. Die Sterne kommen aber dazu. Rechne 186 plus 47.',
      0,
      'explain',
      <StellarChoice>[StellarChoice('Noch einmal versuchen', 'first')]),
  'first_success': StellarNode(
      'Kristall des Rechnens',
      '233 ist richtig! 186 + 14 = 200 und 200 + 33 = 233. Der erste Kristall leuchtet.',
      1,
      'celebrate',
      <StellarChoice>[StellarChoice('Weiter zum Wegweiser', 'choose')]),
  'math': StellarNode(
      'Brücke der Zahlen',
      'Sechs Boote transportieren jeweils acht Kristalle. Wie viele Kristalle tragen alle Boote zusammen?',
      0,
      'explain', <StellarChoice>[
    StellarChoice('14', 'math_hint'),
    StellarChoice('48', 'math_success'),
    StellarChoice('36', 'math_hint2')
  ]),
  'math_hint': StellarNode(
      'Gleiche Gruppen',
      'Sechs und acht zu addieren ergibt 14. Es sind aber sechs gleich große Gruppen mit je acht. Rechne 6 mal 8.',
      0,
      'explain',
      <StellarChoice>[StellarChoice('Ich versuche es', 'math')]),
  'math_hint2': StellarNode(
      'Achte auf die Gruppengröße',
      '36 wäre 6 mal 6. Jedes Boot trägt acht Kristalle. Zähle sechs Achtergruppen.',
      0,
      'encourage',
      <StellarChoice>[StellarChoice('Ich versuche es', 'math')]),
  'math_success': StellarNode(
      'Kristall der Gruppen',
      'Richtig, 6 mal 8 ist 48! Du hast den zweiten Kristall. Jetzt folgt das letzte Tor.',
      2,
      'celebrate',
      <StellarChoice>[StellarChoice('Zum letzten Tor', 'final_question')]),
  'read': StellarNode(
      'Wald der Geschichten',
      'Lies: „Mira sieht dunkle Wolken. Sie steckt ihren Regenschirm ein, obwohl es noch trocken ist.“ Warum nimmt Mira den Schirm mit?',
      0,
      'listen', <StellarChoice>[
    StellarChoice('Weil sie friert', 'read_hint'),
    StellarChoice('Weil sie Regen erwartet', 'read_success'),
    StellarChoice('Weil es schon stark regnet', 'read_hint2')
  ]),
  'read_hint': StellarNode(
      'Hinweise verbinden',
      'Im Text steht nichts von Kälte. Dunkle Wolken können ankündigen, dass bald Regen kommt.',
      0,
      'explain',
      <StellarChoice>[StellarChoice('Noch einmal lesen', 'read')]),
  'read_hint2': StellarNode(
      'Auf die Zeit achten',
      'Es ist ausdrücklich noch trocken. Mira bereitet sich auf etwas vor, das später passieren könnte.',
      0,
      'encourage',
      <StellarChoice>[StellarChoice('Noch einmal lesen', 'read')]),
  'read_success': StellarNode(
      'Kristall des Lesens',
      'Genau! Mira erwartet Regen. Du hast aus den Hinweisen im Text die richtige Schlussfolgerung gezogen.',
      2,
      'celebrate',
      <StellarChoice>[StellarChoice('Zum letzten Tor', 'final_question')]),
  'final_question': StellarNode(
      'Das letzte Tor',
      'Im Portal liegen 320 Kristallstücke. 85 werden für den nächsten Weg gebraucht. Wie viele bleiben zurück?',
      0,
      'explain', <StellarChoice>[
    StellarChoice('405', 'final_hint_a'),
    StellarChoice('85', 'final_hint_b'),
    StellarChoice('235', 'final_success')
  ]),
  'final_hint_a': StellarNode(
      'Wegnehmen statt dazuzählen',
      '85 werden weggenommen. Ziehe zuerst 80 von 320 ab und dann noch 5.',
      0,
      'encourage', <StellarChoice>[
    StellarChoice('Noch einmal versuchen', 'final_question')
  ]),
  'final_hint_b': StellarNode(
      'Was bleibt?',
      '85 werden mitgenommen. Gefragt ist der Rest. Rechne 320 minus 85.',
      0,
      'explain', <StellarChoice>[
    StellarChoice('Noch einmal versuchen', 'final_question')
  ]),
  'final_success': StellarNode(
      'Das Portal erwacht',
      '235 ist richtig! 320 minus 80 sind 240, minus 5 sind 235. Alle drei Kristalle leuchten.',
      3,
      'celebrate',
      <StellarChoice>[StellarChoice('Abenteuer abschließen', 'end')]),
};

const _stellarGradeFourOverrides = <String, StellarNode>{
  'first': StellarNode(
      'Der erste Kristall',
      'Auf dem Tor leuchten 1 875 Sterne. 348 weitere kommen dazu. Wie viele Sterne leuchten insgesamt?',
      0,
      'explain', <StellarChoice>[
    StellarChoice('1 527 Sterne', 'first_hint_b'),
    StellarChoice('2 123 Sterne', 'first_hint_a'),
    StellarChoice('2 223 Sterne', 'first_success')
  ]),
  'first_hint_a': StellarNode(
      'Der Hunderterübergang',
      'Von 1 875 bis 2 000 fehlen 125. Zerlege 348 in 125 und den Rest. Addiere diesen Rest zu 2 000.',
      0,
      'encourage',
      <StellarChoice>[StellarChoice('Noch einmal versuchen', 'first')]),
  'first_hint_b': StellarNode(
      'Dazu statt weg',
      '1 527 entsteht beim Subtrahieren von 348. Es kommen Sterne hinzu, also rechne mit Plus.',
      0,
      'explain',
      <StellarChoice>[StellarChoice('Noch einmal versuchen', 'first')]),
  'first_success': StellarNode(
      'Kristall des Rechnens',
      '2 223 ist richtig! 1 875 + 125 = 2 000. Von 348 bleiben 223 übrig. Damit sind es 2 223 Sterne.',
      1,
      'celebrate',
      <StellarChoice>[StellarChoice('Weiter zum Wegweiser', 'choose')]),
  'math': StellarNode(
      'Brücke der Zahlen',
      'Zwölf Kisten enthalten jeweils 24 Kristalle. Wie viele Kristalle sind insgesamt in den Kisten?',
      0,
      'explain', <StellarChoice>[
    StellarChoice('288', 'math_success'),
    StellarChoice('36', 'math_hint'),
    StellarChoice('144', 'math_hint2')
  ]),
  'math_hint': StellarNode(
      'Multiplizieren statt addieren',
      '12 + 24 zählt nicht alle Kisten. Zerlege zwölf Kisten in zehn Kisten und zwei Kisten. Beide Gruppen enthalten je 24 pro Kiste.',
      0,
      'explain',
      <StellarChoice>[StellarChoice('Ich versuche es', 'math')]),
  'math_hint2': StellarNode(
      'Gruppen nicht verwechseln',
      '144 ist 12 mal 12. Pro Kiste sind es jedoch 24. Berechne 10 mal 24 und 2 mal 24 und addiere.',
      0,
      'encourage',
      <StellarChoice>[StellarChoice('Ich versuche es', 'math')]),
  'math_success': StellarNode(
      'Kristall der Gruppen',
      '288 ist richtig! 10 mal 24 sind 240, 2 mal 24 sind 48. Zusammen sind es 288 Kristalle.',
      2,
      'celebrate',
      <StellarChoice>[StellarChoice('Zum letzten Tor', 'final_question')]),
  'read': StellarNode(
      'Wald der Geschichten',
      'Lies: „Mira findet vor dem Tor nasse Fußspuren. Der Wächter erklärt, dass heute niemand durch den Garten kam. Mira entdeckt jedoch eine kleine Lücke im Zaun.“ Welche Erklärung passt am besten zu den Hinweisen?',
      0,
      'listen', <StellarChoice>[
    StellarChoice(
        'Die Fußspuren beweisen, dass es geschneit hat', 'read_hint2'),
    StellarChoice(
        'Jemand könnte durch die Zaunlücke gekommen sein', 'read_success'),
    StellarChoice('Der Wächter hat sicher gelogen', 'read_hint')
  ]),
  'read_hint': StellarNode(
      'Vermutung oder Beweis?',
      'Ob der Wächter gelogen hat, wissen wir nicht. Die Lücke im Zaun ist ein Hinweis auf einen möglichen anderen Weg.',
      0,
      'explain',
      <StellarChoice>[StellarChoice('Noch einmal lesen', 'read')]),
  'read_hint2': StellarNode(
      'Bei den Hinweisen bleiben',
      'Nasse Spuren allein beweisen keinen Schnee. Welche Information erklärt einen möglichen Weg zum Tor?',
      0,
      'encourage',
      <StellarChoice>[StellarChoice('Noch einmal lesen', 'read')]),
  'read_success': StellarNode(
      'Kristall des Lesens',
      'Genau. Die Zaunlücke liefert eine plausible Erklärung, ohne dass wir sie als bewiesen ausgeben. Der zweite Kristall leuchtet.',
      2,
      'celebrate',
      <StellarChoice>[StellarChoice('Zum letzten Tor', 'final_question')]),
  'final_question': StellarNode(
      'Das letzte Tor',
      'Im Portal liegen 1 500 Kristallstücke. 675 werden für den nächsten Weg gebraucht. Wie viele bleiben zurück?',
      0,
      'explain', <StellarChoice>[
    StellarChoice('825', 'final_success'),
    StellarChoice('2 175', 'final_hint_a'),
    StellarChoice('675', 'final_hint_b')
  ]),
  'final_hint_a': StellarNode(
      'In Schritten subtrahieren',
      'Es werden Stücke weggenommen. Ziehe zuerst 600 von 1 500 ab und danach die übrigen 75.',
      0,
      'encourage', <StellarChoice>[
    StellarChoice('Noch einmal versuchen', 'final_question')
  ]),
  'final_hint_b': StellarNode(
      'Die Frage genau lesen',
      '675 ist die Anzahl, die mitgenommen wird. Gesucht ist der verbleibende Rest: 1 500 minus 675.',
      0,
      'explain', <StellarChoice>[
    StellarChoice('Noch einmal versuchen', 'final_question')
  ]),
  'final_success': StellarNode(
      'Das Portal erwacht',
      '825 ist richtig! 1 500 minus 600 sind 900, minus 75 sind 825. Alle drei Kristalle leuchten.',
      3,
      'celebrate',
      <StellarChoice>[StellarChoice('Abenteuer abschließen', 'end')]),
};

final _stellarGradeThree = Map<String, StellarNode>.unmodifiable({
  ...stellarCrystalNodes,
  ..._stellarGradeThreeOverrides,
});
final _stellarGradeFour = Map<String, StellarNode>.unmodifiable({
  ...stellarCrystalNodes,
  ..._stellarGradeFourOverrides,
});

/// Shared story topology; only grade-appropriate content and answer order differ.
Map<String, StellarNode> stellarCrystalNodesForGrade(int grade) {
  switch (grade.clamp(2, 4)) {
    case 3:
      return _stellarGradeThree;
    case 4:
      return _stellarGradeFour;
    default:
      return stellarCrystalNodes;
  }
}

/// Describes one local mission that uses the shared [StellarNode] model.
/// Added by Lumo B (B08) so further missions reuse this graph contract
/// instead of introducing a second, incompatible quest system.
class StellarMission {
  const StellarMission({
    required this.id,
    required this.title,
    required this.place,
    required this.nodesForGrade,
    this.startId = 'welcome',
    this.endId = 'end',
    this.crystalCount = 3,
  });

  /// Stable mission id, used for keys and the graph handoff export.
  final String id;
  final String title;

  /// Upper-case location label shown in the progress card header.
  final String place;
  final Map<String, StellarNode> Function(int grade) nodesForGrade;
  final String startId;
  final String endId;
  final int crystalCount;
}

/// The original #580 mission. Its behaviour is unchanged.
const stellarCrystalMission = StellarMission(
  id: 'sternenkristalle',
  title: 'Die Sternenkristalle',
  place: 'STERNENINSEL',
  nodesForGrade: stellarCrystalNodesForGrade,
);

/// A single in-memory mission. Crystals are not profile-wide stars or XP.
class StellarCrystalSession {
  StellarCrystalSession({int grade = 2, this.mission = stellarCrystalMission})
      : grade = grade.clamp(2, 4).toInt(),
        _nodes = mission.nodesForGrade(grade.clamp(2, 4).toInt()) {
    _nodeId = mission.startId;
  }

  final int grade;
  final StellarMission mission;
  final Map<String, StellarNode> _nodes;
  late String _nodeId;
  int _revision = 0;
  final Set<int> _crystals = <int>{};
  bool _errorHelp = false;

  String get nodeId => _nodeId;

  /// true, wenn der aktuelle Knoten nach einer falschen Antwort erreicht
  /// wurde (Fehlerhilfe): eine Nachbarantwort hätte einen Kristall gebracht,
  /// diese nicht. Unabhängig vom Graph-Cue des Hilfeknotens.
  bool get showingErrorHelp => _errorHelp;
  int get revision => _revision;
  StellarNode get node => _nodes[_nodeId]!;
  int get crystals => _crystals.length;
  Set<int> get crystalSlots => Set<int>.unmodifiable(_crystals);
  bool hasCrystal(int slot) => _crystals.contains(slot);
  bool get completed =>
      _nodeId == mission.endId && crystals == mission.crystalCount;

  /// Restores only states that can actually be reached through this mission.
  static StellarCrystalSession? restore({
    required int grade,
    required StellarMission mission,
    required String nodeId,
    required Iterable<int> crystals,
    required bool showingErrorHelp,
  }) {
    final slots = crystals.toList(growable: false);
    final saved = slots.toSet();
    if (saved.length != slots.length) return null;
    final session = StellarCrystalSession(grade: grade, mission: mission);
    if (!session._canReachState(nodeId, saved, showingErrorHelp)) return null;
    session._nodeId = nodeId;
    session._crystals.addAll(saved);
    session._errorHelp = showingErrorHelp;
    return session;
  }

  bool _canReachState(
      String targetId, Set<int> targetCrystals, bool targetErrorHelp) {
    final queue = <({String nodeId, Set<int> crystals, bool errorHelp})>[
      (nodeId: mission.startId, crystals: <int>{}, errorHelp: false),
    ];
    final visited = <String>{};
    for (var cursor = 0; cursor < queue.length; cursor++) {
      final state = queue[cursor];
      final slots = state.crystals.toList()..sort();
      final key = '${state.nodeId}|${slots.join(',')}|${state.errorHelp}';
      if (!visited.add(key)) continue;
      if (state.nodeId == targetId &&
          state.crystals.length == targetCrystals.length &&
          state.crystals.containsAll(targetCrystals) &&
          state.errorHelp == targetErrorHelp) {
        return true;
      }
      final current = _nodes[state.nodeId];
      if (current == null) continue;
      for (final choice in current.choices) {
        final next = _nodes[choice.target];
        if (next == null ||
            next.rewardSlot < 0 ||
            next.rewardSlot > mission.crystalCount) {
          continue;
        }
        final nextCrystals = Set<int>.of(state.crystals);
        if (next.rewardSlot > 0) nextCrystals.add(next.rewardSlot);
        if (choice.target == mission.endId &&
            nextCrystals.length != mission.crystalCount) {
          continue;
        }
        final errorHelp = next.rewardSlot == 0 &&
            current.choices.any((c) => (_nodes[c.target]?.rewardSlot ?? 0) > 0);
        queue.add((
          nodeId: choice.target,
          crystals: nextCrystals,
          errorHelp: errorHelp,
        ));
      }
    }
    return false;
  }

  /// Rejects stale taps, invalid choices and duplicate transitions.
  bool choose(int expectedRevision, int choiceIndex) {
    if (expectedRevision != _revision ||
        choiceIndex < 0 ||
        choiceIndex >= node.choices.length) return false;
    final target = node.choices[choiceIndex].target;
    final next = _nodes[target];
    if (next == null) return false;
    if (target == mission.endId && crystals != mission.crystalCount) {
      return false;
    }
    _errorHelp = next.rewardSlot == 0 &&
        node.choices.any((c) => (_nodes[c.target]?.rewardSlot ?? 0) > 0);
    _nodeId = target;
    if (next.rewardSlot > 0) _crystals.add(next.rewardSlot);
    _revision++;
    return true;
  }

  void restart() {
    _nodeId = mission.startId;
    _errorHelp = false;
    _crystals.clear();
    _revision++;
  }
}
