// ════════════════════════════════════════════════════════════════════════
// WORT-DIKTAT — Klasse 1 Deutsch (interaktiv, Heinz-Wunsch)
// ════════════════════════════════════════════════════════════════════════
// Heinz Feedback: 'Wenn ein Kind ein Wort schreiben muss, darf es nicht
// gezeigt werden, erst am Schluss, und es wird nur angesagt.'
//
// Ablauf:
//   1) Lumo sagt das Wort vor (TTS, mehrmals wenn Kind tippt 'nochmal')
//   2) Kind sieht NICHT das Wort - schreibt frei auf Schulheft-Linien
//   3) 'Fertig'-Button -> das richtige Wort erscheint als Vergleich
//   4) Kind selbst-bewertet: 'Das war richtig' / 'Nochmal probieren'
//   5) Selbst-Bewertung -> Sterne (lernt Selbsteinschaetzung)
//
// Bis zu 20 Woerter pro Session, vom einfachen zum schwierigeren.
// ════════════════════════════════════════════════════════════════════════

import '../../../widgets/design/lumo_learning_module_frame.dart';
import '../../../theme/lumo_visual_tokens.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_state.dart';
import '../../../core/lumo_voice.dart';
import '../../../core/lumo_voice_clips.dart';
import '../../writing/widgets/lumo_ink_surface.dart';
import '../learning_module_progress.dart';
import '../lumo_phrases.dart';

class WortDiktatScreen extends StatefulWidget {
  const WortDiktatScreen({super.key, required this.appState});
  final LumoAppState appState;

  @override
  State<WortDiktatScreen> createState() => _WortDiktatScreenState();
}

class _WortDiktatScreenState extends State<WortDiktatScreen>
    with TickerProviderStateMixin {
  static const int _sessionLimit = 20;
  static const List<Color> _gradient = [
    Color(0xFF06B6D4),
    Color(0xFF0E7490),
  ];

  // Wortschatz Klasse 1 - vom leicht zum schwer
  static const List<String> _vocabulary = [
    'MAMA',
    'PAPA',
    'OMA',
    'OPA',
    'BALL',
    'AUTO',
    'BAUM',
    'SONNE',
    'HUND',
    'KATZE',
    'MAUS',
    'VOGEL',
    'HAUS',
    'KIND',
    'BROT',
    'APFEL',
    'MILCH',
    'TISCH',
    'STUHL',
    'BLUME',
  ];

  late final LearningModuleProgress _progress;

  late final AnimationController _entryCtrl;
  late final AnimationController _revealCtrl;
  final _rng = math.Random();
  late List<String> _sessionWords;

  int get _totalTasks => _sessionWords.length;

  int _taskIdx = 0;
  int _correctCount = 0;

  // 4 Schreibzeilen wie im Buchstaben-Modul
  final List<List<List<Offset>>> _rows = [
    <List<Offset>>[],
    <List<Offset>>[],
    <List<Offset>>[],
    <List<Offset>>[],
  ];
  int? _activeRow;
  List<Offset>? _activeStroke;

  bool _playingWord = false;
  bool _wordPlaybackFailed = false;
  bool _answerAccepted = false;
  bool _showReveal = false; // wird auf true wenn 'Fertig' gedrueckt

  String get _currentWord => _sessionWords[_taskIdx];

  @override
  void initState() {
    super.initState();
    _progress = LearningModuleProgress(
      appState: widget.appState,
      subject: 'Deutsch',
      unit: 'Erste Wörter',
    );
    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _revealCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _sessionWords = List.of(_vocabulary)..shuffle(_rng);
    _sessionWords = _sessionWords.take(_sessionLimit).toList();
    _entryCtrl.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sayWord());
  }

  @override
  void dispose() {
    _progress.dispose();
    _entryCtrl.dispose();
    _revealCtrl.dispose();
    super.dispose();
  }

  void _sayWord() {
    if (!mounted) return;
    final settings = widget.appState.state.settings;
    if (settings.autoReadEnabled && !settings.calmMode) {
      _playDictation();
    }
  }

  void _repeatWord() {
    HapticFeedback.selectionClick();
    _playDictation(repeatOnly: true);
  }

  Future<void> _playDictation({bool repeatOnly = false}) async {
    if (!mounted ||
        _showReveal ||
        _playingWord ||
        !widget.appState.state.settings.voiceEnabled ||
        !(ModalRoute.isCurrentOf(context) ?? true)) {
      return;
    }
    final task = _taskIdx;
    final word = _currentWord[0] + _currentWord.substring(1).toLowerCase();
    final instruction = 'Schreibe das Wort: $word.';
    final voice = LumoVoice.instance;
    setState(() {
      _playingWord = true;
      _wordPlaybackFailed = false;
    });
    var completed = false;
    try {
      if (LumoVoiceClips.website) {
        await LumoVoiceClips.ensureFreeLoaded();
        if (!mounted || task != _taskIdx || _showReveal) return;
        // A single approved recording per word can serve both entry points.
        // Prefer the full instruction or a standalone word when that is all
        // the original-voice catalog can actually play.
        final preferWord =
            repeatOnly && LumoVoiceClips.freeLookup(word) != null;
        final preferred = preferWord
            ? word
            : LumoVoiceClips.freeLookup(instruction) == null
                ? word
                : instruction;
        completed = await voice.speakBundledWebsiteRecording(preferred);
      } else {
        completed =
            await voice.speakAndWaitCompleted(repeatOnly ? word : instruction);
      }
    } catch (_) {
      // Playback failure is shown without revealing the spelling.
    } finally {
      if (mounted && task == _taskIdx && !_showReveal) {
        setState(() {
          _playingWord = false;
          _wordPlaybackFailed = !completed;
        });
      }
    }
  }

  void _clearAllStrokes() {
    HapticFeedback.lightImpact();
    setState(() {
      _activeRow = null;
      _activeStroke = null;
      for (final r in _rows) {
        r.clear();
      }
    });
  }

  void _startStroke(int row, Offset position) {
    // The four surfaces share one writing contact for the whole screen.
    if (_activeRow != null) return;
    setState(() {
      _activeRow = row;
      _activeStroke = [position];
    });
  }

  void _updateStroke(int row, Offset position) {
    final stroke = _activeStroke;
    if (_activeRow != row || stroke == null || stroke.last == position) return;
    setState(() => stroke.add(position));
  }

  void _finishStroke(int row, {required bool cancelled}) {
    if (_activeRow != row) return;
    final stroke = _activeStroke;
    setState(() {
      // A tap or cancelled contact is not a completed writing attempt.
      if (!cancelled && stroke != null && stroke.length > 1) {
        _rows[row].add(stroke);
      }
      _activeRow = null;
      _activeStroke = null;
    });
  }

  bool get _hasAnything => _rows.any((r) => r.isNotEmpty);

  /// 'Fertig' gedrueckt -> Wort wird ENTHUELLT als Vergleich
  void _onFinish() {
    if (!_hasAnything) {
      // Sanfter Hinweis statt zu verhindern
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: _gradient[1],
        content: const Text('Schreib zuerst das Wort - dann tippe Fertig!',
            style:
                TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800)),
        duration: const Duration(seconds: 2),
      ));
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() => _showReveal = true);
    _revealCtrl.forward(from: 0);
    if (widget.appState.state.settings.voiceEnabled) {
      try {
        LumoVoice.instance.speak(
            'So sieht das Wort ${_currentWord.toLowerCase()} aus. Vergleiche.');
      } catch (_) {}
    }
  }

  void _onSelfRate(bool wasCorrect) async {
    if (_answerAccepted || _progress.hasPending || !_showReveal) return;
    setState(() => _answerAccepted = true);
    final saved = await _progress.saveAnswer(
      correct: wasCorrect,
      stars: wasCorrect ? 1 : 0,
      xp: wasCorrect ? 8 : 0,
    );
    if (!saved || !mounted) return;
    HapticFeedback.lightImpact();
    if (wasCorrect) {
      setState(() => _correctCount++);
      try {
        LumoVoice.instance.speak(LumoPhrases.correct());
      } catch (_) {}
    } else {
      try {
        LumoVoice.instance.speak(LumoPhrases.wrongGentle());
      } catch (_) {}
    }
    final canAdvance =
        await _progress.feedbackDelay(const Duration(milliseconds: 600));
    if (!canAdvance || !mounted) return;
    _nextTask();
  }

  void _nextTask() {
    if (_taskIdx + 1 >= _sessionWords.length) {
      _showFinish();
      return;
    }
    setState(() {
      _taskIdx++;
      _showReveal = false;
      _playingWord = false;
      _wordPlaybackFailed = false;
      _answerAccepted = false;
      for (final r in _rows) {
        r.clear();
      }
      _activeRow = null;
      _activeStroke = null;
    });
    _entryCtrl.forward(from: 0);
    _sayWord();
  }

  void _showFinish() async {
    final stars = ((_correctCount / _totalTasks) * 5).round().clamp(1, 5);
    final saved = await _progress.saveBonus(
      stars: stars,
      xp: _correctCount * 12,
    );
    if (!saved || !mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFFFFFBEB),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('🎉 Diktat fertig!',
            textAlign: TextAlign.center,
            style:
                TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('$_correctCount / $_totalTasks richtig geschrieben!',
              style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 16,
                  fontWeight: FontWeight.w800),
              textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              5,
              (i) => Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(Icons.star_rounded,
                    size: 38,
                    color: i < stars
                        ? const Color(0xFFFCD34D)
                        : const Color(0xFFD1D5DB)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(LumoPhrases.celebrate(),
              style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 14,
                  fontStyle: FontStyle.italic),
              textAlign: TextAlign.center),
        ]),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: Text('Fertig',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontWeight: FontWeight.w900,
                    color: _gradient[0])),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LearningModuleProgressScope(
      progress: _progress,
      child: LumoLearningModuleFrame(
        appState: widget.appState,
        title: 'Wörter-Abenteuer',
        moduleTitle: 'Wort-Diktat',
        icon: Icons.edit_note_rounded,
        taskIndex: _taskIdx,
        totalTasks: _totalTasks,
        correctAnswers: _correctCount,
        progressLabel: 'Wort',
        scrollable: false,
        canLeave: () => !_progress.hasPending,
        child: Column(
          children: [
            if (!_showReveal) ...[
              _buildHearWordBox(),
              Expanded(child: _buildWritingArea()),
              _buildBottomActions(),
            ] else
              Expanded(child: _buildRevealView()),
          ],
        ),
      ),
    );
  }

  /// HEINZ' KERN-WUNSCH: Wort WIRD NICHT GEZEIGT, nur ein "Hör mir zu"-Box
  /// mit dem Lautsprecher-Button. Kind muss das Wort aus dem Klang erschliessen.
  Widget _buildHearWordBox() {
    final enabled = widget.appState.state.settings.voiceEnabled;
    final audioHint = !enabled
        ? 'Die Stimme ist in den Einstellungen ausgeschaltet.'
        : _playingWord
            ? 'LUMO versucht, das Wort vorzulesen.'
            : _wordPlaybackFailed
                ? 'LUMO konnte das Wort nicht vorsprechen.'
                : 'Tippe zum Anhören.';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: GestureDetector(
        key: const ValueKey('diktat-audio-play'),
        onTap: enabled && !_playingWord ? _repeatWord : null,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _gradient[0].withOpacity(0.10),
                _gradient[1].withOpacity(0.15)
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _gradient[0].withOpacity(0.4), width: 2),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: _gradient),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                      color: _gradient[0].withOpacity(0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 2)),
                ],
              ),
              child: const Icon(Icons.volume_up_rounded,
                  color: Colors.white, size: 30),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hör genau zu!',
                      style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: LumoVisualTokens.white)),
                  const SizedBox(height: 2),
                  Semantics(
                    liveRegion: true,
                    child: Text(audioHint,
                        style: const TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: LumoVisualTokens.muted)),
                  ),
                ],
              ),
            ),
            const Icon(Icons.touch_app_rounded,
                color: LumoVisualTokens.muted, size: 24),
          ]),
        ),
      ),
    );
  }

  Widget _buildWritingArea() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Column(
        children: [
          for (int row = 0; row < 4; row++) ...[
            Expanded(
              child: _WritingRow(
                gradient: _gradient,
                strokes: [
                  ..._rows[row],
                  if (_activeRow == row && _activeStroke != null)
                    _activeStroke!,
                ],
                onStart: (position) => _startStroke(row, position),
                onUpdate: (position) => _updateStroke(row, position),
                onEnd: () => _finishStroke(row, cancelled: false),
                onCancel: () => _finishStroke(row, cancelled: true),
              ),
            ),
            if (row < 3) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomActions() {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Row(children: [
          Expanded(
            child: GestureDetector(
              onTap: _clearAllStrokes,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFD1D5DB), width: 2),
                ),
                child: const Center(
                  child: Text('Alles löschen',
                      style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF6B7280))),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: GestureDetector(
              onTap: _onFinish,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: _gradient),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                        color: _gradient[0].withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4))
                  ],
                ),
                child: const Center(
                  child: Text('Fertig ✓',
                      style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Colors.white)),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  /// HEINZ' KERN-WUNSCH: ERST AM SCHLUSS wird das Wort gezeigt.
  /// Kind sieht jetzt was es schreiben sollte + selbst-bewertet.
  Widget _buildRevealView() {
    return AnimatedBuilder(
      animation: _revealCtrl,
      builder: (_, child) {
        return Opacity(
          opacity: _revealCtrl.value,
          child: Transform.translate(
              offset: Offset(0, (1 - _revealCtrl.value) * 20), child: child),
        );
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          const SizedBox(height: 16),
          Text('Das richtige Wort war:',
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: LumoVisualTokens.white)),
          const SizedBox(height: 12),
          // Großes Wort als Vergleich
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              border:
                  Border.all(color: _gradient[0].withOpacity(0.5), width: 3),
              boxShadow: [
                BoxShadow(
                    color: _gradient[0].withOpacity(0.25),
                    blurRadius: 20,
                    offset: const Offset(0, 8))
              ],
            ),
            child: Text(_currentWord,
                key: const ValueKey('diktat-revealed-word'),
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 60,
                    fontWeight: FontWeight.w900,
                    color: _gradient[1],
                    letterSpacing: 4)),
          ),
          const SizedBox(height: 20),
          // Buchstaben einzeln als Hilfe zum Buchstaben-Vergleich
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: _currentWord.split('').map((c) {
              return Container(
                width: 36,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _gradient[0].withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: _gradient[0].withOpacity(0.4), width: 1.5),
                ),
                child: Text(c,
                    style: TextStyle(
                        fontFamily: 'Nunito',
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: _gradient[1])),
              );
            }).toList(),
          ),
          const SizedBox(height: 28),
          const Text('Wie war dein Wort?',
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: LumoVisualTokens.white)),
          const SizedBox(height: 14),
          // Selbst-Bewertung
          Row(children: [
            Expanded(
              child: GestureDetector(
                onTap: () => _onSelfRate(false),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(18),
                    border:
                        Border.all(color: const Color(0xFFFCD34D), width: 2),
                  ),
                  child: const Column(children: [
                    Text('🤔', style: TextStyle(fontSize: 32)),
                    SizedBox(height: 4),
                    Text('Nochmal\nüben',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF92400E))),
                  ]),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () => _onSelfRate(true),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1FAE5),
                    borderRadius: BorderRadius.circular(18),
                    border:
                        Border.all(color: const Color(0xFF10B981), width: 2),
                  ),
                  child: const Column(children: [
                    Text('🎉', style: TextStyle(fontSize: 32)),
                    SizedBox(height: 4),
                    Text('Ich hatte\nes richtig!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontFamily: 'Nunito',
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF065F46))),
                  ]),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          Text(
              'Schau ehrlich auf dein geschriebenes Wort. Wenn du dich vertippt hast, sag "Nochmal üben".',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: Colors.grey.shade600)),
        ]),
      ),
    );
  }
}

// ────────────────────────────────────────────────────────────────────────
// Schreibzeile mit Schulheft-Linien (wie im letter_writing)
// ────────────────────────────────────────────────────────────────────────

class _WritingRow extends StatelessWidget {
  const _WritingRow({
    required this.gradient,
    required this.strokes,
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
    required this.onCancel,
  });
  final List<Color> gradient;
  final List<List<Offset>> strokes;
  final ValueChanged<Offset> onStart;
  final ValueChanged<Offset> onUpdate;
  final VoidCallback onEnd;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFCD34D), width: 1.5),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          Offset clamp(Offset point) => Offset(
                point.dx.clamp(0.0, c.maxWidth),
                point.dy.clamp(0.0, c.maxHeight),
              );
          return Stack(children: [
            CustomPaint(
              size: Size(c.maxWidth, c.maxHeight),
              painter: _SchoolLinesPainter(),
            ),
            LumoInkSurface(
              onStart: (point) => onStart(clamp(point)),
              onUpdate: (point) => onUpdate(clamp(point)),
              onEnd: onEnd,
              onCancel: onCancel,
              child: CustomPaint(
                size: Size(c.maxWidth, c.maxHeight),
                painter: _StrokesPainter(strokes: strokes, color: gradient[0]),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

class _SchoolLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final w = size.width;
    final thin = Paint()
      ..color = const Color(0xFFFCD34D)
      ..strokeWidth = 1;
    final mid = Paint()
      ..color = const Color(0xFFFCD34D)
      ..strokeWidth = 1.5;
    final base = Paint()
      ..color = const Color(0xFFEA580C)
      ..strokeWidth = 2.0;
    _drawDashed(canvas, Offset(8, h * 0.18), Offset(w - 8, h * 0.18), thin);
    canvas.drawLine(Offset(8, h * 0.35), Offset(w - 8, h * 0.35), mid);
    canvas.drawLine(Offset(8, h * 0.75), Offset(w - 8, h * 0.75), base);
    _drawDashed(canvas, Offset(8, h * 0.90), Offset(w - 8, h * 0.90), thin);
  }

  void _drawDashed(Canvas c, Offset from, Offset to, Paint p) {
    const dashW = 6.0;
    const gap = 4.0;
    final dx = to.dx - from.dx;
    final n = dx ~/ (dashW + gap);
    for (int i = 0; i < n; i++) {
      final x1 = from.dx + i * (dashW + gap);
      c.drawLine(Offset(x1, from.dy), Offset(x1 + dashW, to.dy), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _StrokesPainter extends CustomPainter {
  _StrokesPainter({required this.strokes, required this.color});
  final List<List<Offset>> strokes;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final stroke in strokes) {
      if (stroke.length < 2) {
        if (stroke.isNotEmpty) {
          canvas.drawCircle(stroke.first, 3.5, Paint()..color = color);
        }
        continue;
      }
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (int i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, p);
    }
  }

  // Die Strich-Liste wird beim Schreiben direkt veraendert und als dieselbe
  // Instanz uebergeben. Ein Laengenvergleich old/new war deshalb immer gleich,
  // der Painter zeichnete nie neu und die Schrift des Kindes blieb unsichtbar.
  // Neu gebaut wird der Painter nur bei setState, also immer neu zeichnen.
  @override
  bool shouldRepaint(_StrokesPainter old) => true;
}
