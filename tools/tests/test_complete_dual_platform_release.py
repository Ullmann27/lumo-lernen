"""Synthetic release-orchestration regressions; no service or publication call."""
from __future__ import annotations

import copy
import hashlib
import importlib.util
import io
import json
import os
from pathlib import Path
import stat
import subprocess
import sys
import tempfile
import textwrap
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

    def fetch(self, url, provider):
        if url.endswith("/actions/runs/1"):
            return self.gh_run
        if url.endswith("/pipelines/3"):
            return self.gl_run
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

    def test_metadata_preflight_does_not_download_or_accept_payloads(self):
        result = completion.inspect_inputs(self.policy, self.commit, "1", "2", "3", self.fetch)
        self.assertEqual(result["gitlab_job"]["id"], 4)
        self.assertEqual(self.downloads, [])
        self.assertFalse((self.root / "new-proof").exists())

    def test_missing_complete_producers_are_named_before_download(self):
        self.job["name"] = "publish"
        with self.assertRaisesRegex(gate.GateError, "complete GitLab producer job: native:acceptance-proof"):
            self.prepare()
        self.job["name"] = "native:acceptance-proof"
        self.artifact["expired"] = True
        with self.assertRaisesRegex(gate.GateError, "complete GitHub producer artifact: dual-platform-proof"):
            self.prepare()
        self.assertEqual(self.downloads, [])

    def test_own_completion_run_is_rejected_even_with_successful_fixture_metadata(self):
        with mock.patch.dict(os.environ, {"GITHUB_RUN_ID": "1"}):
            with self.assertRaisesRegex(gate.GateError, "own still-running"):
                self.prepare()
        self.assertEqual(self.downloads, [])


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
                "repository": "Ullmann27/lumo-godot", "engine": {"version": "4.6.3"},
            }))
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
            def verify(command, **kwargs):
                Path(command[command.index("--output") + 1]).write_text(json.dumps(accepted))
                return completion.subprocess.CompletedProcess(command, 0)
            with mock.patch.object(completion, "prepare_inputs", side_effect=prepare), \
                    mock.patch.object(completion.subprocess, "run", side_effect=verify):
                result = completion.verify_native_handoff(root, apk, root / "out", {})
                self.assertEqual(result["pck_sha256"], digest)
                accepted["github_artifacts"][0]["sha256"] = "e" * 64
                (root / "second").mkdir()
                with self.assertRaisesRegex(gate.GateError, "not accepted"):
                    completion.verify_native_handoff(root, apk, root / "second", {})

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


class CollectorRegressionTest(unittest.TestCase):
    def setUp(self):
        self.work = tempfile.TemporaryDirectory()
        self.addCleanup(self.work.cleanup)
        self.root = Path(self.work.name)

    def test_exact_full_engine_and_base_version_keep_the_binary_hash_gate(self):
        engine = self.root / "godot-fixture"
        version = "4.6.3.stable.official.7d41c59c4"
        engine.write_text("#!/bin/sh\nprintf '%s\\n' '" + version + "'\n")
        engine.chmod(0o755)
        digest = gate.file_sha256(engine)
        for expected in (version, "4.6.3"):
            self.assertEqual(collector.verify_engine(engine, {"version": expected, "binary_sha256": digest}), (version, digest))
        for expected, sha in (("4.6.30", digest), (version, "0" * 64), (version + ".extra", digest)):
            with self.subTest(expected=expected), self.assertRaises(gate.GateError):
                collector.verify_engine(engine, {"version": expected, "binary_sha256": sha})

    def test_missing_mandatory_check_producers_are_exhaustively_named(self):
        policy = {"required_checks": [{"id": name} for name in ("apk", "android-update-backup", "post-integration-three-sweeps")]}
        plan = {"schema": "game.github-proof-plan/v1", "checks": [{"id": "apk", "jobs": ["APK"], "artifacts": ["APK-{run_id}"]}]}
        with self.assertRaises(gate.GateError) as caught:
            collector.validate_plan(policy, plan)
        self.assertIn("android-update-backup", str(caught.exception))
        self.assertIn("post-integration-three-sweeps", str(caught.exception))
        self.assertIn("No executed check", str(caught.exception))

    def test_matching_plan_does_not_allow_duplicate_producers(self):
        row = {"id": "apk", "jobs": ["APK"], "artifacts": ["APK-{run_id}"]}
        policy = {"required_checks": [{"id": "apk"}]}
        collector.validate_plan(policy, {"schema": "game.github-proof-plan/v1", "checks": [row]})
        with self.assertRaisesRegex(gate.GateError, "Duplicate"):
            collector.validate_plan(policy, {"schema": "game.github-proof-plan/v1", "checks": [row, row]})

    def packaged_fixture(self, payload=b"GDPC synthetic actual-pack-byte fixture", extra_library=False):
        (self.root / "config").mkdir(exist_ok=True)
        native = {"repository": "https://github.com/Ullmann27/lumo-godot.git", "revision": "d" * 40, "engine": "4.6.3"}
        (self.root / "config/godot-source.json").write_text(json.dumps(native))
        packaged = {**native, "pck_sha256": hashlib.sha256(payload).hexdigest(), "bytes": len(payload)}
        files = {"assets/lumo_game.pck": payload, "assets/lumo_game_source.json": json.dumps(packaged)}
        files.update({"lib/arm64-v8a/" + name: b"synthetic library fixture" for name in ("libflutter.so", "libapp.so", "libgodot_android.so")})
        if extra_library:
            files["lib/x86_64/libapp.so"] = b"wrong-ABI fixture"
        apk = self.root / "input.apk"
        apk.write_bytes(zipped(files))
        provenance = {"flutter_source_commit": "a" * 40, "sha256": gate.file_sha256(apk), "bytes": apk.stat().st_size,
                      "abis": ["arm64-v8a"], "godot": packaged}
        return apk, provenance, payload

    def test_pck_is_extracted_from_actual_apk_with_distinct_host_and_native_sources(self):
        apk, provenance, payload = self.packaged_fixture()
        target = self.root / "proof/lumo_game.pck"
        binding = collector.extract_packaged_pck(self.root, apk, provenance, "a" * 40, target)
        self.assertEqual(target.read_bytes(), payload)
        self.assertEqual(binding["sha256"], hashlib.sha256(payload).hexdigest())
        self.assertEqual(binding["source_commit"], "a" * 40)
        self.assertEqual(binding["native_source_commit"], "d" * 40)
        self.assertEqual(binding["embedded_in_apk_sha256"], gate.file_sha256(apk))

    def test_pck_rejects_changed_apk_old_native_source_or_wrong_abi(self):
        apk, provenance, _ = self.packaged_fixture()
        target = self.root / "proof/lumo_game.pck"
        for changed in ({**provenance, "sha256": "0" * 64}, {**provenance, "flutter_source_commit": "b" * 40}):
            with self.assertRaises(gate.GateError):
                collector.extract_packaged_pck(self.root, apk, changed, "a" * 40, target)
        pin = self.root / "config/godot-source.json"
        native = json.loads(pin.read_text())
        native["revision"] = "e" * 40
        pin.write_text(json.dumps(native))
        with self.assertRaisesRegex(gate.GateError, "source pin"):
            collector.extract_packaged_pck(self.root, apk, provenance, "a" * 40, target)
        apk, provenance, _ = self.packaged_fixture(extra_library=True)
        with self.assertRaisesRegex(gate.GateError, "actual PCK input APK"):
            collector.extract_packaged_pck(self.root, apk, provenance, "a" * 40, target)
        self.assertFalse(target.exists())

    def test_invalid_pck_header_does_not_leave_a_deliverable(self):
        apk, provenance, _ = self.packaged_fixture(payload=b"BAD! synthetic invalid pack")
        target = self.root / "proof/lumo_game.pck"
        with self.assertRaisesRegex(gate.GateError, "not a Godot PCK"):
            collector.extract_packaged_pck(self.root, apk, provenance, "a" * 40, target)
        self.assertFalse(target.exists())

    def test_existing_pck_is_never_replaced(self):
        apk, provenance, _ = self.packaged_fixture()
        target = self.root / "existing.pck"
        target.write_bytes(b"existing work")
        with self.assertRaisesRegex(gate.GateError, "existing extracted PCK"):
            collector.extract_packaged_pck(self.root, apk, provenance, "a" * 40, target)
        self.assertEqual(target.read_bytes(), b"existing work")

    def test_proof_logs_keep_exact_members_and_metadata_without_duplicate_apk_or_pck(self):
        original = self.root / "original.zip"
        original.write_bytes(zipped({"release/candidate.apk": b"apk payload fixture",
                                     "release/pack.pck": b"GDPC pack payload fixture",
                                     "build-proof/race.log": b"exact fixture report\n",
                                     "release/BUILD-PROVENANCE.json": b'{"synthetic":true}'}))
        metadata = {"id": 5, "digest": "sha256:" + gate.file_sha256(original)}
        target = self.root / "proof.zip"
        with zipfile.ZipFile(target, "w") as bundle:
            collector.add_original_evidence(bundle, original, metadata)
        with zipfile.ZipFile(target) as bundle:
            names = bundle.namelist()
            self.assertFalse(any(name.endswith((".apk", ".pck")) for name in names))
            self.assertEqual(bundle.read("original-artifacts/5/members/build-proof/race.log"), b"exact fixture report\n")
            self.assertEqual(json.loads(bundle.read("original-artifacts/5/provider-metadata.json")), metadata)
            inventory = json.loads(bundle.read("original-artifacts/5/member-inventory.json"))
            self.assertEqual(len(inventory), 4)
            self.assertEqual(sum(row["storage"] == "exact-original-member" for row in inventory), 2)

    def test_preflight_names_missing_native_handoff_before_provider_calls(self):
        (self.root / "ci").mkdir()
        policy = {"repository": "Ullmann27/lumo-lernen", "gitlab_projects": [{"id": 88341389, "path": "continuum-devicce-ai-group1/lumo-lernen"}],
                  "required_checks": [{"id": "apk"}]}
        (self.root / "ci/github-proof-plan.json").write_text(json.dumps({"schema": "game.github-proof-plan/v1", "checks": [
            {"id": "apk", "jobs": ["APK"], "artifacts": ["APK-{run_id}"]}]}))
        with mock.patch.object(gate, "api_get") as network:
            with self.assertRaises(gate.GateError) as caught:
                completion.preflight_requirements(self.root, policy)
            self.assertIn("config/godot-acceptance.json", str(caught.exception))
            self.assertIn("ci/native-dual-platform-policy.json", str(caught.exception))
            network.assert_not_called()

    def test_complete_collector_uses_real_git_and_one_copy_of_each_deliverable(self):
        source = self.root / "source"
        for directory in ("ci", "config", "assets"):
            (source / directory).mkdir(parents=True)
        native = {"repository": "https://github.com/Ullmann27/lumo-godot.git", "revision": "d" * 40, "engine": "4.6.3"}
        (source / "config/godot-source.json").write_text(json.dumps(native))
        (source / "config/intelligence-2-0-apk-request.json").write_text(json.dumps({"version": "1.0.0+2108", "publish": False}))
        (source / "assets/fixture.txt").write_text("Synthetic source resource\n")
        (source / "pubspec.lock").write_text("Synthetic dependency lock\n")
        engine = self.root / "godot-collector-fixture"
        version = "4.6.3.stable.official.7d41c59c4"
        engine.write_text("#!/bin/sh\nprintf '%s\\n' '" + version + "'\n")
        engine.chmod(0o755)
        policy = {"schema": gate.POLICY_SCHEMA, "repository": "Ullmann27/lumo-lernen", "primary_provider": "github",
                  "independent_provider": "gitlab", "gitlab_projects": [{"id": 88341389, "path": "continuum-devicce-ai-group1/lumo-lernen"}],
                  "github_workflow_path": ".github/workflows/lumo-intelligence-2-0.yml", "engine": {"version": version, "binary_sha256": gate.file_sha256(engine)},
                  "required_checks": [{"id": name, "scope": "Synthetic orchestration fixture"} for name in ("apk", "apk-pck")],
                  "required_artifact_kinds": ["apk", "pck"], "expected_signing_certificate_sha256": "c" * 64,
                  "resources_prefixes": ["assets/"], "dependency_globs": ["pubspec.lock"], "require_fresh_import": True}
        plan = {"schema": "game.github-proof-plan/v1", "collector_job": "Collector", "engine_executable": str(engine),
                "apk_artifact": "APK-{run_id}", "host_provenance_path": "release/BUILD-PROVENANCE.json",
                "checks": [{"id": name, "jobs": ["APK"], "artifacts": ["APK-{run_id}"]} for name in ("apk", "apk-pck")]}
        (source / "ci/dual-platform-policy.json").write_text(json.dumps(policy))
        (source / "ci/github-proof-plan.json").write_text(json.dumps(plan))
        subprocess.run(["git", "init", "-q", str(source)], check=True)
        subprocess.run(["git", "-C", str(source), "add", "."], check=True)
        subprocess.run(["git", "-C", str(source), "-c", "user.name=Fixture", "-c", "user.email=fixture@example.test",
                        "commit", "-qm", "Synthetic immutable source"], check=True)
        commit = subprocess.check_output(["git", "-C", str(source), "rev-parse", "HEAD"], text=True).strip()
        payload = b"GDPC synthetic collector pack fixture"
        packaged = {**native, "pck_sha256": hashlib.sha256(payload).hexdigest(), "bytes": len(payload)}
        members = {"assets/lumo_game.pck": payload, "assets/lumo_game_source.json": json.dumps(packaged)}
        members.update({"lib/arm64-v8a/" + name: b"synthetic library fixture" for name in ("libapp.so", "libflutter.so", "libgodot_android.so")})
        apk = zipped(members)
        provenance = {"flutter_source_commit": commit, "sha256": hashlib.sha256(apk).hexdigest(), "bytes": len(apk),
                      "abis": ["arm64-v8a"], "godot": packaged}
        original = zipped({"release/Lumo-Lernen-Test-1.0.0-2108.apk": apk,
                           "release/BUILD-PROVENANCE.json": json.dumps(provenance), "build-proof/pck.log": "Synthetic executed PCK report\n"})
        metadata = {"id": 5, "name": "APK-1", "expired": False, "workflow_run": {"id": 1, "head_sha": commit},
                    "digest": "sha256:" + hashlib.sha256(original).hexdigest()}
        jobs = [{"name": "APK", "id": 8, "status": "completed", "conclusion": "success",
                 "started_at": "2000-01-01T10:00:00Z", "completed_at": "2000-01-01T11:00:00Z", "steps": [{"name": "Synthetic execution"}]},
                {"name": "Collector", "id": 9}]
        downloads = []
        def fetch(url, provider):
            if url.endswith("/actions/runs/1"):
                return {"head_sha": commit, "path": policy["github_workflow_path"], "run_attempt": 1}
            if "/attempts/1/jobs?" in url:
                return {"jobs": jobs}
            if "/artifacts?" in url:
                return {"artifacts": [metadata]}
            self.fail("Unexpected fixture API endpoint: " + url)
        def download(url, provider, target):
            downloads.append(url)
            target.write_bytes(original)
        validate = gate.validate_record
        with mock.patch.dict(os.environ, {"GITHUB_RUN_ID": "1", "GITHUB_REPOSITORY": policy["repository"], "GITHUB_SHA": commit}), \
                mock.patch.object(gate, "api_get", side_effect=fetch), \
                mock.patch.object(collector, "pages", side_effect=lambda url, provider, key: completion.pages(url, provider, key, fetch)), \
                mock.patch.object(collector, "github_artifact", side_effect=lambda p, run, sha, name: completion.github_artifact(p, run, sha, name, fetch)), \
                mock.patch.object(collector, "download_github_artifact", side_effect=lambda p, m, target: completion.download_github_artifact(p, m, target, download)), \
                mock.patch.object(gate, "validate_record", side_effect=lambda r, p, policy, provider: validate(r, p, policy, provider, lambda path, expected: expected)):
            record = collector.collect(source, self.root / "proof")
        self.assertEqual(len(downloads), 1)
        self.assertEqual({row["kind"] for row in record["artifacts"]}, {"apk", "pck"})
        self.assertEqual((self.root / "proof/artifacts/lumo_game.pck").read_bytes(), payload)
        self.assertEqual(len({row["evidence"] for row in record["validation"]["checks"]}), 1)
        self.assertFalse(record["proof_storage"]["source_artifact_zips_duplicated"])
        self.assertEqual(record["source"]["commit"], commit)
        self.assertEqual(len(list((self.root / "proof").rglob("*.apk"))), 1)
        with zipfile.ZipFile(self.root / "proof/evidence/complete-qa.zip") as proof:
            self.assertEqual(proof.read("original-artifacts/5/members/build-proof/pck.log"), b"Synthetic executed PCK report\n")
            self.assertFalse(any(name.endswith(".apk") for name in proof.namelist()))


class VerifyOnlyIdentityTest(unittest.TestCase):
    def setUp(self):
        self.work = tempfile.TemporaryDirectory()
        self.addCleanup(self.work.cleanup)
        self.root = Path(self.work.name)
        (self.root / "config").mkdir()
        (self.root / "ci").mkdir()
        self.policy = {"repository": "Ullmann27/lumo-lernen", "expected_signing_certificate_sha256": "c" * 64}
        (self.root / "ci/dual-platform-policy.json").write_text(json.dumps(self.policy))
        (self.root / "config/intelligence-2-0-apk-request.json").write_text(json.dumps({"publish": False, "version": "1.0.0+2108"}))
        (self.root / "config/godot-source.json").write_text(json.dumps({"revision": "d" * 40}))
        self.apk = self.root / "fixture.apk"
        self.apk.write_bytes(b"synthetic APK bytes; not an Android execution")
        provenance = {"sha256": gate.file_sha256(self.apk), "bytes": self.apk.stat().st_size, "flutter_source_commit": "a" * 40,
                      "godot": {"revision": "d" * 40}, "package": "dev.ullmann.lumo.lumo_lernen.coachpreview", "abis": ["arm64-v8a"],
                      "signingCertificateSha256": "c" * 64, "versionName": "1.0.0", "versionCode": 2108}
        (self.root / "host.json").write_text(json.dumps(provenance))
        self.record = self.root / "provenance.json"
        self.record.write_text(json.dumps({"source": {"commit": "a" * 40}, "host_binding": {"path": "host.json", "sha256": gate.file_sha256(self.root / "host.json")}}))
        self.badging = "package: name='dev.ullmann.lumo.lumo_lernen.coachpreview' versionCode='2108' versionName='1.0.0'\nnative-code: 'arm64-v8a'\n"

    def test_verify_only_checks_package_version_and_abi_without_authorizing_publish(self):
        with mock.patch.dict(os.environ, {"AAPT2": "/synthetic/fixture-aapt2"}), \
                mock.patch.object(completion.subprocess, "check_output", return_value=self.badging) as aapt:
            result = completion.lumo_release_identity(self.root, self.apk, self.record, self.policy, require_publication=False)
            self.assertEqual(result, ("1.0.0+2108", "Lumo-Lernen-Test-1.0.0-2108.apk"))
            aapt.assert_called_once()
        with self.assertRaisesRegex(gate.GateError, "does not request publication"):
            completion.lumo_release_identity(self.root, self.apk, self.record, self.policy)

    def test_verify_only_rejects_wrong_actual_version_and_abi(self):
        for badging in (self.badging.replace("2108", "2107"), self.badging.replace("arm64-v8a", "x86_64")):
            with mock.patch.dict(os.environ, {"AAPT2": "/synthetic/fixture-aapt2"}), \
                    mock.patch.object(completion.subprocess, "check_output", return_value=badging), \
                    self.assertRaisesRegex(gate.GateError, "Actual APK package/version/ABI differs"):
                completion.lumo_release_identity(self.root, self.apk, self.record, self.policy, require_publication=False)

    def test_completion_without_publish_never_writes_acceptance_for_wrong_actual_apk(self):
        output = self.root / "out"
        output.mkdir()
        with mock.patch.object(completion, "__file__", str(self.root / "tools/complete_dual_platform_release.py")), \
                mock.patch.object(completion, "current_source", return_value=("a" * 40, "b" * 40)), \
                mock.patch.object(completion, "preflight_requirements"), \
                mock.patch.object(completion, "prepare_inputs", return_value={"github": self.record, "gitlab": self.record}), \
                mock.patch.object(completion, "release_apk", return_value=self.apk), \
                mock.patch.object(completion, "require_release", return_value={}), \
                mock.patch.object(completion, "verify_native_handoff") as native, \
                mock.patch.object(completion, "publish_lumo") as publish, \
                mock.patch.dict(os.environ, {"AAPT2": "/synthetic/fixture-aapt2"}), \
                mock.patch.object(completion.subprocess, "check_output", return_value=self.badging.replace("2108", "2107")):
            result = completion.main(["--source-commit", "a" * 40, "--github-run-id", "1", "--gitlab-project-id", "88341389",
                                      "--gitlab-pipeline-id", "3", "--output-directory", str(output)])
            self.assertEqual(result, 1)
            self.assertFalse((output / "acceptance.json").exists())
            native.assert_not_called()
            publish.assert_not_called()


class WorkflowScopeTest(unittest.TestCase):
    def test_real_first_step_rejects_wrong_scope_before_checkout(self):
        workflow = Path(__file__).resolve().parents[2] / ".github/workflows/dual-platform-complete-release.yml"
        text = workflow.read_text()
        step = text.split("      - name: Validate fixed scope before checkout or secret use\n", 1)[1].split("      - uses:", 1)[0]
        command = textwrap.dedent(step.split("        run: |\n", 1)[1])
        environment = dict(os.environ, GITHUB_REPOSITORY="Ullmann27/lumo-lernen", GITLAB_QA_PROJECT="88341389",
                           SOURCE_COMMIT="a" * 40, REVIEWED_WORKFLOW_SHA="a" * 40, GITHUB_QA_RUN="1",
                           GITLAB_QA_PIPELINE="3", GITHUB_RUN_ID="9")
        accepted = subprocess.run(["bash", "-c", command], env=environment, capture_output=True, text=True)
        self.assertEqual(accepted.returncode, 0, accepted.stderr)
        for key, value in (("GITHUB_REPOSITORY", "elsewhere/game"), ("GITLAB_QA_PROJECT", "1"),
                           ("SOURCE_COMMIT", "main"), ("REVIEWED_WORKFLOW_SHA", "b" * 40),
                           ("GITHUB_QA_RUN", "9"), ("GITLAB_QA_PIPELINE", "3;echo rejected")):
            with self.subTest(key=key):
                rejected = subprocess.run(["bash", "-c", command], env={**environment, key: value}, capture_output=True, text=True)
                self.assertNotEqual(rejected.returncode, 0)
                self.assertIn("RELEASE SCOPE BLOCKED", rejected.stderr)
        verify, publish = text.split("  verify:\n", 1)[1].split("  publish:\n", 1)
        self.assertNotIn("contents: write", verify)
        self.assertIn("needs: verify", publish)
        self.assertIn("needs.verify.result == 'success'", publish)
        self.assertIn("contents: write", publish)
        self.assertNotIn("secrets.GITLAB_TOKEN", text)
        self.assertNotIn("ref: ${{ inputs.source_commit }}", text)


if __name__ == "__main__":
    unittest.main(verbosity=2)

