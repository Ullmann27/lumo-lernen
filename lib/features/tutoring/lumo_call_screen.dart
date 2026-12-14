import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../../app/app_theme.dart';
import '../../theme/lumo_visual_tokens.dart';

import '../../app/app_state.dart';
import '../../core/lumo_voice.dart';
import '../../core/parent_lock.dart';
import '../../core/lumo_sulafat_client.dart';
import '../../core/lumo_speech_listener.dart';
import '../../core/lumo_voice_clips.dart';
import '../../domain/tutoring/lumo_call/board/lumo_board_scene.dart';
import '../../domain/tutoring/lumo_call/board/lumo_board_schema.dart';
import '../../domain/tutoring/lumo_call/board/lumo_board_tutor.dart';
import '../../domain/tutoring/tafel/lumo_tafel_routing.dart';
import '../../domain/tutoring/lumo_call/lumo_call_dialogue.dart';
import '../../domain/tutoring/lumo_call/lumo_call_lesson.dart';
import '../../domain/tutoring/lumo_call/lumo_call_parent_policy.dart';
import '../../domain/tutoring/lumo_call/lumo_call_safety.dart';
import '../../domain/tutoring/lumo_call/lumo_call_server_session.dart';
import '../../domain/tutoring/lumo_call/lumo_call_session.dart';
import '../../domain/tutoring/lumo_call/lumo_call_syllable_trial.dart';
import '../../widgets/baby_tutor/lesson_presenter.dart';
import '../../widgets/baby_tutor/lumo_board_pointing.dart';
import '../../widgets/parent_lock_dialog.dart';
import '../../widgets/holo/lumo_holo.dart';
import 'lumo_call_board_view.dart';
import 'lumo_call_internal_premium.dart';
import 'lumo_call_trace_coach.dart';
import 'lumo_trace_lesson_page.dart';
import 'lumo_call_parent_sheet.dart';
import 'lumo_call_offline_preview.dart';

/// Einstieg „LUMO anrufen“. Mindestens 48 × 48 dp, verdeckt keine Aufgabe.
class LumoCallButton extends StatelessWidget {
  const LumoCallButton({
    super.key,
    required this.appState,
    this.task,
    this.compact = true,
    this.captureSyllableTask,
    this.adultSyllableVerifier,
    this.voice,
  });

  final LumoAppState appState;

  /// Aufgabe, die LUMO übernehmen soll, z. B. „7 plus 5“.
  final String? task;
  final bool compact;
  final LumoCallSyllableTask? Function()? captureSyllableTask;
  final LumoCallSyllableVerifier? adultSyllableVerifier;

  final LumoVoice? voice;

  void _open(BuildContext context) {
    final checkedTask =
        adultSyllableVerifier == null ? null : captureSyllableTask?.call();
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => LumoCallScreen(
          appState: appState,
          task: task,
          syllableTask: checkedTask,
          adultSyllableVerifier: adultSyllableVerifier,
          voice: voice,
        ),
      ),
    );
  }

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
    this.speechListener,
    this.repository,
    this.syllableTask,
    this.adultSyllableVerifier,
    this.readVerifiedMinutes,
    this.internalPremium,
    this.internalAiRequestForTest,
    this.serverSession,
    this.localPreviewCall,
  });

  final LumoAppState appState;
  final String? task;
  final LumoVoice? voice;
  final LumoSpeechListener? speechListener;
  final LumoCallPolicyRepository? repository;
  final LumoCallSyllableTask? syllableTask;
  final LumoCallSyllableVerifier? adultSyllableVerifier;

  /// Authenticated purchase-service seam. No local label, balance or parent
  /// setting can create entitlement. The release has no provider until
  /// receipt verification and server-authoritative metering are connected.
  final Future<Duration?> Function(String profileId)? readVerifiedMinutes;
  final LumoCallInternalPremium? internalPremium;

  /// Serverseitige Sitzung (Bot 2): Reservierung, sekundengenaue Buchung und
  /// harter Stopp bei 0 entscheidet der Server. Ohne Anbindung (Standard)
  /// bleibt der bisherige Ablauf unverändert. Solange der Kinder-
  /// Cloudbetrieb aus ist, lehnt der Server `audience: child` ab.
  final LumoCallServerSession Function()? serverSession;

  @visibleForTesting
  final LumoCallInternalAiRequest Function()? internalAiRequestForTest;

  /// Lokaler Anruf des Vorschau-Pakets; `null` folgt dem Bau-Schalter
  /// [lumoCallLocalPreviewBuild].
  final bool? localPreviewCall;

  @override
  State<LumoCallScreen> createState() => _LumoCallScreenState();
}

class _LumoCallScreenState extends State<LumoCallScreen>
    with WidgetsBindingObserver {
  late final _mic = widget.speechListener ?? LumoSpeechListener();
  final _session = LumoCallSession();
  final _text = TextEditingController();
  final _report = LumoCallProductionReport();
  late final _premium = _isSyllableTrial
      ? null
      : widget.internalPremium ?? LumoCallInternalPremium.forBuild();
  late final LumoCallPolicyRepository _repo = widget.repository ??
      LumoCallPolicyRepository(internalTest: _premium != null);
  // Nur wenn weder Testguthaben noch Minutenkonto noch Server verbunden sind.
  late final bool _localCall = !_isSyllableTrial &&
      _premium == null &&
      widget.readVerifiedMinutes == null &&
      widget.serverSession == null &&
      (widget.localPreviewCall ?? lumoCallLocalPreviewBuild);
  // Kein Guthaben: Die Dauer begrenzen allein die Elterngrenzen.
  static const _localCallTime = Duration(hours: 24);
  late final LumoVoice _voice = widget.voice ?? LumoVoice.instance;
  late final int _generation;
  String _student = '';

  _Stage _stage = _Stage.gate;
  LumoCallParentPolicy _policy = const LumoCallParentPolicy();
  Duration _usedBefore = Duration.zero;
  Duration _verifiedTime = Duration.zero;
  String? _accountMessage;
  String? _parentFeedback;
  String? _usageFeedback;
  String? _aiFeedback;
  String? _aiReply;
  bool _checkingAi = false;
  int _aiAttempts = 0;
  LumoCallInternalAiRequest? _aiRequest;
  Duration _elapsed = Duration.zero;
  Duration _allowance = Duration.zero;
  Timer? _timer;
  Timer? _handsFreeTimer;
  bool _handsFree = false;
  int? _spokenQuestionTicket;
  // A short quiet gap after our own audio, before opening the local mic.
  // This is not a timeout for how long the learner may take to answer.
  static const _turnHandoff = Duration(milliseconds: 450);
  LumoCallLesson? _lesson;
  LumoCallClarification? _pendingClarification;
  LumoCallTurn? _turn;
  List<String>? _traceSymbols;
  bool _tracePointerDown = false;
  LumoCallTurn? _serverTurn;
  LumoCallServerTurn? _serverAudioTurn;
  LumoSpeechCancellation? _voiceTransfer;
  LumoCallBoard _board = const LumoCallBoard.none();
  // Universelle Tafel (Bot 3): je Sitzung ein Player; die Server-Antwort
  // liefert Sprachsegmente (cue) und geprüfte boardActions.
  final LumoBoardPlayer _boardPlayer = LumoBoardPlayer();
  LumoCallTurn? _syncTurn;
  LumoBoardPlayer? _syncPlayer;
  // Tafel-Nachhilfe (offline, deterministisch): erkennt die Aufgabe aus dem
  // Chat und zeichnet sie Schritt für Schritt. Eigener Player je Aufgabe,
  // damit Server-Sequenzen und Offline-Sequenzen sich nie kreuzen.
  LumoBoardTutor? _tafelTutor;
  LumoBoardPlayer? _tafelPlayer;
  LumoCallGesture _gesture = LumoCallGesture.listen;
  // Zählt Lob-Gesten; löst nur den Lichtimpuls der Projektion aus.
  int _cheers = 0;
  String _subtitle = '';
  String? _speaking;
  String? _endReason;
  int _beat = 0;
  bool _loaded = false;
  bool _policyLoading = false;
  bool _retryAvailability = false;
  bool _checkingLivePolicy = false;
  int _foregroundEpoch = 0;
  static const _policyReadLimit = Duration(seconds: 5);
  bool _spent = false;
  LumoCallServerSession? _link;
  bool _connecting = false;
  bool _offerOffline = false;
  bool _disposing = false;

  bool get _isSyllableTrial =>
      widget.syllableTask != null && widget.adultSyllableVerifier != null;
  bool get _canAnswer =>
      !_isSyllableTrial || _session.phase == LumoCallPhase.awaitingAnswer;

  bool get _quiet =>
      widget.appState.state.settings.reduceAnimations ||
      widget.appState.state.settings.calmMode ||
      MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    _generation = widget.appState.profileGeneration;
    WidgetsBinding.instance.addObserver(this);
    widget.appState.addListener(_appChanged);
    _mic.addListener(_micChanged);
    _session.addListener(_rebuild);
    _session.addListener(_reportLinkPhase);
    unawaited(_loadPolicy());
  }

  void _micChanged() {
    if (_mic.error != null && _session.phase == LumoCallPhase.listening) {
      _session.interrupt();
    }
    _rebuild();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  /// Sichtbarer Zustand → Server (Zuhören, Nachdenken, Sprechen, Pause).
  void _reportLinkPhase() {
    final link = _link;
    if (link == null || !link.active) return;
    link.report(switch (_session.phase) {
      LumoCallPhase.listening => LumoCallLinkPhase.listening,
      LumoCallPhase.processing => LumoCallLinkPhase.thinking,
      LumoCallPhase.explaining => LumoCallLinkPhase.speaking,
      LumoCallPhase.paused => LumoCallLinkPhase.paused,
      LumoCallPhase.ended => LumoCallLinkPhase.ending,
      _ => LumoCallLinkPhase.connected,
    });
  }

  /// Verbindet die Server-Sitzung. Erst nach erfolgreicher Verbindung zählt
  /// der Server. Fehler lassen den Anruf geschlossen; die Offline-Tafel
  /// bleibt erreichbar.
  Future<bool> _connectLink() async {
    final factory = widget.serverSession;
    if (factory == null) return true;
    setState(() => _connecting = true);
    final link = factory();
    link.onEnded = (status, reason) {
      if (!mounted || _link != link) return;
      // Server meldet Ende (0 Sekunden, Netzverlust, Eltern): sofort Mikrofon
      // und Wiedergabe stoppen, freundlich verabschieden.
      _end(lumoCallEndMessage(reason), offerOffline: true, fromServer: true);
    };
    link.addListener(_rebuild);
    try {
      final status = await link.connect(
        maxSeconds: _allowedTime.inSeconds > 0 ? _allowedTime.inSeconds : null,
      );
      if (!mounted || _session.ended) {
        unawaited(link.hangUp());
        return false;
      }
      _link = link;
      _verifiedTime = status.remaining;
      return true;
    } on LumoCallServerException catch (e) {
      link.removeListener(_rebuild);
      link.dispose();
      if (mounted) {
        setState(() {
          _accountMessage = e.message;
          _retryAvailability = e.code != 'child_cloud_disabled';
          _stage = _Stage.gate;
        });
      }
      return false;
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  void _appChanged() {
    if (widget.appState.profileGeneration != _generation) {
      _end('Das Kinderprofil wurde gewechselt.');
    }
  }

  Future<void> _loadPolicy() async {
    if (_policyLoading || !mounted || _session.ended) return;
    setState(() => _policyLoading = true);
    try {
      await _readPolicy();
    } catch (_) {
      if (!mounted || _session.ended) return;
      setState(() {
        // Never keep a formerly checked allowance after an unreadable policy.
        _policy = const LumoCallParentPolicy();
        _usedBefore = Duration.zero;
        _verifiedTime = Duration.zero;
        _accountMessage =
            'Freigabe und Minuten konnten gerade nicht geprüft werden. '
            'Die kostenlose Offline-Tafel bleibt verfügbar.';
        _retryAvailability = true;
        _loaded = true;
        _stage = _Stage.gate;
      });
    } finally {
      if (mounted && !_session.ended) {
        setState(() => _policyLoading = false);
      }
    }
  }

  Future<void> _readPolicy() async {
    if (_student.isEmpty) {
      final owner = await widget.appState
          .captureLearningProfile()
          .timeout(_policyReadLimit);
      if (!mounted || _session.ended) return;
      _student = owner.studentId;
    }
    unawaited(LumoVoiceClips.ensureFreeLoaded());
    final (policy, used) = await _readLocalLimits().timeout(_policyReadLimit);
    if (!mounted || _session.ended) return;
    Duration? verified;
    String? accountMessage;
    var retryAvailability = false;
    if (_isSyllableTrial) {
      verified = const Duration(minutes: 10);
    } else {
      final verify = _premium?.balance ?? widget.readVerifiedMinutes;
      if (verify == null && _localCall) {
        verified = _localCallTime;
      } else if (verify == null) {
        accountMessage = lumoCallNoMinutesService;
      } else {
        try {
          verified = await verify(_student).timeout(_policyReadLimit);
          if (verified == null && _premium != null) {
            accountMessage = 'Im Elternbereich kannst du den Testkauf für '
                '60 Minuten simulieren. Es wird nichts verrechnet.';
          } else if (verified == null || verified.isNegative) {
            retryAvailability = true;
            accountMessage = 'Das Minutenkonto ist nicht bestätigt. '
                'Bitte später noch einmal prüfen.';
          } else if (verified == Duration.zero) {
            accountMessage = _premium != null
                ? 'Die 60 Testminuten sind aufgebraucht.'
                : 'Im bestätigten Minutenkonto sind keine '
                    'Nachhilfeminuten verfügbar.';
          }
        } catch (_) {
          retryAvailability = true;
          accountMessage =
              'Das Minutenkonto konnte gerade nicht geprüft werden. '
              'Bitte später noch einmal versuchen.';
        }
      }
    }
    if (!mounted || _session.ended) return;
    setState(() {
      _policy = policy;
      _usedBefore = used;
      _accountMessage = accountMessage;
      _retryAvailability = retryAvailability;
      _verifiedTime =
          verified == null || verified.isNegative ? Duration.zero : verified;
      _loaded = true;
      _stage = _canStart ? _Stage.menu : _Stage.gate;
    });
    final task = widget.task;
    if (_stage == _Stage.menu && _isSyllableTrial) {
      _enterCall();
      unawaited(_startSyllableTrial());
    } else if (task != null && _stage == _Stage.menu) {
      _enterCall();
      _handleText(task);
    }
  }

  Future<(LumoCallParentPolicy, Duration)> _readLocalLimits() async {
    final stored = await _repo.load(_student);
    final policy = stored.approved && !await ParentLock.instance.refresh()
        ? stored.copyWith(approved: false, micApproved: false)
        : stored;
    return (policy, await _repo.usedToday(_student));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) return;
    _foregroundEpoch++;
    if (_stage != _Stage.call || _session.ended) return;
    _handsFree = false;
    _stopVoice();
    _session.onBackground();
  }

  void _scheduleHandsFree() {
    _handsFreeTimer?.cancel();
    final ticket = _spokenQuestionTicket;
    if (!_handsFree ||
        ticket == null ||
        !_session.accepts(ticket) ||
        !_policy.micApproved ||
        _session.muted ||
        _isSyllableTrial ||
        _session.phase != LumoCallPhase.awaitingAnswer) return;
    _handsFreeTimer = Timer(_turnHandoff, () {
      if (!mounted ||
          !_handsFree ||
          !_session.accepts(ticket) ||
          _session.phase != LumoCallPhase.awaitingAnswer) return;
      unawaited(_listen(keepHandsFree: true));
    });
  }

  void _setHandsFree(bool enabled) {
    setState(() => _handsFree = enabled);
    if (enabled) {
      _scheduleHandsFree();
    } else {
      _handsFreeTimer?.cancel();
      if (_session.phase == LumoCallPhase.listening) _interrupt();
    }
  }

  Future<void> _listen({bool keepHandsFree = false}) async {
    if (_isSyllableTrial ||
        !_policy.micApproved ||
        _stage != _Stage.call ||
        _session.ended ||
        _session.phase == LumoCallPhase.paused) {
      return;
    }
    _interrupt(disarmHandsFree: !keepHandsFree);
    final ticket = _session.begin();
    var authorized = false;
    try {
      final renewed = await _repo.load(_student);
      authorized = renewed.approved &&
          renewed.micApproved &&
          await ParentLock.instance.refresh();
    } catch (_) {
      // An unavailable permission check never opens the microphone.
    }
    if (!mounted || !_session.accepts(ticket)) return;
    if (!authorized) {
      setState(() {
        _policy = _policy.copyWith(micApproved: false);
        _handsFree = false;
      });
      return;
    }
    _session.moveTo(LumoCallPhase.listening);
    void finish(String words) {
      if (!mounted || !_session.accepts(ticket)) return;
      _session.interrupt();
      final transcript = words.trim();
      // A deliberately started, finalized local microphone turn goes down
      // the same guarded route as typing, without another tap or draft echo.
      if (transcript.isNotEmpty) {
        _handleText(transcript);
      } else {
        setState(() => _handsFree = false);
      }
    }

    try {
      await _mic.startListening(
        onFinalResult: finish,
        onNoMatch: () => finish(''),
      );
      if (_mic.error != null) finish('');
    } catch (_) {
      if (mounted && _session.accepts(ticket)) {
        finish('');
        await _mic.cancel();
      }
    }
  }

  void _stopVoice() {
    _voiceTransfer?.cancel();
    _voiceTransfer = null;
    if (_aiRequest != null || _aiReply != null) _aiFeedback = null;
    _aiRequest?.close();
    _aiRequest = null;
    _aiReply = null;
    _handsFreeTimer?.cancel();
    _spokenQuestionTicket = null;
    unawaited(_mic.cancel());
    _speaking = null;
    unawaited(_voice.stop());
  }

  bool get _canStart =>
      _verifiedTime > Duration.zero && _policy.canStart(_usedBefore);

  Duration get _allowedTime {
    final parentTime = _policy.allowanceFor(_usedBefore);
    return parentTime < _verifiedTime ? parentTime : _verifiedTime;
  }

  void _startTimer() {
    _allowance = _allowedTime;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) async {
      if (_session.ended || _session.phase == LumoCallPhase.paused) return;
      _elapsed += const Duration(seconds: 1);
      // Server entscheidet: seine Restzeit begrenzt die Anzeige nach oben.
      final link = _link;
      if (link != null && link.active) {
        final serverEnd = _elapsed + link.remaining;
        if (serverEnd < _allowance) _allowance = serverEnd;
      }
      if (_elapsed >= _allowance) {
        _end('Die Zeit für heute ist um. Bis bald!', offerOffline: true);
        return;
      }
      if (_elapsed.inSeconds % 5 == 0 && !_checkingLivePolicy) {
        _checkingLivePolicy = true;
        final check = _refreshLivePolicy();
        LumoCallParentPolicy fresh;
        try {
          fresh = await check.timeout(_policyReadLimit);
        } catch (_) {
          if (mounted && !_session.ended) {
            _end(
              'Die Freigabe konnte nicht geprüft werden. Bitte erneut starten.',
            );
          }
          return;
        } finally {
          _checkingLivePolicy = false;
        }
        if (!mounted || _session.ended) return;
        final microphoneRevoked = _policy.micApproved && !fresh.micApproved;
        final adultQaRevoked = _policy.externalProcessingApproved &&
            !fresh.externalProcessingApproved &&
            (_checkingAi || _aiReply != null || _link?.audience == 'adult_synthetic');
        _policy = fresh;
        if (adultQaRevoked && _link?.audience == 'adult_synthetic') {
          _end('Die Freigabe für den Live-Test wurde beendet.', offerOffline: true);
          return;
        }
        if (adultQaRevoked ||
            (microphoneRevoked && _session.phase != LumoCallPhase.paused)) {
          _interrupt();
        }
        if (!fresh.approved) {
          _end('Die Eltern haben LUMO anrufen beendet.');
          return;
        }
        // A parent can shorten an ongoing call, but checking again must
        // never increase the time reserved when this call began.
        final refreshedAllowance = _allowedTime;
        if (refreshedAllowance < _allowance) _allowance = refreshedAllowance;
        if (_elapsed >= _allowance) {
          _end('Die Zeit für heute ist um. Bis bald!');
          return;
        }
      }
      _rebuild();
    });
  }

  Future<LumoCallParentPolicy> _refreshLivePolicy() async {
    final fresh = await _repo.load(_student);
    return await ParentLock.instance.refresh()
        ? fresh
        : fresh.copyWith(approved: false);
  }

  void _enterCall() {
    setState(() => _stage = _Stage.call);
    _startTimer();
  }

  Future<void> _begin() async {
    if (_editingPolicy ||
        _policyLoading ||
        _stage != _Stage.menu ||
        !_canStart) {
      return;
    }
    // A prior positive balance (or parents' approval) can go stale while
    // this menu is open. Do not start a timer or speak before a fresh read.
    final startEpoch = _foregroundEpoch;
    await _loadPolicy();
    if (!mounted ||
        _session.ended ||
        _stage != _Stage.menu ||
        !_canStart ||
        startEpoch != _foregroundEpoch) {
      return;
    }
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if ((lifecycle != null && lifecycle != AppLifecycleState.resumed) ||
        ModalRoute.isCurrentOf(context) == false) {
      return;
    }
    if (_connecting || !await _connectLink()) return;
    if (!mounted || _session.ended || _stage != _Stage.menu) return;
    _enterCall();
    _say([
      'Hallo! Schön, dass du da bist. Ich bin Lumo. Komm, wir entdecken zusammen etwas Neues!',
      'Ich bin eine digitale Lernfigur in der App, kein echter Anruf.',
    ], gesture: LumoCallGesture.explain);
  }

  void _end(
    String reason, {
    bool offerOffline = false,
    bool fromServer = false,
  }) {
    if (_session.ended) return;
    _timer?.cancel();
    _text.clear();
    _stopVoice();
    // Sitzungsende: keine Tafelaktion wird mehr angenommen; die Tafel bleibt
    // zum Ansehen stehen (Offline-Tafel).
    _syncTurn = null;
    _boardPlayer.endSession();
    _tafelPlayer?.endSession();
    _tafelTutor = null;
    _session.hangUp();
    final link = _link;
    if (link != null && !fromServer && link.active) {
      unawaited(link.hangUp(
        reason: reason.startsWith('Die Eltern') ? 'parent_revoked' : 'hangup',
      ));
    }
    _storeUsage();
    if (mounted) {
      setState(() {
        _stage = _Stage.ended;
        _endReason = reason;
        _speaking = null;
        _offerOffline = offerOffline || link != null;
      });
    }
  }

  void _hangUp() => _end('Aufgelegt. Bis bald!');

  void _storeUsage() {
    if (_spent || _elapsed <= Duration.zero || _student.isEmpty) return;
    _spent = true;
    Future<void> persist() async {
      try {
        // Mit Server-Sitzung bucht ausschließlich der Server.
        final rest =
            _link == null ? await _premium?.debit(_student, _elapsed) : null;
        await _repo.addUsage(_student, _elapsed);
        if (mounted && !_disposing && rest != null) {
          setState(() => _usageFeedback = 'Testguthaben übrig: ${_mmss(rest)}');
        }
      } catch (_) {
        if (mounted && !_disposing) {
          setState(
            () => _usageFeedback = 'Minuten konnten nicht gespeichert werden.',
          );
        }
      }
    }

    unawaited(persist());
  }

  Future<void> _startSyllableTrial() async {
    final ticket = _session.begin();
    _session.moveTo(LumoCallPhase.processing);
    bool current() =>
        mounted &&
        _session.accepts(ticket) &&
        widget.appState.profileGeneration == _generation;
    LumoCallLesson? lesson;
    try {
      lesson = await widget.syllableTask!.prepare(
        verify: widget.adultSyllableVerifier!,
        isCurrent: current,
      );
    } catch (_) {
      // A failed or mismatched acknowledgement never starts another task.
    }
    if (!current()) return;
    if (lesson == null) {
      _say(['Diese Aufgabe konnte für den Test nicht bestätigt werden.']);
    } else {
      _startLesson(lesson);
    }
  }

  void _openTraceCoach(List<String> symbols) {
    // When a typed prompt opens the child-input canvas, stop reserving
    // space for the keyboard. Starting from the mic is unaffected.
    FocusManager.instance.primaryFocus?.unfocus();
    _interrupt();
    _endTafel();
    _lesson = null;
    _pendingClarification = null;
    setState(() {
      _traceSymbols = symbols;
      _tracePointerDown = false;
    });
    _say(['Hi! Lass uns gemeinsam üben!'],
      board: const LumoCallBoard.none(), gesture: LumoCallGesture.point);
  }

  void _closeTraceCoach() {
    if (_traceSymbols == null) return;
    _stopVoice();
    setState(() {
      _traceSymbols = null;
      _tracePointerDown = false;
    });
    _session.interrupt();
  }

  void _traceCoaching(LumoTraceCoaching cue, bool correct, bool complete) {
    if (_traceSymbols == null || _session.ended ||
        _session.phase == LumoCallPhase.paused) return;
    _say([if (complete) 'Bravo!', cue.voice],
      board: const LumoCallBoard.none(),
      gesture: complete ? LumoCallGesture.cheer
        : correct ? LumoCallGesture.explain : LumoCallGesture.think);
  }

  bool _startGradeOneReadAlong(String raw) {
    if (widget.appState.state.grade != 1) return false;
    final match = RegExp(
      r'(?:^|\s)wie\s+(?:liest|lese|lese\s+ich)\s+(?:(?:man|ich)\s+)?(?:das\s+Wort\s+)?[„“"]?([A-Za-zÄÖÜäöüß]{2,20})[„“"]?[.!?]*$',
      caseSensitive: false,
    ).firstMatch(raw.trim());
    if (match == null) return false;
    final tutor = LumoBoardTutor();
    final turn = tutor.startGradeOneReadAlong(match.group(1)!);
    if (turn == null) return false;
    _closeTraceCoach();
    _interrupt();
    _endTafel();
    _lesson = null;
    _pendingClarification = null;
    _tafelTutor = tutor;
    _tafelPlayer = LumoBoardPlayer();
    _showTafel(turn);
    return true;
  }

  void _startLesson(LumoCallLesson lesson) {
    _endTafel();
    _pendingClarification = null;
    _lesson = lesson;
    _aiFeedback = null;
    _present(lesson.current());
  }

  void _say(
    List<String> lines, {
    LumoCallGesture gesture = LumoCallGesture.explain,
    LumoCallBoard? board,
    bool waiting = false,
  }) {
    _present(
      LumoCallTurn(lines: lines, gesture: gesture, board: board ?? _board,
          waiting: waiting),
    );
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
      if (turn.gesture == LumoCallGesture.cheer) _cheers++;
      _beat++;
    });
    unawaited(_speakAll(turn, ticket));
  }

  Future<void> _speakAll(LumoCallTurn turn, int ticket) async {
    // Let navigation render immediately, but never start a turn against an
    // unloaded catalog or revive a turn abandoned during the asset load.
    if (LumoVoiceClips.freeCount == 0) {
      await LumoVoiceClips.ensureFreeLoaded();
    }
    var questionSpoken = false;
    var lineIndex = -1;
    for (final line in turn.lines) {
      if (!mounted || !_session.accepts(ticket)) return;
      lineIndex++;
      final settings = widget.appState.state.settings;
      final hasClip = LumoVoiceClips.freeLessonSequence(line).isNotEmpty;
      final soundOn = !_session.muted && settings.voiceEnabled;
      final serverAudio = identical(turn, _serverTurn) ? _serverAudioTurn : null;
      final link = _link;
      Uint8List? wave;
      if (soundOn &&
          !hasClip &&
          _policy.externalProcessingApproved &&
          link != null &&
          serverAudio != null &&
          serverAudio.turnId.isNotEmpty) {
        final transfer = LumoSpeechCancellation();
        _voiceTransfer = transfer;
        try {
          final cue = serverAudio.speech.isEmpty ? lineIndex : serverAudio.speech[lineIndex].cue;
          wave = await link.originalFoxAudio(serverAudio.turnId, cue, transfer);
        } catch (_) {
          // No other voice may replace the original if the transfer fails.
        } finally {
          if (identical(_voiceTransfer, transfer)) _voiceTransfer = null;
        }
        if (!mounted || !_session.accepts(ticket)) return;
        if (transfer.cancelled || !_policy.externalProcessingApproved ||
            _session.muted || !widget.appState.state.settings.voiceEnabled) {
          wave = null;
        }
      }
      _boardCue(turn, lineIndex);
      setState(() => _subtitle = line);
      if (soundOn && (hasClip || wave != null)) {
        setState(() => _speaking = line);
        final rate = _session.slow ? .8 : 1.0;
        final played = await (wave != null
                ? _voice.playOriginalFoxCallWav(line, wave, speedFactor: rate)
                : _voice.speakBundledWebsiteRecording(line, speedFactor: rate))
            .catchError((Object _) => false);
        if (!mounted || !_session.accepts(ticket)) return;
        if (played) {
          _report.recordSpoken();
          questionSpoken = turn.waiting && line.trimRight().endsWith('?');
        } else {
          questionSpoken = false;
          _report.recordMissing(line);
          setState(() => _speaking = null);
          await Future<void>.delayed(
            Duration(milliseconds: 900 + 45 * line.length),
          );
        }
        if (!mounted || !_session.accepts(ticket)) return;
        setState(() => _speaking = null);
      } else {
        // Ohne Aufnahme: Text zeigen, Mund geschlossen, Satz melden.
        questionSpoken = false;
        if (!hasClip) _report.recordMissing(line);
        final ms = 900 + line.length * (_session.slow ? 70 : 45);
        await Future<void>.delayed(Duration(milliseconds: ms));
        if (!mounted || !_session.accepts(ticket)) return;
      }
    }
    if (!mounted || !_session.accepts(ticket)) return;
    _boardCue(turn, null);
    if (turn.finished) {
      _session.moveTo(LumoCallPhase.ready);
    } else {
      _session.moveTo(
        turn.waiting ? LumoCallPhase.awaitingAnswer : LumoCallPhase.ready,
      );
    }
    if (questionSpoken) {
      _spokenQuestionTicket = ticket;
      _scheduleHandsFree();
    }
    if (mounted) setState(() {});
  }

  /// Tafelaktionen sprachsynchron: Segment [index] beginnt (null = Ende der
  /// Antwort, Rest abspielen). Nur für Server-Turns mit geprüften Aktionen.
  void _boardCue(LumoCallTurn turn, int? index) {
    if (!identical(turn, _syncTurn) || _session.ended) return;
    final player = _syncPlayer ?? _boardPlayer;
    final applied =
        index == null ? player.onSpeechDone() : player.onSpeechCue(index);
    if (applied.isNotEmpty && mounted) {
      setState(() => _board = LumoCallBoard.scene(player.scene));
    }
  }

  void _answer(int value) {
    final lesson = _lesson;
    if (lesson == null || _session.ended || !_canAnswer) return;
    _session.moveTo(LumoCallPhase.processing);
    _present(lesson.answer(value));
  }

  void _next() {
    final lesson = _lesson;
    if (lesson == null ||
        _session.ended ||
        _turn?.waiting == true ||
        (_isSyllableTrial && _session.phase != LumoCallPhase.ready)) {
      return;
    }
    _present(lesson.advance());
  }

  /// „Noch einmal“/„Anders erklären“ bei laufender Tafel-Nachhilfe: bezieht
  /// sich auf DIESE Aufgabe, mit einfacherem bzw. anderem Weg.
  bool _tafelErklaerAnders() {
    final tutor = _tafelTutor;
    if (tutor == null || _session.ended) return false;
    final t = tutor.erklaereAnders();
    if (t == null) return false;
    _showTafel(t);
    return true;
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

  void _different([LumoCallArrayMode? mode]) {
    if (_verifiedAdultDialogue &&
        _serverTurn != null &&
        identical(_turn, _serverTurn)) {
      unawaited(_askServer('Bitte erkläre mir das einfacher und mit einem neuen Beispiel.'));
      return;
    }
    if (_tafelErklaerAnders()) return;
    final lesson = _lesson;
    if (lesson == null) return _repeat();
    _present(
      mode == null ? lesson.explainDifferently() : lesson.explainWith(mode),
    );
  }

  void _slower() {
    _session.setSlow(!_session.slow);
    _repeat();
  }

  void _mute() {
    _session.setMuted(!_session.muted);
    if (_session.muted) _interrupt();
  }

  void _interrupt({bool disarmHandsFree = true}) {
    if (disarmHandsFree) _handsFree = false;
    _stopVoice();
    _boardPlayer.interrupt();
    // Offline-Tafel: geprüfter, vollständiger Inhalt wird beim Dazwischenreden
    // sofort fertig gezeichnet statt verworfen (die nächste Frage baut darauf).
    final tafel = _tafelPlayer;
    if (tafel != null && identical(_syncPlayer, tafel)) {
      tafel.playAll();
      if (tafel.scene.ids.isNotEmpty) _board = LumoCallBoard.scene(tafel.scene);
    }
    _session.interrupt();
    final t = _turn;
    if (t != null && t.waiting && !_session.ended) {
      _session.moveTo(LumoCallPhase.awaitingAnswer);
    }
  }

  Future<void> _testAi() async {
    if (_checkingAi ||
        _premium == null ||
        _stage != _Stage.call ||
        !_policy.externalProcessingApproved ||
        _session.phase == LumoCallPhase.paused ||
        _aiAttempts >= 6) {
      return;
    }
    _interrupt();
    final ticket = _session.begin();
    bool current() =>
        mounted &&
        _stage == _Stage.call &&
        widget.appState.profileGeneration == _generation &&
        _session.accepts(ticket) &&
        _session.phase != LumoCallPhase.paused;
    Future<bool> stillApproved() async {
      final policy = await _repo.load(_student);
      return current() &&
          policy.approved &&
          policy.externalProcessingApproved &&
          await ParentLock.instance.refresh() &&
          current();
    }

    setState(() {
      _checkingAi = true;
      _aiFeedback = null;
    });
    try {
      if (!await ParentLock.instance.refresh() || !current()) {
        if (current()) {
          setState(
              () => _aiFeedback = 'Für den KI-Test ist eine Eltern-PIN nötig.');
        }
        return;
      }
      if (!mounted) return;
      if (!await ParentLockDialog.open(context) || !current()) return;
      if (!mounted) return;
      final question = await showDialog<LumoCallDemoQuestion>(
        context: context,
        builder: (dialog) => SimpleDialog(
          title: const Text('Eine OpenAI-Testfrage wählen'),
          children: [
            for (final question in LumoCallDemoQuestion.values)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialog, question),
                child: Text(question.text),
              ),
          ],
        ),
      );
      if (question == null || !current() || !mounted) return;
      if (!await showLumoCallTextReview(context, question.text) || !current()) {
        return;
      }
      if (!await stillApproved()) return;
      final request = widget.internalAiRequestForTest?.call() ??
          LumoCallInternalAiRequest.forBuild();
      if (request == null) return;
      _aiAttempts++;
      _aiRequest = request;
      _session.moveTo(LumoCallPhase.processing);
      final result = await request.ask(question, onStage: (stage) {
        if (!current()) return;
        setState(() => _aiFeedback = switch (stage) {
              LumoCallQaStage.checkingServer =>
                'Der Testserver wird geprüft und wacht eventuell auf …',
              LumoCallQaStage.waitingForReply =>
                'LUMO wartet auf die OpenAI-Antwort …',
            });
      });
      if (!current()) return;
      final approved = await stillApproved();
      if (!current()) return;
      _aiRequest = null;
      _session.moveTo(LumoCallPhase.ready);
      // Adult QA output belongs only to this request. It is not copied into
      // the offline lesson, read aloud, persisted or sent to another provider.
      setState(() {
        _aiReply = approved ? result.text : null;
        _aiFeedback = approved
            ? _aiResultMessage(result.outcome)
            : 'Die Testfreigabe gilt nicht mehr. Es wird keine Antwort angezeigt.';
      });
    } catch (_) {
      if (current()) {
        _session.moveTo(LumoCallPhase.ready);
        setState(() => _aiFeedback = 'Der KI-Test ist gerade nicht verfügbar.');
      }
    } finally {
      if (mounted) {
        _aiRequest?.close();
        _aiRequest = null;
        setState(() => _checkingAi = false);
      }
    }
  }

  static String _aiResultMessage(LumoCallQaOutcome outcome) =>
      switch (outcome) {
        LumoCallQaOutcome.reply => 'Antwort von OpenAI',
        LumoCallQaOutcome.shortenedReply => 'Antwort von OpenAI · gekürzt',
        LumoCallQaOutcome.serverUnavailable =>
          'Der Testserver ist gerade nicht erreichbar. Die Offline-Hilfe bleibt verfügbar.',
        LumoCallQaOutcome.providerUnavailable =>
          'Der Testserver hat keine bestätigte OpenAI-Antwort geliefert.',
        LumoCallQaOutcome.timeout =>
          'Der KI-Test hat zu lange gedauert. Es wird nicht automatisch erneut gesendet.',
        LumoCallQaOutcome.invalidResponse =>
          'Der Testserver lieferte eine Antwort in einem unerwarteten Format.',
        LumoCallQaOutcome.blocked =>
          'Der Testserver hat die Antwort blockiert. Sie wird nicht angezeigt.',
        LumoCallQaOutcome.tooLong =>
          'Die Antwort ist zu lang und konnte nicht sicher gekürzt werden.',
        LumoCallQaOutcome.unsafe =>
          'Die Antwort hat die Sicherheitsprüfung nicht bestanden.',
        LumoCallQaOutcome.cancelled => 'KI-Test abgebrochen.',
      };

  void _cancelAi() {
    _interrupt();
    setState(() => _aiFeedback = _aiResultMessage(LumoCallQaOutcome.cancelled));
  }

  Future<void> _submitText() async {
    final raw = _text.text.trim();
    if (raw.isEmpty) return;
    if (_session.ended || _session.phase == LumoCallPhase.paused) return;
    _text.clear();
    _handleText(raw);
  }

  void _applyBoardAction(LumoCallBoard shown, LumoCallBoardAction action) {
    if (_stage != _Stage.call ||
        _session.ended ||
        _session.phase == LumoCallPhase.paused ||
        _isSyllableTrial ||
        !identical(shown, _board)) {
      return;
    }
    final turn = _lesson?.applyBoardAction(shown, action);
    if (turn == null) return;
    _pendingClarification = null;
    _present(turn);
  }

  static final _freieFrage = RegExp(
    r'^(?:(?:und|aber)\s+)?(?:warum|wieso|weshalb|'
    r'wie\s+(?:funktioniert|entsteht|waechst|kann|kannst|lerne)|'
    r'was\s+(?:ist|sind|passiert|bedeutet|macht)|'
    r'hast\s+du\s+(?:einen|tipps)|gib\s+mir\s+(?:einen\s+tipp|tipps))\b',
  );

  bool get _verifiedAdultDialogue =>
      _policy.externalProcessingApproved &&
      _link?.active == true &&
      _link?.audience == 'adult_synthetic';

  void _handleText(String raw) {
    if (_stage != _Stage.call ||
        _session.ended ||
        _session.phase == LumoCallPhase.paused) {
      return;
    }
    final waiting = _turn?.waiting == true && _turn!.choices.isNotEmpty;
    final array = _board.kind == LumoCallBoardKind.array;
    final intent = const GuidedOfflineDialogue().interpret(
      raw,
      awaitingNumber: waiting,
      recognizeAddingFactors: array,
      activeArray: array ? (_board.rows, _board.cols) : null,
      currentBoard: _isSyllableTrial ? null : _board,
      pending: _isSyllableTrial ? null : _pendingClarification,
    );
    _pendingClarification = _isSyllableTrial ? null : intent.pending;
    // Schmale Staatskunde-Route (Tafel-Ausbau 14.12.2026): „Was ist
    // Politik?“ bekommt nur die feste Offline-Wissenstafel, nie den Server.
    // Parteien, Politiker, Wahlkampf und alle anderen Sperrthemen bleiben beim
    // festen Stopp-Satz unten.
    if (!_isSyllableTrial &&
        intent.kind == LumoCallIntentKind.safetyRedirect &&
        LumoCallSafety.civicsBasics(raw) &&
        _startTafel(raw, nur: LumoBoardTopic.knowledge)) {
      _pendingClarification = null;
      _lesson = null;
      return;
    }
    if (!_isSyllableTrial &&
        intent.kind != LumoCallIntentKind.safetyRedirect) {
      // Correctness and handwritten points stay on the device, even during
      // an explicitly authorized adults-only live test.
      final trace = lumoCallTraceSymbols(raw);
      if (trace.isNotEmpty) {
        _openTraceCoach(trace);
        return;
      }
      if (lumoProperFractionQuestion(raw) != null && _startTafel(raw)) {
        _pendingClarification = null;
        _lesson = null;
        return;
      }
      // Tafel-Ausbau 14.12.2026: Bruchrechnungen mit gleichem Nenner,
      // Vergleichen, Kürzen, Erweitern, Bruch bauen. Nur wenn der neue
      // Bruch-Ablauf die Eingabe wirklich übernimmt; sonst bleibt alles wie
      // bisher (Rückfrage, Übungsstunde, „noch nicht an der Tafel“).
      if (_startTafel(raw, nur: LumoBoardTopic.fractionOps)) {
        _pendingClarification = null;
        _lesson = null;
        return;
      }
      if (_startGradeOneReadAlong(raw)) return;
      if (_traceSymbols != null && const {
        LumoCallIntentKind.unknown,
        LumoCallIntentKind.startLesson,
        LumoCallIntentKind.checkClaim,
      }.contains(intent.kind)) {
        _closeTraceCoach();
      }
    }

    if (_tafelTutor?.topic == LumoBoardTopic.fraction &&
        _tafelTutor?.pendingQuestionId != null &&
        const {LumoCallIntentKind.answer, LumoCallIntentKind.unknown,
          LumoCallIntentKind.unclear, LumoCallIntentKind.different,
          LumoCallIntentKind.checkClaim}.contains(intent.kind)) {
      _pendingClarification = null;
      _showTafel(_tafelTutor!.childSays(raw));
      return;
    }
    if (_tafelTutor?.pendingQuestionId == 'q-read-along' &&
        const {
          LumoCallIntentKind.answer,
          LumoCallIntentKind.unknown,
          LumoCallIntentKind.unclear,
        }.contains(intent.kind)) {
      // Responses to this local practice are never model input.
      _pendingClarification = null;
      _showTafel(_tafelTutor!.childSays(raw));
      return;
    }
    // A verified, explicitly approved adult QA call uses the server for
    // explanations even when the offline catalog knows that topic. It still
    // handles safety and local controls locally, and never enables a child.
    if (!_isSyllableTrial &&
        _verifiedAdultDialogue &&
        const {
          LumoCallIntentKind.unknown,
          LumoCallIntentKind.unclear,
          LumoCallIntentKind.startLesson,
          LumoCallIntentKind.answer,
          LumoCallIntentKind.checkClaim,
          LumoCallIntentKind.addingFactors,
          LumoCallIntentKind.different,
        }.contains(intent.kind)) {
      _pendingClarification = null;
      unawaited(_askServer(raw));
      return;
    }
    // Do not funnel an explicit switch to German through a numeric answer.
    // The safe text screen and control intents have already been classified.
    if (!_isSyllableTrial &&
        (intent.kind == LumoCallIntentKind.unknown ||
            intent.kind == LumoCallIntentKind.unclear) &&
        lumoIstGrammatikFrage(raw) &&
        _startTafel(raw)) {
      _pendingClarification = null;
      _lesson = null;
      return;
    }
    // A reply to a server question can be a statement, a number, or a
    // request for a simpler explanation. Never send local controls or a
    // safety redirect as conversation text.
    if (!_isSyllableTrial &&
        _link?.active == true &&
        _serverTurn != null &&
        identical(_turn, _serverTurn) &&
        _session.phase != LumoCallPhase.processing &&
        (intent.kind == LumoCallIntentKind.different ||
            (_serverTurn!.waiting &&
                const {
                  LumoCallIntentKind.answer,
                  LumoCallIntentKind.unknown,
                  LumoCallIntentKind.unclear,
                  LumoCallIntentKind.checkClaim,
                  LumoCallIntentKind.addingFactors,
                }.contains(intent.kind)))) {
      _pendingClarification = null;
      unawaited(_askServer(raw));
      return;
    }
    // An explicit new question is not a wrong numeric answer. Keep local
    // lessons and safety redirects first; offer the free question only in an
    // already authenticated server session.
    if (!_isSyllableTrial &&
        _link?.active == true &&
        _pendingClarification == null &&
        (intent.kind == LumoCallIntentKind.unknown ||
            intent.kind == LumoCallIntentKind.unclear) &&
        _freieFrage.hasMatch(LumoCallSafety.folded(raw).trim())) {
      if (!_startTafel(raw)) unawaited(_askServer(raw));
      return;
    }
    // Laufende Tafel-Nachhilfe mit offener Frage: Antworten und freie Sätze
    // gehören zur Tafel; Steuerbefehle (auflegen, wiederholen, …) nicht.
    if (!_isSyllableTrial &&
        _tafelTutor?.pendingQuestionId != null &&
        const {
          LumoCallIntentKind.answer,
          LumoCallIntentKind.unknown,
          LumoCallIntentKind.unclear,
          LumoCallIntentKind.checkClaim,
          LumoCallIntentKind.addingFactors,
        }.contains(intent.kind)) {
      _pendingClarification = null;
      _showTafel(_tafelTutor!.childSays(raw));
      return;
    }
    // Fragt das Kind ausdrücklich nach einer Merkhilfe („Wie merke ich mir
    // 7 mal 8?“), zeigt LUMO den Merkweg an der Tafel statt der normalen
    // Übungsstunde. Ohne diese Bitte bleibt die bestehende Stunde.
    if (!_isSyllableTrial &&
        intent.kind == LumoCallIntentKind.startLesson &&
        lumoTafelPruefen(intent.kind, raw) &&
        _startTafel(raw)) {
      _pendingClarification = null;
      return;
    }
    if (_pendingClarification != null) {
      _present(LumoCallTurn(
        lines: [intent.reply!],
        board: _board,
        gesture: LumoCallGesture.ask,
        waiting: true,
      ));
      return;
    }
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
        _different(intent.arrayMode);
      case LumoCallIntentKind.next:
        _next();
      case LumoCallIntentKind.safetyRedirect:
        // Keep the active exercise recoverable, without reading any of the
        // rejected input or framing it as a valid learning answer.
        final last = _lesson?.repeat();
        _present(
          LumoCallTurn(
            lines: [intent.reply!],
            board: _board,
            gesture: LumoCallGesture.listen,
            waiting: last?.waiting ?? false,
            choices: last?.choices ?? const [],
          ),
        );
      case LumoCallIntentKind.mute:
        if (!_session.muted) _mute();
      case LumoCallIntentKind.unmute:
        if (_session.muted) _mute();
      case LumoCallIntentKind.startLesson:
        if (!_isSyllableTrial) _startLesson(intent.lesson!);
      case LumoCallIntentKind.answer:
        // A format-matched answer only belongs to a question on this board.
        if (waiting) _answer(intent.number!);
      case LumoCallIntentKind.boardAction:
        _applyBoardAction(_board, intent.boardAction!);
      case LumoCallIntentKind.addingFactors:
        final (a, b) = intent.factors!;
        final help = _lesson?.respondToAddedFactors(a, b);
        if (help != null) {
          _present(help);
        } else {
          _present(
            LumoCallTurn(
              lines: [
                'Meinst du die Aufgabe auf unserer Tafel? Wie hast du angefangen?',
              ],
              board: _board,
              gesture: LumoCallGesture.ask,
              waiting: waiting,
              choices: _turn?.choices ?? const [],
            ),
          );
        }
      case LumoCallIntentKind.checkClaim:
        if (_isSyllableTrial) return;
        if (intent.claimCorrect == true) {
          _say(['Genau richtig!'], gesture: LumoCallGesture.cheer);
        } else if (intent.lesson != null) {
          _startLesson(intent.lesson!);
        } else {
          _say([
            'Das war fast richtig. Probier nochmal!',
          ], gesture: LumoCallGesture.think);
        }
      case LumoCallIntentKind.unclear:
      case LumoCallIntentKind.unknown:
        if (_isSyllableTrial && !_canAnswer) return;
        if (waiting && _lesson != null) {
          final t = _lesson!.repeat();
          _present(
            LumoCallTurn(
              lines: [intent.reply ?? 'Welche Antwort meinst du?', ...t.lines],
              board: t.board,
              choices: t.choices,
              waiting: true,
              gesture: LumoCallGesture.ask,
            ),
          );
          return;
        }
        if (!_isSyllableTrial && _startTafel(raw)) return;
        if (_link?.active == true) {
          unawaited(_askServer(raw));
          return;
        }
        _say([
          intent.reply ?? 'Das habe ich nicht verstanden. Sag es noch einmal.',
        ], gesture: LumoCallGesture.ask);
    }
  }

  /// Freie Frage an LUMO über die Server-Sitzung. Nach dem Ende kommt keine
  /// Antwort mehr an; verspätete Antworten werden verworfen.
  Future<void> _askServer(String raw) async {
    final link = _link;
    if (link == null || !link.active) return;
    _interrupt();
    _endTafel();
    final ticket = _session.begin();
    _session.moveTo(LumoCallPhase.processing);
    LumoCallServerTurn? turn;
    try {
      turn = await link.ask(raw);
    } on LumoCallServerException {
      turn = null;
    }
    if (!mounted || !_session.accepts(ticket) || !link.active) return;
    if (turn == null || turn.lines.isEmpty) {
      _say(['Das habe ich gerade nicht verstanden. Sag es noch einmal.'],
          gesture: LumoCallGesture.ask);
      return;
    }
    final safeReply = LumoCallSafety.redirectConversationReply(
      turn.reply,
      turn.lines,
    );
    if (safeReply != null) {
      // Reject the whole server turn before handing any of it to the board
      // or synthesizer; retain the current learning state.
      _say([safeReply], gesture: LumoCallGesture.listen);
      return;
    }
    // Tafel (Bot 3): geprüfte boardActions werden sprachsynchron gespielt
    // (Segment i beginnt → Aktionen mit cue ≤ i). Ungültige Lieferungen
    // lässt der Player fallen (fail-closed); gesprochen wird trotzdem mit der
    // Originalstimme.
    var board = _board;
    var sync = false;
    if (turn.boardActions.isNotEmpty) {
      final result = _boardPlayer.load(LumoBoardEnvelope.fromTurn(
        turnId: turn.turnId,
        seq: turn.seq,
        actions: turn.boardActions,
      ));
      sync = result.envelope != null;
      if (sync) board = LumoCallBoard.scene(_boardPlayer.scene);
    }
    _syncPlayer = _boardPlayer;
    final awaitsReply = turn.lines.last.trimRight().endsWith('?');
    final shown = LumoCallTurn(
      lines: turn.lines,
      gesture: LumoCallGesture.explain,
      board: board,
      waiting: awaitsReply,
    );
    _serverTurn = shown;
    _serverAudioTurn = turn;
    _syncTurn = sync ? shown : null;
    _present(shown);
  }

  /// Neue Aufgabe aus dem Chat: nur wenn die Offline-Erkennung sie sicher
  /// (oder mit klarer Rückfrage) zuordnet. Sonst bleibt alles wie bisher
  /// (Server-Frage bzw. „nicht verstanden“).
  bool _startTafel(String raw, {LumoBoardTopic? nur}) {
    final tutor = LumoBoardTutor();
    final turn = tutor.start(raw);
    if (turn.topic == LumoBoardTopic.unknown) return false;
    if (nur != null && turn.topic != nur) return false;
    _tafelPlayer?.endSession();
    _tafelTutor = tutor;
    _tafelPlayer = LumoBoardPlayer();
    _showTafel(turn);
    return true;
  }

  void _endTafel() {
    _tafelPlayer?.endSession();
    if (identical(_syncPlayer, _tafelPlayer)) {
      _syncPlayer = null;
      _syncTurn = null;
    }
    _tafelPlayer = null;
    _tafelTutor = null;
  }

  void _showTafel(LumoBoardTurn t) {
    final player = _tafelPlayer;
    final tutor = _tafelTutor;
    if (player == null || tutor == null || _session.ended) return;
    player.playAll(); // Rest der vorigen Tafel zuerst fertig zeichnen
    final result = player.load(t.board);
    if (result.envelope == null) {
      // Fail-closed: kein halbes Tafelbild, Lumo fragt nach.
      _endTafel();
      _say([
        'Das zeichne ich dir anders. Sag mir die Aufgabe bitte noch einmal.'
      ], gesture: LumoCallGesture.ask);
      return;
    }
    final asks = tutor.pendingQuestionId != null;
    final shown = LumoCallTurn(
      lines: t.speech,
      gesture: asks ? LumoCallGesture.ask : LumoCallGesture.explain,
      board:
          player.scene.ids.isEmpty ? _board : LumoCallBoard.scene(player.scene),
      waiting: asks,
    );
    _syncTurn = shown;
    _syncPlayer = player;
    _present(shown);
  }

  /// Antwort des Kindes auf eine Tafelfrage. Der Server-Turn nimmt (noch)
  /// nur Text an; die Antwort geht daher als kurzer Text. Nach dem Ende
  /// gibt es keinen Aufruf mehr.
  void _sceneAnswered(LumoBoardAnswer answer) {
    if (_session.ended) return;
    final tutor = _tafelTutor;
    if (tutor != null && tutor.pendingQuestionId == answer.questionId) {
      _showTafel(tutor.respond(answer));
      return;
    }
    if (_link?.active != true) return;
    final v = answer.value;
    final text = v is bool
        ? (v ? 'ja' : 'nein')
        : v is List
            ? v.join('-')
            : '$v';
    unawaited(_askServer(text));
  }

  @override
  void dispose() {
    _disposing = true;
    WidgetsBinding.instance.removeObserver(this);
    _session.removeListener(_rebuild);
    _session.removeListener(_reportLinkPhase);
    widget.appState.removeListener(_appChanged);
    final link = _link;
    if (link != null) {
      link.removeListener(_rebuild);
      // The stop call completes the link synchronously too. Do not let its
      // callback rebuild a screen already being removed from the tree.
      link.onEnded = null;
      if (link.active) unawaited(link.hangUp());
      link.dispose();
    }
    _timer?.cancel();
    _handsFreeTimer?.cancel();
    _aiRequest?.close();
    if (!_session.ended) {
      _session.hangUp();
      _storeUsage();
    }
    unawaited(_voice.stop());
    _mic.removeListener(_micChanged);
    if (widget.speechListener == null) {
      _mic.dispose();
    } else {
      unawaited(_mic.cancel());
    }
    _text.clear();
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
      child: Theme(
        data: LumoAppTheme.light(),
        child: Scaffold(
        backgroundColor: LumoVisualTokens.night,
        appBar: AppBar(
          backgroundColor: LumoVisualTokens.navigation,
          foregroundColor: LumoVisualTokens.white,
          title: const Text('LUMO anrufen'),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: ColoredBox(color: Color(0x6653DDFD),
              child: SizedBox(height: 1, width: double.infinity)),
          ),
          actions: [
            if (_stage == _Stage.call)
              IconButton(
                tooltip: 'Gespräch beenden',
                onPressed: _hangUp,
                icon: const Icon(Icons.call_end, color: Colors.redAccent),
              ),
          ],
        ),
        body: LumoHoloBackdrop(
          reduceMotion: _quiet,
          child: SafeArea(child: body),
        ),
        ),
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
              children: [
                LayoutBuilder(
                  // Auf sehr schmalen Geräten bleibt „Anruf starten“ ohne
                  // Scrollen erreichbar.
                  builder: (context, box) => Center(
                    child: LumoHoloAvatar(
                      asset: 'assets/baby_tutor/website_v15_portrait.webp',
                      size: box.maxWidth < 320 ? 64 : 132,
                      reduceMotion: _quiet,
                      semanticLabel: 'LUMO im Lichtkreis',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                ...children,
              ],
            ),
          ),
        ),
      );

  static const _white = TextStyle(
    fontFamily: 'Nunito',
    color: LumoVisualTokens.white,
    fontSize: 18,
    height: 1.4,
    fontWeight: FontWeight.w700,
  );

  Widget _intro() => const Text(
        'LUMO ist eine digitale Lernfigur in der App. Das ist kein echter '
        'Telefonanruf, und du brauchst keine Kamera. Du kannst tippen, '
        'Antwortkarten wählen oder – wenn deine Eltern es erlauben – '
        'sprechen.',
        style: _white,
      );

  bool _editingPolicy = false;
  Future<void> _parentSettings() async {
    if (_editingPolicy || _policyLoading || _student.isEmpty) return;
    setState(() {
      _editingPolicy = true;
      _parentFeedback = null;
    });
    try {
      final locked = await ParentLock.instance.refresh();
      if (!mounted || _session.ended) return;
      final allowed = locked
          ? await ParentLockDialog.open(context)
          : await ParentLockSetupDialog.show(context);
      if (!mounted || _session.ended) return;
      if (!allowed || !ParentLock.instance.enabled) {
        setState(() => _parentFeedback = 'Abgebrochen. Nichts geändert.');
        return;
      }
      final saved = await showLumoCallParentSheet(
        context,
        _student,
        _repo,
        accountMessage: _accountMessage,
        internalPremium: _premium,
        localCall: _localCall,
      );
      if (!mounted || _session.ended) return;
      if (!saved) {
        setState(() => _parentFeedback = 'Abgebrochen. Nichts geändert.');
        return;
      }
      setState(
        () => _parentFeedback = _premium != null
            ? 'Test-Einstellungen gespeichert. Keine Zahlung.'
            : 'Elterneinstellungen gespeichert. Es wurden keine Minuten gebucht.',
      );
      await _loadPolicy();
    } catch (_) {
      if (mounted && !_session.ended) {
        setState(
          () => _parentFeedback =
              'Die Einstellungen konnten gerade nicht erneut geprüft werden.',
        );
      }
    } finally {
      if (mounted) setState(() => _editingPolicy = false);
    }
  }

  Widget _gate() {
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    final left = _policy.remainingToday(_usedBefore);
    final blockedByTime = _policy.approved && left == Duration.zero;
    return _card([
      Semantics(
        liveRegion: true,
        child: Text(
          _accountMessage ??
              (blockedByTime
                  ? 'Die Zeit für heute ist aufgebraucht. Morgen geht es weiter.'
                  : 'Deine Eltern müssen LUMO anrufen erst freigeben.'),
          key: const ValueKey('lumo-call-gate'),
          style: _white,
        ),
      ),
      const SizedBox(height: 8),
      if (_localCall)
        const Text(
          'Dieser Anruf läuft ganz auf dem Gerät: LUMO erklärt mit den '
          'eingebauten Lernthemen, ohne Internet und ohne Minuten. '
          'Die Freigabe geben deine Eltern unter „Eltern: Einstellungen“.',
          key: ValueKey('lumo-call-local-gate'),
          style: TextStyle(color: Colors.white),
        )
      else if (_premium == null)
        const Text(
          'Für den Premium-Anruf brauchst du bestätigte Nachhilfeminuten '
          'und eine Elternfreigabe.',
          style: TextStyle(color: Colors.white),
        ),
      if (_parentFeedback != null) _feedback(),
      const SizedBox(height: 16),
      FilledButton.icon(
        key: const ValueKey('lumo-call-offline-preview'),
        style: FilledButton.styleFrom(minimumSize: const Size(48, 56)),
        onPressed: _editingPolicy
            ? null
            : () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => LumoCallOfflinePreview(
                      appState: widget.appState,
                      task: widget.task,
                    ),
                  ),
                ),
        icon: const Icon(Icons.dashboard_outlined),
        label: const Text('Kostenlose Offline-Tafel'),
      ),
      // Lumos Schreibtafel braucht weder Mikrofon noch Internet noch
      // Minuten: Sie ist auch ohne freigegebenen Anruf erreichbar.
      const SizedBox(height: 8),
      _traceLessonButton(const ValueKey('lumo-call-gate-trace')),
      if (_retryAvailability) ...[
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const ValueKey('lumo-call-retry-availability'),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.white,
            minimumSize: const Size(48, 56),
          ),
          onPressed: _policyLoading || _editingPolicy ? null : _loadPolicy,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(_policyLoading ? 'Wird geprüft …' : 'Erneut prüfen'),
        ),
      ],
      const SizedBox(height: 8),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 56),
        ),
        onPressed: _editingPolicy || _policyLoading || _student.isEmpty
            ? null
            : _parentSettings,
        icon: const Icon(Icons.lock_outline_rounded),
        label: Text(
          _editingPolicy ? 'Bitte warten …' : 'Eltern: Einstellungen',
        ),
      ),
      const SizedBox(height: 8),
      OutlinedButton(
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 56)),
        onPressed: () => Navigator.of(context).maybePop(),
        child: const Text(
          'Zurück zur Aufgabe',
          style: TextStyle(color: Colors.white),
        ),
      ),
    ]);
  }

  Widget _feedback() => Semantics(
        liveRegion: true,
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            _parentFeedback!,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );

  Widget _menu() {
    final left = _allowedTime;
    return _card([
      _intro(),
      if (_premium != null)
        Text('Interner Test · Guthaben ${_mmss(_verifiedTime)}', style: _white),
      if (_localCall)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(
            key: const ValueKey('lumo-call-local-menu'),
            children: const [
              Icon(Icons.offline_bolt_rounded,
                  color: Color(0xFF7CF7D4), size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Lokaler Anruf · ohne Internet, ohne Minutenkonto',
                  style: TextStyle(
                    color: Color(0xFF7CF7D4),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      if (_parentFeedback != null) _feedback(),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: _policyLoading || _editingPolicy ? null : _parentSettings,
        child: const Text('Eltern: Einstellungen', style: _white),
      ),
      Text(
        'Heute noch ${_mmss(_policy.remainingToday(_usedBefore))} · '
        'dieses Gespräch bis ${_mmss(left)}',
        key: const ValueKey('lumo-call-remaining'),
        style: _white,
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        key: const ValueKey('lumo-call-start'),
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 64),
          backgroundColor: const Color(0xFF2E7D32),
        ),
        onPressed: _editingPolicy || _policyLoading ? null : _begin,
        icon: const Icon(Icons.call_rounded),
        label: Text(
          _policyLoading ? 'Freigabe wird geprüft …' : 'Gespräch starten',
          style: const TextStyle(fontSize: 20),
        ),
      ),
      const SizedBox(height: 10),
      _traceLessonButton(const ValueKey('lumo-call-menu-trace')),
      const SizedBox(height: 12),
      const Text(
        'Danach kannst du eine Aufgabe wählen oder eine Rechenaufgabe tippen.',
        style: _white,
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 56)),
        onPressed: () => Navigator.of(context).maybePop(),
        child: const Text('Zurück', style: TextStyle(color: Colors.white)),
      ),
    ]);
  }

  Widget _endedView() => _card([
        Text(
          _endReason ?? 'Das Gespräch ist beendet.',
          key: const ValueKey('lumo-call-ended'),
          style: _white,
        ),
        if (_usageFeedback != null) Text(_usageFeedback!, style: _white),
        if (_offerOffline) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const ValueKey('lumo-call-ended-offline-preview'),
            style: FilledButton.styleFrom(minimumSize: const Size(48, 56)),
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => LumoCallOfflinePreview(
                  appState: widget.appState,
                  task: widget.task,
                ),
              ),
            ),
            icon: const Icon(Icons.dashboard_outlined),
            label: const Text('Kostenlose Offline-Tafel'),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(48, 56)),
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('Zurück zur Aufgabe'),
        ),
      ]);

  Widget _presenter(double size) => LumoBoardPointerOrigin(
        builder: (aim) => _callActor(size, aim),
      );

  Widget _callActor(double size, LumoBoardAim? aim,
      {bool? writing, double chalkContact = 0, bool traveling = false, double chalkTurn = 0,
        Offset? chalkPin}) => LessonPresenter(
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
          chalkContact: chalkContact,
          chalkTurn: chalkTurn,
          chalkPin: chalkPin,
          chalkApplause: writing != null && _gesture == LumoCallGesture.cheer,
          containedSpeech: writing != null,
          walkingOnBoard: traveling,
          groundedPraise: true,
          loadingPortraitAsset: 'assets/baby_tutor/website_v15_portrait.webp',
          aim: aim,
          quiet: _quiet || _session.phase == LumoCallPhase.paused,
          watchingBoard: _traceSymbols != null &&
              _gesture != LumoCallGesture.cheer &&
              !_session.ended && _session.phase != LumoCallPhase.paused,
          pointing: writing ?? (!_tracePointerDown &&
              (_gesture == LumoCallGesture.point ||
                  (_session.phase == LumoCallPhase.explaining &&
                      _traceSymbols == null && aim != null))),
          listening: _session.phase == LumoCallPhase.listening ||
              _session.phase == LumoCallPhase.awaitingAnswer,
          thinking: _session.phase == LumoCallPhase.processing ||
              _gesture == LumoCallGesture.think,
          outcome: _gesture == LumoCallGesture.cheer ? true : null,
        );

  Widget _call() {
    final phase = _session.phase;
    final turn = _turn;
    final shownBoard = _board;
    final remaining = _allowance - _elapsed;
    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 720;
        final figure = (wide ? c.maxHeight * .57 : c.maxHeight * .29).clamp(
          118.0,
          wide ? 328.0 : 245.0,
        );
        final activelyTracing =
            _traceSymbols != null && phase != LumoCallPhase.paused;
        final stage = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!activelyTracing)
              Center(
                child: LumoHoloPedestal(
                  active: phase == LumoCallPhase.explaining,
                  reduceMotion: _quiet,
                  child: _presenter(figure),
                ),
              ),
            _status(phase, remaining),
            if (_timeWarning(remaining) case final warning?)
              Semantics(
                liveRegion: true,
                child: Text(
                  warning,
                  key: const ValueKey('lumo-call-time-warning'),
                  textAlign: TextAlign.center,
                  style: _white.copyWith(fontSize: 16),
                ),
              ),
          ],
        );
        final work = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_lesson != null)
              Text(
                _lesson!.title,
                textAlign: TextAlign.center,
                style: _white.copyWith(fontSize: 24),
              ),
            if (_traceSymbols case final symbols? when phase != LumoCallPhase.paused)
              LumoCallTraceCoach(
                key: ValueKey(symbols),
                symbols: symbols,
                quiet: _quiet,
                onFeedback: (_) {},
                onCoaching: _traceCoaching,
                onClose: _closeTraceCoach,
                onLessonEnd: () {
                  _closeTraceCoach();
                  _say(['Noch eine Frage, oder möchtest du einen anderen Buchstaben üben?'],
                    gesture: LumoCallGesture.ask, waiting: true);
                },
                buildLumo: (size, contact, aim, walking, yaw, pin) => _callActor(size, aim,
                    writing: contact > .01, chalkContact: contact, traveling: walking,
                    chalkTurn: yaw, chalkPin: pin),
                onTracePointerActive: (active) {
                  if (mounted && active != _tracePointerDown) {
                    setState(() => _tracePointerDown = active);
                  }
                },
              )
            else if (shownBoard.kind != LumoCallBoardKind.none)
              // Die Aufgabe fliegt als Projektion ein, sobald LUMO eine neue
              // Tafel zeigt; Schritte derselben Tafel bleiben ruhig stehen.
              LumoHoloStage(
                key: const ValueKey('lumo-call-holo-board'),
                flyInId: Object.hash(_lesson?.title, shownBoard.kind),
                burstSerial: _cheers,
                reduceMotion: _quiet,
                radius: 20,
                tilt: false,
                child: LumoCallBoardView(
                  board: shownBoard,
                  quiet: _quiet,
                  onSceneAnswer: _session.ended ||
                          (_link?.active != true && _tafelTutor == null) ||
                          phase == LumoCallPhase.paused
                      ? null
                      : _sceneAnswered,
                  onAction: _isSyllableTrial || phase == LumoCallPhase.paused
                      ? null
                      : (action) => _applyBoardAction(shownBoard, action),
                ),
              ),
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
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 56),
                  ),
                  onPressed: _next,
                  child: const Text('Weiter'),
                ),
              if (!activelyTracing && !_isSyllableTrial &&
                  (_lesson == null || turn?.finished == true))
                _starters(),
              if (_premium != null &&
                  _policy.externalProcessingApproved &&
                  (_lesson == null || turn?.finished == true)) ...[
                OutlinedButton.icon(
                  key: const ValueKey('lumo-call-openai-test'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _checkingAi || _aiAttempts >= 6 ? null : _testAi,
                  icon: const Icon(Icons.science_outlined),
                  label: const Text('OpenAI im Testanruf'),
                ),
                if (_checkingAi && _aiRequest != null)
                  TextButton(
                    key: const ValueKey('lumo-call-cancel-openai-test'),
                    style:
                        TextButton.styleFrom(minimumSize: const Size(48, 48)),
                    onPressed: _cancelAi,
                    child: const Text('KI-Test abbrechen'),
                  ),
                if (_aiFeedback != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(_aiFeedback!, style: _white),
                  ),
                if (_aiReply != null)
                  Text(
                    _aiReply!,
                    key: const ValueKey('lumo-call-openai-answer'),
                    style: _white,
                  ),
              ],
              const SizedBox(height: 10),
              if (_policy.micApproved && !_isSyllableTrial) ...[
                SwitchListTile(
                  key: const ValueKey('lumo-call-hands-free'),
                  title: const Text('Freihändig antworten', style: _white),
                  subtitle: const Text(
                    'Nur in diesem Gespräch. Das Mikrofon öffnet nach einer gesprochenen Frage.',
                    style: TextStyle(color: Colors.white),
                  ),
                  value: _handsFree,
                  onChanged: _setHandsFree,
                ),
                FilledButton(
                  onPressed: _mic.starting ||
                          _mic.listening ||
                          _mic.awaitingFinalResult
                      ? _interrupt
                      : _listen,
                  child: Text(
                    _mic.listening
                        ? 'Aufnahme läuft · Abbrechen'
                        : _mic.starting || _mic.awaitingFinalResult
                            ? 'Abbrechen'
                            : 'Sprechen',
                  ),
                ),
                Text(
                  _mic.error ??
                      (_handsFree
                          ? 'LUMO hört nach seiner Frage zu. Du kannst jederzeit abbrechen.'
                          : 'Tippe auf Sprechen. Sobald du fertig bist, antwortet LUMO. Das Mikrofon bleibt danach aus.'),
                  style: const TextStyle(color: Colors.white),
                ),
              ],
              _textRow(),
            ],
            const SizedBox(height: 10),
            if (phase != LumoCallPhase.paused) _controls(),
          ],
        );
        final content = wide && !activelyTracing
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: stage,
                    ),
                  ),
                  Expanded(
                    flex: 7,
                    child: SingleChildScrollView(
                      physics: _tracePointerDown && phase != LumoCallPhase.paused
                          ? const NeverScrollableScrollPhysics() : null,
                      padding: const EdgeInsets.all(12),
                      child: work,
                    ),
                  ),
                ],
              )
            : SingleChildScrollView(
                // Don't reuse the scroll position of the mic or text box
                // for a newly opened board. On narrow screens that position
                // can leave the stylus and first stroke under the app bar.
                key: ValueKey(activelyTracing
                    ? 'lumo-call-scroll-tracing'
                    : 'lumo-call-scroll-conversation'),
                physics: _tracePointerDown && phase != LumoCallPhase.paused
                    ? const NeverScrollableScrollPhysics() : null,
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [stage, const SizedBox(height: 8), work],
                ),
              );
        return LumoBoardPointing(
          quiet: _quiet || phase == LumoCallPhase.paused ||
              (phase != LumoCallPhase.explaining && _traceSymbols == null),
          // Let the actual paw and board highlight explain, not a ray from a
          // fixed estimate of the paw's position.
          drawGuideLine: false,
          child: content,
        );
      },
    );
  }

  /// Rechtzeitiger Restzeit-Hinweis (Server-Warnschwelle, sonst 60 s).
  String? _timeWarning(Duration remaining) {
    if (_session.ended) return null;
    final threshold = Duration(seconds: _link?.status?.warnAtSeconds ?? 60);
    if (remaining > threshold || remaining.isNegative) return null;
    return remaining.inSeconds <= 10
        ? 'Gleich verabschiedet sich LUMO.'
        : 'Noch ${_mmss(remaining)} – dann verabschiedet sich LUMO.';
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
        style: _white.copyWith(fontSize: 16),
      ),
    );
  }

  Widget _subtitleCard() => Semantics(
        liveRegion: true,
        child: LumoHoloCaption(
          key: const ValueKey('lumo-call-subtitle'),
          child: Text(_subtitle.isEmpty ? '…' : _subtitle, style: _white),
        ),
      );

  Widget _answerCards(List<int> choices) => Wrap(
        alignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final (i, n) in choices.indexed)
            LumoHoloFlyIn(
              flyInId: Object.hashAll(choices),
              index: i,
              reduceMotion: _quiet,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 88, minHeight: 64),
                child: FilledButton(
                  key: ValueKey('lumo-call-answer-$n'),
                  onPressed:
                      _session.phase == LumoCallPhase.processing || !_canAnswer
                          ? null
                          : () => _answer(n),
                  child: Text('$n', style: const TextStyle(fontSize: 28)),
                ),
              ),
            ),
        ],
      );

  Widget _starters() => Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          _starter(
            '13 − 5',
            () => _startLesson(LumoCallLesson.callExample(times: false)),
          ),
          _starter(
            '2 × 4',
            () => _startLesson(LumoCallLesson.callExample(times: true)),
          ),
          _starter('7 + 5', () => _startLesson(LumoCallLesson.bridgeTen(7, 5))),
          _starter(
            '3 × 4',
            () => _startLesson(LumoCallLesson.multiplication(3, 4)),
          ),
          _starter(
              'Fünferreihe', () => _startLesson(LumoCallLesson.timesTable(5))),
          _starter(
            'Silben: Banane',
            () => _startLesson(LumoCallLesson.syllables('Banane')),
          ),
          // Lumos Schreibtafel war bisher nur über einen getippten Satz wie
          // „Wie schreibt man A?“ erreichbar. Jetzt gibt es einen Knopf.
          _starter(
            'Lumo schreibt vor',
            () => unawaited(_pickTraceSymbol()),
            key: const ValueKey('lumo-call-trace-start'),
            icon: Icons.draw_rounded,
          ),
        ],
      );

  /// Lumos Schreibtafel braucht weder Mikrofon noch Internet noch Minuten:
  /// Sie ist vor dem Gespräch und auch ohne freigegebenen Anruf erreichbar.
  Widget _traceLessonButton(Key key) => OutlinedButton.icon(
        key: key,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size(48, 56),
          side: const BorderSide(color: Color(0xFFFFD675), width: 1.4),
        ),
        onPressed:
            _editingPolicy ? null : () => unawaited(_openTraceLessonPage()),
        icon: const Icon(Icons.draw_rounded, color: Color(0xFFFFD675)),
        label: const Text('Lumo schreibt vor'),
      );

  /// Schreibstunde an Lumos Tafel ohne laufenden Anruf.
  Future<void> _openTraceLessonPage() async {
    final symbol = await LumoTraceSymbolPicker.show(context);
    if (!mounted || symbol == null) return;
    await Navigator.of(context).push<void>(LumoTraceLessonPage.route(
        [symbol],
        voiceEnabled: widget.appState.state.settings.voiceEnabled));
  }

  Future<void> _pickTraceSymbol() async {
    final symbol = await LumoTraceSymbolPicker.show(context);
    if (!mounted || symbol == null || _session.ended) return;
    _openTraceCoach([symbol]);
  }

  Widget _starter(String label, VoidCallback onTap,
          {Key? key, IconData? icon}) =>
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
        child: icon == null
            ? OutlinedButton(
                key: key,
                onPressed: onTap,
                child: Text(label, style: const TextStyle(color: Colors.white)),
              )
            : OutlinedButton.icon(
                key: key,
                onPressed: onTap,
                icon: Icon(icon, color: LumoVisualTokens.gold),
                label: Text(label,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w800)),
              ),
      );

  Widget _textRow() => Row(
        children: [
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
        ],
      );

  Widget _controls() {
    ButtonStyle s() => OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          side: const BorderSide(color: Colors.white54),
        );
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
        b('Pause', Icons.pause, () {
          _handsFree = false;
          _stopVoice();
          _session.onBackground();
        }),
        b('Noch einmal', Icons.replay_rounded, _repeat),
        b(
          _session.slow ? 'Normal' : 'Langsamer',
          Icons.slow_motion_video_rounded,
          _slower,
        ),
        b('Anders erklären', Icons.lightbulb_outline_rounded, _different),
        b('Unterbrechen', Icons.pan_tool_rounded, _interrupt),
        b(
          _session.muted ? 'Ton an' : 'Stumm',
          _session.muted ? Icons.volume_up_rounded : Icons.volume_off_rounded,
          _mute,
        ),
        FilledButton.icon(
          key: const ValueKey('lumo-call-hangup'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 56),
            backgroundColor: const Color(0xFFC62828),
          ),
          onPressed: _hangUp,
          icon: const Icon(Icons.call_end_rounded),
          label: const Text('Auflegen'),
        ),
      ],
    );
  }
}
