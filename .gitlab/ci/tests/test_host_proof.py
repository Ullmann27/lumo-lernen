"""Reject synthetic missing/mixed GitLab job evidence before proof assembly."""
from __future__ import annotations

import copy
import hashlib
import json
from pathlib import Path
import sys
import tempfile
import unittest

import yaml

CI = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(CI))
import collect_host_proof as collector
import host_ci


class GitLabHostProofTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        self.contract = host_ci.read_contract()
        self.workflow = yaml.safe_load((CI.parents[1] / self.contract['workflow_path']).read_text())
        self.plan = json.loads((CI.parents[1] / 'ci/github-proof-plan.json').read_text())
        self.identity = {'pipeline_id': '123', 'commit': 'a' * 40, 'source_tree': 'b' * 40,
                         'pipeline_config_commit': 'c' * 40}
        self.results = {}
        keys = {key for check in self.plan['checks'] for key in check['gitlab_jobs']}
        for number, key in enumerate(sorted(keys), 10):
            group = key.removeprefix('native-qa-') if key.startswith('native-qa-') else ''
            job = 'native-qa' if group else key
            steps = []
            for index, row in enumerate(self.workflow['jobs'][job]['steps']):
                if not host_ci.step_enabled(row.get('if'), group, {'reuse': {'valid': 'false'}, 'identity': {'key': 'bound'}}):
                    continue
                entry = {'index': index, 'status': 'PASS', 'name': row.get('name', row.get('uses', f'step {index}'))}
                script = row.get('run')
                if row.get('uses') == 'reactivecircus/android-emulator-runner@v2':
                    script = row['with']['script']
                if script is not None:
                    entry['original_script_sha256'] = hashlib.sha256(script.encode()).hexdigest()
                steps.append(entry)
            self.results[key] = {**self.identity, 'status': 'PASS', 'provider': 'gitlab', 'group': key,
                'project_id': self.contract['host_project_id'], 'job_id': str(number), 'steps': steps,
                'native_commit': self.contract['native_commit'], 'native_tree': self.contract['native_tree'],
                'workflow_blob': self.contract['workflow_blob'],
                'started_at': '2026-11-30T10:00:00+00:00', 'finished_at': '2026-11-30T10:30:00+00:00'}

    def validate(self):
        for key, value in self.results.items():
            path = self.root / 'ci-evidence' / key / 'JOB-RESULT.json'
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(json.dumps(value))
        return collector.validate_results(self.root, self.contract, self.identity, self.workflow, self.plan)

    def test_complete_exact_source_original_job_steps_cover_thirteen_scopes(self):
        selected = self.validate()
        self.assertEqual(len(selected), 13)
        self.assertEqual(len(selected['post-integration-three-sweeps']), 9)
        self.assertEqual(len(selected['fresh-import']), 4)

    def test_other_source_tree_pipeline_or_config_commit_never_passes(self):
        for field, value in {'commit': 'f' * 40, 'source_tree': 'f' * 40,
                             'pipeline_id': '456', 'pipeline_config_commit': 'f' * 40,
                             'native_commit': 'f' * 40, 'workflow_blob': 'f' * 40}.items():
            with self.subTest(field=field):
                original = copy.deepcopy(self.results['apk'])
                self.results['apk'][field] = value
                with self.assertRaisesRegex(collector.gate.GateError, 'exact-source'):
                    self.validate()
                self.results['apk'] = original

    def test_success_label_does_not_hide_a_missing_actual_signer_step(self):
        self.results['apk']['steps'] = [row for row in self.results['apk']['steps']
            if row['name'] != 'Paketname und Signaturzertifikat gegen die installierte 2082 prüfen']
        with self.assertRaisesRegex(collector.gate.GateError, 'skipped or reordered'):
            self.validate()

    def test_success_label_does_not_hide_a_changed_original_shell(self):
        row = next(row for row in self.results['apk']['steps'] if 'original_script_sha256' in row)
        row['original_script_sha256'] = 'f' * 64
        with self.assertRaisesRegex(collector.gate.GateError, 'shell body differs'):
            self.validate()

    def test_failed_native_group_or_step_blocks_proof(self):
        original = copy.deepcopy(self.results['native-qa-racing'])
        self.results['native-qa-racing']['status'] = 'FAIL'
        with self.assertRaisesRegex(collector.gate.GateError, 'exact-source'):
            self.validate()
        self.results['native-qa-racing'] = original
        self.results['native-qa-racing']['steps'][-2]['status'] = 'RUNNING'
        with self.assertRaisesRegex(collector.gate.GateError, 'step failed'):
            self.validate()

    def test_missing_original_timestamps_do_not_create_invented_chronology(self):
        self.results['flutter-full'].pop('finished_at')
        with self.assertRaises(collector.gate.GateError):
            self.validate()

    def test_gitlab_archive_record_path_matches_actual_uploaded_directory(self):
        policy = json.loads((CI.parents[1] / 'ci/dual-platform-policy.json').read_text())
        jobs = yaml.safe_load((CI / 'host.yml').read_text())
        self.assertEqual(policy['gitlab_proof_job'], 'publish')
        self.assertEqual(policy['gitlab_proof_record'], 'dual-platform-proof/provenance.json')
        self.assertIn('dual-platform-proof/', jobs['publish']['artifacts']['paths'])


if __name__ == '__main__':
    unittest.main(verbosity=2)
