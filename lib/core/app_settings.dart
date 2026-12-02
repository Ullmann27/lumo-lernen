class AppSettings {
  /// Standard-Basis-URL fuer den Lumo-AI-Proxy.
  /// Diese URL ist oeffentlich und enthaelt keine Geheimnisse.
  /// Der OpenAI-API-Key liegt ausschliesslich auf dem Render-Server.
  /// Eltern duerfen die URL aendern, aber sie ist standardmaessig
  /// vorausgefuellt, damit Heinz sie nicht jedes Mal eintragen muss.
  static const String defaultAiProxyUrl = 'https://lumo-ai-proxy.onrender.com';

  /// Set only after a real relay has been deployed and verified.
  static const String defaultKartOnlineUrl = '';

  const AppSettings({
    this.dailyGoal = 3,
    this.requireDailyMissionForGames = false,
    this.missionTasksPerStation = 4,
    this.soundEnabled = true,
    this.voiceEnabled = true,
    this.autoReadEnabled = true,
    this.cloudVoiceEnabled = false,
    this.localVoiceLicenseAccepted = false,
    this.microphoneEnabled = false,
    this.scannerEnabled = false,
    this.aiProxyEnabled = false,
    this.aiLearningMode = AiLearningMode.chatOnly,
    this.aiProxyUrl = defaultAiProxyUrl,
    this.reduceAnimations = false,
    this.largeText = false,
    this.calmMode = false,
    this.learningMode = LearningMode.normal,
    this.voiceRate = 0.35,
    this.voicePitch = 1.0,
    this.lanPlayEnabled = false,
    this.ghostDuelEnabled = false,
    this.kartOnlineEnabled = false,
    this.kartOnlineUrl = defaultKartOnlineUrl,
  });
  final int dailyGoal;
  final bool requireDailyMissionForGames;
  final int missionTasksPerStation;
  final bool soundEnabled;
  final bool voiceEnabled;
  final bool autoReadEnabled;

  /// Parent-controlled transfer of the currently spoken text to the Sulafat TTS server.
  final bool cloudVoiceEnabled;
  // Saved consent is preserved for migration. It cannot override the separate
  // candidate/provider policy enforced before any online voice request.

  /// Adult assent to the local model's use terms. Never grants cloud, camera,
  /// microphone or premium consent; older saved settings safely default false.
  final bool localVoiceLicenseAccepted;
  final bool microphoneEnabled;
  final bool scannerEnabled;
  final bool aiProxyEnabled;
  final AiLearningMode aiLearningMode;
  final String aiProxyUrl;
  final bool reduceAnimations;
  final bool largeText;
  final bool calmMode;
  final LearningMode learningMode;
  final double voiceRate;
  final double voicePitch;

  /// Elternfreigabe: Lumo Kart darf im selben WLAN mit einem zweiten Gerät fahren
  /// (Raumcode, kein Internet, kein Chat). Vorgabe aus.
  final bool lanPlayEnabled;

  /// Elternfreigabe: Geister-Duell in Lumo Kart. Erst damit darf das Kind eine eigene
  /// Bestfahrt (Vorname, Kart, Fahrlinie) über das Teilen-Menü verschicken und Geister
  /// von Freunden öffnen. Vorgabe aus.
  final bool ghostDuelEnabled;

  /// Separate adult consent for encrypted Internet races with accepted friends.
  final bool kartOnlineEnabled;
  final String kartOnlineUrl;

  AppSettings copyWith({
    int? dailyGoal,
    bool? requireDailyMissionForGames,
    int? missionTasksPerStation,
    bool? soundEnabled,
    bool? voiceEnabled,
    bool? autoReadEnabled,
    bool? cloudVoiceEnabled,
    bool? localVoiceLicenseAccepted,
    bool? microphoneEnabled,
    bool? scannerEnabled,
    bool? aiProxyEnabled,
    AiLearningMode? aiLearningMode,
    String? aiProxyUrl,
    bool? reduceAnimations,
    bool? largeText,
    bool? calmMode,
    LearningMode? learningMode,
    double? voiceRate,
    double? voicePitch,
    bool? lanPlayEnabled,
    bool? ghostDuelEnabled,
    bool? kartOnlineEnabled,
    String? kartOnlineUrl,
  }) {
    return AppSettings(
      dailyGoal: dailyGoal ?? this.dailyGoal,
      requireDailyMissionForGames:
          requireDailyMissionForGames ?? this.requireDailyMissionForGames,
      missionTasksPerStation:
          missionTasksPerStation ?? this.missionTasksPerStation,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      voiceEnabled: voiceEnabled ?? this.voiceEnabled,
      autoReadEnabled: autoReadEnabled ?? this.autoReadEnabled,
      cloudVoiceEnabled: cloudVoiceEnabled ?? this.cloudVoiceEnabled,
      localVoiceLicenseAccepted:
          localVoiceLicenseAccepted ?? this.localVoiceLicenseAccepted,
      microphoneEnabled: microphoneEnabled ?? this.microphoneEnabled,
      scannerEnabled: scannerEnabled ?? this.scannerEnabled,
      aiProxyEnabled: aiProxyEnabled ?? this.aiProxyEnabled,
      aiLearningMode: aiLearningMode ?? this.aiLearningMode,
      aiProxyUrl: aiProxyUrl ?? this.aiProxyUrl,
      reduceAnimations: reduceAnimations ?? this.reduceAnimations,
      largeText: largeText ?? this.largeText,
      calmMode: calmMode ?? this.calmMode,
      learningMode: learningMode ?? this.learningMode,
      voiceRate: voiceRate ?? this.voiceRate,
      voicePitch: voicePitch ?? this.voicePitch,
      lanPlayEnabled: lanPlayEnabled ?? this.lanPlayEnabled,
      ghostDuelEnabled: ghostDuelEnabled ?? this.ghostDuelEnabled,
      kartOnlineEnabled: kartOnlineEnabled ?? this.kartOnlineEnabled,
      kartOnlineUrl: sanitizeKartOnlineUrl(kartOnlineUrl ?? this.kartOnlineUrl),
    );
  }

  Map<String, dynamic> toJson() => {
        'dailyGoal': dailyGoal,
        'requireDailyMissionForGames': requireDailyMissionForGames,
        'missionTasksPerStation': missionTasksPerStation,
        'soundEnabled': soundEnabled,
        'voiceEnabled': voiceEnabled,
        'autoReadEnabled': autoReadEnabled,
        'cloudVoiceEnabled': cloudVoiceEnabled,
        'localVoiceLicenseAccepted': localVoiceLicenseAccepted,
        'microphoneEnabled': microphoneEnabled,
        'scannerEnabled': scannerEnabled,
        'aiProxyEnabled': aiProxyEnabled,
        'aiLearningMode': aiLearningMode.name,
        'aiProxyUrl': aiProxyUrl,
        'reduceAnimations': reduceAnimations,
        'largeText': largeText,
        'calmMode': calmMode,
        'learningMode': learningMode.name,
        'voiceRate': voiceRate,
        'voicePitch': voicePitch,
        'lanPlayEnabled': lanPlayEnabled,
        'ghostDuelEnabled': ghostDuelEnabled,
        'kartOnlineEnabled': kartOnlineEnabled,
        'kartOnlineUrl': sanitizeKartOnlineUrl(kartOnlineUrl),
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      dailyGoal: _intIn(
        json['dailyGoal'],
        fallback: 3,
        allowed: const [3, 5, 10, 15],
      ),
      requireDailyMissionForGames:
          _bool(json['requireDailyMissionForGames'], fallback: false),
      missionTasksPerStation: _intIn(json['missionTasksPerStation'],
          fallback: 4, allowed: const [2, 4, 6]),
      soundEnabled: _bool(json['soundEnabled'], fallback: true),
      voiceEnabled: _bool(json['voiceEnabled'], fallback: true),
      autoReadEnabled: _bool(json['autoReadEnabled'], fallback: true),
      cloudVoiceEnabled: _bool(json['cloudVoiceEnabled'], fallback: false),
      localVoiceLicenseAccepted:
          _bool(json['localVoiceLicenseAccepted'], fallback: false),
      microphoneEnabled: _bool(json['microphoneEnabled'], fallback: false),
      scannerEnabled: _bool(json['scannerEnabled'], fallback: false),
      aiProxyEnabled: _bool(json['aiProxyEnabled'], fallback: false),
      aiLearningMode: AiLearningModeX.fromName(
        json['aiLearningMode'] is String
            ? json['aiLearningMode'] as String
            : null,
      ),
      aiProxyUrl: _safeProxyUrl(json['aiProxyUrl']),
      reduceAnimations: _bool(json['reduceAnimations'], fallback: false),
      largeText: _bool(json['largeText'], fallback: false),
      calmMode: _bool(json['calmMode'], fallback: false),
      learningMode: LearningModeX.fromName(json['learningMode'] is String
          ? json['learningMode'] as String
          : null),
      voiceRate: _doubleRange(
        json['voiceRate'],
        fallback: 0.35,
        min: 0.25,
        max: 0.55,
      ),
      voicePitch: _doubleRange(
        json['voicePitch'],
        fallback: 1.0,
        min: 0.85,
        max: 1.18,
      ),
      lanPlayEnabled: _bool(json['lanPlayEnabled'], fallback: false),
      ghostDuelEnabled: _bool(json['ghostDuelEnabled'], fallback: false),
      kartOnlineEnabled: _bool(json['kartOnlineEnabled'], fallback: false),
      kartOnlineUrl: sanitizeKartOnlineUrl(
        json['kartOnlineUrl'] is String
            ? json['kartOnlineUrl'] as String
            : defaultKartOnlineUrl,
      ),
    );
  }

  /// Internet identities are sent only to an explicitly configured TLS relay.
  /// Credentials, query strings and fragments are never accepted in its URL.
  static String sanitizeKartOnlineUrl(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty || value.length > 2048) return '';
    final securePrefix = RegExp(r'^wss://', caseSensitive: false);
    if (!securePrefix.hasMatch(value)) return '';
    // Dart normalizes an explicit :0 away for unknown URI schemes. Parse the
    // authority as HTTPS first so an invalid port cannot turn into a default.
    final uri = Uri.tryParse(value.replaceFirst(securePrefix, 'https://'));
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.hasPort && (uri.port < 1 || uri.port > 65535))) {
      return '';
    }
    return uri
        .replace(scheme: 'wss', path: uri.path.isEmpty ? '/ws' : uri.path)
        .toString();
  }

  static bool _bool(dynamic value, {required bool fallback}) =>
      value is bool ? value : fallback;

  static int _intIn(
    dynamic value, {
    required int fallback,
    required List<int> allowed,
  }) {
    final parsed = value is int ? value : int.tryParse(value?.toString() ?? '');
    if (parsed != null && allowed.contains(parsed)) return parsed;
    return fallback;
  }

  static double _doubleRange(
    dynamic value, {
    required double fallback,
    required double min,
    required double max,
  }) {
    final parsed = value is num
        ? value.toDouble()
        : double.tryParse(value?.toString() ?? '');
    if (parsed == null) return fallback;
    return parsed.clamp(min, max).toDouble();
  }

  static String _safeProxyUrl(dynamic value) {
    return sanitizeProxyUrl(value?.toString());
  }

  /// Public Helper, den die Settings-UI beim Eingeben aufrufen kann,
  /// damit eine Eltern-Eingabe sofort korrekt gespeichert wird:
  ///   - leer/ungueltig -> defaultAiProxyUrl
  ///   - /health, /chat oder Trailing-Slash am Ende -> entfernt
  static String sanitizeProxyUrl(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return defaultAiProxyUrl;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return defaultAiProxyUrl;
    }
    if (uri.scheme != 'https' && uri.scheme != 'http') return defaultAiProxyUrl;
    // Kinderfragen und Chat-Verläufe dürfen nie unverschlüsselt an einen
    // frei konfigurierbaren externen Server gesendet werden. HTTP bleibt
    // ausschließlich für lokale Entwicklungs-/Loopback-Tests erlaubt.
    if (uri.scheme == 'http' &&
        uri.host != 'localhost' &&
        uri.host != '127.0.0.1' &&
        uri.host != '::1') {
      return defaultAiProxyUrl;
    }
    if (uri.userInfo.isNotEmpty) return defaultAiProxyUrl;
    // Eingefuegte Health-Links enthalten oft '?' oder einen Fragment-Anker.
    // Nur der Pfad wird bereinigt; Query und Fragment gehoeren nicht zur Basis.
    final path = _stripWellKnownPaths(uri.path);
    return uri
        .replace(path: path, query: '', fragment: '')
        .toString()
        .replaceAll(RegExp(r'[?#]+$'), '');
  }

  /// Entfernt bekannte Endpunkt-Pfade aus einer Benutzer-URL,
  /// damit die App nur die Basis-URL speichert.
  ///
  /// Wenn Eltern versehentlich die /health-URL eintragen, wird das
  /// auf die Basis bereinigt - sonst wuerde /health spaeter doppelt
  /// als Chat-URL verwendet.
  /// Wenn Eltern /chat eintragen, wird das ebenfalls weggeschnitten,
  /// damit der Client nicht /chat/chat anhaengt.
  ///
  /// Trailing slashes werden ebenfalls entfernt.
  static String _stripWellKnownPaths(String raw) {
    var out = raw;
    // Wiederholt anwenden, falls /chat/health oder aehnlicher Unsinn drinsteckt
    var changed = true;
    while (changed) {
      changed = false;
      for (final suffix in const <String>['/health', '/chat', '/tasks', '/']) {
        if (out.endsWith(suffix)) {
          out = out.substring(0, out.length - suffix.length);
          changed = true;
        }
      }
    }
    return out;
  }
}

enum AiLearningMode { chatOnly, learningHelp, readingHelp, fullCoach }

extension AiLearningModeX on AiLearningMode {
  static AiLearningMode fromName(String? name) {
    return AiLearningMode.values.firstWhere(
      (mode) => mode.name == name,
      orElse: () => AiLearningMode.chatOnly,
    );
  }

  String get label {
    switch (this) {
      case AiLearningMode.chatOnly:
        return 'Nur KI-Chat';
      case AiLearningMode.learningHelp:
        return 'Chat und Aufgabenhilfe';
      case AiLearningMode.readingHelp:
        return 'Chat und Lesehilfe';
      case AiLearningMode.fullCoach:
        return 'Voller Lumo-Coach';
    }
  }

  String get description {
    switch (this) {
      case AiLearningMode.chatOnly:
        return 'Die KI antwortet nur im Chat-Modus.';
      case AiLearningMode.learningHelp:
        return 'Die KI darf Aufgaben kindgerecht erklaeren.';
      case AiLearningMode.readingHelp:
        return 'Die KI darf beim Lesen ruhig coachen.';
      case AiLearningMode.fullCoach:
        return 'Die KI darf Chat, Aufgaben, Lesen, Tests und Scanner unterstuetzen.';
    }
  }
}

enum LearningMode { easy, normal, challenge }

extension LearningModeX on LearningMode {
  static LearningMode fromName(String? name) {
    return LearningMode.values.firstWhere(
      (mode) => mode.name == name,
      orElse: () => LearningMode.normal,
    );
  }

  String get label {
    switch (this) {
      case LearningMode.easy:
        return 'Leicht';
      case LearningMode.normal:
        return 'Normal';
      case LearningMode.challenge:
        return 'Herausforderung';
    }
  }

  String get description {
    switch (this) {
      case LearningMode.easy:
        return 'mehr Hilfe, sanftere Aufgaben';
      case LearningMode.normal:
        return 'ausgewogenes Lernen';
      case LearningMode.challenge:
        return 'etwas schwerer und schneller';
    }
  }
}
