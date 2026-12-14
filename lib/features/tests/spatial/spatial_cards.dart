import 'package:flutter/material.dart';

import '../../../app/app_state.dart';
import '../../../core/iq/iq_test_repository.dart';
import '../../../domain/iq/iq_puzzle.dart';
import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/design/lumo_design_system.dart';
import '../../../widgets/design/lumo_motion.dart';
import '../../../widgets/holo/lumo_holo.dart';
import '../iq/iq_style.dart';
import '../iq_test_screen.dart';
import 'spatial_model.dart';
import 'spatial_repository.dart';
import 'spatial_views.dart';

const _months = [
  'Jänner', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', //
  'August', 'September', 'Oktober', 'November', 'Dezember',
];

String _date(DateTime d) => '${d.day}. ${_months[d.month - 1]} ${d.year}';

/// Karte „Lumo Holo-Denktest“ auf der Tests-Seite: zeigt die letzten echten
/// Denkpunkte oder dass der Test noch nicht gemacht wurde.
class SpatialTestsCard extends StatelessWidget {
  const SpatialTestsCard({super.key, required this.last, required this.onOpen});

  final SpatialTestResult? last;
  final VoidCallback onOpen;

  static final _icon = VoxelBuild(const [
    [2, 1],
    [1, 0],
  ]);

  @override
  Widget build(BuildContext context) {
    final result = last;
    final lastLine = result == null
        ? 'Noch kein Holo-Denktest gemacht'
        : 'Zuletzt: ${result.thinkingPoints} Denkpunkte · '
            '${_date(result.finishedAt)}';
    const accent = LumoHolo.cyan;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Semantics(
        button: true,
        label: 'Lumo Holo-Denktest. Denken im Raum mit Hologrammen. $lastLine',
        excludeSemantics: true,
        onTap: onOpen,
        child: LumoPressable(
          radius: 24,
          glowColor: accent,
          child: GestureDetector(
            key: const ValueKey('holo-test-open'),
            behavior: HitTestBehavior.opaque,
            onTap: onOpen,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xF00E4E86), Color(0xF0093A70), Color(0xF4072654)],
                ),
                border: Border.all(color: accent.withValues(alpha: .8), width: 1.5),
                boxShadow: [
                  BoxShadow(
                      color: accent.withValues(alpha: .28),
                      blurRadius: 24,
                      spreadRadius: -4),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: const Color(0xFF041A44),
                        border: Border.all(color: accent.withValues(alpha: .7)),
                      ),
                      child: CustomPaint(
                        painter: VoxelHoloPainter(
                            build: _icon, accent: accent, floor: false),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Lumo Holo-Denktest',
                              style: iqText(20,
                                  weight: FontWeight.w900, height: 1.1)),
                          const SizedBox(height: 2),
                          Text(
                            'Würfelbauten, Drehen, Spiegeln und Netze – '
                            'Denken im Raum.',
                            style: iqText(13.5,
                                weight: FontWeight.w700,
                                color: LumoVisualTokens.muted,
                                height: 1.3),
                          ),
                          const SizedBox(height: 4),
                          Text(lastLine,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: iqText(13, color: accent)),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded,
                        color: Colors.white, size: 30),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------ Elternbereich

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

/// Hinweis für Eltern: Was Denkpunkte sind – und was nicht.
const thinkingParentNotice =
    'Kein normierter IQ-Wert: Denkpunkte sind ein eigener Lumo-Wert. Jedes '
    'gelöste Rätsel zählt so viele Punkte wie seine Schwierigkeitsstufe. '
    'Die Tests sind spielerisch und nicht klinisch geeicht. Vergleichen Sie '
    'nur mit früheren Ergebnissen Ihres Kindes im selben Test. Bei Fragen zu '
    'Begabung oder Förderung hilft die Schulpsychologie.';

/// Eine Zeile im Profil: Bereich, gelöst/gesamt und Einstufung in Worten.
class _ProfileRow {
  const _ProfileRow(this.title, this.skill, this.solved, this.total);
  final String title;
  final String skill;
  final int solved;
  final int total;

  bool get strong => total > 0 && solved * 3 >= total * 2;
  bool get weak => total > 0 && solved * 3 <= total;
}

/// Elternbereich: Profil der beiden Denktests (Knobel-Test und
/// Holo-Denktest) je Bereich – mit echten Ergebnissen und ohne IQ-Zahl.
class ParentThinkingProfileCard extends StatefulWidget {
  const ParentThinkingProfileCard({
    super.key,
    required this.appState,
    this.iqRepository = const IqTestRepository(),
    this.spatialRepository = const SpatialTestRepository(),
  });

  final LumoAppState appState;
  final IqTestRepository iqRepository;
  final SpatialTestRepository spatialRepository;

  @override
  State<ParentThinkingProfileCard> createState() =>
      _ParentThinkingProfileCardState();
}

class _ParentThinkingProfileCardState extends State<ParentThinkingProfileCard> {
  List<IqTestResult>? _iq;
  List<SpatialTestResult>? _spatial;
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
  void didUpdateWidget(covariant ParentThinkingProfileCard oldWidget) {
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
      _iq = null;
      _spatial = null;
    });
    _load();
  }

  Future<void> _load() async {
    final revision = ++_revision;
    var iq = const <IqTestResult>[];
    var spatial = const <SpatialTestResult>[];
    try {
      final id = await IqTestScreen.studentIdFor(widget.appState);
      iq = await widget.iqRepository.loadAll(id);
      spatial = await widget.spatialRepository.loadAll(id);
    } catch (_) {
      // Ohne lesbare Daten bleibt der leere Zustand stehen.
    }
    if (!mounted || revision != _revision) return;
    setState(() {
      _iq = [...iq]..sort((a, b) => a.finishedAt.compareTo(b.finishedAt));
      _spatial = spatial;
    });
  }

  @override
  Widget build(BuildContext context) {
    final iq = _iq, spatial = _spatial;
    return LumoGlassCard(
      key: const ValueKey('parent-thinking-card'),
      padding: const EdgeInsets.all(16),
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            const Icon(Icons.view_in_ar_rounded, color: LumoHolo.cyan, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Text('Denktest-Profil',
                  style: _t(20, weight: FontWeight.w900)),
            ),
            IconButton(
              tooltip: 'Aktualisieren',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon:
                  const Icon(Icons.refresh_rounded, color: LumoVisualTokens.muted),
              onPressed: _load,
            ),
          ]),
          Text(
            'Ergebnisse von ${widget.appState.state.childName} aus dem '
            'Knobel-Test und dem Holo-Denktest.',
            style: _t(13, color: LumoVisualTokens.muted),
          ),
          const SizedBox(height: 10),
          Container(
            key: const ValueKey('parent-thinking-notice'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: LumoVisualTokens.cyan.withValues(alpha: .10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: LumoVisualTokens.cyan.withValues(alpha: .45)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded,
                    color: LumoVisualTokens.cyanBright, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child:
                      Text(thinkingParentNotice, style: _t(13, height: 1.4)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (iq == null || spatial == null)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Center(
                child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(strokeWidth: 3)),
              ),
            )
          else ...[
            _TestBlock(
              keyName: 'holo',
              title: 'Holo-Denktest (räumliches Denken)',
              emptyText: 'Noch kein Holo-Denktest gemacht.',
              points: [for (final r in spatial) (r.finishedAt, r.thinkingPoints)],
              solved: spatial.isEmpty ? 0 : spatial.last.solved,
              total: spatial.isEmpty ? 0 : spatial.last.total,
              rows: spatial.isEmpty
                  ? const []
                  : [
                      for (final s in spatial.last.areaScores)
                        _ProfileRow(
                            s.area.title, s.area.skill, s.solved, s.total),
                    ],
            ),
            const SizedBox(height: 14),
            _TestBlock(
              keyName: 'knobel',
              title: 'Knobel-Test (Muster, Reihen, Logik, Merken)',
              emptyText: 'Noch kein Knobel-Test gemacht.',
              points: [for (final r in iq) (r.finishedAt, r.thinkingPoints)],
              solved: iq.isEmpty ? 0 : iq.last.solved,
              total: iq.isEmpty ? 0 : iq.last.total,
              rows: iq.isEmpty
                  ? const []
                  : [
                      for (final s in iq.last.areaScores)
                        if (s.total > 0)
                          _ProfileRow(
                              s.area.title, s.area.skill, s.solved, s.total),
                    ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TestBlock extends StatelessWidget {
  const _TestBlock({
    required this.keyName,
    required this.title,
    required this.emptyText,
    required this.points,
    required this.solved,
    required this.total,
    required this.rows,
  });

  final String keyName;
  final String title;
  final String emptyText;

  /// Datum und Denkpunkte aller gespeicherten Tests, älteste zuerst.
  final List<(DateTime, int)> points;
  final int solved;
  final int total;
  final List<_ProfileRow> rows;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: _t(16, weight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(emptyText,
              key: ValueKey('parent-thinking-$keyName-empty'),
              style: _t(14.5, color: LumoVisualTokens.muted, height: 1.35)),
        ],
      );
    }
    final (date, latest) = points.last;
    final earlier = points.reversed.skip(1).take(4).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: _t(16, weight: FontWeight.w900)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: LumoVisualTokens.navigation.withValues(alpha: .6),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: LumoHolo.gold.withValues(alpha: .5)),
          ),
          child: Row(
            children: [
              Text('$latest',
                  key: ValueKey('parent-thinking-$keyName-points'),
                  style: _t(34,
                      weight: FontWeight.w900, color: LumoHolo.gold, height: 1)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Denkpunkte · ${_date(date)}',
                        style: _t(14.5, weight: FontWeight.w900)),
                    Text('$solved von $total Rätseln gelöst',
                        style: _t(13.5, color: LumoVisualTokens.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        for (final row in rows) _RowView(row: row),
        if (earlier.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            'Frühere Tests: ${[
              for (final (d, p) in earlier) '${d.day}.${d.month}.${d.year % 100}: $p',
            ].join(' · ')}',
            key: ValueKey('parent-thinking-$keyName-history'),
            style: _t(13, color: LumoVisualTokens.muted, height: 1.35),
          ),
        ],
      ],
    );
  }
}

class _RowView extends StatelessWidget {
  const _RowView({required this.row});

  final _ProfileRow row;

  @override
  Widget build(BuildContext context) {
    final (label, color) = row.strong
        ? ('stark', LumoHolo.mint)
        : row.weak
            ? ('üben', const Color(0xFFFF8FA3))
            : ('teilweise', LumoHolo.gold);
    return Semantics(
      label: '${row.title}: ${row.solved} von ${row.total} gelöst, $label. '
          '${row.skill}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(
                child: Text(row.title, style: _t(15, weight: FontWeight.w900)),
              ),
              Text('${row.solved} von ${row.total}', style: _t(14)),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: color.withValues(alpha: .7)),
                ),
                child: Text(label,
                    style: _t(12.5, weight: FontWeight.w900, color: color)),
              ),
            ]),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: row.total == 0 ? 0 : row.solved / row.total,
                minHeight: 6,
                backgroundColor: Colors.white.withValues(alpha: .18),
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            Text(row.skill,
                style: _t(12.5, color: LumoVisualTokens.muted, height: 1.3)),
          ],
        ),
      ),
    );
  }
}
