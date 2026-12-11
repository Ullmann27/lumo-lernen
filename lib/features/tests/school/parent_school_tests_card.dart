import 'package:flutter/material.dart';

import '../../../app/app_state.dart';
import '../../../core/school_exercise_generator.dart' show Curriculum;
import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/design/lumo_design_system.dart';
import '../iq_test_screen.dart';
import 'school_grade.dart';
import 'school_test_result.dart';
import 'school_test_views.dart';

const _green = Color(0xFF5EE6B8);
const _amber = Color(0xFFFFC94A);
const _rose = Color(0xFFFF8FA3);

TextStyle _t(double size,
        {FontWeight weight = FontWeight.w700,
        Color color = LumoVisualTokens.white,
        double? height}) =>
    TextStyle(
        fontFamily: 'Nunito',
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height);

/// Farbe einer Note: ruhig abgestuft, ohne Alarmrot für das Kind – diese
/// Karte sehen nur Erwachsene.
Color schoolMarkColor(SchoolMark mark) => switch (mark) {
      SchoolMark.sehrGut => _green,
      SchoolMark.gut => const Color(0xFF8BE28A),
      SchoolMark.befriedigend => _amber,
      SchoolMark.genuegend => const Color(0xFFFFA63D),
      SchoolMark.nichtGenuegend => _rose,
    };

/// Elternbereich: Orientierungsnoten der Schultests mit Punkten, Datum,
/// Klasse und Fach, Stärken und Schwächen je Thema und dem Verlauf.
///
/// Zeigt nur echte, gespeicherte Ergebnisse. Ohne Test steht ein leerer
/// Zustand da, keine Beispielzahl.
class ParentSchoolTestsCard extends StatefulWidget {
  const ParentSchoolTestsCard({
    super.key,
    required this.appState,
    this.repository = const SchoolTestRepository(),
  });

  final LumoAppState appState;
  final SchoolTestRepository repository;

  @override
  State<ParentSchoolTestsCard> createState() => _ParentSchoolTestsCardState();
}

class _ParentSchoolTestsCardState extends State<ParentSchoolTestsCard> {
  /// So viele Zeilen zeigt der Verlauf, bevor „Alle anzeigen“ nötig ist.
  static const _historyPreview = 5;

  List<SchoolTestResult>? _results;
  String? _selectedId;
  bool _showAll = false;
  bool _showMistakes = false;
  bool _showKey = false;
  int _revision = 0;
  late (int, String, int) _owner;

  (int, String, int) get _currentOwner {
    final app = widget.appState;
    return (app.profileGeneration, app.state.childName, app.state.grade);
  }

  @override
  void initState() {
    super.initState();
    _owner = _currentOwner;
    widget.appState.addListener(_profileChanged);
    _load();
  }

  @override
  void didUpdateWidget(covariant ParentSchoolTestsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appState != widget.appState) {
      oldWidget.appState.removeListener(_profileChanged);
      widget.appState.addListener(_profileChanged);
      _owner = _currentOwner;
      _load();
    }
  }

  @override
  void dispose() {
    widget.appState.removeListener(_profileChanged);
    super.dispose();
  }

  void _profileChanged() {
    if (_currentOwner == _owner) return;
    _owner = _currentOwner;
    // Ergebnisse eines anderen Kindes dürfen nie stehen bleiben.
    setState(() {
      _results = null;
      _selectedId = null;
    });
    _load();
  }

  Future<void> _load() async {
    final revision = ++_revision;
    List<SchoolTestResult> results;
    try {
      final id = await IqTestScreen.studentIdFor(widget.appState);
      results = await widget.repository.loadAll(id);
    } catch (_) {
      results = const [];
    }
    if (!mounted || revision != _revision) return;
    setState(() => _results = results);
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return LumoGlassCard(
      key: const ValueKey('parent-school-tests-card'),
      padding: const EdgeInsets.all(16),
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            const Icon(Icons.assignment_turned_in_rounded,
                color: _amber, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text('Schultests und Noten',
                  style: _t(20, weight: FontWeight.w900)),
            ),
            IconButton(
              tooltip: 'Aktualisieren',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: const Icon(Icons.refresh_rounded,
                  color: LumoVisualTokens.muted),
              onPressed: _load,
            ),
          ]),
          Text(
            'Ergebnisse von ${widget.appState.state.childName} aus dem '
            'Bereich „Tests“ unter „Schultests“.',
            style: _t(13, color: LumoVisualTokens.muted),
          ),
          const SizedBox(height: 10),
          const _Notice(),
          const SizedBox(height: 12),
          if (results == null)
            Text('Lade Ergebnisse …',
                style: _t(14, color: LumoVisualTokens.muted))
          else if (results.isEmpty)
            Text(
              'Noch kein Schultest gemacht. Sobald Ihr Kind einen Schultest '
              'abgibt, stehen hier Note, Punkte, Datum und die Themen, die '
              'schon sicher sind oder noch Übung brauchen.',
              key: const ValueKey('parent-school-tests-empty'),
              style: _t(14.5, height: 1.35),
            )
          else
            ..._content(results),
        ],
      ),
    );
  }

  List<Widget> _content(List<SchoolTestResult> oldestFirst) {
    final results = oldestFirst.reversed.toList(growable: false);
    final selected = results.firstWhere((r) => r.id == _selectedId,
        orElse: () => results.first);
    final shown = _showAll ? results : results.take(_historyPreview).toList();
    final mistakes = [
      for (final item in selected.items)
        if (!item.correct) item,
    ];
    return [
      _ResultSummary(
          result: selected, latest: identical(selected, results.first)),
      const SizedBox(height: 12),
      Text('Stärken und Schwächen je Thema', style: _t(15, weight: FontWeight.w900)),
      const SizedBox(height: 6),
      for (final area in selected.areas) _AreaRow(area: area),
      if (mistakes.isNotEmpty) ...[
        const SizedBox(height: 4),
        _Toggle(
          key: const ValueKey('parent-school-tests-mistakes'),
          open: _showMistakes,
          label: mistakes.length == 1
              ? '1 Aufgabe mit Fehler ansehen'
              : '${mistakes.length} Aufgaben mit Fehler ansehen',
          onTap: () => setState(() => _showMistakes = !_showMistakes),
        ),
        if (_showMistakes)
          for (final item in mistakes) _MistakeRow(item: item),
      ],
      const SizedBox(height: 12),
      Text(
          results.length == 1
              ? 'Verlauf · 1 Test'
              : 'Verlauf · ${results.length} Tests',
          style: _t(15, weight: FontWeight.w900)),
      const SizedBox(height: 6),
      for (final result in shown)
        _HistoryRow(
          key: ValueKey('parent-school-tests-row-${result.id}'),
          result: result,
          selected: result.id == selected.id,
          onTap: () => setState(() {
            _selectedId = result.id;
            _showMistakes = false;
          }),
        ),
      if (results.length > _historyPreview)
        _Toggle(
          key: const ValueKey('parent-school-tests-all'),
          open: _showAll,
          label: _showAll ? 'Weniger anzeigen' : 'Alle ${results.length} anzeigen',
          onTap: () => setState(() => _showAll = !_showAll),
        ),
      const SizedBox(height: 4),
      _Toggle(
        key: const ValueKey('parent-school-tests-key'),
        open: _showKey,
        label: 'Punkteschlüssel dieses Tests',
        onTap: () => setState(() => _showKey = !_showKey),
      ),
      if (_showKey) _KeyTable(maxPoints: selected.maxPoints),
    ];
  }
}

/// Ehrliche Einordnung: Orientierungsnote, keine schulische Beurteilung.
class _Notice extends StatelessWidget {
  const _Notice();

  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('parent-school-tests-notice'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0x331A5FB4),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: LumoVisualTokens.cyan.withValues(alpha: .45)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline_rounded,
                color: LumoVisualTokens.cyanBright, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(SchoolGradeKey.parentNotice,
                  style: _t(13, height: 1.35)),
            ),
          ],
        ),
      );
}

class _ResultSummary extends StatelessWidget {
  const _ResultSummary({required this.result, required this.latest});

  final SchoolTestResult result;
  final bool latest;

  @override
  Widget build(BuildContext context) {
    final color = schoolMarkColor(result.mark);
    final minutes = (result.durationMs / 60000).round();
    return Container(
      key: const ValueKey('parent-school-tests-summary'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: LumoVisualTokens.navigation.withValues(alpha: .6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: .55)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Semantics(
            label: 'Orientierungsnote ${result.mark.number}, ${result.mark.label}',
            excludeSemantics: true,
            child: Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: .16),
                border: Border.all(color: color, width: 2.5),
              ),
              child: Text('${result.mark.number}',
                  key: const ValueKey('parent-school-tests-mark'),
                  style: _t(40, weight: FontWeight.w900, color: color, height: 1)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(latest ? 'Letzter Test' : 'Ausgewählter Test',
                    style: _t(12, color: LumoVisualTokens.muted)),
                Text('${result.title} · ${result.kind}',
                    style: _t(16.5, weight: FontWeight.w900, height: 1.2)),
                Text(
                  '${result.subject.label} · ${result.grade}. Klasse · '
                  '${schoolDateLabel(result.finishedAt)}',
                  style: _t(13, color: LumoVisualTokens.muted),
                ),
                const SizedBox(height: 4),
                Text(
                  'Orientierungsnote: ${result.mark.label}',
                  style: _t(16, weight: FontWeight.w900, color: color),
                ),
                Text(
                  '${result.points} von ${result.maxPoints} Punkten '
                  '(${result.percent} %)',
                  key: const ValueKey('parent-school-tests-points'),
                  style: _t(14.5),
                ),
                if (minutes > 0)
                  Text('Dauer: etwa $minutes Min.',
                      style: _t(13, color: LumoVisualTokens.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AreaRow extends StatelessWidget {
  const _AreaRow({required this.area});

  final SchoolAreaResult area;

  @override
  Widget build(BuildContext context) {
    final (label, color) = area.strong
        ? ('sicher', _green)
        : area.weak
            ? ('üben', _rose)
            : ('teilweise', _amber);
    final unit = area.practiceUnit;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
              child: Text(area.title, style: _t(14.5, weight: FontWeight.w800)),
            ),
            Text('${area.correct} von ${area.total}', style: _t(14)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: color.withValues(alpha: .7)),
              ),
              child: Text(label,
                  style: _t(12, weight: FontWeight.w900, color: color)),
            ),
          ]),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: area.total <= 0 ? 0 : area.correct / area.total,
              minHeight: 7,
              backgroundColor: const Color(0x33FFFFFF),
              color: color,
            ),
          ),
          if (unit != null)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text('Fehler vor allem bei: ${Curriculum.prettifyUnit(unit)}',
                  style: _t(12.5, color: LumoVisualTokens.muted)),
            ),
        ],
      ),
    );
  }
}

class _MistakeRow extends StatelessWidget {
  const _MistakeRow({required this.item});

  final SchoolItemResult item;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0x22FFFFFF),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${item.areaTitle} · ${Curriculum.prettifyUnit(item.unit)}',
                style: _t(12, color: LumoVisualTokens.muted)),
            Text(item.prompt.replaceAll('\n', ' '),
                style: _t(14, weight: FontWeight.w800, height: 1.3)),
            const SizedBox(height: 2),
            Text('Antwort des Kindes: ${item.given}',
                style: _t(13.5, color: _rose)),
            Text('Richtig: ${item.expected}', style: _t(13.5, color: _green)),
          ],
        ),
      );
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    super.key,
    required this.result,
    required this.selected,
    required this.onTap,
  });

  final SchoolTestResult result;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = schoolMarkColor(result.mark);
    final d = result.finishedAt;
    return Semantics(
      button: true,
      selected: selected,
      label: '${schoolDateLabel(d)}, ${result.title}, ${result.grade}. Klasse, '
          '${result.points} von ${result.maxPoints} Punkten, '
          'Orientierungsnote ${result.mark.number}, ${result.mark.label}',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? const Color(0x331A5FB4) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: selected
                    ? LumoVisualTokens.cyan.withValues(alpha: .6)
                    : const Color(0x22FFFFFF)),
          ),
          child: Row(children: [
            SizedBox(
              width: 58,
              child: Text('${d.day}.${d.month}.${d.year % 100}',
                  style: _t(13, color: LumoVisualTokens.muted)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(result.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(14.5, weight: FontWeight.w800)),
                  Text('${result.subject.label} · ${result.grade}. Klasse',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(12, color: LumoVisualTokens.muted)),
                ],
              ),
            ),
            Text('${result.points}/${result.maxPoints}', style: _t(14)),
            const SizedBox(width: 10),
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: .16),
                border: Border.all(color: color, width: 1.6),
              ),
              child: Text('${result.mark.number}',
                  style: _t(17, weight: FontWeight.w900, color: color, height: 1)),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    super.key,
    required this.open,
    required this.label,
    required this.onTap,
  });

  final bool open;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          style: TextButton.styleFrom(
            minimumSize: const Size(0, 48),
            foregroundColor: LumoVisualTokens.cyanBright,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            textStyle: _t(14, weight: FontWeight.w900),
          ),
          onPressed: onTap,
          icon: Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded),
          label: Text(label),
        ),
      );
}

/// Punkteschlüssel in Punkten des gewählten Tests.
class _KeyTable extends StatelessWidget {
  const _KeyTable({required this.maxPoints});

  final int maxPoints;

  @override
  Widget build(BuildContext context) {
    const steps = SchoolGradeKey.steps;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(children: [
              SizedBox(
                width: 150,
                child: Text('${steps[i].mark.number} · ${steps[i].mark.label}',
                    style: _t(13.5,
                        weight: FontWeight.w800,
                        color: schoolMarkColor(steps[i].mark))),
              ),
              Expanded(
                child: Text(
                  steps[i].minPercent == 0
                      ? 'unter ${steps[i - 1].minPercent} % · weniger als '
                          '${SchoolGradeKey.minPointsFor(steps[i - 1].mark, maxPoints)} Punkte'
                      : 'ab ${steps[i].minPercent} % · ab '
                          '${SchoolGradeKey.minPointsFor(steps[i].mark, maxPoints)} '
                          'von $maxPoints Punkten',
                  style: _t(13.5),
                ),
              ),
            ]),
          ),
      ],
    );
  }
}
