import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/domain/reading/reading_attempt_history.dart';
import 'package:lumo_lernen/domain/reading/reading_domain.dart';

void main() {
  test('Unterschiedliche ASR-Hinweise ergeben kein gespeichertes Übungswort',
      () {
    final story = const StoryEngine().pickStory(
      grade: 1,
      weakWords: const [],
      avoidSignatures: const {},
    );
    final sentence = story.sentences.first;
    final ledger = ReadingAttemptLedger();
    SentenceReadingAnalysis mismatch(String token) => SentenceReadingAnalysis(
          expectedText: sentence.text,
          spokenText: 'Zitrone und Rakete lesen gemeinsam',
          alignmentScore: .56,
          correctEnough: false,
          events: const [],
          problemWord: token,
        );
    ledger.recordAnalysis(
        sentence: sentence, attemptNumber: 1, analysis: mismatch('Lumo'));
    final second = ledger.recordAnalysis(
        sentence: sentence, attemptNumber: 2, analysis: mismatch('lesen'));
    expect(second.confirmedProblemWord, isNull);
    expect(ledger.persistentProblemWords, isEmpty);
    final third = ledger.recordAnalysis(
        sentence: sentence, attemptNumber: 3, analysis: mismatch('Lumo'));
    expect(third.confirmedProblemWord, 'lumo');
    expect(ledger.persistentProblemWords, ['lumo']);
  });
}
