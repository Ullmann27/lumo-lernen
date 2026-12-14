import 'lumo_call_lesson.dart';

/// Test seam for the future proxy: acknowledge the exact synthetic task.
/// No implementation in the app calls a server or handles credentials.
typedef LumoCallSyllableVerifier =
    Future<String?> Function(LumoCallSyllableTask task);

class LumoCallSyllableTask {
  const LumoCallSyllableTask._(this.taskId, this.word);

  final String taskId;
  final String word;

  /// Accept only the published task ID and the reviewed, matching split.
  /// Never copy the learning profile, free text, or the expected answer.
  static LumoCallSyllableTask? capture({
    required String taskId,
    required String word,
    required List<String> parts,
  }) {
    if (!RegExp(r'^[A-Za-z0-9][A-Za-z0-9:_-]{0,119}$').hasMatch(taskId) ||
        taskId.trim() != taskId) {
      return null;
    }
    final checked = LumoCallLesson.syllablesOf(word);
    if (checked == null || checked.length != parts.length) return null;
    for (var i = 0; i < checked.length; i++) {
      if (checked[i] != parts[i]) return null;
    }
    final canonical = LumoCallLesson.knownWords.firstWhere(
      (item) => item.toLowerCase() == word.trim().toLowerCase(),
    );
    return LumoCallSyllableTask._(taskId, canonical);
  }

  Future<LumoCallLesson?> prepare({
    required LumoCallSyllableVerifier verify,
    required bool Function() isCurrent,
  }) async {
    if (!isCurrent()) return null;
    final acknowledgedId = await verify(this);
    if (!isCurrent() || acknowledgedId != taskId) return null;
    return LumoCallLesson.syllables(word, singleQuestion: true);
  }
}
