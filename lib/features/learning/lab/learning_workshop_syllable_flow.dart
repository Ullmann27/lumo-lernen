import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/primary_school_word_data.dart';
import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/design/lumo_motion.dart';
import '../../../widgets/design/lumo_task_motion.dart';
import '../../../widgets/design/lumo_task_object_art.dart';
import 'learning_workshop_catalog.dart';
import 'lumo_syllable_magic_demo.dart';

// ════════════════════════════════════════════════════════════════════════
// A07 – Silben bauen als geführter, sanft animierter Lernablauf
// ════════════════════════════════════════════════════════════════════════
// Schließt an die vorhandene Lernwerkstatt an und erfindet keine Wörter:
//   * Wörter und Silbentrennung stammen aus [PrimarySchoolWordData]
//     (ausdrücklich hinterlegte Sprechsilben, österreichischer Wortschatz,
//     z. B. Ma-ril-le). Ein Wort ohne hinterlegte Silben wird nicht gezeigt.
//   * Eingebunden in die Führung `guide-g1-syllables` („Wörter in
//     Sprechstücke teilen“, Banane).
//   * Bewegung: [LumoTaskReveal] und [LumoEquationReveal] aus #581.
// Die Bewegung ist nur Darstellung; die fachliche Wahrheit liegt im
// [SyllableFlowController]. Kein Schreiben in Profil, Belohnung oder
// Lernstand; Schreibtrainer und Journal bleiben unberührt.
// ════════════════════════════════════════════════════════════════════════

/// Präsentationszustände einer Aufgabe (Masterauftrag 6.2).
enum SyllablePhase {
  prepare,
  introduce,
  interactive,
  checking,
  feedback,
  complete,
  next,
}

enum SyllableFeedbackKind {
  correct,

  /// Gleiche Silben, nur Groß-/Kleinschreibung vertauscht (ma – Ma).
  capitalFirst,

  /// Anfang stimmt, Reihenfolge danach nicht.
  orderAfterStart,

  /// Falsche erste Silbe.
  wrongStart,
}

@immutable
class SyllableFeedback {
  const SyllableFeedback(this.kind, this.message, this.wrongSlots);

  /// Die erste Stelle (0-basiert), an der die Reihe vom Wort abweicht; dort
  /// zeigt die Werkstatt den Fehler, die übrigen Stellen bleiben ruhig.
  int? get firstWrong =>
      wrongSlots.isEmpty ? null : wrongSlots.reduce((a, b) => a < b ? a : b);
  final SyllableFeedbackKind kind;
  final String message;

  /// Positionen, an denen ein falsches Sprechstück liegt.
  final Set<int> wrongSlots;
  bool get correct => kind == SyllableFeedbackKind.correct;
}

/// Ein Wort aus dem bestehenden Wortschatz mit hinterlegten Sprechsilben.
@immutable
class SyllableTask {
  const SyllableTask._(this.word, this.article, this.syllables,
      {this.transfer = false});

  /// Liefert null, wenn das Wort keine hinterlegten Silben hat.
  static SyllableTask? fromWordData(String word, {bool transfer = false}) {
    final entry = PrimarySchoolWordData.dictionary[word];
    if (entry == null ||
        entry.syllables.length < 2 ||
        entry.syllables.join() != word) {
      return null;
    }
    return SyllableTask._(word, entry.article, entry.syllables,
        transfer: transfer);
  }

  final String word;
  final String article;
  final List<String> syllables;
  final bool transfer;

  /// Reihenfolge der Bausteine im Vorrat: um eins verschoben, damit die
  /// Lösung nie schon fertig daliegt (deterministisch, testbar).
  List<int> get shuffled => [
        for (var i = 1; i <= syllables.length; i++) i % syllables.length,
      ];

  /// Zeile, wie sie das Kind liest: „Ba – na – ne“.
  String spoken(Iterable<int> order) =>
      order.map((i) => syllables[i]).join(' – ');

  String get chain => spoken(List.generate(syllables.length, (i) => i));

  /// Geprüft wird der Text, nicht der Index: Bei „Ma – ma“ zählt die Folge.
  bool accepts(List<int> order) =>
      order.length == syllables.length &&
      order.map((i) => syllables[i]).join() == word;

  SyllableFeedback evaluate(List<int> order) {
    if (accepts(order)) {
      return SyllableFeedback(
        SyllableFeedbackKind.correct,
        'Richtig: $chain. Die ${syllables.length} Sprechstücke ergeben '
        'das Wort $word.',
        const {},
      );
    }
    final placed = order.map((i) => syllables[i]).toList();
    final wrong = {
      for (var i = 0; i < placed.length; i++)
        if (placed[i] != syllables[i]) i,
    };
    final read = placed.join('-');
    if (placed.join().toLowerCase() == word.toLowerCase()) {
      return SyllableFeedback(
        SyllableFeedbackKind.capitalFirst,
        'Die Laute stimmen schon! $word ist ein Namenwort und beginnt groß. '
        'Das Stück mit dem großen Anfangsbuchstaben „${syllables.first}“ '
        'kommt nach vorne.',
        wrong,
      );
    }
    if (placed.first == syllables.first) {
      final first = wrong.reduce((a, b) => a < b ? a : b);
      return SyllableFeedback(
        SyllableFeedbackKind.orderAfterStart,
        'Lies deine Reihe: „$read“. Bis Stelle $first passt alles. '
        'An Stelle ${first + 1} ist es zum '
        'ersten Mal vertauscht: Dort liegt „${placed[first]}“. '
        'Sprich $word langsam und hör, was nach „${syllables[first - 1]}“ kommt. '
        'Tippe ein Stück an, um es zurückzulegen.',
        wrong,
      );
    }
    return SyllableFeedback(
      SyllableFeedbackKind.wrongStart,
      'Gut, alle Stücke liegen schon da. Lies deine Reihe laut: „$read“. '
      'Klingt das wie $word? Hör genau auf den Anfang des Wortes. '
      'Tippe ein Stück an, um es zurückzulegen.',
      wrong,
    );
  }

  /// Hint 1 (Impuls), Hint 2 (Silbenbögen), Hint 3 (angeleitetes Beispiel
  /// mit einem anderen Wort).
  List<String> hints(SyllableTask example) => [
        'Sprich $word langsam und klatsche dazu. Wie viele Sprechstücke '
            'hörst du, und welches kommt zuerst?',
        'Schau auf die Silbenbögen: $word hat ${syllables.length} '
            'Sprechstücke. Das erste ist „${syllables.first}“.',
        'Ein Beispiel mit einem anderen Wort: ${example.word} sprichst du '
            '${example.chain}. Zuerst „${example.syllables.first}“, dann '
            '${example.syllables.skip(1).map((s) => '„$s“').join(', dann ')}. '
            'Mach es mit $word genauso.',
      ];
}

/// Feste Zuordnung Führung → Wörter (alle aus [PrimarySchoolWordData]).
abstract final class WorkshopSyllableTasks {
  static const guideId = 'guide-g1-syllables';

  /// Ma-ma, Son-ne, Ba-na-ne; Transfer: Ma-ril-le (österreichisch).
  static const words = ['Mama', 'Sonne', 'Banane'];
  static const transferWord = 'Marille';

  /// Beispielwort für Hilfe 3 (nicht Teil der Aufgaben).
  static const exampleWord = 'Hase';

  static List<SyllableTask>? forGuide(WorkshopGuide guide) {
    if (guide.id != guideId) return null;
    final tasks = [
      for (final word in words) SyllableTask.fromWordData(word),
      SyllableTask.fromWordData(transferWord, transfer: true),
    ].whereType<SyllableTask>().toList(growable: false);
    return tasks.isEmpty ? null : tasks;
  }

  static SyllableTask get example => SyllableTask.fromWordData(exampleWord)!;
}

/// Fachliche Ablaufsteuerung, ohne Timer und ohne Widgets.
class SyllableFlowController extends ChangeNotifier {
  SyllableFlowController(this.tasks, {this.onTaskCompleted})
      : assert(tasks.isNotEmpty);

  final List<SyllableTask> tasks;

  /// Wird je Aufgabe höchstens einmal aufgerufen (idempotent).
  final ValueChanged<SyllableTask>? onTaskCompleted;

  final Set<String> _completed = {};
  final List<int> _placed = [];
  int _index = 0;
  int _hint = 0;
  int _attempts = 0;
  int _generation = 0;
  SyllablePhase _phase = SyllablePhase.prepare;
  SyllableFeedback? _feedback;
  bool _disposed = false;

  int get index => _index;
  SyllableTask get task => tasks[_index];
  SyllablePhase get phase => _phase;
  List<int> get placed => List.unmodifiable(_placed);
  List<int> get available =>
      task.shuffled.where((i) => !_placed.contains(i)).toList();
  int get hintLevel => _hint;
  int get attempts => _attempts;
  int get generation => _generation;
  SyllableFeedback? get feedback => _feedback;
  bool get isLast => _index == tasks.length - 1;
  bool get finished => _phase == SyllablePhase.complete && isLast;
  bool get solved =>
      _phase == SyllablePhase.complete || (_feedback?.correct ?? false);

  bool get canEdit =>
      _phase == SyllablePhase.introduce ||
      _phase == SyllablePhase.interactive ||
      (_phase == SyllablePhase.feedback && !(_feedback?.correct ?? false));

  void _set(void Function() change) {
    if (_disposed) return;
    change();
    notifyListeners();
  }

  void introduce() {
    if (_phase != SyllablePhase.prepare) return;
    _set(() => _phase = SyllablePhase.introduce);
  }

  void introduced(int generation) {
    if (generation != _generation || _phase != SyllablePhase.introduce) {
      return;
    }
    _set(() => _phase = SyllablePhase.interactive);
  }

  /// Ein Baustein aus dem Vorrat an die nächste freie Stelle.
  void place(int syllable) {
    if (!canEdit ||
        syllable < 0 ||
        syllable >= task.syllables.length ||
        _placed.contains(syllable)) {
      return;
    }
    _set(() {
      _placed.add(syllable);
      _phase = SyllablePhase.interactive;
    });
    if (_placed.length == task.syllables.length) _check();
  }

  /// Ein gelegter Baustein zurück in den Vorrat.
  void remove(int syllable) {
    if (!canEdit || !_placed.contains(syllable)) return;
    _set(() {
      _placed.remove(syllable);
      _phase = SyllablePhase.interactive;
    });
  }

  void requestHint() {
    if (solved || _hint >= 3) return;
    _set(() => _hint++);
  }

  /// Wort vollständig → prüfen → rückmelden (keine Bewertung vorher).
  void _check() {
    _set(() => _phase = SyllablePhase.checking);
    final result = task.evaluate(_placed);
    _set(() {
      _attempts++;
      _feedback = result;
      if (!result.correct && _attempts >= 2 && _hint < 2) _hint = 2;
      _phase = SyllablePhase.feedback;
    });
  }

  void complete(int generation) {
    if (generation != _generation ||
        _phase != SyllablePhase.feedback ||
        !(_feedback?.correct ?? false)) {
      return;
    }
    _set(() => _phase = SyllablePhase.complete);
    if (_completed.add(task.word)) onTaskCompleted?.call(task);
  }

  void next() {
    if (_phase != SyllablePhase.complete || isLast) return;
    _set(() => _phase = SyllablePhase.next);
    _set(() {
      _index++;
      _reset();
    });
  }

  void restart() => _set(() {
        _index = 0;
        _reset();
      });

  void _reset() {
    _generation++;
    _placed.clear();
    _hint = 0;
    _attempts = 0;
    _feedback = null;
    _phase = SyllablePhase.prepare;
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}

const _ink = LumoVisualTokens.white;
const _muted = Color(0xFFDAE8F5);
const _violet = Color(0xFFA899FF);
const _gold = Color(0xFFFFD182);
const _retry = Color(0xFFFFB977);
const _body =
    TextStyle(fontFamily: 'Nunito', color: _muted, fontSize: 16, height: 1.4);
const _strong = TextStyle(
    fontFamily: 'Nunito',
    color: _ink,
    fontSize: 19,
    height: 1.35,
    fontWeight: FontWeight.w900);
const _tileStyle = TextStyle(
    fontFamily: 'Nunito',
    color: _ink,
    fontSize: 26,
    height: 1.1,
    fontWeight: FontWeight.w900);
const _wordStyle = TextStyle(
    fontFamily: 'Nunito',
    color: _ink,
    fontSize: 30,
    height: 1.2,
    fontWeight: FontWeight.w900);

/// Silben bauen in der Lernwerkstatt.
class WorkshopSyllableFlow extends StatefulWidget {
  const WorkshopSyllableFlow({
    super.key,
    required this.tasks,
    this.enabled = true,
    this.reduceMotion = false,
    this.onTaskCompleted,
    this.onReadInstruction,
    this.onStopInstruction,
  });

  // Exact original-fox clip. No exercise word or solution belongs in the
  // instruction audio, including during the independent transfer.
  static const instruction =
      'Sprich das Wort auf der Tafel langsam. Klatsche einmal für jede Silbe.';

  final VoidCallback? onReadInstruction;
  final VoidCallback? onStopInstruction;
  final List<SyllableTask> tasks;
  final bool enabled;
  final bool reduceMotion;
  final ValueChanged<SyllableTask>? onTaskCompleted;

  @override
  State<WorkshopSyllableFlow> createState() => WorkshopSyllableFlowState();
}

@visibleForTesting
class WorkshopSyllableFlowState extends State<WorkshopSyllableFlow> {
  late final SyllableFlowController controller = SyllableFlowController(
    widget.tasks,
    onTaskCompleted: (task) => widget.onTaskCompleted?.call(task),
  );
  Timer? _timer;

  /// Zweiter Weg nach einem Fehler: Mitklatschen. Jeder Klatscher zeigt das
  /// nächste Sprechstück. Reine Hilfe, ändert keine Wertung.
  bool _clapOpen = false;
  int _claps = 0;
  Object? _clapWord;

  /// Einführung: Wort und Bausteine stehen nach ≤ 0,8 s.
  static const introDuration = Duration(milliseconds: 800);

  bool get _reduced => widget.reduceMotion || LumoMotion.reduced(context);

  @override
  void initState() {
    super.initState();
    controller.addListener(_changed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _schedule();
  }

  @override
  void didUpdateWidget(covariant WorkshopSyllableFlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) _timer?.cancel();
    _schedule();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    _schedule();
  }

  void _schedule() {
    if (!widget.enabled) return;
    final generation = controller.generation;
    switch (controller.phase) {
      case SyllablePhase.prepare:
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || controller.generation != generation) return;
          controller.introduce();
        });
      case SyllablePhase.introduce:
        _timer?.cancel();
        if (_reduced) {
          controller.introduced(generation);
        } else {
          _timer = Timer(introDuration, () {
            if (mounted) controller.introduced(generation);
          });
        }
      case SyllablePhase.feedback when controller.feedback?.correct ?? false:
        _timer?.cancel();
        if (_reduced) {
          controller.complete(generation);
        } else {
          _timer = Timer(LumoTaskMotion.equation, () {
            if (mounted) controller.complete(generation);
          });
        }
      default:
        break;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    controller.removeListener(_changed);
    controller.dispose();
    super.dispose();
  }

  void restart() {
    _timer?.cancel();
    widget.onStopInstruction?.call();
    controller.restart();
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final task = c.task;
    final reduced = _reduced;
    final enabled = widget.enabled;
    final revealKey = (c.generation, task.word);
    final example = task.word == WorkshopSyllableTasks.exampleWord
        ? SyllableTask.fromWordData('Sonne')!
        : WorkshopSyllableTasks.example;
    final hints = task.hints(example);
    final feedback = c.feedback;
    final solved = c.solved;
    // Only while the checked row is unchanged: after a piece is taken back
    // the old slot index may already hold the right piece.
    final firstWrong =
        c.phase == SyllablePhase.feedback && feedback?.correct == false
            ? feedback!.firstWrong
            : null;
    if (_clapWord != revealKey) {
      _clapWord = revealKey;
      _clapOpen = false;
      _claps = 0;
    }
    final showExample = !task.transfer || c.hintLevel > 0;
    final hasPicture = (!task.transfer || solved) &&
        LumoTaskObjectArt.assetForName(task.word) != null;

    Widget tile(int syllable,
            {required String key,
            required String label,
            VoidCallback? onTap,
            Color accent = _violet}) =>
        _SyllableTile(
          key: ValueKey(key),
          text: task.syllables[syllable],
          label: label,
          accent: accent,
          onTap: enabled ? onTap : null,
        );

    return RepaintBoundary(
      child: Container(
        key: const ValueKey('syllable-flow'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF173F63), Color(0xFF102A49)]),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF6ACBE3)),
        ),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(
              '${task.transfer ? 'Transfer' : 'Silben bauen'} · Wort '
              '${c.index + 1} von ${c.tasks.length}',
              style: const TextStyle(
                  fontFamily: 'Nunito',
                  color: _violet,
                  fontSize: 14,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text('Baue das Wort: ${task.article} ${task.word}', style: _strong),
          const SizedBox(height: 6),
          const Text(
              'Tippe die Sprechstücke in der richtigen Reihenfolge an oder '
              'ziehe sie in die Wortzeile. Sprich jedes Stück leise mit.',
              style: _body),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              const Tooltip(
                message: 'Klatsche für jedes Sprechstück',
                child: Icon(Icons.back_hand_rounded,
                    key: ValueKey('syllable-clap-cue'), color: _gold),
              ),
              const Tooltip(
                message: 'Tippe die Stücke an',
                child: Icon(Icons.touch_app_rounded,
                    key: ValueKey('syllable-tap-cue'), color: _violet),
              ),
              if (widget.onReadInstruction != null)
                IconButton(
                  key: const ValueKey('syllable-read-instruction'),
                  tooltip: 'Anleitung anhören',
                  icon: const Icon(Icons.volume_up_rounded),
                  color: _ink,
                  onPressed: enabled ? widget.onReadInstruction : null,
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (hasPicture)
            LumoTaskReveal(
              revealKey: revealKey,
              reduced: reduced,
              child: Center(
                child: LumoTaskObjectArt(
                    name: task.word,
                    size: 96,
                    semanticLabel: 'Bild: ${task.word}'),
              ),
            ),
          if (enabled && showExample)
            LumoSyllableMagicDemo(
              key: ValueKey(('syllable-demo', revealKey)),
              word: example.word,
              parts: example.syllables,
              reduced: reduced,
            ),
          // Wortzeile: gelegte Silben mit Silbenbögen; Ziel für Ziehen.
          DragTarget<int>(
            onWillAcceptWithDetails: (details) =>
                enabled && c.canEdit && !c.placed.contains(details.data),
            onAcceptWithDetails: (details) => c.place(details.data),
            builder: (context, candidates, _) => Container(
              key: const ValueKey('syllable-word-row'),
              constraints: const BoxConstraints(minHeight: 96),
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF09233D),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                    color: candidates.isNotEmpty
                        ? _gold
                        : _violet.withValues(alpha: .6),
                    width: candidates.isNotEmpty ? 2 : 1),
              ),
              child: Semantics(
                label:
                    'Wortzeile: ${c.placed.isEmpty ? 'leer' : task.spoken(c.placed)}',
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 8,
                  children: [
                    for (var slot = 0; slot < task.syllables.length; slot++)
                      if (slot < c.placed.length)
                        LumoTaskReveal(
                          key: ValueKey(('placed', revealKey, c.placed[slot])),
                          revealKey: (revealKey, c.placed[slot]),
                          reduced: reduced,
                          from: const Offset(0, .8),
                          fromScale: .7,
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                            tile(c.placed[slot],
                                key: 'syllable-placed-$slot',
                                label:
                                    'Gelegt an Stelle ${slot + 1}: ${task.syllables[c.placed[slot]]}, '
                                    'antippen zum Zurücklegen',
                                accent: solved
                                    ? _gold
                                    : firstWrong == slot
                                        ? _retry
                                        : _violet,
                                onTap: () => c.remove(c.placed[slot])),
                            if (firstWrong == slot)
                              Text('↑ hier zuerst',
                                  key: ValueKey('syllable-first-wrong-$slot'),
                                  style: _strong.copyWith(
                                      fontSize: 13, color: _retry)),
                            if (solved || c.hintLevel >= 2)
                              _SyllableArc(
                                  key: ValueKey('syllable-arc-$slot'),
                                  color: solved ? _gold : _violet),
                          ]),
                        )
                      else
                        _EmptySlot(
                          key: ValueKey('syllable-slot-$slot'),
                          showArc: c.hintLevel >= 2,
                          firstHint: slot == 0 && c.hintLevel >= 2
                              ? task.syllables.first
                              : null,
                        ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          // Vorrat: Silben fliegen gestaffelt herein.
          Text('Sprechstücke', style: _strong.copyWith(fontSize: 15)),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (i, syllable) in task.shuffled.indexed)
                if (!c.placed.contains(syllable))
                  LumoTaskReveal(
                    key: ValueKey(('bank', revealKey, syllable)),
                    revealKey: revealKey,
                    reduced: reduced,
                    delay: LumoTaskMotion.materialDelay +
                        LumoTaskMotion.answerStagger * i,
                    from: Offset(i.isEven ? -.6 : .6, .5),
                    child: Draggable<int>(
                      data: syllable,
                      maxSimultaneousDrags: enabled && c.canEdit ? 1 : 0,
                      feedback: Material(
                        type: MaterialType.transparency,
                        child: _SyllableTile(
                            text: task.syllables[syllable],
                            label: task.syllables[syllable],
                            accent: _gold,
                            onTap: null),
                      ),
                      childWhenDragging: Opacity(
                        opacity: .3,
                        child: _SyllableTile(
                            text: task.syllables[syllable],
                            label: task.syllables[syllable],
                            accent: _violet,
                            onTap: null),
                      ),
                      child: tile(syllable,
                          key: 'syllable-bank-$syllable',
                          label:
                              'Sprechstück ${task.syllables[syllable]}, in die Wortzeile legen',
                          onTap: c.canEdit ? () => c.place(syllable) : null),
                    ),
                  ),
            ],
          ),
          const SizedBox(height: 14),
          if (solved)
            Semantics(
              liveRegion: true,
              child: Center(
                child: LumoEquationReveal(
                  key: ValueKey(('syllable-word', revealKey)),
                  text: '${task.chain} = ?',
                  solution: task.word,
                  style: _wordStyle,
                  reduced: reduced,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          if (feedback != null) ...[
            const SizedBox(height: 10),
            LumoTaskReveal(
              key: ValueKey(('syllable-feedback', c.attempts, revealKey)),
              revealKey: (c.attempts, revealKey),
              reduced: reduced,
              from: const Offset(0, .2),
              child: _Message(
                key: const ValueKey('syllable-feedback'),
                text: feedback.message,
                accent: feedback.correct ? _gold : _retry,
              ),
            ),
          ],
          if (_clapOpen && !solved) ...[
            const SizedBox(height: 10),
            _ClapPanel(
              key: const ValueKey('syllable-clap-panel'),
              syllables: task.syllables,
              claps: _claps,
              reduced: reduced,
              onClap: _claps < task.syllables.length
                  ? () => setState(() => _claps++)
                  : null,
            ),
          ],
          if (c.hintLevel > 0 && !solved) ...[
            const SizedBox(height: 10),
            for (var level = 1; level <= c.hintLevel; level++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: LumoTaskReveal(
                  revealKey: (level, revealKey),
                  reduced: reduced,
                  from: const Offset(0, .2),
                  child: _Message(
                    key: ValueKey('syllable-hint-$level'),
                    text: 'Hilfe $level: ${hints[level - 1]}',
                    accent: _violet,
                  ),
                ),
              ),
          ],
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (!solved)
                OutlinedButton.icon(
                  key: const ValueKey('syllable-hint'),
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48), foregroundColor: _ink),
                  onPressed: enabled && c.hintLevel < 3 ? c.requestHint : null,
                  icon: const Icon(Icons.lightbulb_outline_rounded),
                  label: Text(c.hintLevel == 0
                      ? 'Hilfe'
                      : c.hintLevel < 3
                          ? 'Noch eine Hilfe'
                          : 'Alle Hilfen offen'),
                ),
              if (!solved && feedback?.correct == false && !_clapOpen)
                OutlinedButton.icon(
                  key: const ValueKey('syllable-clap'),
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48), foregroundColor: _ink),
                  onPressed: enabled
                      ? () => setState(() {
                            _clapOpen = true;
                            _claps = 0;
                          })
                      : null,
                  icon: const Icon(Icons.back_hand_rounded),
                  label: const Text('Mitklatschen'),
                ),
              if (c.phase == SyllablePhase.complete && !c.isLast)
                FilledButton.icon(
                  key: const ValueKey('syllable-next'),
                  style:
                      FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: enabled
                      ? () {
                          widget.onStopInstruction?.call();
                          c.next();
                        }
                      : null,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Nächstes Wort'),
                ),
              if (c.finished || c.index > 0)
                OutlinedButton.icon(
                  key: const ValueKey('syllable-restart'),
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48), foregroundColor: _ink),
                  onPressed: enabled ? restart : null,
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: const Text('Von vorn'),
                ),
            ],
          ),
          if (c.finished) ...[
            const SizedBox(height: 8),
            const Text(
                'Geschafft! Du hörst die Sprechstücke und verbindest sie '
                'zu einem Wort.',
                key: ValueKey('syllable-finished'),
                style: _body),
          ],
        ]),
      ),
    );
  }
}

class _SyllableTile extends StatelessWidget {
  const _SyllableTile({
    super.key,
    required this.text,
    required this.label,
    required this.accent,
    required this.onTap,
  });
  final String text, label;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Semantics(
          label: label,
          button: onTap != null,
          enabled: onTap != null,
          child: TextButton(
            onPressed: onTap,
            style: TextButton.styleFrom(
              minimumSize: const Size(64, 56),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              backgroundColor: const Color(0xFF14365A),
              disabledBackgroundColor: const Color(0xFF14365A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: accent, width: 2),
              ),
              animationDuration: Duration.zero,
            ),
            child: ExcludeSemantics(child: Text(text, style: _tileStyle)),
          ),
        ),
      );
}

class _EmptySlot extends StatelessWidget {
  const _EmptySlot({super.key, required this.showArc, this.firstHint});
  final bool showArc;
  final String? firstHint;

  @override
  Widget build(BuildContext context) => Semantics(
        label: firstHint == null
            ? 'Freier Platz'
            : 'Freier Platz, hier beginnt das Wort mit $firstHint',
        child: ExcludeSemantics(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 64,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: firstHint == null
                        ? const Color(0xFF325578)
                        : _gold.withValues(alpha: .8)),
              ),
              child: firstHint == null
                  ? null
                  : Text(firstHint!,
                      style: _tileStyle.copyWith(
                          color: _gold.withValues(alpha: .55))),
            ),
            if (showArc) const _SyllableArc(color: Color(0xFF6F7FB8)),
          ]),
        ),
      );
}

/// Silbenbogen unter einem Sprechstück (statisch gezeichnet).
class _SyllableArc extends StatelessWidget {
  const _SyllableArc({super.key, required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 60,
        height: 14,
        child: CustomPaint(painter: _ArcPainter(color)),
      );
}

class _ArcPainter extends CustomPainter {
  const _ArcPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(4, 2)
      ..quadraticBezierTo(size.width / 2, size.height * 1.6, size.width - 4, 2);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ArcPainter old) => old.color != color;
}

class _Message extends StatelessWidget {
  const _Message({super.key, required this.text, required this.accent});
  final String text;
  final Color accent;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF09233D),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accent.withValues(alpha: .8)),
          ),
          child: Text(text, style: _strong.copyWith(fontSize: 17)),
        ),
      );
}

/// Mitklatschen: ein großer Klatsch-Knopf, je Klatscher leuchtet ein
/// Silbenbogen auf und das Sprechstück erscheint in Sprechreihenfolge.
class _ClapPanel extends StatelessWidget {
  const _ClapPanel(
      {super.key,
      required this.syllables,
      required this.claps,
      required this.reduced,
      required this.onClap});

  final List<String> syllables;
  final int claps;
  final bool reduced;
  final VoidCallback? onClap;

  @override
  Widget build(BuildContext context) {
    final done = claps >= syllables.length;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0x2238BDF8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _violet.withValues(alpha: .6)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(
          done
              ? '${syllables.length} Klatscher. Lege die Stücke jetzt in dieser Reihenfolge.'
              : 'Sprich das Wort langsam und klatsche bei jedem Sprechstück.',
          textAlign: TextAlign.center,
          style: _strong.copyWith(fontSize: 15),
        ),
        const SizedBox(height: 10),
        Semantics(
          liveRegion: true,
          label: claps == 0
              ? 'Noch kein Klatscher'
              : 'Geklatscht: ${syllables.take(claps).join(', ')}',
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < syllables.length; i++)
                AnimatedContainer(
                  key: ValueKey('syllable-clap-beat-$i'),
                  duration: reduced
                      ? Duration.zero
                      : const Duration(milliseconds: 220),
                  constraints:
                      const BoxConstraints(minWidth: 56, minHeight: 48),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: i < claps
                        ? _gold.withValues(alpha: .9)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: i < claps ? _gold : _violet),
                  ),
                  child: ExcludeSemantics(
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(i < claps ? syllables[i] : '·',
                          style: _strong.copyWith(
                              fontSize: 18,
                              color:
                                  i < claps ? const Color(0xFF1A1033) : _ink)),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          key: const ValueKey('syllable-clap-beat'),
          style: FilledButton.styleFrom(minimumSize: const Size(160, 56)),
          onPressed: onClap,
          icon: const Icon(Icons.back_hand_rounded),
          label: Text(done ? 'Fertig geklatscht' : 'Klatsch'),
        ),
      ]),
    );
  }
}
