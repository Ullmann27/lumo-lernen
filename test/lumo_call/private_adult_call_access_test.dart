import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/tutoring/lumo_private_adult_call.dart';

void main() {
  test('private QA accepts only an explicit isolated HTTPS origin', () {
    expect(lumoPrivateAdultCallOrigin('https://lumo-qa-example.onrender.com'),
        isNotNull);
    for (final url in [
      '',
      'http://lumo-qa-example.onrender.com',
      'https://lumo-ai-proxy.onrender.com',
      'https://lumo-qa-example.onrender.com.not-the-provider.invalid',
      'https://tester@lumo-qa-example.onrender.com',
      'https://lumo-qa-example.onrender.com/path',
      'https://lumo-qa-example.onrender.com?token=wrong',
    ]) {
      expect(lumoPrivateAdultCallOrigin(url), isNull, reason: url);
    }
  });

  test('grant has a short lifetime, no identity data and revokes in RAM', () {
    final now = DateTime.utc(2026, 12, 9);
    final token = 'lumoqa1.${'A' * 43}';
    final raw = {
      'bearer': token,
      'expiresAt': now.add(const Duration(minutes: 5)).millisecondsSinceEpoch
    };
    expect(LumoPrivateAdultGrant.parse({...raw, 'extra': true}, now), isNull);
    expect(
        LumoPrivateAdultGrant.parse({...raw, 'bearer': 'static'}, now), isNull);
    expect(
        LumoPrivateAdultGrant.parse(raw, now.add(const Duration(minutes: 6))),
        isNull);
    final grant = LumoPrivateAdultGrant.parse(raw, now)!;
    expect(grant.tokenAt(now), token);
    expect(grant.tokenAt(now.add(const Duration(minutes: 5))), isNull);
    grant.clear();
    expect(grant.tokenAt(now), isNull);
  });
}
