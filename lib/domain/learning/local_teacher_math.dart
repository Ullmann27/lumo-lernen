import 'whole_arithmetic.dart';

/// Local explanations only for a complete, unambiguous supported question.
/// Unsupported decimals, fractions, units and compound expressions are never
/// reduced to a convenient integer substring.
class LocalTeacherMath {
  const LocalTeacherMath._();

  static final _expression = RegExp(
    r'^\s*(?:(?:(?:was|wieviel|wie viel)\s+(?:ist|sind|ergibt)|rechne(?:\s+bitte)?|berechne(?:\s+bitte)?|sag mir die antwort auf)\s+)?(\d{1,7})\s*(geteilt durch|weniger|durch|plus|minus|mal|[+\-−–×x*·:/÷])\s*(\d{1,7})\s*(?:=\s*\?)?\s*[.!?]?\s*$',
    caseSensitive: false,
  );

  static final _square = RegExp(
    r'^(?:(?:wie groß|wie gross|was) ist (?:der|die) )?(umfang|flächeninhalt|flaecheninhalt|fläche|flaeche) (?:(?:eines|vom|von einem|des) )?quadrats? (?:(?:mit|bei) )?(?:(?:der|einer) )?(?:seite(?:nlänge|nlaenge)? )?(\d{1,7})(?:\s*(mm|cm|m))?\s*[.!?]?$',
    caseSensitive: false,
  );

  static final _rectangle = RegExp(
    r'^(?:(?:wie groß|wie gross|was) ist (?:der|die) )?(umfang|flächeninhalt|flaecheninhalt|fläche|flaeche) (?:(?:eines|vom|von einem|des) )?rechtecks? (?:(?:mit|bei) )?(?:(?:den )?seiten(?:längen|laengen)? )?(\d{1,7})(?:\s*(mm|cm|m))?\s*(?:und|×|x)\s*(\d{1,7})(?:\s*(mm|cm|m))?\s*[.!?]?$',
    caseSensitive: false,
  );

  static final _halfOrDouble = RegExp(
    r'^(?:(?:was|wie viel) ist )?(die hälfte von|die haelfte von|hälfte von|haelfte von|halbiere|das doppelte von|doppelte von|verdopple) (\d{1,7})\s*[.!?]?$',
    caseSensitive: false,
  );

  static String? arithmetic(String question) {
    final match = _expression.firstMatch(question);
    if (match == null) return null;
    final a = int.tryParse(match[1]!);
    final b = int.tryParse(match[3]!);
    if (a == null || b == null || a > 1000000 || b > 1000000) {
      return null;
    }
    final symbol = switch (match[2]!.toLowerCase()) {
      '+' || 'plus' => '+',
      '-' || '−' || '–' || 'minus' || 'weniger' => '-',
      '×' || 'x' || '*' || '·' || 'mal' => '×',
      _ => ':',
    };
    if (symbol == ':' && b == 0) {
      return 'Durch 0 können wir nicht teilen. '
          'Wähle für die Anzahl der Gruppen eine Zahl größer als 0.';
    }
    if (symbol == ':' && a % b != 0) {
      final whole = a ~/ b;
      final rest = a % b;
      return '$a : $b = $whole Rest $rest, wenn wir ganze Dinge verteilen. '
          'Kontrolle: $whole × $b + $rest = $a. '
          'Jede Gruppe bekommt $whole ganze Dinge, $rest bleiben übrig.';
    }
    final parsed = WholeArithmetic.parse('$a $symbol $b');
    if (parsed == null) return null;
    final value = parsed.result;
    return switch (parsed.operation) {
      WholeOperation.addition => '$a + $b = $value. '
          'Beginne bei $a und zähle $b dazu. '
          'Kontrolle: $value − $b = $a.',
      WholeOperation.subtraction => '$a − $b = $value. '
          'Auf der Zahlengeraden gehst du von $a um $b Schritte nach links. '
          'Kontrolle: $value + $b = $a.',
      WholeOperation.multiplication => '$a × $b = $value. '
          'Stelle dir $a Gruppen mit je $b Dingen vor: zusammen $value.',
      WholeOperation.division => '$a : $b = $value. '
          'Verteile $a Dinge auf $b gleich große Gruppen. '
          'Kontrolle: $value × $b = $a.',
    };
  }

  static String? explain(String question) {
    final result = arithmetic(question);
    if (result != null) return result;
    final text = question.trim().replaceAll(RegExp(r'\s+'), ' ');
    final square = _square.firstMatch(text);
    if (square != null) {
      final side = int.tryParse(square[2]!);
      if (side == null || side <= 0 || side > 1000000) return null;
      final perimeter = square[1]!.toLowerCase() == 'umfang';
      final value = perimeter ? 4 * side : side * side;
      final unit = _unit(square[3], area: !perimeter);
      return perimeter
          ? 'Ein Quadrat hat vier gleich lange Seiten. '
              'Umfang = 4 × Seite: 4 × $side = $value $unit.'
          : 'Flächeninhalt = Seite × Seite: '
              '$side × $side = $value $unit.';
    }
    final rectangle = _rectangle.firstMatch(text);
    if (rectangle != null) {
      final a = int.tryParse(rectangle[2]!);
      final b = int.tryParse(rectangle[4]!);
      final firstUnit = rectangle[3]?.toLowerCase();
      final secondUnit = rectangle[5]?.toLowerCase();
      if (a == null ||
          b == null ||
          a <= 0 ||
          b <= 0 ||
          a > 1000000 ||
          b > 1000000 ||
          (firstUnit != null &&
              secondUnit != null &&
              firstUnit != secondUnit)) {
        return null;
      }
      final perimeter = rectangle[1]!.toLowerCase() == 'umfang';
      final value = perimeter ? 2 * (a + b) : a * b;
      final unit = _unit(firstUnit ?? secondUnit, area: !perimeter);
      return perimeter
          ? 'Bei einem Rechteck sind gegenüberliegende Seiten gleich lang. '
              'Umfang = 2 × (Länge + Breite): '
              '2 × ($a + $b) = $value $unit.'
          : 'Flächeninhalt = Länge × Breite: '
              '$a × $b = $value $unit.';
    }
    final half = _halfOrDouble.firstMatch(text);
    if (half == null) return null;
    final value = int.tryParse(half[2]!);
    if (value == null || value > 1000000) return null;
    final doubleIt = half[1]!.toLowerCase().contains('dopp');
    if (doubleIt) {
      return 'Das Doppelte von $value ist ${value * 2}: '
          '$value + $value = ${value * 2}.';
    }
    final resultText = value.isEven ? '${value ~/ 2}' : '${value ~/ 2},5';
    return 'Die Hälfte von $value ist $resultText. '
        'Kontrolle: $resultText + $resultText = $value.';
  }

  static String _unit(String? unit, {required bool area}) {
    if (unit == null) return area ? 'Flächeneinheiten' : 'Längeneinheiten';
    return '${unit.toLowerCase()}${area ? '²' : ''}';
  }
}
