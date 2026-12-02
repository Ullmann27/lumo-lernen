import hashlib
import json
import os
from pathlib import Path
import signal
import subprocess
import sys
import threading
import time

ROOT = Path('/dev/shm/lumo-ai-release-gate-20261130/host')
EVIDENCE = ROOT.parent / 'evidence'
FLUTTER = Path('/workspace/scratch/2c007901863c/runtime/flutter-local/flutter/bin/flutter')
PUB_CACHE = '/workspace/scratch/e8eb9d539d2f/runtime/pub-cache'
TESTS = [
    'test/external_service_candidate_test.dart',
    'test/external_service_transport_confinement_test.dart',
    'test/external_service_candidate_widget_test.dart',
    'test/ai_health_regression_test.dart',
    'test/ai_transport_regression_test.dart',
    'test/lumo_sulafat_client_test.dart',
    'test/lumo_speech_readiness_test.dart',
    'test/lumo_voice_clips_test.dart',
    'test/lumo_conversation_playback_ownership_test.dart',
    'test/lumo_free_voice_test.dart',
    'test/lumo_context_conversation_test.dart',
    'test/lumo_learning_dialogue_contract_test.dart',
    'test/tutoring/learning_profile_boundaries_test.dart',
    'test/parents/parent_report_request_privacy_test.dart',
    'test/parents/learning_dna_dashboard_evidence_test.dart',
    'test/parents/lumo_insight_kennzahlen_test.dart',
    'test/design/lumo_agent_hologlass_layout_test.dart',
    'test/lumo_agent_half_duplex_completion_test.dart',
    'test/lumo_voice_settings_capture_test.dart',
    'test/app_settings_ai_mode_test.dart',
]


def memory_available():
    for line in Path('/proc/meminfo').read_text().splitlines():
        if line.startswith('MemAvailable:'):
            return int(line.split()[1]) * 1024
    raise RuntimeError('MemAvailable missing')


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    name = sys.argv[1]
    output = EVIDENCE / name
    output.mkdir(parents=True, exist_ok=False)
    tests = sys.argv[2:] or TESTS
    source = subprocess.check_output(['git', 'rev-parse', 'HEAD'], cwd=ROOT, text=True).strip()
    dirty = subprocess.check_output(['git', 'status', '--porcelain', '--untracked-files=no'], cwd=ROOT, text=True)
    if dirty:
        raise RuntimeError('Freeze is not clean: ' + dirty)
    changed = subprocess.check_output(['git', 'diff', '--name-only',
        '8046097e3bce3f1fb9852cac851163b7e385e78d', source, '--', 'lib', 'test'], cwd=ROOT, text=True).splitlines()
    before = {rel: sha(ROOT / rel) for rel in changed}
    package_path = ROOT / '.dart_tool/package_config.json'
    packages = json.loads(package_path.read_text())
    app = next(item for item in packages['packages'] if item['name'] == 'lumo_lernen')
    if app['rootUri'] != '../' or (package_path.parent / app['rootUri']).resolve() != ROOT:
        raise RuntimeError('Package configuration points outside the frozen source')
    command = [str(FLUTTER), 'test', '--no-pub', '--machine', '--concurrency=1', '--timeout=60s', *tests]
    report = {
        'source': source, 'base': '8046097e3bce3f1fb9852cac851163b7e385e78d',
        'command': command, 'cwd': str(ROOT), 'source_sha256_before': before,
        'package_config_path': str(package_path), 'package_config_sha256': sha(package_path),
        'package_root': str(ROOT), 'pubspec_sha256': sha(ROOT / 'pubspec.yaml'),
        'lockfile_sha256': sha(ROOT / 'pubspec.lock'),
        'start_threshold_bytes': 2 * 1024 ** 3,
        'runtime_reserve_bytes': 900 * 1024 ** 2,
        'max_wait_seconds': 45, 'max_run_seconds': 900,
        'resource_samples': [], 'executed': False,
    }
    (output / 'start.json').write_text(json.dumps(report, indent=2) + '\n')
    started_wait = time.monotonic()
    consecutive = 0
    while time.monotonic() - started_wait <= 45:
        available = memory_available()
        report['resource_samples'].append({'phase': 'waiting', 'seconds': round(time.monotonic()-started_wait, 2), 'available_bytes': available})
        with (output / 'resources.jsonl').open('a') as resource_log:
            resource_log.write(json.dumps(report['resource_samples'][-1]) + '\n')
        consecutive = consecutive + 1 if available >= report['start_threshold_bytes'] else 0
        if consecutive >= 3:
            break
        time.sleep(1)
    if consecutive < 3:
        report['status'] = 'BLOCKED_RESOURCE_BEFORE_FLUTTER'
        (output / 'result.json').write_text(json.dumps(report, indent=2) + '\n')
        print(report['status'], 'MemAvailable', memory_available(), flush=True)
        return 2
    env = dict(os.environ, PUB_CACHE=PUB_CACHE, BOT='true', CI='true',
        FLUTTER_SUPPRESS_ANALYTICS='true', LUMO_CANDIDATE_POLICY_CAPTURES=str(output / 'ui'))
    report['executed'] = True
    (output / 'start.json').write_text(json.dumps(report, indent=2) + '\n')
    print('Starting frozen Flutter checks:', source, 'tests', len(tests), flush=True)
    started = time.monotonic()
    process = subprocess.Popen(command, cwd=ROOT, env=env, text=True,
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, start_new_session=True)
    stopped = threading.Event()
    reasons = []
    abort_requested = threading.Event()
    last_output = [time.monotonic()]

    def monitor():
        while not stopped.wait(.5):
            available = memory_available()
            elapsed = time.monotonic() - started
            report['resource_samples'].append({'phase': 'running', 'seconds': round(elapsed, 2), 'available_bytes': available})
            with (output / 'resources.jsonl').open('a') as resource_log:
                resource_log.write(json.dumps(report['resource_samples'][-1]) + '\n')
            failed_compile = abort_requested.is_set()
            external_stop = (output / 'STOP').exists()
            stalled = time.monotonic() - last_output[0] > 180
            if not failed_compile and not external_stop and not stalled and available >= report['runtime_reserve_bytes'] and elapsed <= report['max_run_seconds']:
                continue
            reasons.append('SOURCE_COMPILE_FAILURE' if failed_compile else 'OWNER_STOP' if external_stop else 'RUNNER_STALLED' if stalled else 'RESOURCE_RESERVE' if available < report['runtime_reserve_bytes'] else 'RUN_TIMEOUT')
            try:
                os.killpg(process.pid, signal.SIGTERM)
                if not stopped.wait(3):
                    os.killpg(process.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
            return

    watcher = threading.Thread(target=monitor, daemon=True)
    watcher.start()
    names = {}
    results = {}
    errors = []
    done = False
    with (output / 'flutter-machine.jsonl').open('w') as log:
        for line in process.stdout:
            last_output[0] = time.monotonic()
            log.write(line)
            log.flush()
            try:
                event = json.loads(line)
            except json.JSONDecodeError:
                continue
            if not isinstance(event, dict):
                # Flutter's service protocol also emits JSON arrays. Only
                # package:test's object events carry test verdicts.
                continue
            kind = event.get('type')
            if kind == 'testStart':
                names[event['test']['id']] = event['test']['name']
            elif kind == 'testDone':
                results[event['testID']] = event
                if len(results) % 25 == 0:
                    print('Completed test events', len(results), flush=True)
            elif kind == 'error':
                errors.append(event)
                print('Test error:', str(event.get('error', ''))[:220], flush=True)
                if 'Compilation failed' in str(event.get('error', '')):
                    abort_requested.set()
            elif kind == 'done':
                done = event.get('success') is True
    code = process.wait()
    stopped.set()
    watcher.join(timeout=1)
    after = {rel: sha(ROOT / rel) for rel in changed}
    failed = [names.get(i, str(i)) for i, result in results.items() if result.get('result') != 'success']
    skipped = [names.get(i, str(i)) for i, result in results.items() if result.get('skipped')]
    passed = sum(result.get('result') == 'success' and not result.get('skipped') and not result.get('hidden') for result in results.values())
    report.update(exit_code=code, seconds=round(time.monotonic()-started, 3),
        runner_success=done, passed=passed, failed=failed, skipped=skipped, errors=errors,
        resource_stops=reasons, source_sha256_after=after, source_unchanged=after == before)
    report['status'] = 'PASS' if code == 0 and done and passed and not failed and not skipped and not errors and not reasons and after == before else 'FAIL'
    (output / 'result.json').write_text(json.dumps(report, indent=2) + '\n')
    print(report['status'], 'passed', passed, 'failed', len(failed), 'skipped', len(skipped),
        'seconds', report['seconds'], 'resource_stops', reasons, flush=True)
    return 0 if report['status'] == 'PASS' else 1


if __name__ == '__main__':
    raise SystemExit(main())
