// B08 (Lumo B, 01.12.2026): zweite Mission im BESTEHENDEN #580-Datenmodell
// (StellarNode/StellarChoice/StellarMission). Kein Articy-Import: Der Graph
// ist ein validierter Übergabekandidat für articy:draft X (stabile Knoten-IDs).
// Lokal, ohne Netzwerk, ohne Profil-/XP-Änderung; Kristalle gelten nur hier.
import 'stellar_crystal_graph.dart';

const stellarObservatoryNodes = <String, StellarNode>{
  'welcome': StellarNode('Das Sternenobservatorium', 'Willkommen zurück, Entdecker! Das Fernrohr der Sterneninsel ist dunkel geworden. Drei Himmelskristalle bringen es wieder zum Leuchten. Hilfst du mir?', 0, 'welcome_wave', <StellarChoice>[StellarChoice('Ins Observatorium', 'first')]),
  'first': StellarNode('Die Sternenfolge', 'Am Himmel leuchten Sterne in einer Reihe: 3, 6, 9, 12. Welche Zahl kommt als Nächstes?', 0, 'explain', <StellarChoice>[StellarChoice('13', 'first_hint_a'), StellarChoice('15', 'first_success'), StellarChoice('18', 'first_hint_b')]),
  'first_hint_a': StellarNode('Den Sprung finden', 'Schau, wie groß jeder Sprung ist: Von 3 zu 6 sind es drei. Die Reihe wächst immer um drei, nicht um eins.', 0, 'encourage', <StellarChoice>[StellarChoice('Noch einmal versuchen', 'first')]),
  'first_hint_b': StellarNode('Ein Stern zu weit', '18 kommt erst später. Gefragt ist die Zahl direkt nach 12. Rechne 12 + 3.', 0, 'explain', <StellarChoice>[StellarChoice('Noch einmal versuchen', 'first')]),
  'first_success': StellarNode('Kristall der Muster', '15 ist richtig! Die Reihe wächst immer um drei. Der erste Himmelskristall leuchtet.', 1, 'celebrate', <StellarChoice>[StellarChoice('Weiter zur Kuppel', 'choose')]),
  'choose': StellarNode('Zwei Wege in der Kuppel', 'In der Kuppel stehen das Fernrohr der Formen und die Uhr der Sterne. Wohin möchtest du zuerst schauen?', 0, 'point', <StellarChoice>[StellarChoice('Fernrohr der Formen', 'shape'), StellarChoice('Uhr der Sterne', 'time')]),
  'shape': StellarNode('Fernrohr der Formen', 'Ein Sternbild hat vier Ecken, vier gleich lange Seiten und vier rechte Winkel. Welche Form ist das?', 0, 'explain', <StellarChoice>[StellarChoice('Ein Dreieck', 'shape_hint'), StellarChoice('Ein Kreis', 'shape_hint2'), StellarChoice('Ein Quadrat', 'shape_success')]),
  'shape_hint': StellarNode('Ecken zählen', 'Ein Dreieck hat nur drei Ecken. Unser Sternbild hat vier Ecken. Welche Form hat vier gleich lange Seiten?', 0, 'encourage', <StellarChoice>[StellarChoice('Ich schaue noch einmal', 'shape')]),
  'shape_hint2': StellarNode('Ecken oder rund?', 'Ein Kreis ist rund und hat gar keine Ecken. Das Sternbild hat aber vier Ecken.', 0, 'explain', <StellarChoice>[StellarChoice('Ich schaue noch einmal', 'shape')]),
  'shape_success': StellarNode('Kristall der Formen', 'Genau, ein Quadrat! Vier gleich lange Seiten und vier rechte Winkel. Der zweite Himmelskristall leuchtet.', 2, 'celebrate', <StellarChoice>[StellarChoice('Zum Himmelstor', 'final_question')]),
  'time': StellarNode('Uhr der Sterne', 'Die Sternschnuppen-Show beginnt um 7 Uhr und dauert eine halbe Stunde. Wann ist sie vorbei?', 0, 'explain', <StellarChoice>[StellarChoice('Um halb 8', 'time_success'), StellarChoice('Um 8 Uhr', 'time_hint'), StellarChoice('Um halb 7', 'time_hint2')]),
  'time_hint': StellarNode('Halbe oder ganze Stunde?', 'Eine halbe Stunde sind 30 Minuten. Um 8 Uhr wäre schon eine ganze Stunde vergangen.', 0, 'encourage', <StellarChoice>[StellarChoice('Ich schaue noch einmal', 'time')]),
  'time_hint2': StellarNode('Vorher oder nachher?', 'Halb 7 ist noch vor 7 Uhr. Die Show endet später, als sie beginnt.', 0, 'explain', <StellarChoice>[StellarChoice('Ich schaue noch einmal', 'time')]),
  'time_success': StellarNode('Kristall der Zeit', 'Richtig! 7 Uhr und 30 Minuten ist halb 8. Der zweite Himmelskristall leuchtet.', 2, 'celebrate', <StellarChoice>[StellarChoice('Zum Himmelstor', 'final_question')]),
  'final_question': StellarNode('Das Himmelstor', 'Im Sternenbuch steht: Der blaue Stern ist größer als der rote. Der rote Stern ist größer als der gelbe. Welcher Stern ist am kleinsten?', 0, 'think', <StellarChoice>[StellarChoice('Der blaue Stern', 'final_hint_a'), StellarChoice('Der gelbe Stern', 'final_success'), StellarChoice('Der rote Stern', 'final_hint_b')]),
  'final_hint_a': StellarNode('Der Größte von allen', 'Der blaue Stern ist größer als der rote, und der rote ist größer als der gelbe. Der blaue ist also sogar der größte.', 0, 'encourage', <StellarChoice>[StellarChoice('Noch einmal überlegen', 'final_question')]),
  'final_hint_b': StellarNode('Noch einer ist kleiner', 'Der rote Stern ist größer als ein anderer Stern. Welcher Stern ist noch kleiner als der rote?', 0, 'explain', <StellarChoice>[StellarChoice('Noch einmal überlegen', 'final_question')]),
  'final_success': StellarNode('Das Fernrohr leuchtet', 'Der gelbe Stern ist am kleinsten! Du hast die Hinweise klug verbunden. Alle drei Himmelskristalle leuchten.', 3, 'celebrate', <StellarChoice>[StellarChoice('Mission abschließen', 'end')]),
  'end': StellarNode('Der Himmel ist klar!', 'Du hast Muster erkannt, genau hingeschaut und logisch gedacht. Fehler haben dir beim Lernen geholfen. Bis zum nächsten Abenteuer!', 0, 'farewell', <StellarChoice>[]),
};

const _observatoryGradeThreeOverrides = <String, StellarNode>{
  'first': StellarNode('Die Sternenfolge', 'Am Himmel leuchten Sterne in einer Reihe: 7, 14, 21, 28. Welche Zahl kommt als Nächstes?', 0, 'explain', <StellarChoice>[StellarChoice('35', 'first_success'), StellarChoice('32', 'first_hint_a'), StellarChoice('42', 'first_hint_b')]),
  'first_hint_a': StellarNode('Den Sprung finden', 'Von 7 zu 14 sind es sieben. Die Reihe wächst immer um sieben, nicht um vier.', 0, 'encourage', <StellarChoice>[StellarChoice('Noch einmal versuchen', 'first')]),
  'first_hint_b': StellarNode('Ein Stern zu weit', '42 kommt erst nach 35. Gefragt ist die Zahl direkt nach 28. Rechne 28 + 7.', 0, 'explain', <StellarChoice>[StellarChoice('Noch einmal versuchen', 'first')]),
  'first_success': StellarNode('Kristall der Muster', '35 ist richtig! Das ist die Siebenerreihe. Der erste Himmelskristall leuchtet.', 1, 'celebrate', <StellarChoice>[StellarChoice('Weiter zur Kuppel', 'choose')]),
  'shape': StellarNode('Fernrohr der Formen', 'Das Fenster der Kuppel ist ein Quadrat mit 6 cm langen Seiten. Wie lang ist sein Umfang?', 0, 'explain', <StellarChoice>[StellarChoice('12 cm', 'shape_hint'), StellarChoice('24 cm', 'shape_success'), StellarChoice('36 cm', 'shape_hint2')]),
  'shape_hint': StellarNode('Alle Seiten zählen', 'Ein Quadrat hat vier Seiten, nicht zwei. Zähle alle vier Seiten zusammen: 6 + 6 + 6 + 6.', 0, 'encourage', <StellarChoice>[StellarChoice('Ich schaue noch einmal', 'shape')]),
  'shape_hint2': StellarNode('Umfang ist der Rand', '6 mal 6 beschreibt die Fläche. Der Umfang ist der Weg einmal um den Rand herum: vier Seiten mit je 6 cm.', 0, 'explain', <StellarChoice>[StellarChoice('Ich schaue noch einmal', 'shape')]),
  'shape_success': StellarNode('Kristall der Formen', 'Genau, 24 cm! Vier Seiten mit je 6 cm ergeben 24 cm Umfang. Der zweite Himmelskristall leuchtet.', 2, 'celebrate', <StellarChoice>[StellarChoice('Zum Himmelstor', 'final_question')]),
  'time': StellarNode('Uhr der Sterne', 'Die Sternschnuppen-Show beginnt um 18:45 Uhr und dauert 35 Minuten. Wann ist sie vorbei?', 0, 'explain', <StellarChoice>[StellarChoice('Um 19:30 Uhr', 'time_hint'), StellarChoice('Um 18:10 Uhr', 'time_hint2'), StellarChoice('Um 19:20 Uhr', 'time_success')]),
  'time_hint': StellarNode('Bis zur vollen Stunde', 'Von 18:45 bis 19:00 sind es 15 Minuten. Von den 35 Minuten bleiben dann noch 20 übrig.', 0, 'encourage', <StellarChoice>[StellarChoice('Ich schaue noch einmal', 'time')]),
  'time_hint2': StellarNode('Vorher oder nachher?', '18:10 Uhr liegt vor dem Beginn. Die Show endet später, darum rechnest du 35 Minuten dazu.', 0, 'explain', <StellarChoice>[StellarChoice('Ich schaue noch einmal', 'time')]),
  'time_success': StellarNode('Kristall der Zeit', 'Richtig! 18:45 + 15 Minuten = 19:00, dann noch 20 Minuten: 19:20 Uhr. Der zweite Himmelskristall leuchtet.', 2, 'celebrate', <StellarChoice>[StellarChoice('Zum Himmelstor', 'final_question')]),
  'final_question': StellarNode('Das Himmelstor', 'Lea, Tim und Ada beobachten je einen anderen Planeten: Mars, Venus oder Jupiter. Tim beobachtet die Venus. Lea beobachtet nicht den Mars. Welchen Planeten beobachtet Lea?', 0, 'think', <StellarChoice>[StellarChoice('Den Mars', 'final_hint_a'), StellarChoice('Die Venus', 'final_hint_b'), StellarChoice('Den Jupiter', 'final_success')]),
  'final_hint_a': StellarNode('Genau lesen', 'Im Sternenbuch steht ausdrücklich: Lea beobachtet nicht den Mars. Streiche den Mars für Lea.', 0, 'encourage', <StellarChoice>[StellarChoice('Noch einmal überlegen', 'final_question')]),
  'final_hint_b': StellarNode('Schon vergeben', 'Die Venus beobachtet schon Tim. Jeder beobachtet einen anderen Planeten. Welcher bleibt für Lea?', 0, 'explain', <StellarChoice>[StellarChoice('Noch einmal überlegen', 'final_question')]),
  'final_success': StellarNode('Das Fernrohr leuchtet', 'Richtig, Lea beobachtet den Jupiter! Die Venus gehört Tim, den Mars schließt der Hinweis aus. Alle drei Himmelskristalle leuchten.', 3, 'celebrate', <StellarChoice>[StellarChoice('Mission abschließen', 'end')]),
};

const _observatoryGradeFourOverrides = <String, StellarNode>{
  'first': StellarNode('Die Sternenfolge', 'Am Himmel leuchten Sterne in einer Reihe: 2, 4, 8, 16. Welche Zahl kommt als Nächstes?', 0, 'explain', <StellarChoice>[StellarChoice('18', 'first_hint_a'), StellarChoice('24', 'first_hint_b'), StellarChoice('32', 'first_success')]),
  'first_hint_a': StellarNode('Wachsende Sprünge', 'Die Sprünge werden größer: 2, 4, 8. Die Reihe wächst also nicht immer um zwei. Vergleiche jede Zahl mit der vorherigen.', 0, 'encourage', <StellarChoice>[StellarChoice('Noch einmal versuchen', 'first')]),
  'first_hint_b': StellarNode('Verdoppeln', 'Jede Zahl ist das Doppelte der vorherigen: 2 · 2 = 4, 4 · 2 = 8, 8 · 2 = 16. Was ist 16 · 2?', 0, 'explain', <StellarChoice>[StellarChoice('Noch einmal versuchen', 'first')]),
  'first_success': StellarNode('Kristall der Muster', '32 ist richtig! Jede Zahl wird verdoppelt. Der erste Himmelskristall leuchtet.', 1, 'celebrate', <StellarChoice>[StellarChoice('Weiter zur Kuppel', 'choose')]),
  'shape': StellarNode('Fernrohr der Formen', 'Das Fenster der Kuppel ist ein Rechteck, 8 cm lang und 5 cm breit. Wie groß ist seine Fläche?', 0, 'explain', <StellarChoice>[StellarChoice('40 cm²', 'shape_success'), StellarChoice('26 cm²', 'shape_hint'), StellarChoice('13 cm²', 'shape_hint2')]),
  'shape_hint': StellarNode('Fläche oder Umfang?', '8 + 5 + 8 + 5 = 26 ist der Umfang, also der Rand. Die Fläche zählt die Quadratzentimeter im Inneren: 8 · 5.', 0, 'encourage', <StellarChoice>[StellarChoice('Ich schaue noch einmal', 'shape')]),
  'shape_hint2': StellarNode('Reihen mal Spalten', 'Lege 5 Reihen mit je 8 Quadratzentimetern. Addieren reicht hier nicht, rechne Länge mal Breite.', 0, 'explain', <StellarChoice>[StellarChoice('Ich schaue noch einmal', 'shape')]),
  'shape_success': StellarNode('Kristall der Formen', 'Genau, 40 cm²! 8 cm mal 5 cm ergibt 40 Quadratzentimeter. Der zweite Himmelskristall leuchtet.', 2, 'celebrate', <StellarChoice>[StellarChoice('Zum Himmelstor', 'final_question')]),
  'time': StellarNode('Uhr der Sterne', 'Die Führung durch die Sternwarte beginnt um 20:35 Uhr und dauert 1 Stunde und 40 Minuten. Wann ist sie vorbei?', 0, 'explain', <StellarChoice>[StellarChoice('Um 21:15 Uhr', 'time_hint'), StellarChoice('Um 22:15 Uhr', 'time_success'), StellarChoice('Um 22:25 Uhr', 'time_hint2')]),
  'time_hint': StellarNode('Die Stunde nicht vergessen', '21:15 Uhr wären nur die 40 Minuten. Rechne zuerst eine Stunde dazu: 21:35 Uhr. Dann folgen die 40 Minuten.', 0, 'encourage', <StellarChoice>[StellarChoice('Ich schaue noch einmal', 'time')]),
  'time_hint2': StellarNode('Über die volle Stunde', 'Von 21:35 bis 22:00 sind es 25 Minuten. Von den 40 Minuten bleiben danach noch 15 übrig.', 0, 'explain', <StellarChoice>[StellarChoice('Ich schaue noch einmal', 'time')]),
  'time_success': StellarNode('Kristall der Zeit', 'Richtig! 20:35 + 1 Stunde = 21:35, plus 25 Minuten = 22:00, plus 15 Minuten = 22:15 Uhr. Der zweite Himmelskristall leuchtet.', 2, 'celebrate', <StellarChoice>[StellarChoice('Zum Himmelstor', 'final_question')]),
  'final_question': StellarNode('Das Himmelstor', 'Vier Sterne stehen auf den Plätzen 1 bis 4 in einer Reihe. Der Polarstern steht auf Platz 1. Der Funkelstern steht direkt rechts daneben. Der Mondstern steht nicht ganz rechts. Wo steht der Glitzerstern?', 0, 'think', <StellarChoice>[StellarChoice('Auf Platz 2', 'final_hint_a'), StellarChoice('Auf Platz 4', 'final_success'), StellarChoice('Auf Platz 3', 'final_hint_b')]),
  'final_hint_a': StellarNode('Schon besetzt', 'Direkt rechts neben dem Polarstern, also auf Platz 2, steht der Funkelstern. Welche Plätze sind noch frei?', 0, 'encourage', <StellarChoice>[StellarChoice('Noch einmal überlegen', 'final_question')]),
  'final_hint_b': StellarNode('Prüfe den Mondstern', 'Stünde der Glitzerstern auf Platz 3, bliebe für den Mondstern nur Platz 4, ganz rechts. Das schließt der Hinweis aus.', 0, 'explain', <StellarChoice>[StellarChoice('Noch einmal überlegen', 'final_question')]),
  'final_success': StellarNode('Das Fernrohr leuchtet', 'Richtig! Polarstern 1, Funkelstern 2, Mondstern 3 und der Glitzerstern ganz rechts auf Platz 4. Alle drei Himmelskristalle leuchten.', 3, 'celebrate', <StellarChoice>[StellarChoice('Mission abschließen', 'end')]),
};

final _observatoryGradeThree = Map<String, StellarNode>.unmodifiable({
  ...stellarObservatoryNodes,
  ..._observatoryGradeThreeOverrides,
});
final _observatoryGradeFour = Map<String, StellarNode>.unmodifiable({
  ...stellarObservatoryNodes,
  ..._observatoryGradeFourOverrides,
});

/// Gleiche Topologie für alle Klassen; nur Inhalt und Antwortreihenfolge
/// unterscheiden sich (wie bei den Sternenkristallen in #580).
Map<String, StellarNode> stellarObservatoryNodesForGrade(int grade) {
  switch (grade.clamp(2, 4)) {
    case 3:
      return _observatoryGradeThree;
    case 4:
      return _observatoryGradeFour;
    default:
      return stellarObservatoryNodes;
  }
}

const stellarObservatoryMission = StellarMission(
  id: 'sternenobservatorium',
  title: 'Das Sternenobservatorium',
  place: 'STERNENOBSERVATORIUM',
  nodesForGrade: stellarObservatoryNodesForGrade,
);

/// Alle lokalen Missionen im gemeinsamen Datenmodell, in Spielreihenfolge.
const stellarMissions = <StellarMission>[
  stellarCrystalMission,
  stellarObservatoryMission,
];
