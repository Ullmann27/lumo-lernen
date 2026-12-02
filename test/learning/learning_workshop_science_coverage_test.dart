import 'package:flutter_test/flutter_test.dart';

import 'learning_workshop_science_probe.dart';

void main() {
  test(
      'science guides complete the existing catalog without replacing originals',
      () {
    final result = runScienceWorkshopChecks();
    expect(result['status'], 'passed');
    expect(result['new_science_guides'], 34);
    expect(result['covered_science_combinations'], 38);
    expect(result['catalog_combinations'], 238);
    expect(result['retained_original_guide_records'], 93);
    expect(result['retained_original_models'], 9);
  });
}
