"""Synthetic release-orchestration regressions; no service or publication call."""
from __future__ import annotations

import copy
import hashlib
import importlib.util
import io
import json
from pathlib import Path
import stat
import subprocess
import sys
import tempfile
import unittest
import warnings
from unittest import mock
import zipfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import complete_dual_platform_release as completion
import collect_github_dual_platform_proof as collector
import verify_dual_platform_provenance as gate


def zipped(files):
    output = io.BytesIO()
    with zipfile.ZipFile(output, "w") as archive:
        for name, value in files.items():
            archive.writestr(name, value)
    return output.getvalue()


class CompletionPreparationTest(unittest.TestCase):
    def setUp(self):
        self.work = tempfile.TemporaryDirectory()
        self.addCleanup(self.work.cleanup)
        self.root = Path(self.work.name)
        self.commit = "a" * 40
        self.policy = {
            "schema": gate.POLICY_SCHEMA, "repository": "fixture/game",
            "primary_provider": "github", "independent_provider": "gitlab",
            "gitlab_projects": [{"id": 2, "path": "fixture/game"}],
            "required_checks": [{"id": "all-tests", "scope": "Complete synthetic fixture tests"}],
            "required_artifact_kinds": ["pck"], "require_fresh_import": True,
            "engine": {"version": "fixture", "binary_sha256": "b" * 64},
            "resources_prefixes": ["assets/"], "dependency_globs": ["lock.json"],
            "github_workflow_path": ".github/workflows/full-qa.yml",
        }
        self.gh_record = {"source": {"commit": self.commit}, "environment": {"provider": "github", "run_id": "1", "job_id": "9"}}
        self.gl_record = {"source": {"commit": self.commit}, "environment": {"provider": "gitlab", "run_id": "3", "job_id": "4"}}
        self.gh_zip = zipped({"provenance.json": json.dumps(self.gh_record)})
        self.gl_zip = zipped({"dual-proof/provenance.json": json.dumps(self.gl_record)})
        self.gh_run = {"head_sha": self.commit, "status": "completed", "conclusion": "success", "path": self.policy["github_workflow_path"]}
        self.gl_run = {"sha": self.commit, "status": "success"}
        self.job = {"id": 4, "name": "native:acceptance-proof", "status": "success", "allow_failure": False,
                    "pipeline": {"id": 3}, "commit": {"id": self.commit}}
        self.artifact = {"id": 5, "name": "dual-platform-proof", "expired": False,
                         "workflow_run": {"id": 1, "head_sha": self.commit},
                         "digest": "sha256:" + hashlib.sha256(self.gh_zip).hexdigest()}
        self.downloads = []
        self.variables = []

    def fetch(self, url, provider):
        if url.endswith("/actions/runs/1"):
            return self.gh_run
        if url.endswith("/pipelines/3"):
            return self.gl_run
        if url.endswith("/pipelines/3/variables"):
            return self.variables
        if "/pipelines/3/jobs?" in url:
            return [self.job]
        if "/actions/runs/1/artifacts?" in url:
            return {"artifacts": [self.artifact]}
        self.fail("Unexpected fixture API endpoint: " + url)

    def download(self, url, provider, path):
        self.downloads.append((url, provider))
        path.write_bytes(self.gh_zip if provider == "github" else self.gl_zip)

    def prepare(self, **changes):
        arguments = dict(policy=self.policy, commit=self.commit, github_run="1", gitlab_project="2",
                         gitlab_pipeline="3", output=self.root / "new-proof", fetch=self.fetch, download=self.download)
        arguments.update(changes)
        return completion.prepare_inputs(**arguments)

    def test_original_archives_are_selected_by_live_provider_identity(self):
        paths = self.prepare()
        self.assertEqual(json.loads(paths["github"].read_text()), self.gh_record)
        self.assertEqual(json.loads(paths["gitlab"].read_text()), self.gl_record)
        self.assertEqual(self.downloads, [
            ("https://api.github.com/repos/fixture/game/actions/artifacts/5/zip", "github"),
            ("https://gitlab.com/api/v4/projects/2/jobs/4/artifacts", "gitlab"),
        ])
        self.assertFalse((self.root / "new-proof/acceptance.json").exists())

    def test_current_in_progress_workflow_cannot_accept_itself(self):
        self.gh_run.update(status="in_progress", conclusion=None)
        with self.assertRaisesRegex(gate.GateError, "not completed successfully"):
            self.prepare()
        self.assertEqual(self.downloads, [])

    def test_other_source_or_workflow_is_rejected_before_download(self):
        for key, value in (("head_sha", "c" * 40), ("path", ".github/workflows/only-lint.yml"), ("conclusion", "failure")):
            with self.subTest(key=key):
                original = copy.deepcopy(self.gh_run)
                self.gh_run[key] = value
                with self.assertRaises(gate.GateError):
                    self.prepare()
                self.gh_run = original
        self.assertEqual(self.downloads, [])

    def test_unreviewed_project_and_malformed_ids_are_rejected(self):
        for changes in ({"gitlab_project": "7"}, {"github_run": "1/other"}, {"commit": "main"}):
            with self.subTest(changes=changes), self.assertRaises(gate.GateError):
                self.prepare(**changes)
        self.assertEqual(self.downloads, [])

    def test_failed_other_source_or_allowed_failure_gitlab_job_is_rejected(self):
        self.gl_run["sha"] = "c" * 40
        with self.assertRaises(gate.GateError):
            self.prepare()
        self.gl_run["sha"] = self.commit
        for key, value in (("status", "failed"), ("allow_failure", True), ("pipeline", {"id": 8}), ("commit", {"id": "c" * 40})):
            with self.subTest(key=key):
                original = copy.deepcopy(self.job)
                self.job[key] = value
                with self.assertRaises(gate.GateError):
                    self.prepare()
                self.job = original
        self.assertEqual(self.downloads, [])

    def test_original_github_archive_digest_is_checked(self):
        self.artifact["digest"] = "sha256:" + "f" * 64
        with self.assertRaisesRegex(gate.GateError, "original digest"):
            self.prepare()

    def test_artifact_from_another_run_is_rejected(self):
        self.artifact["workflow_run"]["id"] = 10
        with self.assertRaisesRegex(gate.GateError, "another run or source"):
            self.prepare()
        self.assertEqual(self.downloads, [])

    def test_downloaded_record_cannot_claim_another_source(self):
        self.gl_record["source"]["commit"] = "c" * 40
        self.gl_zip = zipped({"dual-proof/provenance.json": json.dumps(self.gl_record)})
        with self.assertRaisesRegex(gate.GateError, "another source"):
            self.prepare()

    def test_output_cannot_reuse_earlier_files(self):
        (self.root / "new-proof").mkdir()
        with self.assertRaisesRegex(gate.GateError, "new empty directory"):
            self.prepare()
        self.assertEqual(self.downloads, [])

    def test_opted_in_transport_binds_canonical_source_to_original_pipeline_variables(self):
        self.policy["gitlab_source_transport"] = "fresh-canonical-checkout"
        execution = "e" * 40
        self.gl_run["sha"] = execution
        self.job["commit"]["id"] = execution
        self.variables = [{"key": "LUMO_PRODUCT_COMMIT", "value": self.commit},
                          {"key": "LUMO_GITHUB_ACCEPTANCE_RUN", "value": "1"}]
        self.gl_record["environment"].update(source_transport="fresh-canonical-checkout",
                                             execution_commit=execution, github_acceptance_run="1")
        self.gl_zip = zipped({"dual-proof/provenance.json": json.dumps(self.gl_record)})
        self.assertEqual(json.loads(self.prepare()["gitlab"].read_text())["source"]["commit"], self.commit)
        self.variables[0]["value"] = "f" * 40
        with self.assertRaisesRegex(gate.GateError, "another product commit"):
            self.prepare(output=self.root / "wrong-source")
        self.variables[0]["value"] = self.commit
        self.variables[1]["value"] = "99"
        with self.assertRaisesRegex(gate.GateError, "first-provider acceptance"):
            self.prepare(output=self.root / "wrong-run")

    def test_transport_requires_opt_in_and_downloaded_execution_identity(self):
        self.gl_run["sha"] = "e" * 40
        with self.assertRaisesRegex(gate.GateError, "exact GitHub source"):
            self.prepare()
        self.policy["gitlab_source_transport"] = "fresh-canonical-checkout"
        self.job["commit"]["id"] = self.gl_run["sha"]
        self.variables = [{"key": "LUMO_PRODUCT_COMMIT", "value": self.commit},
                          {"key": "LUMO_GITHUB_ACCEPTANCE_RUN", "value": "1"}]
        with self.assertRaisesRegex(gate.GateError, "original canonical transport"):
            self.prepare()


class ArchiveBoundaryTest(unittest.TestCase):
    def test_path_traversal_symlinks_and_duplicate_members_are_rejected(self):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work)
            cases = []
            for name in ("../outside", "/absolute", "a/../../outside", "back\\slash"):
                cases.append(zipped({name: "fixture"}))
            buffer = io.BytesIO()
            with zipfile.ZipFile(buffer, "w") as archive:
                link = zipfile.ZipInfo("link")
                link.create_system = 3
                link.external_attr = (stat.S_IFLNK | 0o777) << 16
                archive.writestr(link, "outside")
            cases.append(buffer.getvalue())
            buffer = io.BytesIO()
            with warnings.catch_warnings():
                warnings.simplefilter("ignore", UserWarning)
                with zipfile.ZipFile(buffer, "w") as archive:
                    archive.writestr("same", "one")
                    archive.writestr("same", "two")
            cases.append(buffer.getvalue())
            for number, content in enumerate(cases):
                archive = root / f"case-{number}.zip"
                archive.write_bytes(content)
                with self.subTest(number=number), self.assertRaises(gate.GateError):
                    completion.extract_archive(archive, root / f"out-{number}")
            self.assertFalse((root.parent / "outside").exists())


class NativeAndCollectorBoundaryTest(unittest.TestCase):
    @staticmethod
    def commit_contract(root):
        subprocess.run(["git", "init", "-q", str(root)], check=True)
        subprocess.run(["git", "-C", str(root), "add", "config", "ci"], check=True)
        subprocess.run(["git", "-C", str(root), "-c", "user.name=Synthetic Test", "-c",
                        "user.email=synthetic@example.invalid", "commit", "-qm", "Synthetic native contract"], check=True)

    def test_native_contract_must_be_committed_unchanged_regular_files(self):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work)
            (root / "config").mkdir()
            (root / "ci").mkdir()
            paths = ("config/godot-source.json", "config/godot-acceptance.json", "ci/native-dual-platform-policy.json")
            for path in paths:
                (root / path).write_text('{"synthetic":true}')
            subprocess.run(["git", "init", "-q", str(root)], check=True)
            with self.assertRaisesRegex(gate.GateError, "absent from the reviewed host commit"):
                completion.require_committed_native_contract(root)
            self.commit_contract(root)
            self.assertEqual(set(completion.require_committed_native_contract(root)), set(paths))
            altered = root / paths[-1]
            original = altered.read_bytes()
            altered.write_text('{"synthetic":"changed"}')
            with self.assertRaisesRegex(gate.GateError, "differs from the reviewed host commit"):
                completion.require_committed_native_contract(root)
            altered.unlink()
            outside = root.parent / (root.name + "-synthetic-policy")
            try:
                outside.write_bytes(original)
                altered.symlink_to(outside)
                with self.assertRaisesRegex(gate.GateError, "regular committed file"):
                    completion.require_committed_native_contract(root)
            finally:
                outside.unlink(missing_ok=True)

    def test_native_handoff_binds_the_actual_pck_inside_the_final_apk(self):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work)
            (root / "config").mkdir()
            (root / "ci").mkdir()
            (root / "out").mkdir()
            revision = "d" * 40
            payload = b"GDPC SYNTHETIC UNIT FIXTURE"
            digest = hashlib.sha256(payload).hexdigest()
            (root / "config/godot-source.json").write_text(json.dumps({"revision": revision, "engine": "4.6.3"}))
            (root / "config/godot-acceptance.json").write_text(json.dumps({
                "schema": "game.native-handoff/v1", "source_commit": revision, "github_run_id": 1,
                "gitlab_project_id": 2, "gitlab_pipeline_id": 3, "pck_sha256": digest,
            }))
            (root / "ci/native-dual-platform-policy.json").write_text(json.dumps({
                "repository": "Ullmann27/lumo-godot", "engine": {
                    "version": "4.6.3.stable.official.7d41c59c4", "binary_sha256": "b" * 64},
            }))
            self.commit_contract(root)
            packaged = {"revision": revision, "engine": "4.6.3", "pck_sha256": digest, "bytes": len(payload)}
            apk = root / "synthetic.apk"
            apk.write_bytes(zipped({"assets/lumo_game.pck": payload, "assets/lumo_game_source.json": json.dumps(packaged)}))
            accepted = {"status": "passed", "provider_status_verified": True, "source": {"commit": revision},
                        "github_run": "synthetic-github", "gitlab_pipeline": "synthetic-gitlab", "artifacts": [],
                        "github_artifacts": [{"kind": "pck", "source_commit": revision, "sha256": digest, "bytes": len(payload)}]}
            def prepare(*arguments):
                destination = arguments[-1]
                destination.mkdir()
                return {"github": destination / "github.json", "gitlab": destination / "gitlab.json"}
            real_run = subprocess.run
            def verify(command, **kwargs):
                if command[0] == "git":
                    return real_run(command, **kwargs)
                Path(command[command.index("--output") + 1]).write_text(json.dumps(accepted))
                return completion.subprocess.CompletedProcess(command, 0)
            with mock.patch.object(completion, "prepare_inputs", side_effect=prepare), \
                    mock.patch.object(completion.subprocess, "run", side_effect=verify):
                policy = {"engine": {"binary_sha256": "b" * 64}}
                result = completion.verify_native_handoff(root, apk, root / "out", policy)
                self.assertEqual(result["pck_sha256"], digest)
                accepted["github_artifacts"][0]["sha256"] = "e" * 64
                (root / "second").mkdir()
                with self.assertRaisesRegex(gate.GateError, "not accepted"):
                    completion.verify_native_handoff(root, apk, root / "second", policy)
                with self.assertRaisesRegex(gate.GateError, "does not match the packaged runtime"):
                    completion.verify_native_handoff(root, apk, root / "unmatched", {"engine": {"binary_sha256": "c" * 64}})

    def test_historical_pin_is_rejected_before_any_native_network_call(self):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work)
            (root / "config").mkdir()
            old = "67ba1b0e516bb685dbbb84350f180715a0213077"
            (root / "config/godot-source.json").write_text(json.dumps({"revision": old, "engine": "4.6.3"}))
            with mock.patch.object(completion, "prepare_inputs") as network:
                with self.assertRaisesRegex(gate.GateError, "historical native pin"):
                    completion.verify_native_handoff(root, root / "fixture.apk", root / "out", {"rejected_native_revisions": [old]})
                network.assert_not_called()

    def test_unfinished_fresh_import_cannot_produce_success_evidence(self):
        plan = {"checks": [{"id": "native", "jobs": ["Godot"], "fresh_steps": ["Import"]}]}
        job = {"name": "Godot", "status": "completed", "conclusion": "success", "started_at": "fixture",
               "completed_at": "fixture", "steps": [{"name": "Import", "status": "completed", "conclusion": "success"}]}
        self.assertEqual(collector.validate_jobs([job], plan)["native"], [job])
        job["steps"][0]["conclusion"] = "skipped"
        with self.assertRaisesRegex(gate.GateError, "Fresh native import"):
            collector.validate_jobs([job], plan)
        job["steps"][0]["conclusion"] = "success"
        with self.assertRaisesRegex(gate.GateError, "ambiguous"):
            collector.validate_jobs([job, job], plan)

    def test_uncommitted_publication_order_never_reaches_github(self):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work)
            (root / "config").mkdir()
            (root / "config/intelligence-2-0-apk-request.json").write_text('{"publish": false}')
            with mock.patch.object(completion.subprocess, "check_output") as external:
                with self.assertRaisesRegex(gate.GateError, "does not request publication"):
                    completion.publish_lumo(root, root / "fixture.apk", root / "record.json",
                                            {"repository": "Ullmann27/lumo-lernen"}, {}, root)
                external.assert_not_called()


if __name__ == "__main__":
    unittest.main(verbosity=2)
