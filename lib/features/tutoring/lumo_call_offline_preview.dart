import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../core/lumo_voice.dart';
import '../../domain/tutoring/lumo_call/lumo_call_dialogue.dart';
import '../../domain/tutoring/lumo_call/lumo_call_lesson.dart';
import '../../widgets/baby_tutor/lesson_presenter.dart';
import '../../widgets/baby_tutor/lumo_board_pointing.dart';
import 'lumo_call_board_view.dart';

/// Standalone authored exercise. There is no call, microphone, free text,
/// profile writer, verified-minute reader or usage/metering in this route.
class LumoCallOfflinePreview extends StatefulWidget {
  const LumoCallOfflinePreview({super.key, required this.appState, this.task});

  final LumoAppState appState;
  final String? task;

  @override
  State<LumoCallOfflinePreview> createState() => _LumoCallOfflinePreviewState();
}

class _LumoCallOfflinePreviewState extends State<LumoCallOfflinePreview>
    with WidgetsBindingObserver {
  late final _taskLesson = widget.task == null
      ? null
      : const GuidedOfflineDialogue().interpret(widget.task!).lesson;
  late final _lesson = _taskLesson ?? LumoCallLesson.timesTable(5);
  late var _turn = _lesson.current();
  final _voice = LumoVoice.instance;
  int _beat = 0;
  int? _ownedRequest;
  int _audioAttempt = 0;
  bool _audioUnavailable = false;
  String? _speaking;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void _stop() {
    _audioAttempt++;
    _audioUnavailable = false;
    if (_ownedRequest == _voice.requestRevision) unawaited(_voice.stop());
    _ownedRequest = null;
    _speaking = null;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && mounted) setState(_stop);
  }

  void _show(LumoCallTurn turn) => setState(() {
        _stop();
        _turn = turn;
        _beat++;
      });

  Future<void> _listen() async {
    final settings = widget.appState.state.settings;
    if (!settings.voiceEnabled || !settings.soundEnabled) return;
    final attempt = ++_audioAttempt;
    final line = _turn.lines.last; // Only authored turns, never user input.
    final before = _voice.requestRevision;
    final playback = _voice.speakBundledWebsiteRecording(line);
    final request = _voice.requestRevision;
    setState(() {
      _audioUnavailable = false;
      if (request != before) {
        _ownedRequest = request;
        _speaking = line;
      }
    });
    final heard = await playback;
    if (!mounted || attempt != _audioAttempt) return;
    final latest = widget.appState.state.settings;
    setState(() {
      _ownedRequest = null;
      _speaking = null;
      _audioUnavailable = !heard &&
          _voice.requestRevision == request &&
          latest.voiceEnabled &&
          latest.soundEnabled;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.appState.state.settings;
    final quiet = settings.reduceAnimations ||
        settings.calmMode ||
        MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Kostenlose Offline-Tafel')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              _taskLesson == null
                  ? 'Ein Übungsbeispiel mit LUMO. Kein Mikrofon, keine Buchung.'
                  : 'LUMO zeigt deine Aufgabe an der Tafel. '
                      'Kein Mikrofon, keine Buchung.',
            ),
            LumoBoardPointerOrigin(
              builder: (aim) => Column(
                children: [
                  LessonPresenter(
                    size: 190,
                    height: 176,
                    voice: _voice,
                    ownedText: () => _ownedRequest == _voice.requestRevision
                        ? _speaking
                        : null,
                    beat: _beat,
                    quiet: quiet,
                    loadingPortraitAsset:
                        'assets/baby_tutor/website_v15_portrait.webp',
                    aim: aim,
                    pointing: _turn.gesture == LumoCallGesture.point,
                    listening: _turn.waiting && _speaking == null,
                    outcome: _turn.correct,
                  ),
                  LumoCallBoardView(board: _turn.board, quiet: quiet),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Semantics(liveRegion: true, child: Text(_turn.lines.join(' '))),
            if (settings.soundEnabled && settings.voiceEnabled)
              TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: _speaking == null ? _listen : () => setState(_stop),
                icon: Icon(_speaking == null ? Icons.volume_up : Icons.stop),
                label: Text(_speaking == null ? 'Anhören' : 'Stopp'),
              ),
            if (settings.soundEnabled &&
                settings.voiceEnabled &&
                _audioUnavailable)
              Semantics(
                liveRegion: true,
                child: const Text(
                  'Für diesen Schritt ist die Originalstimme gerade nicht verfügbar.',
                ),
              ),
            if (_turn.waiting)
              Wrap(
                spacing: 8,
                children: [
                  for (final answer in _turn.choices)
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: () => _show(_lesson.answer(answer)),
                      child: Text('$answer'),
                    ),
                ],
              )
            else if (!_turn.finished)
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => _show(_lesson.advance()),
                child: const Text('Weiter'),
              )
            else
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Vorschau beenden'),
              ),
          ],
        ),
      ),
    );
  }
}
