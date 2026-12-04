import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../core/lumo_voice.dart';
import '../../core/lumo_voice_clips.dart';
import '../../domain/tutoring/lumo_call/lumo_call_dialogue.dart';
import '../../domain/tutoring/lumo_call/lumo_call_lesson.dart';
import '../../domain/tutoring/lumo_call/lumo_call_parent_policy.dart';
import '../../domain/tutoring/lumo_call/lumo_call_session.dart';
import '../../widgets/baby_tutor/lesson_presenter.dart';
import '../../widgets/parent_lock_dialog.dart';
import 'lumo_call_board_view.dart';
import 'lumo_call_parent_sheet.dart';

/// Einstieg „LUMO anrufen“. Mindestens 48 × 48 dp, verdeckt keine Aufgabe.
class LumoCallButton extends StatelessWidget {
  const LumoCallButton({
    super.key,
    required this.appState,
    this.task,
    this.compact = true,
  });

  final LumoAppState appState;

  /// Aufgabe, die LUMO übernehmen soll, z. B. „7 plus 5“.
  final String? task;
  final bool compact;

  void _open(BuildContext context) => Navigator.of(context).push<void>(
      MaterialPageRoute(
          builder: (_) => LumoCallScreen(appState: appState, task: task)));

  @override
  Widget build(BuildContext context) {
    const label = 'LUMO anrufen';
    if (compact) {
      return Tooltip(
        message: label,
        child: IconButton(
          key: const ValueKey('lumo-call-open'),
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: () => _open(context),
          icon: const Icon(Icons.support_agent_rounded),
          tooltip: label,
        ),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: FilledButton.icon(
        key: const ValueKey('lumo-call-open'),
        onPressed: () => _open(context),
        icon: const Icon(Icons.support_agent_rounded),
        label: const Text(label),
      ),
    );
  }
}

enum _Stage { gate, menu, call, ended }

/// Gesprächsansicht mit animiertem LUMO, Tafel, Untertiteln und Auflegen.
/// Es ist kein echter Telefonanruf; es braucht keine Kamera.
class LumoCallScreen extends StatefulWidget {
  const LumoCallScreen({
    super.key,
    required this.appState,
    this.task,
    this.voice,
    this.repository,
    this.dialogue = const GuidedOfflineDialogue(),
  });

  final LumoAppState appState;
  final String? task;
  final LumoVoice? voice;
  final LumoCallPolicyRepository? repository;
  final LumoCallDialogue dialogue;

  @override
  State<LumoCallScreen> createState() => _LumoCallScreenState();
}

class _LumoCallScreenState extends State<LumoCallScreen>
    with WidgetsBindingObserver {
  final _session = LumoCallSession();
  final _text = TextEditingController();
  final _report = LumoCallProductionReport();
  late final LumoCallPolicyRepository _repo =
      widget.repository ?? LumoCallPolicyRepository();
  late final LumoVoice _voice = widget.voice ?? LumoVoice.instance;
  late final int _generation = widget.appState.profileGeneration;
  String _student = '';

  _Stage _stage = _Stage.gate;
  LumoCallParentPolicy _policy = const LumoCallParentPolicy();
  Duration _usedBefore = Duration.zero;
  Duration _elapsed = Duration.zero;
  Duration _allowance = Duration.zero;
  Timer? _timer;
  LumoCallLesson? _lesson;
  LumoCallTurn? _turn;
  LumoCallBoard _board = const LumoCallBoard.none();
  LumoCallGesture _gesture = LumoCallGesture.listen;
  String _subtitle = '';
  String? _speaking;
  String? _endReason;
  int _beat = 0;
  bool _loaded = false;
  bool _spent = false;

  bool get _quiet =>
      widget.appState.state.settings.reduceAnimations ||
      widget.appState.state.settings.calmMode ||
      MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.appState.addListener(_appChanged);
    _session.addListener(_rebuild);
    unawaited(_loadPolicy());
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _appChanged() {
    if (widget.appState.profileGeneration != _generation) {
      _end('Das Kinderprofil wurde gewechselt.');
    }
  }

  Future<void> _loadPolicy() async {
    if (_student.isEmpty) {
      final owner = await widget.appState.captureLearningProfile();
      _student = owner.studentId;
    }
    final policy = await _repo.load(_student);
    final used = await _repo.usedToday(_student);
    if (!mounted || _session.ended) return;
    setState(() {
      _policy = policy;
      _usedBefore = used;
      _loaded = true;
      if (_stage == _Stage.gate && policy.canStart(used)) _stage = _Stage.menu;
    });
    final task = widget.task;
    if (task != null && _stage == _Stage.menu) {
      _enterCall();
      _handleText(task);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) return;
    if (_stage != _Stage.call || _session.ended) return;
    _stopVoice();
    _session.onBackground();
  }

  void _stopVoice() {
    _speaking = null;
    unawaited(_voice.stop());
  }

  void _startTimer() {
    _allowance = _policy.allowanceFor(_usedBefore);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (_session.ended || _session.phase == LumoCallPhase.paused) return;
      _elapsed += const Duration(seconds: 1);
      if (_elapsed.inSeconds % 5 == 0) {
        final fresh = await _repo.load(_student);
        if (!fresh.approved) {
          _end('Die Eltern haben LUMO anrufen beendet.');
          return;
        }
      }
      if (_elapsed >= _allowance) {
        _end('Die Zeit für heute ist um. Bis bald!');
        return;
      }
      _rebuild();
    });
  }

  void _enterCall() {
    setState(() => _stage = _Stage.call);
    _startTimer();
  }

  void _begin() {
    if (!_policy.canStart(_usedBefore)) return;
    _enterCall();
    _say([
      'Hallo! Schön, dass du da bist. Ich bin Lumo. Komm, wir entdecken zusammen etwas Neues!',
      'Ich bin eine digitale Lernfigur in der App, kein echter Anruf.',
    ], gesture: LumoCallGesture.explain);
  }

  void _end(String reason) {
    if (_session.ended) return;
    _timer?.cancel();
    _stopVoice();
    _session.hangUp();
    if (!_spent && _elapsed > Duration.zero) {
      _spent = true;
      unawaited(_repo.addUsage(_student, _elapsed));
    }
    if (mounted) {
      setState(() {
        _stage = _Stage.ended;
        _endReason = reason;
        _speaking = null;
      });
    }
  }

  void _hangUp() => _end('Aufgelegt. Bis bald!');

  void _startLesson(LumoCallLesson lesson) {
    _lesson = lesson;
    _present(lesson.current());
  }

  void _say(List<String> lines,
      {LumoCallGesture gesture = LumoCallGesture.explain,
      LumoCallBoard? board}) {
    _present(LumoCallTurn(
        lines: lines, gesture: gesture, board: board ?? _board));
  }

  void _present(LumoCallTurn turn) {
    if (_session.ended) return;
    _stopVoice();
    final ticket = _session.begin();
    _session.moveTo(LumoCallPhase.explaining);
    setState(() {
      _turn = turn;
      _board = turn.board;
      _gesture = turn.gesture;
      _beat++;
    });
    unawaited(_speakAll(turn, ticket));
  }

  Future<void> _speakAll(LumoCallTurn turn, int ticket) async {
    for (final line in turn.lines) {
      if (!mounted || !_session.accepts(ticket)) return;
      setState(() {
        _subtitle = line;
      });
      final hasClip = LumoVoiceClips.freeLookup(line) != null;
      final canSpeak = hasClip &&
          !_session.muted &&
          widget.appState.state.settings.voiceEnabled;
      if (canSpeak) {
        _report.recordSpoken();
        setState(() => _speaking = line);
        await _voice.speakAndWaitCompleted(line,
            style: VoiceStyle.explain,
            speedFactor: _session.slow ? .8 : 1);
        if (!mounted || !_session.accepts(ticket)) return;
        setState(() => _speaking = null);
      } else {
        // Ohne Aufnahme: Text zeigen, Mund geschlossen, Satz melden.
        if (!hasClip) _report.recordMissing(line);
        final ms = 900 + line.length * (_session.slow ? 70 : 45);
        await Future<void>.delayed(Duration(milliseconds: ms));
        if (!mounted || !_session.accepts(ticket)) return;
      }
    }
    if (!mounted || !_session.accepts(ticket)) return;
    if (turn.finished) {
      _session.moveTo(LumoCallPhase.ready);
    } else {
      _session.moveTo(turn.waiting
          ? LumoCallPhase.awaitingAnswer
          : LumoCallPhase.ready);
    }
    if (mounted) setState(() {});
  }

  void _answer(int value) {
    final lesson = _lesson;
    if (lesson == null || _session.ended) return;
    _session.moveTo(LumoCallPhase.processing);
    _present(lesson.answer(value));
  }

  void _next() {
    final lesson = _lesson;
    if (lesson == null || _session.ended) return;
    _present(lesson.advance());
  }

  void _repeat() {
    final lesson = _lesson;
    if (lesson == null) {
      final t = _turn;
      if (t != null) _present(t);
      return;
    }
    _present(lesson.repeat());
  }

  void _different() {
    final lesson = _lesson;
    if (lesson == null) return _repeat();
    _present(lesson.explainDifferently());
  }

  void _slower() {
    _session.setSlow(!_session.slow);
    _repeat();
  }

  void _mute() {
    _session.setMuted(!_session.muted);
    if (_session.muted) _stopVoice();
  }

  void _interrupt() {
    _stopVoice();
    _session.interrupt();
    final t = _turn;
    if (t != null && t.waiting && !_session.ended) {
      _session.moveTo(LumoCallPhase.awaitingAnswer);
    }
  }

  Future<void> _submitText() async {
    final raw = _text.text.trim();
    if (raw.isEmpty) return;
    if (widget.dialogue.isFreeAi) {
      final ok = await showLumoCallTextReview(context, raw);
      if (!ok || !mounted) return;
    }
    _text.clear();
    _handleText(raw);
  }

  void _handleText(String raw) {
    if (_session.ended) return;
    final waiting = _turn?.waiting == true && _turn!.choices.isNotEmpty;
    final intent = widget.dialogue.interpret(raw, awaitingNumber: waiting);
    switch (intent.kind) {
      case LumoCallIntentKind.hangUp:
        _hangUp();
      case LumoCallIntentKind.interrupt:
        _interrupt();
      case LumoCallIntentKind.repeat:
        _repeat();
      case LumoCallIntentKind.slower:
        _slower();
      case LumoCallIntentKind.different:
        _different();
      case LumoCallIntentKind.mute:
        if (!_session.muted) _mute();
      case LumoCallIntentKind.unmute:
        if (_session.muted) _mute();
      case LumoCallIntentKind.startLesson:
        _startLesson(intent.lesson!);
      case LumoCallIntentKind.answer:
        _answer(intent.number!);
      case LumoCallIntentKind.checkClaim:
        if (intent.claimCorrect == true) {
          _say(['Genau richtig!'], gesture: LumoCallGesture.cheer);
        } else if (intent.lesson != null) {
          _startLesson(intent.lesson!);
        } else {
          _say(['Das war fast richtig. Probier nochmal!'],
              gesture: LumoCallGesture.think);
        }
      case LumoCallIntentKind.unclear:
      case LumoCallIntentKind.unknown:
        _say([
          intent.reply ?? 'Das habe ich nicht verstanden. Sag es noch einmal.'
        ], gesture: LumoCallGesture.ask);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.appState.removeListener(_appChanged);
    _timer?.cancel();
    if (!_session.ended) {
      _session.hangUp();
      if (!_spent && _elapsed > Duration.zero) {
        _spent = true;
        unawaited(_repo.addUsage(_student, _elapsed));
      }
    }
    unawaited(_voice.stop());
    _session.removeListener(_rebuild);
    _session.dispose();
    _text.dispose();
    super.dispose();
  }

  String _mmss(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final body = switch (_stage) {
      _Stage.gate => _gate(),
      _Stage.menu => _menu(),
      _Stage.call => _call(),
      _Stage.ended => _endedView(),
    };
    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: const Color(0xFF14213D),
        appBar: AppBar(
          backgroundColor: const Color(0xFF14213D),
          foregroundColor: Colors.white,
          title: const Text('LUMO anrufen'),
        ),
        body: SafeArea(child: body),
      ),
    );
  }

  Widget _card(List<Widget> children) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children),
          ),
        ),
      );

  static const _white = TextStyle(
      color: Colors.white, fontSize: 18, height: 1.4, fontWeight: FontWeight.w700);

  Widget _intro() => const Text(
        'LUMO ist eine digitale Lernfigur in der App. Das ist kein echter '
        'Telefonanruf, und du brauchst keine Kamera. Du kannst tippen, '
        'Antwortkarten wählen oder – wenn deine Eltern es erlauben – '
        'sprechen.',
        style: _white,
      );

  Widget _gate() {
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    final left = _policy.remainingToday(_usedBefore);
    final blockedByTime = _policy.approved && left == Duration.zero;
    return _card([
      _intro(),
      const SizedBox(height: 16),
      Text(
          blockedByTime
              ? 'Die Zeit für heute ist aufgebraucht. Morgen geht es weiter.'
              : 'Deine Eltern müssen LUMO anrufen erst freigeben.',
          key: const ValueKey('lumo-call-gate'),
          style: _white),
      const SizedBox(height: 16),
      if (!_policy.approved)
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(48, 56)),
          onPressed: () async {
            if (!await ParentLockDialog.open(context) || !mounted) return;
            await showLumoCallParentSheet(context, _student, _repo);
            await _loadPolicy();
          },
          icon: const Icon(Icons.lock_open_rounded),
          label: const Text('Eltern: Einstellungen'),
        ),
      const SizedBox(height: 8),
      OutlinedButton(
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 56)),
        onPressed: () => Navigator.of(context).maybePop(),
        child: const Text('Zurück zur Aufgabe',
            style: TextStyle(color: Colors.white)),
      ),
    ]);
  }

  Widget _menu() {
    final left = _policy.allowanceFor(_usedBefore);
    return _card([
      _intro(),
      const SizedBox(height: 12),
      Text('Heute noch ${_mmss(_policy.remainingToday(_usedBefore))} · '
          'dieses Gespräch bis ${_mmss(left)}',
          key: const ValueKey('lumo-call-remaining'), style: _white),
      const SizedBox(height: 16),
      FilledButton.icon(
        key: const ValueKey('lumo-call-start'),
        style: FilledButton.styleFrom(
            minimumSize: const Size(48, 64),
            backgroundColor: const Color(0xFF2E7D32)),
        onPressed: _begin,
        icon: const Icon(Icons.call_rounded),
        label: const Text('Gespräch starten', style: TextStyle(fontSize: 20)),
      ),
      const SizedBox(height: 12),
      const Text('Danach kannst du eine Aufgabe wählen oder eine Rechenaufgabe tippen.',
          style: _white),
      const SizedBox(height: 12),
      OutlinedButton(
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 56)),
        onPressed: () => Navigator.of(context).maybePop(),
        child: const Text('Zurück', style: TextStyle(color: Colors.white)),
      ),
    ]);
  }

  Widget _endedView() => _card([
        Text(_endReason ?? 'Das Gespräch ist beendet.',
            key: const ValueKey('lumo-call-ended'), style: _white),
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(48, 56)),
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('Zurück zur Aufgabe'),
        ),
      ]);

  Widget _presenter(double size) => LessonPresenter(
        size: size,
        height: size,
        voice: !_session.muted &&
                widget.appState.state.settings.voiceEnabled &&
                identical(_voice, LumoVoice.instance)
            ? _voice
            : null,
        ownedText: () =>
            _session.phase == LumoCallPhase.explaining ? _speaking : null,
        beat: _beat,
        quiet: _quiet || _session.phase == LumoCallPhase.paused,
        pointing: _gesture == LumoCallGesture.point,
        outcome: _gesture == LumoCallGesture.cheer ? true : null,
      );

  Widget _call() {
    final phase = _session.phase;
    final turn = _turn;
    final remaining = _allowance - _elapsed;
    return LayoutBuilder(builder: (context, c) {
      final wide = c.maxWidth >= 720;
      final figure = (wide ? c.maxHeight * .6 : c.maxHeight * .32)
          .clamp(140.0, 360.0);
      final stage = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: _presenter(figure)),
          _status(phase, remaining),
        ],
      );
      final work = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LumoCallBoardView(board: _board, quiet: _quiet),
          const SizedBox(height: 10),
          _subtitleCard(),
          const SizedBox(height: 10),
          if (phase == LumoCallPhase.paused)
            FilledButton(
              key: const ValueKey('lumo-call-resume'),
              style: FilledButton.styleFrom(minimumSize: const Size(48, 56)),
              onPressed: () {
                if (_session.resume() && _turn != null && !_turn!.waiting) {
                  _repeat();
                }
              },
              child: const Text('Weiter'),
            )
          else ...[
            if (turn != null && turn.waiting && turn.choices.isNotEmpty)
              _answerCards(turn.choices)
            else if (turn != null &&
                !turn.waiting &&
                !turn.finished &&
                _lesson != null &&
                phase == LumoCallPhase.ready)
              FilledButton(
                key: const ValueKey('lumo-call-next'),
                style: FilledButton.styleFrom(minimumSize: const Size(48, 56)),
                onPressed: _next,
                child: const Text('Weiter'),
              ),
            if (_lesson == null) _starters(),
            if (turn?.finished == true) _starters(),
            const SizedBox(height: 10),
            _textRow(),
          ],
          const SizedBox(height: 10),
          _controls(),
        ],
      );
      if (wide) {
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(flex: 4, child: SingleChildScrollView(
              padding: const EdgeInsets.all(12), child: stage)),
          Expanded(flex: 5, child: SingleChildScrollView(
              padding: const EdgeInsets.all(12), child: work)),
        ]);
      }
      return SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(children: [stage, const SizedBox(height: 8), work]),
      );
    });
  }

  Widget _status(LumoCallPhase phase, Duration remaining) {
    final label = switch (phase) {
      LumoCallPhase.ready => 'LUMO ist bereit',
      LumoCallPhase.listening => 'LUMO hört zu',
      LumoCallPhase.processing => 'LUMO denkt nach',
      LumoCallPhase.explaining => 'LUMO erklärt',
      LumoCallPhase.awaitingAnswer => 'LUMO wartet auf deine Antwort',
      LumoCallPhase.paused => 'Pause',
      LumoCallPhase.ended => 'Beendet',
    };
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
          '$label · noch ${_mmss(remaining.isNegative ? Duration.zero : remaining)}'
          '${_session.muted ? ' · stumm' : ''}',
          key: const ValueKey('lumo-call-status'),
          textAlign: TextAlign.center,
          style: _white.copyWith(fontSize: 16)),
    );
  }

  Widget _subtitleCard() => Semantics(
        liveRegion: true,
        child: Container(
          key: const ValueKey('lumo-call-subtitle'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: Colors.white12, borderRadius: BorderRadius.circular(16)),
          child: Text(_subtitle.isEmpty ? '…' : _subtitle, style: _white),
        ),
      );

  Widget _answerCards(List<int> choices) => Wrap(
        alignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final n in choices)
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 88, minHeight: 64),
              child: FilledButton(
                key: ValueKey('lumo-call-answer-$n'),
                onPressed: _session.phase == LumoCallPhase.processing
                    ? null
                    : () => _answer(n),
                child: Text('$n', style: const TextStyle(fontSize: 28)),
              ),
            ),
        ],
      );

  Widget _starters() => Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          _starter('7 + 5', () => _startLesson(LumoCallLesson.bridgeTen(7, 5))),
          _starter('3 × 4',
              () => _startLesson(LumoCallLesson.multiplication(3, 4))),
          _starter('Silben: Banane',
              () => _startLesson(LumoCallLesson.syllables('Banane'))),
        ],
      );

  Widget _starter(String label, VoidCallback onTap) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: OutlinedButton(
          onPressed: onTap,
          child: Text(label, style: const TextStyle(color: Colors.white)),
        ),
      );

  Widget _textRow() => Row(children: [
        Expanded(
          child: TextField(
            key: const ValueKey('lumo-call-input'),
            controller: _text,
            style: const TextStyle(color: Colors.white),
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => unawaited(_submitText()),
            decoration: const InputDecoration(
              hintText: 'Tippe z. B. 7 plus 5 oder deine Antwort',
              hintStyle: TextStyle(color: Colors.white60),
              border: OutlineInputBorder(),
            ),
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filled(
          constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
          onPressed: () => unawaited(_submitText()),
          icon: const Icon(Icons.send_rounded),
          tooltip: 'Senden',
        ),
      ]);

  Widget _controls() {
    ButtonStyle s() => OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: Colors.white54));
    Widget b(String label, IconData icon, VoidCallback onTap, {Key? key}) =>
        OutlinedButton.icon(
          key: key,
          style: s(),
          onPressed: onTap,
          icon: Icon(icon, color: Colors.white),
          label: Text(label, style: const TextStyle(color: Colors.white)),
        );
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        b('Noch einmal', Icons.replay_rounded, _repeat),
        b(_session.slow ? 'Normal' : 'Langsamer', Icons.slow_motion_video_rounded,
            _slower),
        b('Anders erklären', Icons.lightbulb_outline_rounded, _different),
        b('Unterbrechen', Icons.pan_tool_rounded, _interrupt),
        b(_session.muted ? 'Ton an' : 'Stumm',
            _session.muted ? Icons.volume_up_rounded : Icons.volume_off_rounded,
            _mute),
        FilledButton.icon(
          key: const ValueKey('lumo-call-hangup'),
          style: FilledButton.styleFrom(
              minimumSize: const Size(48, 56),
              backgroundColor: const Color(0xFFC62828)),
          onPressed: _hangUp,
          icon: const Icon(Icons.call_end_rounded),
          label: const Text('Auflegen'),
        ),
      ],
    );
  }
}
