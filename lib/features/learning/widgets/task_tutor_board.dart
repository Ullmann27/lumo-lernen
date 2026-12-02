import 'package:flutter/material.dart';

import '../../../core/lumo_voice.dart';
import '../../../core/lumo_voice_clips.dart';
import '../../../domain/learning/lumo_learning_domain.dart';
import '../../../widgets/baby_tutor/baby_tutor_audio.dart';
import '../../../widgets/baby_tutor/baby_tutor_mesh.dart';
import 'interactive_task_workspace.dart';

/// Describes the material the child currently sees. The lesson keeps the only
/// copy of the input, hint history and assessment.
class TaskTutorFrame {
  const TaskTutorFrame(this.instruction, this.items, this.focus,
      {this.objectId = 'learning-task'});

  final String instruction;
  final List<String> items;
  final int focus;
  final String objectId;

  factory TaskTutorFrame.forTask(TaskInstance task,
      TaskWorkspaceInteraction? event, int level, String hint) {
    final current = event?.taskId == task.taskInstanceId ? event : null;
    final state = current?.visibleState ?? const <String, Object?>{};
    if (state['kind'] == 'groups' && state['operation'] == 'division') {
      final counts = (state['allocations'] as List?)?.whereType<int>().toList();
      final supply = state['supply'];
      if (counts != null && counts.isNotEmpty && supply is int) {
        var least = 0, most = 0;
        for (var i = 1; i < counts.length; i++) {
          if (counts[i] < counts[least]) least = i;
          if (counts[i] > counts[most]) most = i;
        }
        final first = counts[most] == 0 && level <= 1 && supply > 0;
        final compare = state['divisionCompareGroups'] is List ||
            (supply == 0 && counts[least] != counts[most]);
        final ids = <int>{
          0,
          least,
          if (compare) most,
          if (counts.length <= 6) ...List.generate(counts.length, (i) => i),
        }.toList()
          ..sort();
        return TaskTutorFrame(
          first
              ? 'Nimm einen Stein aus dem Vorrat. Verteile die Steine reihum auf die Gruppen.'
              : compare
                  ? 'Vergleiche die Gruppen. Gib einen Stein aus der volleren Gruppe in die leerere.'
                  : supply == 0
                      ? 'Jede Gruppe hat gleich viele Steine. Zähle die Steine in einer einzigen Gruppe.'
                      : 'Zeig auf eine Gruppe mit den wenigsten Steinen. Sie ist als Nächstes dran.',
          [
            'Vorrat · $supply',
            for (final i in ids) 'Gruppe ${i + 1} · ${counts[i]}'
          ],
          first ? 0 : 1 + ids.indexOf(least),
          objectId: first ? 'group-supply' : 'group-$least',
        );
      }
    }
    if (state['kind'] == 'syllables' && state['word'] is String) {
      final word = state['word']! as String;
      final parts =
          (state['syllables'] as List?)?.whereType<String>().toList() ?? [];
      final arranged =
          (state['objectIds'] as List?)?.contains('syllable-workbench') ??
              false;
      if (arranged) {
        return TaskTutorFrame(
            'Lies die gelegten Teile von links nach rechts. Klingen sie wie das ganze Wort?',
            [word, 'Deine Silbenreihe'],
            1,
            objectId: 'syllable-workbench');
      }
      if (state['syllablesVisible'] == true && parts.isNotEmpty) {
        final selected =
            RegExp(r'^syllable-(\d+)$').firstMatch(current?.objectId ?? '');
        final index = ((selected == null ? null : int.tryParse(selected[1]!)) ??
                (state['activeSyllable'] as int?) ??
                0)
            .clamp(0, parts.length - 1);
        return TaskTutorFrame(
            'Sprich den markierten Wortteil. Hör genau hin, welcher Teil danach kommt.',
            parts,
            index,
            objectId: 'syllable-$index');
      }
      return TaskTutorFrame(
          'Sprich das Wort auf der Tafel langsam. Klatsche einmal für jede Silbe.',
          [word],
          0,
          objectId: 'word');
    }
    if (state['kind'] == 'water') {
      const stations = [
        'Wasser im See',
        'Wasserdampf in der Luft',
        'Tröpfchen in der Wolke',
        'Niederschlag'
      ];
      const talk = [
        'Schau auf den See. Wenn Wasser verdunstet, gelangt es als unsichtbarer Wasserdampf in die Luft.',
        'Hier ist Wasserdampf in der Luft. Kühlt die Luft ab, können winzige Wassertröpfchen entstehen.',
        'Schau auf die Wolke. Kleine Tröpfchen können zusammenstoßen und zu größeren Tropfen werden.',
        'Hier fällt Niederschlag. Ein Teil des Wassers fließt über Bäche und Flüsse zurück in einen See.',
      ];
      final i = ((state['waterStep'] as int?) ?? 0).clamp(0, 3);
      return TaskTutorFrame(talk[i], [stations[i]], 0,
          objectId: 'water-step-$i');
    }
    if (state['kind'] == 'bridge' &&
        state['representation'] == 'counters' &&
        state['inFrame'] is int &&
        state['inSupply'] is int) {
      final full = state['freePlaces'] == 0;
      final overflow = state['overflow'] as int? ?? 0;
      final target =
          full ? (overflow > 0 ? 'overflow' : 'supply') : 'ten-frame';
      return TaskTutorFrame(
          full
              ? 'Der Zehner ist voll. Zähle vom Zehner aus weiter.'
              : 'Schau auf das Zehnerfeld. Wie viele Plätze fehlen noch bis zehn?',
          [
            'Zehnerfeld · ${state['inFrame']}',
            'Vorrat · ${state['inSupply']}',
            if (overflow > 0) 'Daneben · $overflow'
          ],
          !full
              ? 0
              : overflow > 0
                  ? 2
                  : 1,
          objectId: target);
    }
    if (state['kind'] == 'groups' &&
        state['operation'] == 'multiplication' &&
        state['groupCount'] is int &&
        state['right'] is int) {
      final count = state['groupCount'] as int;
      final done = (state['countedGroups'] as List?) ?? const [];
      var index = 0;
      while (index + 1 < count && done.contains(index)) {
        index++;
      }
      return TaskTutorFrame(
          'Schau auf die markierte Reihe. Zähle in gleich großen Schritten weiter.',
          ['Reihe ${index + 1} von $count', '${state['right']} je Reihe'],
          0,
          objectId: 'times-group-$index');
    }
    if ((state['kind'] == 'numberLine' ||
            state['representation'] == 'numberLine') &&
        state['linePosition'] is int) {
      final position = state['linePosition'] as int;
      return TaskTutorFrame(
          'Betrachte deine Markierung auf dem Zahlenstrahl. Lies ab, auf welcher Zahl du stehst.',
          ['Deine Markierung · $position'],
          0,
          objectId: 'number-$position');
    }
    if (task.parameters['unit'] == 'Schriftliche Division') {
      final match = RegExp(r'^Schriftlich:\s*(\d{3})\s*:\s*([2-9])\s*=\s*\?$')
          .firstMatch(task.prompt);
      if (match != null) {
        final digits = match[1]!;
        final divisor = int.parse(match[2]!);
        final length = int.parse(digits[0]) >= divisor ? 1 : 2;
        final firstPart = digits.substring(0, length);
        final stage = (level - 1).clamp(0, 2);
        return TaskTutorFrame(
            const [
              'Beginne links. Nimm gerade so viele Ziffern, dass die Zahl mindestens so groß ist wie der Teiler.',
              'Wie oft passt der Teiler in diesen ersten Teil? Schreibe die erste Ziffer des Ergebnisses auf.',
              'Ziehe das passende Vielfache ab. Hole die nächste Ziffer herunter und teile weiter.'
            ][stage],
            [
              'Erster Teil · $firstPart',
              'Teiler · $divisor',
              'Nächste Ziffer · ${digits[length]}'
            ],
            stage,
            objectId: [
              'division-prefix',
              'division-divisor',
              'division-next-digit'
            ][stage]);
      }
    }
    final detail = current?.explanation.trim() ?? '';
    return TaskTutorFrame(
        hint.isNotEmpty
            ? hint
            : detail.isNotEmpty
                ? detail
                : InteractiveTaskWorkspace.goalFor(task),
        [
          if (detail.isNotEmpty && detail != hint)
            detail
          else
            InteractiveTaskWorkspace.goalFor(task)
        ],
        0,
        objectId: current?.objectId ?? 'learning-task');
  }
}

class TaskTutorBoard extends StatelessWidget {
  const TaskTutorBoard(
      {super.key,
      required this.task,
      required this.frame,
      this.hintMethod,
      this.sharedHint = false,
      required this.quiet,
      required this.voice,
      required this.ownsVoice,
      required this.onRepeat,
      required this.onNext,
      required this.onClose});
  final TaskInstance task;
  final String? hintMethod;
  final bool sharedHint;
  final TaskTutorFrame frame;
  final bool quiet;
  final LumoVoice? voice;
  final bool Function(String text) ownsVoice;
  final VoidCallback onRepeat, onNext, onClose;

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xff183c3b),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    const Expanded(
                        child: Text('Mit Baby-Lumo an der Tafel',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800))),
                    IconButton(
                        onPressed: onClose,
                        tooltip: 'Tafel schließen',
                        color: Colors.white,
                        icon: const Icon(Icons.close))
                  ]),
                  Text(task.prompt,
                      key: const ValueKey('tutor-board-prompt'),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w700)),
                  LayoutBuilder(builder: (context, bounds) {
                    final size = (bounds.maxWidth * .38).clamp(94.0, 198.0);
                    return Row(children: [
                      SizedBox(
                          width: size,
                          child: AnimatedBuilder(
                              animation: Listenable.merge([
                                if (voice != null) ...[
                                  voice!.playbackPosition,
                                  voice!.clipMouth,
                                  voice!.status,
                                  voice!.mediaAudibility
                                ]
                              ]),
                              builder: (context, _) {
                                final speaking = voice != null &&
                                    voice!.status.value ==
                                        VoiceStatus.speaking &&
                                    voice!.mediaAudible &&
                                    ownsVoice(frame.instruction);
                                final clip = speaking &&
                                        voice!.identity ==
                                            LumoVoiceIdentity.freeOffline
                                    ? LumoVoiceClips.freeLookup(
                                        frame.instruction)
                                    : null;
                                return BabyTutorModelView(
                                    height: size * 1.25,
                                    closeUp: true,
                                    interactive: false,
                                    motionClip: frame.items.length > 1 ||
                                            frame.objectId != 'learning-task'
                                        ? 'tutor_point_left'
                                        : 'tutor_talk_gesture',
                                    beforeMotion: frame.objectId.startsWith('number-')
                                        ? const [
                                            'tutor_jog_in_place',
                                            'tutor_soft_stop'
                                          ]
                                        : const [],
                                    replay: frame.objectId.startsWith('number-')
                                        ? frame.items.first.hashCode
                                        : frame.focus,
                                    line: TutorLine.bridge,
                                    marked: true,
                                    mouth:
                                        clip?.visemeAt(voice!.mediaPosition) ??
                                            'rest',
                                    quiet: quiet);
                              })),
                      Expanded(
                          child: Wrap(spacing: 5, runSpacing: 5, children: [
                        for (var i = 0; i < frame.items.length; i++)
                          Semantics(
                              selected: i == frame.focus,
                              child: AnimatedContainer(
                                  key: i == frame.focus
                                      ? ValueKey(
                                          'tutor-target-${frame.objectId}')
                                      : null,
                                  duration: quiet
                                      ? Duration.zero
                                      : const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 5),
                                  decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                          color: i == frame.focus
                                              ? const Color(0xffffcc69)
                                              : Colors.white30,
                                          width: 2)),
                                  child: Text(frame.items[i],
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700)))),
                      ])),
                    ]);
                  }),
                  if (sharedHint && hintMethod != null)
                    Text(hintMethod!,
                        key: const ValueKey('lumo-hint-method'),
                        style: const TextStyle(
                            color: Color(0xffffd675),
                            fontWeight: FontWeight.w800)),
                  Semantics(
                      key: const ValueKey('tutor-board-instruction-region'),
                      liveRegion: true,
                      child: Text(frame.instruction,
                          key: sharedHint
                              ? const ValueKey('lumo-hint-readable-text')
                              : const ValueKey('tutor-board-instruction'),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              height: 1.35))),
                  Wrap(spacing: 8, runSpacing: 4, children: [
                    TextButton.icon(
                        key: const ValueKey('tutor-board-replay'),
                        onPressed: onRepeat,
                        icon: const Icon(Icons.replay),
                        label: const Text('Langsam wiederholen'),
                        style: TextButton.styleFrom(
                            foregroundColor: Colors.white,
                            minimumSize: const Size(48, 48))),
                    FilledButton(
                        key: const ValueKey('tutor-board-next'),
                        onPressed: onNext,
                        child: const Text('Nächster Hinweis')),
                  ]),
                ])),
      );
}
