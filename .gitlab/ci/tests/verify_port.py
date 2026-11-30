#!/usr/bin/env python3
"""Reproduce the bounded adapter tests and exact upstream command syntax checks."""
from __future__ import annotations
import argparse
import ast
import json
from pathlib import Path
import subprocess
import sys
import yaml

PORT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(PORT / '.gitlab/ci'))
import host_ci


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source-root', type=Path, default=PORT)
    parser.add_argument('--report-dir', type=Path, required=True)
    args = parser.parse_args()
    args.report_dir.mkdir(parents=True, exist_ok=True)
    contract = host_ci.read_contract()
    workflow = host_ci.load_workflow(args.source_root, contract)
    result = subprocess.run([sys.executable, '-m', 'unittest', 'discover',
                             '-s', str(PORT / '.gitlab/ci/tests'), '-v'],
                            cwd=PORT, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    (args.report_dir / 'UNITTEST.txt').write_text(result.stdout)
    print(result.stdout)
    if result.returncode:
        raise SystemExit(result.returncode)
    report = {'status': 'RUNNING',
              'scope': 'local adapter tests and syntax; no Flutter/Godot/Android build or private upload',
              'host_base_commit': contract['host_base_commit'],
              'checkout_head': host_ci.git('rev-parse', 'HEAD', cwd=args.source_root),
              'tracked_worktree_modified': bool(host_ci.git('diff', 'HEAD', '--name-only', cwd=args.source_root)),
              'native_commit': contract['native_commit'],
              'workflow_blob': contract['workflow_blob'], 'python_files': [], 'yaml_files': [],
              'original_workflow_run_blocks': 0, 'android_action_script_blocks': 0,
              'embedded_python_blocks': 0, 'adaptations': [],
              'github_only_jobs_not_adapted': ['acceptance-proof'],
              'gitlab_collector_job': 'publish', 'dual_platform_release_accepted': False}
    for path in sorted((PORT / '.gitlab/ci').rglob('*.py')):
        ast.parse(path.read_text(), filename=str(path))
        report['python_files'].append(str(path.relative_to(PORT)))
    for path in (PORT / '.gitlab-ci.yml', PORT / '.gitlab/ci/host.yml'):
        yaml.safe_load(path.read_text())
        report['yaml_files'].append(str(path.relative_to(PORT)))
    subprocess.run(['bash', '-n', str(PORT / '.gitlab/ci/bootstrap.sh')], check=True)
    for job_name, job in workflow['jobs'].items():
        if job_name == 'acceptance-proof':
            continue  # GitHub's API collector is not a GitLab producer step.
        for index, step in enumerate(job['steps']):
            command = step.get('run')
            android = step.get('uses') == 'reactivecircus/android-emulator-runner@v2'
            if android:
                command = step['with']['script']
            if command is None:
                continue
            adapted, changes = host_ci.adapt_command(command, job_name, PORT)
            checked = subprocess.run(['bash', '-n'], input=adapted, text=True, capture_output=True)
            if checked.returncode:
                raise RuntimeError(f'{job_name}/{index}: {checked.stderr}')
            key = 'android_action_script_blocks' if android else 'original_workflow_run_blocks'
            report[key] += 1
            if changes:
                report['adaptations'].append({'job': job_name, 'index': index, 'changes': changes})
            lines = adapted.splitlines()
            for start, line in enumerate(lines):
                if "<<'PY" in line:
                    marker = line.split("<<'", 1)[1].split("'", 1)[0]
                    end = lines.index(marker, start + 1)
                    ast.parse('\n'.join(lines[start + 1:end]), filename=f'{job_name}/{index}:{marker}')
                    report['embedded_python_blocks'] += 1
    report['status'] = 'PASS'
    report['native_transport_mode'] = contract['native_transport_mode']
    report['native_repository_migration_complete'] = contract['native_repository_migration_complete']
    report['unexecuted'] = ['GitLab CI server lint', 'Full Flutter/Android toolchain download/install',
        'Actual native source fetch on GitLab', 'Private package upload/download', 'Full Flutter/native QA',
        'APK build/signature verification', 'Android emulator tour']
    (args.report_dir / 'RESULT.json').write_text(json.dumps(report, indent=2) + '\n')
    print(json.dumps(report, indent=2))


if __name__ == '__main__':
    main()
