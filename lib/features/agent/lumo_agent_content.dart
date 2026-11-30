import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_state.dart';
import '../../app/app_theme.dart';
import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/design/lumo_design_system.dart';
import '../../widgets/fox/lumo_baby_conversation_avatar.dart';
import '../../core/lumo_ai_proxy_client.dart';
import '../../core/lumo_speech_listener.dart';
import '../../core/lumo_voice.dart';
import '../../core/lumo_context_engine.dart';
import '../../core/lumo_conversation_controller.dart';

class LumoAgentContent extends StatefulWidget {
  const LumoAgentContent(
      {super.key,
      required this.appState,
      required this.onSection,
      this.proxy = const LumoAiProxyClient()});

  final LumoAppState appState;
  final ValueChanged<LumoSection> onSection;
  final LumoAiProxyClient proxy;

  @override
  State<LumoAgentContent> createState() => _LumoAgentContentState();
}

class _LumoAgentContentState extends State<LumoAgentContent>
    with WidgetsBindingObserver {
  final TextEditingController _controller = TextEditingController();
  late final LumoAiProxyClient _proxy = widget.proxy;
  late final LumoContextEngine _contextEngine;
  late final LumoConversationController _conversation;
  late final LumoSpeechListener _speech;

  bool _loading = false;
  bool _speechReady = false;
  bool _speechListening = false;
  bool _speechInitStarted = false;
  // Explicit, view-local opt-in. Never persisted and never opened on resume.
  bool _continuousConversation = false;
  String _answer =
      'Ich bin Lumo. Frag mich etwas zu Mathe, Deutsch, Lesen, Englisch, Sachunterricht, Natur oder einer Geschichte.';
  String _source = 'local_ready';
  String _liveSpeech = '';
  String? _speechLocale;
  String? _speechError;
  bool _blocked = false;
  bool _verifiedCloudReply = false;
  bool _foreground = true;
  bool _attached = true;
  ModalRoute<dynamic>? _route;
  int _questionGeneration = 0;
  int? _microphoneVoiceRevision;
  String _displayScope = '';

  bool get _canInteract =>
      mounted && _attached && _foreground && (_route?.isCurrent ?? true);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // The controller stops the speaker once, before microphone preparation.
    // The listener checks that lease instead of issuing a later global stop.
    _speech = LumoSpeechListener(stopPlayback: _checkListeningOwner);
    _contextEngine = LumoContextEngine(widget.appState);
    _conversation = LumoConversationController(_contextEngine,
        proxy: _proxy, onInterrupt: _cancelListening);
    _displayScope = _contextEngine.conversationScope;
    _contextEngine.addListener(_situationChanged);
    _speech.addListener(_speechChanged);
    // Render-Warmup: Wenn KI freigegeben ist, Server bereits beim
    // Öffnen anstoßen. Dann ist der erste Chat warm und Heinz
    // sieht keinen 30s-Cold-Start.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _proxy.warmup(widget.appState.state.settings);
      // Microphone permissions are requested only after the child taps it.
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Cancellation can notify while the element is being deactivated. Keep
    // the route reference without looking up ancestors from that callback.
    _route = ModalRoute.of(context);
  }

  @override
  void deactivate() {
    _attached = false;
    _questionGeneration++;
    _continuousConversation = false;
    _cancelListening();
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _attached = true;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _questionGeneration++;
    _contextEngine.removeListener(_situationChanged);
    _speech.removeListener(_speechChanged);
    _conversation.dispose();
    _contextEngine.dispose();
    _speech.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) {
      _continuousConversation = false;
      _questionGeneration++;
      _conversation.pause();
      _cancelListening();
      if (mounted) {
        setState(() {
          _speechListening = false;
          _loading = false;
        });
      }
    } else {
      _conversation.resume();
    }
  }

  void _situationChanged() {
    if (_conversation.handlingCurrentLessonAction) return;
    _continuousConversation = false;
    final changedTask = _displayScope != _contextEngine.conversationScope;
    _displayScope = _contextEngine.conversationScope;
    _questionGeneration++;
    _cancelListening();
    if (changedTask) _controller.clear();
    if (mounted) {
      setState(() {
        _loading = false;
        _speechListening = false;
        if (changedTask) {
          _answer =
              'Wir sind bei einer neuen Aufgabe. Was möchtest du dazu wissen?';
        }
        _verifiedCloudReply = false;
      });
    }
  }

  Future<void> _ensureSpeechReady() async {
    if (_speechReady || _speechInitStarted) return;
    _speechInitStarted = true;
    try {
      final available = await _speech.initialize();

      if (!available) {
        if (!mounted) return;
        setState(() {
          _speechReady = false;
          _speechError = _speech.error ??
              'Die lokale Spracherkennung ist nicht verfügbar. Du kannst Lumo tippen.';
        });
        return;
      }

      final bestLocale = _speech.bestLocaleId;
      if (!mounted) return;
      setState(() {
        _speechReady = true;
        _speechLocale = bestLocale;
        _speechError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _speechReady = false;
        _speechError = 'Mikrofon konnte nicht gestartet werden: $e';
      });
    } finally {
      _speechInitStarted = false;
    }
  }

  void _speechChanged() {
    if (!_canInteract) return;
    _conversation.listening(_speech.listening);
    setState(() {
      _speechListening = _speech.listening;
      _speechError = _speech.error;
      if (_speech.error != null) _continuousConversation = false;
    });
  }

  void _endContinuous() {
    if (_continuousConversation && mounted) {
      setState(() => _continuousConversation = false);
    }
  }

  Future<void> _toggleContinuous() async {
    if (!_canInteract) return;
    if (_continuousConversation) {
      _stopConversation();
      return;
    }
    final settings = widget.appState.state.settings;
    if (_contextEngine.isAssessment ||
        !settings.microphoneEnabled ||
        !settings.voiceEnabled ||
        _speechListening ||
        _speech.starting ||
        _speech.awaitingFinalResult) return;
    setState(() => _continuousConversation = true);
    await _startVoiceQuestion();
  }

  Future<void> _startVoiceQuestion() async {
    if (_speechListening ||
        _speech.starting ||
        _speech.awaitingFinalResult ||
        !_canInteract) return;
    final generation = ++_questionGeneration;
    final preparing = _conversation.prepareListening();
    final voiceRevision = LumoVoice.instance.requestRevision;
    _microphoneVoiceRevision = voiceRevision;
    // Preparation belongs to this tap, even if a pause is followed by resume.
    bool isCurrent() =>
        _canInteract &&
        generation == _questionGeneration &&
        _microphoneVoiceRevision == voiceRevision &&
        LumoVoice.instance.requestRevision == voiceRevision;
    setState(() => _loading = false);
    await widget.appState.ensureSettingsLoaded();
    if (!isCurrent()) return;
    final settings = widget.appState.state.settings;
    if (!settings.microphoneEnabled) {
      _endContinuous();
      setState(
          () => _speechError = 'Mikrofon ist im Elternbereich ausgeschaltet.');
      return;
    }

    if (!await preparing || !isCurrent()) {
      if (mounted && generation == _questionGeneration) _endContinuous();
      return;
    }
    await _ensureSpeechReady();
    if (!isCurrent() ||
        !_speechReady ||
        !widget.appState.state.settings.microphoneEnabled) {
      if (mounted && generation == _questionGeneration) _endContinuous();
      return;
    }

    setState(() {
      _liveSpeech = '';
      _speechError = null;
      _speechListening = true;
    });

    try {
      await _speech.startListening(
        onResult: (recognized) {
          if (!isCurrent()) return;
          final words = recognized.trim();
          setState(() {
            _liveSpeech = words;
            if (words.isNotEmpty) _controller.text = words;
          });
        },
        onFinalResult: (words) {
          if (isCurrent()) unawaited(_finishVoiceQuestion(words));
        },
        // Silence or an incomplete transcript never triggers an endless
        // automatic recording loop. A fresh explicit tap is required.
        onNoMatch: () {
          if (isCurrent()) _endContinuous();
        },
      );
    } catch (e) {
      if (!isCurrent()) return;
      setState(() {
        _speechListening = false;
        _speechError = 'Sprachaufnahme konnte nicht starten: $e';
        _continuousConversation = false;
      });
    }
  }

  void _cancelListening() {
    _microphoneVoiceRevision = null;
    unawaited(_speech.cancel());
  }

  Future<void> _checkListeningOwner() async {
    if (!_canInteract ||
        _microphoneVoiceRevision == null ||
        _microphoneVoiceRevision != LumoVoice.instance.requestRevision) {
      await _speech.cancel();
    }
  }

  Future<void> _finishVoiceQuestion(String words) async {
    final generation = _questionGeneration;
    final voiceRevision = _microphoneVoiceRevision;
    await _speech.cancel();
    if (!_canInteract ||
        generation != _questionGeneration ||
        voiceRevision == null ||
        _microphoneVoiceRevision != voiceRevision ||
        LumoVoice.instance.requestRevision != voiceRevision) {
      return;
    }
    setState(() => _speechListening = false);
    await _ask(words, true);
  }

  Future<void> _stopVoiceQuestion() async {
    final generation = _questionGeneration;
    try {
      await _speech.stopListening();
    } catch (_) {}
    if (!_canInteract || generation != _questionGeneration) return;
    setState(() => _speechListening = false);
    // The recognizer's one final callback sends the recognized text. Sending
    // it again here could create two turns from a single microphone tap.
  }

  Future<void> _ask([String? raw, bool fromMicrophone = false]) async {
    final question = (raw ?? _controller.text).trim();
    if (question.isEmpty || !_canInteract) return;
    if (!fromMicrophone) _endContinuous();
    final generation = ++_questionGeneration;
    final scope = _contextEngine.conversationScope;
    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      _loading = true;
      _blocked = false;
      _answer = 'Ich denke kurz nach ...';
    });

    final response = await _conversation.ask(question);
    if (!_canInteract || generation != _questionGeneration) return;
    if (response.source == 'cancelled') {
      setState(() {
        _loading = false;
        _continuousConversation = false;
      });
      return;
    }
    _controller.clear();
    setState(() {
      _answer = response.reply;
      _source = response.source;
      _verifiedCloudReply = response.isCloudAnswer;
      _blocked = response.blocked;
      _loading = false;
      _liveSpeech = '';
    });
    final mayContinue = fromMicrophone &&
        _continuousConversation &&
        !response.blocked &&
        !_contextEngine.isAssessment &&
        response.source != 'local_stopped' &&
        response.source != 'local_try_myself' &&
        response.source != 'local_assessment_no_help';
    if (!mayContinue) _endContinuous();
    final playback = _applyReply(response.reply, blocked: response.blocked);
    if (!mayContinue) {
      unawaited(playback.then<void>((_) {}));
      return;
    }
    // Only the exact owned, completed audio response can reopen the mic.
    // A stale/failed/silent response, another speaker, changed task, parent
    // permission, background, or Stop must never start a new capture.
    final completed = await playback;
    if (!_canInteract ||
        generation != _questionGeneration ||
        scope != _contextEngine.conversationScope ||
        !_continuousConversation) return;
    final settings = widget.appState.state.settings;
    if (!completed ||
        !_conversation.responseMaySpeak ||
        !settings.microphoneEnabled ||
        !settings.voiceEnabled ||
        _contextEngine.isAssessment) {
      _endContinuous();
      return;
    }
    await _startVoiceQuestion();
  }

  Future<bool> _applyReply(String reply, {required bool blocked}) async {
    widget.appState.update(widget.appState.state.copyWith(
      lumoMessage: reply,
      mood: blocked ? LumoMood.comfort : LumoMood.greet,
    ));
    if (_conversation.responseMaySpeak &&
        widget.appState.state.settings.voiceEnabled) {
      try {
        return await _conversation.speakCompleted(reply,
            style: blocked ? VoiceStyle.comfort : VoiceStyle.explain);
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  void _quickAsk(String text) => _ask(text);

  void _stopConversation() {
    if (!_canInteract) return;
    _questionGeneration++;
    _conversation.interrupt();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _continuousConversation = false;
      _speechListening = false;
      _liveSpeech = '';
      _answer = 'Ich habe aufgehört. Du kannst in Ruhe weitermachen.';
      _source = 'local_stopped';
      _verifiedCloudReply = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.appState.state.settings;
    final proxyReady = _proxy.isConfigured(settings) && _verifiedCloudReply;
    return LumoSceneBackground(
        scene: LumoScene.learning,
        dimmed: true,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _AgentHeader(
                        proxyReady: proxyReady,
                        enabled: _proxy.isConfigured(settings),
                        reduceMotion:
                            settings.reduceAnimations || settings.calmMode,
                        conversation: _conversation,
                        listening: _speechListening,
                        thinking: _loading,
                        blocked: _blocked,
                        onGreet: _source == 'local_ready' &&
                                _contextEngine.task == null &&
                                !_contextEngine.isAssessment &&
                                !_loading &&
                                !_speechListening
                            ? () => _ask('Hallo Lumo!')
                            : null,
                        onSettings: () =>
                            widget.onSection(LumoSection.settings)),
                    const SizedBox(height: 16),
                    if (_contextEngine.task != null)
                      LumoGlassCard(
                        key: const ValueKey('lumo-conversation-current-task'),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Deine Aufgabe',
                                  style: LumoTextStyles.heading3),
                              const SizedBox(height: 8),
                              Text(_contextEngine.task!.prompt,
                                  style: LumoTextStyles.body
                                      .copyWith(color: LumoVisualTokens.white)),
                              const SizedBox(height: 6),
                              const Text(
                                  'Frag nach, wiederhole einen Schritt oder ändere '
                                  'deinen Antwortvorschlag.',
                                  style:
                                      TextStyle(color: LumoVisualTokens.muted)),
                            ]),
                      )
                    else
                      _SafetyFrame(proxyReady: proxyReady),
                    const SizedBox(height: 16),
                    _AnswerBubble(
                      answer: _answer,
                      loading: _loading,
                      blocked: _blocked,
                      source: _source,
                      canSpeak: _conversation.responseMaySpeak,
                      onSpeak: () => _conversation.speak(_answer,
                          style: _blocked
                              ? VoiceStyle.comfort
                              : VoiceStyle.explain),
                      onStop: _stopConversation,
                    ),
                    const SizedBox(height: 16),
                    _QuestionInput(
                      controller: _controller,
                      loading: _loading,
                      microphoneEnabled: settings.microphoneEnabled,
                      speechReady: _speechReady,
                      listening: _speechListening,
                      liveSpeech: _liveSpeech,
                      speechLocale: _speechLocale,
                      speechError: _speechError,
                      onAsk: _ask,
                      onMic: _startVoiceQuestion,
                      onStopMic: _stopVoiceQuestion,
                    ),
                    if (!_contextEngine.isAssessment) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        key: const ValueKey('lumo-continuous-conversation'),
                        onPressed: _continuousConversation ||
                                (settings.microphoneEnabled &&
                                    settings.voiceEnabled &&
                                    !_speechListening)
                            ? _toggleContinuous
                            : null,
                        style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 48)),
                        icon: Icon(_continuousConversation
                            ? Icons.stop_circle_outlined
                            : Icons.record_voice_over_rounded),
                        label: Text(_continuousConversation
                            ? 'Gespräch beenden'
                            : 'Freisprechen starten'),
                      ),
                      Text(
                        _continuousConversation
                            ? 'Lumo hört nach seiner Antwort wieder zu. Stopp beendet das Gespräch.'
                            : 'Lumo und du sprechen abwechselnd. Das Mikrofon ist nur beim Zuhören aktiv.',
                        style: LumoTextStyles.caption
                            .copyWith(color: LumoVisualTokens.muted),
                      ),
                    ],
                    const SizedBox(height: 14),
                    if (_contextEngine.task != null)
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        _QuickChip(
                            label: 'Erklären',
                            onTap: () =>
                                _quickAsk('Erklär mir diesen Schritt.')),
                        _QuickChip(
                            label: 'Noch einmal',
                            onTap: () => _quickAsk('Bitte wiederholen.')),
                        _QuickChip(
                            label: 'Langsamer',
                            onTap: () =>
                                _quickAsk('Bitte langsamer erklären.')),
                        _QuickChip(
                            label: 'Hinweis',
                            onTap: () => _quickAsk('Gib mir einen Hinweis.')),
                      ])
                    else
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        _QuickChip(
                            label: '🧮 Mathehilfe',
                            onTap: () => _quickAsk(
                                'Erklär mir 7 plus 5 in kleinen Schritten, bitte mit Beispiel.')),
                        _QuickChip(
                            label: '📖 Deutschhilfe',
                            onTap: () => _quickAsk(
                                'Hilf mir bei einem deutschen Satz und erklär ihn kurz.')),
                        _QuickChip(
                            label: '🦊 Lies mit mir',
                            onTap: () => _quickAsk(
                                'Erzähl mir eine kurze Geschichte zum Lesen, mit drei Sätzen.')),
                        _QuickChip(
                            label: '🐝 Tiere',
                            onTap: () => _quickAsk(
                                'Erzähl mir etwas Kurzes über ein interessantes Tier, kindgerecht.')),
                        _QuickChip(
                            label: '🌍 Sachunterricht',
                            onTap: () => _quickAsk(
                                'Erzähl mir eine spannende Sache aus dem Sachunterricht.')),
                        _QuickChip(
                            label: '🎈 Englisch',
                            onTap: () => _quickAsk(
                                'Übe mit mir drei einfache englische Wörter und übersetze sie.')),
                        _QuickChip(
                            label: '😊 Witz erzählen',
                            onTap: () => _quickAsk(
                                'Erzähl mir bitte einen kindgerechten Witz.')),
                        _QuickChip(
                            label: '💡 Lerntipp',
                            onTap: () => _quickAsk(
                                'Gib mir einen kleinen Lerntipp für heute.')),
                      ]),
                  ]),
            ),
          ),
        ));
  }
}

class _AgentHeader extends StatelessWidget {
  const _AgentHeader(
      {required this.proxyReady,
      required this.enabled,
      required this.reduceMotion,
      required this.conversation,
      required this.listening,
      required this.thinking,
      required this.blocked,
      required this.onGreet,
      required this.onSettings});

  final bool proxyReady;
  final bool enabled;
  final bool reduceMotion;
  final LumoConversationController conversation;
  final bool listening, thinking, blocked;
  final VoidCallback? onGreet;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final helpStatus = proxyReady
        ? 'Antwort mit Online-Hilfe'
        : enabled
            ? 'Online-Hilfe erlaubt'
            : 'Lumo hilft lokal';
    return LumoGlassCard(
      key: const ValueKey('lumo-agent-hologlass-hero'),
      child: LayoutBuilder(builder: (context, bounds) {
        final compact = bounds.maxWidth < 460;
        final narrow = bounds.maxWidth < 340;
        final fox = LumoBabyConversationAvatar(
          conversation: conversation,
          listening: listening,
          thinking: thinking,
          blocked: blocked,
          size: compact ? 152 : 190,
          reducedMotion: reduceMotion,
        );
        final intro = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('DEIN LERNBEGLEITER',
                style: TextStyle(
                    color: LumoVisualTokens.cyanBright,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                    fontSize: 11)),
            const SizedBox(height: 6),
            const Text('Hallo, ich bin Lumo!',
                key: ValueKey('lumo-agent-title'),
                style: TextStyle(
                    color: LumoVisualTokens.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    height: 1.13)),
            const SizedBox(height: 8),
            const Text('Wir entdecken es zusammen.',
                style: TextStyle(
                    color: LumoVisualTokens.muted, height: 1.38, fontSize: 14)),
            const SizedBox(height: 10),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(
                proxyReady
                    ? Icons.cloud_done_rounded
                    : enabled
                        ? Icons.cloud_outlined
                        : Icons.offline_bolt_outlined,
                color: LumoVisualTokens.cyanBright,
                size: 16,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(helpStatus,
                    key: const ValueKey('lumo-agent-help-status'),
                    style: const TextStyle(
                        color: LumoVisualTokens.cyanBright,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.3)),
              ),
            ]),
            if (onGreet != null)
              TextButton.icon(
                key: const ValueKey('baby-lumo-greeting'),
                onPressed: onGreet,
                style: TextButton.styleFrom(
                  foregroundColor: LumoVisualTokens.cyanBright,
                  minimumSize: const Size(48, 48),
                ),
                icon: const Icon(Icons.waving_hand_rounded),
                label: const Text('Hallo, Lumo!'),
              ),
          ],
        );
        final parents = OutlinedButton.icon(
          key: const ValueKey('lumo-agent-parents'),
          onPressed: onSettings,
          icon: const Icon(Icons.lock_rounded, size: 18),
          label: const Text('Eltern'),
          style: OutlinedButton.styleFrom(
              foregroundColor: LumoVisualTokens.white,
              side: const BorderSide(color: LumoVisualTokens.cyanBright),
              minimumSize: const Size(90, 48)),
        );
        if (compact) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (narrow) ...[
                  Center(child: fox),
                  const SizedBox(height: 8),
                  intro,
                ] else
                  Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                    SizedBox(width: 152, child: fox),
                    const SizedBox(width: 8),
                    Expanded(child: intro),
                  ]),
                const SizedBox(height: 10),
                Align(alignment: Alignment.centerRight, child: parents),
              ]);
        }
        return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          SizedBox(width: 190, child: fox),
          const SizedBox(width: 14),
          Expanded(child: intro),
          const SizedBox(width: 12),
          parents,
        ]);
      }),
    );
  }
}

class _SafetyFrame extends StatelessWidget {
  const _SafetyFrame({required this.proxyReady});

  final bool proxyReady;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: lumoCard(color: LumoVisualTokens.navigation),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(32),
        clipBehavior: Clip.antiAlias,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            key: const ValueKey('lumo-agent-parent-details'),
            tilePadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            iconColor: LumoVisualTokens.cyanBright,
            collapsedIconColor: LumoVisualTokens.cyanBright,
            leading: const Icon(Icons.info_outline_rounded,
                color: LumoVisualTokens.cyanBright),
            title: Text('Hinweise für Eltern',
                style: LumoTextStyles.body.copyWith(
                    color: LumoVisualTokens.white,
                    fontWeight: FontWeight.w700)),
            children: [
              Text(
                '${proxyReady ? 'Die letzte Antwort kam mit Online-Hilfe. ' : ''}'
                'Lumo verwendet Filter für kindgerechte Lern- und Alltagsthemen. '
                'Antworten können Fehler enthalten. Bei Unsicherheit gemeinsam nachprüfen. '
                'Online-Hilfe, Stimme und Mikrofon lassen sich über „Eltern“ steuern.',
                style: LumoTextStyles.body
                    .copyWith(color: LumoVisualTokens.muted, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnswerBubble extends StatelessWidget {
  const _AnswerBubble({
    required this.answer,
    required this.loading,
    required this.blocked,
    required this.source,
    required this.onSpeak,
    required this.onStop,
    required this.canSpeak,
  });

  final String answer;
  final bool loading;
  final bool blocked;
  final String source;
  final VoidCallback onSpeak;
  final VoidCallback onStop;
  final bool canSpeak;

  String get _friendlySource {
    switch (source) {
      case 'proxy':
      case 'openai_proxy':
        return 'ChatGPT über Lumo-Proxy';
      case 'local_ready':
        return 'Lumo (bereit)';
      case 'local_companion':
        return 'Lumo (lokal)';
      case 'proxy_timeout':
        return 'Lumo (Server schlief)';
      case 'proxy_error':
        return 'Lumo (Server-Fehler)';
      case 'local_policy':
        return 'Lumo (Schutzfilter)';
      default:
        // Niemals interne Codes anzeigen - immer kindgerechter Fallback.
        return 'Lumo';
    }
  }

  @override
  Widget build(BuildContext context) {
    final showAnswer = answer.trim().isNotEmpty;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: lumoCard(
        gradient: LinearGradient(
          colors: blocked
              ? [LumoVisualTokens.navigation, LumoVisualTokens.glass]
              : [LumoVisualTokens.glass, LumoVisualTokens.navigation],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(blocked ? Icons.front_hand_rounded : Icons.chat_bubble_rounded,
              color: blocked
                  ? LumoVisualTokens.gold
                  : LumoVisualTokens.cyanBright),
          const SizedBox(width: 8),
          Expanded(
              child: Text(loading ? 'Lumo denkt nach …' : 'Lumo antwortet',
                  style: LumoTextStyles.heading3
                      .copyWith(color: LumoVisualTokens.white))),
          if (loading)
            const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: LumoVisualTokens.cyanBright)),
        ]),
        const SizedBox(height: 10),
        if (showAnswer) ...[
          Text(answer,
              style: LumoTextStyles.body.copyWith(
                  color: LumoVisualTokens.white,
                  fontWeight: FontWeight.w800,
                  height: 1.35)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(_friendlySource,
                  style: LumoTextStyles.caption
                      .copyWith(color: LumoVisualTokens.muted)),
              OutlinedButton.icon(
                onPressed: loading || !canSpeak ? null : onSpeak,
                style:
                    OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                icon: const Icon(Icons.volume_up_rounded, size: 18),
                label: const Text('Vorlesen'),
              ),
              OutlinedButton.icon(
                key: const ValueKey('lumo-conversation-stop'),
                onPressed: onStop,
                style:
                    OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
                icon: const Icon(Icons.stop_circle_rounded, size: 18),
                label: const Text('Stopp'),
              ),
            ],
          ),
        ] else
          Text(
            loading
                ? 'Ich überlege gerade. Das dauert nicht lange.'
                : 'Stell mir gerne eine Frage. Wir bleiben bei Schul-, Lern- und Kinderthemen.',
            style: LumoTextStyles.body.copyWith(
                color: LumoVisualTokens.muted,
                fontWeight: FontWeight.w700,
                height: 1.35),
          ),
      ]),
    );
  }
}

class _QuestionInput extends StatelessWidget {
  const _QuestionInput({
    required this.controller,
    required this.loading,
    required this.microphoneEnabled,
    required this.speechReady,
    required this.listening,
    required this.liveSpeech,
    required this.speechLocale,
    required this.speechError,
    required this.onAsk,
    required this.onMic,
    required this.onStopMic,
  });

  final TextEditingController controller;
  final bool loading;
  final bool microphoneEnabled;
  final bool speechReady;
  final bool listening;
  final String liveSpeech;
  final String? speechLocale;
  final String? speechError;
  final ValueChanged<String?> onAsk;
  final VoidCallback onMic;
  final VoidCallback onStopMic;

  @override
  Widget build(BuildContext context) {
    final micLabel = listening
        ? 'Zuhören …'
        : loading
            ? 'Unterbrechen'
            : 'Sprechen';
    final micIcon = listening ? Icons.graphic_eq_rounded : Icons.mic_rounded;
    final statusText = listening
        ? (liveSpeech.trim().isEmpty
            ? 'Sprich jetzt. Lumo sendet die Frage automatisch.'
            : 'Erkannt: $liveSpeech')
        : microphoneEnabled
            ? 'Spracherkennung: ${speechReady ? (speechLocale ?? 'Deutsch') : 'nach Tippen auf Sprechen'}'
            : 'Mikrofon ist im Elternbereich ausgeschaltet.';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: lumoCard(color: LumoVisualTokens.glass),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LayoutBuilder(builder: (context, bounds) {
          final small = bounds.maxWidth < 360;
          final field = TextField(
            key: const ValueKey('lumo-agent-question-field'),
            controller: controller,
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.send,
            style: const TextStyle(color: LumoVisualTokens.white),
            onSubmitted: (value) => onAsk(value),
            decoration: const InputDecoration(
              labelText: 'Frag Lumo',
              hintText: 'Zum Beispiel: Erklär mir 12 minus 5.',
              labelStyle: TextStyle(color: LumoVisualTokens.cyanBright),
              hintStyle: TextStyle(color: LumoVisualTokens.muted),
              filled: true,
              fillColor: LumoVisualTokens.navigation,
              border: OutlineInputBorder(),
            ),
          );
          final send = FilledButton.icon(
            key: const ValueKey('lumo-agent-send'),
            onPressed: () => onAsk(controller.text),
            icon: const Icon(Icons.send_rounded),
            label: Text(loading ? 'Neu fragen' : 'Senden'),
            style: FilledButton.styleFrom(
                backgroundColor: LumoVisualTokens.cyanBright,
                foregroundColor: LumoVisualTokens.navigation,
                minimumSize: const Size(116, 48)),
          );
          return small
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [field, const SizedBox(height: 10), send])
              : Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(child: field),
                  const SizedBox(width: 10),
                  send,
                ]);
        }),
        const SizedBox(height: 10),
        Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                key: const ValueKey('lumo-conversation-microphone'),
                onPressed:
                    !microphoneEnabled ? null : (listening ? onStopMic : onMic),
                icon: Icon(micIcon),
                label: Text(micLabel),
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              ),
              Text(statusText,
                  style: LumoTextStyles.caption.copyWith(
                      color: listening
                          ? LumoVisualTokens.gold
                          : LumoVisualTokens.muted,
                      fontWeight: FontWeight.w800)),
            ]),
        if (speechError != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: LumoVisualTokens.navigation,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: LumoVisualTokens.gold, width: 1.0),
            ),
            child: Row(
              children: [
                const Text('🎤', style: TextStyle(fontSize: 14)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    speechError!,
                    style: LumoTextStyles.caption.copyWith(
                      color: LumoVisualTokens.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ]),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: ActionChip(
          materialTapTargetSize: MaterialTapTargetSize.padded,
          label: Text(label,
              style: const TextStyle(color: LumoVisualTokens.white)),
          avatar: const Icon(Icons.auto_awesome_rounded,
              size: 18, color: LumoVisualTokens.cyanBright),
          backgroundColor: LumoVisualTokens.glassRow,
          side: const BorderSide(color: LumoVisualTokens.cyan),
          onPressed: onTap,
        ));
  }
}
