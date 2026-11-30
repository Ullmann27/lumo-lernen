import 'package:flutter_test/flutter_test.dart';

import 'learning_workshop_language_probe.dart';

void main() {
  test('reading, English and logic guides preserve exact answer semantics', () {
    final result = runLanguageWorkshopChecks();
    expect(result['status'], 'passed');
    expect(result['new_guides'], 36);
    expect(result['covered_reading_english_logic_combinations'], 48);
    expect(result['interactive_models'], 7);
    expect(result['generated_samples'], 9520);
  });
}
