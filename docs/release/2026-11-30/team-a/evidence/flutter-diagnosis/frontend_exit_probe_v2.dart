import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// A diagnostic starter for Flutter's existing frontend-server-starter-path.
/// It observes only the child it creates. Compiler protocol streams are inherited
/// byte-for-byte; diagnostic records never go to compiler stdout.
Future<void> main(List<String> arguments) async {
  final environment = Platform.environment;
  final executable = environment['LUMO_DIAG_FRONTEND_EXECUTABLE'];
  final logDirectory = environment['LUMO_DIAG_FRONTEND_LOG_DIR'];
  late final List<String> prefix;
  late final File log;
  try {
    final decoded = jsonDecode(
        environment['LUMO_DIAG_FRONTEND_PREFIX_JSON'] ?? '[]');
    if (executable == null ||
        !executable.startsWith('/') ||
        FileSystemEntity.typeSync(executable) != FileSystemEntityType.file ||
        logDirectory == null ||
        !logDirectory.startsWith('/') ||
        !Directory(logDirectory).existsSync() ||
        decoded is! List ||
        decoded.any((value) => value is! String || value.contains('\u0000'))) {
      throw const FormatException('Invalid diagnostic starter configuration.');
    }
    prefix = decoded.cast<String>();
    final directory = Directory(logDirectory)
        .resolveSymbolicLinksSync();
    // Each invocation owns a fresh directory, including compiler restarts.
    final owned = Directory(directory).createTempSync('frontend-$pid-');
    log = File('${owned.path}/events.jsonl');
  } catch (_) {
    stderr.writeln('LUMO diagnostic starter: invalid configuration.');
    exit(64);
  }

  var diagnosticWriteFailed = false;
  void record(Map<String, Object?> event) {
    try {
      log.writeAsStringSync(
        '${jsonEncode({
          'schema': 'lumo.frontend-process-exit/v2',
          'utc': DateTime.now().toUtc().toIso8601String(),
          'wrapper_pid': pid,
          ...event,
        })}\n',
        mode: FileMode.append,
        flush: true,
      );
    } catch (_) {
      // Signal callbacks execute outside the outer try/catch. Do not lose
      // child ownership on an asynchronous diagnostic I/O failure.
      if (!diagnosticWriteFailed) {
        stderr.writeln('LUMO diagnostic starter: diagnostic log write failed.');
      }
      diagnosticWriteFailed = true;
    }
  }

  Process? child;
  final receivedSignals = <int>[];
  final subscriptions = <StreamSubscription<ProcessSignal>>[];
  try {
    record({
      'event': 'wrapper_started',
      'executable': executable,
      'resolved_executable': File(executable!).resolveSymbolicLinksSync(),
      'prefix_argument_count': prefix.length,
      'forwarded_argument_count': arguments.length,
      'stdio': 'inheritStdio',
      'argument_values_logged': false,
      'complete_environment_logged': false,
    });
    if (diagnosticWriteFailed) {
      await stderr.flush();
      exit(70);
    }
    for (final signal in [ProcessSignal.sigterm, ProcessSignal.sigint]) {
      subscriptions.add(signal.watch().listen((received) {
        receivedSignals.add(received.signalNumber);
        final forwarded = child?.kill(received);
        record({
          'event': 'wrapper_signal',
          'signal': received.signalNumber,
          'child_pid': child?.pid,
          'forwarded': forwarded,
        });
      }));
    }
    child = await Process.start(
      executable,
      [...prefix, ...arguments],
      mode: ProcessStartMode.inheritStdio,
    );
    record({'event': 'child_started', 'child_pid': child.pid});
    if (diagnosticWriteFailed) child.kill(ProcessSignal.sigterm);
    // A signal can arrive while asynchronous Process.start is completing.
    for (final number in receivedSignals) {
      child.kill(number == ProcessSignal.sigterm.signalNumber
          ? ProcessSignal.sigterm
          : ProcessSignal.sigint);
    }
    final code = await child.exitCode;
    final wrapperCode = code < 0 ? 128 - code : code;
    record({
      'event': 'child_exited',
      'child_pid': child.pid,
      'child_exit_code': code,
      'child_signal': code < 0 ? -code : null,
      'wrapper_exit_code': diagnosticWriteFailed ? 70 : wrapperCode,
      'diagnostic_write_failed': diagnosticWriteFailed,
      'wrapper_received_signals': receivedSignals,
    });
    for (final subscription in subscriptions) {
      await subscription.cancel();
    }
    await stderr.flush();
    exit(diagnosticWriteFailed ? 70 : wrapperCode);
  } on ProcessException catch (error) {
    record({
      'event': 'child_start_failed',
      'os_error_code': error.errorCode,
    });
    stderr.writeln('LUMO diagnostic starter: child startup failed.');
    exit(70);
  } catch (_) {
    child?.kill(ProcessSignal.sigterm);
    stderr.writeln('LUMO diagnostic starter: diagnostic infrastructure failed.');
    exit(70);
  }
}
