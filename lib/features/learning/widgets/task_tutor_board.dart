import 'package:flutter/material.dart';

import '../../../core/explain/lumo_explain_model.dart';
import '../../../core/lumo_voice.dart';
import '../../../core/primary_school_word_data.dart';
import '../../../domain/learning/lumo_learning_domain.dart';
import '../../../widgets/baby_tutor/lesson_presenter.dart';
import '../../../widgets/baby_tutor/lumo_board_pointing.dart';
import '../../../widgets/baby_tutor/lumo_teaching_board_surface.dart';
import '../../../widgets/holo/lumo_explain_holo.dart';
import '../../holo_lab/lumo_area_lab_link.dart';
import 'principle_material.dart';
import 'bridge_coach.dart';
import 'interactive_task_workspace.dart';
import 'halving_board_material.dart';
import '../lab/lumo_syllable_magic_demo.dart';

enum TutorQuestion {
  goal('Was soll ich herausfinden?'),
  meaning('Was bedeutet das?'),
  start('Wie fange ich an?'),
  next('Wie geht mein Versuch weiter?'),
  check('Wie prüfe ich meine Idee?');

  const TutorQuestion(this.label);
  final String label;
}

/// Describes the material the child currently sees. The lesson keeps the only
/// copy of the input, hint history and assessment.
class TaskTutorFrame {
  const TaskTutorFrame(
    this.instruction,
    this.items,
    this.focus, {
    this.objectId = 'learning-task',
    this.halfTotal,
    this.syllableExample,
    this.explanation,
  });

  /// Lumos Erklärung zu genau dieser Aufgabe. Sie liefert die Zeigeziele und
  /// das Holo-Bild der Tafel, wenn kein eigenes Arbeitsmaterial offen ist.
  final LumoTaskExplanation? explanation;
  final String instruction;
  final List<String> items;
  final int focus;
  final String objectId;
  final int? halfTotal;
  final String? syllableExample;

  static final _halfPrompt = RegExp(
    r'^\s*(?:was ist die hälfte von|halbiere)\s+(\d{1,4})\s*[?.!]?\s*$',
    caseSensitive: false,
  );

  factory TaskTutorFrame.forTask(TaskInstance task,
      TaskWorkspaceInteraction? event, int level, String hint,
      {TutorQuestion? question, LumoTaskExplanation? explanation}) {
    final current = event?.taskId == task.taskInstanceId ? event : null;
    final state = current?.visibleState ?? const <String, Object?>{};
    final half = _halfPrompt.firstMatch(task.prompt);
    final whole = half == null ? null : int.tryParse(half[1]!);
    if (whole != null && whole > 0) {
      final concrete = whole.isEven && whole <= 24;
      const groups = ['Vorrat', 'Linke Gruppe', 'Rechte Gruppe'];
      final instructions = switch (question) {
        TutorQuestion.goal => 'Finde heraus, wie viel in einer von zwei gleich großen Gruppen liegt.',
        TutorQuestion.meaning => 'Halbieren heißt, etwas in zwei gleich große Teile aufzuteilen.',
        TutorQuestion.check => 'Haben beide Gruppen gleich viele? Zusammen müssen sie wieder $whole ergeben.',
        _ when concrete => 'Lege abwechselnd einen Stein links und einen rechts ab. Was fällt dir an den beiden Gruppen auf?',
        _ => 'Teile $whole in zwei gleich große Gruppen. Prüfe danach, ob beide Gruppen zusammen wieder $whole ergeben.',
      };
      return TaskTutorFrame(instructions, groups,
          question == TutorQuestion.check ? 2 : 0,
          halfTotal: concrete ? whole : null,
          objectId: 'halving-shared-trays');
    }
    if (state['kind'] == 'subtraction' &&
        state['left'] is int &&
        state['right'] is int &&
        state['remaining'] is int &&
        state['removed'] is List) {
      final left = state['left'] as int, right = state['right'] as int;
      final removed = (state['removed'] as List).length;
      final remaining = state['remaining'] as int;
      final rest = right - removed;
      final step = rest == 0
          ? 'Du hast alle $right Steine weggelegt. Zähle die übrigen Steine.'
          : left > 10 && left - right < 10 && remaining > 10
              ? 'Schau auf die Steine über dem Zehner. Welche kannst du zuerst weglegen, damit zehn bleiben?'
              : removed > 0
                  ? '$removed von $right Steinen liegen schon auf der Seite. Wie viele sollst du noch wegnehmen?'
                  : 'Lege einen Stein zur Seite. Behalte im Blick, wie viele du insgesamt wegnehmen sollst.';
      final words = switch (question) {
        TutorQuestion.goal =>
          'Am Anfang liegen $left Steine da. $right sollen weg. Wie viele bleiben übrig?',
        TutorQuestion.start
            when left > 10 && left - right < 10 && removed == 0 =>
          'Finde die zehn Steine in den ersten beiden Reihen. Tippe danach auf einen Stein in der nächsten Reihe.',
        TutorQuestion.meaning =>
          'Minus heißt wegnehmen. Schau auf die Steine, die du zur Seite legst.',
        TutorQuestion.check =>
          'Zähle beide Gruppen. Sind zusammen wieder $left Steine da? Schau auch, ob genau $right auf der Seite liegen.',
        _ => step,
      };
      final aside = question == TutorQuestion.meaning ||
          question == TutorQuestion.check ||
          (removed > 0 && rest > 0);
      return TaskTutorFrame(
          words, ['Am Anfang · $left', 'Weggelegt · $removed'], aside ? 1 : 0,
          objectId: aside ? 'removed-tray' : 'remaining-tray');
    }
    if (question != null) {
      final base = TaskTutorFrame.forTask(task, event, level, hint,
          explanation: explanation);
      final item = base.items[base.focus];
      if (base.explanation case final own?) {
        // Antworten auf „Wo hängst du gerade?“ aus Lumos Erklärung zu dieser
        // Aufgabe, nicht aus allgemeinen Sätzen.
        final words = switch (question) {
          TutorQuestion.goal => own.goal,
          TutorQuestion.meaning => own.step(2),
          TutorQuestion.start => own.step(1),
          TutorQuestion.next => current?.explanation.trim().isNotEmpty == true
              ? current!.explanation
              : own.step(level + 1),
          TutorQuestion.check => own.check,
        };
        return TaskTutorFrame(words, base.items, base.focus,
            objectId: base.objectId, explanation: own);
      }
      final words = switch (question) {
        TutorQuestion.goal => InteractiveTaskWorkspace.goalFor(task),
        TutorQuestion.meaning => 'Schau auf „$item“. ${base.instruction}',
        TutorQuestion.start => base.instruction,
        TutorQuestion.next => current?.explanation.trim().isNotEmpty == true
            ? current!.explanation
            : base.instruction,
        TutorQuestion.check =>
          'Vergleiche deine Idee mit der Aufgabe: ${task.prompt} Schau dabei auf „$item“. Passt deine Antwort dazu?',
      };
      return TaskTutorFrame(words, base.items, base.focus,
          objectId: base.objectId, halfTotal: base.halfTotal,
          syllableExample: base.syllableExample);
    }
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
            for (final i in ids) 'Gruppe ${i + 1} · ${counts[i]}',
          ],
          first ? 0 : 1 + ids.indexOf(least),
          objectId: first ? 'group-supply' : 'group-$least',
        );
      }
    }
    if (state['kind'] == 'syllables' && state['word'] is String) {
      final word = state['word']! as String;
      final example = word.toLowerCase() == 'banane' ? 'Sonne' : 'Banane';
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
          objectId: 'syllable-workbench',
          syllableExample: example,
        );
      }
      if (state['syllablesVisible'] == true && parts.isNotEmpty) {
        final selected = RegExp(
          r'^syllable-(\d+)$',
        ).firstMatch(current?.objectId ?? '');
        final index = ((selected == null ? null : int.tryParse(selected[1]!)) ??
                (state['activeSyllable'] as int?) ??
                0)
            .clamp(0, parts.length - 1);
        return TaskTutorFrame(
          'Sprich den markierten Wortteil. Hör genau hin, welcher Teil danach kommt.',
          parts,
          index,
          objectId: 'syllable-$index',
          syllableExample: example,
        );
      }
      return TaskTutorFrame(
        'Sprich das Wort auf der Tafel langsam. Klatsche einmal für jede Silbe.',
        [word],
        0,
        objectId: 'word',
        syllableExample: example,
      );
    }
    if (state['kind'] == 'water') {
      const stations = [
        'Wasser im See',
        'Wasserdampf in der Luft',
        'Tröpfchen in der Wolke',
        'Niederschlag',
      ];
      const talk = [
        'Schau auf den See. Wenn Wasser verdunstet, gelangt es als unsichtbarer Wasserdampf in die Luft.',
        'Hier ist Wasserdampf in der Luft. Kühlt die Luft ab, können winzige Wassertröpfchen entstehen.',
        'Schau auf die Wolke. Kleine Tröpfchen können zusammenstoßen und zu größeren Tropfen werden.',
        'Hier fällt Niederschlag. Ein Teil des Wassers fließt über Bäche und Flüsse zurück in einen See.',
      ];
      final i = ((state['waterStep'] as int?) ?? 0).clamp(0, 3);
      return TaskTutorFrame(
        talk[i],
        [stations[i]],
        0,
        objectId: 'water-step-$i',
      );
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
          if (overflow > 0) 'Daneben · $overflow',
        ],
        !full
            ? 0
            : overflow > 0
                ? 2
                : 1,
        objectId: target,
      );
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
        objectId: 'times-group-$index',
      );
    }
    if (task.parameters['unit'] == 'Schriftliche Division') {
      final match = RegExp(
        r'^Schriftlich:\s*(\d{3})\s*:\s*([2-9])\s*=\s*\?$',
      ).firstMatch(task.prompt);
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
            'Ziehe das passende Vielfache ab. Hole die nächste Ziffer herunter und teile weiter.',
          ][stage],
          [
            'Erster Teil · $firstPart',
            'Teiler · $divisor',
            'Nächste Ziffer · ${digits[length]}',
          ],
          stage,
          objectId: [
            'division-prefix',
            'division-divisor',
            'division-next-digit',
          ][stage],
        );
      }
    }
    final detail = current?.explanation.trim() ?? '';
    if (explanation != null) {
      final step = (level.clamp(1, 3)) - 1;
      return TaskTutorFrame(
        hint.isNotEmpty
            ? hint
            : detail.isNotEmpty
                ? detail
                : explanation.steps[step],
        explanation.anchors,
        step.clamp(0, explanation.anchors.length - 1),
        objectId: current?.objectId ?? 'learning-task',
        explanation: explanation,
      );
    }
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
          InteractiveTaskWorkspace.goalFor(task),
      ],
      0,
      objectId: current?.objectId ?? 'learning-task',
    );
  }
}

class TaskTutorBoard extends StatelessWidget {
  const TaskTutorBoard({
    super.key,
    required this.task,
    required this.frame,
    this.hintMethod,
    this.startLesson = false,
    this.lastWrong,
    this.onModelSpeech,
    this.onStopModel,
    this.sharedHint = false,
    this.onQuestion,
    this.question,
    this.speechNotice,
    this.workspace,
    required this.quiet,
    required this.voice,
    required this.ownsVoice,
    required this.onRepeat,
    required this.onNext,
    required this.onClose,
  });
  final TaskInstance task;
  final Future<void> Function(String, bool)? onModelSpeech;
  final VoidCallback? onStopModel;
  final bool startLesson;
  final int? lastWrong;
  final String? hintMethod;
  final bool sharedHint;
  final ValueChanged<TutorQuestion>? onQuestion;
  final TutorQuestion? question;
  final String? speechNotice;
  final TaskWorkspaceInteraction? workspace;
  final TaskTutorFrame frame;
  final bool quiet;
  final LumoVoice? voice;
  final bool Function(String text) ownsVoice;
  final VoidCallback onRepeat, onNext, onClose;

  Widget _actor(double size, [String? cue, bool success = false]) {
    final text = cue ?? frame.instruction;
    return LumoBoardPointerOrigin(builder: (aim) => LessonPresenter(
      size: size,
      height: size * 1.25,
      voice: voice,
      ownedText: () => ownsVoice(text) ? text : null,
      beat: Object.hash(text, frame.focus),
      quiet: quiet,
      aim: aim,
      entrance: onQuestion == null,
      pointing: cue != null ||
          frame.items.length > 1 ||
          frame.objectId != 'learning-task',
      outcome: success ? true : null,
    ));
  }

  Widget _targetText(int index) {
    final label = frame.items[index];
    final text = Text(label, style: const TextStyle(
      color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700));
    if (index != frame.focus) return text;
    if (frame.explanation != null) {
      // Lumo zeigt auf eine Marke vor dem Etikett, damit der Zeigepunkt
      // keine Ziffer und keinen Buchstaben verdeckt.
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const LumoBoardPointerTarget(child: SizedBox(width: 10, height: 10)),
          const SizedBox(width: 6),
          Flexible(child: text),
        ],
      );
    }
    final separator = label.lastIndexOf('·');
    final actual = RegExp(r'\d+(?:[,.]\d+)?').allMatches(label, separator + 1).firstOrNull;
    return LumoBoardPointerTarget(
      characters: actual == null ? null : (actual.start, actual.end), child: text);
  }

  Widget _targets() => Wrap(
        spacing: 5,
        runSpacing: 5,
        children: [
          for (var i = 0; i < frame.items.length; i++)
            Semantics(
              selected: i == frame.focus,
              child: AnimatedContainer(
                key: i == frame.focus
                    ? ValueKey('tutor-target-${frame.objectId}')
                    : null,
                duration:
                    quiet ? Duration.zero : const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: i == frame.focus
                        ? const Color(0xffffcc69)
                        : Colors.white30,
                    width: 2,
                  ),
                ),
                child: _targetText(i),
              ),
            ),
        ],
      );

  Widget _questionPicker() => MenuAnchor(
    menuChildren: [
      for (final item in TutorQuestion.values)
        MenuItemButton(
          onPressed: () => onQuestion!(item),
          child: Text(item.label),
        ),
    ],
    builder: (context, controller, _) => TextButton(
      onPressed: () =>
          controller.isOpen ? controller.close() : controller.open(),
      style: TextButton.styleFrom(
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        backgroundColor: const Color(0x22FFFFFF),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Colors.white30),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10),
      ),
      child: Tooltip(
        message: 'Hilfe auswählen',
        child: Row(
          children: [
            const Icon(Icons.help_outline, color: Color(0xffffd783)),
            const SizedBox(width: 8),
            Expanded(child: Text(question?.label ?? 'Wo hängst du gerade?')),
            const Icon(Icons.expand_more),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final window = onQuestion != null;
    final rehearsal = window && onModelSpeech != null && onStopModel != null
        ? lessonFor(task, previous: lastWrong)
        : null;
    final phone = MediaQuery.sizeOf(context);
    final landscape =
        window && phone.height < 500 && phone.width > phone.height;
    final prompt = TweenAnimationBuilder<double>(
      key: ValueKey(task.taskInstanceId),
      tween: Tween(begin: quiet ? 1 : 0, end: 1),
      duration: quiet ? Duration.zero : const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (_, progress, child) => Transform.translate(
        offset: Offset((1 - progress) * 20, 0),
        child: child,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0x33000000),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Aufgabe',
              style: TextStyle(
                color: Color(0xffffd675),
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: .4,
              ),
            ),
            Text(
              task.prompt,
              key: const ValueKey('tutor-board-prompt'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                height: 1.15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
    final details = <Widget>[
      if (sharedHint && hintMethod != null)
        Text(
          hintMethod!,
          key: const ValueKey('lumo-hint-method'),
          style: const TextStyle(
            color: Color(0xffffd675),
            fontWeight: FontWeight.w800,
          ),
        ),
      Semantics(
        key: const ValueKey('tutor-board-instruction-region'),
        liveRegion: true,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          decoration: BoxDecoration(
            color: const Color(0x22FFFFFF),
            borderRadius: BorderRadius.circular(14),
            border: const Border(
              left: BorderSide(color: Color(0xffffcc69), width: 4),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Dein nächster Schritt',
                style: TextStyle(
                  color: Color(0xffffd675),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .4,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                frame.instruction,
                key: sharedHint
                    ? const ValueKey('lumo-hint-readable-text')
                    : const ValueKey('tutor-board-instruction'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
      if (frame.explanation case final own?) ...[
        // Der Name des Wegs gehört zu Lumos eigenen Stufen. Steht ein
        // bewährter Rechentipp auf der Tafel, bleibt nur das Bild.
        if (own.steps.contains(frame.instruction) ||
            frame.instruction == own.goal ||
            frame.instruction == own.check)
        Row(
          key: const ValueKey('lumo-explain-way'),
          children: [
            const Icon(Icons.route_rounded, color: Color(0xffffd675), size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Lumos Weg: ${own.way}',
                style: const TextStyle(
                  color: Color(0xffffd675),
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        if (own.model case final model?)
          LumoExplainHolo(
            key: ValueKey(('explain-holo', task.taskInstanceId)),
            model: model,
            quiet: quiet,
          ),
        if (LumoAreaLabLink.of(own.model) case final shape?)
          LumoAreaLabLink(model: shape, quiet: quiet),
      ],
      if (workspace case final event?
          when event.toggleSubtractionStone != null &&
              event.taskId == task.taskInstanceId)
        _BoardStones(event: event, quiet: quiet),
      if (frame.halfTotal case final total?)
        HalvingBoardMaterial(key: ValueKey(('halving', task.taskInstanceId)),
          total: total, quiet: quiet),
      if (frame.syllableExample case final word?)
        if (PrimarySchoolWordData.dictionary[word] case final example?)
          LumoSyllableMagicDemo(key: ValueKey(('syllables', task.taskInstanceId)),
            word: word, parts: example.syllables, reduced: quiet,
            showActor: false),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          TextButton.icon(
            key: const ValueKey('tutor-board-replay'),
            onPressed: onRepeat,
            icon: const Icon(Icons.replay),
            label: const Text('Langsam wiederholen'),
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 48),
            ),
          ),
          FilledButton(
            key: const ValueKey('tutor-board-next'),
            onPressed: onNext,
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            child: const Text('Nächster Hinweis'),
          ),
        ],
      ),
      if (speechNotice case final notice?)
        Semantics(
          liveRegion: true,
          child: Row(
            key: const ValueKey('tutor-board-speech-notice'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2, right: 8),
                child: Icon(Icons.volume_off_rounded,
                    color: Color(0xffffd675), size: 20),
              ),
              Expanded(
                child: Text(
                  notice,
                  style: const TextStyle(
                    color: Color(0xffffe7b0),
                    fontSize: 15,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
    ];

    Widget scroll(Widget child) => window
        ? SingleChildScrollView(
            primary: false,
            padding: const EdgeInsets.all(14),
            child: child,
          )
        : child;
    Widget column(List<Widget> children) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          children[i],
        ],
      ],
    );
    final material = LayoutBuilder(
      builder: (context, bounds) {
        if (landscape) {
          final size = (bounds.maxWidth * .31).clamp(96.0, 164.0);
          return Row(
            children: [
              _actor(size),
              Expanded(
                child: scroll(
                  column([
                    prompt,
                    _questionPicker(),
                    _targets(),
                    const SizedBox(height: 8),
                    ...details,
                  ]),
                ),
              ),
            ],
          );
        }
        // Auf kleinen Höhen darf Lumo die Schritte nicht aus dem Bild drängen.
        final byHeight = phone.height * .2;
        final wide = window && bounds.maxWidth >= 520;
        final size = wide
            ? (bounds.maxWidth * .3).clamp(140.0, 210.0)
            : window
            ? (bounds.maxWidth * .4).clamp(84.0, 190.0).clamp(0.0, byHeight)
            : (bounds.maxWidth * .38).clamp(94.0, 198.0);
        if (wide) {
          return scroll(
            column([
              prompt,
              _questionPicker(),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: size,
                    child: Column(children: [_actor(size), _targets()]),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: column(details)),
                ],
              ),
            ]),
          );
        }
        return scroll(
          column([
            prompt,
            if (window) _questionPicker(),
            Row(
              children: [
                _actor(size),
                Expanded(child: _targets()),
              ],
            ),
            ...details,
          ]),
        );
      },
    );
    final header = Padding(
        padding: const EdgeInsets.only(left: 14),
        child: Row(children: [
          Expanded(
              child: Semantics(
                  header: true,
                  child: Text(
                      sharedHint
                          ? 'Lumo erklärt'
                          : 'Mit Baby-Lumo an der Tafel',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800)))),
          IconButton(
              autofocus: window,
              tooltip: 'Tafel schließen',
              color: Colors.white,
              icon: const Icon(Icons.close),
              onPressed: onClose),
        ]));
    return LumoTeachingBoardSurface(
      child: LumoBoardPointing(quiet: quiet, child: Column(mainAxisSize: MainAxisSize.min, children: [
        header,
        if (window)
          Flexible(
            child: rehearsal == null
                ? material
                : BridgeCoach(
                    key: ValueKey(task.taskInstanceId),
                    task: rehearsal,
                    startNow: startLesson,
                    normal: material,
                    actor: (size, text, success) => _actor(size, text, success),
                    voice:voice,ownsVoice:ownsVoice,
                    say: onModelSpeech!,
                    stop: onStopModel!,
                    close: onClose,
                    quiet: quiet,
                  ),
          )
        else
          Padding(padding: const EdgeInsets.all(14), child: material),
      ])),
    );
  }
}

/// Two rows of five form a ten. Removing a stone leaves its place visible.
/// The stones that matter for the current step carry a soft gold ring.
class _BoardStones extends StatelessWidget {
  const _BoardStones({required this.event, required this.quiet});
  final TaskWorkspaceInteraction event;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final state = event.visibleState;
    final count = state['left'] as int;
    final total = state['right'] as int? ?? 0;
    final removed = (state['removed'] as List).whereType<int>().toSet();
    final rest = state['stillToRemove'] as int;
    final canRemove = rest > 0;
    // Über dem Zehner liegende Steine sind der Anfang des Zehnerübergangs.
    final overTen = count > 10 && count - total < 10 && rest > 0;
    bool focus(int i) => !removed.contains(i) && overTen && i >= 10;
    final status = rest == 0
        ? 'Alle $total weggelegt. Zähle jetzt die übrigen Steine.'
        : removed.isEmpty
        ? 'Noch nichts weggelegt. Du sollst $total Steine wegnehmen.'
        : '${removed.length} von $total weggelegt. Noch $rest.';
    Widget row(int start) => Row(
      children: [
        for (var i = start; i < start + 5; i++)
          Expanded(
            child: i >= count
                ? const SizedBox(height: 48)
                : Semantics(
                    label:
                        'Stein ${i + 1} ${removed.contains(i) ? "zurückholen" : "weglegen"}',
                    button: true,
                    selected: removed.contains(i),
                    child: InkWell(
                      key: ValueKey('board-stone-$i'),
                      onTap: removed.contains(i) || canRemove
                          ? () => event.toggleSubtractionStone!(i)
                          : null,
                      child: SizedBox(
                        height: 48,
                        child: Center(
                          child: AnimatedContainer(
                            duration: quiet
                                ? Duration.zero
                                : const Duration(milliseconds: 180),
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: focus(i)
                                  ? const [
                                      BoxShadow(
                                        color: Color(0xccffcc69),
                                        blurRadius: 8,
                                        spreadRadius: 2,
                                      ),
                                    ]
                                  : null,
                              border: Border.all(
                                width: 2,
                                color: removed.contains(i)
                                    ? Colors.white60
                                    : focus(i)
                                    ? Colors.white
                                    : const Color(0xffffdd92),
                              ),
                              color: removed.contains(i)
                                  ? Colors.transparent
                                  : const Color(0xffefb956),
                            ),
                            child: removed.contains(i)
                                ? const Icon(
                                    Icons.remove,
                                    color: Colors.white70,
                                    size: 18,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
      ],
    );
    Widget group(String? label, List<Widget> rows, {bool framed = false}) =>
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: framed ? const Color(0x22FFFFFF) : null,
            borderRadius: BorderRadius.circular(12),
            border: framed ? Border.all(color: Colors.white24) : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (label != null)
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ...rows,
            ],
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tippe auf einen Stein zum Weglegen oder Zurückholen.',
          style: TextStyle(color: Colors.white70, fontSize: 14),
        ),
        const SizedBox(height: 6),
        group(count > 10 ? 'Zehner' : null, [
          for (var start = 0; start < count && start < 10; start += 5)
            row(start),
        ], framed: true),
        if (count > 10)
          group('Darüber', [
            for (var start = 10; start < count; start += 5) row(start),
          ]),
        const SizedBox(height: 6),
        Semantics(
          liveRegion: true,
          child: Container(
            key: const ValueKey('board-stone-status'),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: rest == 0
                  ? const Color(0x3358C98A)
                  : const Color(0x22FFFFFF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  rest == 0 ? Icons.check_circle : Icons.touch_app,
                  size: 20,
                  color: rest == 0
                      ? const Color(0xff8be0b0)
                      : const Color(0xffffd675),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    status,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
