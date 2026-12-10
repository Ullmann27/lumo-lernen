import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/lumo_voice.dart';
import '../../core/lumo_voice_clips.dart';
import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/baby_tutor/lesson_presenter.dart';
import '../writing/writing_engine.dart';
import 'lumo_call_trace_coach.dart';

/// „Lumo schreibt vor“ ohne Anruf: dieselbe Schreibtafel wie in
/// „LUMO anrufen“ (Lumo geht zur Tafel, schreibt Strich für Strich vor und
/// schaut beim Nachfahren zu), aber frei erreichbar aus der ABC-Tafel und
/// aus dem Anruf-Menü. Nur Originalaufnahmen der Fuchsstimme; fehlt eine
/// Aufnahme, bleibt Lumo still. Keine Sterne, keine Bewertung, kein Konto.
class LumoTraceLessonPage extends StatefulWidget {
  const LumoTraceLessonPage({
    super.key,
    required this.symbols,
    this.voiceEnabled = true,
  });

  /// Zeichen in Reihenfolge, z. B. `['A', 'a']`.
  final List<String> symbols;
  final bool voiceEnabled;

  static Route<void> route(List<String> symbols, {bool voiceEnabled = true}) =>
      MaterialPageRoute<void>(
        builder: (_) => LumoTraceLessonPage(
            symbols: symbols, voiceEnabled: voiceEnabled),
      );

  @override
  State<LumoTraceLessonPage> createState() => _LumoTraceLessonPageState();
}

class _LumoTraceLessonPageState extends State<LumoTraceLessonPage> {
  final LumoVoice _voice = LumoVoice.instance;
  String? _speaking;
  int _beat = 0;
  bool _cheer = false;
  bool _finished = false;
  int _round = 0;
  int _speechTicket = 0;

  bool get _soundOn => widget.voiceEnabled && _voice.isEnabled;

  @override
  void initState() {
    super.initState();
    unawaited(_say(const ['Hi! Lass uns gemeinsam üben!']));
  }

  @override
  void dispose() {
    _speechTicket++;
    unawaited(_voice.stop());
    super.dispose();
  }

  /// Spielt nur vorhandene Originalaufnahmen ab, nacheinander.
  Future<void> _say(List<String> lines) async {
    final ticket = ++_speechTicket;
    if (!_soundOn) return;
    if (LumoVoiceClips.freeCount == 0) {
      await LumoVoiceClips.ensureFreeLoaded();
    }
    for (final line in lines) {
      if (!mounted || ticket != _speechTicket) return;
      if (LumoVoiceClips.freeLessonSequence(line).isEmpty) continue;
      setState(() => _speaking = line);
      await _voice
          .speakBundledWebsiteRecording(line)
          .catchError((Object _) => false);
    }
    if (mounted && ticket == _speechTicket) setState(() => _speaking = null);
  }

  void _coaching(LumoTraceCoaching cue, bool correct, bool complete) {
    setState(() {
      _cheer = complete;
      _beat++;
    });
    unawaited(_say([if (complete) 'Bravo!', cue.voice]));
  }

  void _restart() {
    setState(() {
      _finished = false;
      _cheer = false;
      _round++;
      _beat++;
    });
    unawaited(_say(const ['Hi! Lass uns gemeinsam üben!']));
  }

  @override
  Widget build(BuildContext context) {
    final quiet = MediaQuery.disableAnimationsOf(context);
    final title = widget.symbols.join(' · ');
    return Scaffold(
      key: const ValueKey('lumo-trace-lesson-page'),
      backgroundColor: LumoVisualTokens.night,
      appBar: AppBar(
        backgroundColor: const Color(0xEE081D3D),
        surfaceTintColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text('Lumo schreibt vor: $title',
            style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Colors.white)),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: _finished
                  ? _endPanel()
                  : LumoCallTraceCoach(
                      key: ValueKey('trace-$_round-${widget.symbols.join()}'),
                      symbols: widget.symbols,
                      quiet: quiet,
                      onFeedback: (_) {},
                      onCoaching: _coaching,
                      onClose: () => Navigator.of(context).maybePop(),
                      onLessonEnd: () => setState(() {
                        _finished = true;
                        _cheer = true;
                        _beat++;
                      }),
                      buildLumo: (size, contact, aim, walking, yaw, pin) =>
                          LessonPresenter(
                        size: size,
                        height: size,
                        voice: _soundOn ? _voice : null,
                        ownedText: () => _speaking,
                        beat: _beat,
                        quiet: quiet,
                        chalkContact: contact,
                        chalkTurn: yaw,
                        chalkPin: pin,
                        chalkApplause: _cheer,
                        containedSpeech: true,
                        walkingOnBoard: walking,
                        groundedPraise: true,
                        loadingPortraitAsset:
                            'assets/baby_tutor/website_v15_portrait.webp',
                        aim: aim,
                        watchingBoard: !_cheer,
                        pointing: contact > .01,
                        outcome: _cheer ? true : null,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _endPanel() => Container(
        key: const ValueKey('lumo-trace-lesson-done'),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xED081D3D),
          border: Border.all(color: const Color(0x9968E8FA)),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.auto_awesome_rounded,
                color: LumoVisualTokens.gold, size: 48),
            const SizedBox(height: 10),
            const Text('Super geschrieben!',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                    color: Colors.white)),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  key: const ValueKey('lumo-trace-lesson-again'),
                  style: FilledButton.styleFrom(minimumSize: const Size(48, 56)),
                  onPressed: _restart,
                  icon: const Icon(Icons.replay_rounded),
                  label: const Text('Noch einmal'),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('lumo-trace-lesson-close'),
                  style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 56),
                      foregroundColor: Colors.white),
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text('Fertig'),
                ),
              ],
            ),
          ],
        ),
      );
}

/// Auswahl eines Zeichens für die Schreibtafel: große und kleine Buchstaben
/// sowie Ziffern, jeweils mit mindestens 56 dp großen Tippflächen.
class LumoTraceSymbolPicker extends StatelessWidget {
  const LumoTraceSymbolPicker({super.key, required this.onPick});

  final ValueChanged<String> onPick;

  static Future<String?> show(BuildContext context) =>
      showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        backgroundColor: const Color(0xFF0B2347),
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (sheet) => FractionallySizedBox(
          heightFactor: .82,
          child: LumoTraceSymbolPicker(
              onPick: (symbol) => Navigator.of(sheet).pop(symbol)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    Widget group(String title, List<String> symbols) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontFamily: 'Nunito',
                      color: LumoVisualTokens.cyanBright,
                      fontWeight: FontWeight.w900,
                      fontSize: 15)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in symbols)
                    SizedBox(
                      width: 56,
                      height: 56,
                      child: FilledButton.tonal(
                        key: ValueKey('lumo-trace-pick-$s'),
                        style: FilledButton.styleFrom(
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14))),
                        onPressed: () => onPick(s),
                        child: Text(s,
                            style: const TextStyle(
                                fontSize: 26, fontWeight: FontWeight.w900)),
                      ),
                    ),
                ],
              ),
            ],
          ),
        );
    return SafeArea(
      key: const ValueKey('lumo-trace-symbol-picker'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
        children: [
          const Text('Was soll Lumo dir vorschreiben?',
              style: TextStyle(
                  fontFamily: 'Nunito',
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 20)),
          const SizedBox(height: 14),
          group('Große Buchstaben', [
            ...(LetterTemplates.uppercaseLetters..sort()),
            'Ä', 'Ö', 'Ü',
          ]),
          group('Kleine Buchstaben', [
            ...(LetterTemplates.lowercaseLetters..sort()),
            'ä', 'ö', 'ü', 'ß',
          ]),
          group('Zahlen', LetterTemplates.numbers..sort()),
        ],
      ),
    );
  }
}
