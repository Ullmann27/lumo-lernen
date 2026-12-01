// Local narrative contract. No remote services or executable imported scripts.
class StellarChoice {
  const StellarChoice(this.label, this.target);
  final String label;
  final String target;
}

class StellarNode {
  const StellarNode(this.title, this.text, this.rewardSlot, this.motionCue, this.choices);
  final String title;
  final String text;
  final int rewardSlot;
  // A semantic cue, not a Rokoko animation or a guarantee of speech playback.
  final String motionCue;
  final List<StellarChoice> choices;
}

const stellarCrystalNodes = <String, StellarNode>{
  'welcome': StellarNode('Das Tor der Sterneninsel', 'Hallo, Entdecker! Drei Sternenkristalle bringen unser Wissensportal wieder zum Leuchten. Wir finden sie gemeinsam.', 0, 'welcome_wave', <StellarChoice>[StellarChoice('Zum Portal', 'first')]),
  'first': StellarNode('Der erste Kristall', 'Auf dem Tor leuchten 18 Sterne. Sieben weitere kommen dazu. Wie viele Sterne leuchten jetzt insgesamt?', 0, 'explain', <StellarChoice>[StellarChoice('24 Sterne', 'first_hint_a'), StellarChoice('25 Sterne', 'first_success'), StellarChoice('11 Sterne', 'first_hint_b')]),
  'first_hint_a': StellarNode('Ein Schritt bis 20', 'Du bist nah dran! Von 18 bis 20 sind es zwei. Von den sieben neuen Sternen bleiben dann noch fünf übrig. Rechne 20 + 5.', 0, 'encourage', <StellarChoice>[StellarChoice('Noch einmal versuchen', 'first')]),
  'first_hint_b': StellarNode('Plus bedeutet mehr', 'Es kommen sieben Sterne dazu. Darum wird die Zahl größer, nicht kleiner. Nimm zuerst zwei, um auf 20 zu kommen, und dann die übrigen fünf.', 0, 'explain', <StellarChoice>[StellarChoice('Noch einmal versuchen', 'first')]),
  'first_success': StellarNode('Kristall des Rechnens', '25 ist richtig! 18 + 2 = 20 und 20 + 5 = 25. Du hast den ersten Kristall entdeckt.', 1, 'celebrate', <StellarChoice>[StellarChoice('Weiter zum Wegweiser', 'choose')]),
  'choose': StellarNode('Wähle dein Abenteuer', 'Vor uns liegen die Brücke der Zahlen und der Wald der Geschichten. Welchen Weg möchtest du zuerst entdecken?', 0, 'point', <StellarChoice>[StellarChoice('Brücke der Zahlen', 'math'), StellarChoice('Wald der Geschichten', 'read')]),
  'math': StellarNode('Brücke der Zahlen', 'Vier kleine Boote transportieren jeweils drei Kristalle. Wie viele Kristalle tragen alle Boote zusammen?', 0, 'explain', <StellarChoice>[StellarChoice('7', 'math_hint'), StellarChoice('16', 'math_hint2'), StellarChoice('12', 'math_success')]),
  'math_hint': StellarNode('Gleiche Gruppen', 'Vier Boote mit je drei Kristallen bedeutet viermal die Drei: 3 + 3 + 3 + 3. Zähle die Gruppen zusammen.', 0, 'explain', <StellarChoice>[StellarChoice('Ich versuche es', 'math')]),
  'math_hint2': StellarNode('Genau hinsehen', 'Es gibt vier Boote, aber auf jedem liegen drei Kristalle, nicht vier. Zähle vier Gruppen mit je drei.', 0, 'encourage', <StellarChoice>[StellarChoice('Ich versuche es', 'math')]),
  'math_success': StellarNode('Kristall der Gruppen', 'Richtig, viermal drei ist zwölf! Du hast den zweiten Kristall. Jetzt folgt das letzte Tor.', 2, 'celebrate', <StellarChoice>[StellarChoice('Zum letzten Tor', 'final_question')]),
  'read': StellarNode('Wald der Geschichten', 'Lies: „Mira legt ihren roten Schal auf die Bank. Als es kalt wird, holt sie ihn wieder.“ Was holt Mira?', 0, 'listen', <StellarChoice>[StellarChoice('Den roten Schal', 'read_success'), StellarChoice('Die Bank', 'read_hint'), StellarChoice('Einen blauen Hut', 'read_hint2')]),
  'read_hint': StellarNode('Auf das Wort achten', '„Ihn“ bezieht sich hier auf den Schal. Die Bank ist nur der Ort, an dem er liegt. Lies den ersten Satz noch einmal.', 0, 'explain', <StellarChoice>[StellarChoice('Noch einmal lesen', 'read')]),
  'read_hint2': StellarNode('Spurensuche im Satz', 'Im Text steht kein blauer Hut. Suche den Gegenstand und seine Farbe im ersten Satz.', 0, 'encourage', <StellarChoice>[StellarChoice('Noch einmal lesen', 'read')]),
  'read_success': StellarNode('Kristall des Lesens', 'Genau, Mira holt ihren roten Schal. Du hast die richtige Information im Text gefunden! Der zweite Kristall leuchtet.', 2, 'celebrate', <StellarChoice>[StellarChoice('Zum letzten Tor', 'final_question')]),
  'final_question': StellarNode('Das letzte Tor', 'Im Portal liegen 20 Kristallstücke. Acht werden für den nächsten Weg gebraucht. Wie viele bleiben zurück?', 0, 'explain', <StellarChoice>[StellarChoice('28', 'final_hint_a'), StellarChoice('12', 'final_success'), StellarChoice('8', 'final_hint_b')]),
  'final_hint_a': StellarNode('Wegnehmen statt dazuzählen', 'Acht werden weggenommen. Rechne deshalb 20 minus 8. Du kannst erst 10 wegnehmen und dann 2 zurückgeben.', 0, 'encourage', <StellarChoice>[StellarChoice('Noch einmal versuchen', 'final_question')]),
  'final_hint_b': StellarNode('Was bleibt?', 'Die acht Kristallstücke gehen mit uns. Gefragt ist die Menge, die zurückbleibt. Von 20 ziehen wir 8 ab.', 0, 'explain', <StellarChoice>[StellarChoice('Noch einmal versuchen', 'final_question')]),
  'final_success': StellarNode('Das Portal erwacht', '12 ist richtig! Du hast alle drei Kristalle gesammelt. Das Portal leuchtet, weil du aufmerksam geblieben bist.', 3, 'celebrate', <StellarChoice>[StellarChoice('Abenteuer abschließen', 'end')]),
  'end': StellarNode('Du hast es geschafft!', 'Du hast gerechnet, nachgedacht und deinen eigenen Weg gewählt. Fehler durften dir beim Lernen helfen. Bis zum nächsten Abenteuer!', 0, 'farewell', <StellarChoice>[]),
};

/// A single in-memory mission. Crystals are not profile-wide stars or XP.
class StellarCrystalSession {
  String _nodeId = 'welcome';
  int _revision = 0;
  final Set<int> _crystals = <int>{};

  String get nodeId => _nodeId;
  int get revision => _revision;
  StellarNode get node => stellarCrystalNodes[_nodeId]!;
  int get crystals => _crystals.length;
  bool hasCrystal(int slot) => _crystals.contains(slot);
  bool get completed => _nodeId == 'end' && crystals == 3;

  /// Rejects stale taps, invalid choices and duplicate transitions.
  bool choose(int expectedRevision, int choiceIndex) {
    if (expectedRevision != _revision || choiceIndex < 0 ||
        choiceIndex >= node.choices.length) return false;
    final target = node.choices[choiceIndex].target;
    final next = stellarCrystalNodes[target];
    if (next == null) return false;
    if (target == 'end' && crystals != 3) return false;
    _nodeId = target;
    if (next.rewardSlot > 0) _crystals.add(next.rewardSlot);
    _revision++;
    return true;
  }

  void restart() {
    _nodeId = 'welcome';
    _crystals.clear();
    _revision++;
  }
}
