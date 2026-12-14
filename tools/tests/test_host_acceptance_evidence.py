"""Synthetic evidence regressions; no fixture represents a real accepted APK."""
from __future__ import annotations

import copy
import hashlib
import json
import os
from pathlib import Path
import sys
import subprocess
import tempfile
import unittest
from unittest.mock import patch
import zipfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import host_acceptance_evidence as evidence
import collect_github_dual_platform_proof as github_collector
import complete_dual_platform_release as completion
import verify_dual_platform_provenance as gate

REPO = Path(__file__).resolve().parents[2]


class HostEvidenceTest(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.root = Path(work.name)
        self.policy = json.loads((REPO / 'ci/dual-platform-policy.json').read_text())
        self.plan = json.loads((REPO / 'ci/github-proof-plan.json').read_text())
        self.native = {'repository': 'https://github.com/Ullmann27/lumo-godot.git',
                       'revision': 'd' * 40, 'engine': '4.6.3'}
        self.inventory = [{'path': 'assets/synthetic.txt', 'mode': '100644', 'git_blob': 'a' * 40,
                           'sha256': 'b' * 64, 'bytes': 10},
                          {'path': 'config/godot-source.json', 'mode': '100644', 'git_blob': 'c' * 40,
                           'sha256': 'd' * 64, 'bytes': 20}]
        self.source = {'repository': self.policy['repository'], 'commit': 'a' * 40, 'tree': 'b' * 40,
                       'files_sha256': gate.object_sha256(self.inventory),
                       'resources_sha256': gate.object_sha256(self.inventory[:1]),
                       'dependencies_sha256': gate.object_sha256(self.inventory[1:])}
        self.roots = {key: self.root / 'original' / key for key in self.plan['artifact_roots']}
        for directory in self.roots.values():
            directory.mkdir(parents=True)
        evidence.write_json(self.root / 'config/godot-source.json', self.native)
        evidence.write_json(self.root / 'config/intelligence-2-0-apk-request.json',
                            {'version': '0.15.23+2107', 'publish': False})
        intelligence = self.roots['intelligence-tests']
        evidence.write_json(intelligence / 'source/source.json', self.source)
        evidence.write_json(intelligence / 'source/source-files.json', self.inventory)
        for key, names in {
            'intelligence-tests': ['HOST-PACKAGING-CONTRACTS.txt', 'FLUTTER-ANALYSIS.txt', 'FLUTTER-FOCUSED-TESTS.txt'],
            'flutter-full': ['FLUTTER-ANALYSIS.txt', 'FLUTTER-CORE-TESTS.txt'],
        }.items():
            for name in names:
                (self.roots[key] / name).write_text('SYNTHETIC successful report\n')
        method = 'test_real_saf_bridge_compiles_against_android_api'
        (self.roots['native-contracts'] / 'NATIVE-SPEECH-DIALOG-TESTS.txt').write_text(
            method + ' (scripts.tests.test_local_backup_transaction.LocalBackupAndroidCompileTest.' +
            method + ') ... ok\n\nRan 39 tests in 0.001s\n\nOK\n')
        for group in evidence.GROUPS:
            directory = self.roots['native-qa-' + group]
            (directory / 'QA-GODOT-COMMIT.txt').write_text(self.native['revision'] + '\n')
            (directory / 'QA-ORIGINAL-RUN.txt').write_text('101\n')
            if group == 'racing':
                (directory / 'GODOT-kart-catalog-20.txt').write_text('[KartCatalogManifest] PASS tracks=23\n')
                (directory / 'GODOT-production-menu.txt').write_text('[KartProductionMenu] PASS\n')
                (directory / 'GODOT-native-render.txt').write_text('[NativeCandidateRender] PASS\n')
                for part in ('legacy', 'apex_lagune', 'tiefenrausch'):
                    (directory / ('GODOT-reference-race-' + part + '.txt')).write_text('[ReferenceRuntime] PASS\n')
            self.checksum_group(group)
        android = self.roots['android-tour']
        evidence.write_json(android / 'local-backup/backup-result.json',
                            {'status': 'PASS', 'steps': [{'step': step, 'ok': True} for step in evidence.BACKUP_STEPS]})
        evidence.write_json(android / 'update/update-result.json', {'status': 'PASS', 'offline': True})
        evidence.write_json(android / 'parent-insight/parent-insight-result.json', {'status': 'PASS'})
        evidence.write_json(android / 'NATIVE-GAME-STARTS.json',
                            {'status': 'PASS', 'required_scenes': {key: {} for key in evidence.NATIVE_SCENES}})
        for name, marker in {
            'kart-catalog-20-apk-pck.txt': '[KartCatalogManifest] PASS tracks=23',
            'kart_track_selection_regression-apk-pck.txt': '[KartTrackSelection] PASS',
            'kart_start_hero_regression-apk-pck.txt': '[StartHero] PASS',
            'kart-production-vehicle-apk-pck.txt': '[ProductionKart] PASS:',
            'kart-fleet-apk-pck.txt': '[KartFleet] PASS:',
        }.items():
            (self.roots['apk'] / name).write_text(marker + '\n')
        self.release = self.root / 'release'
        self.release.mkdir()
        self.apk = self.release / 'Lumo-Lernen-Test-0.15.23-2107.apk'
        self.payload = b'GDPC SYNTHETIC UNIT FIXTURE, NOT A RUNTIME'
        self.embedded = {**self.native, 'pck_sha256': hashlib.sha256(self.payload).hexdigest(), 'bytes': len(self.payload)}
        self.write_apk()
        evidence.write_json(self.release / 'BUILD-PROVENANCE.json', {
            'flutter_source_commit': self.source['commit'], 'sha256': gate.file_sha256(self.apk),
            'bytes': self.apk.stat().st_size, 'tracked_source_clean': True, 'versionName': '0.15.23',
            'versionCode': 2107, 'package': 'dev.ullmann.lumo.lumo_lernen.coachpreview', 'abis': ['arm64-v8a'],
            'signingCertificateSha256': self.policy['expected_signing_certificate_sha256'], 'godot': self.embedded,
        })
        self.environment = {'provider': 'github', 'run_id': '101', 'job_id': '202',
                            'url': 'https://github.com/Ullmann27/lumo-lernen/actions/runs/101',
                            'started_at': '2026-11-30T00:00:00+00:00',
                            'engine_version': self.policy['engine']['version'],
                            'engine_binary_sha256': self.policy['engine']['binary_sha256']}
        self.selected = {row['id']: [{'id': 'SYNTHETIC executed job'}] for row in self.plan['checks']}

    def checksum_group(self, group):
        directory = self.roots['native-qa-' + group]
        (directory / 'QA-SHA256SUMS.txt').write_text(''.join(
            gate.file_sha256(path) + '  ./' + path.name + '\n'
            for path in sorted(directory.iterdir()) if path.name != 'QA-SHA256SUMS.txt'))

    def write_apk(self):
        with zipfile.ZipFile(self.apk, 'w') as archive:
            archive.writestr('assets/lumo_game.pck', self.payload)
            archive.writestr('assets/lumo_game_source.json', json.dumps(self.embedded))
            for library in ('libflutter.so', 'libapp.so', 'libgodot_android.so'):
                archive.writestr('lib/arm64-v8a/' + library, b'Synthetic library fixture')

    def assemble(self):
        # Only the external cryptographic verifier is replaced for synthetic ZIP
        # bytes; the real record, all checksums and required-artifact rules run.
        actual_validate = gate.validate_record
        def validate(record, directory, policy, provider):
            return actual_validate(record, directory, policy, provider,
                                   signature_verifier=lambda apk, expected: expected)
        with patch.object(evidence.gate, 'validate_record', side_effect=validate):
            return evidence.assemble(self.root, self.root / 'proof', self.policy, self.plan, self.source,
                self.inventory, self.environment, self.selected, self.roots, self.release, {'fixture': True})

    def test_complete_original_evidence_produces_all13_checks_and_actual_embedded_pck(self):
        record = self.assemble()
        self.assertEqual(len(record['validation']['checks']), 13)
        self.assertEqual({row['kind'] for row in record['artifacts']}, {'apk', 'pck'})
        packed = next(row for row in record['artifacts'] if row['kind'] == 'pck')
        self.assertEqual((self.root / 'proof' / packed['path']).read_bytes(), self.payload)
        self.assertEqual(packed['native_source_commit'], self.native['revision'])
        self.assertNotIn('provider_status_verified', record)
        reviews = gate.read_json(self.root / 'proof/evidence/final-reviews.json')
        self.assertEqual([row['id'] for row in reviews['reviews']],
                         ['source-routes', 'resources-runtime', 'packaged-device'])

    def test_missing_scope_cannot_be_filled_by_successful_other_jobs(self):
        self.plan['checks'].pop()
        with self.assertRaisesRegex(gate.GateError, 'Mandatory check producers are incomplete'):
            self.assemble()

    def test_same_original_evidence_emits_a_gitlab_record_with_honest_config_identity(self):
        self.environment.update(provider='gitlab', project_id='88341389',
            url='https://gitlab.com/continuum-devicce-ai-group1/lumo-lernen/-/pipelines/101',
            pipeline_config_commit='c' * 40)
        record = self.assemble()
        self.assertEqual(record['environment']['pipeline_config_commit'], 'c' * 40)
        self.assertEqual(record['source']['commit'], 'a' * 40)
        self.assertNotIn('provider_status_verified', record)

    def test_complete_collector_uses_real_git_and_one_copy_of_each_deliverable_for_all13_scopes(self):
        executable = self.root / 'synthetic-engine'
        executable.write_text('#!/bin/sh\nprintf "%s\\n" "4.6.3.stable.official.7d41c59c4"\n')
        executable.chmod(0o755)
        self.policy['engine']['binary_sha256'] = gate.file_sha256(executable)
        source_root = self.root / 'source-under-test'
        evidence.write_json(source_root / 'ci/dual-platform-policy.json', self.policy)
        evidence.write_json(source_root / 'ci/github-proof-plan.json', self.plan)
        evidence.write_json(source_root / 'config/godot-source.json', self.native)
        evidence.write_json(source_root / 'config/intelligence-2-0-apk-request.json',
                            gate.read_json(self.root / 'config/intelligence-2-0-apk-request.json'))
        (source_root / 'assets').mkdir()
        (source_root / 'assets/synthetic.txt').write_text('Synthetic original source resource\n')
        (source_root / 'pubspec.lock').write_text('Synthetic dependency fixture\n')
        subprocess.run(['git', 'init', '-q', str(source_root)], check=True)
        subprocess.run(['git', '-C', str(source_root), 'add', '.'], check=True)
        subprocess.run(['git', '-C', str(source_root), '-c', 'user.name=Fixture',
                        '-c', 'user.email=fixture@example.invalid', 'commit', '-qm',
                        'Immutable synthetic source'], check=True)
        self.source, self.inventory = gate.collect_source(source_root, self.policy)
        evidence.write_json(self.roots['intelligence-tests'] / 'source/source.json', self.source)
        evidence.write_json(self.roots['intelligence-tests'] / 'source/source-files.json', self.inventory)
        provenance = gate.read_json(self.release / 'BUILD-PROVENANCE.json')
        provenance['flutter_source_commit'] = self.source['commit']
        evidence.write_json(self.release / 'BUILD-PROVENANCE.json', provenance)
        jobs_by_name = {}
        for check in self.plan['checks']:
            for name in check['jobs']:
                job = jobs_by_name.setdefault(name, {'id': len(jobs_by_name) + 1, 'name': name,
                    'status': 'completed', 'conclusion': 'success', 'started_at': '2026-11-30T00:00:00Z',
                    'completed_at': '2026-11-30T01:00:00Z',
                    'steps': [{'name': 'fixture setup', 'status': 'completed', 'conclusion': 'success'}]})
                for name in check.get('required_steps', []):
                    if not any(row['name'] == name for row in job['steps']):
                        job['steps'].append({'name': name, 'status': 'completed', 'conclusion': 'success'})
        jobs = [*jobs_by_name.values(), {'id': 99, 'name': self.plan['collector_job'], 'status': 'in_progress'}]
        archives, metadata = {}, {}
        for number, (key, value) in enumerate(self.plan['artifact_roots'].items(), 1):
            name = value['artifact'].replace('{run_id}', '101')
            archive = self.root / ('original-' + str(number) + '.zip')
            with zipfile.ZipFile(archive, 'w') as zipped:
                for path in self.roots[key].rglob('*'):
                    if path.is_file():
                        zipped.write(path, (Path(value['path']) / path.relative_to(self.roots[key])).as_posix())
                if key == 'apk':
                    for path in self.release.iterdir():
                        zipped.write(path, 'release/' + path.name)
            archives[number] = archive.read_bytes()
            metadata[name] = {'id': number, 'name': name, 'expired': False,
                'workflow_run': {'id': 101, 'head_sha': self.source['commit']},
                'digest': 'sha256:' + gate.file_sha256(archive)}
        downloads = []
        def fetch(url, provider):
            self.assertEqual(provider, 'github')
            if '/artifacts?' in url:
                return {'artifacts': list(metadata.values())}
            return {'head_sha': self.source['commit'], 'path': self.policy['github_workflow_path'], 'run_attempt': 1}
        def download(url, provider, target):
            identity = int(url.split('/')[-2])
            downloads.append(identity)
            target.write_bytes(archives[identity])
        actual_validate = gate.validate_record
        def validate(record, directory, policy, provider):
            return actual_validate(record, directory, policy, provider,
                                   signature_verifier=lambda apk, expected: expected)
        with patch.dict(os.environ, {'GITHUB_RUN_ID': '101', 'GITHUB_REPOSITORY': self.policy['repository'],
                                     'GITHUB_SHA': self.source['commit']}), \
             patch.object(github_collector.gate, 'api_get', side_effect=fetch), \
             patch.object(github_collector, 'pages', return_value=jobs), \
             patch.object(github_collector.shutil, 'which', return_value=str(executable)), \
             patch.object(github_collector, 'github_artifact', side_effect=lambda p, r, c, n:
                          completion.github_artifact(p, r, c, n, fetch=fetch)), \
             patch.object(github_collector, 'download_github_artifact', side_effect=lambda p, m, t:
                          completion.download_github_artifact(p, m, t, download=download)), \
             patch.object(evidence.gate, 'validate_record', side_effect=validate):
            record = github_collector.collect(source_root, self.root / 'collected')
        self.assertEqual(len(downloads), 9)
        self.assertEqual(len(set(downloads)), 9)
        self.assertEqual(len(record['validation']['checks']), 13)
        self.assertEqual(len(list((self.root / 'collected').rglob('*.apk'))), 1)
        self.assertFalse(list((self.root / 'collected').rglob('*.zip')))
        self.assertEqual(len(list((self.root / 'collected').rglob('*.pck'))), 1)
        self.assertEqual(record['source'], self.source)
        self.assertFalse(record['proof_storage']['source_artifact_zips_duplicated'])
        self.assertEqual(gate.read_json(self.root / 'collected/evidence/original-artifacts.json'), metadata)
        self.assertEqual((self.root / 'collected/artifacts/lumo_game.pck').read_bytes(), self.payload)

    def test_changed_executed_source_inventory_is_rejected(self):
        path = self.roots['intelligence-tests'] / 'source/source.json'
        evidence.write_json(path, {**self.source, 'tree': 'c' * 40})
        with self.assertRaisesRegex(gate.GateError, 'source snapshot'):
            evidence.review_source(self.source, self.roots)

    def test_required_android_compile_cannot_be_skipped(self):
        path = self.roots['native-contracts'] / 'NATIVE-SPEECH-DIALOG-TESTS.txt'
        path.write_text(path.read_text().replace('... ok', "... skipped 'missing API36'"))
        with self.assertRaisesRegex(gate.GateError, 'API36 compile'):
            evidence.review_source(self.source, self.roots)

    def test_wrong_native_run_and_changed_original_report_are_rejected(self):
        path = self.roots['native-qa-controls'] / 'QA-ORIGINAL-RUN.txt'
        path.write_text('99\n')
        with self.assertRaisesRegex(gate.GateError, 'another run'):
            evidence.review_runtime(self.native, '101', self.roots)
        path.write_text('101\n')
        (self.roots['native-qa-racing'] / 'GODOT-reference-race-legacy.txt').write_text('altered\n')
        with self.assertRaisesRegex(gate.GateError, 'Changed native evidence'):
            evidence.review_runtime(self.native, '101', self.roots)

    def test_rehashed_incomplete_full_race_still_fails_required_marker(self):
        (self.roots['native-qa-racing'] / 'GODOT-reference-race-apex_lagune.txt').write_text('not complete\n')
        self.checksum_group('racing')
        with self.assertRaisesRegex(gate.GateError, 'all20/menu/full-race'):
            evidence.review_runtime(self.native, '101', self.roots)

    def test_failed_parent_insight_and_online_update_are_rejected(self):
        android = self.roots['android-tour']
        evidence.write_json(android / 'parent-insight/parent-insight-result.json', {'status': 'FAIL'})
        with self.assertRaisesRegex(gate.GateError, 'Android evidence'):
            evidence.review_android(self.roots)
        evidence.write_json(android / 'parent-insight/parent-insight-result.json', {'status': 'PASS'})
        evidence.write_json(android / 'update/update-result.json', {'status': 'PASS', 'offline': False})
        with self.assertRaisesRegex(gate.GateError, 'offline update'):
            evidence.review_android(self.roots)

    def test_missing_backup_step_or_native_scene_is_rejected(self):
        android = self.roots['android-tour']
        backup = gate.read_json(android / 'local-backup/backup-result.json')
        original = copy.deepcopy(backup)
        backup['steps'].pop()
        evidence.write_json(android / 'local-backup/backup-result.json', backup)
        with self.assertRaisesRegex(gate.GateError, 'backup roundtrip'):
            evidence.review_android(self.roots)
        evidence.write_json(android / 'local-backup/backup-result.json', original)
        evidence.write_json(android / 'NATIVE-GAME-STARTS.json', {'status': 'PASS', 'required_scenes': {}})
        with self.assertRaisesRegex(gate.GateError, 'native game starts'):
            evidence.review_android(self.roots)

    def test_packaged_source_digest_version_and_bytes_are_all_bound(self):
        for key, value in {'revision': 'e' * 40, 'engine': '4.6.4', 'pck_sha256': 'f' * 64, 'bytes': 1}.items():
            with self.subTest(field=key):
                original = dict(self.embedded)
                self.embedded[key] = value
                self.write_apk()
                provenance = gate.read_json(self.release / 'BUILD-PROVENANCE.json')
                provenance.update(sha256=gate.file_sha256(self.apk), bytes=self.apk.stat().st_size,
                                  godot=dict(self.embedded))
                destination = self.root / (key + '.pck')
                with self.assertRaises(gate.GateError):
                    evidence.extract_packaged_pck(self.root, self.apk, provenance,
                                                  self.source['commit'], destination)
                self.assertFalse(destination.exists())
                self.embedded = original

    def test_apk_identity_mismatch_blocks_before_proof_is_emitted(self):
        path = self.release / 'BUILD-PROVENANCE.json'
        provenance = gate.read_json(path)
        provenance['flutter_source_commit'] = 'f' * 40
        evidence.write_json(path, provenance)
        with self.assertRaisesRegex(gate.GateError, 'APK provenance'):
            self.assemble()
        self.assertFalse((self.root / 'proof/provenance.json').exists())

    def test_proof_budget_failure_never_writes_final_provenance(self):
        self.policy['proof_bundle_max_bytes'] = 1
        with self.assertRaisesRegex(gate.GateError, 'Complete proof exceeds'):
            self.assemble()
        self.assertFalse((self.root / 'proof/provenance.json').exists())

    def test_oversized_original_reports_fail_before_copy(self):
        original = self.root / 'oversized'
        original.mkdir()
        with (original / 'sparse-report.bin').open('wb') as report:
            report.truncate(250_000_001)
        with self.assertRaisesRegex(gate.GateError, 'exceeds 250 MB'):
            evidence.preserve_reports({'fixture': original}, self.root / 'too-large')
        self.assertFalse((self.root / 'too-large').exists())

    def test_full_engine_version_is_accepted_only_with_exact_binary(self):
        executable = self.root / 'synthetic-engine'
        executable.write_text('#!/bin/sh\nprintf "%s\\n" "4.6.3.stable.official.7d41c59c4"\n')
        executable.chmod(0o755)
        policy = copy.deepcopy(self.policy)
        policy['engine']['binary_sha256'] = gate.file_sha256(executable)
        self.assertEqual(evidence.engine_identity(executable, policy)['observed_engine_version'], policy['engine']['version'])
        executable.write_text(executable.read_text() + '# changed bytes\n')
        with self.assertRaisesRegex(gate.GateError, 'Actual engine differs'):
            evidence.engine_identity(executable, policy)


if __name__ == '__main__':
    unittest.main(verbosity=2)
