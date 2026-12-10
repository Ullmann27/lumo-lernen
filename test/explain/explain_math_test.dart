import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/explain/explain_math.dart';

import 'explain_catalog.dart';

void main() {
  test('Mathematik', () => checkSubject('Mathematik', explainMath));
}
