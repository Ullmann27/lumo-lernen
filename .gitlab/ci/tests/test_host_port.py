#!/usr/bin/env python3
"""Bounded tests for source identity, private transport and provider adaptation."""
from __future__ import annotations

import copy
import hashlib
import importlib.util
from contextlib import redirect_stderr, redirect_stdout
import io
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch
import zipfile

CI = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(CI))
import artifact_transport as transport
import host_ci
import toolchain


class HostPortContracts(unittest.TestCase):
    def bound_workflow_fixture(self, root, document=None):
        """Rebind real workflow bytes so structural negatives reach the DAG guard."""
        import yaml
        content = (CI.parents[1] / '.github/workflows/lumo-intelligence-2-0.yml').read_bytes()
        if document is not None:
            content = yaml.safe_dump(document, sort_keys=False).encode()
        path = root / '.github/workflows/lumo-intelligence-2-0.yml'
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(content)
        contract = host_ci.read_contract()
        contract.update(workflow_path=str(path.relative_to(root)),
                        workflow_sha256=hashlib.sha256(content).hexdigest(),
                        workflow_blob=hashlib.sha1(
                            b'blob ' + str(len(content)).encode() + b'\0' + content).hexdigest())
        return contract, yaml.safe_load(content)

    def acceptance_fixture(self, root):
        """Synthetic producer records exercise binding, never Android behavior."""
        contract = host_ci.read_contract()
        contract['version'] = '0.15.23+2107'
        identity = {'provider': 'gitlab', 'project_id': contract['host_project_id'],
                    'project_path': contract['host_project_path'], 'pipeline_id': '123',
                    'pipeline_url': 'https://gitlab.com/example/pipelines/123',
                    'job_id': '456', 'job_url': 'https://gitlab.com/example/jobs/456',
                    'commit': 'c' * 40, 'source_commit': 'c' * 40,
                    'source_tree': 'd' * 40, 'pipeline_config_commit': 'e' * 40}
        for field in ('native_commit', 'native_tree', 'native_transport_mode',
                      'native_transport_url', 'native_repository_migration_complete'):
            identity[field] = contract[field]
        keys = ['intelligence-tests', 'flutter-full', 'native-contracts',
                *['native-qa-' + group for group in host_ci.GROUPS], 'apk', 'android-tour']
        for key in keys:
            result = {'status': 'PASS', 'group': key, **identity}
            path = root / 'ci-evidence' / key / 'JOB-RESULT.json'
            path.parent.mkdir(parents=True)
            path.write_text(json.dumps(result))
        fleet = root / 'ci-evidence/apk/build-proof/fleet-pck/runtime_contract.json'
        fleet.parent.mkdir(parents=True)
        fleet.write_text('{"synthetic_fixture_only":true}\n')
        release = root / 'release'
        release.mkdir()
        apk = release / 'Lumo-Lernen-Test-0.15.23-2107.apk'
        apk.write_bytes(b'SYNTHETIC VERSION CONTRACT FIXTURE; NOT AN APK')
        provenance = {'package': contract['package'], 'versionName': '0.15.23', 'versionCode': 2107,
                      'flutter_source_commit': identity['commit'], 'abis': ['arm64-v8a'],
                      'signingCertificateSha256': contract['signer_sha256'],
                      'sha256': transport.digest(apk), 'bytes': apk.stat().st_size,
                      'tracked_source_clean': True, 'godot': {'revision': contract['native_commit']}}
        for name in ('BUILD-PROVENANCE.json', 'APK-VERIFICATION.json'):
            (release / name).write_text(json.dumps(provenance))
        (release / 'SHA256SUMS.txt').write_text(provenance['sha256'] + '  ' + apk.name + '\n')
        with zipfile.ZipFile(release / 'LUMO-INTEGRATIONSBELEGE.zip', 'w'):
            pass
        return contract, identity, keys, provenance

    ANDROID_COMPILE_RESULT = (
        'test_real_saf_bridge_compiles_against_android_api '
        '(scripts.tests.test_local_backup_transaction.LocalBackupAndroidCompileTest.'
        'test_real_saf_bridge_compiles_against_android_api) ... ')

    def native_contract_job_fixture(self, report, *, require_sdk=False):
        """Exercise the real adapter and Bash; SDK bytes/report are synthetic here."""
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'fixture-report.txt').write_text(report)
            command = ('set -euo pipefail\n' +
                ('test -f "${ANDROID_HOME:-/no-sdk}/platforms/android-36/android.jar"\n'
                 if require_sdk else '') +
                'mkdir -p build-proof\n'
                'cp fixture-report.txt build-proof/NATIVE-SPEECH-DIALOG-TESTS.txt\n')
            workflow = {'jobs': {'native-contracts': {'steps': [{'run': command}]}}}
            calls = []
            def provision_sdk(checkout, env, proof):
                calls.append(str(checkout))
                sdk = root / 'fixture-android-sdk'
                jar = sdk / 'platforms/android-36/android.jar'
                jar.parent.mkdir(parents=True)
                jar.write_bytes(b'SYNTHETIC ADAPTER FIXTURE; NOT AN ANDROID SDK')
                env['ANDROID_HOME'] = env['ANDROID_SDK_ROOT'] = str(sdk)
            captured = io.StringIO()
            with patch.dict(os.environ, {'CI_JOB_ID': 'fixture-job',
                    'CI_COMMIT_SHA': 'a' * 40, 'CI_PIPELINE_ID': 'fixture-pipeline'}), \
                    patch.object(host_ci, 'ROOT', root), \
                    patch.object(host_ci, 'verify_source_contract', return_value={'fixture': True}), \
                    patch.object(host_ci, 'load_workflow', return_value=workflow), \
                    patch.object(toolchain, 'setup_android', provision_sdk), \
                    redirect_stdout(captured), redirect_stderr(captured):
                code = host_ci.run_job('native-contracts')
            result = json.loads((root / '.ci-state/native-contracts/JOB-RESULT.json').read_text())
            return code, result, calls, captured.getvalue()

    def test_native_contracts_sdk_is_available_to_original_shell_before_tests(self):
        report = self.ANDROID_COMPILE_RESULT + 'ok\n\nRan 39 tests in 0.001s\n\nOK\n'
        code, result, calls, output = self.native_contract_job_fixture(report, require_sdk=True)
        self.assertEqual(code, 0, output)
        self.assertEqual(len(calls), 1)
        self.assertEqual(result['status'], 'PASS')
        self.assertEqual(result['native_android_compile']['status'], 'PASS')

    def test_native_contracts_actual_missing_api36_skip_cannot_pass(self):
        report = (CI / 'tests/fixtures/native-contracts-missing-api36.txt').read_text()
        code, result, calls, output = self.native_contract_job_fixture(report)
        self.assertEqual(code, 1, output)
        self.assertEqual(result['status'], 'FAIL')
        self.assertIn('Mandatory Android API36 SAF compile', result['error'])

    def test_native_compile_evidence_rejects_missing_duplicate_failed_or_unrelated_results(self):
        valid = self.ANDROID_COMPILE_RESULT + 'ok\n\nRan 39 tests in 0.001s\n\nOK\n'
        reports = {
            'missing target': 'Ran 38 tests in 0.001s\n\nOK\n',
            'duplicate target': self.ANDROID_COMPILE_RESULT + 'ok\n' + valid,
            'failed target': valid.replace('... ok', '... FAIL'),
            'wrong class': valid.replace('LocalBackupAndroidCompileTest', 'OtherCompileTest'),
            'nonzero skip footer': valid.replace('\nOK\n', '\nOK (skipped=1)\n'),
            'failed suite footer': valid.replace('\nOK\n', '\nFAILED (failures=1)\n'),
        }
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            with self.assertRaisesRegex(RuntimeError, 'Mandatory Android API36 SAF compile'):
                host_ci.require_native_android_compile(root)
            path = root / 'build-proof/NATIVE-SPEECH-DIALOG-TESTS.txt'
            path.parent.mkdir(parents=True)
            for label, report in reports.items():
                with self.subTest(case=label):
                    path.write_text(report)
                    with self.assertRaisesRegex(RuntimeError, 'Mandatory Android API36 SAF compile'):
                        host_ci.require_native_android_compile(root)

    def flutter_release_fixture(self):
        return json.loads((CI / 'tests/fixtures/flutter-3.44.9-release.json').read_text())

    def test_flutter_official_metadata_selects_exact_pinned_archive_and_sha256(self):
        fixture = self.flutter_release_fixture()
        metadata = fixture['metadata']
        expected = metadata['releases'][0]
        class StopBeforeSdkDownload(Exception):
            pass
        calls = []
        def download(url, target, sha256=None):
            calls.append((url, sha256))
            if target.name == 'flutter-releases-linux.json':
                self.assertEqual(url, fixture['source_url'])
                self.assertIsNone(sha256)
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_text(json.dumps(metadata))
                return {}
            self.assertEqual(url, metadata['base_url'] + '/' + expected['archive'])
            self.assertEqual(sha256, expected['sha256'])
            raise StopBeforeSdkDownload()
        with tempfile.TemporaryDirectory() as directory:
            with patch.object(toolchain, 'public_download', download):
                with self.assertRaises(StopBeforeSdkDownload):
                    toolchain.setup_flutter(Path(directory), {}, Path(directory) / 'proof')
        self.assertEqual(len(calls), 2)

    def test_flutter_metadata_keeps_exact_version_origin_and_digest_guards(self):
        fixture = self.flutter_release_fixture()
        for mutation, expected_error in (('origin', 'archive origin'),
                                         ('version', 'exactly 3.44.9'),
                                         ('duplicate', 'exactly 3.44.9'),
                                         ('digest', 'lacks its SHA-256')):
            metadata = json.loads(json.dumps(fixture['metadata']))
            if mutation == 'origin':
                metadata['base_url'] = 'https://another.example/releases'
            elif mutation == 'version':
                metadata['releases'][0]['version'] = '3.50.1'
            elif mutation == 'duplicate':
                metadata['releases'].append(dict(metadata['releases'][0]))
            else:
                metadata['releases'][0]['sha256'] = 'invalid'
            def download(url, target, sha256=None):
                self.assertEqual(url, fixture['source_url'])
                self.assertEqual(target.name, 'flutter-releases-linux.json')
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_text(json.dumps(metadata))
                return {}
            with self.subTest(mutation=mutation), tempfile.TemporaryDirectory() as directory:
                with patch.object(toolchain, 'public_download', download):
                    with self.assertRaisesRegex(RuntimeError, expected_error):
                        toolchain.setup_flutter(Path(directory), {}, Path(directory) / 'proof')

    def test_only_apk_uses_medium_runner(self):
        import yaml
        document = yaml.safe_load((CI / 'host.yml').read_text())
        self.assertEqual(document['default']['tags'], ['saas-linux-small-amd64'])
        self.assertEqual(document['apk']['tags'], ['saas-linux-medium-amd64'])
        for name in host_ci.JOBS:
            if name != 'apk':
                self.assertNotIn('tags', document[name])

    def test_explicit_public_bootstrap_cannot_claim_migration(self):
        contract = host_ci.read_contract()
        candidate = {**contract}
        self.assertEqual(host_ci.validate_native_transport(candidate), 'gitlab_private_candidate')
        with self.assertRaises(RuntimeError):
            host_ci.validate_native_transport({**candidate, 'native_project_id': '88341389'})
        contract = {**candidate, 'native_transport_mode': 'github_public_bootstrap',
                    'native_transport_url': host_ci.NATIVE_CANONICAL_URL,
                    'native_repository_migration_complete': False}
        self.assertEqual(host_ci.validate_native_transport(contract), 'github_public_bootstrap')
        self.assertIs(contract['native_repository_migration_complete'], False)
        for change in ({'native_transport_mode': 'auto'},
                       {'native_transport_mode': None},
                       {'native_repository_migration_complete': True},
                       {'native_repository_migration_complete': 0},
                       {'native_transport_url': host_ci.NATIVE_GITLAB_URL},
                       {'native_canonical_url': 'https://another.example/native.git'}):
            with self.assertRaises(RuntimeError):
                host_ci.validate_native_transport({**contract, **change})
        mirror = {**contract, 'native_transport_mode': 'gitlab_private_mirror',
                  'native_transport_url': host_ci.NATIVE_GITLAB_URL,
                  'native_repository_migration_complete': True}
        self.assertEqual(host_ci.validate_native_transport(mirror), 'gitlab_private_mirror')

    def test_public_git_environment_does_not_inherit_any_credentials_or_headers(self):
        original = {'PATH': '/usr/bin:/bin', 'CI_JOB_TOKEN': 'fixture-only',
                    'GH_TOKEN': 'fixture-only', 'GITHUB_TOKEN': 'fixture-only',
                    'CI_REPOSITORY_URL': 'https://token@example.invalid/repo.git',
                    'GIT_CONFIG_COUNT': '1', 'GIT_CONFIG_KEY_0': 'http.extraHeader',
                    'GIT_CONFIG_VALUE_0': 'Authorization: fixture-only',
                    'GIT_SSH_COMMAND': 'untrusted', 'CUSTOM_TOKEN': 'fixture-only'}
        actual = host_ci.public_native_git_environment(original)
        self.assertNotIn('fixture-only', json.dumps(actual))
        self.assertNotIn('CI_JOB_TOKEN', actual)
        self.assertNotIn('CI_REPOSITORY_URL', actual)
        self.assertNotIn('GIT_SSH_COMMAND', actual)
        self.assertEqual(actual['GIT_CONFIG_GLOBAL'], os.devnull)
        settings = {actual[f'GIT_CONFIG_KEY_{index}']: actual[f'GIT_CONFIG_VALUE_{index}']
                    for index in range(int(actual['GIT_CONFIG_COUNT']))}
        self.assertEqual(settings['credential.helper'], '')
        self.assertEqual(settings['http.extraHeader'], '')
        self.assertEqual(settings['http.followRedirects'], 'false')
        self.assertEqual(settings['protocol.allow'], 'never')
        self.assertEqual(settings['protocol.https.allow'], 'always')
        self.assertFalse(any('insteadOf' in key for key in settings))
        self.assertEqual(original['CI_JOB_TOKEN'], 'fixture-only')

    def test_failed_public_native_fetch_has_no_private_fallback(self):
        contract = {**host_ci.read_contract(), 'native_transport_mode': 'github_public_bootstrap',
                    'native_transport_url': host_ci.NATIVE_CANONICAL_URL,
                    'native_repository_migration_complete': False}
        calls = []
        def run(command, *, env, check):
            calls.append((command, env))
            if 'fetch' in command:
                raise subprocess.CalledProcessError(128, command)
            return subprocess.CompletedProcess(command, 0)
        with tempfile.TemporaryDirectory() as directory:
            with patch.object(host_ci.subprocess, 'run', run), patch.object(host_ci, 'git', return_value='') as git:
                with self.assertRaises(subprocess.CalledProcessError):
                    host_ci.native_checkout(Path(directory), contract,
                        {'PATH': '/usr/bin:/bin', 'CI_JOB_TOKEN': 'fixture-only'}, 'build/lumo-godot-qa')
                self.assertEqual(git.call_args.args, ('remote', 'add', 'origin', host_ci.NATIVE_CANONICAL_URL))
        self.assertEqual(len(calls), 2)
        self.assertEqual(calls[-1][0][-1], contract['native_commit'])
        self.assertTrue(all('CI_JOB_TOKEN' not in env for _, env in calls))

    def test_native_wrong_tree_is_rejected_in_bootstrap(self):
        contract = host_ci.read_contract()
        def git(*args, **kwargs):
            if args == ('rev-parse', 'HEAD'): return contract['native_commit']
            if args == ('rev-parse', 'HEAD^{tree}'): return '0' * 40
            return ''
        with tempfile.TemporaryDirectory() as directory:
            with patch.object(host_ci.subprocess, 'run'), patch.object(host_ci, 'git', git):
                with self.assertRaisesRegex(RuntimeError, 'approved commit/tree'):
                    host_ci.native_checkout(Path(directory), contract, {'PATH': '/usr/bin:/bin'}, 'build/lumo-godot-qa')
            self.assertFalse((Path(directory) / 'toolchain-proof/NATIVE-CHECKOUT.json').exists())

    def test_mixed_transport_or_migration_claim_cannot_accept(self):
        contract = host_ci.read_contract()
        identity = {'pipeline_id': '1', 'commit': 'a' * 40, 'source_tree': 'b' * 40, 'pipeline_config_commit': 'c' * 40}
        row = {**identity, 'status': 'PASS', 'group': 'intelligence-tests', 'provider': 'gitlab',
               **{key: contract[key] for key in ('native_commit', 'native_tree',
                  'native_transport_mode', 'native_transport_url', 'native_repository_migration_complete')}}
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            destination = root / 'ci-evidence/intelligence-tests/JOB-RESULT.json'
            destination.parent.mkdir(parents=True)
            for changed in ({'native_transport_mode': 'gitlab_private_mirror'},
                            {'native_transport_url': host_ci.NATIVE_GITLAB_URL},
                            {'native_repository_migration_complete': True},
                            {'native_tree': '0' * 40}):
                destination.write_text(json.dumps({**row, **changed}))
                with self.assertRaisesRegex(RuntimeError, 'same-pipeline host gate'):
                    host_ci.acceptance(root, contract, identity)

    def test_gradle_limits_are_ci_only_and_conflicting_existing_file_is_not_replaced(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            android = root / 'android/gradle.properties'
            android.parent.mkdir()
            original = (CI / 'tests/fixtures/flutter-3.44.9-gradle.properties').read_bytes()
            android.write_bytes(original)
            env = {'GRADLE_USER_HOME': '/external/gradle'}
            home = toolchain.configure_gradle_resources(root, env, root / 'proof')
            self.assertEqual(env['GRADLE_USER_HOME'], str(home))
            self.assertEqual(android.read_bytes(), original)
            self.assertEqual((home / 'gradle.properties').read_text(), toolchain.GRADLE_PROPERTIES)
            (home / 'gradle.properties').write_text('unrelated existing settings\n')
            with self.assertRaisesRegex(RuntimeError, 'Refusing to replace'):
                toolchain.configure_gradle_resources(root, env, root / 'proof')

    def test_actual_git_product_delta_fails_but_ci_only_delta_passes(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            def git(*args):
                return subprocess.check_output(['git', '-C', str(root), *args], text=True, stderr=subprocess.DEVNULL).strip()
            git('init', '--quiet')
            git('config', 'user.name', 'Local fixture')
            git('config', 'user.email', 'fixture@example.invalid')
            (root / 'product.txt').write_text('original product\n')
            git('add', 'product.txt')
            git('commit', '-qm', 'fixture base')
            base = git('rev-parse', 'HEAD')
            (root / '.gitlab-ci.yml').write_text('stages: [test]\n')
            git('add', '.gitlab-ci.yml')
            git('commit', '-qm', 'fixture CI only')
            host_ci.verify_host_base(root, {'host_base_commit': base, 'host_base_tree': git('rev-parse', base + '^{tree}')})
            (root / 'product.txt').write_text('unexpected product change\n')
            git('add', 'product.txt')
            git('commit', '-qm', 'fixture unwanted product delta')
            with self.assertRaisesRegex(RuntimeError, 'Product tree differs'):
                host_ci.verify_host_base(root, {'host_base_commit': base, 'host_base_tree': git('rev-parse', base + '^{tree}')})

    def test_all_four_native_groups_remain_explicit(self):
        import yaml
        document = yaml.safe_load((CI / 'host.yml').read_text())
        self.assertEqual(document['native-qa']['parallel']['matrix'],
                         [{'QA_GROUP': list(host_ci.GROUPS)}])
        expected = {'intelligence-tests', 'flutter-full', 'native-contracts', 'native-qa', 'apk', 'android-tour'}
        self.assertEqual({row['job'] for row in document['publish']['needs']}, expected)
        self.assertFalse(any(document[name].get('allow_failure', False) for name in host_ci.JOBS))
        self.assertEqual(document['apk']['needs'], [{'job': 'intelligence-tests', 'artifacts': False, 'optional': True}])
        self.assertEqual(document['variables']['LUMO_APK_ONLY'], '1')
        self.assertEqual(document['android-tour']['needs'], [{'job': 'apk', 'artifacts': True}])

    def test_api_rule_is_bound_and_checkpoint_does_not_auto_run(self):
        import yaml
        document = yaml.safe_load((CI.parents[1] / '.gitlab-ci.yml').read_text())
        rules = document['workflow']['rules']
        # Only the reviewed private candidate, explicitly dispatched. A push
        # and every other branch must remain excluded.
        guard = '$CI_PROJECT_ID == "88341389" && $CI_COMMIT_BRANCH == "integration/lumo-2137-schreiben-lesen-kart-20261209"'
        self.assertEqual(rules, [
            {'if': f'{guard} && $CI_PIPELINE_SOURCE =~ /^(web|api)$/'},
            {'when': 'never'},
        ])
        self.assertEqual(document['workflow']['auto_cancel']['on_new_commit'], 'none')
        self.assertFalse(document['lumo-host']['trigger']['forward']['pipeline_variables'])

    def test_changed_workflow_rejected_before_any_command(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'workflow.yml').write_text('jobs: {}\n')
            with self.assertRaisesRegex(RuntimeError, 'workflow changed'):
                host_ci.load_workflow(root, {'workflow_path': 'workflow.yml', 'workflow_blob': '0' * 40,
                                             'workflow_sha256': '0' * 64})

    def test_reviewed_workflow_keeps_six_producers_and_distinct_provider_collectors(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            contract, _ = self.bound_workflow_fixture(root)
            workflow = host_ci.load_workflow(root, contract)
            expected = ('intelligence-tests', 'flutter-full', 'native-contracts',
                        'native-qa', 'apk', 'android-tour')
            self.assertEqual(tuple(workflow['jobs']), (*expected, 'acceptance-proof'))
            self.assertEqual(host_ci.JOBS, (*expected, 'publish'))
            with self.assertRaisesRegex(RuntimeError, 'Unknown host job'):
                host_ci.job_key('acceptance-proof')

    def test_each_missing_github_producer_and_missing_collector_are_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            _, workflow = self.bound_workflow_fixture(root)
            for name in workflow['jobs']:
                with self.subTest(missing=name):
                    changed = copy.deepcopy(workflow)
                    del changed['jobs'][name]
                    contract, _ = self.bound_workflow_fixture(root, changed)
                    with self.assertRaisesRegex(RuntimeError, 'producer jobs.*incomplete'):
                        host_ci.load_workflow(root, contract)

    def test_legacy_publish_extra_job_and_invalid_job_definitions_are_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            _, workflow = self.bound_workflow_fixture(root)
            legacy = copy.deepcopy(workflow)
            legacy['jobs']['publish'] = legacy['jobs'].pop('acceptance-proof')
            extra = copy.deepcopy(workflow)
            extra['jobs']['unreviewed-producer'] = {'steps': []}
            invalid = copy.deepcopy(workflow)
            invalid['jobs']['apk'] = None
            for label, changed, reason in (
                    ('legacy publish', legacy, 'producer jobs.*incomplete'),
                    ('unreviewed extra job', extra, 'producer jobs.*incomplete'),
                    ('invalid job', invalid, 'Invalid reviewed GitHub job definition: apk')):
                with self.subTest(change=label):
                    contract, _ = self.bound_workflow_fixture(root, changed)
                    with self.assertRaisesRegex(RuntimeError, reason):
                        host_ci.load_workflow(root, contract)

    def test_each_producer_dag_edge_and_collector_dependency_are_required(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            _, workflow = self.bound_workflow_fixture(root)
            changes = []
            cycle = copy.deepcopy(workflow)
            cycle['jobs']['intelligence-tests']['needs'] = 'apk'
            changes.append(('root cycle', cycle))
            for name in ('flutter-full', 'native-contracts', 'native-qa', 'apk', 'android-tour'):
                changed = copy.deepcopy(workflow)
                del changed['jobs'][name]['needs']
                changes.append((name + ' predecessor missing', changed))
            for name in workflow['jobs']['acceptance-proof']['needs']:
                changed = copy.deepcopy(workflow)
                changed['jobs']['acceptance-proof']['needs'].remove(name)
                changes.append(('collector predecessor missing: ' + name, changed))
            for label, changed in changes:
                with self.subTest(change=label):
                    contract, _ = self.bound_workflow_fixture(root, changed)
                    with self.assertRaisesRegex(RuntimeError, 'producer DAG changed'):
                        host_ci.load_workflow(root, contract)

    def test_foreign_duplicate_and_malformed_dag_edges_are_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            _, workflow = self.bound_workflow_fixture(root)
            for needs in ('unreviewed', ['apk', 'apk'], ['native-qa'], {'apk': True}, [None], None):
                with self.subTest(needs=needs):
                    changed = copy.deepcopy(workflow)
                    changed['jobs']['android-tour']['needs'] = needs
                    contract, _ = self.bound_workflow_fixture(root, changed)
                    with self.assertRaisesRegex(RuntimeError, 'producer DAG changed: android-tour'):
                        host_ci.load_workflow(root, contract)

    def test_apk_identity_step_drains_badging_and_preserves_failures(self):
        """Execute the original Bash with large fake-tool output, not a real APK."""
        import yaml
        workflow = yaml.safe_load((CI.parents[1] / '.github/workflows/lumo-intelligence-2-0.yml').read_text())
        matches = [step['run'] for step in workflow['jobs']['apk']['steps']
                   if step.get('name') == 'Paketname und Signaturzertifikat gegen die installierte 2082 prüfen']
        self.assertEqual(len(matches), 1)
        command = matches[0]
        signer = 'a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702'
        aapt_script = (
            '#!/usr/bin/env python3\n'
            'import os, signal, sys\n'
            'signal.signal(signal.SIGPIPE, signal.SIG_DFL)\n'
            'assert sys.argv[1:3] == ["dump", "badging"]\n'
            'package = os.environ.get("FIXTURE_PACKAGE", "dev.ullmann.lumo.lumo_lernen.coachpreview")\n'
            'version = os.environ.get("FIXTURE_VERSION", "2107")\n'
            'print("package: name=\'" + package + "\' versionCode=\'" + version + "\' versionName=\'0.15.23\'")\n'
            'sys.stdout.flush()\n'
            'for _ in range(512):\n'
            '    sys.stdout.write("application-label: " + "x" * 4096 + "\\n")\n'
            'sys.stdout.flush()\n'
            'sys.exit(int(os.environ.get("FIXTURE_AAPT_EXIT", "0")))\n')
        signer_script = (
            '#!/usr/bin/env python3\n'
            'import os, sys\n'
            'assert sys.argv[1:3] == ["verify", "--print-certs"]\n'
            'print("Signer #1 certificate SHA-256 digest: " + os.environ["FIXTURE_SIGNER"])\n'
            'sys.exit(int(os.environ.get("FIXTURE_SIGNER_EXIT", "0")))\n')
        cases = (
            ('complete output', {}, 0),
            ('aapt failure after complete output', {'FIXTURE_AAPT_EXIT': '9'}, 9),
            ('wrong package', {'FIXTURE_PACKAGE': 'fixture.wrong.package'}, 1),
            ('wrong version', {'FIXTURE_VERSION': '2106'}, 1),
            ('wrong signer', {'FIXTURE_SIGNER': 'f' * 64}, 1),
            ('signer command failure', {'FIXTURE_SIGNER_EXIT': '7'}, 7),
        )
        for label, overrides, expected_code in cases:
            with self.subTest(case=label), tempfile.TemporaryDirectory() as directory:
                root = Path(directory)
                tools = root / 'sdk/build-tools/36.0.0'
                tools.mkdir(parents=True)
                for name, content in (('aapt', aapt_script), ('apksigner', signer_script)):
                    executable = tools / name
                    executable.write_text(content)
                    executable.chmod(0o755)
                (root / 'release').mkdir()
                (root / 'release/fixture.apk').write_bytes(b'SYNTHETIC SHELL FIXTURE; NOT AN APK')
                (root / 'build-proof').mkdir()
                (root / 'build-proof/CANDIDATE-SOURCE.json').write_text('{"versionCode":2107}\n')
                env = {'PATH': os.environ['PATH'], 'ANDROID_SDK_ROOT': str(root / 'sdk'),
                       'LUMO_APK_NAME': 'fixture.apk', 'GITHUB_STEP_SUMMARY': str(root / 'SUMMARY.md'),
                       'FIXTURE_SIGNER': signer, **overrides}
                result = subprocess.run(['bash', '-e', '-o', 'pipefail'], input=command,
                                        cwd=root, env=env, text=True, capture_output=True)
                self.assertEqual(result.returncode, expected_code, result.stdout + result.stderr)
                if expected_code == 0:
                    full = root / 'build-proof/APK-BADGING-FULL.txt'
                    self.assertGreater(full.stat().st_size, 2 * 1024 * 1024)
                    first = (root / 'build-proof/APK-BADGING.txt').read_text()
                    self.assertEqual(len(first.splitlines()), 1)
                    self.assertEqual(first, full.read_text().splitlines()[0] + '\n')
                    identity = (root / 'build-proof/APK-IDENTITY-ABSCHLUSS.txt').read_text()
                    self.assertIn('versionCode=2107\n', identity)
                    self.assertIn('cert_sha256=' + signer + '\n', identity)
                else:
                    self.assertFalse((root / 'build-proof/APK-IDENTITY-ABSCHLUSS.txt').exists())

    def test_unknown_condition_and_action_expression_fail_closed(self):
        with self.assertRaisesRegex(RuntimeError, 'condition'):
            host_ci.step_enabled('success() || false', 'controls', {})
        with self.assertRaisesRegex(RuntimeError, 'expression'):
            host_ci.resolve('${{ secrets.NEW_TOKEN }}', {'CI_COMMIT_REF_NAME': 'test',
                'CI_COMMIT_SHA': 'a' * 40, 'CI_PIPELINE_ID': '1'}, '', {})

    def test_native_groups_do_not_pass_by_proof_cache(self):
        outputs = {'identity': {'key': ''}, 'reuse': {'valid': 'false'}}
        self.assertTrue(host_ci.step_enabled("steps.reuse.outputs.valid != 'true'", 'racing', outputs))
        self.assertFalse(host_ci.step_enabled("steps.identity.outputs.key != ''", 'racing', outputs))
        for group in host_ci.GROUPS:
            condition = f"matrix.group == '{group}' && steps.reuse.outputs.valid != 'true'"
            for selected in host_ci.GROUPS:
                self.assertEqual(host_ci.step_enabled(condition, selected, outputs), selected == group)

    def test_bounded_checkout_and_export_path_transforms(self):
        command = ('set -euo pipefail\n'
            'git clone --filter=blob:none https://github.com/Ullmann27/lumo-godot.git build/lumo-godot-qa\n'
            'git -C build/lumo-godot-qa checkout --detach "$SOURCE"\n'
            'test "$(git -C build/lumo-godot-qa rev-parse HEAD)" = "$SOURCE"\n')
        changed, changes = host_ci.adapt_command(command, 'apk', Path('/repo'))
        self.assertIn('checkout-native build/lumo-godot-qa', changed)
        self.assertIn('rev-parse HEAD', changed)
        self.assertEqual(len(changes), 1)
        with self.assertRaisesRegex(RuntimeError, 'checkout transformation'):
            host_ci.adapt_command(command, 'flutter-full', Path('/repo'))
        changed, changes = host_ci.adapt_command('bash scripts/build_unified_apk.sh\ntest -s dist/Lumo-Lernen-Neu.apk\n', 'apk', Path('/repo'))
        self.assertEqual(changed, 'bash scripts/build_unified_apk.sh --repo build/lumo-godot-qa\ntest -s dist/Lumo-Lernen-Neu.apk\n')

    def test_missing_kvm_is_failure_and_never_software_fallback(self):
        with patch.object(Path, 'exists', return_value=False):
            with self.assertRaisesRegex(RuntimeError, 'usable /dev/kvm is absent'):
                toolchain.require_kvm()

    def test_wrong_native_checkout_path_fails_before_git(self):
        with tempfile.TemporaryDirectory() as directory:
            with self.assertRaisesRegex(RuntimeError, 'checkout path'):
                host_ci.native_checkout(Path(directory), {}, {}, '/tmp/elsewhere')

    def test_wrong_project_cannot_use_private_transport(self):
        with patch.dict(os.environ, {'CI_PROJECT_ID': '99', 'CI_JOB_TOKEN': 'fixture-only'}):
            with self.assertRaisesRegex(RuntimeError, 'reviewed host project'):
                transport.require_identity()

    def test_private_transport_does_not_forward_token_to_storage(self):
        requests = []
        class Response:
            def __init__(self, status): self.status = status
            def getheader(self, name): return 'https://signed-storage.example/download'
            def read(self, size=-1): return b''
        class Connection:
            def __init__(self, host, port, timeout): self.host = host
            def request(self, method, target, body, headers): requests.append((self.host, headers.copy()))
            def getresponse(self): return Response(302 if self.host == 'gitlab.com' else 200)
            def close(self): pass
        with patch.dict(os.environ, {'CI_PROJECT_ID': '88341389', 'CI_JOB_TOKEN': 'fixture-only'}):
            with patch.object(transport.http.client, 'HTTPSConnection', Connection):
                self.assertEqual(transport.transfer('GET', transport.package_url('one', 'two', 'three')), 200)
        self.assertEqual(requests[0][1].get('JOB-TOKEN'), 'fixture-only')
        self.assertNotIn('JOB-TOKEN', requests[1][1])

    def test_existing_different_package_is_not_overwritten(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / 'Lumo.apk'
            source.write_bytes(b'new bytes')
            calls = []
            def transfer(method, url, output=None, source=None):
                calls.append(method)
                if output is not None: output.write_bytes(b'old bytes')
                return 200
            with patch.object(transport, 'transfer', transfer):
                with self.assertRaisesRegex(RuntimeError, 'refusing overwrite'):
                    transport.put_verified(source, transport.package_url('a', 'b', 'c'))
            self.assertEqual(calls, ['HEAD', 'GET'])

    def test_unsafe_and_duplicate_baseline_archive_rejected(self):
        with tempfile.TemporaryDirectory() as directory:
            archive = Path(directory) / 'baseline.zip'
            with zipfile.ZipFile(archive, 'w') as bundle:
                bundle.writestr('../outside.apk', b'bad')
            with self.assertRaisesRegex(RuntimeError, 'Unsafe baseline'):
                transport.extract_baseline(archive, Path(directory) / 'out')
            self.assertFalse((Path(directory) / 'outside.apk').exists())

    def test_credential_helper_only_serves_exact_native_path(self):
        helper = str(CI / 'git_credential.py')
        env = {**os.environ, 'CI_PROJECT_ID': '88341389', 'CI_JOB_TOKEN': 'fixture-only'}
        # Exercise the legacy mirror regardless of the controller's ambient mode.
        env.pop('LUMO_PRIVATE_NATIVE_CANDIDATE', None)
        positive = 'protocol=https\nhost=gitlab.com\npath=continuum-devicce-ai-group1/lumo-godot-import-20261130.git\n\n'
        result = subprocess.run([sys.executable, helper, 'get'], input=positive, env=env,
                                text=True, capture_output=True, check=True)
        self.assertIn('username=gitlab-ci-token', result.stdout)
        self.assertIn('password=fixture-only', result.stdout)
        candidate_env = {**env, 'LUMO_PRIVATE_NATIVE_CANDIDATE': '1'}
        candidate_path = positive.replace('-import-20261130', '')
        for request, allowed in ((positive, False), (candidate_path, True)):
            result = subprocess.run([sys.executable, helper, 'get'], input=request, env=candidate_env,
                                    text=True, capture_output=True, check=True)
            self.assertEqual('password=fixture-only' in result.stdout, allowed)
        for request in (positive.replace('lumo-godot', 'another-repository'),
                        positive.replace('gitlab.com', 'other.example'),
                        positive.replace('https', 'http')):
            result = subprocess.run([sys.executable, helper, 'get'], input=request, env=env,
                                    text=True, capture_output=True, check=True)
            self.assertEqual(result.stdout, '')
        result = subprocess.run([sys.executable, helper, 'store'], input=positive, env=env,
                                text=True, capture_output=True, check=True)
        self.assertEqual(result.stdout, '')

    def candidate_transport_fixture(self, root, version_code=2107):
        """Synthetic transport files; this never claims an actual APK build."""
        policy = root / '.gitlab/ci/source-contract.json'
        policy.parent.mkdir(parents=True)
        policy.write_text(json.dumps({'version': '0.15.23+2107'}))
        directory = root / 'dist/x86_64'
        directory.mkdir(parents=True)
        (root / 'build-proof').mkdir()
        names = ('Lumo-Lernen-Neu.apk', 'SHA256SUMS.txt', 'BUILD-PROVENANCE.json',
                 'APK-VERIFICATION.json', 'SPLIT-APK-IDENTITY.json')
        for name in names:
            (directory / name).write_bytes(('SYNTHETIC OFFLINE TRANSPORT ' + name).encode())
        provenance = {'flutter_source_commit': 'c' * 40, 'abis': ['x86_64'],
                      'tracked_source_clean': True, 'versionName': '0.15.23',
                      'versionCode': version_code}
        (directory / 'BUILD-PROVENANCE.json').write_text(json.dumps(provenance))
        return directory, names

    def test_new_candidate_upload_uses_bound_version_and_rejects_stale_apk(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            data, names = self.candidate_transport_fixture(root)
            calls = []
            def put(source, url):
                calls.append(url)
                return {'filename': source.name, 'url': url,
                        'bytes': source.stat().st_size, 'sha256': transport.digest(source)}
            env = {'CI_PIPELINE_ID': '123', 'CI_COMMIT_SHA': 'c' * 40, 'CI_JOB_ID': '456'}
            with patch.dict(os.environ, env), patch.object(transport, 'put_verified', put):
                transport.upload_emulator(root)
            manifest = json.loads((root / 'build-proof/EMULATOR-TRANSPORT.json').read_text())
            expected = '0.15.23-2107-p123-' + 'c' * 40
            self.assertEqual(manifest['package_version'], expected)
            self.assertEqual(len(calls), len(names))
            self.assertTrue(all('/' + expected + '/' in url for url in calls))
            stale = json.loads((data / 'BUILD-PROVENANCE.json').read_text())
            stale['versionCode'] = 2106
            (data / 'BUILD-PROVENANCE.json').write_text(json.dumps(stale))
            with patch.dict(os.environ, env), patch.object(transport, 'put_verified') as upload:
                with self.assertRaisesRegex(RuntimeError, 'Emulator provenance'):
                    transport.upload_emulator(root)
                upload.assert_not_called()

    def test_new_candidate_download_keeps_same_pipeline_and_rejects_old_version(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            data, names = self.candidate_transport_fixture(root)
            env = {'CI_PIPELINE_ID': '123', 'CI_COMMIT_SHA': 'c' * 40, 'CI_JOB_ID': '456'}
            version = '0.15.23-2107-p123-' + 'c' * 40
            rows = [{'filename': name, 'bytes': (data / name).stat().st_size,
                     'sha256': transport.digest(data / name),
                     'url': transport.package_url('lumo-emulator-candidate', version, name)} for name in names]
            manifest = {'schema_version': 1, 'provider': 'gitlab', 'project_id': '88341389',
                        'pipeline_id': '123', 'commit': 'c' * 40,
                        'package_version': version, 'files': rows}
            target = root / 'ci-evidence/apk/build-proof/EMULATOR-TRANSPORT.json'
            target.parent.mkdir(parents=True)
            target.write_text(json.dumps(manifest))
            calls = []
            def download(method, url, output=None, source=None):
                calls.append((method, url))
                name = url.rsplit('/', 1)[1]
                output.parent.mkdir(parents=True, exist_ok=True)
                output.write_bytes((data / name).read_bytes())
                return 200
            with patch.dict(os.environ, env), patch.object(transport, 'transfer', download):
                transport.download_emulator(root)
            self.assertEqual(len(calls), len(names))
            for name in names:
                self.assertEqual((root / 'candidate/x86_64' / name).read_bytes(), (data / name).read_bytes())
            manifest['package_version'] = version.replace('-2107-', '-2106-')
            for row in manifest['files']:
                row['url'] = row['url'].replace('-2107-', '-2106-')
            target.write_text(json.dumps(manifest))
            with patch.dict(os.environ, env), patch.object(transport, 'transfer') as remote:
                with self.assertRaisesRegex(RuntimeError, 'Wrong immutable candidate package version'):
                    transport.download_emulator(root)
                remote.assert_not_called()

    def test_new_candidate_final_acceptance_rejects_stale_2106_provenance(self):
        """Complete synthetic gate records isolate final version binding only."""
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            contract, identity, keys, provenance = self.acceptance_fixture(root)
            release = root / 'release'
            host_ci.acceptance(root, contract, identity)
            accepted = json.loads((release / 'GITLAB-HOST-ACCEPTANCE.json').read_text())
            self.assertEqual(accepted['apk'], 'Lumo-Lernen-Test-0.15.23-2107.apk')
            self.assertEqual(accepted['required_job_results'], keys)
            self.assertEqual(accepted['status'], 'HOST_GATES_PASSED')
            self.assertEqual(accepted['shared_proof_status'], 'pending')
            self.assertIs(accepted['dual_platform_release_accepted'], False)
            self.assertFalse(accepted['dual_platform_release_accepted'])
            self.assertFalse(accepted['public_release_created'])
            self.assertFalse(accepted['publish'])
            self.assertEqual(accepted['github_validation_status'], 'requires independent same-source evidence')
            self.assertEqual(accepted['commit'], 'c' * 40)
            self.assertEqual(accepted['pipeline_config_commit'], 'e' * 40)
            provenance['versionCode'] = 2106
            for name in ('BUILD-PROVENANCE.json', 'APK-VERIFICATION.json'):
                (release / name).write_text(json.dumps(provenance))
            with self.assertRaisesRegex(RuntimeError, 'Final actual ARM64 artifact differs'):
                host_ci.acceptance(root, contract, identity)

    def test_no_missing_producer_can_be_replaced_by_a_collector_pass(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            contract, identity, keys, _ = self.acceptance_fixture(root)
            for name in ('publish', 'acceptance-proof'):
                collector = root / 'ci-evidence' / name / 'JOB-RESULT.json'
                collector.parent.mkdir(parents=True)
                collector.write_text(json.dumps({'status': 'PASS', 'group': name, **identity}))
            for name in keys:
                with self.subTest(missing=name):
                    producer = root / 'ci-evidence' / name / 'JOB-RESULT.json'
                    original = producer.read_bytes()
                    producer.unlink()
                    try:
                        with self.assertRaises(FileNotFoundError):
                            host_ci.acceptance(root, contract, identity)
                        self.assertFalse((root / 'release/GITLAB-HOST-ACCEPTANCE.json').exists())
                    finally:
                        producer.write_bytes(original)

    def test_producer_skip_success_synonyms_and_foreign_source_never_accept(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            contract, identity, keys, _ = self.acceptance_fixture(root)
            changes = ({'status': 'success'}, {'status': 'SKIP'}, {'status': 'skipped'},
                       {'provider': 'github'}, {'source_tree': 'f' * 40},
                       {'pipeline_config_commit': 'f' * 40})
            for name in keys:
                producer = root / 'ci-evidence' / name / 'JOB-RESULT.json'
                original = producer.read_bytes()
                try:
                    for change in changes:
                        with self.subTest(producer=name, change=change):
                            row = json.loads(original)
                            row.update(change)
                            producer.write_text(json.dumps(row))
                            with self.assertRaisesRegex(RuntimeError, 'same-pipeline host gate: ' + name):
                                host_ci.acceptance(root, contract, identity)
                            self.assertFalse((root / 'release/GITLAB-HOST-ACCEPTANCE.json').exists())
                finally:
                    producer.write_bytes(original)

    def collector_job_fixture(self, root, *, missing_producer=None, shared_proof_failure=False):
        """Run the real GitLab collector path; prevent any GitHub shell execution."""
        contract, identity, keys, _ = self.acceptance_fixture(root)
        workflow_contract, _ = self.bound_workflow_fixture(root)
        for field in ('workflow_path', 'workflow_blob', 'workflow_sha256'):
            contract[field] = workflow_contract[field]
        if missing_producer:
            (root / 'ci-evidence' / missing_producer / 'JOB-RESULT.json').unlink()
        env = {'CI_PROJECT_ID': contract['host_project_id'],
               'CI_PROJECT_PATH': contract['host_project_path'],
               'CI_PIPELINE_ID': identity['pipeline_id'], 'CI_JOB_ID': identity['job_id'],
               'CI_COMMIT_SHA': identity['pipeline_config_commit'],
               'LUMO_SOURCE_COMMIT': identity['commit'], 'LUMO_SOURCE_TREE': identity['source_tree'],
               'PATH': os.environ['PATH']}
        captured = io.StringIO()
        commands = []
        def setup_android(checkout, environment, proof):
            self.assertEqual(checkout, root)
            environment['ANDROID_HOME'] = environment['ANDROID_SDK_ROOT'] = str(root / 'synthetic-sdk')
        def run_own_proof_tool(command, **arguments):
            commands.append(command)
            if command == ['bash', 'scripts/install_godot_for_build.sh']:
                return subprocess.CompletedProcess(command, 0)
            self.assertEqual(command, [sys.executable, '.gitlab/ci/collect_host_proof.py'],
                             'No GitHub collector step may run in the GitLab job')
            if shared_proof_failure:
                raise subprocess.CalledProcessError(1, command)
            path = root / 'dual-platform-proof/provenance.json'
            path.parent.mkdir()
            path.write_text(json.dumps({'source': {'commit': identity['commit']},
                'validation': {'status': 'passed'}, 'fixture_scope': 'dispatch only; not an accepted APK'}))
            return subprocess.CompletedProcess(command, 0)
        with patch.dict(os.environ, env, clear=True), patch.object(host_ci, 'ROOT', root), \
                patch.object(host_ci, 'read_contract', return_value=contract), \
                patch.object(host_ci, 'verify_source_contract', return_value=identity), \
                patch.object(toolchain, 'setup_android', side_effect=setup_android), \
                patch.object(host_ci.subprocess, 'run', side_effect=run_own_proof_tool), \
                redirect_stdout(captured), redirect_stderr(captured):
            code = host_ci.run_job('publish')
        self.assertEqual(len(commands), 0 if missing_producer else 2)
        result = json.loads((root / '.ci-state/publish/JOB-RESULT.json').read_text())
        return code, result, keys, captured.getvalue()

    def test_gitlab_publish_executes_own_collector_without_github_steps(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            code, result, keys, output = self.collector_job_fixture(root)
            self.assertEqual(code, 0, output)
            self.assertEqual(result['status'], 'PASS')
            self.assertEqual(result['steps'], [])
            self.assertFalse(result['dual_platform_release_accepted'])
            self.assertFalse(result['public_release_created'])
            accepted = json.loads((root / 'release/GITLAB-HOST-ACCEPTANCE.json').read_text())
            self.assertEqual(accepted['required_job_results'], keys)
            self.assertFalse(accepted['dual_platform_release_accepted'])

    def test_gitlab_collector_job_fails_when_original_producer_is_absent(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            code, result, _, output = self.collector_job_fixture(root, missing_producer='android-tour')
            self.assertEqual(code, 1, output)
            self.assertEqual(result['status'], 'FAIL')
            self.assertEqual(result['steps'], [])
            self.assertFalse(result['dual_platform_release_accepted'])
            self.assertFalse(result['public_release_created'])
            self.assertIn('android-tour', result['error'])
            self.assertFalse((root / 'release/GITLAB-HOST-ACCEPTANCE.json').exists())

    def test_late_shared_proof_failure_never_leaves_a_final_host_pass(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            code, result, _, output = self.collector_job_fixture(root, shared_proof_failure=True)
            self.assertEqual(code, 1, output)
            self.assertEqual(result['status'], 'FAIL')
            accepted = json.loads((root / 'release/GITLAB-HOST-ACCEPTANCE.json').read_text())
            self.assertEqual(accepted['status'], 'HOST_GATES_PASSED')
            self.assertEqual(accepted['shared_proof_status'], 'pending')
            self.assertFalse(accepted['dual_platform_release_accepted'])
            self.assertFalse((root / 'dual-platform-proof/provenance.json').exists())

    def test_candidate_version_rejects_malformed_or_missing_binding(self):
        self.assertEqual(transport.version_identity({'version': '0.15.23+2107'}), ('0.15.23', 2107))
        self.assertEqual(transport.version_identity({'version': '0.15.23+2106'}), ('0.15.23', 2106))
        for value in (None, '', '0.15.23', '0.15.23+0', '0.15.23+02107', '0.15.23+2107/extra', True):
            with self.subTest(value=value), self.assertRaisesRegex(RuntimeError, 'Invalid committed candidate version'):
                transport.version_identity({'version': value})

    def test_incomplete_final_evidence_cannot_accept_an_apk(self):
        with tempfile.TemporaryDirectory() as directory:
            with self.assertRaises(FileNotFoundError):
                host_ci.acceptance(Path(directory), host_ci.read_contract(),
                                   {'pipeline_id': '1', 'commit': 'a' * 40,
                                    'source_tree': 'b' * 40, 'pipeline_config_commit': 'c' * 40})


if __name__ == '__main__':
    unittest.main(verbosity=2)
