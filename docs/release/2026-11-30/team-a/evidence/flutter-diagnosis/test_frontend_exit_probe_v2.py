"""V2 protocol checks plus a real signal-callback log I/O failure."""
from __future__ import annotations

import hashlib
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import tempfile
import time

import test_frontend_exit_probe as shared

HERE = Path(__file__).resolve().parent
shared.STARTER = HERE / 'frontend_exit_probe_v2.dart'


def signal_log_failure() -> dict:
    with tempfile.TemporaryDirectory(prefix='lumo-frontend-log-failure-') as name:
        directory = Path(name)
        environment = dict(os.environ,
            BOT='true', DART_SUPPRESS_ANALYTICS='true',
            LUMO_DIAG_FRONTEND_EXECUTABLE=sys.executable,
            LUMO_DIAG_FRONTEND_PREFIX_JSON=json.dumps(['-c', 'import time; time.sleep(20)']),
            LUMO_DIAG_FRONTEND_LOG_DIR=str(directory))
        started = time.monotonic()
        process = subprocess.Popen([str(shared.DART), str(shared.STARTER)],
            env=environment, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
            stderr=subprocess.PIPE, start_new_session=True)
        try:
            while True:
                observed = shared.events(directory)
                child = next((e for e in observed if e['event'] == 'child_started'), None)
                if child is not None:
                    break
                if process.poll() is not None or time.monotonic()-started > 8:
                    raise AssertionError('Owned diagnostic child did not start')
                time.sleep(.02)
            path = next(directory.glob('frontend-*/events.jsonl'))
            path.rename(path.with_name('events-before-injected-failure.jsonl'))
            # A directory at the log file path forces a real EISDIR write error,
            # including when the container user has elevated filesystem rights.
            path.mkdir()
            os.kill(child['wrapper_pid'], signal.SIGTERM)
            stdout, stderr = process.communicate(timeout=8)
            assert process.returncode == 70, (process.returncode, stderr)
            assert stdout == b'', stdout
            assert stderr == b'LUMO diagnostic starter: diagnostic log write failed.\n', stderr
            try:
                os.kill(child['child_pid'], 0)
            except ProcessLookupError:
                child_reaped = True
            else:
                raise AssertionError('Owned child survived the failed signal log')
            return {
                'case': 'signal_callback_log_write_failure', 'passed': True,
                'injected_error': 'EISDIR at owned signal log path',
                'process_exit_code': process.returncode,
                'owned_child_terminated_and_reaped': child_reaped,
                'pre_failure_events': observed,
                'stderr': stderr.decode(),
                'seconds': round(time.monotonic()-started, 3),
            }
        finally:
            if process.poll() is None:
                os.killpg(process.pid, signal.SIGKILL)
                process.wait(timeout=5)


def main() -> None:
    cases = [
        shared.run_case('arguments_and_stdio',
            'import sys,json; data=sys.stdin.buffer.read(); '
            'sys.stdout.buffer.write(json.dumps(sys.argv[1:],ensure_ascii=False).encode()+b"\\n"+data); '
            'sys.stderr.buffer.write(b"diagnostic-stderr\\x00\\n")',
            arguments=['--sdk-root', '/literal path/ü', '', '$() `literal`', 'line\nbreak'],
            payload=b'compiler-protocol\x00\xff\naccept\nreset\n'),
        shared.run_case('nonzero_exit', 'import sys; sys.exit(7)', expected_code=7),
        shared.run_case('child_signal', 'import os,signal; os.kill(os.getpid(),signal.SIGTERM)',
            expected_code=143, expected_signal=15),
        shared.run_case('wrapper_signal', 'import time; time.sleep(20)',
            expected_code=143, expected_signal=15, signal_wrapper=True),
        signal_log_failure(),
    ]
    report = {
        'schema': 'lumo.frontend-starter-smoke/v2',
        'scope': 'Small external starter and harmless newly created own children; no Flutter compiler',
        'sdk_modified': False, 'product_modified': False,
        'passed': len(cases), 'failed': 0, 'cases': cases,
        'sources': {str(p): hashlib.sha256(p.read_bytes()).hexdigest()
                    for p in [shared.STARTER, Path(__file__), Path(shared.__file__)]},
        'v1_preserved_sha256': hashlib.sha256((HERE/'frontend_exit_probe.dart').read_bytes()).hexdigest(),
    }
    (HERE/'frontend-exit-probe-v2-smoke.json').write_text(
        json.dumps(report, ensure_ascii=False, indent=2)+'\n')
    print(json.dumps({'passed': len(cases), 'failed': 0, 'sources': report['sources']}))


if __name__ == '__main__':
    main()
