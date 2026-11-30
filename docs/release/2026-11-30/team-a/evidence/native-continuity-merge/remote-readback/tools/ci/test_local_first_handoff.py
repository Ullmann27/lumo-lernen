from pathlib import Path
import json
import subprocess
import tempfile
import unittest
import os
from unittest.mock import patch

import local_first_handoff as handoff


class ProjectHandoffTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary.name)
        self.source = self.root/'source'
        self.target = self.root/'target'
        self.git(None, 'init', str(self.source))
        self.git(self.source, 'config', 'user.name', 'LUMO fixture')
        self.git(self.source, 'config', 'user.email', 'fixture@invalid.example')
        self.branch = 'integration/lumo-bundle-fixture'
        self.git(self.source, 'checkout', '-b', self.branch)
        (self.source/'config').mkdir()
        (self.source/'config/dual-platform.json').write_text(json.dumps({'github_repository': 'Ullmann27/lumo-godot'}))
        (self.source/'source.txt').write_text('original\n')
        self.git(self.source, 'add', '.')
        self.git(self.source, 'commit', '-m', 'base fixture')
        self.base = self.git(self.source, 'rev-parse', 'HEAD')
        self.git(None, 'clone', str(self.source), str(self.target))
        (self.source/'source.txt').write_text('actual next revision\n')
        self.git(self.source, 'add', 'source.txt')
        self.git(self.source, 'commit', '-m', 'second fixture')
        self.tip = self.git(self.source, 'rev-parse', 'HEAD')

    def tearDown(self):
        self.temporary.cleanup()

    def git(self, repo, *args):
        command = ['git'] + (['-C', str(repo)] if repo else []) + list(args)
        return subprocess.check_output(command, stderr=subprocess.DEVNULL, text=True).strip()

    def export(self, incremental=False):
        folder = self.root/('incremental' if incremental else 'full')
        handoff.export_checkpoint(self.source, 'native', self.branch, self.tip,
                                  folder, self.base if incremental else None)
        return folder

    def test_full_transfer_preserves_original_commit_without_checkout(self):
        folder = self.export()
        (self.target/'source.txt').write_text('unsaved work must remain\n')
        result = handoff.import_checkpoint(self.target, 'native', folder, 'transfer/lumo-review', self.tip)
        self.assertEqual(result['commit'], self.tip)
        self.assertEqual(self.git(self.target, 'rev-parse', 'HEAD'), self.base)
        self.assertEqual((self.target/'source.txt').read_text(), 'unsaved work must remain\n')

    def test_incremental_transfer_preserves_base_and_tree(self):
        folder = self.export(True)
        result = handoff.import_checkpoint(self.target, 'native', folder, 'transfer/lumo-delta', self.tip)
        self.assertEqual(result['tree'], self.git(self.source, 'rev-parse', 'HEAD^{tree}'))
        self.assertEqual(json.loads((folder/'lumo-handoff.json').read_text())['base_commit'], self.base)

    def test_wrong_project_export_rejected_before_writing(self):
        output = self.root/'wrong'
        with self.assertRaises(handoff.bridge.BridgeError):
            handoff.export_checkpoint(self.source, 'host', self.branch, self.tip, output, None)
        self.assertFalse(output.exists())

    def test_stale_source_export_rejected(self):
        with self.assertRaises(handoff.bridge.BridgeError):
            handoff.export_checkpoint(self.source, 'native', self.branch, self.base, self.root/'stale', None)

    def test_modified_manifest_is_rejected(self):
        folder = self.export()
        manifest = folder/'manifest.json'
        manifest.write_text(manifest.read_text()+' ')
        with self.assertRaises(handoff.bridge.BridgeError):
            handoff.import_checkpoint(self.target, 'native', folder, 'transfer/lumo-tampered', self.tip)
        self.assertFalse(self.git(self.target, 'for-each-ref', '--format=%(refname)', 'refs/heads/transfer'))

    def test_existing_transfer_branch_is_preserved(self):
        folder = self.export()
        self.git(self.target, 'branch', 'transfer/lumo-existing', self.base)
        with self.assertRaises(handoff.bridge.BridgeError):
            handoff.import_checkpoint(self.target, 'native', folder, 'transfer/lumo-existing', self.tip)
        self.assertEqual(self.git(self.target, 'rev-parse', 'transfer/lumo-existing'), self.base)

    def test_wrong_requested_commit_is_rejected(self):
        folder = self.export()
        with self.assertRaises(handoff.bridge.BridgeError):
            handoff.import_checkpoint(self.target, 'native', folder, 'transfer/lumo-wrong', self.base)

    def test_actual_hidden_worktree_changes_block_export(self):
        for flag in ('assume-unchanged', 'skip-worktree'):
            with self.subTest(flag=flag):
                folder = self.root/('hidden-' + flag)
                self.git(self.source, 'update-index', '--' + flag, 'source.txt')
                (self.source/'source.txt').write_text('unsaved real work\n')
                self.assertEqual(self.git(self.source, 'status', '--porcelain'), '')
                with self.assertRaisesRegex(handoff.bridge.BridgeError, 'hidden/skip-worktree'):
                    handoff.export_checkpoint(self.source, 'native', self.branch, self.tip, folder, None)
                self.assertFalse(folder.exists())
                self.assertEqual((self.source/'source.txt').read_text(), 'unsaved real work\n')
                self.git(self.source, 'update-index', '--no-' + flag, 'source.txt')
                (self.source/'source.txt').write_text('actual next revision\n')

    def test_real_replace_ref_blocks_project_identity_and_export(self):
        (self.source/'source.txt').write_text('replacement content\n')
        self.git(self.source, 'add', 'source.txt')
        self.git(self.source, 'commit', '-m', 'replacement fixture')
        replacement = self.git(self.source, 'rev-parse', 'HEAD')
        self.git(self.source, 'replace', self.tip, replacement)
        self.git(self.source, 'reset', '--hard', self.tip)
        with self.assertRaisesRegex(handoff.bridge.BridgeError, 'refs/replace'):
            self.export()
        self.assertFalse((self.root/'full').exists())

    def test_real_graft_blocks_export_before_output(self):
        (self.source/'.git/info/grafts').write_text(self.tip + '\n')
        with self.assertRaisesRegex(handoff.bridge.BridgeError, 'info/grafts'):
            self.export()
        self.assertFalse((self.root/'full').exists())

    def test_import_rejects_replace_refs_without_touching_existing_work(self):
        folder = self.export()
        self.git(self.target, 'fetch', str(self.source), self.tip)
        self.git(self.target, 'replace', self.base, self.tip)
        (self.target/'source.txt').write_text('unsaved destination\n')
        with self.assertRaisesRegex(handoff.bridge.BridgeError, 'refs/replace'):
            handoff.import_checkpoint(self.target, 'native', folder, 'transfer/lumo-rejected', self.tip)
        self.assertEqual((self.target/'source.txt').read_text(), 'unsaved destination\n')
        self.assertEqual(self.git(self.target, 'rev-parse', 'HEAD'), self.base)
        self.assertFalse(self.git(self.target, 'for-each-ref', '--format=%(refname)', 'refs/heads/transfer'))

    def test_import_preserves_hidden_dirty_index_and_worktree(self):
        folder = self.export()
        self.git(self.target, 'update-index', '--skip-worktree', 'source.txt')
        (self.target/'source.txt').write_text('hidden destination work\n')
        before_index = (self.target/'.git/index').read_bytes()
        result = handoff.import_checkpoint(self.target, 'native', folder, 'transfer/lumo-preserved', self.tip)
        self.assertEqual(result['commit'], self.tip)
        self.assertEqual((self.target/'.git/index').read_bytes(), before_index)
        self.assertEqual((self.target/'source.txt').read_text(), 'hidden destination work\n')
        self.assertEqual(self.git(self.target, 'rev-parse', 'HEAD'), self.base)

    def test_shallow_source_remains_rejected(self):
        shallow = self.root/'shallow'
        self.git(None, 'clone', '--depth=1', self.source.as_uri(), str(shallow))
        with self.assertRaisesRegex(handoff.bridge.BridgeError, 'Shallow'):
            handoff.export_checkpoint(shallow, 'native', self.branch, self.tip, self.root/'shallow-out', None)
        self.assertFalse((self.root/'shallow-out').exists())

    def test_shared_source_full_bundle_is_independently_reconstructed(self):
        shared = self.root/'shared'
        self.git(None, 'clone', '--shared', str(self.source), str(shared))
        self.assertTrue((shared/'.git/objects/info/alternates').is_file())
        folder = self.root/'shared-out'
        value = handoff.export_checkpoint(shared, 'native', self.branch, self.tip, folder, None)
        self.assertTrue(value['self_contained_git_bundle_verified'])
        result = handoff.import_checkpoint(self.target, 'native', folder, 'transfer/lumo-shared', self.tip)
        self.assertEqual(result['tree'], self.git(self.source, 'rev-parse', self.tip + '^{tree}'))

    def test_identity_environment_blocks_export_and_import(self):
        folder = self.export()
        for name in sorted(handoff.identity_guard.IDENTITY_ENVIRONMENT):
            with self.subTest(name=name), patch.dict(os.environ, {name: 'private-override'}):
                with self.assertRaises(handoff.bridge.BridgeError) as error:
                    handoff.export_checkpoint(self.source, 'native', self.branch, self.tip, self.root/'blocked', None)
                self.assertIn(name, str(error.exception))
                self.assertNotIn('private-override', str(error.exception))
                with self.assertRaises(handoff.bridge.BridgeError):
                    handoff.import_checkpoint(self.target, 'native', folder, 'transfer/lumo-env', self.tip)
        self.assertFalse((self.root/'blocked').exists())


if __name__ == '__main__':
    unittest.main()
