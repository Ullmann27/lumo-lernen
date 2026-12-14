import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/explain/explain_german.dart';

import 'explain_catalog.dart';

void main() {
  test('Deutsch', () => checkSubject('Deutsch', explainGerman));
  test('Lesen', () => checkSubject('Lesen', explainGerman));
  test('Rechtschreibung', () => checkSubject('Rechtschreibung', explainGerman));
  test('Schreiben', () => checkSubject('Schreiben', explainGerman));
}
