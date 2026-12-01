import 'dart:async';

import 'package:flutter/material.dart';

import '../../widgets/design/lumo_design_system.dart';
import '../../widgets/design/lumo_task_motion.dart';
import 'baby_lumo_reactions.dart';
import 'stellar_crystal_graph.dart';
import 'stellar_crystal_progress_store.dart';

/// Local, opt-in quest. Does not read or write a child's global profile.
class LumoStellarCrystalAdventure extends StatefulWidget {
  const LumoStellarCrystalAdventure({
    super.key,
    this.grade = 2,
    this.mission = stellarCrystalMission,
    this.profileId,
  });

  final int grade;

  /// Defaults to the original #580 mission; B08 adds further missions.
  final StellarMission mission;
  final String? profileId;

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
  int _restoreGeneration = 0;

  @override
  void initState() {
    super.initState();
    _session =
        StellarCrystalSession(grade: widget.grade, mission: widget.mission);
    _lumo = BabyLumoReactionController(
        babyLumoReactionForCue(_session.node.motionCue));
    _restoreForCurrentOwner();
  }

  @override
  void didUpdateWidget(covariant LumoStellarCrystalAdventure oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profileId == widget.profileId &&
        oldWidget.grade == widget.grade &&
        oldWidget.mission.id == widget.mission.id) {
      return;
    }
    _restoreGeneration++;
    _session =
        StellarCrystalSession(grade: widget.grade, mission: widget.mission);
    _lumo.enterCue(_session.node.motionCue);
    _restoreForCurrentOwner();
  }

  void _restoreForCurrentOwner() {
    final profileId = widget.profileId?.trim();
    if (profileId == null || profileId.isEmpty) {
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
      restored = await _progressStore.load(
        profileId: profileId,
        grade: widget.grade,
        mission: widget.mission,
      );
    } catch (_) {
      // Keep the mission playable if local storage is temporarily unavailable.
    }
    if (!mounted || generation != _restoreGeneration) return;
    setState(() {
      if (restored != null) _session = restored;
      _loadingProgress = false;
    });
    if (restored != null) _lumo.enterCue(restored.node.motionCue);
  }

  void _saveProgress() {
    final profileId = widget.profileId?.trim();
    if (profileId == null || profileId.isEmpty) return;
    final session = _session;
    unawaited(_persistProgress(profileId, session));
  }

  Future<void> _persistProgress(
      String profileId, StellarCrystalSession session) async {
    try {
      await _progressStore.save(profileId: profileId, session: session);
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
    _lumo.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _advance(int revision, int index) {
    if (!_session.choose(revision, index)) return;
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
    setState(_session.restart);
    _lumo.enterCue(_session.node.motionCue);
    _saveProgress();
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// Bot A meldet „Aufgabe fertig eingeblendet“ (onRevealed). Veraltete
  /// Meldungen eines schon verlassenen Knotens werden verworfen.
  void _taskRevealed(int revision) {
    if (!mounted || revision != _session.revision) return;
    // Die Ermutigung einer Fehlerhilfe wird nicht durch „erklären“ ersetzt.
    if (_session.showingErrorHelp) return;
    _lumo.taskRevealed(_session.node.motionCue);
  }

  @override
  Widget build(BuildContext context) {
    final node = _session.node;
    final revision = _session.revision;
    final reduced = MediaQuery.of(context).disableAnimations;
    final progressText =
        'Kristalle: ' + _session.crystals.toString() + ' von 3';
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
                                border:
                                    Border.all(color: const Color(0xFF67D9E5)),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                      '${widget.mission.place} · ${_session.grade}. KLASSE',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          color: Colors.cyan.shade100,
                                          fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 8),
                                  Semantics(
                                    label: progressText,
                                    liveRegion: true,
                                    child: ExcludeSemantics(
                                      child: Column(children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            for (var slot = 1;
                                                slot <= 3;
                                                slot++)
                                              Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 6),
                                                child: Icon(
                                                  _session.hasCrystal(slot)
                                                      ? Icons.diamond_rounded
                                                      : Icons.diamond_outlined,
                                                  color: _session
                                                          .hasCrystal(slot)
                                                      ? const Color(0xFFFFD873)
                                                      : const Color(0xFF8DA8CA),
                                                  size: 32,
                                                ),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(progressText,
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w800)),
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
                                  Color(0xFF233F69),
                                  Color(0xFF39265F),
                                ]),
                                borderRadius: BorderRadius.circular(24),
                                border:
                                    Border.all(color: const Color(0xFF8EAAD9)),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Center(
                                    child: ValueListenableBuilder<
                                        BabyLumoReaction>(
                                      valueListenable: _lumo,
                                      builder: (context, reaction, _) =>
                                          BabyLumoReactionAvatar(
                                        foxKey: const ValueKey(
                                            'stellar-original-baby-lumo'),
                                        size: 132,
                                        active: active,
                                        reducedMotion: reduced,
                                        reaction: reaction,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  const Text('LUMO',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                          color: Color(0xFFFFD873),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w900)),
                                  const SizedBox(height: 8),
                                  Semantics(
                                    header: true,
                                    child: Text(node.title,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 23,
                                            fontWeight: FontWeight.w900)),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(node.text,
                                      style: const TextStyle(
                                          color: Color(0xFFF4F7FF),
                                          fontSize: 19,
                                          height: 1.5)),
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
                                  for (var index = 0;
                                      index < node.choices.length;
                                      index++)
                                    Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 10),
                                      child: FilledButton(
                                        key: ValueKey('stellar-choice-' +
                                            index.toString()),
                                        style: FilledButton.styleFrom(
                                          minimumSize: const Size(48, 56),
                                          backgroundColor:
                                              const Color(0xFF285A83),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 16, vertical: 14),
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16)),
                                          textStyle: const TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w800),
                                        ),
                                        onPressed: () =>
                                            _advance(revision, index),
                                        child: Text(node.choices[index].label,
                                            textAlign: TextAlign.center),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (_session.completed) ...[
                              const Text('Alle drei Kristalle leuchten!',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Color(0xFFFFD873),
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900)),
                              const SizedBox(height: 12),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                    minimumSize: const Size(48, 56)),
                                onPressed: () => Navigator.of(context).pop(),
                                child:
                                    const Text('Zurück zu den Lernabenteuern'),
                              ),
                            ],
                            const SizedBox(height: 4),
                            OutlinedButton(
                              key: const ValueKey('stellar-restart'),
                              style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(
                                      color: Color(0xFF8DA8CA))),
                              onPressed: _restart,
                              child: Text(_session.completed
                                  ? 'Noch ein Abenteuer spielen'
                                  : 'Abenteuer neu starten'),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Kristalle gelten nur für dieses Abenteuer.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Color(0xFFD4EAF5), fontSize: 13),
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
