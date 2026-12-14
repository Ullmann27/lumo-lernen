import 'package:flutter/foundation.dart';

enum TutorMood { neutral, right, wrong }

/// What Baby-Lumo is doing at the board right now. The model view turns it
/// into the Meshy movements: he walks in, waves, talks with his hands, shows
/// and writes at the board and reacts to an answer.
@immutable
class TutorAct {
  const TutorAct({
    this.speaking = false,
    this.pointing = false,
    this.writing = false,
    this.listening = false,
    this.thinking = false,
    this.watchingBoard = false,
    this.mood = TutorMood.neutral,
    this.beat = 0,
    this.entrance = true,
    this.walkingOnBoard = false,
    this.groundedPraise = false,
  });

  /// Lumo's voice is audible.
  final bool speaking;

  /// There is something on the board to show.
  final bool pointing;

  /// The chalk is writing.
  final bool writing;
  final bool listening, thinking;

  /// Follow the drawing surface while the learner works; not a response
  /// evaluation and not the microphone's listening gesture.
  final bool watchingBoard;
  final TutorMood mood;

  /// Changes with every new hint or step: Lumo starts a fresh gesture.
  final int beat;

  /// Lumo walks in when the board appears.
  final bool entrance;
  final bool walkingOnBoard;

  /// Use an approving nod rather than a full-body jump in close-up calls.
  final bool groundedPraise;

  static const set = 'meshy_motion';
  static const idle = 'tafel_idle', walk = 'tafel_walk', wave = 'tafel_wave';

  /// Walking speed of the Meshy step cycle in model units per second. The
  /// feet stay on the ground when Lumo travels at this speed.
  static const walkSpeed = .9;

  /// A new scene begins when this changes. Speech alone does not restart a
  /// gesture: the movement under way ends first.
  (bool, bool, bool, bool, TutorMood, int, bool, bool, bool) get scene => (
        pointing,
        writing,
        listening,
        thinking,
        mood,
        beat,
        groundedPraise,
        watchingBoard,
        walkingOnBoard
      );

  /// The movement for the [turn]-th gesture since the scene began.
  String clip(int turn) {
    if (walkingOnBoard) return walk;
    if (listening) return turn == 0 ? 'tafel_yes' : idle;
    if (thinking) return turn == 0 ? 'tafel_think' : idle;
    if (mood == TutorMood.right) {
      if (groundedPraise) return turn == 0 ? 'tafel_yes' : idle;
      return const ['tafel_hop', 'tafel_yes'].elementAtOrNull(turn) ??
          'tafel_sway';
    }
    if (mood == TutorMood.wrong && turn < 2) {
      return const ['tafel_think', 'tafel_talk_open'][turn];
    }
    if (watchingBoard && !speaking) return idle;
    if (writing) return 'tafel_write';
    if (speaking) {
      if (pointing) {
        const explanation = [
          'tafel_show',
          'tafel_point',
          'tafel_talk',
          'tafel_talk_open'
        ];
        return explanation[turn % explanation.length];
      }
      return turn.isEven ? 'tafel_talk' : 'tafel_talk_open';
    }
    return pointing && turn == 0 ? 'tafel_show' : idle;
  }

  /// One clear, unmoving pose for children who need a calm screen.
  (String, double) get still => switch (mood) {
        TutorMood.right => ('tafel_yes', .5),
        TutorMood.wrong => ('tafel_think', .35),
        TutorMood.neutral when thinking => ('tafel_think', .35),
        TutorMood.neutral when listening => (idle, 0),
        TutorMood.neutral when writing => ('tafel_write', .5),
        TutorMood.neutral when pointing => ('tafel_point', .5),
        TutorMood.neutral => (idle, 0),
      };

  /// The mouth shape for a voice that only reports how far the mouth is open.
  static String mouthFor(double? open) {
    if (open == null || open < .08) return 'rest';
    if (open < .3) return 'F';
    if (open < .55) return 'E';
    return 'A';
  }
}
