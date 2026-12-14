import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../widgets/baby_tutor/baby_tutor_audio.dart';
import '../../widgets/baby_tutor/baby_tutor_mesh.dart';
import '../../widgets/baby_tutor/baby_tutor_stage.dart';
import '../../widgets/baby_tutor/baby_tutor_chalkboard.dart';
import 'lab/learning_lab_catalog.dart';
import 'lab/learning_manipulatives.dart';
import 'lab/learning_lab_screen.dart';

const _night = Color(0xff10263d),
    _ink = Color(0xfff0f5fc),
    _gold = Color(0xffffcc76),
    _aqua = Color(0xff8ce6d5);
final _bridgeTopic = LabCatalog.topics.singleWhere((t) => t.id == 'bridge');
final _exercise =
    _bridgeTopic.problems.singleWhere((p) => p.id == 'bridge-7-5' && p.isValid);

/// Opens the checked 7+5 problem from the ordinary maths learning path.
class BabyTutorEntry extends StatelessWidget {
  const BabyTutorEntry({super.key, required this.onOpen});
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) => OutlinedButton(
        key: const ValueKey('baby-tutor-entry'),
        onPressed: onOpen,
        style: OutlinedButton.styleFrom(
            backgroundColor: _night,
            foregroundColor: _ink,
            side: const BorderSide(color: Color(0xff54748e)),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(
              width: 52,
              child: BabyTutorModelView(
                  height: 60, interactive: false, quiet: true)),
          const SizedBox(width: 8),
          Flexible(
              child: Text(
                  '${_exercise.start} + ${_exercise.addend} mit Baby-Lumo üben')),
          const Icon(Icons.chevron_right_rounded),
        ]),
      );
}

/// Home starts the regular checked recall phase. The lab owns every answer,
/// learning checkpoint, material change and subsequent transfer problem.
class BabyTutorLesson extends StatelessWidget {
  const BabyTutorLesson(
      {super.key, required this.appState, this.createClip, this.loadCues});
  final LumoAppState appState;
  final TutorClip Function()? createClip;
  final Future<Map<TutorLine, TutorRecording>> Function()? loadCues;

  @override
  Widget build(BuildContext context) => LearningLabScreen(
        appState: appState,
        topic: _bridgeTopic,
        seed: (_bridgeTopic.problems.indexOf(_exercise) - 2) %
            _bridgeTopic.problems.length,
        startBridgeTutor: true,
        createTutorClip: createClip,
        loadTutorCues: loadCues,
      );
}

class BabyTutorClassroom extends StatefulWidget {
  const BabyTutorClassroom(
      {super.key,
      required this.appState,
      required this.problem,
      required this.moved,
      required this.answer,
      required this.solved,
      required this.editable,
      required this.wrongBefore,
      required this.directEntry,
      required this.busy,
      required this.onMove,
      required this.onHelp,
      required this.submit,
      required this.onClose,
      required this.onNext,
      this.createClip,
      this.loadCues});
  final LumoAppState appState;
  final LabProblem problem;
  final int moved;
  final String answer;
  final bool solved, editable, wrongBefore, directEntry, busy;
  final ValueChanged<int> onMove, onHelp;
  final Future<bool?> Function(int) submit;
  final VoidCallback onClose, onNext;
  final TutorClip Function()? createClip;
  final Future<Map<TutorLine, TutorRecording>> Function()? loadCues;
  @override
  State<BabyTutorClassroom> createState() => BabyTutorClassroomState();
}

class BabyTutorClassroomState extends State<BabyTutorClassroom>
    with WidgetsBindingObserver {
  late final int _generation = widget.appState.profileGeneration;
  BabyTutorSpeech? _speech;
  bool _expanded = false,
      _slow = false,
      _closing = false,
      _covered = false,
      _foreground = true,
      _clipLoadFailed = false;
  int _help = 0;
  bool get _solved => widget.solved;
  int get _moved => widget.moved;
  int? get _pick => int.tryParse(widget.answer);
  LabProblem get _exercise => widget.problem;
  bool get _valid => _generation == widget.appState.profileGeneration;
  bool get _canSpeak =>
      _valid &&
      _foreground &&
      !_covered &&
      !_closing &&
      !_clipLoadFailed &&
      widget.appState.state.settings.voiceEnabled;
  bool get _quiet =>
      widget.appState.state.settings.reduceAnimations ||
      widget.appState.state.settings.calmMode ||
      !_foreground;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.appState.addListener(_settingsChanged);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    unawaited(_load());
  }

  Future<void> _load() async {
    Map<TutorLine, TutorRecording> recordings;
    try {
      recordings = await (widget.loadCues ?? TutorRecording.load)();
    } catch (_) {
      recordings = TutorRecording.captions;
      _clipLoadFailed = true;
    }
    if (!mounted || _closing) return;
    final speech = BabyTutorSpeech(recordings, createClip: widget.createClip);
    setState(() => _speech = speech);
    await speech.speak(
        _solved
            ? TutorLine.right
            : widget.wrongBefore && _pick != null
                ? TutorLine.wrong
                : TutorLine.intro,
        enabled: _canSpeak);
  }

  void _settingsChanged() {
    if (!_canSpeak) unawaited(_speech?.stop());
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final covered = ModalRoute.isCurrentOf(context) == false;
    if (covered && !_covered) unawaited(_speech?.stop());
    _covered = covered;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) unawaited(_speech?.stop());
    if (mounted) setState(() {});
  }

  void _say(TutorLine line) {
    if (!_valid || _closing) return;
    unawaited(_speech?.speak(line, enabled: _canSpeak, rate: _slow ? .76 : 1));
  }

  void requestHelp() => _expanded ? _nextHint() : _openHelp();
  void repeat({bool slow = false}) {
    final speech = _speech;
    if (speech == null || !_valid || _closing) return;
    if (slow) setState(() => _slow = true);
    _say(speech.line);
  }

  Future<void> stop() async => _speech?.stop();

  void _openHelp() {
    if (!widget.editable) return;
    widget.onHelp(1);
    setState(() {
      _expanded = true;
      _help = 1;
      _slow = false;
    });
    _say(TutorLine.bridge);
  }

  void _nextHint() {
    if (_help == 0) {
      _openHelp();
      return;
    }
    widget.onHelp(2);
    widget.onMove(_exercise.modelTarget);
    setState(() {
      _help = 2;
      _slow = false;
    });
    _say(TutorLine.rest);
  }

  void _closeHelp() {
    setState(() {
      _expanded = false;
      _slow = false;
    });
    unawaited(_speech?.speak(
        _solved
            ? TutorLine.right
            : widget.wrongBefore && _pick != null
                ? TutorLine.wrong
                : TutorLine.intro,
        enabled: false));
  }

  Future<void> _answer(int value) async {
    if (!widget.editable || _solved) return;
    final correct = await widget.submit(value);
    if (!mounted || correct == null || _closing) return;
    setState(() => _help = correct ? 2 : 0);
    _say(correct ? TutorLine.right : TutorLine.wrong);
  }

  void _move(int next) {
    if (!widget.editable || _moved == next) return;
    widget.onMove(next);
    if (next == _exercise.modelTarget) {
      widget.onHelp(2);
      setState(() => _help = 2);
      _say(TutorLine.rest);
    }
  }

  Future<void> _leave({bool next = false}) async {
    if (_closing || widget.busy) return;
    _closing = true;
    await _speech?.stop();
    if (!mounted) return;
    if (next && _valid) {
      widget.onNext();
    } else {
      widget.onClose();
    }
  }

  @override
  void dispose() {
    widget.appState.removeListener(_settingsChanged);
    WidgetsBinding.instance.removeObserver(this);
    _speech?.dispose();
    super.dispose();
  }

  Widget _classroom(BabyTutorSpeech speech) {
    final quiet = _quiet || MediaQuery.disableAnimationsOf(context);
    final board = BabyTutorChalkboard(
        line: speech.line,
        progress: quiet ? (speech.marked ? 1 : 0) : speech.writing,
        start: _exercise.start,
        addend: _exercise.addend,
        total: int.parse(_exercise.expected),
        large: _expanded);
    final material = QuantityBridgeBoard(
        compact: true,
        start: _exercise.start,
        addend: _exercise.addend,
        moved: _moved,
        maxMoved: _exercise.modelTarget,
        highlightGap: speech.marked &&
            (speech.line == TutorLine.bridge || speech.line == TutorLine.wrong),
        highlightRest: speech.marked &&
            (speech.line == TutorLine.rest || speech.line == TutorLine.right),
        enabled: !_solved && widget.editable,
        reduceMotion: quiet,
        onChanged: _move);
    return LayoutBuilder(builder: (context, constraints) {
      final narrow = constraints.maxWidth < 370;
      final model = BabyTutorModelView(
          height: _expanded ? (narrow ? 240 : 290) : 160,
          closeUp: _expanded,
          line: speech.line,
          marked: speech.marked,
          mouth: speech.mouth,
          // He walks to the board, waves, writes while the chalk runs,
          // shows the marked stones and reacts to the answer.
          act: TutorAct(
              speaking: speech.playing,
              writing: speech.playing &&
                  speech.writing > 0 &&
                  speech.writing < 1,
              pointing: speech.marked,
              mood: switch (speech.line) {
                TutorLine.right => TutorMood.right,
                TutorLine.wrong => TutorMood.wrong,
                _ => TutorMood.neutral,
              },
              beat: speech.line.index),
          quiet: quiet);
      return Column(children: [
        Row(children: [
          Expanded(flex: _expanded ? 6 : 4, child: model),
          Expanded(
              flex: 6,
              child: Column(children: [
                board,
                if (!narrow) ...[const SizedBox(height: 8), material]
              ])),
        ]),
        if (narrow) ...[const SizedBox(height: 8), material],
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final speech = _speech;
    return PopScope(
      canPop: !_expanded && widget.directEntry && !widget.busy,
      onPopInvokedWithResult: (popped, result) {
        if (!popped && _expanded) {
          _closeHelp();
        } else if (!popped && !widget.busy && !widget.directEntry) {
          unawaited(_leave());
        } else if (popped) {
          _closing = true;
          unawaited(_speech?.stop());
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xff091a2b),
        appBar: AppBar(
            backgroundColor: _night,
            foregroundColor: _ink,
            leading: IconButton(
                key: const ValueKey('baby-tutor-close'),
                tooltip: _expanded ? 'Hilfe schließen' : 'Aufgabe schließen',
                icon: const Icon(Icons.close),
                onPressed: _expanded ? _closeHelp : _leave),
            title: const Text('Nachhilfe mit Baby-Lumo')),
        body: SafeArea(
          child: !_valid
              ? const Center(
                  child: Text('Das Kinderprofil wurde gewechselt.',
                      style: TextStyle(color: _ink)))
              : speech == null
                  ? const Center(child: CircularProgressIndicator())
                  : ListenableBuilder(
                      listenable: speech,
                      builder: (context, _) => SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
                            child: Center(
                                child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 720),
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Container(
                                            decoration: BoxDecoration(
                                                gradient: const RadialGradient(
                                                    center:
                                                        Alignment(-.2, -.25),
                                                    radius: 1.15,
                                                    colors: [
                                                      Color(0xff416578),
                                                      Color(0xff203d55),
                                                      _night
                                                    ]),
                                                borderRadius:
                                                    BorderRadius.circular(22),
                                                border: Border.all(
                                                    color: const Color(
                                                        0xff4a6a7c))),
                                            padding: const EdgeInsets.all(14),
                                            child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  Row(children: [
                                                    Expanded(
                                                        child: Text(
                                                            '${_exercise.start} + ${_exercise.addend} = ${_solved ? _exercise.expected : '?'}',
                                                            style: const TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w900,
                                                                fontSize: 32,
                                                                color: _ink))),
                                                  ]),
                                                  const SizedBox(height: 8),
                                                  if (_expanded &&
                                                      !_solved &&
                                                      _help > 0)
                                                    Text(
                                                        _help == 1
                                                            ? '1 von 2 · Bis zur Zehn'
                                                            : '2 von 2 · Der Rest',
                                                        textAlign:
                                                            TextAlign.center,
                                                        style: const TextStyle(
                                                            color: _aqua,
                                                            fontWeight:
                                                                FontWeight
                                                                    .w700)),
                                                  _classroom(speech),
                                                  const SizedBox(height: 10),
                                                  Semantics(
                                                      liveRegion: true,
                                                      child: Text(
                                                          speech.caption,
                                                          key: const ValueKey(
                                                              'baby-tutor-caption'),
                                                          textAlign:
                                                              TextAlign.center,
                                                          style: const TextStyle(
                                                              color: _ink,
                                                              fontSize: 17,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700))),
                                                  if (speech.unavailable ||
                                                      _clipLoadFailed)
                                                    const Text(
                                                        'Ton nicht verfügbar. Du kannst hier mitlesen.',
                                                        style: TextStyle(
                                                            color: _gold),
                                                        textAlign:
                                                            TextAlign.center),
                                                  Wrap(
                                                    alignment:
                                                        WrapAlignment.center,
                                                    spacing: 6,
                                                    children: [
                                                      if (!_expanded &&
                                                          !_solved)
                                                        FilledButton.icon(
                                                          key: const ValueKey(
                                                              'baby-tutor-help'),
                                                          onPressed: _openHelp,
                                                          icon: const Icon(Icons
                                                              .lightbulb_outline),
                                                          label: const Text(
                                                              'Hilf mir'),
                                                        ),
                                                      TextButton.icon(
                                                        key: const ValueKey(
                                                            'baby-tutor-repeat'),
                                                        style: TextButton
                                                            .styleFrom(
                                                                foregroundColor:
                                                                    _aqua),
                                                        onPressed: () {
                                                          setState(() =>
                                                              _slow = true);
                                                          _say(speech.line);
                                                        },
                                                        icon: const Icon(
                                                            Icons.replay),
                                                        label: const Text(
                                                            'Noch einmal'),
                                                      ),
                                                      if (_expanded) ...[
                                                        if (!_solved &&
                                                            _help < 2)
                                                          FilledButton.icon(
                                                            key: const ValueKey(
                                                                'baby-tutor-step-next'),
                                                            onPressed:
                                                                _nextHint,
                                                            icon: const Icon(Icons
                                                                .arrow_forward),
                                                            label: const Text(
                                                                'Weiter'),
                                                          ),
                                                        TextButton(
                                                          key: const ValueKey(
                                                              'baby-tutor-dismiss-help'),
                                                          onPressed: _closeHelp,
                                                          style: TextButton
                                                              .styleFrom(
                                                                  foregroundColor:
                                                                      _ink),
                                                          child: const Text(
                                                              'Schließen'),
                                                        ),
                                                      ],
                                                      if (speech.playing)
                                                        TextButton.icon(
                                                          key: const ValueKey(
                                                              'baby-tutor-stop'),
                                                          style: TextButton
                                                              .styleFrom(
                                                                  foregroundColor:
                                                                      _ink),
                                                          onPressed:
                                                              speech.stop,
                                                          icon: const Icon(Icons
                                                              .stop_circle_outlined),
                                                          label: const Text(
                                                              'Stopp'),
                                                        ),
                                                    ],
                                                  ),
                                                ]),
                                          ),
                                          const SizedBox(height: 14),
                                          Wrap(
                                              alignment: WrapAlignment.center,
                                              spacing: 10,
                                              runSpacing: 8,
                                              children: [
                                                for (final answer in [
                                                  _exercise.start +
                                                      _exercise.addend -
                                                      1,
                                                  10,
                                                  int.parse(_exercise.expected),
                                                  _exercise.start +
                                                      _exercise.addend +
                                                      1
                                                ])
                                                  OutlinedButton(
                                                      key: ValueKey(
                                                          'baby-tutor-answer-$answer'),
                                                      onPressed: _solved
                                                          ? null
                                                          : () =>
                                                              _answer(answer),
                                                      style: OutlinedButton.styleFrom(
                                                          foregroundColor: _ink,
                                                          disabledForegroundColor:
                                                              _ink,
                                                          backgroundColor: _pick ==
                                                                  answer
                                                              ? (_solved
                                                                  ? const Color(
                                                                      0xff176757)
                                                                  : const Color(
                                                                      0xff69492f))
                                                              : _night,
                                                          minimumSize:
                                                              const Size(
                                                                  55, 48)),
                                                      child: Text('$answer',
                                                          style:
                                                              const TextStyle(
                                                                  fontSize:
                                                                      19))),
                                              ]),
                                          const SizedBox(height: 12),
                                          if (_solved)
                                            FilledButton.icon(
                                                key: const ValueKey(
                                                    'baby-tutor-next'),
                                                onPressed: () =>
                                                    _leave(next: true),
                                                icon: const Icon(
                                                    Icons.arrow_forward),
                                                label: const Text(
                                                    'Weiter zur Zehnerbrücke')),
                                        ]))),
                          )),
        ),
      ),
    );
  }
}
