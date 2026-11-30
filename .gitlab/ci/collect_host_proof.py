#!/usr/bin/env python3
"""Bind the complete GitLab host jobs to the shared original-proof contract."""
from __future__ import annotations

import hashlib
import os
from pathlib import Path
import shutil
import sys

import host_ci

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools'))
import host_acceptance_evidence as evidence
import verify_dual_platform_provenance as gate


def validate_results(root: Path, contract: dict, identity: dict, workflow: dict, plan: dict) -> dict:
    results = {}
    keys = {key for check in plan['checks'] for key in check['gitlab_jobs']}
    expected_keys = {'intelligence-tests', 'flutter-full', 'native-contracts', 'apk', 'android-tour',
                     *['native-qa-' + group for group in host_ci.GROUPS]}
    gate.require(keys == expected_keys, 'GitLab proof plan omits or adds an unreviewed job')
    for key in sorted(keys):
        result = gate.read_json(root / 'ci-evidence' / key / 'JOB-RESULT.json')
        expected = {'provider': 'gitlab', 'status': 'PASS', 'group': key,
                    'project_id': contract['host_project_id'], 'pipeline_id': identity['pipeline_id'],
                    'commit': identity['commit'], 'source_tree': identity['source_tree'],
                    'pipeline_config_commit': identity['pipeline_config_commit'],
                    'native_commit': contract['native_commit'], 'native_tree': contract['native_tree'],
                    'workflow_blob': contract['workflow_blob']}
        gate.require(all(result.get(name) == value for name, value in expected.items())
                     and str(result.get('job_id', '')).isdigit(), 'Missing exact-source successful GitLab job: ' + key)
        gate.require(gate.timestamp(result.get('finished_at'), 'GitLab job finish') >=
                     gate.timestamp(result.get('started_at'), 'GitLab job start'), 'Invalid GitLab job chronology')
        group = key.removeprefix('native-qa-') if key.startswith('native-qa-') else ''
        name = 'native-qa' if group else key
        expected_steps = []
        for index, step in enumerate(workflow['jobs'][name]['steps']):
            if host_ci.step_enabled(step.get('if'), group, {'reuse': {'valid': 'false'}, 'identity': {'key': 'bound'}}):
                expected_steps.append((index, step))
        actual = result.get('steps', [])
        gate.require([row.get('index') for row in actual] == [index for index, _ in expected_steps],
                     'Original mandatory GitLab steps were skipped or reordered: ' + key)
        for recorded, (index, step) in zip(actual, expected_steps):
            label = step.get('name', step.get('uses', f'step {index}'))
            gate.require(recorded.get('status') == 'PASS' and recorded.get('name') == label,
                         'Original GitLab step failed or changed: ' + key + '/' + label)
            script = step.get('run')
            if step.get('uses') == 'reactivecircus/android-emulator-runner@v2':
                script = step['with']['script']
            if script is not None:
                gate.require(recorded.get('original_script_sha256') == hashlib.sha256(script.encode()).hexdigest(),
                             'Original GitLab shell body differs: ' + key + '/' + label)
        results[key] = result
    selected = {}
    for check in plan['checks']:
        rows = [results[key] for key in check['gitlab_jobs']]
        for required in [*check.get('fresh_steps', []), *check.get('required_steps', [])]:
            gate.require(all(sum(step.get('name') == required and step.get('status') == 'PASS'
                                 for step in row['steps']) == 1 for row in rows),
                         'Mandatory GitLab evidence step is missing: ' + required)
        selected[check['id']] = rows
    return selected


def collect(root: Path, env: dict) -> dict:
    contract = host_ci.read_contract()
    identity = host_ci.verify_source_contract(root, contract, env)
    workflow = host_ci.load_workflow(root, contract)
    policy = gate.read_json(root / 'ci/dual-platform-policy.json')
    plan = gate.read_json(root / 'ci/github-proof-plan.json')
    gate.validate_policy(policy)
    gate.require(plan.get('schema') == 'game.github-proof-plan/v1', 'Invalid host proof plan')
    source, inventory = gate.collect_source(root, policy)
    gate.require(source['commit'] == identity['commit'] and source['tree'] == identity['source_tree'],
                 'Complete source inventory differs from the canonical checkout')
    selected = validate_results(root, contract, identity, workflow, plan)
    executable = shutil.which(plan['engine_executable'])
    gate.require(bool(executable), 'Actual pinned engine executable is missing')
    actual_engine = evidence.engine_identity(Path(executable).resolve(), policy)
    keys = {row['group'] for values in selected.values() for row in values}
    roots = {key: root / 'ci-evidence' / key /
             ('intelligence-proof' if key == 'intelligence-tests' else 'tour' if key == 'android-tour' else 'build-proof')
             for key in keys}
    started = min(gate.timestamp(row['started_at'], 'GitLab job start')
                  for values in selected.values() for row in values)
    environment = {'provider': 'gitlab', 'run_id': identity['pipeline_id'], 'job_id': identity['job_id'],
                   'project_id': contract['host_project_id'], 'url': identity['pipeline_url'],
                   'pipeline_config_commit': identity['pipeline_config_commit'],
                   'started_at': started.isoformat(), **actual_engine}
    original = {key: {'path': 'ci-evidence/' + key + '/JOB-RESULT.json',
                     'sha256': gate.file_sha256(root / 'ci-evidence' / key / 'JOB-RESULT.json')}
                for key in sorted(keys)}
    # The live final verifier still requires the GitLab pipeline's own SHA to
    # equal this source SHA. A different scheduling SHA is diagnostic only.
    return evidence.assemble(root, root / 'dual-platform-proof', policy, plan, source, inventory,
                             environment, selected, roots, root / 'release', original)


if __name__ == '__main__':
    record = collect(ROOT, dict(os.environ))
    print('Original GitLab host proof assembled for ' + record['source']['commit'] +
          '; completed provider and independent GitHub acceptance remain mandatory.')
