import 'dart:async';
import '../../../core/lumo_voice.dart';
import '../../../core/lumo_voice_clips.dart';
import '../../../domain/tutoring/principle_lesson.dart';
import 'principle_material.dart';
import 'package:flutter/material.dart';
import '../../../domain/tutoring/bridge_rehearsal.dart';
import '../../../widgets/baby_tutor/lumo_board_pointing.dart';

/// Child-paced demonstration, then guided work on the real prompt.
/// Leave the final answer to the existing input and assessment.
class BridgeCoach extends StatefulWidget {
  const BridgeCoach({
    super.key,
    required this.task,
    this.startNow = false,
    this.voice,
    this.ownsVoice,
    required this.normal,
    required this.actor,
    required this.say,
    required this.stop,
    required this.close,
    required this.quiet,
  });
  final PrincipleLesson task;
  final bool startNow;
  final LumoVoice? voice;
  final bool Function(String)? ownsVoice;
  final Widget normal;
  final Widget Function(double, String, bool) actor;
  final Future<void> Function(String, bool) say;
  final VoidCallback stop, close;
  final bool quiet;
  @override
  State<BridgeCoach> createState() => _BridgeCoachState();
}

class _BridgeCoachState extends State<BridgeCoach> with WidgetsBindingObserver {
  int revision = 0;
  bool running = false;
  Timer? nextBeat;
  @override
  void initState() {
    super.initState();
    if (widget.startNow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && phase < 0) play(0);
      });
    }
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && running) {
      pause();
    }
  }

  void cancel() {
    revision++;
    nextBeat?.cancel();
    running = false;
  }

  void pause() {
    setState(cancel);
    widget.stop();
  }

  Future<void> play(int index) async {
    cancel();
    final ticket = revision;
    final text = widget.task.example.line(index);
    setState(() {
      phase = index;
      tries = 0;
      words = text;
      running = true;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
    final clock = Stopwatch()..start();
    await widget.say(text, false);
    if (!mounted || ticket != revision) return;
    final minimum = Duration(milliseconds: 1000 + text.split(' ').length * 350);
    final rest = minimum - clock.elapsed;
    nextBeat =
        Timer(rest.isNegative ? const Duration(milliseconds: 450) : rest, () {
      if (!mounted || ticket != revision) return;
      if (ModalRoute.of(context)?.isCurrent == false ||
          !TickerMode.of(context) ||
          index == 2) {
        setState(cancel);
        return;
      }
      unawaited(play(index + 1));
    });
  }

  int phase = -1, tries = 0;
  String words = '';
  final scroll = ScrollController();
  @override
  void dispose() {
    cancel();
    WidgetsBinding.instance.removeObserver(this);
    scroll.dispose();
    super.dispose();
  }

  void show(int next, String text, {int errors = 0}) {
    cancel();
    setState(() {
      phase = next;
      tries = errors;
      words = text;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
    widget.say(text, false);
  }

  Widget caption() {
    final voice = widget.voice;
    if (voice == null || widget.quiet) return Text(words);
    final tokens = words.split(' ');
    return AnimatedBuilder(
        animation: Listenable.merge(
            [voice.playbackPosition, voice.mediaAudibility, voice.status]),
        builder: (_, child) {
          final clip = LumoVoiceClips.freeLookup(words);
          if (clip == null ||
              clip.wordStarts.length != tokens.length ||
              !voice.mediaAudible ||
              voice.identity != LumoVoiceIdentity.freeOffline ||
              widget.ownsVoice?.call(words) != true) {
            return Text(words);
          }
          final active = clip.wordAt(voice.mediaPosition);
          return Text.rich(TextSpan(children: [
            for (int i = 0; i < tokens.length; i++)
              TextSpan(
                  text: tokens[i] + (i + 1 == tokens.length ? '' : ' '),
                  style: i == active
                      ? const TextStyle(
                          color: Color(0xffffde83),
                          decoration: TextDecoration.underline,
                          decorationColor: Color(0xffffde83))
                      : null)
          ]));
        });
  }

  void choose(int n) {
    final t = widget.task;
    if (n != t.target(phase - 3)) {
      show(phase, t.repair(phase - 3, n, tries + 1), errors: tries + 1);
    } else if (phase == 3) {
      show(4, 'Genau! ${t.ask(1)}');
    } else {
      show(5, t.handoff);
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    if (phase < 0) {
      return Column(
        children: [
          FilledButton.icon(
            onPressed: () => show(0, task.example.line(0)),
            icon: const Icon(Icons.play_arrow),
            label: const Text('LUMO, zeig es mir vor'),
          ),
          Expanded(child: widget.normal),
        ],
      );
    }
    final demo = phase < 3, t = demo ? task.example : task;
    final step = demo ? phase : phase - 3;
    final current = t is! BridgeRehearsal
        ? ""
        : step == 0
            ? t.expression
            : step == 1
                ? '${t.ten} ${t.sign} ${t.rest}'
                : demo
                    ? '${t.expression} = ${t.result}'
                    : '${t.ten} ${t.sign} ${t.rest} = ?';
    final visibleEquation = t is BridgeRehearsal && !demo && step == 1
        ? '${t.ten} ${t.sign} ?' : current;
    final positions = RegExp(r'\d+|\?').allMatches(visibleEquation).toList();
    final mark = positions.isEmpty ? null :
        (step > 0 && positions.length > 1 ? positions[1] : positions.first);
    return SingleChildScrollView(
      controller: scroll,
      primary: false,
      padding: const EdgeInsets.all(12),
      child: DefaultTextStyle(
        style: const TextStyle(
            fontFamily: "Nunito",
            color: Colors.white,
            fontSize: 17,
            height: 1.35),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              demo
                  ? 'Mein Beispiel · ${t.expression}'
                  : 'Deine Aufgabe · ${t.expression}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Color(0xffffdf95),
                  fontWeight: FontWeight.w800,
                  fontSize: 20),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, b) => Row(
                children: [
                  widget.actor(
                    (b.maxWidth * .37).clamp(64.0, 176.0),
                    words,
                    phase == 5,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        if (t is BridgeRehearsal)
                          LumoBoardPointerTarget(
                            characters: mark == null ? null : (mark.start, mark.end),
                            child: Text(visibleEquation,
                            style: const TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.bold,
                            ),
                          )),
                        if (t is! BridgeRehearsal)
                          PrincipleMaterial(
                              key: ValueKey(demo),
                              lesson: t,
                              demo: demo,
                              step: step,
                              help: tries,
                              quiet: widget.quiet)
                        else
                          _Balls(
                            key: ValueKey(demo),
                            t: t,
                            step: step,
                            help: tries,
                            quiet: widget.quiet,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: const Color(0xff24504e),
                    borderRadius: BorderRadius.circular(14)),
                child: Semantics(
                    liveRegion: true,
                    label: words,
                    excludeSemantics: true,
                    child: caption())),
            const SizedBox(height: 10),
            if (demo)
              FilledButton(
                onPressed: () => phase < 2
                    ? show(phase + 1, t.line(phase + 1))
                    : show(3, task.ask(0)),
                child: Text(phase < 2 ? 'Weiter zeigen' : 'Jetzt bin ich dran'),
              )
            else if (step < 2)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 5,
                runSpacing: 5,
                children: [
                  for (final n in t.choices(step))
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        backgroundColor: const Color(0xffffd783),
                        foregroundColor: const Color(0xff183c3b),
                        textStyle: const TextStyle(
                            fontFamily: "Nunito",
                            fontSize: 20,
                            fontWeight: FontWeight.bold),
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () => choose(n),
                      child: Text(t.label(step, n)),
                    ),
                ],
              )
            else
              FilledButton(
                onPressed: widget.close,
                child: const Text('Ergebnis selbst eintragen'),
              ),
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                if (demo)
                  TextButton(
                      onPressed:
                          running ? pause : () => play(phase == 2 ? 0 : phase),
                      child: Text(
                          running ? 'Anhalten' : 'Automatisch vorzeigen',
                          style: const TextStyle(color: Colors.white))),
                TextButton(
                  onPressed: () {
                    setState(cancel);
                    widget.say(words, true);
                  },
                  child: const Text(
                    'Langsam wiederholen',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                if (!demo)
                  TextButton(
                    onPressed: () => show(0, task.example.line(0)),
                    child: const Text(
                      'Noch einmal zeigen',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                TextButton(
                  onPressed: () {
                    cancel();
                    widget.stop();
                    setState(() => phase = -1);
                  },
                  child: const Text(
                    'Zur übrigen Hilfe',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Balls extends StatelessWidget {
  const _Balls({
    super.key,
    required this.t,
    required this.step,
    required this.help,
    required this.quiet,
  });
  final BridgeRehearsal t;
  final int step, help;
  final bool quiet;
  @override
  Widget build(BuildContext context) {
    final fixed = t.minus ? t.base - 10 : t.base;
    final initial = t.start - fixed;
    final moved = step == 0
        ? 0
        : step == 1
            ? t.first
            : t.amount;
    final count = initial + (t.minus ? -moved : moved);
    final tray = t.minus ? moved : t.amount - moved;
    return Column(
      children: [
        if (fixed > 0)
          Text('Dazu bleiben $fixed unverändert.', textAlign: TextAlign.center),
        Semantics(
          label:
              'Im Feld $count Kugeln. ${t.minus ? "Weggelegt" : "Vorrat"} $tray.',
          child: ExcludeSemantics(
            child: LayoutBuilder(
              builder: (context, b) {
                final u = b.maxWidth / 10.4;
                double x(int i) => (i % 10 + (i % 10 >= 5 ? .4 : 0)) * u;
                final group = step == 1 ? t.first : t.rest;
                final duration =
                    Duration(milliseconds: 510 + 190 * (group - 1));
                Curve flight(int id) {
                  final i = id - 100 - (step == 2 ? t.first : 0);
                  if (i < 0 || i >= group) return Curves.easeInOut;
                  final start = 190 * i / duration.inMilliseconds;
                  return Interval(
                      start,
                      ((190 * i + 510) / duration.inMilliseconds)
                          .clamp(0.0, 1.0),
                      curve: Curves.easeInOutCubic);
                }

                Widget dot(
                  int id,
                  int pos,
                  double row,
                  Color color,
                  int mark,
                ) =>
                    AnimatedPositioned(
                      key: ValueKey(id),
                      duration: quiet ? Duration.zero : duration,
                      curve: flight(id),
                      left: x(pos),
                      top: row * u,
                      width: u,
                      height: u,
                      child: Container(
                        margin: EdgeInsets.all(u * .05),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                mark > 0 ? Colors.amberAccent : Colors.white38,
                            width: mark > 0 ? 2 : 1,
                          ),
                          gradient: color == Colors.transparent
                              ? null
                              : RadialGradient(
                                  center: const Alignment(-.35, -.4),
                                  radius: .8,
                                  colors: [
                                    Colors.white,
                                    color,
                                    Color.lerp(color, Colors.black, .45)!,
                                  ],
                                ),
                        ),
                        child: mark > 0 && help > 1
                            ? FittedBox(
                                child: Text(
                                  '$mark',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: color == Colors.transparent
                                        ? Colors.white
                                        : Colors.black,
                                  ),
                                ),
                              )
                            : null,
                      ),
                    );
                const blue = Color(0xff65cfff), gold = Color(0xffffbc50);
                return SizedBox(
                  height: 4 * u,
                  child: Stack(
                    children: [
                      for (int i = 0; i < 20; i++)
                        dot(
                          -i - 1,
                          i,
                          (i ~/ 10) * 1.1,
                          Colors.transparent,
                          help > 0 &&
                                  !t.minus &&
                                  step == 0 &&
                                  i >= initial &&
                                  i < 10
                              ? i - initial + 1
                              : 0,
                        ),
                      for (int i = 0; i < initial; i++)
                        if (!t.minus || i < initial - t.amount)
                          dot(i, i, (i ~/ 10) * 1.1, blue, 0),
                      for (int i = 0; i < t.amount; i++)
                        Builder(
                          key: ValueKey('moving-$i'),
                          builder: (_) {
                            final inTray = t.minus ? i < moved : i >= moved;
                            final pos = t.minus ? initial - 1 - i : initial + i;
                            final marked = help > 0 &&
                                ((step == 0 && t.minus && i < t.first) ||
                                    (step == 1 && i >= t.first));
                            return dot(
                              100 + i,
                              inTray ? i : pos,
                              inTray ? 2.9 : (pos ~/ 10) * 1.1,
                              gold,
                              marked ? i + 1 - (step == 1 ? t.first : 0) : 0,
                            );
                          },
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        Text(t.minus ? 'Weggelegt · $tray' : 'Vorrat · $tray'),
      ],
    );
  }
}
