#!/usr/bin/env python3
"""Run the frozen, targeted integration suite with source and resource receipts."""
from __future__ import annotations

import hashlib
import argparse
import json
import os
from pathlib import Path
import shutil
import signal
import subprocess
import sys
import time

ROOT = Path('/tmp/lumo-release-a-20261130/host')
EVIDENCE = ROOT.parent / 'root-evidence'
FLUTTER = Path('/workspace/scratch/2c007901863c/runtime/flutter-local/flutter/bin/flutter')
PUB_CACHE = '/workspace/scratch/e8eb9d539d2f/runtime/pub-cache'
START_MEMORY = 2 * 1024 ** 3
RUNTIME_MEMORY = 900 * 1024 ** 2
START_DISK = 400 * 1024 ** 2
RUNTIME_DISK = 64 * 1024 ** 2


def git(*args: str) -> str:
    return subprocess.check_output(['git', *args], cwd=ROOT, text=True).strip()


def available_memory() -> int:
    for line in Path('/proc/meminfo').read_text().splitlines():
        if line.startswith('MemAvailable:'):
            return int(line.split()[1]) * 1024
    raise RuntimeError('No MemAvailable counter')


def source_manifest() -> dict[str, str]:
    paths = subprocess.check_output([
        'git', 'ls-files', '-z', '--', 'lib', 'test', 'assets', 'pubspec.yaml',
        'pubspec.lock', 'analysis_options.yaml', 'config', 'tools/auto_install',
    ], cwd=ROOT).decode().split('\0')
    return {
        name: hashlib.sha256((ROOT / name).read_bytes()).hexdigest()
        for name in sorted(p for p in paths if p)
    }


def write_json(path: Path, value: object) -> None:
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + '\n')


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('name')
    parser.add_argument('--diagnose-frontend', action='store_true')
    parser.add_argument('--tests-file', type=Path)
    parser.add_argument('--frontend-old-gen-mb', type=int, choices=[512])
    args = parser.parse_args()
    if args.frontend_old_gen_mb is not None and not args.diagnose_frontend:
        parser.error('A bounded compiler heap requires the reviewed diagnostic starter')
    output = EVIDENCE / args.name
    output.mkdir(exist_ok=False)
    tests_file = args.tests_file or EVIDENCE / 'integrated-flutter-test-files.json'
    tests = json.loads(tests_file.read_text())
    if git('status', '--porcelain', '--untracked-files=no'):
        raise RuntimeError('Frozen source is not clean')
    package_file = ROOT / '.dart_tool/package_config.json'
    package = next(p for p in json.loads(package_file.read_text())['packages']
                   if p['name'] == 'lumo_lernen')
    if package['rootUri'] != '../' or (package_file.parent / package['rootUri']).resolve() != ROOT:
        raise RuntimeError('Package configuration points outside the frozen source')
    before = source_manifest()
    write_json(output / 'source-before.json', before)
    command = [str(FLUTTER), '--no-version-check', '--suppress-analytics', 'test',
               '--no-pub', '--machine', '--concurrency=1', '--timeout=60s', *tests]
    diagnostic = args.diagnose_frontend
    diagnostic_environment = {}
    diagnostic_binding = None
    if diagnostic:
        starter = ROOT.parent / 'android-agent/flutter-run-diagnosis/frontend_exit_probe_v2.dart'
        expected_starter = '69724dce7b25415fd184d00daa4d85339f25a6d636e7ec43dd5570afdd33833e'
        if hashlib.sha256(starter.read_bytes()).hexdigest() != expected_starter:
            raise RuntimeError('Diagnostic starter differs from its reviewed freeze')
        sdk = FLUTTER.parent / 'cache/dart-sdk/bin'
        snapshot = sdk / 'snapshots/frontend_server_aot.dart.snapshot'
        if hashlib.sha256(snapshot.read_bytes()).hexdigest() != 'c538f3be137067d674993c36255e6b56ffcdf49a7cc867a6a7e850a2da46f045':
            raise RuntimeError('Original frontend snapshot identity differs')
        frontend_logs = output / 'frontend'
        frontend_logs.mkdir()
        command.insert(8, '--frontend-server-starter-path=' + str(starter))
        prefix = ([f'--old_gen_heap_size={args.frontend_old_gen_mb}']
                  if args.frontend_old_gen_mb is not None else []) + [str(snapshot)]
        diagnostic_environment = {
            'LUMO_DIAG_FRONTEND_EXECUTABLE': str(sdk / 'dartaotruntime'),
            'LUMO_DIAG_FRONTEND_PREFIX_JSON': json.dumps(prefix),
            'LUMO_DIAG_FRONTEND_LOG_DIR': str(frontend_logs),
        }
        diagnostic_binding = {'starter': str(starter), 'starter_sha256': expected_starter,
                              'original_snapshot': str(snapshot),
                              'snapshot_sha256': hashlib.sha256(snapshot.read_bytes()).hexdigest(),
                              'old_generation_heap_mb': args.frontend_old_gen_mb,
                              'source_and_sdk_modified': False,
                              'extra_process': 'Small Dart diagnostic starter; original compiler and arguments retained'}
    report = {
        'source_commit': git('rev-parse', 'HEAD'), 'source_tree': git('rev-parse', 'HEAD^{tree}'),
        'cwd': str(ROOT), 'command': command, 'test_files': tests,
        'test_selection_file': str(tests_file),
        'test_selection_sha256': hashlib.sha256(tests_file.read_bytes()).hexdigest(),
        'source_count': len(before),
        'source_manifest_sha256': hashlib.sha256((output / 'source-before.json').read_bytes()).hexdigest(),
        'package_config_sha256': hashlib.sha256(package_file.read_bytes()).hexdigest(),
        'start_memory_bytes': START_MEMORY, 'runtime_memory_bytes': RUNTIME_MEMORY,
        'start_disk_bytes': START_DISK, 'runtime_disk_bytes': RUNTIME_DISK,
        'max_wait_seconds': 45, 'max_run_seconds': 600,
        'executed': False, 'status': 'waiting_for_resources',
        'diagnostic_frontend': diagnostic_binding,
        'scope': 'Host Flutter tests with native/transport test boundaries; no Android installation or release acceptance',
    }
    write_json(output / 'execution.json', report)
    wait_started = time.monotonic()
    consecutive = 0
    with (output / 'resources.jsonl').open('w', buffering=1) as resources:
        def sample(phase: str, started: float) -> tuple[int, int]:
            memory, disk = available_memory(), shutil.disk_usage(ROOT).free
            resources.write(json.dumps({'phase': phase, 'seconds': round(time.monotonic()-started, 3),
                                        'available_memory_bytes': memory, 'free_disk_bytes': disk}) + '\n')
            return memory, disk

        while time.monotonic() - wait_started <= 45:
            memory, disk = sample('waiting', wait_started)
            consecutive = consecutive + 1 if memory >= START_MEMORY and disk >= START_DISK else 0
            if consecutive >= 3:
                break
            time.sleep(1)
        if consecutive < 3:
            report['status'] = 'blocked_before_flutter'
            write_json(output / 'execution.json', report)
            print(json.dumps({'status': report['status'], 'executed': False}), flush=True)
            return 2
        env = dict(os.environ, PUB_CACHE=PUB_CACHE, BOT='true', CI='true',
                   FLUTTER_SUPPRESS_ANALYTICS='true', DART_SUPPRESS_ANALYTICS='true',
                   LUMO_CANDIDATE_POLICY_CAPTURES=str(output / 'policy-ui'),
                   LUMO_TEAM_B_CAPTURE_DIR=str(output / 'workshop-ui'),
                   LUMO_TEACHER_CAPTURE=str(output / 'teacher-local-picture.png'))
        env.update(diagnostic_environment)
        report['executed'] = True
        report['status'] = 'running'
        write_json(output / 'execution.json', report)
        print(json.dumps({'status': 'running', 'commit': report['source_commit'], 'test_files': len(tests)}), flush=True)
        started = time.monotonic()
        abort_reason = None
        with (output / 'flutter-machine.jsonl').open('wb') as log:
            process = subprocess.Popen(command, cwd=ROOT, env=env, stdout=log,
                                       stderr=subprocess.STDOUT, start_new_session=True)
            while process.poll() is None:
                memory, disk = sample('running', started)
                if memory < RUNTIME_MEMORY:
                    abort_reason = 'available_memory_below_reserve'
                elif disk < RUNTIME_DISK:
                    abort_reason = 'free_disk_below_reserve'
                elif time.monotonic() - started > 600:
                    abort_reason = 'time_limit'
                elif (output / 'STOP').exists():
                    abort_reason = 'explicit_stop'
                if diagnostic and not abort_reason:
                    for frontend_log in (output / 'frontend').glob('*/events.jsonl'):
                        for line in frontend_log.read_text().splitlines():
                            try:
                                event = json.loads(line)
                            except json.JSONDecodeError:
                                continue
                            if event.get('event') == 'child_exited' and event.get('child_exit_code', 0) < 0:
                                abort_reason = 'frontend_compiler_signal_' + str(event['child_signal'])
                if abort_reason:
                    os.killpg(process.pid, signal.SIGTERM)
                    try:
                        process.wait(timeout=5)
                    except subprocess.TimeoutExpired:
                        os.killpg(process.pid, signal.SIGKILL)
                        process.wait()
                    break
                time.sleep(.5)
        report['exit_code'] = process.returncode
        report['seconds'] = round(time.monotonic()-started, 3)
        report['abort_reason'] = abort_reason
    after = source_manifest()
    report['source_differences'] = sorted(p for p in before.keys() | after.keys() if before.get(p) != after.get(p))
    report['source_unchanged'] = not report['source_differences']
    events, non_object_events, non_json_lines = [], 0, 0
    for line in (output / 'flutter-machine.jsonl').read_text(errors='replace').splitlines():
        try:
            event = json.loads(line)
        except json.JSONDecodeError:
            non_json_lines += 1
            continue
        if not isinstance(event, dict):
            non_object_events += 1
            continue
        events.append(event)
    outcomes = [e for e in events if e.get('type') == 'testDone']
    visible = [e for e in outcomes if not e.get('hidden')]
    done = [e for e in events if e.get('type') == 'done']
    errors = [e for e in events if e.get('type') == 'error']
    report['test_result'] = {
        'passed_visible': sum(e.get('result') == 'success' and not e.get('skipped') for e in visible),
        'failed_visible': sum(e.get('result') != 'success' for e in visible),
        'skipped_visible': sum(bool(e.get('skipped')) for e in visible),
        'failed_including_loading': sum(e.get('result') != 'success' for e in outcomes),
        'error_events': errors, 'final_done': done[-1] if done else None,
        'non_object_json_events': non_object_events, 'non_json_lines': non_json_lines,
    }
    passed = (report['exit_code'] == 0 and not abort_reason and report['source_unchanged']
              and bool(done) and done[-1].get('success') is True and not errors
              and visible and not any(e.get('result') != 'success' or e.get('skipped') for e in outcomes))
    report['status'] = 'passed' if passed else 'not_passed'
    write_json(output / 'execution.json', report)
    print(json.dumps({'status': report['status'], 'exit_code': report['exit_code'],
                      'seconds': report['seconds'], 'abort_reason': abort_reason,
                      'source_unchanged': report['source_unchanged'],
                      'passed': report['test_result']['passed_visible'],
                      'failed': report['test_result']['failed_visible'],
                      'skipped': report['test_result']['skipped_visible']}), flush=True)
    return 0 if passed else 1


if __name__ == '__main__':
    raise SystemExit(main())
