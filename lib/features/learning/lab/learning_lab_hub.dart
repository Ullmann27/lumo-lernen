import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../../../app/app_state.dart';
import '../../../core/learning_journey.dart';
import '../../../core/progress_repository.dart';
import '../../../theme/lumo_visual_tokens.dart';
import '../../learning_modules/learning_module_registry.dart';
import '../cross_grade_practice_screen.dart';
import '../curriculum_activities_screen.dart';
import 'learning_lab_screen.dart';
import 'learning_workshop_catalog.dart';
import 'learning_workshop_guide_screen.dart';

/// A searchable entrance to real learning models, local explanations, existing
/// practice and practical projects. Browsing never changes the profile grade.
class LearningLabHub extends StatefulWidget {
  const LearningLabHub({super.key, required this.appState});
  final LumoAppState appState;
  @override
  State<LearningLabHub> createState() => _LearningLabHubState();
}

class _LearningLabHubState extends State<LearningLabHub> {
  final _search = TextEditingController();
  bool _loading = true;
  String? _error;
  int? _generation;
  late int _grade;
  late int _enrolledGrade;
  String? _subject;
  WorkshopKind? _kind;
  Map<String, JourneySkill> _records = const {};

  @override
  void initState() {
    super.initState();
    _grade = widget.appState.state.grade.clamp(1, 4);
    _enrolledGrade = widget.appState.state.grade;
    widget.appState.addListener(_watchProfile);
    unawaited(_reload());
  }

  void _watchProfile() {
    if (!mounted) return;
    if ((_generation != null &&
            _generation != widget.appState.profileGeneration) ||
        _enrolledGrade != widget.appState.state.grade) {
      _generation = null;
      _enrolledGrade = widget.appState.state.grade;
      _grade = _enrolledGrade.clamp(1, 4);
      _subject = null;
      _kind = null;
      _search.clear();
      _records = const {};
      unawaited(_reload());
    }
  }

  Future<void> _reload() async {
    final generation = widget.appState.profileGeneration;
    _generation = generation;
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final owner = await widget.appState.captureLearningProfile();
      await widget.appState.prepareLearningLease(owner);
      await owner.profile.loadJourney();
      if (!mounted ||
          generation != widget.appState.profileGeneration ||
          !widget.appState.isCurrentLearningLease(owner)) {
        return;
      }
      setState(() {
        _records = owner.profile.journey.records;
        _loading = false;
      });
    } catch (_) {
      if (mounted && generation == widget.appState.profileGeneration) {
        setState(() {
          _loading = false;
          _error =
              'Dein Lernstand konnte nicht geladen werden. Bitte erneut versuchen.';
        });
      }
    }
  }

  Future<void> _open(WorkshopEntry entry) async {
    final app = widget.appState;
    Widget? screen;
    switch (entry.kind) {
      case WorkshopKind.guided:
        final topic = entry.lab!;
        if (topic.minimumGrade > app.state.grade) return;
        screen = LearningLabScreen(appState: app, topic: topic);
      case WorkshopKind.explanation:
        screen =
            LearningWorkshopGuideScreen(appState: app, guide: entry.guide!);
      case WorkshopKind.interactive:
        if (entry.grade != app.state.grade) return;
        screen = LearningModuleRegistry.builderFor(entry.moduleId!, app);
      case WorkshopKind.activity:
        screen = CurriculumActivitiesScreen(
            grade: entry.grade,
            subject: entry.subject,
            activityId: entry.activity!.id,
            appState: app);
      case WorkshopKind.practice:
        screen = CrossGradePracticeScreen(
          profileName: app.state.childName,
          enrolledGrade: app.state.grade,
          lessonGrade: entry.grade,
          subject: entry.subject,
          unit: entry.unit!,
          appState: app,
        );
    }
    if (screen == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => screen!),
    );
    if (mounted) unawaited(_reload());
  }

  void _resetFilters() => setState(() {
        _search.clear();
        _subject = null;
        _kind = null;
      });

  @override
  Widget build(BuildContext context) {
    final all = WorkshopCatalog.forGrade(_grade,
        enrolledGrade: widget.appState.state.grade);
    final entries = WorkshopCatalog.search(all,
        query: _search.text, subject: _subject, kind: _kind);
    final subjects = all.map((entry) => entry.subject).toSet().toList();
    return Scaffold(
      backgroundColor: LumoVisualTokens.night,
      appBar: AppBar(
        title: const Text('Lumos Lernwerkstatt'),
        foregroundColor: LumoVisualTokens.white,
        backgroundColor: LumoVisualTokens.night,
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                        padding: const EdgeInsets.all(16),
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(_error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  color: LumoVisualTokens.white)),
                          const SizedBox(height: 12),
                          FilledButton(
                              key: const ValueKey('lab-hub-retry'),
                              onPressed: () => unawaited(_reload()),
                              child: const Text('Erneut versuchen')),
                        ])))
                : LayoutBuilder(builder: (context, constraints) {
                    final scale =
                        MediaQuery.textScalerOf(context).scale(16) / 16;
                    final columns =
                        constraints.maxWidth >= 760 && scale < 1.6 ? 2 : 1;
                    return CustomScrollView(
                      key: const ValueKey('learning-lab-worlds'),
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                          sliver: SliverToBoxAdapter(
                              child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _header(),
                              const SizedBox(height: 18),
                              TextField(
                                key: const ValueKey('workshop-search'),
                                controller: _search,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 17),
                                onChanged: (_) => setState(() {}),
                                textInputAction: TextInputAction.search,
                                decoration: InputDecoration(
                                  hintText: 'Was möchtest du verstehen?',
                                  hintStyle:
                                      const TextStyle(color: Color(0xFFB6D1E8)),
                                  prefixIcon: const Icon(Icons.search_rounded,
                                      color: LumoVisualTokens.cyanBright),
                                  suffixIcon: _search.text.isEmpty
                                      ? null
                                      : IconButton(
                                          tooltip: 'Suche löschen',
                                          onPressed: () =>
                                              setState(_search.clear),
                                          icon: const Icon(Icons.close_rounded,
                                              color: Colors.white)),
                                  filled: true,
                                  fillColor: const Color(0xFF113456),
                                  border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(18)),
                                  contentPadding: const EdgeInsets.all(18),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _filters(subjects, constraints.maxWidth),
                              const SizedBox(height: 14),
                              Text(
                                  '${entries.length} Angebote · $_grade. Klasse',
                                  key: const ValueKey('workshop-result-count'),
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900)),
                              if (_grade != widget.appState.state.grade)
                                const Padding(
                                  padding: EdgeInsets.only(top: 8),
                                  child: Text(
                                      'Du stöberst in einer anderen Klasse. '
                                      'Deine Profilklasse bleibt gleich.',
                                      style: TextStyle(
                                          color: Color(0xFFCFDFF1),
                                          fontSize: 14,
                                          height: 1.4)),
                                ),
                              const SizedBox(height: 12),
                            ],
                          )),
                        ),
                        if (entries.isEmpty)
                          SliverToBoxAdapter(
                              child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(children: [
                              const Icon(Icons.search_off_rounded,
                                  color: Color(0xFF8FC8E4), size: 44),
                              const SizedBox(height: 12),
                              const Text(
                                  'Dazu ist hier noch kein Angebot sichtbar. '
                                  'Probiere ein kürzeres Suchwort oder ein anderes Fach.',
                                  key: ValueKey('workshop-no-results'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      height: 1.4)),
                              const SizedBox(height: 12),
                              OutlinedButton(
                                  key: const ValueKey('workshop-reset-filters'),
                                  style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                      foregroundColor: Colors.white),
                                  onPressed: _resetFilters,
                                  child: const Text(
                                      'Alle Angebote dieser Klasse')),
                            ]),
                          )),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 28),
                          sliver: SliverList(
                              delegate: SliverChildBuilderDelegate(
                            (context, row) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (var column = 0;
                                      column < columns;
                                      column++)
                                    Expanded(
                                        child: row * columns + column <
                                                entries.length
                                            ? Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 4),
                                                child: _card(entries[
                                                    row * columns + column]))
                                            : const SizedBox.shrink()),
                                ],
                              ),
                            ),
                            childCount: (entries.length / columns).ceil(),
                          )),
                        ),
                      ],
                    );
                  }),
      ),
    );
  }

  Widget _header() => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF145D8E),
                Color(0xFF27366F),
                Color(0xFF0B2744)
              ]),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFF6BCFF1), width: 1.3),
          boxShadow: const [
            BoxShadow(
                color: Color(0x3200B6E7), blurRadius: 24, offset: Offset(0, 8))
          ],
        ),
        child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Entdecken. Begreifen. Selber machen.',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 25,
                      height: 1.2,
                      fontWeight: FontWeight.w900)),
              SizedBox(height: 12),
              Text(
                  'Wähle ein Thema. Lass es dir zeigen, probiere es aus '
                  'oder starte dein eigenes Projekt.',
                  style: TextStyle(
                      color: Color(0xFFE2F5FF), fontSize: 17, height: 1.45)),
            ]),
      );

  Widget _filters(List<String> subjects, double width) {
    final dropdownStyle = Theme.of(context)
        .textTheme
        .titleMedium!
        .copyWith(color: Colors.white, fontSize: 16);
    final fields = <Widget>[
      _filterFrame(
          'Klasse',
          DropdownButton<int>(
            key: const ValueKey('workshop-grade'),
            value: _grade,
            isExpanded: true,
            underline: const SizedBox.shrink(),
            dropdownColor: const Color(0xFF123B68),
            style: dropdownStyle,
            items: [
              for (var grade = 1; grade <= 4; grade++)
                DropdownMenuItem(value: grade, child: Text('$grade. Klasse'))
            ],
            onChanged: (grade) {
              if (grade != null) {
                setState(() {
                  _grade = grade;
                  _subject = null;
                });
              }
            },
          )),
      _filterFrame(
          'Fach',
          DropdownButton<String>(
            key: const ValueKey('workshop-subject'),
            value: _subject ?? '',
            isExpanded: true,
            underline: const SizedBox.shrink(),
            dropdownColor: const Color(0xFF123B68),
            style: dropdownStyle,
            items: [
              const DropdownMenuItem(value: '', child: Text('Alle Fächer')),
              for (final subject in subjects)
                DropdownMenuItem(value: subject, child: Text(subject)),
            ],
            onChanged: (subject) => setState(() =>
                _subject = subject == null || subject.isEmpty ? null : subject),
          )),
      _filterFrame(
          'So lernst du',
          DropdownButton<WorkshopKind?>(
            key: const ValueKey('workshop-kind'),
            value: _kind,
            isExpanded: true,
            hint: const Text('Alle Angebote',
                style: TextStyle(color: Colors.white)),
            underline: const SizedBox.shrink(),
            dropdownColor: const Color(0xFF123B68),
            style: dropdownStyle,
            items: [
              const DropdownMenuItem<WorkshopKind?>(
                  value: null, child: Text('Alle Angebote')),
              for (final kind in WorkshopKind.values)
                DropdownMenuItem(value: kind, child: Text(_kindTitle(kind))),
            ],
            onChanged: (kind) => setState(() => _kind = kind),
          )),
    ];
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final columns = width >= 720 && scale < 1.6 ? 3 : 1;
    return Wrap(spacing: 12, runSpacing: 10, children: [
      for (final field in fields)
        SizedBox(
            width: math.max(1, (width - 32 - (columns - 1) * 12) / columns),
            child: field),
    ]);
  }

  Widget _filterFrame(String title, Widget dropdown) => Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 10, 0),
        decoration: BoxDecoration(
            color: const Color(0xFF113456),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF47718F))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(
                  color: Color(0xFF9EDBF0),
                  fontSize: 13,
                  fontWeight: FontWeight.w800)),
          ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: dropdown),
        ]),
      );

  Widget _card(WorkshopEntry entry) {
    final accent = _subjectColor(entry.subject);
    final topic = entry.lab;
    final record = topic == null
        ? null
        : _records[SkillRecord.makeId(topic.subject, topic.unit)];
    return Card(
      color: const Color(0xFF123B68),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: accent.withValues(alpha: .6), width: 1.2)),
      child: InkWell(
        key: ValueKey(topic == null
            ? 'workshop-entry-${entry.id}'
            : 'lab-topic-${topic.id}'),
        onTap: () => _open(entry),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                      color: accent.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(14)),
                  child: Icon(_subjectIcon(entry.subject),
                      color: accent, size: 27)),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(entry.title,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          height: 1.25,
                          fontWeight: FontWeight.w900))),
            ]),
            const SizedBox(height: 12),
            Text(
                '${entry.subject} · ${topic == null ? "${entry.grade}. Klasse" : "ab ${entry.grade}. Klasse"}',
                style: TextStyle(
                    color: accent, fontSize: 14, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(entry.goal,
                style: const TextStyle(
                    color: Color(0xFFD9E8F4), fontSize: 16, height: 1.4)),
            if (record != null) ...[
              const SizedBox(height: 12),
              Text(record.statusLabel,
                  style: const TextStyle(
                      color: LumoVisualTokens.cyanBright,
                      fontSize: 16,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(record.recommendationReason(DateTime.now()),
                  style: const TextStyle(
                      color: Colors.white, fontSize: 14, height: 1.35)),
            ],
            if (entry.extension) ...[
              const SizedBox(height: 8),
              const Text('Freiwillige Vertiefung',
                  style: TextStyle(
                      color: Color(0xFFFFD182), fontWeight: FontWeight.w800)),
            ],
            if (entry.activity?.requiresAdult == true) ...[
              const SizedBox(height: 8),
              const Text('Mit erwachsener Begleitung',
                  style: TextStyle(color: Color(0xFFFFD182), fontSize: 14)),
            ],
            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(children: [
                Expanded(
                    child: Text(entry.kindLabel,
                        style: TextStyle(
                            color: accent,
                            fontSize: 15,
                            fontWeight: FontWeight.w900))),
                const SizedBox(width: 12),
                Icon(Icons.arrow_forward_rounded, color: accent),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  static String _kindTitle(WorkshopKind kind) => switch (kind) {
        WorkshopKind.guided => 'Lernmodelle',
        WorkshopKind.explanation => 'Erklärstationen',
        WorkshopKind.interactive => 'Interaktive Module',
        WorkshopKind.activity => 'Aktivitäten & Projekte',
        WorkshopKind.practice => 'Freie Übungen',
      };

  static Color _subjectColor(String subject) => switch (subject) {
        'Mathematik' => const Color(0xFF70DFFF),
        'Deutsch' ||
        'Lesen' ||
        'Schreiben' ||
        'Rechtschreibung' =>
          const Color(0xFFD9B3FF),
        'Sachunterricht' => const Color(0xFF91E5BF),
        'Englisch' => const Color(0xFFFFB1D8),
        'Musik' || 'Kunst und Gestaltung' => const Color(0xFFFFC7A4),
        'Bewegung und Sport' ||
        'Verkehrs- und Mobilitätsbildung' =>
          const Color(0xFFFFDA8A),
        _ => const Color(0xFFBDBBFF),
      };

  static IconData _subjectIcon(String subject) => switch (subject) {
        'Mathematik' => Icons.calculate_rounded,
        'Deutsch' || 'Lesen' => Icons.menu_book_rounded,
        'Schreiben' || 'Rechtschreibung' => Icons.edit_rounded,
        'Sachunterricht' => Icons.eco_rounded,
        'Englisch' => Icons.translate_rounded,
        'Musik' => Icons.music_note_rounded,
        'Kunst und Gestaltung' => Icons.palette_rounded,
        'Technik und Design' => Icons.construction_rounded,
        'Bewegung und Sport' => Icons.sports_gymnastics_rounded,
        'Verkehrs- und Mobilitätsbildung' => Icons.directions_walk_rounded,
        _ => Icons.extension_rounded,
      };

  @override
  void dispose() {
    widget.appState.removeListener(_watchProfile);
    _search.dispose();
    super.dispose();
  }
}
