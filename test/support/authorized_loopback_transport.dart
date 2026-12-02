import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/core/lumo_external_service_policy.dart';

/// Preserve transport assertions with an explicit, local-only test approval.
/// Default-candidate privacy tests deliberately use the ordinary [test].
void authorizedLoopbackTest(
    String description, FutureOr<void> Function() body) {
  test(description,
      () => LumoExternalServicePolicy.runLoopbackTransportTest(body));
}

void authorizedLoopbackWidgetTest(String description, WidgetTesterCallback body,
    {Timeout? timeout}) {
  testWidgets(
      description,
      (tester) => LumoExternalServicePolicy.runLoopbackTransportTest(
          () => body(tester)),
      timeout: timeout);
}
