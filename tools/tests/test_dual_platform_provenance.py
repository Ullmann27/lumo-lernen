"""Negative release-gate fixtures and real Git/source-byte checks."""

from __future__ import annotations

import copy
import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
import urllib.request
import zipfile


MODULE = Path(__file__).resolve().parents[1] / "verify_dual_platform_provenance.py"
SPEC = importlib.util.spec_from_file_location("dual_platform_provenance", MODULE)
assert SPEC and SPEC.loader
gate = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(gate)


class DualPlatformGateTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.policy = {
            "schema": gate.POLICY_SCHEMA, "repository": "owner/game",
            "primary_provider": "github", "independent_provider": "gitlab",
            "gitlab_projects": [{"id": 42, "path": "owner/game"}],
            "github_workflow_path": ".github/workflows/dual-platform-acceptance.yml",
            "engine": {"version": "4.6.3.stable.official.test", "binary_sha256": "a" * 64},
            "required_checks": [{"id": "full-native", "scope": "All native checks"},
                                {"id": "pck-export-boot", "scope": "Exported actual PCK boot"}],
            "required_artifact_kinds": ["pck"], "require_fresh_import": True,
            "resources_prefixes": ["assets/"], "dependency_globs": ["deps.lock"],
        }
        self.records = {}
        self.inventory = [
            {"path": "assets/car.glb", "mode": "100644", "git_blob": "a" * 40, "bytes": 4, "sha256": "a" * 64},
            {"path": "deps.lock", "mode": "100644", "git_blob": "b" * 40, "bytes": 5, "sha256": "b" * 64},
        ]
        source = {"repository": "owner/game", "commit": "1" * 40, "tree": "2" * 40,
                  "files_sha256": gate.object_sha256(self.inventory),
                  "resources_sha256": gate.object_sha256(self.inventory[:1]),
                  "dependencies_sha256": gate.object_sha256(self.inventory[1:])}
        for provider, run_id, hour in (("github", "11", 10), ("gitlab", "22", 12)):
            root = self.root / provider
            root.mkdir()
            (root / "source-files.json").write_text(json.dumps(self.inventory))
            (root / "full.log").write_text("Native fixture execution finished successfully.\n")
            (root / "pack.log").write_text("PCK fixture boot finished successfully.\n")
            (root / "game.pck").write_bytes(b"GDPC" + b"fixture" * 12)
            record = {
                "schema": gate.PROVENANCE_SCHEMA, "source": copy.deepcopy(source),
                "source_manifest": "source-files.json",
                "environment": {
                    "provider": provider, "run_id": run_id, "job_id": "job-1",
                    "project_id": 42, "fresh_checkout": True, "fresh_import": True,
                    "engine_version": self.policy["engine"]["version"],
                    "engine_binary_sha256": self.policy["engine"]["binary_sha256"],
                    "started_at": f"2026-11-30T{hour}:00:00+00:00",
                    "finished_at": f"2026-11-30T{hour + 1}:00:00+00:00",
                    "url": "https://github.com/owner/game/actions/runs/11" if provider == "github" else "https://gitlab.com/owner/game/-/pipelines/22",
                },
                "validation": {"status": "passed", "plan_sha256": gate.object_sha256(self.policy), "checks": [
                    {"id": "full-native", "status": "passed", "executed": True, "return_code": 0,
                     "evidence": "full.log", "evidence_sha256": gate.file_sha256(root / "full.log")},
                    {"id": "pck-export-boot", "status": "passed", "executed": True, "return_code": 0,
                     "evidence": "pack.log", "evidence_sha256": gate.file_sha256(root / "pack.log")},
                ]},
                "artifacts": [{"kind": "pck", "path": "game.pck", "bytes": (root / "game.pck").stat().st_size,
                               "sha256": gate.file_sha256(root / "game.pck"), "source_commit": source["commit"]}],
            }
            self.records[provider] = record

    def validate(self, provider: str = "github") -> dict:
        return gate.validate_record(self.records[provider], self.root / provider, self.policy, provider)

    def test_canonical_transport_binds_both_commits_and_first_run(self):
        self.policy["gitlab_source_transport"] = "fresh-canonical-checkout"
        for record in self.records.values():
            record["validation"]["plan_sha256"] = gate.object_sha256(self.policy)
        self.records["gitlab"]["environment"].update(source_transport="fresh-canonical-checkout", execution_commit="9" * 40, execution_tree="8" * 40, github_acceptance_run="11")
        self.validate("gitlab")
        gate.validate_pair(self.records["github"], self.records["gitlab"], self.policy)
        def fetch(url, provider):
            if url.endswith("/variables"):
                return [{"key": "LUMO_PRODUCT_COMMIT", "value": "1" * 40}, {"key": "LUMO_GITHUB_ACCEPTANCE_RUN", "value": "11"}]
            value = self.remote_fixture(url, provider)
            if provider == "gitlab" and "/jobs?" not in url:
                value["sha"] = "9" * 40
            return value
        gate.verify_remote_runs(self.records["github"], self.records["gitlab"], self.policy, fetch)
        for wrong in ("product", "execution", "first-run"):
            def bad_fetch(url, provider):
                value = fetch(url, provider)
                if url.endswith("/variables"):
                    value[0 if wrong == "product" else 1]["value"] = "7" * 40
                if wrong == "execution" and provider == "gitlab" and "/jobs?" not in url and not url.endswith("/variables"):
                    value["sha"] = "7" * 40
                return value
            with self.subTest(wrong=wrong), self.assertRaises(gate.GateError):
                gate.verify_remote_runs(self.records["github"], self.records["gitlab"], self.policy, bad_fetch)

    def test_installed_dependency_manifest_is_complete_and_equal(self):
        self.policy["require_build_dependency_manifest"] = True
        dependencies = {item["id"]: {"platform_packages": "fixture-package 1\n", "python_packages": "fixture==1\n"} for item in self.policy["required_checks"]}
        for provider, record in self.records.items():
            path = self.root / provider / "build-dependencies.json"
            path.write_text(json.dumps(dependencies))
            record["environment"].update(dependency_manifest=path.name, dependency_manifest_sha256=gate.file_sha256(path))
            record["validation"]["plan_sha256"] = gate.object_sha256(self.policy)
            self.validate(provider)
        gate.validate_pair(self.records["github"], self.records["gitlab"], self.policy)
        path = self.root / "gitlab/build-dependencies.json"
        path.write_text("{}")
        with self.assertRaises(gate.GateError): self.validate("gitlab")
        self.records["gitlab"]["environment"]["dependency_manifest_sha256"] = gate.file_sha256(path)
        with self.assertRaises(gate.GateError): self.validate("gitlab")
        with self.assertRaises(gate.GateError): gate.validate_pair(self.records["github"], self.records["gitlab"], self.policy)

    def test_complete_matching_evidence_and_real_bytes_pass(self) -> None:
        self.validate("github")
        self.validate("gitlab")
        result = gate.validate_pair(self.records["github"], self.records["gitlab"], self.policy)
        self.assertEqual(result["source"]["commit"], "1" * 40)
        self.assertNotIn("provider_status_verified", result)

    def test_empty_or_incomplete_mandatory_checks_never_pass(self) -> None:
        for checks in ([], self.records["github"]["validation"]["checks"][:1]):
            with self.subTest(checks=checks):
                self.records["github"]["validation"]["checks"] = checks
                with self.assertRaises(gate.GateError):
                    self.validate()

    def test_duplicate_check_does_not_fill_missing_check(self) -> None:
        first = self.records["github"]["validation"]["checks"][0]
        self.records["github"]["validation"]["checks"] = [first, first]
        with self.assertRaises(gate.GateError):
            self.validate()

    def test_billing_blocked_or_skipped_is_not_runtime_success(self) -> None:
        for status in ("blocked", "skipped", "failed", "pending"):
            with self.subTest(status=status):
                self.records["github"]["validation"]["status"] = status
                with self.assertRaises(gate.GateError):
                    self.validate()

    def test_check_must_have_executed_successfully(self) -> None:
        for key, value in (("executed", False), ("return_code", 124), ("status", "skipped")):
            with self.subTest(key=key):
                original = self.records["github"]["validation"]["checks"][0][key]
                self.records["github"]["validation"]["checks"][0][key] = value
                with self.assertRaises(gate.GateError):
                    self.validate()
                self.records["github"]["validation"]["checks"][0][key] = original

    def test_changed_artifact_and_changed_log_are_rejected(self) -> None:
        for name in ("game.pck", "full.log"):
            with self.subTest(name=name):
                path = self.root / "github" / name
                original = path.read_bytes()
                path.write_bytes(original + b"altered")
                with self.assertRaises(gate.GateError):
                    self.validate()
                path.write_bytes(original)

    def test_source_resource_dependency_or_commit_mismatch_blocks_pair(self) -> None:
        for key in ("commit", "tree", "files_sha256", "resources_sha256", "dependencies_sha256"):
            with self.subTest(key=key):
                altered = copy.deepcopy(self.records["gitlab"])
                altered["source"][key] = "f" * len(altered["source"][key])
                with self.assertRaises(gate.GateError):
                    gate.validate_pair(self.records["github"], altered, self.policy)

    def test_source_file_manifest_cannot_be_replaced(self) -> None:
        (self.root / "github/source-files.json").write_text("[]")
        with self.assertRaises(gate.GateError):
            self.validate()

    def test_cached_or_wrong_provider_evidence_is_rejected(self) -> None:
        for key, value in (("fresh_checkout", False), ("fresh_import", False), ("provider", "local"), ("project_id", 99)):
            with self.subTest(key=key):
                original = self.records["gitlab"]["environment"][key]
                self.records["gitlab"]["environment"][key] = value
                with self.assertRaises(gate.GateError):
                    self.validate("gitlab")
                self.records["gitlab"]["environment"][key] = original

    def test_wrong_source_pin_in_artifact_is_rejected(self) -> None:
        self.records["github"]["artifacts"][0]["source_commit"] = "9" * 40
        with self.assertRaises(gate.GateError):
            self.validate()

    def test_path_traversal_and_external_symlinks_are_rejected(self) -> None:
        (self.root / "outside.log").write_text("outside")
        (self.root / "github/escape.log").symlink_to(self.root / "outside.log")
        for path in ("../outside.log", str(self.root / "outside.log"), "escape.log"):
            with self.subTest(path=path), self.assertRaises(gate.GateError):
                gate.contained_file(self.root / "github", path)

    def test_parallel_or_reversed_runs_do_not_meet_required_order(self) -> None:
        self.records["gitlab"]["environment"]["started_at"] = "2026-11-30T10:30:00+00:00"
        with self.assertRaises(gate.GateError):
            gate.validate_pair(self.records["github"], self.records["gitlab"], self.policy)

    def remote_fixture(self, url: str, provider: str) -> dict | list:
        if provider == "github" and "/jobs?" in url:
            return {"jobs": [{"status": "completed", "conclusion": "success", "steps": [{"name": "Executed"}],
                              "completed_at": "2026-11-30T11:00:00Z"}]}
        if provider == "github":
            return {"head_sha": "1" * 40, "status": "completed", "conclusion": "success", "path": self.policy["github_workflow_path"]}
        if "/jobs?" in url:
            return [{"status": "success", "started_at": "2026-11-30T12:00:00Z", "finished_at": "2026-11-30T13:00:00Z", "allow_failure": False}]
        return {"sha": "1" * 40, "status": "success", "started_at": "2026-11-30T12:00:00Z"}

    def test_provider_apis_must_confirm_completed_matching_runs(self) -> None:
        gate.verify_remote_runs(self.records["github"], self.records["gitlab"], self.policy, self.remote_fixture)
        for mode in ("billing", "wrong-sha", "no-jobs", "wrong-workflow", "allowed-failure", "early-gitlab"):
            def altered(url: str, provider: str) -> dict | list:
                result = self.remote_fixture(url, provider)
                if provider == "github" and "/jobs?" not in url:
                    if mode == "billing": result["conclusion"] = "failure"
                    if mode == "wrong-sha": result["head_sha"] = "3" * 40
                    if mode == "wrong-workflow": result["path"] = ".github/workflows/docs.yml"
                if provider == "github" and "/jobs?" in url and mode == "no-jobs": result["jobs"] = []
                if provider == "gitlab" and "/jobs?" in url and mode == "allowed-failure": result[0]["allow_failure"] = True
                if provider == "gitlab" and "/jobs?" not in url and mode == "early-gitlab": result["started_at"] = "2026-11-30T10:00:00Z"
                return result
            with self.subTest(mode=mode), self.assertRaises(gate.GateError):
                gate.verify_remote_runs(self.records["github"], self.records["gitlab"], self.policy, altered)

    def test_apk_requires_actual_signature_verification(self) -> None:
        self.policy["required_artifact_kinds"] = ["apk"]
        self.policy["expected_signing_certificate_sha256"] = "c" * 64
        record = self.records["github"]
        record["validation"]["plan_sha256"] = gate.object_sha256(self.policy)
        artifact = record["artifacts"][0]
        artifact.update(kind="apk", signing_certificate_sha256="c" * 64)
        calls = []
        def verified(path: Path, expected: str) -> str:
            calls.append(path)
            return expected
        gate.validate_record(record, self.root / "github", self.policy, "github", verified)
        self.assertEqual(calls, [self.root / "github/game.pck"])
        with self.assertRaises(gate.GateError):
            gate.validate_record(record, self.root / "github", self.policy, "github", lambda path, expected: "d" * 64)

    def source_repo(self) -> Path:
        root = self.root / "source"
        root.mkdir()
        (root / "assets").mkdir()
        (root / "assets/car.glb").write_bytes(b"real bytes")
        (root / "deps.lock").write_text("pinned dependency")
        subprocess.run(["git", "init", "-q", str(root)], check=True)
        subprocess.run(["git", "-C", str(root), "add", "."], check=True)
        subprocess.run(["git", "-C", str(root), "-c", "user.name=Fixture", "-c", "user.email=fixture@example.test",
                        "commit", "-qm", "Source fixture"], check=True)
        return root

    def test_real_git_source_inventory_detects_mutation_and_untracked_input(self) -> None:
        root = self.source_repo()
        source, entries = gate.collect_source(root, self.policy)
        self.assertEqual(len(entries), 2)
        self.assertEqual(source["files_sha256"], gate.object_sha256(entries))
        (root / "assets/car.glb").write_bytes(b"changed source")
        with self.assertRaises(gate.GateError):
            gate.collect_source(root, self.policy)
        subprocess.run(["git", "-C", str(root), "restore", "assets/car.glb"], check=True)
        (root / "assets/untracked.glb").write_bytes(b"hidden input")
        with self.assertRaises(gate.GateError):
            gate.collect_source(root, self.policy)

    def test_unmaterialized_lfs_resource_is_not_a_complete_checkout(self) -> None:
        root = self.source_repo()
        (root / "assets/car.glb").write_text("version https://git-lfs.github.com/spec/v1\noid sha256:" + "1" * 64 + "\nsize 100\n")
        subprocess.run(["git", "-C", str(root), "add", "."], check=True)
        subprocess.run(["git", "-C", str(root), "-c", "user.name=Fixture", "-c", "user.email=fixture@example.test",
                        "commit", "-qm", "Pointer only"], check=True)
        with self.assertRaises(gate.GateError):
            gate.collect_source(root, self.policy)

    def test_snapshot_rejects_existing_import_cache_even_if_gitignored(self) -> None:
        root = self.source_repo()
        (root / ".git/info/exclude").write_text(".godot/\n")
        (root / ".godot").mkdir()
        (root / ".godot/imported.ctex").write_bytes(b"reused import")
        with self.assertRaises(gate.GateError):
            gate.collect_source(root, self.policy)

    def test_failed_repeat_cannot_leave_old_green_acceptance(self) -> None:
        output = self.root / "old-acceptance.json"
        output.write_text('{"status":"passed"}')
        result = gate.main(["verify", "--policy", str(self.root / "missing-policy.json"),
                            "--github", str(self.root / "missing-github.json"),
                            "--gitlab", str(self.root / "missing-gitlab.json"), "--output", str(output)])
        self.assertEqual(result, 1)
        self.assertEqual(json.loads(output.read_text())["status"], "blocked")

    def original_archive(self, provider: str, prefix: str = "") -> tuple[Path, Path]:
        root = self.root / provider
        record_path = root / "provenance.json"
        record_path.write_text(json.dumps(self.records[provider], indent=2))
        archive = self.root / (provider + "-original.zip")
        with zipfile.ZipFile(archive, "w") as output:
            for path in sorted(root.iterdir()):
                if path.is_file():
                    output.write(path, prefix + path.name)
        return archive, record_path

    def test_original_provider_zip_binds_record_logs_and_payload(self) -> None:
        archive, record_path = self.original_archive("github")
        gate.verify_archive_binding(archive, record_path, self.records["github"], "provenance.json")
        for filename in ("provenance.json", "source-files.json", "full.log", "game.pck"):
            path = record_path.parent / filename
            original = path.read_bytes()
            path.write_bytes(original.replace(original[:1], b"x", 1))
            with self.subTest(filename=filename), self.assertRaises(gate.GateError):
                gate.verify_archive_binding(archive, record_path, self.records["github"], "provenance.json")
            path.write_bytes(original)

    def test_live_artifact_metadata_must_match_run_and_digest(self) -> None:
        gh_zip, gh_record = self.original_archive("github")
        gl_zip, gl_record = self.original_archive("gitlab", "dual-proof/")
        self.records["gitlab"]["environment"]["job_id"] = "333"
        gl_zip, gl_record = self.original_archive("gitlab", "dual-proof/")
        receipts = {"gitlab_jobs": [{"id": 333, "name": "native:acceptance-proof", "pipeline": {"id": 22}, "commit": {"id": "1" * 40}}]}
        metadata = {"artifacts": [{"id": 444, "name": "dual-platform-proof", "expired": False,
                                   "workflow_run": {"id": 11, "head_sha": "1" * 40},
                                   "digest": "sha256:" + gate.file_sha256(gh_zip)}]}
        def fetch(url: str, provider: str) -> dict:
            return copy.deepcopy(metadata)
        def download(url: str, provider: str, target: Path) -> None:
            target.write_bytes((gh_zip if provider == "github" else gl_zip).read_bytes())
        gate.verify_provider_artifacts(self.records["github"], self.records["gitlab"], self.policy, gh_record, gl_record, receipts, fetch, download)
        metadata["artifacts"][0]["workflow_run"]["id"] = 99
        with self.assertRaises(gate.GateError):
            gate.verify_provider_artifacts(self.records["github"], self.records["gitlab"], self.policy, gh_record, gl_record, receipts, fetch, download)
        metadata["artifacts"][0]["workflow_run"]["id"] = 11
        metadata["artifacts"][0]["digest"] = "sha256:" + "0" * 64
        with self.assertRaises(gate.GateError):
            gate.verify_provider_artifacts(self.records["github"], self.records["gitlab"], self.policy, gh_record, gl_record, receipts, fetch, download)

    def test_reported_inventory_must_match_canonical_remote_git_tree(self) -> None:
        def fetch(url: str, provider: str) -> dict:
            if "/commits/" in url:
                return {"sha": "1" * 40, "tree": {"sha": "2" * 40}}
            return {"sha": "2" * 40, "truncated": False, "tree": [{"path": entry["path"], "mode": entry["mode"], "sha": entry["git_blob"], "type": "blob"} for entry in self.inventory]}
        gate.verify_source_tree(self.records["github"], self.root / "github", self.policy, fetch)
        self.inventory[0]["git_blob"] = "f" * 40
        with self.assertRaises(gate.GateError):
            gate.verify_source_tree(self.records["github"], self.root / "github", self.policy, fetch)

    def test_artifact_redirect_drops_cross_host_tokens(self) -> None:
        request = urllib.request.Request("https://api.github.com/start", headers={"Authorization": "fixture", "Private-token": "fixture", "Job-token": "fixture"})
        redirect = gate.SafeRedirect().redirect_request(request, None, 302, "Moved", {}, "https://example.test/proof.zip")
        self.assertIsNotNone(redirect)
        self.assertFalse(any(name.lower() in {"authorization", "private-token", "job-token"} for name in redirect.headers))
        with self.assertRaises(gate.GateError):
            gate.SafeRedirect().redirect_request(request, None, 302, "Moved", {}, "http://example.test/proof.zip")

    def test_final_signing_keeps_owner_key_on_one_provider(self) -> None:
        self.policy["required_artifact_kinds"] = ["apk-unsigned"]
        self.policy["expected_signing_certificate_sha256"] = "c" * 64
        self.policy["final_signed_apk_required"] = True
        unsigned = self.root / "github/game-unsigned.apk"
        signed = self.root / "final.apk"
        with zipfile.ZipFile(unsigned, "w") as output:
            output.writestr("AndroidManifest.xml", b"manifest fixture")
            output.writestr("classes.dex", b"actual application fixture")
        with zipfile.ZipFile(signed, "w") as output:
            output.writestr("AndroidManifest.xml", b"manifest fixture")
            output.writestr("classes.dex", b"actual application fixture")
            output.writestr("META-INF/CERT.RSA", b"signature fixture")
        self.records["github"]["artifacts"] = [{"kind": "apk-unsigned", "path": unsigned.name, "bytes": unsigned.stat().st_size,
                                                "sha256": gate.file_sha256(unsigned), "source_commit": "1" * 40}]
        roots = {"github": self.root / "github", "gitlab": self.root / "gitlab"}
        result = gate.verify_final_apk(signed, self.records, roots, self.policy, lambda path, expected: expected)
        self.assertEqual(result["signing_certificate_sha256"], "c" * 64)
        with self.assertRaises(gate.GateError):
            gate.verify_final_apk(None, self.records, roots, self.policy)
        with zipfile.ZipFile(signed, "a") as output:
            output.writestr("assets/injected", b"unexpected")
        with self.assertRaises(gate.GateError):
            gate.verify_final_apk(signed, self.records, roots, self.policy, lambda path, expected: expected)


if __name__ == "__main__":
    unittest.main()
