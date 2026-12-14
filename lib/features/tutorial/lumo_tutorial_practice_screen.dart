import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../core/lumo_voice.dart';
import '../../domain/tutoring/lumo_call/lumo_call_lesson.dart';
import '../../domain/tutoring/lumo_nachhilfe.dart';
import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/holo/lumo_holo.dart';
import '../learning/widgets/learning_help_choices.dart';
import '../tutoring/lumo_call_board_view.dart';
import '../tutoring/lumo_nachhilfe_screen.dart';
import 'lumo_tutorial.dart';

/// Die Probe-Aufgabe der Tour: 9 + 4 mit denselben Hilfen wie in einer
/// echten Übung. Eigener Übungsstand – hier entstehen keine Sterne, keine XP,
/// keine Note und kein Eintrag im Lernfortschritt.
class LumoTutorialPracticeScreen extends StatefulWidget {
  const LumoTutorialPracticeScreen(
      {super.key, required this.appState, this.tutorial});

  final LumoAppState appState;
  final LumoTutorial? tutorial;

  static const a = 9;
  static const b = 4;

  static Future<void> open(BuildContext context, LumoAppState appState) =>
      Navigator.of(context).push<void>(MaterialPageRoute<void>(
        settings: const RouteSettings(name: LumoTutorial.practiceRoute),
        builder: (_) => LumoTutorialPracticeScreen(appState: appState),
      ));

  @override
  State<LumoTutorialPracticeScreen> createState() =>
      _LumoTutorialPracticeScreenState();
}

class _LumoTutorialPracticeScreenState
    extends State<LumoTutorialPracticeScreen> {
  late final LumoTutorial _tutorial = widget.tutorial ?? LumoTutorial.instance;
  bool _hint = false;
  bool _board = false;
  bool _stepped = false;
  bool _solved = false;
  int? _wrong;

  static const _boardFrom = {
    'board',
    'board-seen',
    'tutor',
    'tutor-next',
    'tutor-try',
    'tutor-back',
    'compare',
    'answer',
    'leave',
  };

  @override
  void initState() {
    super.initState();
    _tutorial.addListener(_follow);
    _follow();
  }

  @override
  void dispose() {
    _tutorial.removeListener(_follow);
    super.dispose();
  }

  /// Die Tafel erscheint, sobald LUMO bei ihr angekommen ist.
  void _follow() {
    final show = _boardFrom.contains(_tutorial.step?.id);
    if (show && !_board && mounted) setState(() => _board = true);
  }

  bool get _quiet {
    final settings = widget.appState.state.settings;
    return settings.reduceAnimations ||
        settings.calmMode ||
        MediaQuery.disableAnimationsOf(context);
  }

  void _say(String line) {
    final settings = widget.appState.state.settings;
    if (!settings.voiceEnabled || !settings.soundEnabled) return;
    unawaited(LumoVoice.instance
        .speakBundledWebsiteRecording(line)
        .catchError((Object _) => false));
  }

  void _answer(int value) {
    if (_solved) return;
    const sum = LumoTutorialPracticeScreen.a + LumoTutorialPracticeScreen.b;
    if (value == sum) {
      setState(() {
        _solved = true;
        _wrong = null;
      });
      _tutorial.signal('solved');
    } else {
      setState(() => _wrong = value);
      _say('Fast! Schau nochmal.');
    }
  }

  Future<void> _openTutoring() async {
    final settings = widget.appState.state.settings;
    final speak = settings.voiceEnabled && settings.soundEnabled;
    await Navigator.of(context).push<void>(MaterialPageRoute<void>(
      settings: const RouteSettings(name: LumoTutorial.tutoringRoute),
      // Die echte Nachhilfe, ohne Profil: Sie meldet hier nichts zurück und
      // schreibt keinen Lernstand.
      builder: (_) => LumoNachhilfeScreen(
        aufgabe: NachhilfeAufgabe.addition(
            LumoTutorialPracticeScreen.a, LumoTutorialPracticeScreen.b)!,
        startStufe: NachhilfeStufe.teilschritt,
        startWeg: NachhilfeWeg.rechenrahmen,
        reduceMotion: _quiet,
        onSpeak: speak
            ? (text) async {
                await LumoVoice.instance.speakBundledWebsiteRecording(text);
              }
            : null,
        onStopSpeech: speak ? () => unawaited(LumoVoice.instance.stop()) : null,
      ),
    ));
  }

  Widget _way({
    required Key key,
    required IconData icon,
    required String label,
    required String hint,
    required VoidCallback onPressed,
    required bool gold,
  }) {
    final content = Row(children: [
      Icon(icon, size: 24),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 15, height: 1.15, fontWeight: FontWeight.w800)),
            ExcludeSemantics(
              child: Text(hint,
                  style: TextStyle(
                      fontSize: 12.5,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                      color: gold ? null : const Color(0xFFBFE9F6))),
            ),
          ],
        ),
      ),
    ]);
    const shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)));
    const padding = EdgeInsets.symmetric(horizontal: 10, vertical: 8);
    if (gold) {
      return FilledButton(
        key: key,
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 56),
          foregroundColor: const Color(0xFF10243A),
          backgroundColor: const Color(0xFFFFC94A),
          padding: padding,
          shape: shape,
        ),
        child: content,
      );
    }
    return OutlinedButton(
      key: key,
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 56),
        foregroundColor: Colors.white,
        backgroundColor: const Color(0xFF12366A),
        side: const BorderSide(color: Color(0xFF73D4ED)),
        padding: padding,
        shape: shape,
      ),
      child: content,
    );
  }

  @override
  Widget build(BuildContext context) {
    const a = LumoTutorialPracticeScreen.a, b = LumoTutorialPracticeScreen.b;
    final quiet = _quiet;
    const label = TextStyle(
      fontFamily: 'Nunito',
      color: LumoVisualTokens.white,
      fontSize: 17,
      height: 1.3,
      fontWeight: FontWeight.w700,
    );
    return Scaffold(
      key: const ValueKey('tutorial-practice'),
      backgroundColor: LumoVisualTokens.night,
      appBar: AppBar(
        backgroundColor: LumoVisualTokens.navigation,
        foregroundColor: LumoVisualTokens.white,
        title: const Text('Probe-Aufgabe mit Lumo'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 220),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    key: const ValueKey('tutorial-practice-note'),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: LumoVisualTokens.glassDeep,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: LumoVisualTokens.gold),
                    ),
                    child: const Row(children: [
                      Icon(Icons.school_rounded, color: LumoVisualTokens.gold),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Nur zum Ausprobieren: keine Sterne, keine XP, '
                          'keine Note.',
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
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    decoration: BoxDecoration(
                      color: LumoVisualTokens.lessonPanel,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Semantics(
                      label: _solved
                          ? '$a plus $b ist ${a + b}'
                          : 'Wie viel ist $a plus $b?',
                      excludeSemantics: true,
                      child: Text(
                        _solved ? '$a + $b = ${a + b}' : '$a + $b = ?',
                        key: const ValueKey('tutorial-task'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          color: LumoVisualTokens.white,
                          fontSize: 44,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    key: const ValueKey('tutorial-answers'),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: LumoVisualTokens.glassDeep,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(children: [
                      for (final value in const [12, 13, 14]) ...[
                        if (value != 12) const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton(
                            key: ValueKey('tutorial-answer-$value'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 64),
                              backgroundColor: _solved && value == a + b
                                  ? const Color(0xFF3CCB7F)
                                  : _wrong == value
                                      ? LumoVisualTokens.lessonAnswerDeep
                                      : LumoVisualTokens.lessonAnswer,
                              foregroundColor: Colors.white,
                              textStyle: const TextStyle(
                                fontFamily: 'Nunito',
                                fontSize: 28,
                                fontWeight: FontWeight.w900,
                              ),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18)),
                            ),
                            onPressed: _solved ? null : () => _answer(value),
                            child: Text('$value'),
                          ),
                        ),
                      ],
                    ]),
                  ),
                  if (_wrong != null && !_solved)
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text(
                        'Fast! Schau nochmal. Die Tafel hilft dir.',
                        key: ValueKey('tutorial-try-again'),
                        textAlign: TextAlign.center,
                        style: label,
                      ),
                    ),
                  if (_solved) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Richtig! 9 + 1 = 10 und 10 + 3 = 13.',
                      key: ValueKey('tutorial-solved'),
                      textAlign: TextAlign.center,
                      style: label,
                    ),
                    const SizedBox(height: 10),
                    FilledButton.icon(
                      key: const ValueKey('tutorial-practice-home'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 58),
                        backgroundColor: LumoVisualTokens.gold,
                        foregroundColor: LumoVisualTokens.night,
                        textStyle: const TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18)),
                      ),
                      onPressed: () => unawaited(_tutorial.goHome()),
                      icon: const Icon(Icons.home_rounded),
                      label: const Text('Zur Startseite'),
                    ),
                  ],
                  const SizedBox(height: 16),
                  // Dasselbe Hilfe-Feld wie in jeder echten Übung.
                  LearningHelpChoices(
                    ways: [
                      _way(
                        key: const ValueKey('tutorial-help-me'),
                        icon: Icons.co_present_rounded,
                        label: 'Hilf mir',
                        hint: 'Lumo kommt an die Tafel',
                        gold: false,
                        onPressed: () => setState(() => _hint = true),
                      ),
                      _way(
                        key: const ValueKey('nachhilfe-open'),
                        icon: Icons.school_rounded,
                        label: 'Schritt für Schritt mit Lumo',
                        hint: 'Nachhilfe: ein Schritt nach dem anderen',
                        gold: true,
                        onPressed: () => unawaited(_openTutoring()),
                      ),
                    ],
                  ),
                  if (_hint) ...[
                    const SizedBox(height: 12),
                    Container(
                      key: const ValueKey('tutorial-hint'),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: LumoVisualTokens.glassRow,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: LumoVisualTokens.cyan),
                      ),
                      child: const Row(children: [
                        Icon(Icons.lightbulb_rounded,
                            color: LumoVisualTokens.gold, size: 30),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Kleiner Hinweis: Rechne zuerst bis 10.',
                            style: label,
                          ),
                        ),
                      ]),
                    ),
                  ],
                  if (_board) ...[
                    const SizedBox(height: 12),
                    LumoHoloStage(
                      key: const ValueKey('tutorial-board'),
                      flyInId: 'tutorial-board',
                      reduceMotion: quiet,
                      radius: 20,
                      tilt: false,
                      child: LumoCallBoardView(
                        board: LumoCallBoard.bridgeTen(
                          a: a,
                          b: b,
                          moved: _stepped ? 10 - a : 0,
                          focus:
                              _stepped ? LumoCallFocus.rest : LumoCallFocus.a,
                        ),
                        quiet: quiet,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_stepped)
                      const Text(
                        '9 + 1 = 10. Dann bleiben noch 3.',
                        key: ValueKey('tutorial-board-way'),
                        textAlign: TextAlign.center,
                        style: label,
                      )
                    else
                      Align(
                        child: FilledButton.icon(
                          key: const ValueKey('tutorial-board-step'),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(48, 56),
                            backgroundColor: LumoVisualTokens.learning,
                            foregroundColor: Colors.white,
                            textStyle: const TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18)),
                          ),
                          onPressed: () {
                            setState(() => _stepped = true);
                            _tutorial.signal('board-step');
                          },
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Zeig den Weg'),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
