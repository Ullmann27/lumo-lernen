#!/usr/bin/env python3
"""Run an unchanged seated-Root regression in a bounded isolated project."""
import datetime
import hashlib
import json
import os
from pathlib import Path
import re
import resource
import signal
import subprocess
import sys
import time

BASE = Path(__file__).resolve().parent
ENGINE = Path('/tmp/lumo-release-a-20261130/production-agent/tools/native-tools/bin/Godot_v4.6.3-stable_linux.x86_64')
ENGINE_SHA = 'f64d4ed19fc9df9440321653fcc80df8c6e365ba7b6de0a29e2cfa9fa71bfeb3'
MAX_DIRECTORY_BYTES = 250_000_000
MIN_AVAILABLE_MEMORY_BYTES = 1_073_741_824


def sha(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def available_memory():
    rows = dict(line.split(':', 1) for line in Path('/proc/meminfo').read_text().splitlines())
    return int(rows['MemAvailable'].split()[0]) * 1024


def directory_bytes():
    return sum(path.stat().st_size for path in BASE.rglob('*') if path.is_file())


def snapshot(project, inputs):
    return {entry['path']: sha(project / entry['path']) for entry in inputs}


def main():
    if len(sys.argv) != 3 or sys.argv[1] not in ('red-base', 'green-pr248') or sys.argv[2] not in ('import', 'test'):
        raise SystemExit('usage: run_case.py {red-base|green-pr248} {import|test}')
    case, phase = sys.argv[1:]
    project = BASE / case
    evidence = BASE / 'evidence' / case
    receipt_path = evidence / (phase + '-receipt.json')
    log_path = evidence / (phase + '.log')
    if receipt_path.exists() or log_path.exists():
        raise SystemExit('refusing to overwrite an existing original run')
    if sha(ENGINE) != ENGINE_SHA:
        raise SystemExit('engine SHA-256 differs from pinned proof')
    inputs = json.loads((evidence / 'inputs.json').read_text())
    before = snapshot(project, inputs['files'])
    if any(before[entry['path']] != entry['sha256'] for entry in inputs['files']):
        raise SystemExit('original input bytes changed before this run')
    if phase == 'import' and (project / '.godot').exists():
        raise SystemExit('a fresh import must begin without .godot')
    if phase == 'test':
        prior = json.loads((evidence / 'import-receipt.json').read_text())
        if prior['exit_code'] != 0 or prior['input_changes'] or prior['fatal_diagnostics']:
            raise SystemExit('original import failed its prerequisites')
    start_bytes = directory_bytes()
    start_memory = available_memory()
    if start_bytes > MAX_DIRECTORY_BYTES or start_memory < MIN_AVAILABLE_MEMORY_BYTES:
        raise SystemExit('insufficient bounded resources before execution')
    profile = BASE / 'profiles' / case
    env = dict(os.environ)
    for variable, folder in [('XDG_CONFIG_HOME', 'config'), ('XDG_CACHE_HOME', 'cache'), ('XDG_DATA_HOME', 'data')]:
        dest = profile / folder
        dest.mkdir(parents=True, exist_ok=True)
        env[variable] = str(dest)
    cmd = [str(ENGINE), '--headless', '--verbose', '--path', str(project)]
    if phase == 'import':
        cmd += ['--editor', '--import']
    else:
        cmd += ['--script', 'res://scripts/tests/kart_seated_root_regression.gd', '--', '--output=' + str(evidence / 'regression.json')]
    started = datetime.datetime.now(datetime.timezone.utc).isoformat()
    monotonic_start = time.monotonic()
    stop_reason = None
    minimum_memory = start_memory
    peak_directory_bytes = start_bytes
    with log_path.open('xb') as log:
        process = subprocess.Popen(cmd, cwd=project, env=env, stdout=log, stderr=subprocess.STDOUT, start_new_session=True)
        while process.poll() is None:
            used = directory_bytes()
            memory = available_memory()
            peak_directory_bytes = max(peak_directory_bytes, used)
            minimum_memory = min(minimum_memory, memory)
            if used > MAX_DIRECTORY_BYTES:
                stop_reason = 'isolated_directory_budget_exceeded'
            elif memory < MIN_AVAILABLE_MEMORY_BYTES:
                stop_reason = 'shared_memory_reservation_unavailable'
            elif time.monotonic() - monotonic_start > 90:
                stop_reason = 'timeout_90_seconds'
            if stop_reason:
                os.killpg(process.pid, signal.SIGTERM)
                try:
                    process.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    os.killpg(process.pid, signal.SIGKILL)
                break
            time.sleep(0.1)
        process.wait()
    after = snapshot(project, inputs['files'])
    changes = [{'path':p, 'before':before[p], 'after':after[p]} for p in before if before[p] != after[p]]
    log_text = log_path.read_text(errors='replace')
    fatal_patterns = r'(?im)^.*(?:SCRIPT ERROR|Parse Error|ObjectDB instances leaked|resources still in use|RID allocations.*leaked|ERROR:).*$'
    fatal_diagnostics = re.findall(fatal_patterns, log_text)
    receipt = {
        'case':case, 'phase':phase, 'started_at':started,
        'finished_at':datetime.datetime.now(datetime.timezone.utc).isoformat(),
        'command':cmd, 'working_directory':str(project), 'profile_directory':str(profile),
        'engine_sha256':ENGINE_SHA, 'exit_code':process.returncode,
        'elapsed_seconds':round(time.monotonic()-monotonic_start, 6),
        'watchdog_stop_reason':stop_reason, 'input_changes':changes,
        'fatal_diagnostics':fatal_diagnostics, 'log_sha256':sha(log_path),
        'peak_child_rss_kib':resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss,
        'start_directory_bytes':start_bytes, 'peak_directory_bytes':peak_directory_bytes,
        'final_directory_bytes':directory_bytes(),
        'minimum_shared_memory_available_bytes':minimum_memory,
        'release_accepted':False,
        'scope':'Isolated original-model regression only; no application, vehicle, visual or Android acceptance.'
    }
    if phase == 'test' and (evidence / 'regression.json').exists():
        receipt['regression_sha256'] = sha(evidence / 'regression.json')
        result = json.loads((evidence / 'regression.json').read_text())
        receipt['regression_status'] = result['status']
        receipt['regression_checks'] = result['checks']
        receipt['regression_failures'] = len(result['failures'])
    receipt_path.write_text(json.dumps(receipt, indent=2) + '\n')
    print(json.dumps(receipt, indent=2))
    return process.returncode if not stop_reason and not changes else 2


if __name__ == '__main__':
    raise SystemExit(main())
