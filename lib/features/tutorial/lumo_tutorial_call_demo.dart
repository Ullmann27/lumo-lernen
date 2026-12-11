import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../core/lumo_voice.dart';
import '../../domain/tutoring/lumo_call/lumo_call_lesson.dart';
import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/baby_tutor/lesson_presenter.dart';
import '../../widgets/baby_tutor/lumo_board_pointing.dart';
import '../../widgets/holo/lumo_holo.dart';
import '../tutoring/lumo_call_board_view.dart';
import 'lumo_tutorial.dart';

/// Demo-Anruf der Tour: genau zwei feste Beispiele mit LUMOs Tafel.
///
/// Getrennter Probemodus. Hier gibt es keinen echten Anruf, kein Mikrofon,
/// keine Übertragung, keinen Kauf und keinen Zugriff auf das Minutenkonto;
/// LUMO spricht nur mit vorhandenen Aufnahmen der Originalstimme.
class LumoTutorialCallDemo extends StatefulWidget {
  const LumoTutorialCallDemo(
      {super.key, required this.appState, this.tutorial});

  final LumoAppState appState;
  final LumoTutorial? tutorial;

  static Future<void> open(BuildContext context, LumoAppState appState) =>
      Navigator.of(context).push<void>(MaterialPageRoute<void>(
        settings: const RouteSettings(name: LumoTutorial.callRoute),
        builder: (_) => LumoTutorialCallDemo(appState: appState),
      ));

  /// Liest genau eine ganze Zahl aus getippter Eingabe; null heißt „unklar“.
  ///
  /// Mehrere Zahlen („12 oder 13“), Kommazahlen („1,2“) und Brüche („1/2“)
  /// werden nicht still auf die erste Ziffernfolge gekürzt, sondern gelten
  /// als unklar: LUMO fragt am selben Beispiel noch einmal. Ein Minus bleibt
  /// erhalten, „−12“ ist also −12 und damit eine falsche Antwort, nicht 12.
  static int? readNumber(String input) {
    final text = input.trim().toLowerCase();
    if (text.isEmpty) return null;
    const words = {
      'null': 0,
      'eins': 1,
      'ein': 1,
      'zwei': 2,
      'drei': 3,
      'vier': 4,
      'fünf': 5,
      'fuenf': 5,
      'sechs': 6,
      'sieben': 7,
      'acht': 8,
      'neun': 9,
      'zehn': 10,
      'elf': 11,
      'zwölf': 12,
      'zwoelf': 12,
      'dreizehn': 13,
      'vierzehn': 14,
      'fünfzehn': 15,
      'sechzehn': 16,
    };
    // Zahlen samt Vorzeichen und angehängten Komma-, Punkt- oder Bruchteilen.
    final numbers = RegExp(r'[-−–+]?\s*\d+(?:\s*[.,/:]\s*\d+)*')
        .allMatches(text)
        .map((match) => match[0]!.replaceAll(RegExp(r'\s+'), ''))
        .toList();
    final spoken = text.split(RegExp(r'[^a-zäöüß]+'));
    final named = [
      for (final word in spoken)
        if (words[word] != null) words[word]!,
    ];
    if (numbers.length + named.length != 1) return null;
    if (named.length == 1) {
      return spoken.contains('minus') ? -named.single : named.single;
    }
    final number = numbers.single;
    final whole = RegExp(r'^([-−–+]?)(\d+)$').firstMatch(number);
    // Ein abschließender Satzpunkt („12.“) ist keine Kommazahl.
    final value = int.tryParse(whole?[2] ?? '');
    if (whole == null || value == null) return null;
    final minus = const ['-', '−', '–'].contains(whole[1]) ||
        spoken.contains('minus');
    return minus ? -value : value;
  }

  @override
  State<LumoTutorialCallDemo> createState() => _LumoTutorialCallDemoState();
}

class _Example {
  _Example(this.title, this.lesson, this.endsAt, this.summary);

  final String title;
  final LumoCallLesson lesson;

  /// Schritt der Lektion, mit dem das Beispiel der Demo endet.
  final int endsAt;
  final String summary;
}

class _LumoTutorialCallDemoState extends State<LumoTutorialCallDemo>
    with WidgetsBindingObserver {
  late final LumoTutorial _tutorial = widget.tutorial ?? LumoTutorial.instance;
  final _voice = LumoVoice.instance;
  final _input = TextEditingController();
  // Beide Beispiele haben vollständige Aufnahmen der Originalstimme.
  late final _examples = <_Example>[
    _Example('Beispiel 1 von 2 · 7 + 5 über den Zehner',
        LumoCallLesson.bridgeTen(7, 5), 2, '7 + 5 = 12'),
    _Example('Beispiel 2 von 2 · 3 mal 4 als Punktefeld',
        LumoCallLesson.timesTable(4), 3, '3 · 4 = 12'),
  ];
  final _scroll = ScrollController();
  final _actionEnd = GlobalKey(debugLabel: 'LumoTutorialCallDemo.actionEnd');
  int _example = 0;
  late LumoCallTurn _turn = _examples.first.lesson.current();
  bool _exampleDone = false;
  bool _hungUp = false;
  bool _unclear = false;
  int _beat = 0;
  int _cheers = 0;
  int _audio = 0;
  int? _ownedRequest;
  String? _speaking;

  _Example get _current => _examples[_example];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_speak(_turn.lines));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stop();
    _input.dispose();
    _scroll.dispose();
    // Auch „Zurück“ beendet die Demo: LUMO legt auf.
    _tutorial.signal('call-ended');
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && mounted) setState(_stop);
  }

  void _stop() {
    _audio++;
    if (_ownedRequest == _voice.requestRevision) unawaited(_voice.stop());
    _ownedRequest = null;
    _speaking = null;
  }

  /// Spricht die Sätze nacheinander – nur dort, wo es eine Aufnahme gibt.
  Future<void> _speak(List<String> lines) async {
    final settings = widget.appState.state.settings;
    if (!settings.voiceEnabled || !settings.soundEnabled) return;
    final attempt = ++_audio;
    for (final line in lines) {
      if (!mounted || attempt != _audio) return;
      final playback = _voice.speakBundledWebsiteRecording(line);
      final request = _voice.requestRevision;
      setState(() {
        _ownedRequest = request;
        _speaking = line;
      });
      try {
        await playback;
      } catch (_) {
        // Ohne Aufnahme bleibt der Satz als Text stehen.
      }
    }
    if (!mounted || attempt != _audio) return;
    setState(() {
      _ownedRequest = null;
      _speaking = null;
    });
  }

  void _show(LumoCallTurn turn, {bool unclear = false}) {
    setState(() {
      _stop();
      _turn = turn;
      _unclear = unclear;
      _beat++;
      if (turn.correct == true) _cheers++;
    });
    _reveal();
    unawaited(_speak(turn.lines));
  }

  /// Auf kleinen Displays rollt die Demo selbst zu den Antwortknöpfen,
  /// damit die Frage nie ohne sichtbare Antwortmöglichkeit dasteht.
  void _reveal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final end = _actionEnd.currentContext;
      if (end == null) {
        if (_scroll.hasClients) _scroll.jumpTo(0);
        return;
      }
      final quiet = widget.appState.state.settings.reduceAnimations ||
          widget.appState.state.settings.calmMode ||
          MediaQuery.disableAnimationsOf(context);
      unawaited(Scrollable.ensureVisible(
        end,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: quiet ? Duration.zero : const Duration(milliseconds: 240),
        curve: Curves.easeOut,
      ));
    });
  }

  void _answer(int value) {
    if (_exampleDone || _hungUp || !_turn.waiting) return;
    final lesson = _current.lesson;
    final turn = lesson.answer(value);
    if (lesson.stepIndex < _current.endsAt) {
      _show(turn);
      return;
    }
    // Das Beispiel ist gelöst: LUMO fasst zusammen und fragt nicht weiter.
    _exampleDone = true;
    final right = turn.correct == true;
    final last = _example == _examples.length - 1;
    _show(LumoCallTurn(
      lines: [
        if (right) 'Genau richtig!' else 'Komm, wir machen das zusammen!',
        if (last) ...[
          'Drei Reihen mit 4 Kugeln sind 12.',
          'Super! Das hast du toll gemacht!',
        ] else
          'Von 5 habe ich schon 3 benutzt. Es bleiben 2. 10 plus 2 ist 12.',
      ],
      board: last
          ? LumoCallBoard.array(
              rows: 3,
              cols: 4,
              focus: LumoCallFocus.total,
              mode: LumoCallArrayMode.separateRows)
          : const LumoCallBoard.bridgeTen(
              a: 7, b: 5, moved: 3, focus: LumoCallFocus.total),
      gesture: LumoCallGesture.cheer,
      correct: right,
    ));
  }

  void _submit() {
    final value = LumoTutorialCallDemo.readNumber(_input.text);
    _input.clear();
    if (value == null) {
      // Unklare Eingabe: LUMO fragt am selben Beispiel noch einmal.
      final again = _current.lesson.repeat();
      _show(
        LumoCallTurn(
          lines: ['Hmm, nochmal probieren?', again.lines.last],
          board: again.board,
          gesture: LumoCallGesture.listen,
          choices: again.choices,
          waiting: again.waiting,
        ),
        unclear: true,
      );
      return;
    }
    _answer(value);
  }

  void _continue() {
    if (_exampleDone) {
      if (_example == _examples.length - 1) {
        setState(() {
          _stop();
          _hungUp = true;
        });
        _reveal();
        return;
      }
      setState(() {
        _example++;
        _exampleDone = false;
      });
      _show(_current.lesson.current());
      return;
    }
    _show(_current.lesson.advance());
  }

  void _leave() => Navigator.of(context).maybePop();

  @override
  Widget build(BuildContext context) {
    final settings = widget.appState.state.settings;
    final quiet = settings.reduceAnimations ||
        settings.calmMode ||
        MediaQuery.disableAnimationsOf(context);
    const words = TextStyle(
      fontFamily: 'Nunito',
      color: LumoVisualTokens.white,
      fontSize: 18,
      height: 1.35,
      fontWeight: FontWeight.w800,
    );
    final big = FilledButton.styleFrom(
      minimumSize: const Size(48, 58),
      backgroundColor: LumoVisualTokens.gold,
      foregroundColor: LumoVisualTokens.night,
      textStyle: const TextStyle(
        fontFamily: 'Nunito',
        fontSize: 19,
        fontWeight: FontWeight.w900,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
    return Scaffold(
      key: const ValueKey('tutorial-call-demo'),
      backgroundColor: LumoVisualTokens.night,
      appBar: AppBar(
        backgroundColor: LumoVisualTokens.navigation,
        foregroundColor: LumoVisualTokens.white,
        title: const Text('Demo-Anruf'),
      ),
      body: LumoHoloBackdrop(
        reduceMotion: quiet,
        horizon: .38,
        child: SafeArea(
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    key: const ValueKey('tutorial-call-note'),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: LumoVisualTokens.glassDeep,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: LumoVisualTokens.gold),
                    ),
                    child: const Row(children: [
                      Icon(Icons.mic_off_rounded, color: LumoVisualTokens.gold),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Demo für Eltern: kein echter Anruf, keine Minuten, '
                          'kein Kauf. Das Mikrofon bleibt aus.',
                          style: TextStyle(
                            fontFamily: 'Nunito',
                            color: LumoVisualTokens.goldLight,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  if (_hungUp) ...[
                    const SizedBox(height: 30),
                    const Icon(Icons.call_end_rounded,
                        color: LumoVisualTokens.gold, size: 64),
                    const SizedBox(height: 14),
                    const Text(
                      'LUMO hat aufgelegt.',
                      key: ValueKey('tutorial-call-ended'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        color: LumoVisualTokens.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'So hilft LUMO am Telefon: fragen, zeigen, warten. '
                      'Echte Anrufe geben Eltern im Elternbereich frei.',
                      textAlign: TextAlign.center,
                      style: words,
                    ),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      key: const ValueKey('tutorial-call-done'),
                      style: big,
                      onPressed: _leave,
                      icon: const Icon(Icons.home_rounded),
                      label: const Text('Zurück zum Menü'),
                    ),
                  ] else ...[
                    Text(
                      _current.title,
                      key: const ValueKey('tutorial-call-example'),
                      style: const TextStyle(
                        fontFamily: 'Nunito',
                        color: LumoVisualTokens.cyanBright,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    LumoBoardPointerOrigin(
                      builder: (aim) => Column(
                        children: [
                          LumoHoloPedestal(
                            active: _speaking != null,
                            reduceMotion: quiet,
                            child: LessonPresenter(
                              size: 170,
                              height: 158,
                              voice: _voice,
                              ownedText: () =>
                                  _ownedRequest == _voice.requestRevision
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
                          ),
                          const SizedBox(height: 6),
                          LumoHoloStage(
                            key: const ValueKey('tutorial-call-board'),
                            flyInId: _current.title,
                            burstSerial: _cheers,
                            reduceMotion: quiet,
                            radius: 20,
                            tilt: false,
                            child: LumoCallBoardView(
                                board: _turn.board, quiet: quiet),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: LumoHoloCaption(
                        child: Text(_turn.lines.join(' '),
                            key: const ValueKey('tutorial-call-words'),
                            style: words),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_turn.waiting && !_exampleDone) ...[
                      Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.hourglass_top_rounded,
                                color: LumoVisualTokens.gold, size: 22),
                            const SizedBox(width: 6),
                            // Der Hinweis darf auf schmalen Handys umbrechen.
                            Flexible(
                              child: Text(
                                _unclear
                                    ? 'Das habe ich nicht verstanden. Tippe genau eine Zahl.'
                                    : 'LUMO wartet auf deine Antwort.',
                                key: const ValueKey('tutorial-call-waiting'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'Nunito',
                                  color: LumoVisualTokens.goldLight,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ]),
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final answer in _turn.choices)
                            ConstrainedBox(
                              constraints: const BoxConstraints(
                                  minWidth: 84, minHeight: 64),
                              child: FilledButton(
                                key: ValueKey('tutorial-call-choice-$answer'),
                                style: big.copyWith(
                                  backgroundColor: const WidgetStatePropertyAll(
                                      LumoVisualTokens.learning),
                                  foregroundColor: const WidgetStatePropertyAll(
                                      Colors.white),
                                ),
                                onPressed: () => _answer(answer),
                                child: Text('$answer',
                                    style: const TextStyle(fontSize: 28)),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(
                          child: TextField(
                            key: const ValueKey('tutorial-call-input'),
                            controller: _input,
                            keyboardType: TextInputType.text,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _submit(),
                            style: const TextStyle(
                              fontFamily: 'Nunito',
                              color: LumoVisualTokens.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Antwort tippen',
                              hintStyle: const TextStyle(
                                  color: LumoVisualTokens.muted),
                              filled: true,
                              fillColor: LumoVisualTokens.glassDeep,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(
                                    color: LumoVisualTokens.cyan),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: const BorderSide(
                                    color: LumoVisualTokens.cyan),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(
                          key: const ValueKey('tutorial-call-send'),
                          style: big,
                          onPressed: _submit,
                          child: const Text('Senden'),
                        ),
                      ]),
                    ] else
                      FilledButton.icon(
                        key: const ValueKey('tutorial-call-continue'),
                        style: big,
                        onPressed: _continue,
                        icon: Icon(
                            _exampleDone && _example == _examples.length - 1
                                ? Icons.call_end_rounded
                                : Icons.arrow_forward_rounded),
                        label: Text(!_exampleDone
                            ? 'Weiter'
                            : _example == _examples.length - 1
                                ? 'Auflegen'
                                : 'Zweites Beispiel'),
                      ),
                    SizedBox(key: _actionEnd, height: 16),
                    if (!(_exampleDone && _example == _examples.length - 1))
                      Align(
                        child: OutlinedButton.icon(
                          key: const ValueKey('tutorial-call-hangup'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 52),
                            foregroundColor: const Color(0xFFFFB4B4),
                            side: const BorderSide(color: Color(0xFFFF7A7A)),
                            textStyle: const TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18)),
                          ),
                          onPressed: _leave,
                          icon: const Icon(Icons.call_end_rounded),
                          label: const Text('Auflegen'),
                        ),
                      ),
                  ],
                ]),
          ),
        ),
      ),
    );
  }
}
