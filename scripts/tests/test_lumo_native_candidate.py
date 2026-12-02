"""Synthetic boundary tests; these do not establish game or Android acceptance."""
from __future__ import annotations
import hashlib
import importlib.util
import json
from pathlib import Path
import re
import struct
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

SCRIPTS = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(SCRIPTS))
import lumo_native_candidate as candidate


def write_json(path: Path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, indent=2) + "\n")


def commit(root: Path):
    subprocess.run(["git", "-C", str(root), "add", "."], check=True, capture_output=True)
    subprocess.run(["git", "-C", str(root), "-c", "user.name=Synthetic Fixture",
                    "-c", "user.email=fixture@example.invalid", "commit", "-qm", "Synthetic boundary fixture"],
                   check=True, capture_output=True)


def initialize(root: Path):
    root.mkdir()
    subprocess.run(["git", "init", "-q", str(root)], check=True, capture_output=True)


class NativeCandidateBoundaryTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.native, self.host, self.output = (self.root / name for name in ("native", "host", "candidate"))
        initialize(self.native)
        initialize(self.host)
        self.output.mkdir()
        self.policy = {
            "schema": "game.dual-ci-policy/v1", "repository": candidate.NATIVE_REPOSITORY,
            "primary_provider": "github", "independent_provider": "gitlab",
            "gitlab_projects": [{"id": 1, "path": "synthetic/native"}],
            "github_workflow_path": ".github/workflows/synthetic.yml",
            "engine": {"version": "4.6.3.stable.synthetic", "binary_sha256": "a" * 64},
            "required_checks": [{"id": "synthetic", "scope": "Boundary fixture, no game acceptance"},
                                {"id": "synthetic-second", "scope": "Roster completeness fixture"}],
            "required_artifact_kinds": ["pck"], "require_fresh_import": True,
            "resources_prefixes": ["assets/"], "dependency_globs": ["project.godot"],
        }
        write_json(self.native / "ci/dual-platform-policy.json", self.policy)
        (self.native / "assets").mkdir()
        (self.native / "assets/resource.txt").write_text("Synthetic original resource\n")
        (self.native / "project.godot").write_text("Synthetic dependency fixture\n")
        probe = self.native / "tools/ci/native_pck_boot_probe.gd"
        probe.parent.mkdir(parents=True)
        probe.write_text("# Synthetic probe bytes, never executed as Godot\n")
        validator = self.native / "ci/dual_native/aggregate.py"
        validator.parent.mkdir()
        validator.write_text(
            "import re\nERROR_PATTERN=re.compile(r'SCRIPT ERROR|fatal')\n"
            "def validate_boot_log(value):\n"
            "    if '[NativePckBoot] PASS' not in value: raise ValueError('missing original marker')\n"
            "def validate_boot_report(value):\n"
            "    if value != {'fixture':True,'all_passed':True}: raise ValueError('original report rejected')\n"
        )
        commit(self.native)
        self.gate = candidate.provenance_module()
        self.source, self.inventory = self.gate.collect_source(self.native, self.policy)
        write_json(self.host / "config/godot-source.json",
                   {"repository": candidate.NATIVE_URL, "revision": self.source["commit"], "engine": "4.6.3"})
        commit(self.host)
        payload = struct.pack("<4s4I", b"GDPC", 3, 4, 6, 3) + b"Synthetic PCK fixture, not a game"
        (self.output / "lumo3d.pck").write_bytes(payload)
        write_json(self.output / "source-files.json", self.inventory)
        proof = self.output / "checks/pck-export-boot"
        proof.mkdir(parents=True)
        for step in ("import", "export", "boot"):
            (proof / (step + ".log")).write_text("[NativePckBoot] PASS synthetic boundary fixture\n")
        (proof / "native_pck_boot_probe.gd").write_bytes(probe.read_bytes())
        write_json(proof / "boot-runtime.json", {"fixture": True, "all_passed": True})
        artifact = self.descriptor("lumo3d.pck")
        artifact.update(kind="pck", source_commit=self.source["commit"])
        self.minimum = {
            "status": "passed", "executed": True, "return_code": 0, "fresh_checkout": True, "fresh_import": True,
            "source_commit": self.source["commit"], "source_tree": self.source["tree"],
            "pck_sha256": artifact["sha256"], "pck_bytes": artifact["bytes"],
            "source_integrity": {"passed": True},
            "boot_runtime_sha256": candidate.digest(proof / "boot-runtime.json"),
            "boot_probe_sha256": candidate.digest(proof / "native_pck_boot_probe.gd"),
            **{step: {"exit_code": 0, "timed_out": False,
                      "log_sha256": candidate.digest(proof / (step + ".log"))}
               for step in ("import", "export", "boot")},
        }
        self.sidecar = {
            "repository": candidate.NATIVE_URL, "revision": self.source["commit"], "tree": self.source["tree"],
            "engine": "4.6.3", "engine_version_full": self.policy["engine"]["version"],
            "engine_binary_sha256": self.policy["engine"]["binary_sha256"],
            "pck_sha256": artifact["sha256"], "bytes": artifact["bytes"],
            "release_accepted": False, "acceptance_status": "test-candidate-full-acceptance-blocked",
        }
        write_json(self.output / "lumo_game_source.json", self.sidecar)
        self.record = {
            "schema": "game.native-candidate/v1", "status": "candidate_available", "release_accepted": False,
            "requested_commit": self.source["commit"], "source": self.source,
            "policy_sha256": self.gate.object_sha256(self.policy), "engine": self.policy["engine"],
            "full_acceptance": {
                "status": "blocked", "release_accepted": False, "required_providers": ["github", "gitlab"],
                "checks": [{"id": item["id"], "github": "not_supplied", "gitlab": "not_supplied"}
                           for item in self.policy["required_checks"]],
            },
            "artifact": artifact, "source_manifest": self.descriptor("source-files.json"),
            "source_sidecar": self.descriptor("lumo_game_source.json"), "minimum_runtime": self.minimum,
        }
        self.save()

    def descriptor(self, name):
        path = self.output / name
        return {"path": name, "sha256": candidate.digest(path), "bytes": path.stat().st_size}

    def save(self):
        write_json(self.output / "candidate.json", self.record)
        write_json(self.output / "checks/pck-export-boot/result.json", self.minimum)

    def invoke(self):
        return candidate.import_candidate(self.host, self.native, self.output)

    def test_exact_candidate_preserves_pack_and_sidecar_without_claiming_release(self):
        receipt = self.invoke()
        for old, new in (("lumo3d.pck", "lumo_game.pck"), ("lumo_game_source.json", "lumo_game_source.json")):
            self.assertEqual((self.output / old).read_bytes(),
                             (self.host / "android/app/src/main/assets" / new).read_bytes())
        self.assertFalse(receipt["release_accepted"])
        self.assertEqual(receipt["source"], self.source)
        self.assertEqual(self.invoke(), receipt)

    def test_changed_pack_is_rejected(self):
        with (self.output / "lumo3d.pck").open("ab") as stream:
            stream.write(b"changed")
        with self.assertRaisesRegex(ValueError, "bytes differ"):
            self.invoke()

    def test_manifest_digest_cannot_be_omitted(self):
        self.record.pop("source_manifest")
        self.save()
        with self.assertRaisesRegex(ValueError, "descriptor"):
            self.invoke()

    def test_rebound_but_changed_manifest_is_rejected(self):
        inventory = list(self.inventory)
        inventory[0] = {**inventory[0], "sha256": "b" * 64}
        write_json(self.output / "source-files.json", inventory)
        self.record["source_manifest"] = self.descriptor("source-files.json")
        self.save()
        with self.assertRaisesRegex(ValueError, "source manifest differs"):
            self.invoke()

    def test_uncommitted_native_resource_fails_the_original_source_guard(self):
        (self.native / "assets/resource.txt").write_text("changed")
        with self.assertRaisesRegex(Exception, "Tracked source differs"):
            self.invoke()

    def test_uncommitted_host_pin_is_rejected(self):
        p = self.host / "config/godot-source.json"
        value = json.loads(p.read_text())
        value["revision"] = "b" * 40
        write_json(p, value)
        with self.assertRaisesRegex(ValueError, "committed source"):
            self.invoke()

    def test_committed_stale_native_pin_is_rejected(self):
        p = self.host / "config/godot-source.json"
        value = json.loads(p.read_text())
        value["revision"] = "b" * 40
        write_json(p, value)
        commit(self.host)
        with self.assertRaisesRegex(ValueError, "exact pinned checkout"):
            self.invoke()

    def test_sidecar_repository_cannot_be_rebound(self):
        self.sidecar["repository"] = "https://example.invalid/other.git"
        write_json(self.output / "lumo_game_source.json", self.sidecar)
        self.record["source_sidecar"] = self.descriptor("lumo_game_source.json")
        self.save()
        with self.assertRaisesRegex(ValueError, "sidecar differs"):
            self.invoke()

    def test_candidate_cannot_claim_completed_release_acceptance(self):
        self.record["release_accepted"] = True
        self.save()
        with self.assertRaisesRegex(ValueError, "explicitly unaccepted"):
            self.invoke()

    def test_unexecuted_runtime_is_rejected(self):
        self.minimum["executed"] = False
        self.save()
        with self.assertRaisesRegex(ValueError, "not executed"):
            self.invoke()

    def test_boolean_byte_count_does_not_pass_integer_contract(self):
        self.record["artifact"]["bytes"] = True
        self.save()
        with self.assertRaisesRegex(ValueError, "size or digest"):
            self.invoke()

    def test_timed_out_original_command_is_rejected(self):
        self.minimum["export"]["timed_out"] = True
        self.save()
        with self.assertRaisesRegex(ValueError, "did not complete"):
            self.invoke()

    def test_original_boot_validator_rejects_a_rehashed_failed_runtime_report(self):
        report = self.output / "checks/pck-export-boot/boot-runtime.json"
        write_json(report, {"fixture": True, "all_passed": False})
        self.minimum["boot_runtime_sha256"] = candidate.digest(report)
        self.save()
        with self.assertRaisesRegex(ValueError, "runtime evidence rejected"):
            self.invoke()

    def test_original_probe_bytes_must_match_the_exact_native_git_source(self):
        probe = self.output / "checks/pck-export-boot/native_pck_boot_probe.gd"
        probe.write_text("different synthetic probe")
        self.minimum["boot_probe_sha256"] = candidate.digest(probe)
        self.save()
        with self.assertRaisesRegex(ValueError, "original probe changed"):
            self.invoke()

    def test_original_log_errors_are_not_accepted_by_a_passing_result(self):
        log = self.output / "checks/pck-export-boot/export.log"
        log.write_text("SCRIPT ERROR: synthetic failure\n")
        self.minimum["export"]["log_sha256"] = candidate.digest(log)
        self.save()
        with self.assertRaisesRegex(ValueError, "runtime evidence rejected"):
            self.invoke()

    def test_symlink_to_an_otherwise_valid_report_is_rejected(self):
        report = self.output / "checks/pck-export-boot/boot-runtime.json"
        external = self.root / "external.json"
        external.write_bytes(report.read_bytes())
        report.unlink()
        report.symlink_to(external)
        with self.assertRaisesRegex(ValueError, "symlink"):
            self.invoke()

    def test_duplicate_json_key_is_rejected(self):
        p = self.output / "candidate.json"
        p.write_text('{"schema":"wrong","schema":"game.native-candidate/v1"}')
        with self.assertRaisesRegex(ValueError, "Duplicate JSON key"):
            self.invoke()

    def test_different_existing_generated_assets_are_preserved(self):
        p = self.host / "android/app/src/main/assets/lumo_game.pck"
        p.parent.mkdir(parents=True)
        p.write_bytes(b"existing other candidate")
        with self.assertRaisesRegex(ValueError, "Refusing to replace"):
            self.invoke()
        self.assertEqual(p.read_bytes(), b"existing other candidate")

    def test_changed_source_during_transfer_is_detected(self):
        original = candidate.copy_unchanged
        calls = 0
        def copy_then_change(*args):
            nonlocal calls
            original(*args)
            calls += 1
            if calls == 1:
                (self.native / "assets/resource.txt").write_text("concurrent change")
        with mock.patch.object(candidate, "copy_unchanged", side_effect=copy_then_change):
            with self.assertRaisesRegex(Exception, "Tracked source differs"):
                self.invoke()
        self.assertFalse((self.host / "build-proof/NATIVE-CANDIDATE-IMPORT.json").exists())


    def test_harmless_changes_to_each_original_log_are_rejected(self):
        for step in ("import", "export", "boot"):
            with self.subTest(step=step):
                log = self.output / "checks/pck-export-boot" / (step + ".log")
                original = log.read_bytes()
                log.write_bytes(original + b"Harmless appended line\n")
                with self.assertRaisesRegex(ValueError, "log digest differs"):
                    self.invoke()
                log.write_bytes(original)

    def test_original_log_digest_cannot_be_omitted(self):
        self.minimum["import"].pop("log_sha256")
        self.save()
        with self.assertRaisesRegex(ValueError, "log digest differs"):
            self.invoke()

    def test_empty_outstanding_check_roster_is_rejected(self):
        self.record["full_acceptance"]["checks"] = []
        self.save()
        with self.assertRaisesRegex(ValueError, "outstanding policy check"):
            self.invoke()

    def test_shortened_outstanding_check_roster_is_rejected(self):
        self.record["full_acceptance"]["checks"].pop()
        self.save()
        with self.assertRaisesRegex(ValueError, "outstanding policy check"):
            self.invoke()

    def test_duplicated_outstanding_check_cannot_replace_another_scope(self):
        checks = self.record["full_acceptance"]["checks"]
        checks[1] = dict(checks[0])
        self.save()
        with self.assertRaisesRegex(ValueError, "outstanding policy check"):
            self.invoke()

    def test_candidate_cannot_relabel_a_provider_check_as_passed(self):
        self.record["full_acceptance"]["checks"][0]["github"] = "passed"
        self.save()
        with self.assertRaisesRegex(ValueError, "outstanding policy check"):
            self.invoke()

    def test_proof_log_change_during_transfer_is_rejected(self):
        original = candidate.copy_unchanged
        calls = 0
        def copy_then_change(*args):
            nonlocal calls
            original(*args)
            calls += 1
            if calls == 1:
                with (self.output / "checks/pck-export-boot/import.log").open("a") as stream:
                    stream.write("Harmless concurrent change\n")
        with mock.patch.object(candidate, "copy_unchanged", side_effect=copy_then_change):
            with self.assertRaisesRegex(ValueError, "changed during import"):
                self.invoke()
        self.assertFalse((self.host / "build-proof/NATIVE-CANDIDATE-IMPORT.json").exists())


    def test_symlinked_asset_parent_cannot_write_into_another_project(self):
        external = self.root / "other-project-assets"
        external.mkdir()
        main = self.host / "android/app/src/main"
        main.mkdir(parents=True)
        (main / "assets").symlink_to(external, target_is_directory=True)
        with self.assertRaisesRegex(ValueError, "output parent is a symlink"):
            self.invoke()
        self.assertEqual(list(external.iterdir()), [])
        self.assertFalse((self.host / "build-proof").exists())

    def test_symlinked_receipt_parent_is_rejected_before_copying_assets(self):
        external = self.root / "other-project-proof"
        external.mkdir()
        (self.host / "build-proof").symlink_to(external, target_is_directory=True)
        with self.assertRaisesRegex(ValueError, "output parent is a symlink"):
            self.invoke()
        self.assertEqual(list(external.iterdir()), [])
        self.assertFalse((self.host / "android").exists())

    def test_symlinked_ancestor_inside_the_host_is_also_rejected(self):
        internal = self.host / "unexpected-assets"
        internal.mkdir()
        (self.host / "android").symlink_to(internal, target_is_directory=True)
        with self.assertRaisesRegex(ValueError, "output parent is a symlink"):
            self.invoke()
        self.assertEqual(list(internal.iterdir()), [])


if __name__ == "__main__":
    unittest.main()

