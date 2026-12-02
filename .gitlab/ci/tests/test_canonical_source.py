#!/usr/bin/env python3
"""Exercise canonical source identity with real, isolated Git repositories.

Only the HTTPS fetch and package service are replaced by local transports.
Git object transfer, checkout, dirty detection, tree inventory and file digests
are real. Tiny package fixtures are not APKs or Android acceptance evidence.
"""
from __future__ import annotations

from contextlib import contextmanager
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

CI = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(CI))
import artifact_transport
import checkout_canonical
import host_ci
import source_identity


REAL_RUN = subprocess.run
REAL_CHECK_OUTPUT = subprocess.check_output


class CanonicalSourceContracts(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory(prefix='lumo-source-contract-')
        self.addCleanup(temporary.cleanup)
        self.work = Path(temporary.name)
        self.origin = self.work / 'canonical-origin'
        self.root = self.work / 'runner'
        self.git_env = {
            'PATH': os.environ['PATH'],
            'GIT_CONFIG_NOSYSTEM': '1',
            'GIT_CONFIG_GLOBAL': os.devnull,
            'GIT_AUTHOR_NAME': 'Lumo source regression',
            'GIT_AUTHOR_EMAIL': 'source-regression@example.invalid',
            'GIT_COMMITTER_NAME': 'Lumo source regression',
            'GIT_COMMITTER_EMAIL': 'source-regression@example.invalid',
            'GIT_TERMINAL_PROMPT': '0',
        }
        self.origin.mkdir()
        self.git('init', '--quiet', cwd=self.origin)
        (self.origin / '.gitignore').write_text('.ci-state/\n.ci-tools/\nbuild-proof/\n')
        (self.origin / 'product.txt').write_text('The tested product belongs to source A.\n')
        (self.origin / 'schedule.txt').write_text('Source A scheduling file.\n')
        self.git('add', '.', cwd=self.origin)
        self.git('commit', '--quiet', '-m', 'canonical product A', cwd=self.origin)
        self.source = self.git('rev-parse', 'HEAD', cwd=self.origin)
        self.tree = self.git('rev-parse', 'HEAD^{tree}', cwd=self.origin)
        (self.origin / 'schedule.txt').write_text('Independent GitLab scheduling commit B.\n')
        self.git('add', 'schedule.txt', cwd=self.origin)
        self.git('commit', '--quiet', '-m', 'pipeline configuration B', cwd=self.origin)
        self.pipeline = self.git('rev-parse', 'HEAD', cwd=self.origin)
        self.git('clone', '--quiet', '--depth=1', self.origin.as_uri(), str(self.root), cwd=self.work)
        self.assertNotEqual(self.source, self.pipeline)
        self.assertNotEqual(self.tree, self.git('rev-parse', 'HEAD^{tree}'))
        # A genuinely shallow runner must fetch A; it cannot just relabel B.
        missing = REAL_RUN(['git', 'cat-file', '-e', self.source + '^{commit}'],
                           cwd=self.root, env=self.git_env, capture_output=True)
        self.assertNotEqual(missing.returncode, 0)
        self.env = {
            'PATH': os.environ['PATH'],
            'CI_PROJECT_ID': '88341389',
            'CI_COMMIT_SHA': self.pipeline,
            'LUMO_SOURCE_COMMIT': self.source,
            'LUMO_SOURCE_TREE': self.tree,
            'CI_PIPELINE_ID': '987654',
            'CI_JOB_ID': '876543',
            'CI_PIPELINE_URL': 'https://gitlab.com/example/pipelines/987654',
            'CI_JOB_URL': 'https://gitlab.com/example/jobs/876543',
            'CI_JOB_TOKEN': 'TEST_JOB_TOKEN_NOT_A_SECRET',
            'GH_TOKEN': 'TEST_GH_TOKEN_NOT_A_SECRET',
            'GITHUB_TOKEN': 'TEST_GITHUB_TOKEN_NOT_A_SECRET',
            'PRIVATE_TOKEN': 'TEST_PRIVATE_TOKEN_NOT_A_SECRET',
            'GIT_CONFIG_COUNT': '1',
            'GIT_CONFIG_KEY_0': 'http.extraHeader',
            'GIT_CONFIG_VALUE_0': 'Authorization: TEST_NOT_A_SECRET',
            'GIT_ASKPASS': '/not/a/permitted/credential/helper',
            'HTTPS_PROXY': 'https://not-a-real-proxy.invalid',
        }
        self.fetches = []

    def git(self, *args, cwd=None):
        return REAL_CHECK_OUTPUT(['git', '--no-replace-objects', *args],
                                 cwd=cwd or self.root, env=self.git_env,
                                 stderr=subprocess.PIPE, text=True).strip()

    @contextmanager
    def local_canonical_transport(self, fetched_commit=None):
        """Inspect the real network invocation, then transfer real local objects."""
        def run(command, *args, **kwargs):
            if 'fetch' not in command:
                return REAL_RUN(command, *args, **kwargs)
            self.assertEqual(command, ['git', '--no-replace-objects', 'fetch',
                             '--no-tags', '--depth=1', checkout_canonical.REPOSITORY,
                             self.source])
            self.assertEqual(Path(kwargs['cwd']), self.root)
            self.assertIs(kwargs['stdin'], subprocess.DEVNULL)
            self.assertTrue(kwargs['check'])
            transport = dict(kwargs['env'])
            self.fetches.append((list(command), transport))
            for name in ('CI_JOB_TOKEN', 'GH_TOKEN', 'GITHUB_TOKEN', 'PRIVATE_TOKEN',
                         'HTTPS_PROXY'):
                self.assertNotIn(name, transport)
            self.assertEqual(transport['GIT_CONFIG_GLOBAL'], os.devnull)
            self.assertEqual(transport['GIT_CONFIG_NOSYSTEM'], '1')
            self.assertEqual(transport['GIT_ASKPASS'], '/bin/false')
            self.assertEqual(transport['SSH_ASKPASS'], '/bin/false')
            settings = {
                transport[f'GIT_CONFIG_KEY_{index}']: transport[f'GIT_CONFIG_VALUE_{index}']
                for index in range(int(transport['GIT_CONFIG_COUNT']))
            }
            self.assertEqual(settings['credential.helper'], '')
            self.assertEqual(settings['http.extraHeader'], '')
            self.assertEqual(settings['http.https://github.com/.extraHeader'], '')
            self.assertEqual(settings['http.followRedirects'], 'false')
            self.assertEqual(settings['protocol.allow'], 'never')
            self.assertEqual(settings['protocol.https.allow'], 'always')
            self.assertNotIn('TEST_NOT_A_SECRET', '\n'.join(transport.values()))
            # Only this mocked network boundary enables file transport. The
            # production fetch receives neither this URL nor this permission.
            local_env = dict(transport)
            index = int(local_env['GIT_CONFIG_COUNT'])
            local_env.update({
                'GIT_CONFIG_COUNT': str(index + 1),
                f'GIT_CONFIG_KEY_{index}': 'protocol.file.allow',
                f'GIT_CONFIG_VALUE_{index}': 'always',
            })
            local_command = [*command[:-2], self.origin.as_uri(), fetched_commit or self.source]
            return REAL_RUN(local_command, *args, **{**kwargs, 'env': local_env},
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE)

        with patch.object(checkout_canonical.subprocess, 'run', side_effect=run):
            yield

    def checkout(self):
        with self.local_canonical_transport():
            return checkout_canonical.checkout(self.root, self.env)

    def receipt_path(self):
        return self.root / '.ci-state/source/SOURCE-CHECKOUT.json'

    def test_advanced_product_requires_exact_canonical_receipt_not_old_baseline_claim(self):
        self.checkout()
        contract = {'host_base_commit': self.pipeline,
                    'host_base_tree': self.git('rev-parse', self.pipeline + '^{tree}')}
        self.assertIs(host_ci.verify_host_base(self.root, contract, self.env), False)
        with self.assertRaisesRegex(RuntimeError, 'Product tree differs'):
            host_ci.verify_host_base(self.root, contract)
        with self.assertRaisesRegex(RuntimeError, 'bound canonical source tree'):
            host_ci.verify_host_base(self.root, contract, {**self.env, 'LUMO_SOURCE_TREE': '0' * 40})

    def test_canonical_receipt_cannot_bypass_historical_baseline_tree_verification(self):
        self.checkout()
        with self.assertRaisesRegex(RuntimeError, 'baseline tree'):
            host_ci.verify_host_base(self.root, {'host_base_commit': self.pipeline,
                'host_base_tree': '0' * 40}, self.env)

    def test_advanced_product_rejects_a_receipt_from_another_job(self):
        receipt = self.checkout()
        self.receipt_path().write_text(json.dumps({**receipt, 'job_id': 'other-job'}))
        with self.assertRaisesRegex(RuntimeError, 'another source or pipeline'):
            host_ci.verify_host_base(self.root, {'host_base_commit': self.pipeline,
                'host_base_tree': self.git('rev-parse', self.pipeline + '^{tree}')}, self.env)

    def test_fetches_original_commit_and_tree_instead_of_pipeline_configuration(self):
        (self.root / 'valuable-untracked.txt').write_text('must remain\n')
        receipt = self.checkout()
        self.assertEqual(len(self.fetches), 1)
        self.assertEqual(self.git('rev-parse', 'HEAD'), self.source)
        self.assertEqual(self.git('rev-parse', 'HEAD^{tree}'), self.tree)
        self.assertEqual((self.root / 'schedule.txt').read_text(), 'Source A scheduling file.\n')
        self.assertEqual((self.root / 'valuable-untracked.txt').read_text(), 'must remain\n')
        self.assertEqual(receipt['source_commit'], self.source)
        self.assertEqual(receipt['pipeline_config_commit'], self.pipeline)
        self.assertEqual(receipt['source_tree'], self.tree)
        inventory = REAL_CHECK_OUTPUT(['git', '--no-replace-objects', 'ls-tree',
                                      '-r', '-z', '--full-tree', 'HEAD'], cwd=self.root)
        self.assertEqual((self.root / '.ci-state/source/SOURCE-TREE.bin').read_bytes(), inventory)
        self.assertEqual(receipt['git_tree_inventory_sha256'], hashlib.sha256(inventory).hexdigest())
        self.assertEqual(receipt['tracked_entries'], 3)
        identity = source_identity.verify_checkout(self.root, self.env)
        self.assertEqual(identity['source_commit'], self.source)
        self.assertEqual(identity['pipeline_config_commit'], self.pipeline)

    def test_unchanged_legacy_job_uses_its_actual_pipeline_source(self):
        env = {key: value for key, value in self.env.items() if not key.startswith('LUMO_SOURCE_')}
        with self.local_canonical_transport():
            receipt = checkout_canonical.checkout(self.root, env)
        self.assertEqual(self.fetches, [])
        self.assertEqual(receipt['source_commit'], self.pipeline)
        self.assertEqual(receipt['pipeline_config_commit'], self.pipeline)

    def test_wrong_project_and_scheduling_head_are_rejected_before_fetch(self):
        for changes in ({'CI_PROJECT_ID': '88341388'}, {'CI_COMMIT_SHA': self.source},
                        {'CI_COMMIT_SHA': 'main'}):
            with self.subTest(changes=changes), self.local_canonical_transport():
                with self.assertRaises(RuntimeError):
                    checkout_canonical.checkout(self.root, {**self.env, **changes})
        self.assertEqual(self.fetches, [])
        self.assertEqual(self.git('rev-parse', 'HEAD'), self.pipeline)

    def test_dirty_tracked_product_is_never_overwritten(self):
        path = self.root / 'product.txt'
        path.write_text('parallel work\n')
        with self.local_canonical_transport(), self.assertRaisesRegex(RuntimeError, 'modified tracked'):
            checkout_canonical.checkout(self.root, self.env)
        self.assertEqual(path.read_text(), 'parallel work\n')
        self.assertEqual(self.fetches, [])

    def test_sparse_checkout_is_rejected_before_fetch(self):
        self.git('config', 'core.sparseCheckout', 'true')
        with self.local_canonical_transport(), self.assertRaisesRegex(RuntimeError, 'complete checkout'):
            checkout_canonical.checkout(self.root, self.env)
        self.assertEqual(self.fetches, [])

    def test_partial_or_malformed_source_bindings_are_rejected_before_fetch(self):
        for changes in ({'LUMO_SOURCE_TREE': ''}, {'LUMO_SOURCE_TREE': 'main'},
                        {'LUMO_SOURCE_COMMIT': ''}, {'LUMO_SOURCE_COMMIT': 'main'},
                        {'LUMO_SOURCE_COMMIT': 'a' * 39}):
            with self.subTest(changes=changes), self.local_canonical_transport():
                with self.assertRaises(RuntimeError):
                    checkout_canonical.checkout(self.root, {**self.env, **changes})
        self.assertEqual(self.fetches, [])
        self.assertEqual(self.git('rev-parse', 'HEAD'), self.pipeline)

    def test_wrong_fetched_tree_does_not_replace_runner_head_or_write_receipt(self):
        with self.local_canonical_transport(), self.assertRaisesRegex(RuntimeError, 'Git objects differ'):
            checkout_canonical.checkout(self.root, {**self.env, 'LUMO_SOURCE_TREE': '0' * 40})
        self.assertEqual(self.git('rev-parse', 'HEAD'), self.pipeline)
        self.assertFalse(self.receipt_path().exists())

    def test_different_fetched_commit_does_not_replace_runner_head(self):
        with self.local_canonical_transport(fetched_commit=self.pipeline):
            with self.assertRaisesRegex(RuntimeError, 'Git objects differ'):
                checkout_canonical.checkout(self.root, self.env)
        self.assertEqual(self.git('rev-parse', 'HEAD'), self.pipeline)
        self.assertFalse(self.receipt_path().exists())

    def test_no_network_failure_falls_back_to_a_different_repository(self):
        commands = []
        def fail_fetch(command, *args, **kwargs):
            if 'fetch' in command:
                commands.append(command)
                raise subprocess.CalledProcessError(128, command)
            return REAL_RUN(command, *args, **kwargs)
        with patch.object(checkout_canonical.subprocess, 'run', side_effect=fail_fetch):
            with self.assertRaises(subprocess.CalledProcessError):
                checkout_canonical.checkout(self.root, self.env)
        self.assertEqual(len(commands), 1)
        self.assertEqual(commands[0][-2:], [checkout_canonical.REPOSITORY, self.source])
        self.assertEqual(self.git('rev-parse', 'HEAD'), self.pipeline)

    def test_verification_rejects_head_dirty_and_tree_changes(self):
        self.checkout()
        with self.assertRaisesRegex(RuntimeError, 'bound canonical source tree'):
            source_identity.verify_checkout(self.root, {**self.env, 'LUMO_SOURCE_TREE': '0' * 40})
        product = self.root / 'product.txt'
        original = product.read_bytes()
        product.write_text('modified after canonical checkout\n')
        with self.assertRaisesRegex(RuntimeError, 'Tracked canonical sources'):
            source_identity.verify_checkout(self.root, self.env)
        product.write_bytes(original)
        self.git('checkout', '--detach', self.pipeline)
        with self.assertRaisesRegex(RuntimeError, 'canonical source commit'):
            source_identity.verify_checkout(self.root, self.env)

    def test_verification_rejects_receipts_from_another_binding(self):
        receipt = self.checkout()
        wrong = {
            'source_commit': self.pipeline,
            'source_tree': '0' * 40,
            'pipeline_config_commit': self.source,
            'repository': 'https://github.com/other-owner/other-repository.git',
            'authentication': 'job-token',
            'fallback_used': True,
        }
        for key, value in wrong.items():
            with self.subTest(key=key):
                self.receipt_path().write_text(json.dumps({**receipt, key: value}))
                with self.assertRaisesRegex(RuntimeError, 'evidence belongs to another'):
                    source_identity.verify_checkout(self.root, self.env)

    def test_receipt_cannot_be_reused_from_another_pipeline_or_job(self):
        receipt = self.checkout()
        for key in ('pipeline_id', 'job_id'):
            with self.subTest(key=key):
                self.receipt_path().write_text(json.dumps({**receipt, key: '123-other-run'}))
                with self.assertRaisesRegex(RuntimeError, 'evidence belongs to another'):
                    source_identity.verify_checkout(self.root, self.env)

    def test_receipt_schema_inventory_digest_and_count_are_bound_to_real_git(self):
        receipt = self.checkout()
        for key, value in (('schema', 'unreviewed/v0'),
                           ('git_tree_inventory_sha256', '0' * 64),
                           ('tracked_entries', receipt['tracked_entries'] + 1)):
            with self.subTest(key=key):
                self.receipt_path().write_text(json.dumps({**receipt, key: value}))
                with self.assertRaisesRegex(RuntimeError, 'evidence belongs to another'):
                    source_identity.verify_checkout(self.root, self.env)
        self.receipt_path().write_text('[]')
        with self.assertRaisesRegex(RuntimeError, 'structured receipt'):
            source_identity.verify_checkout(self.root, self.env)

    def test_missing_receipt_cannot_verify_a_requested_checkout(self):
        self.checkout()
        self.receipt_path().unlink()
        with self.assertRaises(FileNotFoundError):
            source_identity.verify_checkout(self.root, self.env)

    def test_submodule_tree_never_claims_a_complete_resource_checkout(self):
        self.git('update-index', '--add', '--cacheinfo',
                 '160000,' + self.source + ',unfetched-resource', cwd=self.origin)
        self.git('commit', '--quiet', '-m', 'unfetched submodule fixture', cwd=self.origin)
        self.source = self.git('rev-parse', 'HEAD', cwd=self.origin)
        self.tree = self.git('rev-parse', 'HEAD^{tree}', cwd=self.origin)
        self.env.update({'LUMO_SOURCE_COMMIT': self.source, 'LUMO_SOURCE_TREE': self.tree})
        with self.local_canonical_transport(), self.assertRaisesRegex(RuntimeError, 'Submodule resources'):
            checkout_canonical.checkout(self.root, self.env)
        self.assertFalse(self.receipt_path().exists())

    def test_partial_binding_is_rejected_by_verification_too(self):
        self.checkout()
        for changes in ({'LUMO_SOURCE_TREE': ''}, {'LUMO_SOURCE_COMMIT': ''}):
            with self.subTest(changes=changes), self.assertRaises(RuntimeError):
                source_identity.verify_checkout(self.root, {**self.env, **changes})

    def test_exported_legacy_github_sha_is_the_tested_source_not_the_scheduler(self):
        native = host_ci.NATIVE_CANONICAL_URL
        mirror = host_ci.NATIVE_GITLAB_URL
        contract = {
            'native_canonical_url': native,
            'native_gitlab_mirror_url': mirror,
            'native_transport_mode': 'github_public_bootstrap',
            'native_transport_url': native,
            'native_repository_migration_complete': False,
            'host_project_path': 'continuum-devicce-ai-group1/lumo-lernen',
        }
        with patch.dict(os.environ, self.env, clear=True):
            exported = host_ci.environment(self.root, contract, 'apk', '')
        self.assertEqual(exported['GITHUB_SHA'], self.source)
        self.assertEqual(exported['CI_COMMIT_SHA'], self.pipeline)
        self.assertNotEqual(exported['GITHUB_SHA'], exported['CI_COMMIT_SHA'])
        self.assertNotIn('GH_TOKEN', exported)

    def collect(self):
        with patch.dict(os.environ, {**self.env, 'CI_JOB_NAME': 'apk',
                                   'CI_JOB_STATUS': 'failed'}, clear=True), \
                patch.object(host_ci, 'ROOT', self.root):
            host_ci.collect()
        return json.loads((self.root / 'ci-evidence/apk/COLLECTION.json').read_text())

    def test_collection_after_fetch_failure_reports_actual_b_not_requested_a(self):
        observed = self.collect()
        self.assertEqual(observed['commit'], self.pipeline)
        self.assertEqual(observed['requested_source_commit'], self.source)
        self.assertEqual(observed['pipeline_config_commit'], self.pipeline)
        self.assertIs(observed['canonical_checkout_verified'], False)
        self.assertEqual(observed['gitlab_job_status_before_artifact_upload'], 'failed')
        self.assertNotIn('status', observed)

    def test_collection_retains_a_but_rejects_corrupt_or_foreign_receipt(self):
        receipt = self.checkout()
        observed = self.collect()
        self.assertEqual(observed['commit'], self.source)
        self.assertEqual(observed['pipeline_config_commit'], self.pipeline)
        self.assertIs(observed['canonical_checkout_verified'], True)
        # The job itself remains failed: source verification is not acceptance.
        self.assertEqual(observed['gitlab_job_status_before_artifact_upload'], 'failed')
        for raw in ('{broken json', json.dumps({**receipt, 'pipeline_id': 'another-pipeline'})):
            with self.subTest(raw=raw):
                self.receipt_path().write_text(raw)
                observed = self.collect()
                self.assertEqual(observed['commit'], self.source)
                self.assertIs(observed['canonical_checkout_verified'], False)
                self.assertNotIn('status', observed)

    def package_fixture(self):
        source_contract = self.root / '.gitlab/ci/source-contract.json'
        source_contract.parent.mkdir(parents=True)
        source_contract.write_text(json.dumps({'version': '1.2.3+4567'}))
        directory = self.root / 'dist/x86_64'
        directory.mkdir(parents=True)
        (self.root / 'build-proof').mkdir()
        for name in ('Lumo-Lernen-Neu.apk', 'SHA256SUMS.txt',
                     'APK-VERIFICATION.json', 'SPLIT-APK-IDENTITY.json'):
            (directory / name).write_bytes(b'SYNTHETIC TRANSPORT FIXTURE; NOT AN APK\n')
        provenance = {'flutter_source_commit': self.source, 'abis': ['x86_64'],
                      'tracked_source_clean': True, 'versionName': '1.2.3', 'versionCode': 4567}
        (directory / 'BUILD-PROVENANCE.json').write_text(json.dumps(provenance))
        return directory, provenance

    def test_package_upload_and_download_preserve_source_a_not_config_b(self):
        self.checkout()
        self.package_fixture()
        package_bytes = {}
        def put_verified(path, url):
            package_bytes[url] = path.read_bytes()
            return {'filename': path.name, 'bytes': path.stat().st_size,
                    'sha256': artifact_transport.digest(path), 'url': url}
        with patch.dict(os.environ, self.env, clear=True), \
                patch.object(artifact_transport, 'put_verified', side_effect=put_verified):
            artifact_transport.upload_emulator(self.root)
        manifest = json.loads((self.root / 'build-proof/EMULATOR-TRANSPORT.json').read_text())
        self.assertEqual(manifest['commit'], self.source)
        self.assertEqual(manifest['package_version'], f'1.2.3-4567-p987654-{self.source}')
        self.assertEqual(len(package_bytes), 5)
        self.assertTrue(all(self.source in url and self.pipeline not in url for url in package_bytes))
        destination = self.root / 'ci-evidence/apk/build-proof/EMULATOR-TRANSPORT.json'
        destination.parent.mkdir(parents=True)
        destination.write_text(json.dumps(manifest))
        requested = []
        def transfer(method, url, *, output=None, source=None):
            self.assertEqual(method, 'GET')
            self.assertIsNone(source)
            requested.append(url)
            output.parent.mkdir(parents=True, exist_ok=True)
            output.write_bytes(package_bytes[url])
            return 200
        with patch.dict(os.environ, self.env, clear=True), \
                patch.object(artifact_transport, 'transfer', side_effect=transfer):
            artifact_transport.download_emulator(self.root)
        self.assertEqual(set(requested), set(package_bytes))
        for url, content in package_bytes.items():
            self.assertEqual((self.root / 'candidate/x86_64' / url.rsplit('/', 1)[1]).read_bytes(), content)
        # A legacy export accidentally claiming the scheduler is rejected
        # before any private package lookup or download is attempted.
        destination.write_text(json.dumps({**manifest, 'commit': self.pipeline}))
        with patch.dict(os.environ, self.env, clear=True), \
                patch.object(artifact_transport, 'transfer') as forbidden:
            with self.assertRaisesRegex(RuntimeError, 'another pipeline or source'):
                artifact_transport.download_emulator(self.root)
            forbidden.assert_not_called()

    def test_upload_rejects_config_b_provenance_before_package_transfer(self):
        directory, provenance = self.package_fixture()
        (directory / 'BUILD-PROVENANCE.json').write_text(
            json.dumps({**provenance, 'flutter_source_commit': self.pipeline}))
        with patch.dict(os.environ, self.env, clear=True), \
                patch.object(artifact_transport, 'put_verified') as forbidden:
            with self.assertRaisesRegex(RuntimeError, 'exact source'):
                artifact_transport.upload_emulator(self.root)
            forbidden.assert_not_called()


if __name__ == '__main__':
    unittest.main()
