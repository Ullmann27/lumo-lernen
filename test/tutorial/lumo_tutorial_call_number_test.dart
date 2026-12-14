import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/tutorial/lumo_tutorial_call_demo.dart';

/// Die Eingabe im Probe-Anruf der Tour zählt nur als Antwort, wenn sie genau
/// eine ganze Zahl nennt. Alles andere fragt LUMO am selben Beispiel nach.
void main() {
  int? read(String input) => LumoTutorialCallDemo.readNumber(input);

  test('richtige Einzelantwort wird gelesen', () {
    expect(read('12'), 12);
    expect(read('  12 '), 12);
    expect(read('12.'), 12);
    expect(read('+12'), 12);
    expect(read('12 Kugeln'), 12);
    expect(read('zwölf'), 12);
    expect(read('Zwoelf'), 12);
    expect(read('3'), 3);
  });

  test('das Vorzeichen bleibt erhalten: minus zwölf ist nicht zwölf', () {
    expect(read('-12'), -12);
    expect(read('−12'), -12);
    expect(read('–12'), -12);
    expect(read('- 12'), -12);
    expect(read('minus 12'), -12);
    expect(read('minus zwölf'), -12);
  });

  test('mehrere Zahlen sind unklar und werden nicht gekürzt', () {
    expect(read('12 oder 13'), isNull);
    expect(read('12-13'), isNull);
    expect(read('1 2'), isNull);
    expect(read('3 mal 4'), isNull);
    expect(read('zwölf oder dreizehn'), isNull);
    expect(read('12 oder dreizehn'), isNull);
  });

  test('Kommazahlen und Brüche sind unklar', () {
    expect(read('1,2'), isNull);
    expect(read('1.2'), isNull);
    expect(read('1/2'), isNull);
    expect(read('12,0'), isNull);
  });

  test('ohne Zahl bleibt die Eingabe unklar', () {
    expect(read(''), isNull);
    expect(read('   '), isNull);
    expect(read('weiß nicht'), isNull);
  });
}
