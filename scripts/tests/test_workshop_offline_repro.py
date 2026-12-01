"""Real local-Git and negative fixtures; no Dart or Flutter is executed."""
from __future__ import annotations

import base64
from contextlib import redirect_stdout
import copy
import gzip
import importlib.util
import io
import json
import os
from pathlib import Path
import signal
import subprocess
import tempfile
import unittest
from unittest import mock

SPEC = importlib.util.spec_from_file_location(
    "workshop_offline_repro", Path(__file__).resolve().parents[1] / "reproduce_workshop_catalog.py")
repro = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(repro)
ORIGINAL_PINS = copy.deepcopy(repro.PINS)


class OfflineReproductionTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="lumo-repro-fixture-")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.repo = self.root / "repo"
        self.repo.mkdir()
        self.git("init", "-q")
        self.git("config", "user.name", "LUMO synthetic fixture")
        self.git("config", "user.email", "fixture@example.invalid")
        self.paths = [f"lib/input_{index:02d}.dart" for index in range(25)]
        self.base_files = {path: f"// Original synthetic fixture {index}\n".encode()
                           for index, path in enumerate(self.paths)}
        for path, data in self.base_files.items():
            self.write(path, data)
        self.base = self.commit("original fixture")
        self.candidate_files = dict(self.base_files)
        self.candidate_files[self.paths[0]] = b"// Changed synthetic candidate fixture\n"
        self.candidate_files["lib/added.dart"] = b"// New synthetic candidate fixture\n"
        for path, data in self.candidate_files.items():
            self.write(path, data)
        self.manifest = {
            "schema": "lumo.workshop-pure-dart-sources/v1", "repository": "Ullmann27/lumo-lernen",
            "base_commit": self.base, "candidate_commit": None, "candidate_tree": None,
            "files": [{"path": path, "base": repro.fingerprint(self.base_files[path]),
                       "candidate": repro.fingerprint(self.candidate_files[path])} for path in self.paths],
            "candidate_only_files": [{"path": "lib/added.dart",
                                      **repro.fingerprint(self.candidate_files["lib/added.dart"])}],
        }
        oracle = json.dumps([{"id": f"synthetic-{i}"} for i in range(53)]).encode()
        checker = b"// Synthetic Dart fixture; this file is never executed.\n"
        runner = b"# Synthetic runner fixture; this file is never executed.\n"
        bindings = json.dumps(self.manifest).encode()
        self.original = {"checker": repro.fingerprint(checker),
                         "source_bindings": repro.fingerprint(bindings),
                         "authored_oracle": repro.fingerprint(oracle),
                         "dart_executable": repro.fingerprint(b"not-a-Dart-executable")}
        self.compression = [{"source": "authored-math-oracle.json", "source_bytes": len(oracle),
                             "source_sha256": repro.fingerprint(oracle)["sha256"],
                             "file": "authored-math-oracle.json.gz.base64"}]
        evidence = {"bindings": bindings, "compressed_manifest": json.dumps(self.compression).encode(),
                    "oracle_archive": base64.b64encode(gzip.compress(oracle, mtime=0)) + b"\n",
                    "original_execution": json.dumps(self.original).encode(),
                    "checker": checker, "runner": runner}
        self.pins = {}
        for role, data in evidence.items():
            path = ORIGINAL_PINS[role][0]
            self.write(repro.EVIDENCE + path, data)
            identity = repro.fingerprint(data)
            self.pins[role] = (path, identity["bytes"], identity["sha256"], identity["git_blob"])
        self.candidate = self.commit("candidate fixture")
        patch = mock.patch.multiple(repro, BASE_COMMIT=self.base,
                                    CANDIDATE_COMMIT=self.candidate, PINS=self.pins)
        patch.start()
        self.addCleanup(patch.stop)

    def git(self, *args):
        env = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
        env.update(GIT_CONFIG_NOSYSTEM="1", GIT_CONFIG_GLOBAL=os.devnull)
        return subprocess.check_output(["git", "-C", str(self.repo), *args], env=env,
                                       stderr=subprocess.PIPE).decode().strip()

    def write(self, path, data):
        target = self.repo / path
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(data)

    def commit(self, message):
        self.git("add", ".")
        self.git("commit", "-qm", message)
        return self.git("rev-parse", "HEAD")

    def output(self, name="output"):
        return repro.make_output(self.root / name, self.repo)

    def test_actual_git_reconstruction_preserves_all_51_files_and_repository(self):
        before = (self.git("rev-parse", "HEAD"), self.git("status", "--porcelain"))
        output = self.output()
        receipt = repro.prepare(repro.GitReader(self.repo), output)
        for side, originals in (("base", self.base_files), ("candidate", self.candidate_files)):
            for path, data in originals.items():
                self.assertEqual((output / "sources" / side / path).read_bytes(), data)
        repro.recheck_sources(output / "sources", receipt["prepared_files"])
        self.assertEqual((receipt["base_files"], receipt["candidate_files"]), (25, 26))
        self.assertIsNone(receipt["original_manifest_candidate_commit"])
        self.assertEqual(before, (self.git("rev-parse", "HEAD"), self.git("status", "--porcelain")))

    def test_dirty_working_files_do_not_replace_committed_inputs(self):
        self.write(self.paths[0], b"uncommitted wrong data")
        self.write(repro.EVIDENCE + self.pins["checker"][0], b"uncommitted wrong checker")
        before = self.git("status", "--porcelain")
        output = self.output()
        repro.prepare(repro.GitReader(self.repo), output)
        self.assertEqual((output / "sources/candidate" / self.paths[0]).read_bytes(),
                         self.candidate_files[self.paths[0]])
        self.assertEqual(self.git("status", "--porcelain"), before)

    def test_missing_history_fails_without_fetch(self):
        with mock.patch.object(repro, "BASE_COMMIT", "f" * 40):
            with self.assertRaisesRegex(ValueError, "never fetches"):
                repro.prepare(repro.GitReader(self.repo), self.output())

    def test_partial_clone_configuration_is_refused(self):
        self.git("config", "remote.origin.promisor", "true")
        self.git("config", "remote.origin.url", "https://example.invalid/never-contact")
        with self.assertRaisesRegex(ValueError, "partial/promisor"):
            repro.GitReader(self.repo)

    def test_replace_refs_cannot_substitute_the_recorded_commit(self):
        original_tree = self.git("rev-parse", f"{self.candidate}^{{tree}}")
        self.git("replace", self.candidate, self.base)
        reader = repro.GitReader(self.repo)
        self.assertEqual(reader.commit_tree(self.candidate), original_tree)
        repro.prepare(reader, self.output())

    def test_changed_committed_product_fails_before_materialization(self):
        self.write(self.paths[0], b"changed committed data")
        changed = self.commit("tampered source fixture")
        output = self.output()
        with mock.patch.object(repro, "CANDIDATE_COMMIT", changed):
            with self.assertRaisesRegex(ValueError, "Exact source mismatch"):
                repro.prepare(repro.GitReader(self.repo), output)
        self.assertFalse((output / "sources").exists())

    def test_changed_committed_checker_fails_its_independent_pin(self):
        self.write(repro.EVIDENCE + self.pins["checker"][0], b"changed checker")
        changed = self.commit("tampered checker fixture")
        with mock.patch.object(repro, "CANDIDATE_COMMIT", changed):
            with self.assertRaisesRegex(ValueError, "Exact source mismatch"):
                repro.prepare(repro.GitReader(self.repo), self.output())

    def test_committed_symlink_is_rejected(self):
        target = self.repo / self.paths[0]
        target.unlink()
        target.symlink_to("input_01.dart")
        changed = self.commit("symlink fixture")
        with mock.patch.object(repro, "CANDIDATE_COMMIT", changed):
            with self.assertRaisesRegex(ValueError, "nonregular"):
                repro.prepare(repro.GitReader(self.repo), self.output())

    def test_wrong_repository_or_incomplete_roster_is_rejected(self):
        for mutate in (lambda m: m.update(repository="someone/else"),
                       lambda m: m["files"].pop(),
                       lambda m: m["candidate_only_files"].clear()):
            manifest = copy.deepcopy(self.manifest)
            mutate(manifest)
            with self.assertRaises(ValueError):
                repro.validate_manifest(manifest)

    def test_duplicate_and_escaping_paths_are_rejected(self):
        for path in (self.paths[1], "lib/../../outside", "/tmp/outside", "lib/../outside", "lib//a.dart"):
            manifest = copy.deepcopy(self.manifest)
            manifest["files"][0]["path"] = path
            with self.subTest(path=path), self.assertRaises(ValueError):
                repro.validate_manifest(manifest)

    def test_oracle_decode_rejects_bad_encoding_and_wrong_content(self):
        for encoded in (b"%%%", base64.b64encode(gzip.compress(b"wrong oracle"))):
            with self.assertRaises((ValueError, OSError)):
                repro.decode_oracle(encoded, self.compression, self.original["authored_oracle"])

    def test_output_never_overwrites_or_escapes_through_symlinks(self):
        existing = self.root / "existing"
        existing.mkdir()
        (existing / "kept").write_text("original")
        linked = self.root / "linked"
        linked.symlink_to(existing, target_is_directory=True)
        for path in (existing, linked / "child", self.repo / "inside"):
            with self.subTest(path=path), self.assertRaises(ValueError):
                repro.make_output(path, self.repo)
        self.assertEqual((existing / "kept").read_text(), "original")
        self.assertFalse((existing / "child").exists())

    def test_after_preparation_source_tampering_fails(self):
        output = self.output()
        receipt = repro.prepare(repro.GitReader(self.repo), output)
        (output / "sources/candidate" / self.paths[0]).write_text("changed during run")
        with self.assertRaisesRegex(ValueError, "Exact source mismatch"):
            repro.recheck_sources(output / "sources", receipt["prepared_files"])

    def test_prepare_only_does_not_call_a_runner_or_claim_a_pass(self):
        output = self.root / "prepare-only"
        with mock.patch.object(repro.sys, "argv", ["reproduce", "--repo", str(self.repo),
                                                  "--output", str(output), "--prepare-only"]), \
                mock.patch.object(repro, "run_checker") as runner, redirect_stdout(io.StringIO()):
            code = repro.main()
        self.assertEqual(code, 0)
        runner.assert_not_called()
        report = json.loads((output / "reproduction.json").read_text())
        self.assertEqual(report["status"], "prepared")
        self.assertIs(report["checks_executed"], False)

    def test_false_green_results_are_rejected(self):
        output = self.output()
        (output / "run").mkdir()
        result = {"status": "passed", "checks": [{"passed": True}], "failure_count": 0,
                  "original_guides": 40, "candidate_guides": 93,
                  "widget_runtime_checked": False, "apk_runtime_checked": False}
        for change, code in ((lambda r: None, 1),
                             (lambda r: r.update(checks=[]), 0),
                             (lambda r: r.update(checks=[{"passed": False}]), 0),
                             (lambda r: r.update(apk_runtime_checked=True), 0)):
            current = copy.deepcopy(result)
            change(current)
            data = json.dumps(current).encode()
            (output / "run/result.json").write_bytes(data)
            (output / "run/execution.json").write_text(json.dumps({"status": "passed", "returncode": 0,
                "result": repro.fingerprint(data), "check_count": len(current["checks"]), "failure_count": 0}))
            with self.assertRaises(ValueError):
                repro.validate_result(output, code)

    def test_original_runner_command_and_analytics_suppression(self):
        output = self.output()
        process = mock.Mock()
        process.wait.return_value = 0
        with mock.patch.object(repro.subprocess, "Popen", return_value=process) as popen, \
                mock.patch.dict(os.environ, {"BOT": "false", "FLUTTER_HOST": "fixture-ide",
                                              "FLUTTER_ANALYTICS_LOG_FILE": "fixture-log"}):
            self.assertEqual(repro.run_checker(output, Path("/recorded/dart"), output), 0)
        command = popen.call_args.args[0]
        self.assertEqual(command[1:3], ["-I", "-B"])
        self.assertEqual(command[3], str(output / "run_pure_dart_check.py"))
        env = popen.call_args.kwargs["env"]
        self.assertEqual(env["BOT"], "true")
        self.assertNotIn("FLUTTER_HOST", env)
        self.assertNotIn("FLUTTER_ANALYTICS_LOG_FILE", env)

    def test_timeout_terminates_only_the_new_runner_process_group(self):
        output = self.output()
        process = mock.Mock(pid=12345)
        process.wait.side_effect = [subprocess.TimeoutExpired("fixture", 85), -9]
        process.poll.return_value = None
        with mock.patch.object(repro.subprocess, "Popen", return_value=process), \
                mock.patch.object(repro.os, "killpg") as kill, self.assertRaises(subprocess.TimeoutExpired):
            repro.run_checker(output, Path("/recorded/dart"), output)
        kill.assert_called_once_with(12345, signal.SIGKILL)


if __name__ == "__main__":
    unittest.main()
