/// One reusable explanation, two observable decisions, then the original task.
/// No scoring or persistent state here. The learning session owns both.
abstract interface class PrincipleLesson {
  String get expression;
  PrincipleLesson get example;
  String line(int step);
  String ask(int step);
  int target(int step);
  List<int> choices(int step);
  String label(int step, int choice) => '$choice';
  String repair(int step, int choice, int attempts);
  String get handoff;
  String get topic;
}
