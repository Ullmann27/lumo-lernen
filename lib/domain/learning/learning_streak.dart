/// Counts tasks solved right at the first try, one after another, in the
/// current lesson. Only a celebration: it gives no stars and changes no
/// learning progress. A mistake quietly starts the count again.
class LearningStreak {
  int _count = 0;

  /// Tasks in a row that were right at the first try.
  int get count => _count;

  /// Records one finished answer. Returns the count when it is a moment
  /// worth celebrating (3, 5, 10, 15, …), otherwise null.
  int? answer({required bool correct, required bool firstTry}) {
    if (!correct || !firstTry) {
      _count = 0;
      return null;
    }
    _count++;
    return isMilestone(_count) ? _count : null;
  }

  void reset() => _count = 0;

  static bool isMilestone(int count) =>
      count == 3 || count == 5 || (count >= 10 && count % 5 == 0);
}
