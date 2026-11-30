"""Run the existing Flutter tool on an isolated, source-bound LUMO test tree."""
from __future__ import annotations

import hashlib
import json
import os
from pathlib import Path
import signal
import subprocess
import time
from datetime import datetime, timezone


ROOT = Path('/run/lumo-workshop-tests-0530175-20261130')
OUT = Path('/workspace/scratch/a419059a55eb/workshop-integrated-review-20261130/flutter-run-4011bac-v3')
FLUTTER = Path('/workspace/library-files/lumo-production-a5882150/flutter/bin/flutter')
MIB = 1024 * 1024
PROCESS_BUDGET = 1792 * MIB
OUTPUT_BUDGET = 384 * MIB
GLOBAL_RESERVE = 512 * MIB


def sha(path: Path) -> str:
    value = hashlib.sha256()
    with path.open('rb') as stream:
        for data in iter(lambda: stream.read(MIB), b''):
            value.update(data)
    return value.hexdigest()


def memory_available() -> int:
    for line in Path('/proc/meminfo').read_text().splitlines():
        if line.startswith('MemAvailable:'):
            return int(line.split()[1]) * 1024
    raise RuntimeError('MemAvailable is not exposed')


def sources() -> dict[str, str]:
    paths = []
    for directory in ('lib', 'test'):
        paths.extend(path for path in (ROOT / directory).rglob('*') if path.is_file())
    paths.extend(ROOT / name for name in ('pubspec.yaml', 'pubspec.lock', '.dart_tool/package_config.json'))
    return {str(path.relative_to(ROOT)): sha(path) for path in sorted(paths)}


def session_memory(session: int) -> dict:
    processes = []
    for path in Path('/proc').iterdir():
        if not path.name.isdigit():
            continue
        try:
            stat = (path / 'stat').read_text()
            fields = stat[stat.rfind(')') + 2:].split()
            if int(fields[3]) != session:
                continue
            values = {}
            for line in (path / 'smaps_rollup').read_text().splitlines():
                name, _, value = line.partition(':')
                if name in ('Rss', 'Pss'):
                    values[name] = int(value.split()[0]) * 1024
            processes.append({'pid': int(path.name), 'start_ticks': fields[19], **values})
        except (FileNotFoundError, ProcessLookupError):
            continue
    return {'processes': processes, 'pss_bytes': sum(row.get('Pss', 0) for row in processes),
            'rss_bytes': sum(row.get('Rss', 0) for row in processes)}


def output_bytes() -> int:
    total = 0
    for root in (ROOT / 'build', ROOT / 'tmp-v3'):
        if root.is_dir():
            for path in root.rglob('*'):
                if path.is_file():
                    total += path.stat().st_size
    return total


def main() -> int:
    OUT.mkdir(parents=True, exist_ok=False)
    (ROOT / 'tmp-v3').mkdir(exist_ok=False)
    binding = json.loads((ROOT / 'ISOLATED_TEST_SOURCE.json').read_text())
    before = sources()
    (OUT / 'source-before.json').write_text(json.dumps(before, indent=2) + '\n')
    for row in binding['changed']:
        if before[row['path']] != row['sha256']:
            raise RuntimeError(f"Candidate source mismatch: {row['path']}")
    tests = [
        'test/learning/learning_workshop_catalog_test.dart',
        'test/learning/learning_workshop_math_coverage_test.dart',
        'test/learning/learning_workshop_models_test.dart',
        'test/learning/learning_workshop_place_value_continuity_test.dart',
        'test/learning/learning_workshop_navigation_test.dart',
    ]
    command = [str(FLUTTER), '--no-version-check', '--suppress-analytics', 'test',
               '--no-pub', '--concurrency=1', '--reporter=expanded', '--timeout=45s', *tests]
    available = memory_available()
    existing_output = output_bytes()
    output_headroom = max(0, OUTPUT_BUDGET - existing_output)
    reserve = PROCESS_BUDGET + output_headroom + GLOBAL_RESERVE
    result = {'schema': 'lumo.workshop-flutter-execution/v1',
              'candidate_commit': binding['candidate_commit'], 'candidate_tree': binding['candidate_tree'],
              'started_at': datetime.now(timezone.utc).isoformat(), 'command': command,
              'working_directory': str(ROOT), 'preflight_available_bytes': available,
              'process_pss_budget_bytes': PROCESS_BUDGET, 'output_budget_bytes': OUTPUT_BUDGET,
              'global_reserve_bytes': GLOBAL_RESERVE, 'existing_output_bytes': existing_output,
              'additional_output_reservation_bytes': output_headroom, 'status': 'not_started',
              'apk_runtime_checked': False, 'release_accepted': False,
              'supervisor_sha256': sha(Path(__file__)), 'flutter_launcher_sha256': sha(FLUTTER),
              'source_count': len(before)}
    process = None
    samples = []
    began = time.monotonic()
    try:
        if available < reserve:
            raise RuntimeError(f'Insufficient free RAM: {available} < reservation {reserve}')
        if os.statvfs(ROOT).f_bavail * os.statvfs(ROOT).f_frsize < OUTPUT_BUDGET:
            raise RuntimeError('Insufficient isolated output space')
        env = dict(os.environ, CI='true', FLUTTER_SUPPRESS_ANALYTICS='true', TMPDIR=str(ROOT / 'tmp-v3'))
        with (OUT / 'flutter.log').open('wb') as log:
            process = subprocess.Popen(command, cwd=ROOT, env=env, stdin=subprocess.DEVNULL,
                                       stdout=log, stderr=subprocess.STDOUT, start_new_session=True)
            while process.poll() is None:
                sample = {'elapsed_seconds': time.monotonic() - began,
                          'available_bytes': memory_available(), 'output_bytes': output_bytes(),
                          **session_memory(process.pid)}
                samples.append(sample)
                if sample['pss_bytes'] > PROCESS_BUDGET:
                    raise RuntimeError('Owned test session exceeded the measured PSS budget')
                if sample['available_bytes'] < GLOBAL_RESERVE:
                    raise RuntimeError('Global available-memory reserve reached')
                if sample['output_bytes'] > OUTPUT_BUDGET:
                    raise RuntimeError('Isolated generated-output budget exceeded')
                if sample['elapsed_seconds'] > 300:
                    raise RuntimeError('Targeted test execution exceeded 300 seconds')
                time.sleep(0.75)
            result['exit_code'] = process.wait()
            result['status'] = 'passed' if result['exit_code'] == 0 else 'failed'
    except Exception as exc:
        result['status'] = 'blocked' if process is None else 'interrupted'
        result['error'] = f'{type(exc).__name__}: {exc}'
    finally:
        if process is not None and process.poll() is None:
            os.killpg(process.pid, signal.SIGTERM)
            try:
                process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                os.killpg(process.pid, signal.SIGKILL)
                process.wait(timeout=5)
            result['exit_code'] = process.returncode
        after = sources()
        result['source_hashes_unchanged'] = before == after
        if before != after:
            result['status'] = 'failed'
            result['source_changes'] = [path for path in sorted(set(before) | set(after))
                                        if before.get(path) != after.get(path)]
        result['elapsed_seconds'] = time.monotonic() - began
        result['finished_at'] = datetime.now(timezone.utc).isoformat()
        result['peak_observed_pss_bytes'] = max((r['pss_bytes'] for r in samples), default=0)
        result['peak_observed_rss_bytes'] = max((r['rss_bytes'] for r in samples), default=0)
        result['minimum_available_bytes'] = min((r['available_bytes'] for r in samples), default=available)
        result['peak_output_bytes'] = max((r['output_bytes'] for r in samples), default=0)
        (OUT / 'resources.json').write_text(json.dumps(samples, indent=2) + '\n')
        for name in ('flutter.log', 'source-before.json', 'resources.json'):
            path = OUT / name
            if path.is_file():
                result[name] = {'bytes': path.stat().st_size, 'sha256': sha(path)}
        (OUT / 'execution.json').write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps(result, ensure_ascii=False))
    return 0 if result['status'] == 'passed' else 1


if __name__ == '__main__':
    raise SystemExit(main())
