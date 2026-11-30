from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch
import contextlib
import io
import json
import os

import git_transport as transport


class RealGitTransportTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.root = Path(self.temporary.name)
        self.source = self.root / "source"
        self.target = self.root / "target.git"
        self.git(None, "init", str(self.source))
        self.git(self.source, "config", "user.email", "test@invalid.example")
        self.git(self.source, "config", "user.name", "LUMO test fixture")
        self.git(self.source, "checkout", "-b", "main")
        (self.source / "project.godot").write_text("fixture=1\n")
        self.git(self.source, "add", "project.godot")
        self.git(self.source, "commit", "-m", "initial fixture")
        self.initial = self.git(self.source, "rev-parse", "HEAD")
        self.git(None, "clone", "--bare", str(self.source), str(self.target))
        self.branch = "integration/lumo-transport-fixture"
        self.ref = transport.branch_ref(self.branch)
        self.git(self.source, "checkout", "-b", self.branch)

    def tearDown(self):
        self.temporary.cleanup()

    def git(self, repo, *args):
        command = ["git"] + (["-C", str(repo)] if repo else []) + list(args)
        return subprocess.check_output(command, stderr=subprocess.DEVNULL, text=True).strip()

    def commit(self, content="fixture=2\n"):
        (self.source / "project.godot").write_text(content)
        self.git(self.source, "add", "project.godot")
        self.git(self.source, "commit", "-m", "source fixture change")
        return self.git(self.source, "rev-parse", "HEAD")

    def sync(self, sha, directory="backup"):
        return transport.synchronize(str(self.source), str(self.target), self.ref, sha, self.root / directory)

    def test_actual_new_branch_preserves_identity_and_main_with_bundle(self):
        sha = self.commit()
        result = self.sync(sha)
        self.assertEqual(self.git(self.target, "rev-parse", self.ref), sha)
        self.assertEqual(self.git(self.target, "rev-parse", "main"), self.initial)
        self.assertTrue(result["backup"]["self_contained_git_bundle"])
        self.assertEqual(result["other_ref_changes_observed"], {})
        self.assertFalse(result["release_accepted"])

    def test_actual_fast_forward_and_idempotent_equal_ref(self):
        first = self.commit()
        self.sync(first)
        second = self.commit("fixture=3\n")
        self.sync(second, "second")
        self.sync(second, "third")
        self.assertEqual(self.git(self.target, "rev-parse", self.ref), second)

    def test_divergent_target_survives_rejected_sync(self):
        first = self.commit()
        self.sync(first)
        self.git(self.source, "checkout", "-b", "fixture-conflict", self.initial)
        other = self.commit("conflicting=1\n")
        self.git(self.target, "fetch", str(self.source), other)
        self.git(self.target, "update-ref", self.ref, other)
        self.git(self.source, "checkout", self.branch)
        with self.assertRaises(transport.TransportError):
            self.sync(first, "rejected")
        self.assertEqual(self.git(self.target, "rev-parse", self.ref), other)
        self.assertTrue((self.root / "rejected/target-before.bundle").is_file())

    def test_stale_source_rejected_before_backup_or_write(self):
        self.commit()
        with self.assertRaises(transport.TransportError):
            self.sync(self.initial)
        self.assertFalse((self.root / "backup").exists())

    def test_unmaterialized_lfs_prevents_push(self):
        sha = self.commit("version https://git-lfs.github.com/spec/v1\noid sha256:" + "0" * 64 + "\nsize 123\n")
        with self.assertRaisesRegex(transport.TransportError, "LFS"):
            self.sync(sha)
        self.assertNotIn(self.ref, transport.refs(str(self.target)))

    def test_main_other_project_and_ref_injection_are_rejected(self):
        for value in ("main", "other/project", "integration/lumo-x:refs/heads/main", "integration/lumo-x..y"):
            with self.subTest(value=value), self.assertRaises(transport.TransportError):
                transport.branch_ref(value)

    def test_host_target_has_its_own_canonical_source(self):
        self.assertEqual(transport.CANONICAL_SOURCES['88341389'],
                         'https://github.com/Ullmann27/lumo-lernen.git')
        self.assertEqual(transport.CANONICAL_SOURCES['88341388'], transport.SOURCE)

    def test_local_identity_rejects_dirty_and_stale_sources(self):
        current = self.commit()
        self.assertEqual(transport.local_identity(self.source, current)['commit'], current)
        with self.assertRaises(transport.TransportError):
            transport.local_identity(self.source, self.initial)
        (self.source/'project.godot').write_text('unsaved=1\n')
        with self.assertRaises(transport.TransportError):
            transport.local_identity(self.source, current)

    def test_local_identity_rejects_hidden_index_flags(self):
        current = self.commit()
        self.git(self.source, 'update-index', '--assume-unchanged', 'project.godot')
        with self.assertRaisesRegex(transport.TransportError, 'hidden'):
            transport.local_identity(self.source, current)

    def test_local_identity_rejects_real_replace_ref_with_changed_tree(self):
        current = self.commit()
        original_tree = self.git(self.source, 'rev-parse', current + '^{tree}')
        replacement = self.commit('replacement=1\n')
        replacement_tree = self.git(self.source, 'rev-parse', replacement + '^{tree}')
        self.assertNotEqual(original_tree, replacement_tree)
        self.git(self.source, 'replace', current, replacement)
        self.git(self.source, 'reset', '--hard', current)
        self.assertEqual(self.git(self.source, 'status', '--porcelain'), '')
        self.assertEqual(self.git(self.source, 'rev-parse', 'HEAD'), current)
        with self.assertRaisesRegex(transport.TransportError, 'refs/replace'):
            transport.local_identity(self.source, current)

    def test_local_identity_rejects_actual_graft_file(self):
        current = self.commit()
        (self.source/'.git/info/grafts').write_text(current + '\n')
        with self.assertRaisesRegex(transport.TransportError, 'info/grafts'):
            transport.local_identity(self.source, current)

    def test_identity_overrides_are_rejected_without_exposing_values(self):
        current = self.commit()
        for name in sorted(transport.identity_guard.IDENTITY_ENVIRONMENT):
            with self.subTest(name=name), patch.dict(os.environ, {name: 'private-value-not-to-be-printed'}):
                with self.assertRaises(transport.TransportError) as error:
                    transport.local_identity(self.source, current)
                self.assertIn(name, str(error.exception))
                self.assertNotIn('private-value-not-to-be-printed', str(error.exception))

    def test_authentication_environment_is_preserved(self):
        current = self.commit()
        env = {'GIT_ASKPASS': '/unused/auth/helper', 'SSH_AUTH_SOCK': '/unused/auth/socket',
               'GIT_CONFIG_COUNT': '1', 'GIT_CONFIG_KEY_0': 'http.extraHeader',
               'GIT_CONFIG_VALUE_0': 'Authorization: fixture-only'}
        with patch.dict(os.environ, env):
            self.assertEqual(transport.local_identity(self.source, current)['commit'], current)
            self.assertEqual(os.environ['GIT_CONFIG_VALUE_0'], 'Authorization: fixture-only')

    def test_injected_repository_config_is_rejected(self):
        current = self.commit()
        env = {'GIT_CONFIG_COUNT': '1', 'GIT_CONFIG_KEY_0': 'core.worktree',
               'GIT_CONFIG_VALUE_0': str(self.source)}
        with patch.dict(os.environ, env), self.assertRaisesRegex(transport.TransportError, 'GIT_CONFIG_KEY_0'):
            transport.local_identity(self.source, current)
        with patch.dict(os.environ, {'GIT_CONFIG_PARAMETERS': "'core.worktree=private-path'"}), \
             self.assertRaisesRegex(transport.TransportError, 'GIT_CONFIG_PARAMETERS'):
            transport.local_identity(self.source, current)

    def test_actual_three_way_cli_receipt_and_unchanged_main(self):
        current = self.commit()
        directory = self.root/'three-way'
        arguments = ['git_transport.py', '--project-id', '88341389', '--branch', self.branch,
                     '--source-commit', current, '--local-repository', str(self.source),
                     '--backup-directory', str(directory), '--apply']
        stdout = io.StringIO()
        with patch.dict(transport.TARGETS, {'88341389': str(self.target)}), \
             patch.dict(transport.CANONICAL_SOURCES, {'88341389': str(self.source)}), \
             patch('sys.argv', arguments), contextlib.redirect_stdout(stdout):
            self.assertEqual(transport.main(), 0)
        result = json.loads(stdout.getvalue())
        self.assertTrue(result['local_remote_parity']['same_commit_and_git_tree'])
        self.assertEqual(result['local_remote_parity']['local']['commit'], current)
        self.assertFalse(result['local_remote_parity']['resource_acceptance'])
        self.assertTrue((directory/'local-remote-parity.json').is_file())
        self.assertEqual(self.git(self.target, 'rev-parse', 'main'), self.initial)


if __name__ == "__main__":
    unittest.main()
