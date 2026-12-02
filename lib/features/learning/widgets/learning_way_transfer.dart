import 'package:flutter/material.dart';

import '../../../core/primary_school_word_data.dart';
import '../../../domain/learning/lumo_learning_domain.dart';
import '../../../theme/lumo_visual_tokens.dart';

/// A different application of the same skill, without exposing help or
/// awarding another result for the original task.
class LearningWayChallenge {
  const LearningWayChallenge._(this.prompt, this.options, this.correctIndex);

  final String prompt;
  final List<String> options;
  final int correctIndex;

  static LearningWayChallenge? forTask(TaskInstance task) {
    final data = task.visualPayload.data;
    final stones = data['left'];
    if (task.subject == LearningSubject.mathematik &&
        data['operation'] == 'division' &&
        stones is int) {
      final groups = data['right'];
      if (groups is int &&
          groups >= 2 &&
          groups <= 10 &&
          stones >= 0 &&
          stones <= 100 &&
          stones % groups == 0) {
        final perGroup = stones ~/ groups;
        if ('${task.correctAnswer}' != '$perGroup') return null;
        final newShare =
            (perGroup + 1) * groups <= 100 ? perGroup + 1 : perGroup - 1;
        return _numeric(
            'Verteile ${groups * newShare} Steine gleichmäßig '
            'auf $groups Gruppen. Wie viele bekommt jede Gruppe?',
            newShare);
      }
    }
    if (task.subject == LearningSubject.deutsch &&
        (task.visualPayload.type == VisualType.syllables ||
            task.visualPayload.type == VisualType.syllableClap)) {
      final word = data['word'];
      if (word is! String) return null;
      final parts = PrimarySchoolWordData.syllablesFor(word);
      if (parts == null || '${task.correctAnswer}' != '${parts.length}')
        return null;
      for (final example in ['Apfel', 'Elefant', 'Banane', 'Blume']) {
        final other = PrimarySchoolWordData.syllablesFor(example);
        if (other != null &&
            example.toLowerCase() != word.toLowerCase() &&
            other.length != parts.length) {
          return _numeric(
              'Sprich „$example“ langsam. Wie viele Silben hörst du?',
              other.length);
        }
      }
    }
    if (task.subject == LearningSubject.sachkunde &&
        task.parameters['unit'] == 'Wasserkreislauf') {
      final answer = '${task.correctAnswer}'.toLowerCase();
      if (answer.contains('verdunst')) {
        return const LearningWayChallenge._(
            'Ein nasses Handtuch trocknet an der Luft. Was ist mit dem Wasser passiert?',
            ['Es ist gefroren.', 'Es ist verdunstet.', 'Es ist versickert.'],
            1);
      }
      if (answer.contains('niederschlag')) {
        return const LearningWayChallenge._(
            'Aus einer Wolke fallen Schneeflocken. Zu welcher Gruppe gehört das?',
            ['Niederschlag', 'Verdunstung', 'Grundwasser'],
            0);
      }
      return const LearningWayChallenge._(
          'Feuchte Luft kühlt hoch oben ab. Was kann aus dem unsichtbaren Wasserdampf entstehen?',
          ['Staub', 'Trockene Luft', 'Kleine Wassertröpfchen'],
          2);
    }
    return null;
  }

  static LearningWayChallenge _numeric(String prompt, int answer) {
    final others = [
      if (answer > 1) answer - 1,
      answer + 1,
      if (answer == 1) answer + 2
    ];
    final slot = answer % 3;
    final options = others.map((number) => '$number').toList()
      ..insert(slot, '$answer');
    return LearningWayChallenge._(prompt, List.unmodifiable(options), slot);
  }
}

/// Deliberately local practice. No task submission, reward or profile write.
class LearningWayTransfer extends StatefulWidget {
  const LearningWayTransfer({super.key, required this.challenge});
  final LearningWayChallenge challenge;

  @override
  State<LearningWayTransfer> createState() => _LearningWayTransferState();
}

class _LearningWayTransferState extends State<LearningWayTransfer> {
  bool _open = false;
  bool _correct = false;
  final _tried = <int>{};

  void _pick(int index) {
    if (_correct || _tried.contains(index)) return;
    setState(() {
      if (index == widget.challenge.correctIndex) {
        _correct = true;
      } else {
        _tried.add(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border:
              Border.all(color: LumoVisualTokens.cyan.withValues(alpha: .5)),
          borderRadius: BorderRadius.circular(15),
          color: const Color(0xff102d4c),
        ),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (!_open)
            Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  key: const ValueKey('learning-way-transfer'),
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: Colors.white),
                  onPressed: () => setState(() => _open = true),
                  icon: const Icon(Icons.explore_outlined),
                  label: const Text('Ähnliche Aufgabe ohne Hilfe'),
                ))
          else ...[
            Text(widget.challenge.prompt,
                style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w800,
                    fontSize: 16)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var index = 0;
                  index < widget.challenge.options.length;
                  index++)
                OutlinedButton(
                  key: ValueKey('learning-way-option-$index'),
                  onPressed: _correct || _tried.contains(index)
                      ? null
                      : () => _pick(index),
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: Colors.white),
                  child: Text(widget.challenge.options[index]),
                ),
            ]),
            if (_correct || _tried.isNotEmpty)
              Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      !_correct
                          ? 'Noch nicht. Versuch es noch einmal.'
                          : switch (_tried.length) {
                              0 => 'Beim ersten Versuch richtig.',
                              1 => 'Beim zweiten Versuch richtig.',
                              _ => 'Jetzt richtig.',
                            },
                      style: TextStyle(
                          color: _correct
                              ? const Color(0xffb5f0d7)
                              : Colors.white),
                    ),
                  )),
          ],
        ]),
      );
}
