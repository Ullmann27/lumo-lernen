import 'package:flutter/material.dart';

import '../../../app/app_state.dart';
import '../../../theme/lumo_visual_tokens.dart';
import '../../../widgets/design/lumo_design_system.dart';
import '../../../widgets/design/lumo_motion.dart';
import '../iq/iq_style.dart';
import '../iq/iq_widgets.dart';
import '../iq_test_screen.dart';
import 'school_test_catalog.dart';
import 'school_test_result.dart';
import 'school_test_screen.dart';
import 'school_test_views.dart';

/// Karte „Schultests“ auf der Tests-Seite.
class SchoolTestsCard extends StatelessWidget {
  const SchoolTestsCard({
    super.key,
    required this.grade,
    required this.last,
    required this.onOpen,
  });

  final int grade;

  /// Letzter Schultest dieses Kindes (ohne Note – die steht bei den Eltern).
  final SchoolTestResult? last;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final result = last;
    final lastLine = result == null
        ? 'Noch kein Schultest gemacht'
        : 'Zuletzt: ${result.title}, ${result.points} von ${result.maxPoints}';
    const accent = Color(0xFFFFC94A);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Semantics(
        button: true,
        label: 'Schultests für die $grade. Klasse. $lastLine',
        excludeSemantics: true,
        onTap: onOpen,
        child: LumoPressable(
          radius: 24,
          glowColor: accent,
          child: GestureDetector(
            key: const ValueKey('school-tests-open'),
            behavior: HitTestBehavior.opaque,
            onTap: onOpen,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xF0134A7A), Color(0xF00B3260), Color(0xF4072654)],
                ),
                border: Border.all(color: accent.withValues(alpha: .8), width: 1.5),
                boxShadow: [
                  BoxShadow(
                      color: accent.withValues(alpha: .25),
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
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: const LinearGradient(
                            colors: [Color(0xFFFFD873), Color(0xFFE9A92D)]),
                      ),
                      child: const Icon(Icons.assignment_turned_in_rounded,
                          color: LumoVisualTokens.night, size: 36),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Schultests',
                              style: iqText(20,
                                  weight: FontWeight.w900, height: 1.1)),
                          const SizedBox(height: 2),
                          Text(
                            'Wie in der Schule: Mathe, Deutsch und '
                            'Sachunterricht für die $grade. Klasse.',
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

/// Übersicht der Schultests der eigenen Klasse, nach Fach geordnet.
class SchoolTestsHubScreen extends StatefulWidget {
  const SchoolTestsHubScreen({
    super.key,
    required this.appState,
    this.repository = const SchoolTestRepository(),
  });

  final LumoAppState appState;
  final SchoolTestRepository repository;

  @override
  State<SchoolTestsHubScreen> createState() => _SchoolTestsHubScreenState();
}

class _SchoolTestsHubScreenState extends State<SchoolTestsHubScreen> {
  Map<String, SchoolTestResult> _latest = const {};
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final revision = ++_revision;
    final id = await IqTestScreen.studentIdFor(widget.appState);
    final all = await widget.repository.loadAll(id);
    if (!mounted || revision != _revision) return;
    setState(() => _latest = {
          for (final result in all) result.testKey: result,
        });
  }

  Future<void> _open(SchoolTestDefinition test) async {
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(
      builder: (_) => SchoolTestScreen(
        appState: widget.appState,
        test: test,
        repository: widget.repository,
      ),
    ));
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final grade = widget.appState.state.grade.clamp(1, 4).toInt();
    final tests = SchoolTestCatalog.forGrade(grade);
    return Scaffold(
      backgroundColor: LumoVisualTokens.night,
      body: LumoSceneBackground(
        scene: LumoScene.tests,
        dimmed: true,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
                child: Row(children: [
                  IqRoundButton(
                    key: const ValueKey('school-hub-back'),
                    icon: Icons.arrow_back_rounded,
                    label: 'Zurück',
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Schultests',
                            style: iqText(24,
                                weight: FontWeight.w900,
                                height: 1.1,
                                shadows: iqScrim)),
                        Text('$grade. Klasse · wie in der Schule, ohne Hilfe',
                            style: iqText(14,
                                color: const Color(0xFFDCE8F8),
                                shadows: iqScrim)),
                      ],
                    ),
                  ),
                ]),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    for (final subject in SchoolTestSubject.values)
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 620),
                          child: _SubjectGroup(
                            subject: subject,
                            tests: [
                              for (final test in tests)
                                if (test.subject == subject) test,
                            ],
                            latest: _latest,
                            onOpen: _open,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubjectGroup extends StatelessWidget {
  const _SubjectGroup({
    required this.subject,
    required this.tests,
    required this.latest,
    required this.onOpen,
  });

  final SchoolTestSubject subject;
  final List<SchoolTestDefinition> tests;
  final Map<String, SchoolTestResult> latest;
  final ValueChanged<SchoolTestDefinition> onOpen;

  @override
  Widget build(BuildContext context) {
    final style = schoolSubjectStyle(subject);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Row(children: [
              Icon(style.icon, color: style.color, size: 24),
              const SizedBox(width: 8),
              Semantics(
                header: true,
                child: Text(subject.label,
                    style: iqText(20,
                        weight: FontWeight.w900,
                        color: style.color,
                        shadows: iqScrim)),
              ),
            ]),
          ),
          for (final test in tests)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _TestTile(
                test: test,
                color: style.color,
                last: latest[test.key],
                onOpen: () => onOpen(test),
              ),
            ),
        ],
      ),
    );
  }
}

class _TestTile extends StatelessWidget {
  const _TestTile({
    required this.test,
    required this.color,
    required this.last,
    required this.onOpen,
  });

  final SchoolTestDefinition test;
  final Color color;
  final SchoolTestResult? last;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final result = last;
    final facts = '${test.total} Aufgaben · etwa ${test.minutes} Min.';
    final lastLine = result == null
        ? 'Noch nicht gemacht'
        : 'Zuletzt ${result.points} von ${result.maxPoints} richtig · '
            '${result.finishedAt.day}.${result.finishedAt.month}.';
    return Semantics(
      button: true,
      label: '${test.title}, ${test.kind}. $facts. $lastLine',
      excludeSemantics: true,
      onTap: onOpen,
      child: LumoPressable(
        radius: 22,
        glowColor: color,
        child: GestureDetector(
          key: ValueKey('school-test-${test.id}'),
          behavior: HitTestBehavior.opaque,
          onTap: onOpen,
          child: IqPanel(
            accent: color,
            radius: 22,
            padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(test.title,
                          style: iqText(19, weight: FontWeight.w900, height: 1.15)),
                      const SizedBox(height: 2),
                      Text('${test.kind} · $facts',
                          style: iqText(13.5,
                              weight: FontWeight.w700,
                              color: LumoVisualTokens.muted)),
                      const SizedBox(height: 4),
                      Row(children: [
                        Icon(
                          result == null
                              ? Icons.radio_button_unchecked_rounded
                              : Icons.check_circle_rounded,
                          size: 16,
                          color: result == null ? LumoVisualTokens.muted : color,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(lastLine,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: iqText(13,
                                  color: result == null
                                      ? LumoVisualTokens.muted
                                      : color)),
                        ),
                      ]),
                    ],
                  ),
                ),
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withValues(alpha: .18),
                    border: Border.all(color: color.withValues(alpha: .7)),
                  ),
                  child: Icon(Icons.play_arrow_rounded, color: color, size: 30),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
