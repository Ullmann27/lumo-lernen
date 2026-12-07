import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Elternfreigabe für „LUMO anrufen“. Standard ist aus. Es gibt keine Preise,
/// keine Käufe und keine Schlüssel; die Premium-Zuordnung ist nur ein frei
/// belegbares Etikett der Eltern.
class LumoCallParentPolicy {
  const LumoCallParentPolicy({
    this.approved = false,
    this.maxSession = const Duration(minutes: 10),
    this.dailyLimit = const Duration(minutes: 30),
    this.micApproved = false,
    this.externalProcessingApproved = false,
    this.premiumLabel,
  });

  final bool approved;
  final Duration maxSession;
  final Duration dailyLimit;

  /// Freigabe, dass das Kind das Mikrofon bewusst aktivieren darf.
  final bool micApproved;

  /// Externe Verarbeitung nur nach ausdrücklicher Elternentscheidung.
  final bool externalProcessingApproved;
  final String? premiumLabel;

  LumoCallParentPolicy copyWith({
    bool? approved,
    Duration? maxSession,
    Duration? dailyLimit,
    bool? micApproved,
    bool? externalProcessingApproved,
    String? premiumLabel,
  }) => LumoCallParentPolicy(
    approved: approved ?? this.approved,
    maxSession: maxSession ?? this.maxSession,
    dailyLimit: dailyLimit ?? this.dailyLimit,
    micApproved: micApproved ?? this.micApproved,
    externalProcessingApproved:
        externalProcessingApproved ?? this.externalProcessingApproved,
    premiumLabel: premiumLabel == null
        ? this.premiumLabel
        : (premiumLabel.isEmpty ? null : premiumLabel),
  );

  /// Restzeit heute; nie negativ.
  Duration remainingToday(Duration usedToday) {
    final left = dailyLimit - usedToday;
    return left.isNegative ? Duration.zero : left;
  }

  /// Obergrenze für dieses Gespräch: Gesprächsdauer und Restzeit des Tages.
  Duration allowanceFor(Duration usedToday) {
    final left = remainingToday(usedToday);
    return left < maxSession ? left : maxSession;
  }

  bool canStart(Duration usedToday) =>
      approved && allowanceFor(usedToday) > Duration.zero;

  Map<String, Object?> toJson() => {
    'approved': approved,
    'maxSessionSeconds': maxSession.inSeconds,
    'dailyLimitSeconds': dailyLimit.inSeconds,
    'micApproved': micApproved,
    'externalProcessingApproved': externalProcessingApproved,
    if (premiumLabel != null) 'premiumLabel': premiumLabel,
  };

  factory LumoCallParentPolicy.fromJson(Object? raw) {
    if (raw is! Map) return const LumoCallParentPolicy();
    int seconds(String key, int fallback, int max) {
      final v = raw[key];
      return v is int && v >= 0 && v <= max ? v : fallback;
    }

    final label = raw['premiumLabel'];
    return LumoCallParentPolicy(
      approved: raw['approved'] == true,
      maxSession: Duration(seconds: seconds('maxSessionSeconds', 600, 7200)),
      dailyLimit: Duration(seconds: seconds('dailyLimitSeconds', 1800, 28800)),
      micApproved: raw['micApproved'] == true,
      externalProcessingApproved: raw['externalProcessingApproved'] == true,
      premiumLabel: label is String && label.length <= 40 ? label : null,
    );
  }
}

/// Lokale Ablage je Kinderprofil. Gespeichert werden nur Freigaben und die
/// verbrauchte Sprechzeit, niemals Stimme oder Gesprächsinhalte.
class LumoCallPolicyRepository {
  LumoCallPolicyRepository({
    DateTime Function()? clock,
    this.internalTest = false,
  }) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final bool internalTest;

  String _scoped(String key) => internalTest ? 'internal_test_$key' : key;

  static String policyKey(String studentId) => 'lumo_call_policy_v1_$studentId';
  static String usageKey(String studentId, DateTime day) =>
      'lumo_call_usage_v1_${studentId}_'
      '${day.year.toString().padLeft(4, '0')}-'
      '${day.month.toString().padLeft(2, '0')}-'
      '${day.day.toString().padLeft(2, '0')}';

  Future<LumoCallParentPolicy> load(String studentId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_scoped(policyKey(studentId)));
    if (raw == null) return const LumoCallParentPolicy();
    try {
      return LumoCallParentPolicy.fromJson(jsonDecode(raw));
    } catch (_) {
      return const LumoCallParentPolicy();
    }
  }

  Future<void> save(String studentId, LumoCallParentPolicy policy) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(
      _scoped(policyKey(studentId)),
      jsonEncode(policy.toJson()),
    );
    if (!saved) throw StateError('Could not save LUMO call policy.');
  }

  Future<Duration> usedToday(String studentId) async {
    final prefs = await SharedPreferences.getInstance();
    return Duration(
      seconds: prefs.getInt(_scoped(usageKey(studentId, _clock()))) ?? 0,
    );
  }

  Future<void> addUsage(String studentId, Duration spent) async {
    if (spent <= Duration.zero) return;
    final prefs = await SharedPreferences.getInstance();
    final key = _scoped(usageKey(studentId, _clock()));
    if (!await prefs.setInt(key, (prefs.getInt(key) ?? 0) + spent.inSeconds)) {
      throw StateError('Could not save LUMO call usage.');
    }
  }
}
