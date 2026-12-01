import 'package:flutter_test/flutter_test.dart';

import 'learning_workshop_german_writing_probe.dart';

void main() {
  test('German and writing guides keep meaningful exact answer checks', () {
    final result = runGermanWritingWorkshopChecks();
    expect(result['status'], 'passed');
    expect(result['independent_answer_pairs'], 75);
    expect(result['case_sensitive_checkpoints'], 12);
    expect(result['covered_german_spelling_writing_combinations'], 87);
    expect(result['handwriting_quality_assessed'], isFalse);
  });
}
