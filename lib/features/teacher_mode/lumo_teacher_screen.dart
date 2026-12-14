// ════════════════════════════════════════════════════════════════════════
// LUMO TEACHER SCREEN — lokaler und optionaler Online-Lernbegleiter
// ════════════════════════════════════════════════════════════════════════
// Lumo erklärt ein Thema mit vorhandenen lokalen Hilfen. Online-Anfragen
// verwenden die bestehenden, bereichsgebundenen Elternfreigaben.
// ════════════════════════════════════════════════════════════════════════

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_state.dart';
import '../../app/lumo_companion_host.dart';
import '../../core/lumo_ai_proxy_client.dart';
import '../../core/lumo_brain.dart';
import '../../core/lumo_learning_narration.dart';
import '../../core/lumo_sulafat_client.dart';
import '../../core/lumo_image_generator.dart';
import '../../core/lumo_voice.dart';
import '../../domain/learning/local_teacher_math.dart';
import '../../theme/lumo_design_tokens.dart';
import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/premium/lumo_empty_error_state.dart';
import 'lumo_akademie_screen.dart';
import 'topic_curriculum.dart';
import 'local_teacher_picture.dart';

class LumoTeacherScreen extends StatefulWidget {
  const LumoTeacherScreen({
    super.key,
    required this.appState,
    required this.topic,
    required this.subject,
    required this.grade,
  });

  final LumoAppState appState;
  final LearningTopic topic;
  final LearningSubject subject;
  final int grade;

  @override
  State<LumoTeacherScreen> createState() => _LumoTeacherScreenState();
}

class _LumoTeacherScreenState extends State<LumoTeacherScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final LumoAiProxyClient _ai = const LumoAiProxyClient();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final FocusNode _questionFocus = FocusNode();
  final List<_ChatMessage> _messages = [];
  final List<LumoAiChatTurn> _history = [];

  final _narration = LumoLearningNarration();
  LumoSpeechCancellation? _cancellation;
  late final int _profileGeneration;
  late (bool, String, String) _lastAiPolicy;
  int _requestRevision = 0;
  bool _profileChanged = false;
  bool _foreground = true;
  bool _routeActive = true;
  bool _systemReducedMotion = false;
  bool _loading = false;

  (bool, String, String) get _aiPolicy {
    final settings = widget.appState.state.settings;
    return (
      settings.aiProxyEnabled,
      settings.aiLearningMode.name,
      settings.aiProxyUrl.trim(),
    );
  }

  bool get _active =>
      mounted &&
      !_profileChanged &&
      _foreground &&
      _routeActive &&
      widget.appState.profileGeneration == _profileGeneration;

  void _retireInteraction() {
    ++_requestRevision;
    _cancellation?.cancel();
    _cancellation = null;
    _loading = false;
    unawaited(_narration.stop());
  }

  void _watchProfile() {
    if (!mounted) return;
    final changedAiPolicy = _lastAiPolicy != _aiPolicy;
    _lastAiPolicy = _aiPolicy;
    if (widget.appState.profileGeneration != _profileGeneration) {
      _profileChanged = true;
      _retireInteraction();
      _messages.clear();
      _history.clear();
      _controller.clear();
    } else {
      if (changedAiPolicy) {
        final wasWaiting = _loading;
        _retireInteraction();
        _history.clear();
        if (wasWaiting) {
          _messages.add(_ChatMessage(
            text: 'Die Einstellungen für Lumo wurden geändert. '
                'Stell deine Frage bitte noch einmal.',
            isLumo: true,
          ));
        }
      }
      if (!widget.appState.state.settings.voiceEnabled) {
        unawaited(_narration.stop());
      }
    }
    _syncMotion();
    setState(() {});
  }

  void _syncMotion() {
    final settings = widget.appState.state.settings;
    if (_active &&
        !_systemReducedMotion &&
        !settings.reduceAnimations &&
        !settings.calmMode) {
      if (!_lumoPulseCtrl.isAnimating) _lumoPulseCtrl.repeat(reverse: true);
    } else {
      _lumoPulseCtrl.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = ModalRoute.isCurrentOf(context) ?? true;
    if (_routeActive && !active) _retireInteraction();
    _routeActive = active;
    _systemReducedMotion = MediaQuery.disableAnimationsOf(context);
    _syncMotion();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) _retireInteraction();
    _syncMotion();
    if (mounted) setState(() {});
  }

  void _speak(String text, {int? expectedVoiceRevision}) {
    if (!_active || !widget.appState.state.settings.voiceEnabled) return;
    if (expectedVoiceRevision != null &&
        LumoVoice.instance.requestRevision != expectedVoiceRevision) {
      return;
    }
    unawaited(_narration.feedback(text).catchError((Object _) {}));
  }

  late final AnimationController _lumoPulseCtrl;

  // ── Themen-spezifische Schnellfragen ──
  List<String> get _quickQuestions {
    final ctx = TopicCurriculum.of(widget.topic.id);
    // Heinz-Wunsch: Topic-spezifische Quick-Fragen!
    // Frueher waren generische Fragen wie 'Erklaere das Wesen von Mathe'
    // angezeigt - das passte nicht zum konkreten Topic.
    if (ctx != null && ctx.quickQuestions.isNotEmpty) {
      return ctx.quickQuestions;
    }
    // Fallback: zumindest topic-titled, nicht generisch
    return [
      'Erklaere mir ${widget.topic.title} mit einem Beispiel',
      'Mach mir eine ${widget.topic.title}-Aufgabe',
      'Zeig mir ein Bild zu ${widget.topic.title}',
    ];
  }

  @override
  void initState() {
    super.initState();
    _profileGeneration = widget.appState.profileGeneration;
    _lastAiPolicy = _aiPolicy;
    widget.appState.addListener(_watchProfile);
    WidgetsBinding.instance.addObserver(this);
    _foreground = WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _lumoPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    // Lumo begrüßt automatisch
    WidgetsBinding.instance.addPostFrameCallback((_) => _greet());
  }

  @override
  void dispose() {
    widget.appState.removeListener(_watchProfile);
    WidgetsBinding.instance.removeObserver(this);
    _cancellation?.cancel();
    _narration.dispose();
    _questionFocus.dispose();
    _controller.dispose();
    _scrollCtrl.dispose();
    _lumoPulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _greet() async {
    if (!_active) return;
    final greeting = _buildGreeting();
    setState(() {
      _messages.add(_ChatMessage(text: greeting, isLumo: true));
    });
    // Voice ist optional - silent fail
    try {
      _speak(greeting);
    } catch (_) {}
  }

  String _buildGreeting() {
    final ctx = TopicCurriculum.of(widget.topic.id);
    if (ctx != null) {
      // Topic-spezifische Begruessung mit konkretem Beispiel
      final firstQuestion = ctx.quickQuestions.isNotEmpty
          ? ctx.quickQuestions.first
          : 'was du wissen willst';
      return 'Hallo! Ich bin Lumo und heute lernen wir "${ctx.title}" '
          'fuer die ${ctx.grade}. Klasse. '
          'Frag mich zum Beispiel: "$firstQuestion". '
          'Wenn du ein Bild sehen willst, sag mir einfach "Zeig mir ..."!';
    }
    return 'Hallo! Ich bin Lumo und heute lernen wir "${widget.topic.title}" '
        'aus ${widget.subject.name}. '
        'Sag mir was du wissen willst - und wenn du ein Bild sehen magst, '
        'sag einfach "Zeig mir ein/eine ..."!';
  }

  Future<void> _ask(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _loading || !_active) return;
    final revision = ++_requestRevision;
    final voiceRevision = LumoVoice.instance.requestRevision;
    final cancellation = LumoSpeechCancellation();
    _cancellation = cancellation;
    HapticFeedback.lightImpact();
    setState(() {
      // UI zeigt nur die Original-Frage, nicht den eingebetteten Kontext
      _messages.add(_ChatMessage(text: trimmed, isLumo: false));
      _loading = true;
      _controller.clear();
    });
    _scrollToBottom(followSentMessage: true);
    final safety = LumoChildSafetyFilter.inspect(trimmed);
    if (!safety.allowed) {
      setState(() {
        _messages.add(_ChatMessage(text: safety.redirect, isLumo: true));
        _loading = false;
      });
      _speak(safety.redirect, expectedVoiceRevision: voiceRevision);
      return;
    }
    if (LumoImageGenerator.seemsImageRequest(trimmed)) {
      _generateImage(trimmed);
      setState(() => _loading = false);
      return;
    }

    // Ohne konfigurierten Online-Proxy antwortet vorhandenes lokales Wissen
    // unmittelbar. Der optionale Proxy prüft anschließend seine Bereichs-
    // freigabe; bei fehlender Freigabe/Verbindung greift der lokale Fallback.
    final brainReply =
        LumoBrain.instance.ask(trimmed, topicId: widget.topic.id);
    if (!_ai.isConfigured(widget.appState.state.settings) &&
        brainReply.confident &&
        brainReply.text.isNotEmpty) {
      setState(() {
        _messages.add(_ChatMessage(text: brainReply.text, isLumo: true));
        _loading = false;
      });
      _history.add(LumoAiChatTurn(role: 'assistant', content: brainReply.text));
      _scrollToBottom();
      try {
        _speak(brainReply.text, expectedVoiceRevision: voiceRevision);
      } catch (_) {}
      // Bild dazu wenn Brain einen Allowlist-Hint mitliefert
      if (brainReply.imageTopicHint != null) {
        _generateImage(brainReply.imageTopicHint!, requested: false);
      } else {
        final isVisualSubject =
            widget.subject.name.toLowerCase().contains('sachkunde');
        if (LumoImageGenerator.seemsImageRequest(trimmed)) {
          _generateImage(trimmed);
        } else if (isVisualSubject) {
          final mainTopic = LumoImageGenerator.extractMainTopic(trimmed);
          if (mainTopic != null) {
            _generateImage(mainTopic, requested: false);
          }
        }
      }
      return; // ChatGPT nicht noetig - LumoBrain hat schon geantwortet!
    }

    // A short context prefix also supports the already deployed proxy, which
    // predates structured extras; the new server additionally validates extras.
    final messageForAi = '[Lernkontext: ${widget.subject.name}, '
        'Klasse ${widget.grade}, Thema ${widget.topic.title}.] $trimmed';

    _history.add(LumoAiChatTurn(role: 'user', content: messageForAi));

    try {
      final response = await _ai.ask(
        settings: widget.appState.state.settings,
        state: widget.appState.state.copyWith(
            grade: widget.grade,
            subject: widget.subject.name,
            unit: widget.topic.title),
        message: messageForAi,
        history: _history,
        context: LumoAiContext.learningTutor,
        cancellation: cancellation,
        extras: {
          'mode': 'teacher',
          'section': 'learn',
          'unit': widget.topic.title,
          'subject': widget.subject.name,
          'topic': widget.topic.title,
          'topic_id': widget.topic.id,
        },
      );

      if (!_active || revision != _requestRevision || cancellation.cancelled) {
        return;
      }
      final reply = response.reply.trim().isEmpty
          ? 'Hmm, lass uns das nochmal probieren. Frag mich konkreter!'
          : response.reply;

      // Heinz-Wunsch: Cloud-Fallback variabler + topic-spezifisch
      final isCloudFailure = !response.isCloudAnswer && !response.blocked;
      final finalReply = isCloudFailure ? _buildLocalFallback(trimmed) : reply;

      setState(() {
        _messages.add(_ChatMessage(
          text: finalReply,
          isLumo: true,
          isCloudOffline: isCloudFailure,
        ));
        _loading = false;
      });
      _history.add(LumoAiChatTurn(role: 'assistant', content: finalReply));
      _scrollToBottom();

      try {
        _speak(finalReply, expectedVoiceRevision: voiceRevision);
      } catch (_) {}

      // Heinz' Bildgenerator (strikt kindersicher):
      // - Wenn Kind explizit nach Bild gefragt hat -> Bild
      // - Pro-aktiv NUR in Sachkunde (visuelle Topics: Tiere, Wetter,
      //   Verkehr, Koerper, Geografie). NICHT in Mathe/Deutsch wo das
      //   Bild vom Lerninhalt ablenkt (z.B. bei Mehrzahl-Quiz spurios).
      final isVisualSubject =
          widget.subject.name.toLowerCase().contains('sachkunde');
      if (LumoImageGenerator.seemsImageRequest(trimmed)) {
        _generateImage(trimmed);
      } else if (isVisualSubject) {
        final mainTopic = LumoImageGenerator.extractMainTopic(trimmed);
        if (mainTopic != null) {
          _generateImage(mainTopic, requested: false);
        }
      }
    } catch (e) {
      if (!_active || revision != _requestRevision) return;
      setState(() {
        _messages.add(_ChatMessage(
            text: 'Ups, ich konnte gerade nicht antworten. Probier es nochmal!',
            isLumo: true,
            isError: true));
        _loading = false;
      });
    }
  }

  /// Lokaler Fallback wenn KI-Server nicht erreichbar ist.
  /// 2026-06-05 Iter 25 (Heinz: 'Cloud funktioniert nicht'):
  /// Vorher gab es bei Cloud-Aus nur einen generischen 'mein Server ist weg'-Spruch
  /// + Curriculum-Hint. Jetzt versuchen wir die Frage WIRKLICH zu beantworten -
  /// lokal, ohne Cloud. Reihenfolge:
  /// 1. LumoBrain (vorhandene Wissensdatenbank)
  /// 2. Mathe-Mini-Solver: Umfang/Flaeche/Plus/Minus/Mal/Geteilt
  /// 3. Erst zuletzt: topic-spezifischer Hint mit freundlichem Ton
  String _buildLocalFallback(String question) {
    // 1. LumoBrain probieren - vielleicht weiss er die Antwort doch
    final brainReply =
        LumoBrain.instance.ask(question, topicId: widget.topic.id);
    if (brainReply.confident && brainReply.text.isNotEmpty) {
      return brainReply.text;
    }

    // 2. Mathe-Mini-Solver: versucht die Frage konkret zu loesen statt nur Hinweise.
    final solver = _tryMathSolver(question);
    if (solver != null) return solver;

    // 3. Fallback: warmer Ton statt 'Cloud weg' + topic-spezifischer Tipp.
    final ctx = TopicCurriculum.of(widget.topic.id);
    final variants = <String>[
      'Komm wir machen das gemeinsam, ohne Cloud! ',
      'Ich erklaer dir das auch so, kein Problem: ',
      'Lass uns das gemeinsam anschauen: ',
      'Brauchen wir gar nicht das Internet - ich helf dir: ',
    ];
    final variant = variants[
        (question.hashCode.abs() + DateTime.now().minute) % variants.length];
    if (ctx == null) {
      return '${variant}Frag mich konkret zu "${widget.topic.title}", '
          'zum Beispiel mit einem Beispiel oder einer Aufgabe.';
    }
    final hint = ctx.detailedScope.split('.').first.trim();
    return '$variant$hint. '
        'Probier eine der Fragen unten oder schreib mir noch genauer!';
  }

  String? _tryMathSolver(String question) {
    if (widget.subject.name != 'Mathematik') return null;
    return LocalTeacherMath.explain(question);
  }

  /// Keep an image request inside the shipped, reviewed picture catalogue.
  void _generateImage(String childPrompt, {bool requested = true}) {
    if (!_active) return;
    final picture = LocalTeacherPicture.forPrompt(childPrompt);
    if (picture == null && !requested) return;
    setState(() {
      _messages.add(_ChatMessage(
        text: picture == null
            ? 'Zu diesem Motiv habe ich noch kein Lernbild. '
                'Du kannst zum Beispiel Hund, Katze, Baum oder Sonne auswählen.'
            : 'Hier ist das Lernbild „${picture.label}“. '
                'Welche Merkmale erkennst du?',
        isLumo: true,
        picture: picture,
      ));
    });
    _scrollToBottom();
  }

  void _scrollToBottom({bool followSentMessage = false}) {
    // When a delayed response arrives, retain the passage the child is reading.
    if (!_scrollCtrl.hasClients ||
        (!followSentMessage && _scrollCtrl.position.extentAfter > 48)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_active && _scrollCtrl.hasClients && !_scrollCtrl.position.isScrollingNotifier.value) {
        final settings = widget.appState.state.settings;
        if (_systemReducedMotion ||
            settings.reduceAnimations ||
            settings.calmMode) {
          _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
          return;
        }
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LumoVisualTokens.night,
      body: SafeArea(
        child: _profileChanged
            ? Center(
                child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Das Kinderprofil wurde gewechselt. '
                      'Öffne Lumo für das neue Profil erneut.',
                      style: TextStyle(color: Colors.white, fontSize: 18),
                    ),
                    if (Navigator.of(context).canPop()) ...[
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () => Navigator.of(context).pop(),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                        ),
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: const Text('Zurück zur Themenwahl'),
                      ),
                    ],
                  ],
                ),
              ))
            : Column(
                children: [
                  _buildTopBar(),
                  Expanded(child: _buildChat()),
                  _buildQuickActions(),
                  if (MediaQuery.viewInsetsOf(context).bottom == 0)
                    LumoCompanionHost(
                      appState: widget.appState,
                      section: 'learn',
                      subject: widget.subject.name,
                      unit: widget.topic.title,
                      compact: true,
                      onSection: (_) {},
                      onExplainTask: () => _ask(
                          'Erkläre mir ${widget.topic.title} in einem kleinen Schritt.'),
                      onSuggestTask: () => _ask(
                          'Schlage mir eine passende Aufgabe zu ${widget.topic.title} vor.'),
                      onAskLumo: () => _questionFocus.requestFocus(),
                    ),
                  _buildInput(),
                ],
              ),
      ),
    );
  }

  Widget _buildTopBar() {
    final g = widget.topic.gradient;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: g,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: g[0].withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Zurück zur Themenwahl',
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.arrow_back_ios_new_rounded,
                    color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
              const Spacer(),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(children: [
                  const Icon(Icons.school_rounded,
                      color: Colors.white, size: 14),
                  const SizedBox(width: 4),
                  Text('Klasse ${widget.grade}',
                      style: const TextStyle(
                          fontFamily: 'Nunito',
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w800)),
                ]),
              ),
              const SizedBox(width: 8),
            ],
          ),
          const SizedBox(height: 4),
          Row(children: [
            const SizedBox(width: 16),
            // Animierter Lumo
            AnimatedBuilder(
              animation: _lumoPulseCtrl,
              builder: (_, __) {
                final s = 1.0 + _lumoPulseCtrl.value * 0.05;
                return Transform.scale(
                  scale: s,
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withOpacity(0.5),
                        width: 2,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Image.asset(
                        'assets/lumo_sprite_pack/lumo_main.png',
                        errorBuilder: (_, __, ___) => const Icon(
                            Icons.auto_awesome_rounded,
                            color: Colors.white,
                            size: 30),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.topic.title,
                      style: const TextStyle(
                          fontFamily: 'Nunito',
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900)),
                  Text(widget.subject.name,
                      style: const TextStyle(
                          fontFamily: 'Nunito',
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildChat() {
    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      itemCount: _messages.length + (_loading ? 1 : 0),
      itemBuilder: (_, i) {
        if (i == _messages.length) return _buildTypingIndicator();
        return _buildBubble(_messages[i]);
      },
    );
  }

  Widget _buildBubble(_ChatMessage msg) {
    final isLumo = msg.isLumo;

    // 2026-06-06 Iter 28: Cloud-Offline-Variante.
    // Heinz: 'Cloud funktioniert nicht'. Iter 25 hat den Solver eingebaut,
    // jetzt erkennen wir ob die Antwort eine echte Loesung enthaelt - dann
    // POSITIVER Titel ('Hier ist die Antwort!') statt 'Cloud-Lehrer
    // beschaeftigt'. Nur wenn nur Hinweise drin sind, bleibt der Fallback-Ton.
    if (msg.isCloudOffline) {
      final hasRealAnswer =
          RegExp(r'=\s*\d+|\d+\s*[+\-×*·]\s*\d+|Antwort').hasMatch(msg.text);
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: LumoEmptyErrorState(
          title: hasRealAnswer
              ? 'Lumo erklaert es dir direkt'
              : 'Lass uns das gemeinsam machen',
          message: msg.text,
          icon:
              hasRealAnswer ? Icons.lightbulb_rounded : Icons.handshake_rounded,
          iconColor: LumoTokens.colors.lumoOrange,
          actionLabel: hasRealAnswer ? 'Noch eine Frage?' : 'Nochmal versuchen',
          onAction: () {
            // Nimm letzte User-Frage und schicke sie nochmal
            for (int i = _messages.length - 1; i >= 0; i--) {
              if (!_messages[i].isLumo) {
                _ask(_messages[i].text);
                break;
              }
            }
          },
          compact: true,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment:
            isLumo ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (isLumo) ...[
            // 2026-06-06 Iter 29: echtes Lumo-Companion-PNG in der Chat-
            // Avatar-Kugel statt nur Emoji. Bei Asset-Fehler Emoji-Fallback.
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: widget.topic.gradient,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: widget.topic.gradient[0].withOpacity(0.35),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(3),
              child: ClipOval(
                child: Image.asset(
                  'assets/companion/lumo_idle.png',
                  width: 34,
                  height: 34,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Text("🦊", style: TextStyle(fontSize: 22)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              constraints: const BoxConstraints(maxWidth: 320),
              decoration: BoxDecoration(
                color: msg.isError
                    ? const Color(0xCC4A2233)
                    : (isLumo
                        ? const Color(0xE60B2A55)
                        : widget.topic.gradient[0]),
                gradient: !isLumo && !msg.isError
                    ? LinearGradient(colors: widget.topic.gradient)
                    : null,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: isLumo
                      ? const Radius.circular(4)
                      : const Radius.circular(18),
                  bottomRight: isLumo
                      ? const Radius.circular(18)
                      : const Radius.circular(4),
                ),
                border: isLumo && !msg.isError
                    ? Border.all(color: LumoVisualTokens.cyan.withOpacity(.30))
                    : null,
                boxShadow: [
                  BoxShadow(
                    color: (isLumo ? Colors.black : widget.topic.gradient[0])
                        .withOpacity(0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    msg.text,
                    style: TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                      color: msg.isError
                          ? const Color(0xFFFFB4B4)
                          : (isLumo ? LumoVisualTokens.white : Colors.white),
                    ),
                  ),
                  if (msg.picture != null) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 240,
                        height: 220,
                        color: const Color(0xFF123052),
                        padding: const EdgeInsets.all(12),
                        child: Image.asset(
                          msg.picture!.asset,
                          key: const ValueKey('teacher-local-picture'),
                          fit: BoxFit.contain,
                          semanticLabel: msg.picture!.semanticLabel,
                          errorBuilder: (_, __, ___) => Center(
                            child: Text(
                                'Das Lernbild kann gerade nicht geladen werden: '
                                '${msg.picture!.label}.',
                                style: const TextStyle(color: Colors.white)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: widget.topic.gradient),
              shape: BoxShape.circle,
            ),
            child: const Padding(
              padding: EdgeInsets.all(4),
              child: Center(child: Text("🦊", style: TextStyle(fontSize: 22))),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xE60B2A55),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
              ),
              border: Border.all(color: LumoVisualTokens.cyan.withOpacity(.28)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                return AnimatedBuilder(
                  animation: _lumoPulseCtrl,
                  builder: (_, __) {
                    final v = ((_lumoPulseCtrl.value * 3 - i) % 1).abs();
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color:
                            widget.topic.gradient[0].withOpacity(0.4 + v * 0.6),
                        shape: BoxShape.circle,
                      ),
                    );
                  },
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _quickQuestions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => Center(
          child: Semantics(
            button: true,
            label: _quickQuestions[i],
            child: InkWell(
              onTap:
                  _active && !_loading ? () => _ask(_quickQuestions[i]) : null,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                alignment: Alignment.center,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xD90B2A55),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: widget.topic.gradient[0].withOpacity(0.4),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  _quickQuestions[i],
                  style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: LumoVisualTokens.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInput() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xF0061839),
        border: const Border(top: BorderSide(color: Color(0x4437D2FD))),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 12,
            offset: const Offset(0, -2),
          )
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xD90B2A55),
                  borderRadius: BorderRadius.circular(24),
                  border:
                      Border.all(color: LumoVisualTokens.cyan.withOpacity(.28)),
                ),
                child: TextField(
                  controller: _controller,
                  focusNode: _questionFocus,
                  enabled: !_loading && _active,
                  textInputAction: TextInputAction.send,
                  onSubmitted: _ask,
                  decoration: const InputDecoration(
                    hintText: 'Frag Lumo etwas...',
                    hintStyle: TextStyle(
                        fontFamily: 'Nunito',
                        color: LumoVisualTokens.muted,
                        fontWeight: FontWeight.w600),
                    border: InputBorder.none,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  ),
                  style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontSize: 15,
                      color: LumoVisualTokens.white,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Semantics(
              button: true,
              label: 'Frage senden',
              enabled: !_loading && _active,
              child: InkWell(
                onTap:
                    _loading || !_active ? null : () => _ask(_controller.text),
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _loading
                          ? [Colors.grey.shade300, Colors.grey.shade400]
                          : widget.topic.gradient,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: _loading
                        ? null
                        : [
                            BoxShadow(
                              color: widget.topic.gradient[0].withOpacity(0.4),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                  ),
                  child: Icon(
                    _loading ? Icons.hourglass_top_rounded : Icons.send_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  _ChatMessage(
      {required this.text,
      required this.isLumo,
      this.isError = false,
      this.isCloudOffline = false,
      this.picture});
  final String text;
  final bool isLumo;
  final bool isError;

  /// Wenn true: rendert als LumoEmptyErrorState.cloud() statt Bubble.
  /// Wird gesetzt wenn _buildLocalFallback genutzt wurde.
  final bool isCloudOffline;

  /// Ein vorhandenes, lokal mitgeliefertes Lernbild.
  /// Heinz' Bildgenerator-Feature: nur kindersichere Inhalte.
  final LocalTeacherPicture? picture;
}
