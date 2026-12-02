import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/lumo_external_service_policy.dart';

void main() {
  test('candidate permanently disables Internet and LAN races', () {
    expect(LumoExternalServicePolicy.candidate.kartOnlineAllowed, isFalse);
    expect(LumoExternalServicePolicy.candidate.kartLanAllowed, isFalse);
    expect(LumoExternalServicePolicy.current.kartOnlineAllowed, isFalse);
    expect(LumoExternalServicePolicy.current.kartLanAllowed, isFalse);
  });

  test('AI loopback tests cannot unlock game networking', () {
    LumoExternalServicePolicy.runLoopbackTransportTest(() {
      expect(LumoExternalServicePolicy.current.isCandidateLocked, isFalse);
      expect(LumoExternalServicePolicy.current.kartOnlineAllowed, isFalse);
      expect(LumoExternalServicePolicy.current.kartLanAllowed, isFalse);
      expect(
        LumoExternalServicePolicy.current
            .allows(Uri.parse('http://127.0.0.1/')),
        isTrue,
      );
      expect(
        LumoExternalServicePolicy.current
            .allows(Uri.parse('wss://kart.example.test/ws')),
        isFalse,
      );
    });
    expect(LumoExternalServicePolicy.current.isCandidateLocked, isTrue);
    expect(LumoExternalServicePolicy.current.kartOnlineAllowed, isFalse);
    expect(LumoExternalServicePolicy.current.kartLanAllowed, isFalse);
  });
}
