"""Publication boundary regressions; fixtures never claim a real APK or CI PASS."""
from __future__ import annotations

import copy
import importlib.util
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

MODULE_PATH = Path(__file__).resolve().parents[1] / "require_dual_platform_release.py"
SPEC = importlib.util.spec_from_file_location("release_guard", MODULE_PATH)
GUARD = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(GUARD)


class PublicationBoundaryTest(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        (self.root / "tools").mkdir()
        (self.root / "ci").mkdir()
        (self.root / "tools/verify_dual_platform_provenance.py").write_text("# fixture gate\n")
        self.policy = self.root / "ci/dual-platform-policy.json"
        self.policy.write_text(json.dumps({
            "repository": "fixture/game", "expected_signing_certificate_sha256": "d" * 64,
        }))
        self.github = self.root / "github.json"
        self.gitlab = self.root / "gitlab.json"
        self.github.write_text("{}")
        self.gitlab.write_text("{}")
        self.apk = self.root / "fixture.apk"
        self.apk.write_bytes(b"SYNTHETIC GUARD FIXTURE, NOT AN APK")
        self.commit, self.tree = "a" * 40, "b" * 40
        self.record = {
            "schema": "game.dual-ci-acceptance/v1", "status": "passed",
            "provider_status_verified": True,
            "source": {"repository": "fixture/game", "commit": self.commit, "tree": self.tree},
            "artifacts": [{"kind": "apk", "source_commit": self.commit,
                           "bytes": self.apk.stat().st_size, "sha256": GUARD.digest(self.apk),
                           "signing_certificate_sha256": "d" * 64}],
            "github_artifacts": [],
        }
        self.calls = []

    def runner(self, command, **kwargs):
        self.calls.append(command)
        output = Path(command[command.index("--output") + 1])
        self.assertFalse(output.exists(), "the guard must never reuse an earlier PASS")
        output.write_text(json.dumps(self.record))
        return subprocess.CompletedProcess(command, 0)

    def invoke(self, **overrides):
        arguments = dict(root=self.root, artifacts=[self.apk], policy_path=self.policy,
                         github_path=self.github, gitlab_path=self.gitlab,
                         source_commit=self.commit, repository="fixture/game",
                         runner=self.runner, source_reader=lambda root: (self.commit, self.tree))
        arguments.update(overrides)
        return GUARD.require_release(**arguments)

    def test_actual_artifact_bytes_match_fresh_live_verifier_result(self):
        result = self.invoke()
        self.assertEqual(result["source"]["commit"], self.commit)
        self.assertEqual(len(self.calls), 1)
        self.assertIn("verify", self.calls[0])
        self.assertNotIn("--offline", self.calls[0])

    def test_missing_provider_input_fails_before_any_verification(self):
        self.gitlab.unlink()
        with self.assertRaisesRegex(GUARD.ReleaseBlocked, "GitLab evidence"):
            self.invoke()
        self.assertEqual(self.calls, [])

    def test_unknown_or_unbound_policy_fails(self):
        with self.assertRaisesRegex(GUARD.ReleaseBlocked, "repository differs"):
            self.invoke(repository="somebody/else")
        external = self.root / "alternate.json"
        external.write_text(self.policy.read_text())
        with self.assertRaisesRegex(GUARD.ReleaseBlocked, "canonical path"):
            self.invoke(policy_path=external)

    def test_failed_verifier_cannot_reuse_a_stale_pass(self):
        def failed(command, **kwargs):
            self.runner(command, **kwargs)
            return subprocess.CompletedProcess(command, 1)
        with self.assertRaisesRegex(GUARD.ReleaseBlocked, "did not pass"):
            self.invoke(runner=failed)

    def test_exit_zero_without_fresh_evidence_is_rejected(self):
        with self.assertRaisesRegex(GUARD.ReleaseBlocked, "fresh dual-platform acceptance"):
            self.invoke(runner=lambda command, **kwargs: subprocess.CompletedProcess(command, 0))

    def test_infrastructure_or_unverified_provider_status_blocks_publication(self):
        for field, value in (("status", "blocked_infrastructure"), ("provider_status_verified", False)):
            with self.subTest(field=field):
                saved = copy.deepcopy(self.record)
                self.record[field] = value
                with self.assertRaisesRegex(GUARD.ReleaseBlocked, "live provider"):
                    self.invoke()
                self.record = saved

    def test_wrong_source_tree_or_repository_is_rejected(self):
        for key, wrong in (("commit", "c" * 40), ("tree", "c" * 40), ("repository", "other/game")):
            with self.subTest(key=key):
                saved = copy.deepcopy(self.record)
                self.record["source"][key] = wrong
                with self.assertRaisesRegex(GUARD.ReleaseBlocked, "different source"):
                    self.invoke()
                self.record = saved

    def test_old_publication_source_and_changed_artifact_are_rejected(self):
        with self.assertRaisesRegex(GUARD.ReleaseBlocked, "checked-out commit"):
            self.invoke(source_commit="c" * 40)
        self.apk.write_bytes(b"DIFFERENT SYNTHETIC BYTES")
        with self.assertRaisesRegex(GUARD.ReleaseBlocked, "absent from"):
            self.invoke()

    def test_changed_bytes_during_verification_are_rejected(self):
        def changed(command, **kwargs):
            result = self.runner(command, **kwargs)
            self.apk.write_bytes(b"MUTATED")
            return result
        with self.assertRaisesRegex(GUARD.ReleaseBlocked, "changed during"):
            self.invoke(runner=changed)

    def test_wrong_signer_in_accepted_rows_is_rejected(self):
        self.record["artifacts"][0]["signing_certificate_sha256"] = "e" * 64
        with self.assertRaisesRegex(GUARD.ReleaseBlocked, "signing identity"):
            self.invoke()

    def test_missing_duplicate_and_symlink_artifacts_are_rejected(self):
        for artifacts in ([], [self.apk, self.apk], [self.root / "missing.apk"]):
            with self.subTest(artifacts=artifacts), self.assertRaises(GUARD.ReleaseBlocked):
                self.invoke(artifacts=artifacts)
        link = self.root / "symlink.apk"
        link.symlink_to(self.apk)
        with self.assertRaisesRegex(GUARD.ReleaseBlocked, "regular publication artifact"):
            self.invoke(artifacts=[link])

    def test_source_change_during_verification_is_rejected(self):
        observations = iter([(self.commit, self.tree), ("c" * 40, self.tree)])
        with self.assertRaisesRegex(GUARD.ReleaseBlocked, "Source checkout changed"):
            self.invoke(source_reader=lambda root: next(observations))

    def test_final_signing_does_not_require_private_keys_on_gitlab(self):
        policy = json.loads(self.policy.read_text())
        policy["final_signed_apk_required"] = True
        self.policy.write_text(json.dumps(policy))
        self.invoke()
        position = self.calls[0].index("--final-apk")
        self.assertEqual(self.calls[0][position + 1], str(self.apk))
        self.assertNotIn("--keystore", self.calls[0])

    def test_separate_owner_signer_keeps_the_exact_tested_product_source(self):
        policy = json.loads(self.policy.read_text())
        policy["release_checkout_mode"] = "separate-signer"
        self.policy.write_text(json.dumps(policy))
        signer_source = lambda root: ("c" * 40, "e" * 40)
        result = self.invoke(source_reader=signer_source)
        self.assertEqual(result["source"]["commit"], self.commit)
        with self.assertRaisesRegex(GUARD.ReleaseBlocked, "exact independently tested"):
            self.invoke(source_reader=signer_source, source_commit=None)
        self.record["source"]["commit"] = "f" * 40
        with self.assertRaisesRegex(GUARD.ReleaseBlocked, "different source"):
            self.invoke(source_reader=signer_source)

    def test_real_checkout_requires_tracked_unchanged_policy_and_verifiers(self):
        (self.root / "tools/require_dual_platform_release.py").write_text("# explicit fixture\n")
        def git(*arguments):
            return subprocess.check_output(["git", "-C", str(self.root), *arguments],
                                           stderr=subprocess.PIPE, text=True).strip()
        git("init", "-q")
        git("config", "user.name", "Synthetic guard test")
        git("config", "user.email", "guard-test@example.invalid")
        git("add", "ci/dual-platform-policy.json", "tools/require_dual_platform_release.py",
            "tools/verify_dual_platform_provenance.py")
        git("commit", "-qm", "Synthetic publication-boundary fixture")
        self.assertEqual(GUARD.current_source(self.root),
                         (git("rev-parse", "HEAD"), git("rev-parse", "HEAD^{tree}")))
        self.policy.write_text("{}")
        with self.assertRaisesRegex(GUARD.ReleaseBlocked, "differs from HEAD"):
            GUARD.current_source(self.root)
        git("checkout", "--", "ci/dual-platform-policy.json")
        git("rm", "--cached", "ci/dual-platform-policy.json")
        with self.assertRaises(subprocess.CalledProcessError):
            GUARD.current_source(self.root)

    def test_cli_without_both_evidence_paths_fails_closed(self):
        with patch.dict(os.environ, {}, clear=True):
            self.assertEqual(GUARD.main(["--artifact", str(self.apk)]), 1)


if __name__ == "__main__":
    unittest.main(verbosity=2)
