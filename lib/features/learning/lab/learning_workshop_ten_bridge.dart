import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/design/lumo_answer_crystal.dart';
import '../../../widgets/design/lumo_motion.dart';
import '../../../widgets/design/lumo_task_motion.dart';
import '../scenes/place_value/place_value_material.dart';
import 'learning_manipulatives.dart';
import 'learning_workshop_catalog.dart';
import 'learning_workshop_model_definitions.dart';

// ════════════════════════════════════════════════════════════════════════
// A06 – Zehnerübergang als geführter, sanft animierter Lernablauf
// ════════════════════════════════════════════════════════════════════════
// Schließt an die vorhandene Lernwerkstatt (#575) an und baut nichts neu:
//   * Fachliches Modell: [WorkshopBridgeModel] (start, addend, gap, total).
//   * Antwortprüfung und Fehlerhilfen: [WorkshopGuide.accepts] und
//     [WorkshopGuide.explanationForError] der Führung
//     `guide-g2-continuity-plus20` („Wie viel ist 8 + 7?“).
//   * Material: [QuantityBridgeBoard] (Zehnerfeld + Vorrat, antippbar,
//     48-dp-Ziele) und die Zehnerstange [PlaceValueRod] / [PlaceValueCube]
//     der Zehnerwerkstatt.
//   * Bewegung: [LumoEquationReveal] und [LumoTaskReveal] aus #581.
// Die Animation ist nur Darstellung; die fachliche Wahrheit liegt im
// [TenBridgeFlowController]. Nichts wird ins Profil, in Belohnungen oder in
// Lernstände geschrieben (wie das übrige Werkstattmodell).
// ════════════════════════════════════════════════════════════════════════

/// Präsentationszustände einer Aufgabe (Masterauftrag 6.2):
/// vorbereiten → einführen → interaktiv → Antwort prüfen →
/// erklären/rückmelden → abschließen → nächste Aufgabe.
enum TenBridgePhase {
  prepare,
  introduce,
  interactive,
  checking,
  feedback,
  complete,
  next,
}

/// Art der Rückmeldung nach einer Antwort.
enum TenBridgeFeedbackKind {
  correct,

  /// z. B. 8 statt 15: nur die erste Zahl genannt.
  startOnly,

  /// z. B. 7: nur die zweite Zahl genannt.
  addendOnly,

  /// 10: Zehn erreicht, Rest vergessen.
  remainderMissing,

  /// z. B. 17: nach der Zehn die ganze zweite Zahl noch einmal dazu.
  addendAfterTen,

  /// z. B. 14 oder 16: um eins verzählt.
  offByOne,

  /// Keine erkennbare Ursache.
  other,
}

@immutable
class TenBridgeFeedback {
  const TenBridgeFeedback(this.kind, this.message, this.answer);
  final TenBridgeFeedbackKind kind;
  final String message;
  final int answer;
  bool get correct => kind == TenBridgeFeedbackKind.correct;
}

/// Eine Aufgabe des Ablaufs. [guide] liefert – falls vorhanden – die
/// geprüften Antworten und Fehlerhilfen der bestehenden Führung.
@immutable
class TenBridgeTask {
  const TenBridgeTask({required this.model, this.guide, this.transfer = false});

  final WorkshopBridgeModel model;
  final WorkshopGuide? guide;

  /// Transferaufgabe (gleiche Strategie, andere Zahlen).
  final bool transfer;

  int get start => model.start;
  int get addend => model.addend;
  int get gap => model.gap;
  int get rest => model.addend - model.gap;
  int get total => model.total;

  String get equation => '$start + $addend = ?';

  /// Ganzzahlige Prüfung, keine Gleitkomma- oder Rundungsfehler.
  bool accepts(String input) {
    final guide = this.guide;
    if (guide != null && guide.accepts(input)) return true;
    return int.tryParse(input.trim()) == total;
  }

  /// Vier Antwortkristalle aus dem Ergebnis und typischen Fehlvorstellungen.
  List<int> get choices {
    final values = <int>{total};
    for (final candidate in [10 + addend, total - 1, 10, total + 1, start]) {
      if (values.length >= 4) break;
      if (candidate > 0 && candidate <= 20) values.add(candidate);
    }
    return values.toList()..sort();
  }

  TenBridgeFeedback evaluate(int answer) {
    if (accepts('$answer')) {
      return TenBridgeFeedback(
        TenBridgeFeedbackKind.correct,
        'Richtig: $start + $addend = $total. Die $start braucht $gap bis zur '
        'Zehn. Von der $addend bleiben $rest: 10 + $rest = $total.',
        answer,
      );
    }
    // Zuerst die geprüfte Fehlerhilfe der bestehenden Führung (#575).
    final authored = guide?.responseHints
        .where((hint) => hint.answers.contains('$answer'))
        .map((hint) => hint.message)
        .firstOrNull;
    final kind = answer == start
        ? TenBridgeFeedbackKind.startOnly
        : answer == addend
            ? TenBridgeFeedbackKind.addendOnly
            : answer == 10
                ? TenBridgeFeedbackKind.remainderMissing
                : answer == 10 + addend
                    ? TenBridgeFeedbackKind.addendAfterTen
                    : (answer - total).abs() == 1
                        ? TenBridgeFeedbackKind.offByOne
                        : TenBridgeFeedbackKind.other;
    final message = authored ??
        switch (kind) {
          TenBridgeFeedbackKind.startOnly =>
            '$answer ist die erste Zahl. Die $addend Plättchen aus dem Vorrat '
                'gehören noch dazu. Schieb sie ins Feld und zähle weiter.',
          TenBridgeFeedbackKind.addendOnly =>
            '$answer ist die zweite Zahl. Die $start Plättchen im Zehnerfeld '
                'zählen auch mit.',
          TenBridgeFeedbackKind.remainderMissing =>
            'Die Zehn ist voll, gut gemacht! Von der $addend sind aber noch '
                '$rest übrig. Leg sie neben die Zehn: 10 + $rest.',
          TenBridgeFeedbackKind.addendAfterTen =>
            'Du hast nach der Zehn noch alle $addend dazugezählt. $gap davon '
                '${gap == 1 ? "steckt" : "stecken"} schon in der Zehn. Es '
                'bleiben nur $rest übrig.',
          TenBridgeFeedbackKind.offByOne =>
            'Ganz knapp! Zähle die Plättchen neben dem vollen Zehnerfeld noch '
                'einmal genau: Es sind $rest.',
          TenBridgeFeedbackKind.other ||
          TenBridgeFeedbackKind.correct =>
            guide?.mistake ??
                'Fülle zuerst das Zehnerfeld. Wie viele Plättchen bleiben dann '
                    'im Vorrat?',
        };
    return TenBridgeFeedback(kind, message, answer);
  }

  /// Hint 1 (Impuls), Hint 2 (visuelles Modell), Hint 3 (angeleitetes
  /// Beispiel mit anderen Zahlen).
  List<String> hints(WorkshopBridgeModel example) => [
        'Wie viele Plättchen fehlen der $start noch bis zur 10?',
        'Schau auf die goldenen freien Plätze im Zehnerfeld: Dort '
            '${gap == 1 ? "passt" : "passen"} genau $gap hinein. Zerlege die '
            '$addend in $gap und $rest.',
        'Ein Beispiel mit anderen Zahlen: ${example.start} + ${example.addend}. '
            '${example.start} + ${example.gap} = 10. Von der ${example.addend} '
            'bleiben ${example.addend - example.gap}: 10 + '
            '${example.addend - example.gap} = ${example.total}. '
            'Mach es mit $start + $addend genauso.',
      ];
}

/// Feste, ausdrücklich zugeordnete Aufgaben je Führung. Keine Werte werden
/// aus Fragetexten abgeleitet (siehe `learning_workshop_model_definitions`).
abstract final class WorkshopTenBridgeTasks {
  /// 8 + 7: Aufgabe der Führung `guide-g2-continuity-plus20` (#575).
  static const eightPlusSeven = WorkshopBridgeModel(
    id: 'ten-bridge-8-7',
    title: 'Über die Zehn: 8 + 7',
    instruction:
        'Acht Plättchen liegen im Zehnerfeld. Schiebe Steine aus dem Vorrat: '
        'Fülle zuerst die Zehn und lege den Rest daneben.',
    start: 8,
    addend: 7,
  );

  /// Transfer 9 + 5: vorhandene Aufgabe der Zehnerbrücke im Lernlabor
  /// (`LabCatalog`, Thema `bridge`).
  static const ninePlusFive = WorkshopBridgeModel(
    id: 'ten-bridge-9-5',
    title: 'Noch einmal über die Zehn: 9 + 5',
    instruction: 'Gleicher Weg, andere Zahlen. Wie viele fehlen der 9?',
    start: 9,
    addend: 5,
  );

  static const guideId = 'guide-g2-continuity-plus20';

  static List<TenBridgeTask>? forGuide(WorkshopGuide guide) =>
      guide.id == guideId
          ? [
              TenBridgeTask(model: eightPlusSeven, guide: guide),
              const TenBridgeTask(model: ninePlusFive, transfer: true),
            ]
          : null;
}

/// Fachliche Ablaufsteuerung. Reine Logik, ohne Timer und ohne Widgets:
/// Die Darstellung meldet nur, wann die Einführung sichtbar war.
class TenBridgeFlowController extends ChangeNotifier {
  TenBridgeFlowController(this.tasks, {this.onTaskCompleted})
      : assert(tasks.isNotEmpty);

  final List<TenBridgeTask> tasks;

  /// Wird je Aufgabe höchstens einmal aufgerufen (idempotent).
  final ValueChanged<TenBridgeTask>? onTaskCompleted;

  final Set<String> _completed = {};
  final Set<int> _wrong = {};
  int _index = 0;
  int _moved = 0;
  int _hint = 0;
  int _attempts = 0;
  int _generation = 0;
  TenBridgePhase _phase = TenBridgePhase.prepare;
  TenBridgeFeedback? _feedback;
  bool _disposed = false;

  int get index => _index;
  TenBridgeTask get task => tasks[_index];
  TenBridgePhase get phase => _phase;
  int get moved => _moved;
  int get hintLevel => _hint;
  int get attempts => _attempts;
  TenBridgeFeedback? get feedback => _feedback;
  Set<int> get wrongAnswers => Set.unmodifiable(_wrong);
  bool get isLast => _index == tasks.length - 1;
  bool get finished => _phase == TenBridgePhase.complete && isLast;

  /// Jede neue Aufgabe erhöht die Generation; alte Rückrufe verfallen.
  int get generation => _generation;

  bool get tenFull => _moved >= task.gap;
  bool get allMoved => _moved >= task.addend;

  bool get canMove =>
      _phase == TenBridgePhase.introduce ||
      _phase == TenBridgePhase.interactive ||
      (_phase == TenBridgePhase.feedback && !(_feedback?.correct ?? false));

  /// Antworten erst, wenn die Aufgabe sichtbar ist (nicht in „einführen“).
  bool get canAnswer =>
      _phase == TenBridgePhase.interactive ||
      (_phase == TenBridgePhase.feedback && !(_feedback?.correct ?? false));

  void _set(void Function() change) {
    if (_disposed) return;
    change();
    notifyListeners();
  }

  /// vorbereiten → einführen (die Darstellung startet ihre Bewegung).
  void introduce() {
    if (_phase != TenBridgePhase.prepare) return;
    _set(() => _phase = TenBridgePhase.introduce);
  }

  /// einführen → interaktiv. [generation] schützt vor alten Rückrufen.
  void introduced(int generation) {
    if (generation != _generation || _phase != TenBridgePhase.introduce) {
      return;
    }
    _set(() => _phase = TenBridgePhase.interactive);
  }

  void move(int value) {
    if (!canMove) return;
    final next = value.clamp(0, task.addend);
    _set(() {
      _moved = next;
      // Handeln beendet die Einführung sofort; keine Sperre.
      if (_phase == TenBridgePhase.introduce) {
        _phase = TenBridgePhase.interactive;
      }
    });
  }

  void requestHint() {
    if (_phase == TenBridgePhase.complete || _hint >= 3) return;
    _set(() => _hint++);
  }

  /// interaktiv → Antwort prüfen → erklären/rückmelden. Doppeltaps und
  /// bereits als falsch erkannte Antworten werden ignoriert.
  TenBridgeFeedback? answer(int value) {
    if (!canAnswer || _wrong.contains(value)) return null;
    _set(() => _phase = TenBridgePhase.checking);
    final result = task.evaluate(value);
    _set(() {
      _attempts++;
      _feedback = result;
      if (!result.correct) {
        _wrong.add(value);
        // Nach dem zweiten Fehlversuch öffnet sich die nächste Hilfe.
        if (_attempts >= 2 && _hint < 2) _hint = 2;
      }
      _phase = TenBridgePhase.feedback;
    });
    return result;
  }

  /// erklären/rückmelden → abschließen (nur nach richtiger Antwort).
  void complete(int generation) {
    if (generation != _generation ||
        _phase != TenBridgePhase.feedback ||
        !(_feedback?.correct ?? false)) {
      return;
    }
    _set(() => _phase = TenBridgePhase.complete);
    if (_completed.add(task.model.id)) onTaskCompleted?.call(task);
  }

  /// abschließen → nächste Aufgabe → vorbereiten.
  void next() {
    if (_phase != TenBridgePhase.complete || isLast) return;
    _set(() => _phase = TenBridgePhase.next);
    _set(() {
      _index++;
      _generation++;
      _moved = 0;
      _hint = 0;
      _attempts = 0;
      _wrong.clear();
      _feedback = null;
      _phase = TenBridgePhase.prepare;
    });
  }

  /// Von vorn (z. B. „Modell neu starten“); alte Rückrufe verfallen.
  void restart() {
    _set(() {
      _index = 0;
      _generation++;
      _moved = 0;
      _hint = 0;
      _attempts = 0;
      _wrong.clear();
      _feedback = null;
      _phase = TenBridgePhase.prepare;
    });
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
const _cyan = Color(0xFF70DFFF);
const _gold = Color(0xFFFFD182);
const _body =
    TextStyle(fontFamily: 'Nunito', color: _muted, fontSize: 16, height: 1.4);
const _strong = TextStyle(
    fontFamily: 'Nunito',
    color: _ink,
    fontSize: 19,
    height: 1.35,
    fontWeight: FontWeight.w900);
const _equationStyle = TextStyle(
    fontFamily: 'Nunito',
    color: _ink,
    fontSize: 34,
    height: 1.2,
    fontWeight: FontWeight.w900);
const _stepStyle = TextStyle(
    fontFamily: 'Nunito',
    color: _gold,
    fontSize: 22,
    height: 1.25,
    fontWeight: FontWeight.w900);

/// Der Zehnerübergang als Lernablauf in der Lernwerkstatt.
class WorkshopTenBridgeFlow extends StatefulWidget {
  const WorkshopTenBridgeFlow({
    super.key,
    required this.tasks,
    this.enabled = true,
    this.reduceMotion = false,
    this.onTaskCompleted,
  });

  final List<TenBridgeTask> tasks;

  /// false: Route/Profil nicht aktiv – keine Eingaben, keine Übergänge.
  final bool enabled;
  final bool reduceMotion;
  final ValueChanged<TenBridgeTask>? onTaskCompleted;

  @override
  State<WorkshopTenBridgeFlow> createState() => WorkshopTenBridgeFlowState();
}

@visibleForTesting
class WorkshopTenBridgeFlowState extends State<WorkshopTenBridgeFlow> {
  late final TenBridgeFlowController controller = TenBridgeFlowController(
    widget.tasks,
    onTaskCompleted: (task) => widget.onTaskCompleted?.call(task),
  );
  Timer? _timer;

  /// Für welche (Generation, Phase) der laufende [_timer] gestellt wurde.
  /// Hilfe-Tippen oder Eltern-Rebuilds in derselben Phase starten ihn
  /// dadurch nicht neu (QA C 5367f909).
  (int, TenBridgePhase)? _timerFor;

  /// Einführung: Rechnung (560 ms) und Material stehen nach ≤ 0,9 s.
  static const introDuration = Duration(milliseconds: 900);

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
  void didUpdateWidget(covariant WorkshopTenBridgeFlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) _timer?.cancel();
    _schedule();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    _schedule();
  }

  /// Startet zeitgesteuerte Übergänge. Jeder Timer trägt die Generation der
  /// Aufgabe; nach Abbruch, Neustart oder dispose bewirkt er nichts.
  void _schedule() {
    if (!widget.enabled) return;
    final generation = controller.generation;
    switch (controller.phase) {
      case TenBridgePhase.prepare:
        // Erst nach dem ersten sichtbaren Frame einführen.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || controller.generation != generation) return;
          controller.introduce();
        });
      case TenBridgePhase.introduce:
        if (_timerFor == (generation, TenBridgePhase.introduce) &&
            (_timer?.isActive ?? false)) {
          return;
        }
        _timer?.cancel();
        if (_reduced) {
          controller.introduced(generation);
        } else {
          _timerFor = (generation, TenBridgePhase.introduce);
          _timer = Timer(introDuration, () {
            if (mounted) controller.introduced(generation);
          });
        }
      case TenBridgePhase.feedback when controller.feedback?.correct ?? false:
        if (_timerFor == (generation, TenBridgePhase.feedback) &&
            (_timer?.isActive ?? false)) {
          return;
        }
        _timer?.cancel();
        if (_reduced) {
          controller.complete(generation);
        } else {
          _timerFor = (generation, TenBridgePhase.feedback);
          // Das „?“ verwandelt sich erst in die Lösung, dann Abschluss.
          _timer = Timer(LumoTaskMotion.solve, () {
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
    controller.restart();
  }

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final task = c.task;
    final reduced = _reduced;
    final enabled = widget.enabled;
    final revealKey = (c.generation, task.model.id);
    final example = task.model.id == WorkshopModels.bridge.id
        ? WorkshopTenBridgeTasks.eightPlusSeven
        : WorkshopModels.bridge;
    final hints = task.hints(example);
    final feedback = c.feedback;
    final solved =
        c.phase == TenBridgePhase.complete || (feedback?.correct ?? false);

    return RepaintBoundary(
      child: Container(
        key: const ValueKey('ten-bridge-flow'),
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
              task.transfer
                  ? 'Transfer · Aufgabe ${c.index + 1} von ${c.tasks.length}'
                  : 'Zehnerübergang · Aufgabe ${c.index + 1} von ${c.tasks.length}',
              style: const TextStyle(
                  fontFamily: 'Nunito',
                  color: _cyan,
                  fontSize: 14,
                  fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(task.model.title, style: _strong),
          const SizedBox(height: 6),
          Text(task.model.instruction, style: _body),
          const SizedBox(height: 14),
          // 1. Die Rechnung setzt sich zusammen; nach der richtigen Antwort
          //    verwandelt sich das „?“ in die Lösung.
          Semantics(
            key: const ValueKey('ten-bridge-equation'),
            liveRegion: solved,
            child: Center(
              child: LumoEquationReveal(
                key: ValueKey(('equation', revealKey)),
                text: task.equation,
                solution: solved ? '${task.total}' : null,
                style: _equationStyle,
                reduced: reduced,
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 12),
          // 2. Das Material: acht Plättchen legen sich ins Feld, sieben
          //    gleiten in den Vorrat (QuantityBridgeBoard, #575).
          LumoTaskReveal(
            revealKey: revealKey,
            reduced: reduced,
            delay: LumoTaskMotion.materialDelay,
            child: QuantityBridgeBoard(
              key: ValueKey(('ten-bridge-board', revealKey)),
              start: task.start,
              addend: task.addend,
              moved: c.moved,
              enabled: enabled && c.canMove,
              reveal: c.hintLevel >= 2 || c.tenFull,
              reduceMotion: reduced,
              motion: !reduced,
              motionKey: revealKey,
              onChanged: c.move,
            ),
          ),
          const SizedBox(height: 12),
          // 3. Zerlegung und Zehnerbündel erscheinen, sobald das Kind sie baut.
          if (c.tenFull)
            LumoTaskReveal(
              key: ValueKey(('ten-bridge-bundle', revealKey)),
              revealKey: revealKey,
              reduced: reduced,
              child: _Bundle(task: task, reduced: reduced),
            ),
          if (c.allMoved) ...[
            const SizedBox(height: 10),
            Center(
              child: LumoEquationReveal(
                key: ValueKey(('ten-bridge-rest', revealKey)),
                text: '10 + ${task.rest} = ?',
                solution: solved ? '${task.total}' : null,
                style: _stepStyle,
                reduced: reduced,
                textAlign: TextAlign.center,
              ),
            ),
          ],
          const SizedBox(height: 14),
          // 4. Antwortkristalle, gestaffelt; prüfbar erst ab „interaktiv“.
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final (i, value) in task.choices.indexed)
                LumoTaskReveal(
                  revealKey: revealKey,
                  reduced: reduced,
                  delay: LumoTaskMotion.answerDelay(i),
                  child: SizedBox(
                    width: 84,
                    child: LumoAnswerCrystal(
                      buttonKey: ValueKey('ten-bridge-answer-$value'),
                      label: '$value',
                      semanticLabel: 'Antwort $value',
                      fontSize: 28,
                      state: solved && value == task.total
                          ? LumoCrystalState.correct
                          : c.wrongAnswers.contains(value)
                              ? LumoCrystalState.retry
                              : LumoCrystalState.neutral,
                      onPressed: enabled &&
                              c.canAnswer &&
                              !c.wrongAnswers.contains(value)
                          ? () => c.answer(value)
                          : null,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (feedback != null)
            LumoTaskReveal(
              key: ValueKey(('ten-bridge-feedback', c.attempts, revealKey)),
              revealKey: (c.attempts, revealKey),
              reduced: reduced,
              from: const Offset(0, .2),
              child: _Message(
                key: const ValueKey('ten-bridge-feedback'),
                text: feedback.message,
                accent: feedback.correct ? _gold : const Color(0xFFFFB977),
              ),
            ),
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
                    key: ValueKey('ten-bridge-hint-$level'),
                    text: 'Hilfe $level: ${hints[level - 1]}',
                    accent: _cyan,
                  ),
                ),
              ),
          ],
          if (c.phase == TenBridgePhase.complete) ...[
            const SizedBox(height: 4),
            LumoTaskReveal(
              key: ValueKey(('ten-bridge-place-value', revealKey)),
              revealKey: revealKey,
              reduced: reduced,
              child: _PlaceValueResult(task: task),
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
                  key: const ValueKey('ten-bridge-hint'),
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
              if (c.phase == TenBridgePhase.complete && !c.isLast)
                FilledButton.icon(
                  key: const ValueKey('ten-bridge-next'),
                  style:
                      FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: enabled ? c.next : null,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Nächste Aufgabe'),
                ),
              if (c.finished || c.index > 0 || c.moved > 0)
                OutlinedButton.icon(
                  key: const ValueKey('ten-bridge-restart'),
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
                'Geschafft! Du kennst jetzt den Weg über die Zehn: '
                'erst bis 10 auffüllen, dann den Rest dazu.',
                key: ValueKey('ten-bridge-finished'),
                style: _body),
          ],
        ]),
      ),
    );
  }
}

/// „8 + 2 = 10“: die volle Zehn wird zum Zehnerbündel (Zehnerstange der
/// Zehnerwerkstatt) und die Zerlegung der zweiten Zahl wird sichtbar.
class _Bundle extends StatelessWidget {
  const _Bundle({required this.task, required this.reduced});
  final TenBridgeTask task;
  final bool reduced;

  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('ten-bridge-bundle'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF09233D),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _gold.withValues(alpha: .7)),
        ),
        child: Row(children: [
          const PlaceValueRod(
            cube: 9,
            label: 'Ein Zehnerbündel: zehn Plättchen',
            badge: '10',
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Die Zehn ist voll – ein Zehnerbündel!',
                    style: _strong),
                const SizedBox(height: 6),
                LumoEquationReveal(
                  text: '${task.start} + ${task.gap} = 10',
                  style: _stepStyle,
                  reduced: reduced,
                ),
                const SizedBox(height: 2),
                LumoEquationReveal(
                  text: '${task.addend} = ${task.gap} + ${task.rest}',
                  style: _stepStyle,
                  reduced: reduced,
                ),
              ],
            ),
          ),
        ]),
      );
}

/// Ergebnis als Stellenwert: 1 Zehner und Einer (Material der
/// Zehnerwerkstatt), damit 15 nicht nur als Ziffernfolge stehen bleibt.
class _PlaceValueResult extends StatelessWidget {
  const _PlaceValueResult({required this.task});
  final TenBridgeTask task;

  @override
  Widget build(BuildContext context) {
    final ones = task.total - 10;
    return Container(
      key: const ValueKey('ten-bridge-place-value'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF09233D),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${task.total} = 1 Zehner + $ones Einer',
            textAlign: TextAlign.center, style: _strong),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 4,
          runSpacing: 4,
          children: [
            const PlaceValueRod(cube: 9, label: '1 Zehner'),
            for (var i = 0; i < math.max(0, ones); i++)
              PlaceValueCube(cube: 14, label: 'Einer ${i + 1}'),
          ],
        ),
      ]),
    );
  }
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
