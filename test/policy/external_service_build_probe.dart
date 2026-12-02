import '../../lib/core/lumo_external_service_policy.dart';

void main(List<String> arguments) {
  if (arguments.length != 1 ||
      !const ['allow-test', 'deny-test'].contains(arguments.single)) {
    throw ArgumentError('Expected allow-test or deny-test.');
  }
  var ran = false;
  var denied = false;
  try {
    LumoExternalServicePolicy.runLoopbackTransportTest(() {
      ran = LumoExternalServicePolicy.current
          .allows(Uri.parse('http://127.0.0.1:1'));
    });
  } on StateError {
    denied = true;
  }
  final expectDeny = arguments.single == 'deny-test';
  if (denied != expectDeny ||
      ran == expectDeny ||
      !LumoExternalServicePolicy.current.isCandidateLocked) {
    throw StateError('Build mode did not enforce the candidate/test boundary.');
  }
  print(
      'PASS: ${arguments.single}; candidate remains locked outside the test zone.');
}
