import 'reading_domain.dart';

enum ReadingAttemptOutcome {
  accepted,
  retryBecauseRecognitionWasUnclear,
  retryBecauseReadingNeedsPractice,
  confirmedProblemWord,
  controlledContinueAfterMaxAttempts,
}

class ReadingSentenceAttempt {
  const ReadingSentenceAttempt({
    required this.sentenceId,
    required this.sentenceText,
    required this.attemptNumber,
    required this.transcript,
    required this.alignmentScore,
    required this.correctEnough,
    required this.recognitionUnclear,
    required this.occurredAt,
    this.problemWord,
  });

  final String sentenceId;
  final String sentenceText;
  final int attemptNumber;
  final String transcript;
  final double alignmentScore;
  final bool correctEnough;
  final bool recognitionUnclear;
  final DateTime occurredAt;
  final String? problemWord;

  bool get reliableReadingProblem =>
      !correctEnough &&
      !recognitionUnclear &&
      problemWord != null &&
      problemWord!.trim().isNotEmpty;
}

class ReadingAttemptDecision {
  const ReadingAttemptDecision({
    required this.outcome,
    required this.childMessage,
    this.confirmedProblemWord,
  });

  final ReadingAttemptOutcome outcome;
  final String childMessage;
  final String? confirmedProblemWord;

  bool get shouldCountAsIntervention =>
      outcome == ReadingAttemptOutcome.retryBecauseReadingNeedsPractice ||
      outcome == ReadingAttemptOutcome.confirmedProblemWord ||
      outcome == ReadingAttemptOutcome.controlledContinueAfterMaxAttempts;

  bool get shouldKeepSameAttempt =>
      outcome == ReadingAttemptOutcome.retryBecauseRecognitionWasUnclear;
  bool get shouldAdvanceControlled =>
      outcome == ReadingAttemptOutcome.controlledContinueAfterMaxAttempts;
}

class ReadingAttemptLedger {
  final Map<String, List<ReadingSentenceAttempt>> _attemptsBySentence =
      <String, List<ReadingSentenceAttempt>>{};
  final Set<String> _correctedSentenceIds = <String>{};
  final Set<String> _clearedProblemWords = <String>{};

  ReadingAttemptDecision recordAnalysis({
    required StorySentence sentence,
    required int attemptNumber,
    required SentenceReadingAnalysis analysis,
    bool recognitionUncertain = false,
  }) {
    // Meldet die Erkennung selbst Unsicherheit, wird ein nicht passender Satz
    // nicht als Lesefehler gezählt. Ein passender Satz bleibt ein Treffer.
    final recognitionUnclear = !analysis.correctEnough &&
        (recognitionUncertain || _isRecognitionUnclear(sentence.text, analysis));
    final attempt = ReadingSentenceAttempt(
      sentenceId: sentence.id,
      sentenceText: sentence.text,
      attemptNumber: attemptNumber,
      transcript: analysis.spokenText,
      alignmentScore: analysis.alignmentScore,
      correctEnough: analysis.correctEnough,
      recognitionUnclear: recognitionUnclear,
      problemWord: analysis.problemWord,
      occurredAt: DateTime.now(),
    );
    final attempts = _attemptsBySentence.putIfAbsent(
        sentence.id, () => <ReadingSentenceAttempt>[]);
    attempts.add(attempt);

    if (analysis.correctEnough) {
      _correctedSentenceIds.add(sentence.id);
      for (final previous in attempts) {
        final word = previous.problemWord?.trim().toLowerCase();
        if (word != null && word.isNotEmpty) _clearedProblemWords.add(word);
      }
      return const ReadingAttemptDecision(
        outcome: ReadingAttemptOutcome.accepted,
        childMessage:
            'Ich habe den Satz gut erkannt. Wir lesen jetzt ruhig weiter.',
      );
    }

    if (recognitionUnclear) {
      return const ReadingAttemptDecision(
        outcome: ReadingAttemptOutcome.retryBecauseRecognitionWasUnclear,
        childMessage:
            'Ich habe dich nicht gut verstanden. Wir zaehlen das nicht als Fehler. Lies denselben Satz nochmal langsam.',
      );
    }

    final confirmed = _confirmedProblemWordFor(sentence.id);
    if (attemptNumber >= 3) {
      final word = confirmed;
      return ReadingAttemptDecision(
        outcome: ReadingAttemptOutcome.controlledContinueAfterMaxAttempts,
        confirmedProblemWord: word,
        childMessage: word == null
            ? 'Wir gehen jetzt ruhig weiter. Diesen Satz üben wir später noch einmal.'
            : 'Wir gehen jetzt ruhig weiter. Das Wort "$word" merkt sich Lumo fuer spaeter.',
      );
    }

    if (confirmed != null) {
      return ReadingAttemptDecision(
        outcome: ReadingAttemptOutcome.confirmedProblemWord,
        confirmedProblemWord: confirmed,
        childMessage:
            'Schau auf „$confirmed“. Sprich es Silbe für Silbe. Lies dann den ganzen Satz noch einmal.',
      );
    }

    final word = analysis.problemWord;
    return ReadingAttemptDecision(
      outcome: ReadingAttemptOutcome.retryBecauseReadingNeedsPractice,
      childMessage: word == null
          ? 'Lies den Satz in deinem Tempo noch einmal.'
          : 'Schau auf „$word“. Probiere das Wort langsam und lies dann den ganzen Satz noch einmal.',
    );
  }

  ReadingAttemptDecision recordNoSpeech(
      {required StorySentence sentence, required int attemptNumber}) {
    final attempts = _attemptsBySentence.putIfAbsent(
        sentence.id, () => <ReadingSentenceAttempt>[]);
    attempts.add(ReadingSentenceAttempt(
      sentenceId: sentence.id,
      sentenceText: sentence.text,
      attemptNumber: attemptNumber,
      transcript: '',
      alignmentScore: 0,
      correctEnough: false,
      recognitionUnclear: true,
      occurredAt: DateTime.now(),
    ));
    return const ReadingAttemptDecision(
      outcome: ReadingAttemptOutcome.retryBecauseRecognitionWasUnclear,
      childMessage:
          'Ich habe dich nicht gut verstanden. Wir zaehlen das nicht als Fehler. Lies denselben Satz nochmal langsam.',
    );
  }

  List<String> get persistentProblemWords {
    final words = <String>{};
    for (final entry in _attemptsBySentence.entries) {
      if (_correctedSentenceIds.contains(entry.key)) continue;
      final confirmed = _confirmedProblemWordFor(entry.key);
      if (confirmed != null && !_clearedProblemWords.contains(confirmed))
        words.add(confirmed);
    }
    return words.toList(growable: false);
  }

  int get totalAttempts => _attemptsBySentence.values
      .fold<int>(0, (sum, attempts) => sum + attempts.length);

  int get recognitionUnclearCount => _attemptsBySentence.values
      .expand((attempts) => attempts)
      .where((attempt) => attempt.recognitionUnclear)
      .length;

  String? _confirmedProblemWordFor(String sentenceId) {
    if (_correctedSentenceIds.contains(sentenceId)) return null;
    final attempts =
        _attemptsBySentence[sentenceId] ?? const <ReadingSentenceAttempt>[];
    final counts = <String, int>{};
    for (final attempt
        in attempts.where((attempt) => attempt.reliableReadingProblem)) {
      final word = attempt.problemWord!.trim().toLowerCase();
      if (_clearedProblemWords.contains(word)) continue;
      counts[word] = (counts[word] ?? 0) + 1;
    }
    for (final entry in counts.entries) {
      if (entry.value >= 2) return entry.key;
    }
    return null;
  }

  bool _isRecognitionUnclear(
      String expectedText, SentenceReadingAnalysis analysis) {
    final spokenTokens = _tokens(analysis.spokenText);
    final expectedTokens = _tokens(expectedText);
    if (spokenTokens.isEmpty) return true;
    if (analysis.correctEnough) return false;
    if (spokenTokens.length <= 1 && expectedTokens.length >= 3) return true;
    if (analysis.alignmentScore < .20) return true;
    // Wenn die Analyse ein konkretes Problemwort hat, ist das nicht nur Mikrofonrauschen.
    if (analysis.problemWord != null &&
        analysis.problemWord!.trim().isNotEmpty &&
        analysis.alignmentScore >= .28) return false;
    if (analysis.problemWord == null && analysis.events.isEmpty) return true;
    return false;
  }

  List<String> _tokens(String value) {
    return value
        .toLowerCase()
        .replaceAll('ü', 'ue')
        .replaceAll('ö', 'oe')
        .replaceAll('ä', 'ae')
        .replaceAll('ß', 'ss')
        .replaceAll(RegExp(r'[^a-z\s]'), '')
        .split(RegExp(r'\s+'))
        .where((token) => token.isNotEmpty)
        .toList(growable: false);
  }
}
