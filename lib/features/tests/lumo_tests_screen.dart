import '../../widgets/fox/lumo_character.dart';
import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../core/iq/iq_test_repository.dart';
import '../../core/test_result_repository.dart';
import '../../domain/iq/iq_puzzle.dart';
import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/design/lumo_design_system.dart';
import 'cognitive_profile_screen.dart';
import 'emotion_test_screen.dart';
import 'iq/iq_tests_card.dart';
import 'iq_test_screen.dart';
import 'school/school_test_result.dart';
import 'school/school_tests_hub_screen.dart';
import 'spatial/spatial_cards.dart';
import 'spatial/spatial_model.dart';
import 'spatial/spatial_repository.dart';
import 'spatial/spatial_test_screen.dart';

/// Tests wie in Heinz' Bild 05: Kategorie, Schwierigkeit, Test-Karte und das
/// echte letzte Ergebnis mit Bestleistung.
class LumoTestsScreen extends StatefulWidget {
  const LumoTestsScreen({
    super.key,
    required this.appState,
    required this.onSection,
    this.drawBackground = true,
    this.results = const TestResultRepository(),
    this.iqResults = const IqTestRepository(),
    this.schoolResults = const SchoolTestRepository(),
    this.spatialResults = const SpatialTestRepository(),
  });

  final LumoAppState appState;
  final ValueChanged<LumoSection> onSection;

  /// Im App-Rahmen malt die Shell die Szene vollflächig.
  final bool drawBackground;
  final TestResultRepository results;

  /// Gespeicherte Ergebnisse des Lumo Knobel-Tests.
  final IqTestRepository iqResults;

  /// Gespeicherte Schultests (die Note dazu steht nur im Elternbereich).
  final SchoolTestRepository schoolResults;

  /// Gespeicherte Ergebnisse des Lumo Holo-Denktests.
  final SpatialTestRepository spatialResults;

  @override
  State<LumoTestsScreen> createState() => _LumoTestsScreenState();
}

class _TestCategory {
  const _TestCategory({
    required this.title,
    required this.subject,
    required this.testTitle,
    required this.description,
    required this.icon,
    required this.color,
    required this.message,
  });

  final String title;
  final String subject;
  final String testTitle;
  final String description;
  final IconData icon;
  final Color color;
  final String message;
}

const _categories = <_TestCategory>[
  _TestCategory(
    title: 'Mathe',
    subject: 'Mathematik',
    testTitle: 'Mathe-Test',
    description: 'Rechnen, Zahlen und kleine Denkaufgaben',
    icon: Icons.calculate_rounded,
    color: Color(0xFFE08A26),
    message: 'Mathe-Test\nist bereit.\nRuhig rechnen.',
  ),
  _TestCategory(
    title: 'Deutsch',
    subject: 'Deutsch',
    testTitle: 'Deutsch-Test',
    description: 'Lesen, Sprache und Rechtschreibung',
    icon: Icons.menu_book_rounded,
    color: Color(0xFF7A3FE0),
    message: 'Deutsch-Test\nist bereit.\nLangsam lesen.',
  ),
  _TestCategory(
    title: 'Sachunterricht',
    subject: 'Sachunterricht',
    testTitle: 'Sachunterricht-Test',
    description: 'Tiere, Natur, Körper und Welt',
    icon: Icons.public_rounded,
    color: Color(0xFF14917F),
    message: 'Sachunterricht-Test\nist bereit.\nDu weißt schon viel!',
  ),
  _TestCategory(
    title: 'Englisch',
    subject: 'Englisch',
    testTitle: 'Englisch-Test',
    description: 'Wörter, Farben und Zahlen auf Englisch',
    icon: Icons.chat_bubble_rounded,
    color: Color(0xFFC63A86),
    message: 'Englisch-Test\nist bereit.\nLet’s go!',
  ),
  _TestCategory(
    title: 'Kreatives Denken',
    subject: 'Logik',
    testTitle: 'Denk-Test',
    description: 'Muster, Reihenfolgen und Knobelaufgaben',
    icon: Icons.extension_rounded,
    color: Color(0xFF2B5FD8),
    message: 'Denk-Test\nist bereit.\nSchau genau hin!',
  ),
];

const _mixed = _TestCategory(
  title: 'Gemischt',
  subject: 'Alle',
  testTitle: 'Mini-Test',
  description: 'Gemischte Aufgaben zum Aufwärmen',
  icon: Icons.flash_on_rounded,
  color: Color(0xFF167A84),
  message: 'Mini-Test\nist bereit.\nDu schaffst das!',
);

class _LumoTestsScreenState extends State<LumoTestsScreen> {
  _TestCategory _selected = _categories.first;
  bool _showAll = false;
  TestResultSummary _summary = const TestResultSummary();
  IqTestResult? _iqLast;
  SchoolTestResult? _schoolLast;
  SpatialTestResult? _spatialLast;

  List<_TestCategory> get _visible =>
      _showAll ? const [..._categories, _mixed] : _categories;

  late (LumoAppState, int, String, int, bool) _owner;
  int _resultsRevision = 0;
  (LumoAppState, int, String, int, bool) get _currentOwner {
    final app = widget.appState;
    return (app, app.profileGeneration, app.state.childName, app.state.grade, app.resetting);
  }

  @override
  void initState() {
    super.initState();
    widget.appState.addListener(_profileChanged);
    _reloadResults();
  }

  @override
  void didUpdateWidget(LumoTestsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appState != widget.appState) {
      oldWidget.appState.removeListener(_profileChanged);
      widget.appState.addListener(_profileChanged);
      _reloadResults();
    }
  }

  @override
  void dispose() {
    widget.appState.removeListener(_profileChanged);
    super.dispose();
  }

  void _profileChanged() {
    if (_currentOwner != _owner) setState(_reloadResults);
  }

  void _reloadResults() {
    _owner = _currentOwner;
    _resultsRevision++;
    _summary = const TestResultSummary();
    _iqLast = null;
    _schoolLast = null;
    _spatialLast = null;
    if (!widget.appState.resetting) {
      _loadResults();
      _loadIq();
      _loadSchool();
      _loadSpatial();
    }
  }

  Future<void> _loadResults() async {
    final revision = _resultsRevision;
    final summary = await widget.results.load(widget.appState.state.childName);
    if (mounted && _resultsRevision == revision) setState(() => _summary = summary);
  }

  Future<void> _loadIq() async {
    final revision = _resultsRevision;
    final id = await IqTestScreen.studentIdFor(widget.appState);
    if (!mounted || _resultsRevision != revision) return;
    final last = await widget.iqResults.latest(id);
    if (mounted && _resultsRevision == revision) setState(() => _iqLast = last);
  }

  Future<void> _loadSchool() async {
    final revision = _resultsRevision;
    final id = await IqTestScreen.studentIdFor(widget.appState);
    if (!mounted || _resultsRevision != revision) return;
    final all = await widget.schoolResults.loadAll(id);
    if (mounted && _resultsRevision == revision) {
      setState(() => _schoolLast = all.isEmpty ? null : all.last);
    }
  }

  Future<void> _loadSpatial() async {
    final revision = _resultsRevision;
    final id = await IqTestScreen.studentIdFor(widget.appState);
    if (!mounted || _resultsRevision != revision) return;
    final last = await widget.spatialResults.latest(id);
    if (mounted && _resultsRevision == revision) {
      setState(() => _spatialLast = last);
    }
  }

  Future<void> _openSpatial() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SpatialTestScreen(
          appState: widget.appState,
          repository: widget.spatialResults,
        ),
      ),
    );
    if (mounted) _loadSpatial();
  }

  Future<void> _openSchoolTests() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => SchoolTestsHubScreen(
          appState: widget.appState,
          repository: widget.schoolResults,
        ),
      ),
    );
    if (mounted) _loadSchool();
  }

  void _openEmotions() {
    Navigator.of(context).push<void>(MaterialPageRoute<void>(
      builder: (_) => EmotionTestScreen(appState: widget.appState),
    ));
  }

  Future<void> _openIq() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => IqTestScreen(
          appState: widget.appState,
          repository: widget.iqResults,
        ),
      ),
    );
    if (mounted) _loadIq();
  }

  bool get _reduceMotion {
    final settings = widget.appState.state.settings;
    return settings.reduceAnimations ||
        settings.calmMode ||
        MediaQuery.disableAnimationsOf(context);
  }

  _TestCategory _categoryFor(String subject) => [..._categories, _mixed]
      .firstWhere((c) => c.subject == subject, orElse: () => _mixed);

  void _start(_TestCategory category) {
    final state = widget.appState.state;
    widget.appState.update(state.copyWith(
      subject: category.subject,
      unit: 'Alle',
      mood: LumoMood.point,
      lumoMessage: category.message,
      sessionKind: LumoSessionKind.test,
    ));
    widget.onSection(LumoSection.exercises);
  }

  @override
  Widget build(BuildContext context) {
    final content = ListView(
      padding: const EdgeInsets.only(bottom: 20),
      children: [
        _buildHero(),
        _buildCategoryCard(),
        _buildTestCard(),
        _buildLastResult(),
        const SizedBox(height: 10),
        AnimatedBuilder(
          animation: widget.appState,
          builder: (context, _) => SchoolTestsCard(
            grade: widget.appState.state.grade.clamp(1, 4).toInt(),
            last: _schoolLast,
            onOpen: _openSchoolTests,
          ),
        ),
        IqTestsCard(
          key: const ValueKey('iq-test-start'),
          last: _iqLast,
          onOpen: _openIq,
        ),
        SpatialTestsCard(last: _spatialLast, onOpen: _openSpatial),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: Card(
            color: const Color(0xff193f46),
            child: ListTile(
              key: const ValueKey('emotion-test-start'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              leading: const Icon(Icons.diversity_1_rounded, color: Color(0xffa5ded0)),
              title: const Text('Gefühls-Kompass', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20)),
              subtitle: const Text('EQ-Entdeckertest · Vier Geschichten zum Mitfühlen und Mitdenken.',
                  style: TextStyle(color: Color(0xffcee3db), fontSize: 15)),
              trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white),
              onTap: _openEmotions,
            ),
          ),
        ),
        _buildCognitiveProfileCard(),
      ],
    );
    return widget.drawBackground
        ? LumoSceneBackground(
            scene: LumoScene.tests,
            showPlaceholderLabel: false,
            dimmed: true,
            child: content,
          )
        : content;
  }

  Widget _buildCognitiveProfileCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: LumoGlassCard(
        padding: const EdgeInsets.all(14),
        radius: 22,
        child: Row(
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF305FD8), Color(0xFF6C4CE6)],
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(color: Color(0x5537D2FD), blurRadius: 16),
                ],
              ),
              child: const Icon(Icons.psychology_alt_rounded,
                  color: Colors.white, size: 34),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Lumo Denkprofil · 50',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      color: LumoVisualTokens.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    '50 Aufgaben in 5 Bereichen: Muster, Zahlen, Sprache, Raum und Merken.',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      color: LumoVisualTokens.muted,
                      fontSize: 11.5,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Schulstufenbezogen · keine erfundene IQ-Zahl',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      color: LumoVisualTokens.cyanBright,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _GlowButton(
              key: const ValueKey('cognitive-profile-start'),
              label: 'Start',
              onTap: () async {
                await Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        CognitiveProfileScreen(appState: widget.appState),
                  ),
                );
                if (mounted) setState(() {});
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHero() {
    final shortcut = TextButton.styleFrom(
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      foregroundColor: const Color(0xfff6f1de),
      backgroundColor: const Color(0xff254853),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xff122e41), Color(0xff294d58)]),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 12, 12),
          child: Row(children: [
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Deine Tests', style: TextStyle(fontFamily: 'Nunito',
                    fontSize: 28, height: 1.1, fontWeight: FontWeight.w900, color: Colors.white)),
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [
                  TextButton(style: shortcut, onPressed: _openSchoolTests,
                    key: const ValueKey('tests-shortcut-school'), child: const Text('Schultests')),
                  TextButton(style: shortcut, onPressed: _openIq,
                    key: const ValueKey('tests-shortcut-puzzles'), child: const Text('Knobeln')),
                  TextButton(style: shortcut, onPressed: _openEmotions,
                    key: const ValueKey('tests-shortcut-emotions'), child: const Text('Gefühle')),
                ]),
              ],
            )),
            const SizedBox(width: 6),
            RepaintBoundary(child: LumoCharacter(pose: LumoDesignFoxPose.trophyWink,
                size: 86, reduceMotion: _reduceMotion, idleHops: false)),
          ]),
        ),
      ),
    );
  }

  Widget _buildCategoryCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: LumoGlassCard(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
        radius: 22,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Expanded(
                child: Text(
                  'Kategorie wählen',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    color: LumoVisualTokens.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              InkWell(
                key: const ValueKey('tests-show-all'),
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => _showAll = !_showAll),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 15),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(
                      _showAll ? 'Weniger' : 'Alle anzeigen',
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        color: LumoVisualTokens.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Icon(
                        _showAll
                            ? Icons.expand_less_rounded
                            : Icons.chevron_right_rounded,
                        color: LumoVisualTokens.white,
                        size: 18),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            LayoutBuilder(builder: (context, constraints) {
              const gap = 6.0;
              final columns = constraints.maxWidth < 330 ? 3 : 5;
              final width =
                  (constraints.maxWidth - (columns - 1) * gap) / columns;
              final height = width *
                  1.02 *
                  MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5);
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final category in _visible)
                    SizedBox(
                      width: width,
                      height: height,
                      child: _categoryTile(category, width * .5),
                    ),
                ],
              );
            }),
            const SizedBox(height: 12),
            const Text(
              'Schwierigkeit auswählen',
              style: TextStyle(
                fontFamily: 'Nunito',
                color: LumoVisualTokens.white,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            AnimatedBuilder(
              animation: widget.appState,
              builder: (context, _) => Row(children: [
                for (final level in const [-1, 0, 1]) ...[
                  if (level != -1) const SizedBox(width: 6),
                  Expanded(child: _levelPill(level)),
                ],
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _categoryTile(_TestCategory category, double iconSize) {
    final selected = identical(category, _selected);
    return Semantics(
      button: true,
      selected: selected,
      label: '${category.title}: ${category.testTitle}',
      excludeSemantics: true,
      child: GestureDetector(
        key: ValueKey('test-category-${category.subject}'),
        onTap: () => setState(() => _selected = category),
        child: AnimatedContainer(
          duration: _reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
          padding: const EdgeInsets.fromLTRB(3, 6, 3, 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color.lerp(category.color, Colors.white, .12)!,
                Color.lerp(category.color, Colors.black, .3)!,
              ],
            ),
            border: Border.all(
              color: selected
                  ? const Color(0xFFFFD873)
                  : Colors.white.withOpacity(.28),
              width: selected ? 2.4 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: (selected ? const Color(0xFFFFC94A) : category.color)
                    .withOpacity(selected ? .6 : .3),
                blurRadius: selected ? 16 : 8,
              ),
            ],
          ),
          child: Column(children: [
            Expanded(
              child: Center(
                child: Icon(category.icon,
                    size: iconSize,
                    color: Colors.white,
                    shadows: const [
                      Shadow(color: Color(0x88FFFFFF), blurRadius: 10)
                    ]),
              ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: 26,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    category.title.replaceFirst(' ', '\n'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      color: Colors.white,
                      fontSize: 12,
                      height: 1.05,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _levelPill(int level) {
    final state = widget.appState.state;
    final selected = state.testLevel == level;
    final label =
        switch (level) { -1 => 'Leicht', 0 => 'Mittel', _ => 'Schwer' };
    final stars = level + 2;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label, Aufgaben aus Klasse ${_gradeFor(level)}',
      excludeSemantics: true,
      child: GestureDetector(
        key: ValueKey('test-level-$level'),
        onTap: () => widget.appState.update(state.copyWith(testLevel: level)),
        child: AnimatedContainer(
          duration: _reduceMotion ? Duration.zero : const Duration(milliseconds: 220),
          height: 48,
          decoration: BoxDecoration(
            color: selected
                ? const Color(0xFF0F6B73)
                : LumoVisualTokens.navigation.withOpacity(.7),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? const Color(0xFF6FF3F0)
                  : LumoVisualTokens.cyan.withOpacity(.25),
              width: selected ? 2 : 1,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                        color: const Color(0xFF3FE6E0).withOpacity(.5),
                        blurRadius: 12)
                  ]
                : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 0; i < stars; i++)
                  Icon(Icons.star_rounded,
                      size: 18,
                      color: selected
                          ? const Color(0xFF8CF06B)
                          : const Color(0xFF8D9BB8)),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    color: LumoVisualTokens.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  int _gradeFor(int level) =>
      (widget.appState.state.grade + level).clamp(1, 4).toInt();

  Widget _buildTestCard() {
    final category = _selected;
    final picture = ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 62, height: 62,
        child: category.subject == 'Mathematik'
            ? Image.asset('assets/lumo_design/cards/test_rechnen.png', fit: BoxFit.cover)
            : ColoredBox(color: category.color, child: Icon(category.icon, color: Colors.white, size: 32)),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: LumoGlassCard(
        padding: const EdgeInsets.all(14), radius: 22,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            picture,
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(category.testTitle, style: const TextStyle(fontFamily: 'Nunito',
                  color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
              Text(category.description, style: const TextStyle(fontFamily: 'Nunito',
                  color: LumoVisualTokens.muted, fontSize: 14)),
            ])),
          ]),
          const SizedBox(height: 10),
          AnimatedBuilder(animation: widget.appState, builder: (context, _) => Wrap(
            spacing: 12, runSpacing: 4, children: [
              const _InfoChip(icon: Icons.description_outlined, text: '$kLumoTestQuestions Fragen'),
              const _InfoChip(icon: Icons.schedule_rounded, text: 'ca. 5 Min.'),
              _InfoChip(icon: Icons.school_rounded,
                  text: 'Klasse ${_gradeFor(widget.appState.state.testLevel)} · ohne Hilfe'),
            ],
          )),
          const SizedBox(height: 10),
          FilledButton(
            key: const ValueKey('tests-start'),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48),
              backgroundColor: const Color(0xffffcd71), foregroundColor: const Color(0xff272f36),
              textStyle: const TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900, fontSize: 17)),
            onPressed: () => _start(category), child: const Text('Starten'),
          ),
        ]),
      ),
    );
  }

  Widget _buildLastResult() {
    final last = _summary.last;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
      child: LumoGlassCard(
        padding: const EdgeInsets.all(10),
        radius: 22,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Expanded(
                child: Text(
                  'Letztes Ergebnis',
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    color: LumoVisualTokens.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (last != null)
                Text(
                  _date(last.finishedAt),
                  style: const TextStyle(
                    fontFamily: 'Nunito',
                    color: LumoVisualTokens.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ]),
            const SizedBox(height: 8),
            if (last == null)
              Row(children: [
                Opacity(
                  opacity: .55,
                  child: Image.asset('assets/lumo_design/icons/trophy_gold.png',
                      width: 56, height: 56),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Noch kein Test gemacht. Starte deinen ersten Test – '
                    'Lumo hebt dein Ergebnis hier auf.',
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      color: LumoVisualTokens.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ])
            else
              _resultRow(last),
          ],
        ),
      ),
    );
  }

  Widget _resultRow(TestResult last) {
    final category = _categoryFor(last.subject);
    final best = _summary.best[last.subject] ?? last;
    final ratio = last.correct / last.total;
    final praise = ratio >= .8
        ? 'Stark gemacht!'
        : ratio >= .5
            ? 'Gut gemacht!'
            : 'Weiter üben – du schaffst das!';
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        flex: 3,
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
          decoration: BoxDecoration(
            color: LumoVisualTokens.navigation.withOpacity(.6),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: LumoVisualTokens.cyan.withOpacity(.3)),
          ),
          child: Row(children: [
            Image.asset('assets/lumo_design/icons/trophy_gold.png',
                width: 62, height: 62),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${category.title} – ${category.testTitle}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      color: LumoVisualTokens.muted,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${last.correct} / ${last.total} richtig!',
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        color: LumoVisualTokens.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    praise,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      color: LumoVisualTokens.cyanBright,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ]),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        flex: 2,
        child: Column(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: LumoVisualTokens.navigation.withOpacity(.6),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: LumoVisualTokens.cyan.withOpacity(.3)),
            ),
            child: Row(children: [
              Image.asset('assets/lumo_design/icons/crown.png',
                  width: 26, height: 26),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Bestleistung',
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        color: LumoVisualTokens.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${best.correct} / ${best.total}',
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        color: LumoVisualTokens.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ]),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: _GlowButton(
              key: const ValueKey('tests-repeat'),
              label: 'Wiederholen',
              icon: Icons.refresh_rounded,
              outlined: true,
              onTap: () => _start(category),
            ),
          ),
        ]),
      ),
    ]);
  }

  static const _months = [
    'Jänner', 'Februar', 'März', 'April', 'Mai', 'Juni', 'Juli', //
    'August', 'September', 'Oktober', 'November', 'Dezember',
  ];

  String _date(DateTime d) => '${d.day}. ${_months[d.month - 1]} ${d.year}';
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: LumoVisualTokens.white, size: 15),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Nunito',
                color: LumoVisualTokens.white,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );
}

class _GlowButton extends StatelessWidget {
  const _GlowButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.outlined = false,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool outlined;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(99),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              gradient: outlined
                  ? null
                  : const LinearGradient(
                      colors: [Color(0xFF8BEFFF), LumoVisualTokens.cyan],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
              color: outlined ? const Color(0xFF0E3D86) : null,
              border: Border.all(
                color: outlined
                    ? LumoVisualTokens.cyanBright
                    : Colors.white.withOpacity(.8),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: LumoVisualTokens.cyan.withOpacity(.5),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: Colors.white, size: 18),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        color: outlined ? Colors.white : LumoVisualTokens.night,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                if (!outlined)
                  const Icon(Icons.chevron_right_rounded,
                      color: LumoVisualTokens.night, size: 20),
              ],
            ),
          ),
        ),
      );
}
