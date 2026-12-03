/// Lumo Fehlerdetektiv.
///
/// Erkennt aus Aufgabe + falscher Antwort die wahrscheinlichste Fehlerart
/// und liefert kindgerechtes Feedback.
///
/// Fehlerarten (Heinz' Liste):
///   - countingError       (Zaehlfehler)
///   - plusMinusSwap       (Plus/Minus verwechselt)
///   - placeValueError     (Stellenwertproblem)
///   - rhymeError          (Reimproblem)
///   - syllableError       (Silbenproblem)
///   - articleError        (Artikelproblem)
///   - wordTypeError       (Wortartproblem)
///   - sentenceStructureError (Satzbauproblem)
///   - offByOne            (knapp daneben)
///   - unknown             (kein Muster erkannt)
///
/// Verwendung: `ErrorDetective().analyze(prompt, correctAnswer, givenAnswer, subject)`
/// liefert ein ErrorDetection-Objekt mit kindgerechter Message.
library;

import 'package:flutter/foundation.dart';

import 'whole_arithmetic.dart';

enum ErrorPattern {
  countingError,
  plusMinusSwap,
  placeValueError,
  rhymeError,
  syllableError,
  articleError,
  wordTypeError,
  sentenceStructureError,
  offByOne,
  digitInversion, // 23 statt 32
  unknown,
}

extension ErrorPatternMeta on ErrorPattern {
  /// Kurzer Label fuer DNA-ErrorBreakdown (deutsch, alltagstauglich).
  String get germanShortLabel {
    switch (this) {
      case ErrorPattern.countingError: return 'Zaehlfehler';
      case ErrorPattern.plusMinusSwap: return 'Plus/Minus verwechselt';
      case ErrorPattern.placeValueError: return 'Stellenwert';
      case ErrorPattern.rhymeError: return 'Reim';
      case ErrorPattern.syllableError: return 'Silben';
      case ErrorPattern.articleError: return 'Artikel';
      case ErrorPattern.wordTypeError: return 'Wortart';
      case ErrorPattern.sentenceStructureError: return 'Satzbau';
      case ErrorPattern.offByOne: return 'Knapp daneben';
      case ErrorPattern.digitInversion: return 'Zahlen vertauscht';
      case ErrorPattern.unknown: return 'Unklarer Fehler';
    }
  }

  String get emoji {
    switch (this) {
      case ErrorPattern.countingError: return '🧮';
      case ErrorPattern.plusMinusSwap: return '➕';
      case ErrorPattern.placeValueError: return '🔢';
      case ErrorPattern.rhymeError: return '🎵';
      case ErrorPattern.syllableError: return '👏';
      case ErrorPattern.articleError: return '🏷️';
      case ErrorPattern.wordTypeError: return '📚';
      case ErrorPattern.sentenceStructureError: return '📝';
      case ErrorPattern.offByOne: return '🔍';
      case ErrorPattern.digitInversion: return '🔁';
      case ErrorPattern.unknown: return '❓';
    }
  }
}

@immutable
class ErrorDetection {
  const ErrorDetection({
    required this.pattern,
    required this.childFriendlyMessage,
    required this.confidence,
    this.delta,
  });

  final ErrorPattern pattern;

  /// Direkte Lumo-Botschaft an das Kind.
  /// z.B. "Ich glaube, du hast Plus und Minus verwechselt."
  final String childFriendlyMessage;

  /// 0.0 (Vermutung) bis 1.0 (sicher).
  final double confidence;

  /// Bei numerischen Fehlern: Differenz zur richtigen Antwort.
  final int? delta;

  /// Only a recognised pattern may be explained to the child as the cause
  /// of a mistake. Everything else gets a neutral sentence instead.
  bool get isRecognised =>
      pattern != ErrorPattern.unknown && confidence >= 0.65;
}

class ErrorDetective {
  const ErrorDetective();

  /// Analysiert einen Fehler basierend auf Subject, Prompt, korrekter Antwort
  /// und gegebener Antwort.
  ErrorDetection analyze({
    required String subject,
    required String prompt,
    required String correctAnswer,
    required String givenAnswer,
  }) {
    final subjectLower = subject.toLowerCase();
    if (subjectLower.contains('math')) {
      return _analyzeMath(prompt, correctAnswer, givenAnswer);
    }
    if (subjectLower.contains('deutsch') || subjectLower.contains('lesen')) {
      return _analyzeGerman(prompt, correctAnswer, givenAnswer);
    }
    return ErrorDetection(
      pattern: ErrorPattern.unknown,
      childFriendlyMessage: 'Schau die Aufgabe noch einmal in Ruhe an.',
      confidence: 0.2,
    );
  }

  // ─────────────────────────── MATHE ───────────────────────────

  ErrorDetection _analyzeMath(String prompt, String correctAnswer, String givenAnswer) {
    final calculation = WholeArithmetic.parse(prompt, expected: correctAnswer);
    final given = WholeArithmetic.integerAnswer(givenAnswer);

    // Do not diagnose a cause from truncated decimals or story fragments.
    if (calculation != null && given != null && given != calculation.result) {
      final correct = calculation.result;
      final delta = (correct - given).abs();
      final p = calculation.operation;

      // The exact sum is stronger evidence than a possible missing borrow.
      if (p == WholeOperation.subtraction && given == calculation.left + calculation.right) {
        return ErrorDetection(
          pattern: ErrorPattern.plusMinusSwap,
          childFriendlyMessage: 'Ich glaube, du hast Plus und Minus verwechselt. Minus heißt: Es kommt etwas weg.',
          confidence: 0.95,
          delta: delta,
        );
      }
      if (calculation.matchesMissingCarry(given)) {
        return ErrorDetection(
          pattern: ErrorPattern.placeValueError,
          childFriendlyMessage: 'Vielleicht fehlt beim Zusammenzählen ein Zehner. '
              'Lege die Einer zusammen. Wenn es mindestens zehn sind, tausche '
              'zehn Einer gegen eine Zehnerstange. Zähle danach die Zehner und Einer.',
          confidence: 0.8,
          delta: delta,
        );
      }
      if (calculation.matchesMissingBorrow(given) ||
          calculation.matchesReversedOnes(given)) {
        return ErrorDetection(
          pattern: ErrorPattern.placeValueError,
          childFriendlyMessage: 'Schau auf die Einer: Reichen sie zum Wegnehmen? '
              'Wenn nicht, tausche einen Zehner gegen zehn Einer. '
              'Denk daran, dass danach ein Zehner weniger da ist.',
          confidence: 0.8,
          delta: delta,
        );
      }

      // 1) Off-by-one (klassischer Zaehlfehler).
      if (delta == 1 && calculation.isAddOrSubtract) {
        return ErrorDetection(
          pattern: ErrorPattern.offByOne,
          childFriendlyMessage: correct <= 20
              ? 'Du warst nur um 1 daneben. Zähl noch einmal genau nach.'
              : 'Du warst nur um 1 daneben. Rechne den letzten Schritt noch einmal nach.',
          confidence: 0.85,
          delta: delta,
        );
      }

      // A matching alternative operation suggests, but does not prove, a cause.
      final a = calculation.left;
      final b = calculation.right;
      if (p == WholeOperation.addition && given == a - b) {
        return ErrorDetection(
          pattern: ErrorPattern.plusMinusSwap,
          childFriendlyMessage: 'Ich glaube, du hast Plus und Minus verwechselt. Plus heißt: Es kommt etwas dazu.',
          confidence: 0.95,
          delta: delta,
        );
      }

      // 3) Stellenwert-Fehler bei zweistelligen Zahlen.
      if (correct >= 10 && given >= 10) {
        final correctStr = correct.toString();
        final givenStr = given.toString();
        if (correctStr.length == givenStr.length &&
            correctStr.length == 2 &&
            correctStr[0] == givenStr[1] &&
            correctStr[1] == givenStr[0]) {
          return ErrorDetection(
            pattern: ErrorPattern.digitInversion,
            childFriendlyMessage: 'Vielleicht sind die zwei Ziffern vertauscht. Schau genau: Welche steht vorne?',
            confidence: 0.92,
            delta: delta,
          );
        }
      }

      // 4) Stellenwert bei Zehner/Einer.
      if (calculation.isAddOrSubtract && calculation.inPrimaryHundred &&
          correct >= 10 && (delta == 10 || delta == 20 || delta == 30)) {
        return ErrorDetection(
          pattern: ErrorPattern.placeValueError,
          childFriendlyMessage: 'Achte auf die Zehner. Zähl die Zehner und die Einer getrennt.',
          confidence: 0.75,
          delta: delta,
        );
      }

      // 5) Allgemeiner Zaehlfehler (kleines Delta). Nur im Zählraum bis 20:
      // bei 7 × 8 oder 340 + 25 ist ein kleiner Abstand kein Zählfehler.
      if (calculation.isAddOrSubtract && delta <= 3 &&
          correct >= 0 && correct <= 20 && given >= 0 && given <= 20) {
        return ErrorDetection(
          pattern: ErrorPattern.countingError,
          childFriendlyMessage: 'Zähl noch einmal langsam nach – mit den Fingern oder mit Punkten.',
          confidence: 0.65,
          delta: delta,
        );
      }

      // 6) Grosses Delta - unklar.
      return ErrorDetection(
        pattern: ErrorPattern.unknown,
        childFriendlyMessage: 'Schau dir die Aufgabe noch einmal an. Welches Rechenzeichen steht da?',
        confidence: 0.4,
        delta: delta,
      );
    }

    // Nicht-numerische Antwort bei Mathe-Aufgabe -> unklar.
    return const ErrorDetection(
      pattern: ErrorPattern.unknown,
      childFriendlyMessage: 'Schau dir die Aufgabe noch einmal in Ruhe an.',
      confidence: 0.3,
    );
  }

  // ─────────────────────────── DEUTSCH ───────────────────────────

  ErrorDetection _analyzeGerman(String prompt, String correctAnswer, String givenAnswer) {
    final promptLower = prompt.toLowerCase();
    final correctLower = correctAnswer.toLowerCase().trim();
    final givenLower = givenAnswer.toLowerCase().trim();

    // 1) Artikel-Fehler (der/die/das).
    final articles = <String>{'der', 'die', 'das', 'den', 'dem'};
    if (articles.contains(correctLower) && articles.contains(givenLower)) {
      return const ErrorDetection(
        pattern: ErrorPattern.articleError,
        childFriendlyMessage: 'Achte auf den Artikel: der, die oder das? Sprich Artikel und Wort zusammen.',
        confidence: 0.95,
      );
    }

    // 2) Reim-Aufgabe?
    if (promptLower.contains('reim') || promptLower.contains('endung')) {
      return const ErrorDetection(
        pattern: ErrorPattern.rhymeError,
        childFriendlyMessage: 'Hör auf das Wortende. Welche Wörter klingen am Schluss gleich?',
        confidence: 0.8,
      );
    }

    // 3) Silben-Aufgabe?
    if (promptLower.contains('silbe') || promptLower.contains('klatsch')) {
      return const ErrorDetection(
        pattern: ErrorPattern.syllableError,
        childFriendlyMessage: 'Klatsch das Wort langsam mit. Jeder Klatscher ist eine Silbe.',
        confidence: 0.8,
      );
    }

    // 4) Wortart (Nomen/Verb/Adjektiv)?
    final wordTypes = <String>{'nomen', 'verb', 'adjektiv', 'tunwort', 'wiewort', 'namenwort'};
    if (promptLower.contains('wortart') ||
        wordTypes.any(promptLower.contains) ||
        wordTypes.contains(correctLower)) {
      return const ErrorDetection(
        pattern: ErrorPattern.wordTypeError,
        childFriendlyMessage: 'Frag dich: Ist es ein Ding (Nomen), eine Tätigkeit (Verb) oder eine Eigenschaft (Adjektiv)?',
        confidence: 0.85,
      );
    }

    // 5) Satzbau / Wortfolge: dieselben Wörter, aber anders gereiht. Eine
    // lange richtige Antwort allein ist noch kein Satzbaufehler.
    final correctWords = _words(correctLower);
    final givenWords = _words(givenLower);
    if (correctWords.length >= 3 &&
        correctWords.length == givenWords.length &&
        correctWords.join(' ') != givenWords.join(' ') &&
        ([...correctWords]..sort()).join(' ') ==
            ([...givenWords]..sort()).join(' ')) {
      return const ErrorDetection(
        pattern: ErrorPattern.sentenceStructureError,
        childFriendlyMessage: 'Die Wörter stimmen, aber die Reihenfolge noch nicht. Wer macht was?',
        confidence: 0.7,
      );
    }

    // 6) Einzelner-Buchstaben-Fehler (Tippfehler-aehnlich).
    if (correctLower.length == givenLower.length && correctLower.length >= 2) {
      final diff = _charDiff(correctLower, givenLower);
      if (diff == 1) {
        return const ErrorDetection(
          pattern: ErrorPattern.syllableError,
          childFriendlyMessage: 'Lies langsam Buchstabe für Buchstabe. Ein Buchstabe ist noch anders.',
          confidence: 0.65,
        );
      }
    }

    return const ErrorDetection(
      pattern: ErrorPattern.unknown,
      childFriendlyMessage: 'Lies die Aufgabe noch einmal in Ruhe.',
      confidence: 0.35,
    );
  }

  // ─── Helper ───

  List<String> _words(String text) => text
      .split(RegExp(r'[^a-zäöüß0-9]+'))
      .where((word) => word.isNotEmpty)
      .toList(growable: false);

  int _charDiff(String a, String b) {
    var c = 0;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) c++;
    }
    return c;
  }
}

