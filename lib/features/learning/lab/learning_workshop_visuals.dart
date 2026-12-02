import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/design/lumo_motion.dart';
import '../../../widgets/design/lumo_task_object_art.dart';
import '../../tutoring/guided_number_line.dart';
import '../widgets/lumo_place_value_workshop.dart';
import 'learning_manipulatives.dart';
import 'learning_workshop_model_definitions.dart';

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
const _actionText =
    TextStyle(fontFamily: 'Nunito', fontSize: 16, fontWeight: FontWeight.w800);

/// A local experiment with no writes to shared profiles, answers or rewards.
/// Keep-alive preserves the child's arrangement while the guide is scrolled.
class WorkshopVisualModel extends StatefulWidget {
  const WorkshopVisualModel({
    super.key,
    required this.definition,
    this.reduceMotion = false,
  });
  final WorkshopModelDefinition definition;
  final bool reduceMotion;

  @override
  State<WorkshopVisualModel> createState() => _WorkshopVisualModelState();
}

class _WorkshopVisualModelState extends State<WorkshopVisualModel>
    with AutomaticKeepAliveClientMixin {
  int _reset = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final model = widget.definition;
    if (!model.isValid) {
      return const Text(
          'Dieses Modell kann gerade nicht angezeigt werden. '
          'Die Erklärung und die Übung bleiben verfügbar.',
          style: _body);
    }
    return Container(
      key: ValueKey('workshop-model-${model.id}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF173F63), Color(0xFF102A49)]),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFF6ACBE3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Zum Anfassen',
            style: TextStyle(
                fontFamily: 'Nunito',
                color: _cyan,
                fontSize: 14,
                fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text(model.title, style: _strong),
        const SizedBox(height: 8),
        Text(model.instruction, style: _body),
        const SizedBox(height: 16),
        KeyedSubtree(
          key: ValueKey((model, _reset)),
          child: switch (model) {
            WorkshopNumberLineModel definition => Theme(
                data: Theme.of(context).copyWith(
                    textTheme: Theme.of(context)
                        .textTheme
                        .apply(bodyColor: _ink, displayColor: _ink),
                    iconTheme: const IconThemeData(color: _ink),
                    colorScheme:
                        Theme.of(context).colorScheme.copyWith(primary: _cyan)),
                child: DefaultTextStyle.merge(
                    style: _body,
                    child: GuidedNumberLine(
                        start: definition.start,
                        change: definition.change,
                        maximum: definition.maximum,
                        unitHops: definition.unitHops,
                        reduceMotion: widget.reduceMotion))),
            WorkshopPlaceValueModel definition => LumoPlaceValueWorkshop(
                number: definition.number,
                reduceMotion: true,
                // Local feedback stays in memory; no profile callback is set.
                sounds: false,
              ),
            WorkshopBridgeModel definition =>
              _BridgeExplorer(model: definition),
            WorkshopGroupsModel definition =>
              _GroupsExplorer(model: definition),
            WorkshopFractionModel definition =>
              _FractionExplorer(model: definition),
            WorkshopTokensModel definition =>
              _TokensExplorer(model: definition),
            WorkshopWaterCycleModel() => const _WaterExplorer(),
            WorkshopClockModel definition => _ClockExplorer(model: definition),
          },
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          key: const ValueKey('workshop-model-reset'),
          style: OutlinedButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: _ink,
              textStyle: _actionText),
          onPressed: () => setState(() => _reset++),
          icon: const Icon(Icons.restart_alt_rounded),
          label: const Text('Modell neu starten', textAlign: TextAlign.center),
        ),
        const SizedBox(height: 8),
        const Text(
            'Hier darfst du ausprobieren. Dein Versuch wird nicht benotet.',
            style: _body),
      ]),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: const Color(0xFF09233D),
              borderRadius: BorderRadius.circular(16)),
          child: Text(text, style: _strong),
        ),
      );
}

class _BridgeExplorer extends StatefulWidget {
  const _BridgeExplorer({required this.model});
  final WorkshopBridgeModel model;

  @override
  State<_BridgeExplorer> createState() => _BridgeExplorerState();
}

class _BridgeExplorerState extends State<_BridgeExplorer> {
  int _moved = 0;

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final inFrame = model.start + math.min(_moved, model.gap);
    final overflow = math.max(0, _moved - model.gap);
    final reserve = model.addend - _moved;
    final equation = _moved == model.addend
        ? '${model.start} + ${model.addend} = 10 + $overflow = ${model.total}'
        : _moved >= model.gap
            ? 'Die Zehn ist voll. ${model.addend} = ${model.gap} + '
                '${model.addend - model.gap}. Lege den Rest daneben.'
            : 'Im Feld liegen $inFrame. Bis zur Zehn '
                '${10 - inFrame == 1 ? "fehlt 1 Stein" : "fehlen ${10 - inFrame} Steine"}.';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      QuantityBridgeBoard(
        start: model.start,
        addend: model.addend,
        moved: _moved,
        reduceMotion: true,
        // A06: Plättchen gleiten sanft ein; Ruhemodus/„Animationen
        // entfernen“ zeigen sie sofort (LumoMotion.reduced).
        motion: true,
        onChanged: (value) => setState(() => _moved = value),
      ),
      const SizedBox(height: 12),
      Text('Zehnerfeld: $inFrame · daneben: $overflow · Vorrat: $reserve',
          key: const ValueKey('workshop-bridge-quantities'), style: _body),
      const SizedBox(height: 10),
      _Result(equation, key: const ValueKey('workshop-bridge-equation')),
    ]);
  }
}

class _GroupsExplorer extends StatefulWidget {
  const _GroupsExplorer({required this.model});
  final WorkshopGroupsModel model;

  @override
  State<_GroupsExplorer> createState() => _GroupsExplorerState();
}

class _GroupsExplorerState extends State<_GroupsExplorer> {
  late List<int> _counts = List.filled(widget.model.groups, 0);

  int get _placed => _counts.fold(0, (sum, count) => sum + count);

  void _changePlate(int index, int delta) {
    if ((delta > 0 && _placed >= widget.model.total) ||
        (delta < 0 && _counts[index] == 0)) {
      return;
    }
    setState(() => _counts[index] += delta);
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final remaining = model.total - _placed;
    final equal = _counts.toSet().length == 1;
    final equation = model.division
        ? remaining > 0
            ? 'Noch $remaining von ${model.total} Steinen im Vorrat.'
            : equal
                ? '${model.total} : ${model.groups} = ${_counts.first}. '
                    'Auf jedem Teller liegen gleich viele.'
                : 'Alle Steine sind verteilt. Auf den Tellern liegen noch '
                    'verschiedene Mengen. Lege etwas zurück und verteile neu.'
        : '${_counts.join(' + ')} = $_placed\n'
            '${model.groups} × ${_counts.first} = $_placed';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (model.division) ...[
        Text('Vorrat: $remaining ${remaining == 1 ? "Stein" : "Steine"}',
            key: const ValueKey('workshop-groups-reserve'), style: _strong),
        const SizedBox(height: 10),
        _Counters(count: remaining, id: 'workshop-bank'),
        const SizedBox(height: 16),
      ],
      LayoutBuilder(builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        final minimum = scale > 1.4 ? 230 : 164;
        final columns = ((constraints.maxWidth + 12) / (minimum + 12))
            .floor()
            .clamp(1, model.groups);
        final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          for (var index = 0; index < model.groups; index++)
            SizedBox(
              width: width,
              child: Container(
                key: ValueKey('workshop-group-$index'),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A2945),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _cyan.withValues(alpha: .6)),
                ),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Teller ${index + 1}',
                          textAlign: TextAlign.center, style: _strong),
                      const SizedBox(height: 12),
                      _Counters(
                          count: _counts[index], id: 'workshop-group-$index'),
                      const SizedBox(height: 10),
                      Text(
                          '${_counts[index]} ${_counts[index] == 1 ? "Stein" : "Steine"}',
                          key: ValueKey('workshop-group-count-$index'),
                          textAlign: TextAlign.center,
                          style: _body),
                      if (model.division) ...[
                        const SizedBox(height: 8),
                        FilledButton(
                          key: ValueKey('workshop-group-add-$index'),
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              textStyle: _actionText),
                          onPressed: remaining == 0
                              ? null
                              : () => _changePlate(index, 1),
                          child: const Text('Einen ablegen',
                              textAlign: TextAlign.center),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          key: ValueKey('workshop-group-remove-$index'),
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              foregroundColor: _ink,
                              textStyle: _actionText),
                          onPressed: _counts[index] == 0
                              ? null
                              : () => _changePlate(index, -1),
                          child: const Text('Einen zurück',
                              textAlign: TextAlign.center),
                        ),
                      ],
                    ]),
              ),
            ),
        ]);
      }),
      if (!model.division) ...[
        const SizedBox(height: 14),
        Wrap(spacing: 10, runSpacing: 10, children: [
          FilledButton(
            key: const ValueKey('workshop-groups-add'),
            style: FilledButton.styleFrom(
                minimumSize: const Size(48, 48), textStyle: _actionText),
            onPressed: _counts.first >= 6
                ? null
                : () => setState(() =>
                    _counts = List.filled(model.groups, _counts.first + 1)),
            child: const Text('Allen einen dazu', textAlign: TextAlign.center),
          ),
          OutlinedButton(
            key: const ValueKey('workshop-groups-remove'),
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: _ink,
                textStyle: _actionText),
            onPressed: _counts.first == 0
                ? null
                : () => setState(() =>
                    _counts = List.filled(model.groups, _counts.first - 1)),
            child: const Text('Allen einen weg', textAlign: TextAlign.center),
          ),
        ]),
      ],
      const SizedBox(height: 14),
      _Result(equation, key: const ValueKey('workshop-groups-equation')),
      if (!model.division && _counts.first == model.groupSize) ...[
        const SizedBox(height: 10),
        Text(
            '${model.groups} Gruppen mit je ${model.groupSize} Steinen: '
            'Du hast genau ${model.total} Steine gelegt.',
            style: _body),
      ],
    ]);
  }
}

class _Counters extends StatelessWidget {
  const _Counters({required this.count, required this.id});
  final int count;
  final String id;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$count ${count == 1 ? "Stein" : "Steine"}',
        child: ExcludeSemantics(
          child: count == 0
              ? const Text('Leer', textAlign: TextAlign.center, style: _body)
              : Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 7,
                  runSpacing: 7,
                  children: [
                    for (var index = 0; index < count; index++)
                      Container(
                        key: ValueKey('$id-counter-$index'),
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFFA9F2FF), Color(0xFF269EC7)]),
                          border: Border.all(color: _cyan),
                        ),
                      ),
                  ],
                ),
        ),
      );
}

class _FractionExplorer extends StatefulWidget {
  const _FractionExplorer({required this.model});
  final WorkshopFractionModel model;

  @override
  State<_FractionExplorer> createState() => _FractionExplorerState();
}

class _FractionExplorerState extends State<_FractionExplorer> {
  late int _denominator = widget.model.denominator;
  Set<int> _selected = {};

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final count = _selected.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Das Ganze in gleich große Teile teilen', style: _body),
      const SizedBox(height: 10),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final denominator in model.divisions)
          OutlinedButton(
            key: ValueKey('workshop-fraction-divide-$denominator'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: _ink,
              textStyle: _actionText,
              backgroundColor:
                  denominator == _denominator ? const Color(0xFF315780) : null,
            ),
            onPressed: () {
              if (denominator == _denominator) return;
              setState(() {
                _denominator = denominator;
                _selected = {};
              });
            },
            child: Text('$denominator Teile'),
          ),
      ]),
      const SizedBox(height: 10),
      const Text(
          'Wählst du oben eine andere Teilezahl, beginnst du ohne Markierung. '
          'Die Größe des Ganzen bleibt gleich.',
          style: _body),
      const SizedBox(height: 14),
      FractionBuildBoard(
        denominator: _denominator,
        selected: _selected,
        reduceMotion: true,
        onChanged: (value) => setState(() => _selected = value),
      ),
      const SizedBox(height: 12),
      if (model.divisions.contains(_denominator * 2)) ...[
        OutlinedButton(
          key: const ValueKey('workshop-fraction-halve-pieces'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: _ink,
            textStyle: _actionText,
          ),
          onPressed: () => setState(() {
            _selected = {
              for (final piece in _selected) ...{2 * piece, 2 * piece + 1},
            };
            _denominator *= 2;
          }),
          child: const Text('Jedes Stück halbieren'),
        ),
        const SizedBox(height: 12),
      ],
      _Result(
        '$count von $_denominator gleich großen Teilen sind markiert: '
        '$count/$_denominator'
        '${count == _denominator ? " = 1 Ganzes" : ""}',
        key: const ValueKey('workshop-fraction-value'),
      ),
      if (model.hasSameShare(count, _denominator)) ...[
        const SizedBox(height: 10),
        Text(
            _denominator == model.denominator
                ? 'Du hast ${model.numerator}/${model.denominator} markiert. '
                    'Probiere nun eine andere Teilung.'
                : 'Gleicher Anteil am selben Ganzen: '
                    '$count/$_denominator = ${model.numerator}/${model.denominator}.',
            key: const ValueKey('workshop-fraction-equivalent'),
            style: _body),
      ],
    ]);
  }
}

class _TokensExplorer extends StatefulWidget {
  const _TokensExplorer({required this.model});
  final WorkshopTokensModel model;

  @override
  State<_TokensExplorer> createState() => _TokensExplorerState();
}

class _TokensExplorerState extends State<_TokensExplorer> {
  List<int> _selected = [];

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final arranged = model.arrange(_selected);
    final complete = _selected.length == model.tokens.length;
    final matches = model.matches(_selected);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (model.pictureName != null &&
          LumoTaskObjectArt.assetForName(model.pictureName!) != null) ...[
        Center(
          child: LumoTaskObjectArt(
              name: model.pictureName!,
              size: 112,
              semanticLabel: 'Bild: ${model.pictureName}'),
        ),
        const SizedBox(height: 12),
      ],
      LearningTokenWorkbench(
          tokens: model.tokens,
          selected: _selected,
          reduceMotion: true,
          onChanged: (value) => setState(() => _selected = value)),
      const SizedBox(height: 12),
      _Result(
        _selected.isEmpty
            ? 'Lege den ersten Baustein an.'
            : '${model.syllables ? "Dein Wort" : "Dein Satz"}: $arranged',
        key: const ValueKey('workshop-token-arrangement'),
      ),
      if (complete) ...[
        const SizedBox(height: 10),
        Text(
          matches
              ? model.syllables
                  ? '${model.targetOrder.map((i) => model.tokens[i]).join(' – ')}: '
                      '${model.tokens.length} Silben bilden ${model.target}.'
                  : 'Der Satz passt. Zwischen den ${model.tokens.length} '
                      'Wörtern bleiben sichtbare Abstände.'
              : 'Lies deine Reihe und vergleiche mit ${model.target}. '
                  'Tippe einen gelegten Baustein an, um ihn zurückzulegen.',
          key: const ValueKey('workshop-token-feedback'),
          style: _body,
        ),
      ],
    ]);
  }
}

class _WaterExplorer extends StatefulWidget {
  const _WaterExplorer();

  @override
  State<_WaterExplorer> createState() => _WaterExplorerState();
}

class _WaterExplorerState extends State<_WaterExplorer>
    with SingleTickerProviderStateMixin {
  int _stage = 0;
  int _steps = 0;
  String? _feedback;
  late final AnimationController _film = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600), value: 1);

  /// Why a chosen step does not fit yet, as a question about the current
  /// state. Names the state, never the expected step.
  static String _whyNotYet(WorkshopWaterStage now, WorkshopWaterStage chosen) {
    final question = switch (now) {
      WorkshopWaterStage.water =>
        'Das Wasser liegt gerade im See. Was passiert, wenn die Sonne es erwärmt?',
      WorkshopWaterStage.vapour =>
        'Der Wasserdampf ist jetzt in der Luft. Was passiert, wenn die Luft weiter oben abkühlt?',
      WorkshopWaterStage.cloud =>
        'Die Wolke ist voller Tröpfchen. Was passiert, wenn sie zu schwer werden?',
      WorkshopWaterStage.rain =>
        'Der Regen ist gefallen. Wohin gelangt das Wasser danach?',
    };
    return '„${chosen.action}“ passt hier noch nicht. $question';
  }

  void _choose(WorkshopWaterStage next) {
    final expected = (_stage + 1) % WorkshopWaterStage.values.length;
    setState(() {
      if (next.index == expected) {
        _stage = expected;
        _steps++;
        _feedback = null;
      } else {
        _feedback = _whyNotYet(WorkshopWaterStage.values[_stage], next);
      }
    });
  }

  void _play() {
    if (LumoMotion.reduced(context)) return;
    _film.forward(from: 0);
  }

  @override
  void dispose() {
    _film.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stage = WorkshopWaterStage.values[_stage];
    final reduced = LumoMotion.reduced(context);
    final looped = _steps >= WorkshopWaterStage.values.length;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AnimatedBuilder(
        animation: _film,
        builder: (context, _) => WorkshopWaterScene(
            stage: stage, progress: reduced ? 1 : _film.value),
      ),
      const SizedBox(height: 8),
      Align(
        alignment: Alignment.centerLeft,
        child: reduced
            ? const Text('Standbild: Bewegung ist reduziert.',
                key: ValueKey('workshop-water-still'), style: _body)
            : OutlinedButton.icon(
                key: const ValueKey('workshop-water-play'),
                style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48), foregroundColor: _ink),
                onPressed: _play,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('Vorgang ansehen'),
              ),
      ),
      if (looped) ...[
        const SizedBox(height: 10),
        Semantics(
          liveRegion: true,
          child: const Text(
              'Geschafft! Du hast den Kreislauf einmal ganz durchlaufen. '
              'Das Wasser ist wieder im See und kann von vorn beginnen.',
              key: ValueKey('workshop-water-success'),
              style: _strong),
        ),
      ],
      const SizedBox(height: 12),
      _Result(stage.title, key: const ValueKey('workshop-water-stage')),
      const SizedBox(height: 10),
      Text(stage.explanation, style: _body),
      const SizedBox(height: 16),
      const Text('Welcher Vorgang kommt auf unserem Weg als Nächstes?',
          style: _strong),
      const SizedBox(height: 10),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final next in WorkshopWaterStage.values)
          OutlinedButton(
            key: ValueKey('workshop-water-${next.name}'),
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: _ink,
                textStyle: _actionText),
            onPressed: () => _choose(next),
            child: Text(next.action, textAlign: TextAlign.center),
          ),
      ]),
      if (_feedback != null) ...[
        const SizedBox(height: 12),
        Semantics(liveRegion: true, child: Text(_feedback!, style: _body)),
      ],
      const SizedBox(height: 12),
      const Text(
          'Das Bild zeigt einen vereinfachten Weg. Wolken können auch '
          'Eiskristalle enthalten. Wasser nimmt in der Natur viele Wege.',
          style: _body),
    ]);
  }
}

/// Schematic states, not an animated claim about real weather or water speed.
class WorkshopWaterScene extends StatelessWidget {
  const WorkshopWaterScene({super.key, required this.stage, this.progress = 1});
  final WorkshopWaterStage stage;

  /// 0…1 of the short film for this step; 1 is the still image.
  final double progress;

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: 'Vereinfachter Wasserkreislauf: ${stage.title}',
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: AspectRatio(
              aspectRatio: 1.65,
              child: RepaintBoundary(
                child: CustomPaint(painter: _WaterPainter(stage, progress)),
              ),
            ),
          ),
        ),
      );
}

class _WaterPainter extends CustomPainter {
  const _WaterPainter(this.stage, [this.progress = 1]);
  final WorkshopWaterStage stage;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bounds = Offset.zero & size;
    canvas.drawRRect(
        RRect.fromRectAndRadius(bounds, const Radius.circular(18)),
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF163B66), Color(0xFF28648C)])
              .createShader(bounds));
    final water = Path()..moveTo(0, h * .8);
    for (var i = 1; i <= 8; i++) {
      water.quadraticBezierTo(
          w * (i - .5) / 8, h * (i.isEven ? .76 : .84), w * i / 8, h * .8);
    }
    water
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.save();
    canvas
        .clipRRect(RRect.fromRectAndRadius(bounds, const Radius.circular(18)));
    canvas.drawPath(water, Paint()..color = const Color(0xFF3BA9D4));
    canvas.restore();
    final sun = Offset(w * .19, h * .22);
    final radius = math.min(w, h) * .085;
    canvas.drawCircle(sun, radius, Paint()..color = _gold);
    for (var i = 0; i < 8; i++) {
      final direction =
          Offset(math.cos(i * math.pi / 4), math.sin(i * math.pi / 4));
      canvas.drawLine(
          sun + direction * (radius + 5),
          sun + direction * (radius + 11),
          Paint()
            ..color = _gold
            ..strokeWidth = 2);
    }
    if (stage == WorkshopWaterStage.vapour) {
      for (final x in [.32, .47, .62]) {
        final top = Offset(w * x, h * (.7 - .3 * progress));
        canvas.drawLine(
            Offset(w * x, h * .7),
            top,
            Paint()
              ..color = _cyan
              ..strokeWidth = 4
              ..strokeCap = StrokeCap.round);
        final arrow = Path()
          ..moveTo(top.dx - 7, top.dy + 10)
          ..lineTo(top.dx, top.dy)
          ..lineTo(top.dx + 7, top.dy + 10);
        canvas.drawPath(
            arrow,
            Paint()
              ..color = _cyan
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3);
      }
    }
    if (stage == WorkshopWaterStage.cloud || stage == WorkshopWaterStage.rain) {
      final cloud = Path();
      for (final part in <(double, double, double)>[
        (.57, .34, .13),
        (.68, .28, .17),
        (.79, .35, .13),
      ]) {
        cloud.addOval(Rect.fromCircle(
            center: Offset(w * part.$1, h * part.$2), radius: h * part.$3));
      }
      canvas.drawPath(cloud, Paint()..color = const Color(0xFFE0F3FF));
      if (stage == WorkshopWaterStage.cloud) {
        for (var i = 0; i < (6 * progress).ceil(); i++) {
          canvas.drawCircle(Offset(w * (.56 + i * .045), h * .36), 2.5,
              Paint()..color = const Color(0xFF469BC3));
        }
      } else {
        for (var i = 0; i < 7; i++) {
          final x = w * (.54 + i * .04);
          final top = h * (.54 + (i % 2) * .06) - h * .14 * (1 - progress);
          canvas.drawLine(
              Offset(x, top),
              Offset(x - 5, top + h * .12),
              Paint()
                ..color = _cyan
                ..strokeWidth = 3
                ..strokeCap = StrokeCap.round);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_WaterPainter oldDelegate) =>
      stage != oldDelegate.stage || progress != oldDelegate.progress;
}

class _ClockExplorer extends StatefulWidget {
  const _ClockExplorer({required this.model});
  final WorkshopClockModel model;

  @override
  State<_ClockExplorer> createState() => _ClockExplorerState();
}

class _ClockExplorerState extends State<_ClockExplorer> {
  late WorkshopClockTime _time =
      WorkshopClockTime.fromMinutes(widget.model.initialMinutes);

  void _move(int minutes) => setState(() => _time =
      WorkshopClockTime.fromMinutes(_time.minutesSinceMidnight + minutes));

  void _setMinute(int minute) => setState(
      () => _time = WorkshopClockTime.fromMinutes(_time.hour24 * 60 + minute));

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            key: const ValueKey('workshop-clock-task'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF09233C),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold.withValues(alpha: .65)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Deine Mitmachaufgabe',
                    style: TextStyle(
                        color: _gold,
                        fontWeight: FontWeight.w900,
                        fontSize: 15)),
                const SizedBox(height: 4),
                Text(
                  'Stell ${WorkshopClockTime.fromMinutes(widget.model.targetMinutes).digital} Uhr ein. '
                  'Tippe auf die passende Minute oder ziehe den blauen Zeiger.',
                  style: _body,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          WorkshopClockFace(time: _time, onMinuteSelected: _setMinute),
          const SizedBox(height: 12),
          _Result(_time.digital, key: const ValueKey('workshop-clock-digital')),
          const SizedBox(height: 10),
          Text(
              _time.minute == 0
                  ? 'Der lange Zeiger steht auf 12. '
                      'Der kurze steht genau auf ${_time.hour}.'
                  : 'Der lange Zeiger zeigt ${_time.minute} Minuten. '
                      'Der kurze steht zwischen ${_time.hour} und ${_time.nextHour}.',
              key: const ValueKey('workshop-clock-explanation'),
              style: _body),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
            final minimum = scale > 1.4 ? 230 : 160;
            final columns = constraints.maxWidth >= minimum * 2 + 10 ? 2 : 1;
            final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
            return Wrap(spacing: 10, runSpacing: 10, children: [
              for (final action in <(String, String, int)>[
                ('minus-minute', '1 Minute zurück', -1),
                ('plus-minute', '1 Minute weiter', 1),
                ('minus-quarter', '15 Minuten zurück', -15),
                ('plus-quarter', '15 Minuten weiter', 15),
                ('minus-hour', '1 Stunde zurück', -60),
                ('plus-hour', '1 Stunde weiter', 60),
              ])
                SizedBox(
                  width: width,
                  child: OutlinedButton(
                    key: ValueKey('workshop-clock-${action.$1}'),
                    style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        foregroundColor: _ink,
                        textStyle: _actionText),
                    onPressed: () => _move(action.$3),
                    child: Text(action.$2, textAlign: TextAlign.center),
                  ),
                ),
            ]);
          }),
          if (_time.minutesSinceTwelve == widget.model.targetMinutes) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(widget.model.targetExplanation,
                  key: const ValueKey('workshop-clock-target'), style: _body),
            ),
          ],
          const SizedBox(height: 10),
          const Text(
              'Der kurze Zeiger zeigt die Stunde, der lange die Minuten. '
              'Die digitale Anzeige nutzt 24 Stunden.',
              style: _body),
        ],
      );
}

class WorkshopClockFace extends StatelessWidget {
  const WorkshopClockFace({
    super.key,
    required this.time,
    this.onMinuteSelected,
  });
  final WorkshopClockTime time;
  final ValueChanged<int>? onMinuteSelected;

  int _minuteAt(Offset position, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final offset = position - center;
    var turns =
        (math.atan2(offset.dy, offset.dx) + math.pi / 2) / (2 * math.pi);
    turns = (turns % 1 + 1) % 1;
    return (turns * 60).round() % 60;
  }

  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label: 'Analoge Uhr zu ${time.digital}: '
            '${time.hour} Uhr ${time.minute} Minuten. '
            'Kurzer goldener Stundenzeiger, langer blauer Minutenzeiger.',
        hint: onMinuteSelected == null
            ? null
            : 'Tippe oder ziehe auf dem Zifferblatt, um die Minute einzustellen. '
                'Die Minutenknöpfe sind eine Alternative.',
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 276),
            child: AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(builder: (context, constraints) {
                final size = constraints.biggest;
                return GestureDetector(
                  key: const ValueKey('workshop-clock-face-interactive'),
                  behavior: HitTestBehavior.opaque,
                  onTapUp: onMinuteSelected == null
                      ? null
                      : (details) => onMinuteSelected!(
                          _minuteAt(details.localPosition, size)),
                  onPanUpdate: onMinuteSelected == null
                      ? null
                      : (details) => onMinuteSelected!(
                          _minuteAt(details.localPosition, size)),
                  child: RepaintBoundary(
                    child: CustomPaint(
                      size: size,
                      painter: _ClockPainter(time,
                          MediaQuery.textScalerOf(context).scale(16) / 16),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      );
}

class _ClockPainter extends CustomPainter {
  const _ClockPainter(this.time, this.textScale);
  final WorkshopClockTime time;
  final double textScale;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 6;
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF08243E));
    canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = _cyan
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
    for (var mark = 0; mark < 60; mark++) {
      final angle = mark / 60 * 2 * math.pi - math.pi / 2;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
          center + direction * (radius - (mark % 5 == 0 ? 14 : 8)),
          center + direction * (radius - 3),
          Paint()
            ..color = _muted
            ..strokeWidth = mark % 5 == 0 ? 2 : 1);
    }
    void hand(double turns, double length, double width, Color color) {
      final angle = turns * 2 * math.pi - math.pi / 2;
      canvas.drawLine(
          center,
          center + Offset(math.cos(angle), math.sin(angle)) * radius * length,
          Paint()
            ..color = color
            ..strokeWidth = width
            ..strokeCap = StrokeCap.round);
    }

    hand(time.hourTurns, .48, 7, _gold);
    hand(time.minuteTurns, .84, 4, _cyan);
    canvas.drawCircle(center, 7, Paint()..color = _ink);

    // Keep every numeral legible when a hand points through its position.
    for (var hour = 1; hour <= 12; hour++) {
      final angle = hour / 12 * 2 * math.pi - math.pi / 2;
      final point =
          center + Offset(math.cos(angle), math.sin(angle)) * radius * .72;
      final label = TextPainter(
          text: TextSpan(
              text: '$hour',
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: math.min(17 * textScale, radius * .22),
                  color: _ink,
                  fontWeight: FontWeight.w900)),
          textDirection: TextDirection.ltr)
        ..layout();
      label.paint(canvas, point - Offset(label.width / 2, label.height / 2));
      label.dispose();
    }
  }

  @override
  bool shouldRepaint(_ClockPainter oldDelegate) =>
      time.minutesSinceTwelve != oldDelegate.time.minutesSinceTwelve ||
      textScale != oldDelegate.textScale;
}
