import 'dart:async';

/// Build policy for the current candidate, independent of saved parent choices.
///
/// No external AI, task or speech provider is approved for this candidate.
/// This applies to every distribution, including family, Play and an unknown
/// host. The Android distribution metadata controls updates, not provider
/// approval. A parent switch, URL, token or server health response cannot grant
/// that approval. Local learning, recordings and on-device speech are separate.
final class LumoExternalServicePolicy {
  const LumoExternalServicePolicy._({required bool loopbackTest})
      : _loopbackTest = loopbackTest;

  static const candidate = LumoExternalServicePolicy._(loopbackTest: false);
  static const _transportTest = LumoExternalServicePolicy._(loopbackTest: true);
  static final Object _testZoneKey = Object();
  final bool _loopbackTest;

  static LumoExternalServicePolicy get current =>
      Zone.current[_testZoneKey] as LumoExternalServicePolicy? ?? candidate;

  static const localHelpMessage =
      'Diese Version nutzt lokale Lernhilfen. Online-Chat, neue KI-Aufgaben '
      'und Online-Stimmen sind nicht freigeschaltet.';

  bool get isCandidateLocked => !_loopbackTest || !_debugTestExecution;

  /// Game networking is not approved for this candidate. This is independent
  /// of saved settings, distribution metadata and the AI loopback test zone.
  /// Manual ghost-file selection/sharing is a separate, user-initiated path.
  bool get kartOnlineAllowed => false;
  bool get kartLanAllowed => false;

  /// The sole alternate policy is for existing local transport regressions.
  /// It cannot reach a provider, perform DNS lookup or follow a redirect.
  bool allows(Uri? endpoint) {
    if (isCandidateLocked || endpoint == null) return false;
    return endpoint.scheme == 'http' &&
        endpoint.userInfo.isEmpty &&
        const {'127.0.0.1', '::1'}.contains(endpoint.host);
  }

  static bool get _debugTestExecution {
    if (const bool.fromEnvironment('dart.vm.product') ||
        const bool.fromEnvironment('dart.vm.profile')) return false;
    var assertionsEnabled = false;
    assert(() {
      assertionsEnabled = true;
      return true;
    }());
    return assertionsEnabled;
  }

  /// Test harness only; never called by application settings or startup.
  /// Original transport assertions run against an explicit loopback server.
  /// Release/profile builds reject the harness even if application code calls it.
  static T runLoopbackTransportTest<T>(T Function() body) {
    if (!_debugTestExecution) {
      throw StateError('Loopback transport tests require an assertion-enabled '
          'non-release, non-profile runtime.');
    }
    return runZoned(body, zoneValues: {_testZoneKey: _transportTest});
  }
}
