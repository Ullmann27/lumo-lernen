#!/usr/bin/env python3
"""Regression tests for source identity, missing data and stale evidence."""
from __future__ import annotations

from copy import deepcopy
import hashlib
import importlib.util
import io
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

SPEC = importlib.util.spec_from_file_location(
    "source_parity", Path(__file__).with_name("source_parity.py"))
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class SourceParityTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory(prefix="source-parity-test-")
        self.root = Path(self.temporary.name)
        self.repo = self.root / "source"
        self.repo.mkdir()
        self.command("init", "-q")
        self.command("config", "user.name", "Source parity test")
        self.command("config", "user.email", "source-parity@example.invalid")
        self.command("config", "core.autocrlf", "false")
        (self.repo / "source.gd").write_text("extends Node\n")
        (self.repo / "dependency.lock").write_text("engine=4.6.3\n")
        self.commit()
        self.sha = self.command("rev-parse", "HEAD").strip()
        self.tree = self.command("rev-parse", "HEAD^{tree}").strip()

    def tearDown(self):
        self.temporary.cleanup()

    def command(self, *args):
        return subprocess.check_output(
            ["git", "-C", str(self.repo), *args], text=True,
            stderr=subprocess.STDOUT, env={**os.environ, "GIT_TERMINAL_PROMPT": "0"})

    def commit(self):
        self.command("add", "-A")
        self.command("commit", "-q", "-m", "Test source")

    def identity(self):
        return MODULE.source_identity(self.repo, self.sha, self.tree)

    def resource_manifest(self):
        data = b"original model bytes"
        (self.repo / "model.glb").write_bytes(data)
        return {"schema_version": 1, "source_commit": self.sha, "source_tree": self.tree,
                "coverage": "all_build_required_external_inputs",
                "files": [{"path": "model.glb", "bytes": len(data),
                           "sha256": hashlib.sha256(data).hexdigest()}]}

    def records(self):
        base = {"schema_version": 1, "scope": "materialized_build_inputs",
                "github_repository": "Example/game", "gitlab_project_id": 1,
                "gitlab_project_path": "example/game", "github_checked": True,
                "source_commit": self.sha, "source_tree": self.tree,
                "tree_entries_sha256": self.identity()["tree_entries_sha256"],
                "entry_count": 2, "dependency_inputs": [],
                "lfs": [], "submodules": [], "resources": [
                    {"path": "model.glb", "bytes": 1, "sha256": "a" * 64}]}
        github = {**deepcopy(base), "provider": "github", "run_id": "10",
                  "run_url": "https://github.com/Example/game/actions/runs/10"}
        gitlab = {**deepcopy(base), "provider": "gitlab", "run_id": "20",
                  "run_url": "https://gitlab.com/example/game/-/pipelines/20"}
        return github, gitlab

    def test_exact_git_identity_and_materialization(self):
        identity = self.identity()
        self.assertEqual(identity["entry_count"], 2)
        self.assertEqual(MODULE.inspect_materialized(self.repo, identity),
                         {"lfs": [], "submodules": []})

    def test_different_commit_is_rejected_even_with_same_tree(self):
        self.command("commit", "--allow-empty", "-q", "-m", "Same tree new commit")
        with self.assertRaisesRegex(MODULE.ProvenanceError, "commit differs"):
            self.identity()

    def test_different_expected_tree_is_rejected(self):
        with self.assertRaisesRegex(MODULE.ProvenanceError, "tree differs"):
            MODULE.source_identity(self.repo, self.sha, "0" * 40)

    def test_dirty_tracked_source_is_rejected(self):
        (self.repo / "source.gd").write_text("extends Node3D\n")
        with self.assertRaisesRegex(MODULE.ProvenanceError, "local changes"):
            self.identity()

    def test_missing_materialized_file_is_rejected(self):
        identity = self.identity()
        (self.repo / "source.gd").unlink()
        with self.assertRaisesRegex(MODULE.ProvenanceError, "missing"):
            MODULE.inspect_materialized(self.repo, identity)

    def test_materialized_binary_changed_after_snapshot_is_rejected(self):
        identity = self.identity()
        (self.repo / "source.gd").write_bytes(b"different bytes")
        with self.assertRaisesRegex(MODULE.ProvenanceError, "blob differs"):
            MODULE.inspect_materialized(self.repo, identity)

    def test_executable_mode_is_preserved(self):
        identity = self.identity()
        (self.repo / "source.gd").chmod(0o755)
        with self.assertRaisesRegex(MODULE.ProvenanceError, "mode changed"):
            MODULE.inspect_materialized(self.repo, identity)

    def test_unmaterialized_lfs_pointer_is_rejected_then_exact_payload_passes(self):
        payload = b"actual LFS model payload"
        pointer = (MODULE.LFS_HEADER.decode() + "oid sha256:" +
                   hashlib.sha256(payload).hexdigest() + "\nsize " + str(len(payload)) + "\n")
        (self.repo / "model.glb").write_text(pointer)
        self.commit()
        identity = MODULE.source_identity(self.repo, self.command("rev-parse", "HEAD").strip(),
                                          self.command("rev-parse", "HEAD^{tree}").strip())
        with self.assertRaisesRegex(MODULE.ProvenanceError, "LFS payload"):
            MODULE.inspect_materialized(self.repo, identity)
        (self.repo / "model.glb").write_bytes(payload)
        result = MODULE.inspect_materialized(self.repo, identity)
        self.assertEqual(result["lfs"][0]["sha256"], hashlib.sha256(payload).hexdigest())

    def test_unsafe_paths_are_rejected(self):
        for value in ("../secret", "/secret", "a/../secret", "a\\b", ".", "", "a//b"):
            with self.subTest(value=value), self.assertRaises(MODULE.ProvenanceError):
                MODULE.safe_relative(value)

    def test_missing_and_wrong_submodule_commits_are_rejected(self):
        child = self.root / "dependency"
        child.mkdir()
        for args in (("init", "-q"), ("config", "user.name", "test"),
                     ("config", "user.email", "test@example.invalid")):
            subprocess.check_call(["git", "-C", str(child), *args])
        (child / "library.txt").write_text("dependency\n")
        subprocess.check_call(["git", "-C", str(child), "add", "."])
        subprocess.check_call(["git", "-C", str(child), "commit", "-q", "-m", "Dependency"])
        self.command("-c", "protocol.file.allow=always", "submodule", "add", "-q", str(child), "dependency")
        self.commit()
        identity = MODULE.source_identity(self.repo, self.command("rev-parse", "HEAD").strip(),
                                          self.command("rev-parse", "HEAD^{tree}").strip())
        self.assertEqual(len(MODULE.inspect_materialized(self.repo, identity)["submodules"]), 1)
        sub = self.repo / "dependency"
        for args in (("config", "user.name", "test"),
                     ("config", "user.email", "test@example.invalid"),
                     ("commit", "--allow-empty", "-q", "-m", "Wrong revision")):
            subprocess.check_call(["git", "-C", str(sub), *args])
        with self.assertRaisesRegex(MODULE.ProvenanceError, "commit differs"):
            MODULE.inspect_materialized(self.repo, identity)
        (sub / ".git").unlink()
        with self.assertRaisesRegex(MODULE.ProvenanceError, "not initialized"):
            MODULE.inspect_materialized(self.repo, identity)

    def test_resource_bytes_and_source_binding(self):
        manifest = self.resource_manifest()
        self.assertEqual(len(MODULE.verify_resources(self.repo, manifest, self.identity())), 1)
        manifest["source_commit"] = "0" * 40
        with self.assertRaisesRegex(MODULE.ProvenanceError, "different source revision"):
            MODULE.verify_resources(self.repo, manifest, self.identity())

    def test_resource_hash_and_size_mismatch(self):
        for field, value in (("bytes", 1), ("sha256", "0" * 64)):
            manifest = self.resource_manifest()
            manifest["files"][0][field] = value
            with self.subTest(field=field), self.assertRaisesRegex(MODULE.ProvenanceError, "bytes differ"):
                MODULE.verify_resources(self.repo, manifest, self.identity())

    def test_missing_resource_and_duplicate_resource_are_rejected(self):
        manifest = self.resource_manifest()
        manifest["files"].append(deepcopy(manifest["files"][0]))
        with self.assertRaisesRegex(MODULE.ProvenanceError, "Duplicate"):
            MODULE.verify_resources(self.repo, manifest, self.identity())
        manifest["files"].pop()
        (self.repo / "model.glb").unlink()
        with self.assertRaisesRegex(MODULE.ProvenanceError, "regular file"):
            MODULE.verify_resources(self.repo, manifest, self.identity())

    def test_resource_symlink_escape_is_rejected(self):
        manifest = self.resource_manifest()
        external = self.root / "external.bin"
        external.write_bytes((self.repo / "model.glb").read_bytes())
        (self.repo / "model.glb").unlink()
        (self.repo / "model.glb").symlink_to(external)
        with self.assertRaisesRegex(MODULE.ProvenanceError, "escapes"):
            MODULE.verify_resources(self.repo, manifest, self.identity())

    def test_empty_resource_list_requires_explicit_scope(self):
        manifest = self.resource_manifest()
        manifest["files"] = []
        with self.assertRaisesRegex(MODULE.ProvenanceError, "explicit"):
            MODULE.verify_resources(self.repo, manifest, self.identity())
        manifest["no_external_inputs"] = True
        self.assertEqual(MODULE.verify_resources(self.repo, manifest, self.identity()), [])

    def test_two_distinct_platforms_with_equal_source_and_inputs_pass(self):
        MODULE.compare_records(*self.records(), require_inputs=True)

    def test_changed_sha_tree_inventory_and_dependency_input_cannot_pass(self):
        for field, value in (("source_commit", "0" * 40), ("source_tree", "1" * 40),
                             ("tree_entries_sha256", "f" * 64), ("dependency_inputs", [{"changed": True}])):
            left, right = self.records()
            right[field] = value
            with self.subTest(field=field), self.assertRaisesRegex(MODULE.ProvenanceError, "differs"):
                MODULE.compare_records(left, right, require_inputs=True)

    def test_cross_platform_resource_digest_mismatch_cannot_pass(self):
        left, right = self.records()
        right["resources"][0]["sha256"] = "b" * 64
        with self.assertRaisesRegex(MODULE.ProvenanceError, "input bytes differ"):
            MODULE.compare_records(left, right, require_inputs=True)

    def test_metadata_is_not_materialized_input_acceptance(self):
        left, right = self.records()
        right["scope"] = "git_source_metadata"
        with self.assertRaisesRegex(MODULE.ProvenanceError, "Metadata-only"):
            MODULE.compare_records(left, right, require_inputs=True)
        MODULE.compare_records(left, right, require_inputs=False)

    def test_unverified_or_same_provider_evidence_is_rejected(self):
        left, right = self.records()
        right["github_checked"] = False
        with self.assertRaisesRegex(MODULE.ProvenanceError, "independently"):
            MODULE.compare_records(left, right, require_inputs=True)
        with self.assertRaisesRegex(MODULE.ProvenanceError, "each provider"):
            MODULE.compare_records(left, deepcopy(left), require_inputs=True)

    def test_run_url_cannot_refer_to_a_different_recorded_run(self):
        left, right = self.records()
        right["run_id"] = "999"
        with self.assertRaisesRegex(MODULE.ProvenanceError, "recorded run"):
            MODULE.compare_records(left, right, require_inputs=True)

    def test_missing_provenance_inventory_is_rejected(self):
        left, right = self.records()
        del left["tree_entries_sha256"]
        with self.assertRaisesRegex(MODULE.ProvenanceError, "inventory hash"):
            MODULE.compare_records(left, right, require_inputs=True)

    def test_github_lookup_requires_exact_returned_commit(self):
        response = io.BytesIO(json.dumps({"sha": self.sha, "tree": {"sha": self.tree}}).encode())
        response.status = 200
        with patch.object(MODULE.urllib.request, "urlopen", return_value=response) as request:
            self.assertEqual(MODULE.github_tree("Example/game", self.sha), self.tree)
            self.assertTrue(request.call_args[0][0].full_url.endswith("/git/commits/" + self.sha))
        response = io.BytesIO(json.dumps({"sha": "0" * 40, "tree": {"sha": self.tree}}).encode())
        response.status = 200
        with patch.object(MODULE.urllib.request, "urlopen", return_value=response):
            with self.assertRaisesRegex(MODULE.ProvenanceError, "different commit"):
                MODULE.github_tree("Example/game", self.sha)

    def test_cli_metadata_record_has_explicit_limits(self):
        config = {"schema_version": 1, "github_repository": "Example/game",
                  "gitlab_project_id": 1, "gitlab_project_path": "example/game",
                  "tracked_dependency_inputs": ["dependency.lock"]}
        (self.repo / "config.json").write_text(json.dumps(config))
        self.commit()
        output = self.root / "record.json"
        arguments = [sys.executable, str(Path(MODULE.__file__)), "--repo", str(self.repo),
                     "--config", "config.json", "--expected-sha", self.command("rev-parse", "HEAD").strip(),
                     "--expected-tree", self.command("rev-parse", "HEAD^{tree}").strip(),
                     "--provider", "github", "--run-id", "10",
                     "--run-url", "https://github.com/Example/game/actions/runs/10",
                     "--output", str(output)]
        environment = {k: v for k, v in os.environ.items() if k not in ("GITHUB_REPOSITORY", "CI_PROJECT_ID")}
        result = subprocess.run(arguments + ["--metadata-only"], text=True, capture_output=True,
                                env=environment)
        self.assertEqual(result.returncode, 0, result.stderr)
        record = json.loads(output.read_text())
        self.assertEqual(record["scope"], "git_source_metadata")
        self.assertFalse(record["github_checked"])
        self.assertFalse(record["game_tests_accepted"])
        self.assertFalse(record["apk_accepted"])
        self.assertEqual(record["dependency_inputs"][0]["path"], "dependency.lock")
        output.unlink()
        result = subprocess.run(arguments, text=True, capture_output=True, env=environment)
        self.assertEqual(result.returncode, 1)
        self.assertIn("requires --resources", result.stderr)
        self.assertFalse(output.exists())


if __name__ == "__main__":
    unittest.main()

