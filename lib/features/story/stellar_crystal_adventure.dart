import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../widgets/design/lumo_design_system.dart';
import '../../widgets/design/lumo_task_motion.dart';
import 'baby_lumo_reactions.dart';
import 'stellar_crystal_graph.dart';
import 'stellar_crystal_progress_store.dart';

/// Local opt-in quest. Persistent routes are bound to their captured child.
class LumoStellarCrystalAdventure extends StatefulWidget {
  const LumoStellarCrystalAdventure({
    super.key,
    this.grade = 2,
    this.mission = stellarCrystalMission,
    this.profileId,
    this.appState,
    this.owner,
  });

  final int grade;

  /// Defaults to the original #580 mission; B08 adds further missions.
  final StellarMission mission;
  final String? profileId;
  final LumoAppState? appState;
  final LearningProfileLease? owner;

  @override
  State<LumoStellarCrystalAdventure> createState() =>
      _LumoStellarCrystalAdventureState();
}

class _LumoStellarCrystalAdventureState
    extends State<LumoStellarCrystalAdventure> {
  late StellarCrystalSession _session;
  final StellarCrystalProgressStore _progressStore =
      StellarCrystalProgressStore();
  final ScrollController _scroll = ScrollController();
  // Darstellung von Baby-LUMO; fachliche Wahrheit bleibt in [_session].
  late final BabyLumoReactionController _lumo;
  bool _loadingProgress = false;
  bool _restoreFailed = false;
  int _restoreGeneration = 0;

  bool get _ownerValid {
    final app = widget.appState;
    final owner = widget.owner;
    if (app == null && owner == null) return true;
    return app != null && owner != null &&
        owner.studentId == widget.profileId &&
        app.isCurrentLearningLease(owner);
  }

  bool get _canMutate => _ownerValid &&
      !(widget.appState?.backupBusy ?? false) &&
      !_loadingProgress && !_restoreFailed;

  void _ownerChanged() {
    if (mounted) setState(() {});
  }

  Future<T> _storage<T>(Future<T> Function() operation) {
    final app = widget.appState;
    final owner = widget.owner;
    if (app == null && owner == null) return Future<T>.sync(operation);
    if (app == null || owner == null || !_ownerValid) {
      return Future<T>.error(StateError('Abenteuerprofil nicht verfügbar.'));
    }
    return app.runStellarStorage(owner, operation);
  }

  @override
  void initState() {
    super.initState();
    widget.appState?.addListener(_ownerChanged);
    _session = StellarCrystalSession(
        grade: widget.grade, mission: widget.mission);
    _lumo = BabyLumoReactionController(
        babyLumoReactionForCue(_session.node.motionCue));
    _restoreForCurrentOwner();
  }

  @override
  void didUpdateWidget(covariant LumoStellarCrystalAdventure oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appState != widget.appState) {
      oldWidget.appState?.removeListener(_ownerChanged);
      widget.appState?.addListener(_ownerChanged);
    }
    if (oldWidget.appState == widget.appState &&
        identical(oldWidget.owner, widget.owner) &&
        oldWidget.profileId == widget.profileId &&
        oldWidget.grade == widget.grade &&
        oldWidget.mission.id == widget.mission.id) {
      return;
    }
    _restoreGeneration++;
    _session = StellarCrystalSession(
        grade: widget.grade, mission: widget.mission);
    _lumo.enterCue(_session.node.motionCue);
    _restoreForCurrentOwner();
  }

  void _restoreForCurrentOwner() {
    final profileId = widget.profileId?.trim();
    _restoreFailed = false;
    if (profileId == null || profileId.isEmpty || !_ownerValid) {
      _loadingProgress = false;
      return;
    }
    _loadingProgress = true;
    final generation = ++_restoreGeneration;
    unawaited(_restoreProgress(profileId, generation));
  }

  Future<void> _restoreProgress(String profileId, int generation) async {
    StellarCrystalSession? restored;
    try {
      restored = await _storage(() => _progressStore.load(
        profileId: profileId,
        grade: widget.grade,
        mission: widget.mission,
      ));
    } catch (_) {
      if (!mounted || generation != _restoreGeneration) return;
      setState(() {
        _loadingProgress = false;
        _restoreFailed = true;
      });
      return;
    }
    if (!mounted || generation != _restoreGeneration || !_ownerValid) return;
    setState(() {
      if (restored != null) _session = restored;
      _loadingProgress = false;
    });
    if (restored != null) _lumo.enterCue(restored.node.motionCue);
  }

  void _saveProgress() {
    final profileId = widget.profileId?.trim();
    if (profileId == null || profileId.isEmpty) return;
    unawaited(_persistProgress(profileId, _session));
  }

  Future<void> _persistProgress(
      String profileId, StellarCrystalSession session) async {
    try {
      await _storage(() =>
          _progressStore.save(profileId: profileId, session: session));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Der Abenteuerstand konnte nicht gespeichert werden.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    widget.appState?.removeListener(_ownerChanged);
    _lumo.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _advance(int revision, int index) {
    if (!_canMutate || !_session.choose(revision, index)) return;
    if (_session.showingErrorHelp) {
      // Fehlerhilfe: immer ermutigen, egal welcher Cue im Graphen steht.
      _lumo.report(BabyLumoEvent.answerIncorrect);
    } else {
      _lumo.enterCue(_session.node.motionCue);
    }
    setState(() {});
    _saveProgress();
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _restart() {
    if (!_canMutate) return;
    setState(_session.restart);
    _lumo.enterCue(_session.node.motionCue);
    _saveProgress();
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// Bot A meldet „Aufgabe fertig eingeblendet“ (onRevealed). Veraltete
  /// Meldungen eines schon verlassenen Knotens werden verworfen.
  void _taskRevealed(int revision) {
    if (!mounted || !_ownerValid || revision != _session.revision) return;
    // Die Ermutigung einer Fehlerhilfe wird nicht durch „erklären“ ersetzt.
    if (_session.showingErrorHelp) return;
    _lumo.taskRevealed(_session.node.motionCue);
  }

  @override
  Widget build(BuildContext context) {
    if (!_ownerValid || _restoreFailed) {
      return Scaffold(
        backgroundColor: const Color(0xFF102841),
        appBar: AppBar(title: Text(widget.mission.title)),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    !_ownerValid
                        ? 'Das Abenteuer gehört zum vorherigen Kinderprofil.'
                        : 'Dein Abenteuerstand konnte nicht geladen werden.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                  ),
                  const SizedBox(height: 16),
                  if (_ownerValid)
                    FilledButton(
                      key: const ValueKey('stellar-retry-load'),
                      onPressed: widget.appState?.backupBusy == true
                          ? null
                          : () => setState(_restoreForCurrentOwner),
                      child: const Text('Erneut versuchen'),
                    ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Zurück zu den Lernabenteuern'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final node = _session.node;
    final revision = _session.revision;
    final reduced = MediaQuery.of(context).disableAnimations;
    final progressText = 'Kristalle: ${_session.crystals} von 3';
    final active = ModalRoute.of(context)?.isCurrent ?? true;
    return Scaffold(
      backgroundColor: const Color(0xFF102841),
      appBar: AppBar(
        backgroundColor: const Color(0xFF102841),
        foregroundColor: Colors.white,
        title: Text(widget.mission.title),
      ),
      body: LumoSceneBackground(
        scene: LumoScene.library,
        dimmed: true,
        child: SafeArea(
          top: false,
          child: _loadingProgress
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(
                        key: ValueKey('stellar-progress-loading'),
                      ),
                      SizedBox(height: 12),
                      Text('Abenteuer wird fortgesetzt…',
                          style: TextStyle(color: Colors.white)),
                    ],
                  ),
                )
              : LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xF0172E54),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF67D9E5)),
                        ),
                        child: Column(
                          children: [
                            Text('${widget.mission.place} · ${_session.grade}. KLASSE',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.cyan.shade100,
                                fontWeight: FontWeight.w800)),
                            const SizedBox(height: 8),
                            Semantics(
                              label: progressText,
                              liveRegion: true,
                              child: ExcludeSemantics(
                                child: Column(children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      for (var slot = 1; slot <= 3; slot++)
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 6),
                                          child: Icon(
                                            _session.hasCrystal(slot)
                                                ? Icons.diamond_rounded
                                                : Icons.diamond_outlined,
                                            color: _session.hasCrystal(slot)
                                                ? const Color(0xFFFFD873)
                                                : const Color(0xFF8DA8CA),
                                            size: 32,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(progressText, style: const TextStyle(
                                    color: Colors.white, fontWeight: FontWeight.w800)),
                                ]),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [
                              Color(0xFF233F69), Color(0xFF39265F),
                            ]),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: const Color(0xFF8EAAD9)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: ValueListenableBuilder<BabyLumoReaction>(
                                  valueListenable: _lumo,
                                  builder: (context, reaction, _) => BabyLumoReactionAvatar(
                                    foxKey: const ValueKey('stellar-original-baby-lumo'),
                                    size: 132,
                                    active: active,
                                    reducedMotion: reduced,
                                    reaction: reaction,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text('LUMO', textAlign: TextAlign.center,
                                style: TextStyle(color: Color(0xFFFFD873),
                                  fontSize: 14, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 8),
                              Semantics(
                                header: true,
                                child: Text(node.title, textAlign: TextAlign.center,
                                  style: const TextStyle(color: Colors.white,
                                    fontSize: 23, fontWeight: FontWeight.w900)),
                              ),
                              const SizedBox(height: 12),
                              Text(node.text, style: const TextStyle(
                                color: Color(0xFFF4F7FF), fontSize: 19, height: 1.5)),
                            ],
                          ),
                      ),
                      const SizedBox(height: 16),
                      LumoTaskReveal(
                        key: const ValueKey('stellar-task-reveal'),
                        revealKey: revision,
                        reduced: reduced,
                        onRevealed: () => _taskRevealed(revision),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                          for (var index = 0; index < node.choices.length; index++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: FilledButton(
                                key: ValueKey('stellar-choice-$index'),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(48, 56),
                                  backgroundColor: const Color(0xFF285A83),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                  textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                                ),
                                onPressed: _canMutate
                                    ? () => _advance(revision, index)
                                    : null,
                                child: Text(node.choices[index].label, textAlign: TextAlign.center),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_session.completed) ...[
                        const Text('Alle drei Kristalle leuchten!',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Color(0xFFFFD873),
                            fontSize: 18, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 12),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(48, 56)),
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Text('Zurück zu den Lernabenteuern'),
                        ),
                      ],
                      const SizedBox(height: 4),
                      OutlinedButton(
                        key: const ValueKey('stellar-restart'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF8DA8CA))),
                        onPressed: _canMutate ? _restart : null,
                        child: Text(_session.completed
                            ? 'Noch ein Abenteuer spielen'
                            : 'Abenteuer neu starten'),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Kristalle gelten nur für dieses Abenteuer.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFFD4EAF5), fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
