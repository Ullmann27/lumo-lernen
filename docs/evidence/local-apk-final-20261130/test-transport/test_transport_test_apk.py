"""Bounded transport contracts; every remote action below is a local fixture."""

import copy
import hashlib
import io
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

import transport_test_apk as transport


def fixture_preflight():
    return {
        'tag': transport.TAG, 'repository': transport.REPOSITORY,
        'status': 'LOCAL_PREFLIGHT_PASS', 'release_accepted': False,
        'host': {'commit': transport.HOST_COMMIT, 'tree': transport.HOST_TREE, 'tracked_source_clean': True},
        'apk': {'bytes': transport.APK_BYTES, 'sha256': transport.APK_SHA256},
        'assets': transport.asset_expectations(),
    }


class FixtureGitHub:
    """Models states only. It never invokes gh, curl, or a network endpoint."""

    def __init__(self, *, existing=False, create_error=False, partial=False,
                 bad_authenticated=False, bad_anonymous=False, change_asset=False,
                 upload_error=False, tag_conflict=False):
        self.calls = []
        self.existing = existing
        self.create_error = create_error
        self.partial = partial
        self.bad_authenticated = bad_authenticated
        self.bad_anonymous = bad_anonymous
        self.change_asset = change_asset
        self.upload_error = upload_error
        self.tag_conflict = tag_conflict
        self.published = False
        self.read_count = 0
        self.uploaded = []

    def auth_and_repository(self):
        self.calls.append('authenticated-repository-read')

    def ensure_absent(self):
        self.calls.append('absence-read')
        transport.require(not self.existing, 'The test release already exists')

    def create_draft(self, notes_path):
        self.calls.append('create-draft')
        if self.create_error:
            raise subprocess.TimeoutExpired('fixture-gh-create', 1)

    def upload_asset_once(self, release_id, name, asset):
        self.calls.append('one-asset-post:' + name)
        result = {'id': 100 + len(self.uploaded), 'name': name, 'size': asset['bytes'], 'state': 'uploaded',
                  'browser_download_url': f'https://github.com/{transport.REPOSITORY}/releases/download/{transport.TAG}/{name}'}
        self.uploaded.append(result)
        if self.upload_error:
            # The server could have accepted these bytes before the response
            # was lost. The caller must never repeat this uncertain POST.
            raise subprocess.TimeoutExpired('fixture-asset-post', 1)
        return result

    def release(self):
        self.read_count += 1
        self.calls.append('release-read')
        assets = copy.deepcopy(self.uploaded)
        if self.partial and assets:
            assets.pop()
        if self.change_asset and self.read_count > 2:
            assets[0]['id'] += 50
        page_tag = transport.TAG if self.published else 'untagged-draft-fixture'
        return {'id': 42, 'tag_name': transport.TAG, 'target_commitish': transport.HOST_COMMIT,
                'draft': not self.published, 'prerelease': True, 'name': transport.TITLE,
                'body': transport.release_notes(), 'assets': assets,
                'upload_url': f'https://uploads.github.com/repos/{transport.REPOSITORY}/releases/42/assets{{?name,label}}',
                'html_url': f'https://github.com/{transport.REPOSITORY}/releases/tag/{page_tag}'}

    def authenticated_readback(self, asset):
        self.calls.append('authenticated-bytes')
        return {'bytes': asset['bytes'], 'sha256': '0' * 64 if self.bad_authenticated else asset['sha256']}

    def ensure_tag_absent(self):
        self.calls.append('tag-absence-read')
        transport.require(not self.tag_conflict, 'The test Git tag already exists')

    def publish_test(self, release_id):
        transport.require(release_id == 42, 'Fixture detected wrong release ID')
        self.calls.append('publish-test')
        self.published = True

    def confirm_tag_and_not_latest(self, release_id):
        self.calls.append('tag-and-latest-read')

    def anonymous_readback(self, asset):
        self.calls.append('anonymous-bytes')
        return {'bytes': asset['bytes'], 'sha256': '0' * 64 if self.bad_anonymous else asset['sha256']}


class TransportContracts(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.root = Path(self.directory.name)
        self.notes = self.root / 'notes.md'
        self.notes.write_text(transport.release_notes())
        self.checkpoint = self.root / 'checkpoint.json'
        self.preflight_path = self.root / 'preflight.json'

    def tearDown(self):
        self.directory.cleanup()

    def run_fixture(self, github, preflight=None):
        with patch.object(transport, 'assert_local_unchanged'):
            return transport.upload_test(preflight or fixture_preflight(), self.preflight_path,
                                         self.notes, self.checkpoint, github=github)

    def test_stream_hash_is_computed_and_rejects_equal_length_wrong_bytes(self):
        data = b'actual original artifact bytes'
        digest = hashlib.sha256(data).hexdigest()
        self.assertEqual(transport.stream_identity(io.BytesIO(data), len(data), digest),
                         {'bytes': len(data), 'sha256': digest})
        with self.assertRaisesRegex(transport.TransportError, 'SHA-256 mismatch'):
            transport.stream_identity(io.BytesIO(b'x' * len(data)), len(data), digest)

    def test_stream_rejects_truncation_and_overrun(self):
        digest = hashlib.sha256(b'abc').hexdigest()
        for data in (b'ab', b'abcd'):
            with self.subTest(data=data), self.assertRaises(transport.TransportError):
                transport.stream_identity(io.BytesIO(data), 3, digest)

    def test_report_semantics_reject_false_host_and_native_provenance(self):
        verification = {
            'package': transport.PACKAGE, 'versionName': transport.VERSION,
            'versionCode': transport.VERSION_CODE, 'minSdk': 24, 'targetSdk': 36,
            'abis': transport.ABI, 'bytes': transport.APK_BYTES, 'sha256': transport.APK_SHA256,
            'signingCertificateSha256': transport.SIGNER, 'godot': transport.GODOT,
            'elf16KiBAligned': True, 'resourcesArscAligned': True,
        }
        provenance = {**verification, 'flutter_source_commit': transport.HOST_COMMIT,
                      'tracked_source_clean': True, 'launcher': {'fixture': True}}
        transport.validate_report_values(verification, provenance, {'fixture': True})
        false_host = {**provenance, 'flutter_source_commit': 'f' * 40}
        with self.assertRaisesRegex(transport.TransportError, 'False Flutter'):
            transport.validate_report_values(verification, false_host, {'fixture': True})
        false_native = copy.deepcopy(verification)
        false_native['godot']['revision'] = 'f' * 40
        with self.assertRaisesRegex(transport.TransportError, 'godot'):
            transport.validate_report_values(false_native, provenance, {'fixture': True})

    def test_actual_manifest_rejects_mixed_abi_and_wrong_package(self):
        correct = (f"package: name='{transport.PACKAGE}' versionCode='2109' versionName='0.15.23'\n"
                   "sdkVersion:'24'\ntargetSdkVersion:'36'\nnative-code: 'arm64-v8a'\n")
        self.assertEqual(transport.parse_badging(correct)['abis'], ['arm64-v8a'])
        for text in (correct.replace("'arm64-v8a'", "'arm64-v8a' 'x86_64'"),
                     correct.replace(transport.PACKAGE, 'invalid.other.package')):
            with self.subTest(text=text), self.assertRaises(transport.TransportError):
                transport.parse_badging(text)

    def test_family_tag_and_altered_artifact_plan_are_rejected_before_client(self):
        for change in ({'tag': 'coachpreview-build-2109'}, {'apk': {'bytes': 1, 'sha256': '0' * 64}}):
            client = FixtureGitHub()
            with self.subTest(change=change), self.assertRaises(transport.TransportError):
                self.run_fixture(client, {**fixture_preflight(), **change})
            self.assertEqual(client.calls, [])
            self.assertFalse(self.checkpoint.exists())

    def test_existing_release_is_never_reused_or_overwritten(self):
        client = FixtureGitHub(existing=True)
        with self.assertRaisesRegex(transport.TransportError, 'already exists'):
            self.run_fixture(client)
        self.assertEqual(client.calls, ['authenticated-repository-read', 'absence-read'])
        self.assertFalse(self.checkpoint.exists())

    def test_uncertain_create_is_checkpointed_and_cannot_blindly_retry(self):
        client = FixtureGitHub(create_error=True)
        with self.assertRaises(subprocess.TimeoutExpired):
            self.run_fixture(client)
        saved = json.loads(self.checkpoint.read_text())
        self.assertEqual(saved['status'], 'STOPPED_REQUIRES_RECONCILIATION')
        self.assertEqual(saved['stopped_after'], 'CREATE_DRAFT_REQUESTED')
        before = list(client.calls)
        with self.assertRaisesRegex(transport.TransportError, 'previous checkpoint'):
            self.run_fixture(client)
        self.assertEqual(client.calls, before)
        self.assertNotIn('publish-test', client.calls)

    def test_partial_upload_remains_unpublished(self):
        client = FixtureGitHub(partial=True)
        with self.assertRaisesRegex(transport.TransportError, 'Partial upload'):
            self.run_fixture(client)
        self.assertNotIn('publish-test', client.calls)
        self.assertEqual(json.loads(self.checkpoint.read_text())['stopped_after'], 'ASSET_UPLOADED')

    def test_uncertain_asset_post_is_never_repeated_and_draft_is_retained(self):
        client = FixtureGitHub(upload_error=True)
        with self.assertRaises(subprocess.TimeoutExpired):
            self.run_fixture(client)
        saved = json.loads(self.checkpoint.read_text())
        self.assertEqual(saved['stopped_after'], 'ASSET_UPLOAD_REQUESTED')
        self.assertEqual(saved['release_id'], 42)
        self.assertEqual(saved['current_asset'], transport.APK_NAME)
        self.assertEqual(client.calls.count('one-asset-post:' + transport.APK_NAME), 1)
        self.assertNotIn('publish-test', client.calls)
        before = list(client.calls)
        with self.assertRaisesRegex(transport.TransportError, 'previous checkpoint'):
            self.run_fixture(client)
        self.assertEqual(client.calls, before)

    def test_corrupt_server_bytes_block_publication(self):
        client = FixtureGitHub(bad_authenticated=True)
        with self.assertRaisesRegex(transport.TransportError, 'Authenticated readback'):
            self.run_fixture(client)
        self.assertNotIn('publish-test', client.calls)
        self.assertEqual(json.loads(self.checkpoint.read_text())['stopped_after'], 'DRAFT_ASSETS_UPLOADED')

    def test_replaced_asset_after_readback_blocks_publication(self):
        client = FixtureGitHub(change_asset=True)
        with self.assertRaisesRegex(transport.TransportError, 'Draft assets changed'):
            self.run_fixture(client)
        self.assertNotIn('publish-test', client.calls)

    def test_git_tag_created_during_transfer_blocks_publication(self):
        client = FixtureGitHub(tag_conflict=True)
        with self.assertRaisesRegex(transport.TransportError, 'Git tag already exists'):
            self.run_fixture(client)
        self.assertEqual(client.calls.count('authenticated-bytes'), 5)
        self.assertNotIn('publish-test', client.calls)
        self.assertEqual(json.loads(self.checkpoint.read_text())['stopped_after'], 'DRAFT_BYTES_VERIFIED')

    def test_anonymous_failure_records_already_published_state_without_retry(self):
        client = FixtureGitHub(bad_anonymous=True)
        with self.assertRaisesRegex(transport.TransportError, 'Anonymous readback'):
            self.run_fixture(client)
        saved = json.loads(self.checkpoint.read_text())
        self.assertEqual(saved['stopped_after'], 'TEST_PRERELEASE_PUBLISHED')
        self.assertEqual(client.calls.count('publish-test'), 1)
        self.assertNotEqual(saved['status'], 'TEST_DOWNLOAD_VERIFIED')

    def test_only_fully_read_back_draft_is_published_then_anonymously_verified(self):
        client = FixtureGitHub()
        result = self.run_fixture(client)
        split = client.calls.index('publish-test')
        self.assertEqual(len([call for call in client.calls if call.startswith('one-asset-post:')]), 5)
        self.assertEqual(client.calls[:split].count('authenticated-bytes'), 5)
        self.assertEqual(client.calls[split:].count('anonymous-bytes'), 5)
        self.assertEqual(result['status'], 'TEST_DOWNLOAD_VERIFIED')
        self.assertIs(result['release_accepted'], False)
        self.assertEqual(result['direct_apk_url'], f'https://github.com/{transport.REPOSITORY}/releases/download/{transport.TAG}/{transport.APK_NAME}')

    def test_api_errors_do_not_masquerade_as_missing_releases(self):
        client = transport.GitHub()
        failed = subprocess.CompletedProcess([], 1, b'HTTP/2.0 503 Service Unavailable\n\n{}', b'')
        with patch.object(transport.subprocess, 'run', return_value=failed), self.assertRaisesRegex(transport.TransportError, 'HTTP 503'):
            client.api('fixture-read-only-endpoint', missing_ok=True)
        missing = subprocess.CompletedProcess([], 1, b'HTTP/2.0 404 Not Found\n\n{"message":"Not Found"}', b'')
        with patch.object(transport.subprocess, 'run', return_value=missing):
            self.assertIsNone(client.api('fixture-read-only-endpoint', missing_ok=True))

    def test_a_different_authenticated_account_is_rejected(self):
        client = transport.GitHub()
        with patch.object(transport, 'command', return_value=b''), \
             patch.object(client, 'api', return_value={'login': 'different-account'}) as api, \
             self.assertRaisesRegex(transport.TransportError, 'intended owner'):
            client.auth_and_repository()
        api.assert_called_once_with('user')

    def test_pending_draft_is_resolved_via_graphql_then_read_by_numeric_id(self):
        client = transport.GitHub()
        response = {'data': {'repository': {'nameWithOwner': transport.REPOSITORY,
                    'release': {'databaseId': 42, 'tagName': transport.TAG, 'isDraft': True}}}}
        draft = FixtureGitHub().release()
        with patch.object(transport, 'command', return_value=json.dumps(response).encode()) as query, \
             patch.object(client, 'api', return_value=draft) as api:
            self.assertEqual(client.release(), draft)
            api.assert_called_once_with(f'repos/{transport.REPOSITORY}/releases/42')
            self.assertIn('graphql', query.call_args.args[0])
        with patch.object(client, 'lookup_release_id', return_value=42), \
             patch.object(client, 'api') as api, self.assertRaisesRegex(transport.TransportError, 'draft already exists'):
            client.ensure_absent()
        api.assert_not_called()

    def test_graphql_error_cannot_be_used_as_absence(self):
        client = transport.GitHub()
        output = {'errors': [{'message': 'fixture access denied'}], 'data': {'repository': None}}
        with patch.object(transport, 'command', return_value=json.dumps(output).encode()), \
             self.assertRaisesRegex(transport.TransportError, 'no absence inferred'):
            client.lookup_release_id()

    def test_untagged_draft_url_is_allowed_but_public_url_must_be_fixed_tag(self):
        client = FixtureGitHub()
        draft = client.release()
        transport.validate_release(draft, {}, draft=True, notes=transport.release_notes())
        draft['draft'] = False
        with self.assertRaisesRegex(transport.TransportError, 'Published release URL'):
            transport.validate_release(draft, {}, draft=False, notes=transport.release_notes())
        draft['draft'] = True
        draft['html_url'] = 'https://example.invalid/release'
        with self.assertRaisesRegex(transport.TransportError, 'Unexpected release URL'):
            transport.validate_release(draft, {}, draft=True, notes=transport.release_notes())

    def test_real_command_shape_keeps_original_file_draft_and_nonlatest(self):
        client = transport.GitHub()
        with patch.object(transport, 'command', return_value=b'') as mocked:
            client.create_draft(self.notes)
            args = mocked.call_args.args[0]
            self.assertNotIn(str(transport.HOST / 'dist' / transport.APK_NAME), args)
            for flag in ('--draft', '--prerelease', '--latest=false'):
                self.assertIn(flag, args)
            self.assertNotIn('--clobber', args)
            self.assertEqual(args[args.index('--target') + 1], transport.HOST_COMMIT)
        with patch.object(transport, 'command', return_value=b'HTTP/2.0 200 OK\n\n{"id":42}') as mocked:
            client.publish_test(42)
            arguments = mocked.call_args.args[0]
            self.assertEqual(arguments[1], 'api')
            self.assertEqual(arguments[arguments.index('--method') + 1], 'PATCH')
            self.assertIn(f'repos/{transport.REPOSITORY}/releases/42', arguments)
            for field in ('draft=false', 'prerelease=true', 'make_latest=false',
                          'tag_name=' + transport.TAG, 'target_commitish=' + transport.HOST_COMMIT):
                self.assertIn(field, arguments)
            mocked.assert_called_once()

    def test_raw_asset_post_has_exact_content_length_input_and_no_retry(self):
        client = transport.GitHub()
        asset = transport.asset_expectations()[transport.APK_NAME]
        response = b'HTTP/2.0 201 Created\n\n{"id":123,"state":"uploaded"}'
        with patch.object(transport, 'command', return_value=response) as command:
            self.assertEqual(client.upload_asset_once(42, transport.APK_NAME, asset)['id'], 123)
            arguments = command.call_args.args[0]
            self.assertEqual(arguments[1], 'api')
            self.assertEqual(arguments[arguments.index('--input') + 1], asset['path'])
            self.assertIn('Content-Length: ' + str(asset['bytes']), arguments)
            self.assertIn('Content-Type: application/vnd.android.package-archive', arguments)
            self.assertEqual(arguments[-1], f'https://uploads.github.com/repos/{transport.REPOSITORY}/releases/42/assets?name={transport.APK_NAME}')
            command.assert_called_once()
        with patch.object(transport, 'command', side_effect=subprocess.TimeoutExpired('fixture-post', 1)) as command, \
             self.assertRaises(subprocess.TimeoutExpired):
            client.upload_asset_once(42, transport.APK_NAME, asset)
        command.assert_called_once()

    def test_default_invocation_never_initializes_remote_client(self):
        with patch.object(transport, 'WORK', self.root), \
             patch.object(transport, 'local_preflight', return_value=fixture_preflight()), \
             patch.object(transport, 'GitHub') as client, \
             patch.object(transport.sys, 'argv', ['transport_test_apk.py']):
            (self.root / 'TEST-RELEASE-NOTES.md').write_text(transport.release_notes())
            self.assertEqual(transport.main(), 0)
            client.assert_not_called()


if __name__ == '__main__':
    unittest.main()
