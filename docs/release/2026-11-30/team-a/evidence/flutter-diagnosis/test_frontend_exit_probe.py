"""Exercise only harmless owned children; never starts Flutter or its compiler."""
from __future__ import annotations

import base64
import hashlib
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import time

HERE = Path(__file__).resolve().parent
STARTER = HERE / 'frontend_exit_probe.dart'
DART = Path('/workspace/scratch/2c007901863c/runtime/flutter-local/flutter/bin/cache/dart-sdk/bin/dart')


def events(directory: Path) -> list[dict]:
    return [json.loads(line) for path in directory.glob('frontend-*/events.jsonl')
            for line in path.read_text().splitlines()]


def run_case(name: str, code: str, *, arguments: list[str] | None = None,
             payload: bytes = b'', expected_code: int = 0,
             expected_signal: int | None = None, signal_wrapper: bool = False) -> dict:
    arguments = arguments or []
    with tempfile.TemporaryDirectory(prefix='lumo-frontend-probe-') as temporary:
        directory = Path(temporary)
        environment = dict(os.environ,
            BOT='true', DART_SUPPRESS_ANALYTICS='true',
            LUMO_DIAG_FRONTEND_EXECUTABLE=sys.executable,
            LUMO_DIAG_FRONTEND_PREFIX_JSON=json.dumps(['-c', code]),
            LUMO_DIAG_FRONTEND_LOG_DIR=str(directory))
        command = [str(DART), str(STARTER), *arguments]
        started = time.monotonic()
        process = subprocess.Popen(command, env=environment,
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
            start_new_session=True)
        try:
            if signal_wrapper:
                while True:
                    observed = events(directory)
                    child = next((e for e in observed if e['event'] == 'child_started'), None)
                    if child is not None:
                        # The target PID came from this freshly created wrapper's
                        # private log; no existing or foreign process is touched.
                        os.kill(child['wrapper_pid'], signal.SIGTERM)
                        break
                    if process.poll() is not None or time.monotonic() - started > 8:
                        raise AssertionError('Owned wrapper did not start its child')
                    time.sleep(.02)
            stdout, stderr = process.communicate(payload, timeout=8)
            observed = events(directory)
            final = next(e for e in observed if e['event'] == 'child_exited')
            assert process.returncode == expected_code, (name, process.returncode, stderr)
            assert final['wrapper_exit_code'] == expected_code, (name, final)
            assert final['child_signal'] == expected_signal, (name, final)
            assert final['child_exit_code'] == (-expected_signal if expected_signal else expected_code)
            assert final['wrapper_received_signals'] == ([15] if signal_wrapper else [])
            if name == 'arguments_and_stdio':
                expected = json.dumps(arguments, ensure_ascii=False).encode() + b'\n' + payload
                assert stdout == expected, (stdout, expected)
                assert stderr == b'diagnostic-stderr\x00\n', stderr
                first = observed[0]
                assert first['forwarded_argument_count'] == len(arguments)
                assert first['prefix_argument_count'] == 2
            else:
                assert stdout == b'', stdout
                assert stderr == b'', stderr
            return {'case': name, 'passed': True,
                    'seconds': round(time.monotonic()-started, 3),
                    'process_exit_code': process.returncode,
                    'stdout_base64': base64.b64encode(stdout).decode(),
                    'stderr_base64': base64.b64encode(stderr).decode(),
                    'events': observed}
        finally:
            if process.poll() is None:
                os.killpg(process.pid, signal.SIGKILL)
                process.wait(timeout=5)


def main() -> None:
    cases = [
        run_case('arguments_and_stdio',
                 'import sys,json; data=sys.stdin.buffer.read(); '
                 'sys.stdout.buffer.write(json.dumps(sys.argv[1:],ensure_ascii=False).encode()+b"\\n"+data); '
                 'sys.stderr.buffer.write(b"diagnostic-stderr\\x00\\n")',
                 arguments=['--sdk-root', '/literal path/ü', '', '$() `literal`', 'line\nbreak'],
                 payload=b'compiler-protocol\x00\xff\naccept\nreset\n'),
        run_case('nonzero_exit', 'import sys; sys.exit(7)', expected_code=7),
        run_case('child_signal', 'import os,signal; os.kill(os.getpid(),signal.SIGTERM)',
                 expected_code=143, expected_signal=15),
        run_case('wrapper_signal', 'import time; time.sleep(20)',
                 expected_code=143, expected_signal=15, signal_wrapper=True),
    ]
    report = {
        'schema': 'lumo.frontend-starter-smoke/v1',
        'scope': 'Small Dart starter and freshly created harmless Python children only',
        'flutter_compiler_started': False,
        'sdk_modified': False,
        'foreign_processes_touched': False,
        'dart': str(DART),
        'starter_sha256': hashlib.sha256(STARTER.read_bytes()).hexdigest(),
        'test_sha256': hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
        'passed': len(cases), 'failed': 0, 'cases': cases,
    }
    (HERE / 'frontend-exit-probe-smoke.json').write_text(
        json.dumps(report, ensure_ascii=False, indent=2)+'\n')
    print(json.dumps({key: report[key] for key in ['scope','passed','failed','starter_sha256']}))


if __name__ == '__main__':
    main()
