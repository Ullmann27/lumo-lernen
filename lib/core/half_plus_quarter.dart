/// Curated bridge from halves to quarters. The lesson shows the area, while
/// only the regular answer cards may grade the child's final response.
abstract final class HalfPlusQuarter {
  static const visual = 'fraction_half_plus_quarter';
  static const prompt = '1/2 + 1/4 = ?';
  static const answer = '3/4';
  static const denominatorMistake = '2/6';
  static const denominatorFeedback =
      'Bei 2/6 hast du auch die unteren Zahlen addiert. Halbe und Viertel '
      'sind aber verschieden groß. Mach die Stücke zuerst gleich groß.';
}
